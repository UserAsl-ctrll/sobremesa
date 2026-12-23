/// Póker: la mesa y las pantallas para sentarse. Las reglas están en poquer_reglas.dart y la conexión en poquer_red.dart.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io' show InternetAddress;
import 'dart:math';
import 'dart:ui' show PointMode;

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'memoria.dart';
import 'poquer_casa.dart';
import 'poquer_maestro.dart';
import 'poquer_red.dart';
import 'poquer_reglas.dart';
import 'red.dart';
import 'sonido.dart';

part 'poquer_mesa.dart';
part 'poquer_escuela.dart';

// ---------------------------------------------------------------- La partida

/// Une una silla (propia o de otro móvil) con la sala, la mesa y el final.
class Partida extends StatefulWidget {
  const Partida({super.key, required this.silla, required this.memoria, this.codigo});
  final Silla silla;
  final Memoria memoria;
  final String? codigo;
  @override
  State<Partida> createState() => _PartidaState();
}

class _PartidaState extends State<Partida> {
  final _g = <int, int>{};
  final _relojes = <Timer>[];
  final _vuelan = <(int, int, int, int)>[];
  late final StreamSubscription<(int, int, int?)> _oye;
  late Mantel _mantel = mantelEn(widget.memoria);

  /// Lo que aconseja la app ahora. También sirve para contar cuántas veces has decidido lo mismo.
  Consejo? _consejo;
  int _iguales = 0, _decide = 0, _lanzados = 0;

  /// En un solo móvil: quién lo tiene en la mano, y lo que ha pasado desde que lo tuvo la última vez.
  int _tiene = -1;
  final _cronica = <String>[];
  Vista? _antes;
  bool _puntuada = false, _sale = false;

  Silla get s => widget.silla;
  Guiada? get _clase => s is Guiada ? s as Guiada : null;
  bool get _corro => s is Anfitrion && (s as Anfitrion).corro;
  bool get _solo => _clase != null || s is Anfitrion && !(s as Anfitrion).deRed;

  @override
  void initState() {
    super.initState();
    s.addListener(_cambia);
    _antes = s.vista;
    _piensa();
    _oye = s.gestos.listen((x) {
      if (!mounted) return;
      if (x.$3 case final a?) {
        final uno = (_lanzados++, x.$1, a, x.$2);
        setState(() => _vuelan.add(uno));
        Sonido.toca('silba');
        _relojes
          ..add(Timer(const Duration(milliseconds: 600), () => mounted ? golpe('plaf') : null))
          ..add(Timer(const Duration(milliseconds: 2100), () => mounted ? setState(() => _vuelan.remove(uno)) : null));
        return;
      }
      setState(() => _g[x.$1] = x.$2);
      Sonido.toca('nota3');
      _relojes.add(Timer(const Duration(milliseconds: 2200), () => mounted ? setState(() => _g.remove(x.$1)) : null));
    });
    // La pantalla no se apaga en mitad de una mano.
    unawaited(WakelockPlus.enable().catchError((Object _) {}));
  }

  @override
  void dispose() {
    for (final t in _relojes) {
      t.cancel();
    }
    _oye.cancel();
    s.removeListener(_cambia);
    s.dispose();
    unawaited(WakelockPlus.disable().catchError((Object _) {}));
    super.dispose();
  }

  void _piensa() {
    final v = s.vista;
    if (v == null || v.fin || _clase != null) return;
    final yo = v.sitios[v.yo];
    if (yo.fuera || yo.cartas.isEmpty || yo.cartas.any((c) => c < 0)) {
      _consejo = null;
    } else if (v.turno == v.yo || yo.ayuda != Ayuda.nada) {
      _consejo = aconseja(v, Random());
    }
  }

  void _cambia() {
    if (!mounted) return;
    final v = s.vista, a = _antes;
    _antes = v;
    if (v == null) {
      _puntuada = false;
      _iguales = _decide = 0;
    }
    if (_clase?.acabada ?? false) {
      setState(() => _sale = true);
      return Navigator.pop(context, true);
    }
    if (v != null && v.paso != a?.paso) {
      _piensa();
      if (a == null || v.mano != a.mano) _cronica.clear();
      if (v.ultimo != null) _cronica.add(_jugada(v));
      if (v.fin) _tiene = -1;
    }
    if (v != null && v.paso != a?.paso) {
      if (a == null || v.mano != a.mano) {
        Sonido.toca('carta');
      } else if (v.comunes.length > a.comunes.length) {
        Sonido.toca(v.sitios.where((x) => x.ensena).length > 1 ? 'latido' : 'papel');
        if (a.sitios.any((x) => x.apuesta > 0)) Sonido.toca('fichas');
      } else if (v.fin && !a.fin) {
        v.sitios[v.yo].gana > 0 || v.corro ? golpe('ganas') : null;
        Sonido.toca('bote');
      } else if (v.ultimo case (_, final q, _)?) {
        Sonido.toca(switch (q) { 'fuera' => 'baja', 'pasa' => 'toctoc', 'tira' || 'cambia' => 'carta', 'todo' => 'bote', _ => 'fichas' });
      }
      if (v.turno == v.yo && !v.fin) unawaited(HapticFeedback.mediumImpact());
      if (v.acabada && !_puntuada && !v.corro) {
        _puntuada = true;
        widget.memoria.ponNumero('poquer_jugadas', widget.memoria.numero('poquer_jugadas', 0) + 1);
        if (v.puestos.first == v.yo) widget.memoria.ponNumero('poquer_ganadas', widget.memoria.numero('poquer_ganadas', 0) + 1);
        final (i, n) = (v.mayorBote[0], v.mayorBote[1]);
        if (i == v.yo && n > widget.memoria.numero('poquer_bote', 0)) widget.memoria.ponNumero('poquer_bote', n);
      }
    }
    setState(() {});
  }

  void _juega(String que, int n) {
    toque(que == 'fuera' ? 'baja' : 'fichas');
    if (_consejo case final c? when !(s.vista?.corro ?? true)) {
      // Fallar es pagar cuando no convenía, o irse cuando sí. Igualar o subir es cuestión de estilo.
      _decide++;
      if ((c.que == 'fuera') == (que == 'fuera')) _iguales++;
    }
    if (que == 'fuera') widget.memoria.ponNumero('poquer_tiradas', widget.memoria.numero('poquer_tiradas', 0) + 1);
    s.juega(que, n);
  }

  void _cambiaCartas(List<int> l) {
    toque('carta');
    s.cambia(l);
  }

  Future<void> _volver() async {
    // En solitario se guarda sola; con más gente, marcharse les afecta.
    if (!_solo && s.cerrada == null && !(s.vista?.acabada ?? false) && s.sala.length > 1) {
      final si = await _hoja<bool>(context, [
        Text(s is Anfitrion ? '¿Cerrar la mesa?' : '¿Levantarte de la mesa?', style: _l(20, p: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(s is Anfitrion ? 'La mesa está en tu móvil: si sales, se acaba para todos.' : 'La app seguirá jugando con tus fichas.', style: _l(15, c: _gris)),
        const SizedBox(height: 20),
        _Tecla('Seguir jugando', () => Navigator.pop(context, false), clara: true),
        const SizedBox(height: 10),
        _Tecla(s is Anfitrion ? 'Cerrar la mesa' : 'Levantarme', () => Navigator.pop(context, true), key: const ValueKey('irse')),
      ]);
      if (si != true) return;
    }
    if (!mounted) return;
    setState(() => _sale = true);
    Navigator.pop(context);
  }

  Future<void> _mas() => _hoja<void>(context, [
        _Tecla('Cómo va y qué gana a qué', () {
          Navigator.pop(context);
          ensenaManos(context, s.vista?.tipo ?? s.tipo);
        }, key: const ValueKey('manos')),
        const SizedBox(height: 18),
        if (_clase == null) ...[
          Text('Cuánto te ayudo', style: _l(15, c: _gris)),
          const SizedBox(height: 8),
          _Opciones(Ayuda.values, s.vista == null ? Ayuda.nada : s.vista!.sitios[s.vista!.yo].ayuda, (x) => x.nombre, 'ayuda', (x) {
            if (!_corro) widget.memoria.ponNumero('poquer_ayuda', x.index);
            s.ayuda(x);
            _piensa();
            Navigator.pop(context);
          }),
          const SizedBox(height: 16),
        ],
        Text('La mesa', style: _l(15, c: _gris)),
        const SizedBox(height: 8),
        _Manteles(_mantel, (x) {
          widget.memoria.ponNumero('poquer_mantel', x.index);
          setState(() => _mantel = x);
          Navigator.pop(context);
        }),
        const SizedBox(height: 18),
        _Tecla(Sonido.activo ? 'Apagar el sonido' : 'Encender el sonido', () {
          widget.memoria.cambiaSonido();
          Navigator.pop(context);
        }),
        if (s.vista case final v?) Padding(padding: const EdgeInsets.only(top: 18), child: Text('Mano ${v.mano}. Ciegas ${v.ciegas[0]} y ${v.ciegas[1]}: suben cada ${v.suben} manos.', textAlign: TextAlign.center, style: _l(15, c: _gris))),
      ]);

  Future<void> _elige() => _hoja<void>(context, [
        Wrap(alignment: WrapAlignment.center, spacing: 14, runSpacing: 14, children: [
          for (final (i, t) in _gestos.take(cuantasCarasGesto).indexed)
            Semantics(
              button: true,
              label: t,
              child: InkResponse(
                key: ValueKey('gesto$i'),
                onTap: () {
                  Navigator.pop(context);
                  s.gesto(i);
                },
                child: _gesto(i, 62),
              ),
            ),
        ]),
      ]);

  /// Tocar a alguien es lanzarle algo.
  Future<void> _lanza(int a) => _hoja<void>(context, [
        Text('Lánzale algo a ${s.vista!.sitios[a].nombre}', textAlign: TextAlign.center, style: _l(17, p: FontWeight.w600)),
        const SizedBox(height: 18),
        Wrap(alignment: WrapAlignment.center, spacing: 18, runSpacing: 14, children: [
          for (var i = cuantasCarasGesto; i < cuantosGestos; i++)
            Semantics(
              button: true,
              label: _gestos[i],
              child: InkResponse(
                key: ValueKey('lanza$i'),
                onTap: () {
                  Navigator.pop(context);
                  s.gesto(i, a);
                },
                child: _gesto(i, 66),
              ),
            ),
        ]),
      ]);

  Widget _mesa(Vista v) {
    if (v.corro && !v.fin && v.turno == v.yo && _tiene != v.yo) {
      return _Pasa(v: v, cronica: _cronica.reversed.take(5).toList().reversed.toList(), alVolver: _volver, alVer: () {
        toque('carta');
        _cronica.clear();
        setState(() => _tiene = v.yo);
      });
    }
    final g = _clase;
    return Tapete(
      v: v,
      juega: _juega,
      otraMano: s.otraMano,
      cambia: _cambiaCartas,
      alTipo: () => ensenaManos(context, v.tipo),
      alVolver: _volver,
      alMas: _mas,
      alGesto: _elige,
      alLanzar: g == null && !(v.corro && _tiene < 0) ? _lanza : null,
      gestos: _g,
      lanzados: _vuelan,
      aviso: s.reconecta ? 'Se ha cortado. Volviendo a entrar…' : null,
      ayuda: g == null && widget.memoria.numero('poquer_tiradas', 0) < 2,
      mantel: _mantel,
      consejo: _consejo,
      leccion: g?.dice,
      resalta: g?.toca?.hace,
      seguir: g != null ? 'Clase aprendida' : 'Siguiente mano',
    );
  }

  @override
  Widget build(BuildContext context) {
    final v = s.vista;
    return PopScope(
      canPop: _sale,
      onPopInvokedWithResult: (hecho, _) => hecho ? null : _volver(),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: s.cerrada != null
            ? _Hueco(titulo: '', alVolver: _volver, hijos: [const Spacer(), Text(s.cerrada!, textAlign: TextAlign.center, style: _l(18)), const Spacer(), _Tecla('Volver', _volver, key: const ValueKey('fuera'), clara: true)])
            : v == null
                ? _sala()
                : v.acabada
                    ? _final(v)
                    : _mesa(v),
      ),
    );
  }

  Widget _sala() {
    final a = s is Anfitrion ? s as Anfitrion : null, g = s.sala;
    return _Hueco(titulo: a != null ? 'Tu mesa' : 'En la mesa', alVolver: _volver, hijos: [
      if (widget.codigo case final c?) ...[
        const SizedBox(height: 8),
        Text('Código', style: _l(14, c: _gris)),
        FittedBox(fit: BoxFit.scaleDown, child: Text(c.split('').join(' '), key: const ValueKey('codigo'), semanticsLabel: c.split('').join(' '), style: _l(46, p: FontWeight.w500))),
        const SizedBox(height: 6),
        Text('En los otros móviles: Póker, «Unirme». Tenéis que estar en la misma wifi o en la zona wifi de uno de vosotros.', textAlign: TextAlign.center, style: _l(15, c: _gris)),
        const SizedBox(height: 26),
      ],
      if (a != null)
        _Tipos(elegido: s.tipo, alElegir: a.elige)
      else if (g.isNotEmpty)
        TextButton(key: const ValueKey('tipo'), onPressed: () => ensenaManos(context, s.tipo), child: Text('Se juega a ${s.tipo.nombre}', style: _l(16))),
      if (a != null) ...[
        const SizedBox(height: 6),
        _Opciones(Ritmo.values, a.ritmo, (x) => x.nombre, 'ritmo', (x) => a.pon(ritmo: x)),
        const SizedBox(height: 14),
        _Rotulo('Qué se juega quien quede en último lugar'),
        _Opciones(Prenda.values, a.prenda, (x) => x.nombre, 'prenda', (x) => a.pon(prenda: x)),
      ] else if (g.isNotEmpty)
        Text('${s.ritmo.nombre}${s.prenda == Prenda.nada ? '' : ' · Con prenda ${s.prenda.nombre.toLowerCase()}'}', style: _l(15, c: _gris)),
      const SizedBox(height: 20),
      if (s.reconecta || g.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text(g.isEmpty ? 'Entrando…' : 'Se ha cortado. Volviendo a entrar…', style: _l(15, c: _gris))),
      Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 16, children: [
        for (var i = 0; i < (a != null ? asientos : g.length); i++)
          Semantics(
            button: a != null && (i >= g.length || g[i]['app'] == true),
            label: i < g.length ? '${g[i]['nombre']}${g[i]['app'] == true ? ', juega la app${a != null ? '. Quitar' : ''}' : ''}' : 'Sitio libre. Poner a la app',
            excludeSemantics: true,
            child: GestureDetector(
              key: ValueKey('sitio$i'),
              onTap: a == null ? null : () {
                toque();
                i < g.length ? a.quitaApp(i) : a.ponApp();
              },
              child: Container(
                width: 98,
                height: 112,
                decoration: BoxDecoration(color: i < g.length ? _panel : const Color(0xFF131316), borderRadius: BorderRadius.circular(22)),
                child: i < g.length
                    ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [_cara(g[i]['cara'] as int, 48), const SizedBox(height: 6), Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: FittedBox(child: Text('${g[i]['nombre']}', style: _l(15)))), Text(g[i]['app'] == true ? 'la app' : '', style: _l(14, c: _gris))])
                    : Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.add_rounded, color: _gris, size: 26), Text('la app', style: _l(14, c: _gris))]),
              ),
            ),
          ),
      ]),
      const Spacer(),
      const SizedBox(height: 20),
      if (a != null)
        _Tecla(g.length < 2 ? 'Esperando gente…' : 'Empezar', g.length < 2 ? null : a.empieza, key: const ValueKey('empezar'), clara: true)
      else
        Text('Empieza cuando quiera quien abrió la mesa.', textAlign: TextAlign.center, style: _l(15, c: _gris)),
    ]);
  }

  Widget _final(Vista v) {
    final p = v.puestos, l = v.sitios, mio = v.corro ? 0 : p.indexOf(v.yo) + 1, a = s is Anfitrion ? s as Anfitrion : null;
    final todo = l[p.first].fichas == l.fold(0, (n, x) => n + x.fichas), bien = _decide == 0 ? 0 : (100 * _iguales / _decide).round(), ayuda = l[v.yo].ayuda;
    String quien(int i) => i == v.yo && !v.corro ? 'tú' : l[i].nombre;
    return _Hueco(titulo: '', alVolver: _volver, hijos: [
      _cara(l[p.first].cara, 104),
      const SizedBox(height: 14),
      Text(mio == 1 ? (todo ? 'Te lo has llevado todo' : 'Has ganado la partida') : todo ? '${l[p.first].nombre} se lo lleva todo' : !v.corro && l[v.yo].fichas == 0 ? 'Te has quedado sin fichas' : 'Gana ${l[p.first].nombre}', textAlign: TextAlign.center, style: _l(24, p: FontWeight.w600)),
      const SizedBox(height: 4),
      Text(mio < 2 ? 'En ${v.mano} mano${v.mano == 1 ? '' : 's'}' : 'Has quedado en el puesto $mio de ${p.length}', style: _l(15, c: _gris)),
      const SizedBox(height: 22),
      if (v.prenda case (final i, final que)?) ...[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          decoration: BoxDecoration(color: _limon, borderRadius: BorderRadius.circular(24)),
          child: Column(children: [
            Text(i == v.yo && !v.corro ? 'Te toca prenda' : 'Prenda para ${l[i].nombre}', style: _l(15, c: _negro)),
            const SizedBox(height: 4),
            Text(que, key: const ValueKey('prenda'), textAlign: TextAlign.center, style: _l(21, c: _negro, p: FontWeight.w600)),
          ]),
        ),
        if (a != null) TextButton(key: const ValueKey('otra_prenda'), onPressed: a.otraPrenda, child: Text('Otra prenda', style: _l(15, c: _gris))),
        const SizedBox(height: 14),
      ],
      for (final (k, i) in p.indexed)
        Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(color: i == v.yo ? _panel : const Color(0xFF131316), borderRadius: BorderRadius.circular(16)),
          child: Row(children: [SizedBox(width: 24, child: Text('${k + 1}', style: _l(15, c: _gris))), _cara(l[i].cara, 34), const SizedBox(width: 12), Expanded(child: Text(l[i].nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: _l(16))), Text('${l[i].fichas}', style: _l(16, c: k == 0 ? _limon : _gris))]),
        ),
      const SizedBox(height: 14),
      if (v.mayorBote[0] >= 0) _dato('Mayor bote', '${v.mayorBote[1]}, ${quien(v.mayorBote[0])}'),
      if (_decide > 4) _dato('Decides como yo', '$_iguales de $_decide veces'),
      if (v.farol.isNotEmpty) _dato('Mejor farol', '${v.farol[1]} con carta alta, ${quien(v.farol[0])}'),
      if (_decide > 9 && bien >= 80 && ayuda != Ayuda.nada) ...[
        const SizedBox(height: 14),
        Text('Ya decides casi siempre como yo. ¿Pruebas con menos ayuda?', textAlign: TextAlign.center, style: _l(15)),
        const SizedBox(height: 10),
        _Tecla(ayuda == Ayuda.consejos ? 'Solo pistas' : 'Sin ayuda', () {
          final x = Ayuda.values[ayuda.index - 1];
          widget.memoria.ponNumero('poquer_ayuda', x.index);
          s.ayuda(x);
        }, key: const ValueKey('menos_ayuda')),
      ],
      const Spacer(),
      const SizedBox(height: 18),
      if (a != null)
        _Tecla(a.deRed ? 'Otra partida' : 'Revancha', a.revancha, key: const ValueKey('revancha'), clara: true)
      else
        Text('Quien abrió la mesa puede empezar otra.', textAlign: TextAlign.center, style: _l(15, c: _gris)),
    ]);
  }

  Widget _dato(String a, String b) => Padding(padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4), child: Row(children: [Text(a, style: _l(15, c: _gris)), const SizedBox(width: 12), Expanded(child: Text(b, textAlign: TextAlign.right, style: _l(15)))]));
}

/// Pantalla negra con volver arriba y contenido que, si no cabe, se desplaza.
class _Hueco extends StatelessWidget {
  const _Hueco({required this.titulo, required this.alVolver, required this.hijos, this.extra});

  /// Lo que va arriba a la derecha.
  final Widget? extra;
  final String titulo;
  final VoidCallback alVolver;
  final List<Widget> hijos;
  @override
  Widget build(BuildContext context) => SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(children: [IconButton(key: const ValueKey('volver'), tooltip: 'Volver', onPressed: alVolver, icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 24)), const SizedBox(width: 4), Expanded(child: Text(titulo, style: _l(22, p: FontWeight.w600))), ?extra]),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, k) => SingleChildScrollView(
                    child: ConstrainedBox(constraints: BoxConstraints(minHeight: k.maxHeight), child: IntrinsicHeight(child: Padding(padding: const EdgeInsets.fromLTRB(24, 16, 24, 24), child: Column(children: hijos)))),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}

Future<T?> _hoja<T>(BuildContext context, List<Widget> hijos) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF131316),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (_) => SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 28, 24, 24), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: hijos))),
    );

/// Una fila que lleva a otra parte: dibujo, dos líneas y una flecha.
class _Fila extends StatelessWidget {
  const _Fila(this.titulo, this.nota, this.alTocar, {super.key, this.dibujo, this.color = _panel, this.elegida = false, this.icono = Icons.chevron_right_rounded});
  final String titulo, nota;
  final Widget? dibujo;
  final Color color;
  final bool elegida;
  final IconData? icono;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) {
    final claro = color == _limon;
    return Semantics(
      button: true,
      selected: elegida,
      label: '$titulo. $nota',
      excludeSemantics: true,
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: elegida ? const BorderSide(color: _limon, width: 2) : BorderSide.none),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            toque();
            alTocar();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(children: [
              if (dibujo case final d?) ...[SizedBox(width: 48, child: Center(child: d)), const SizedBox(width: 16)],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(titulo, style: _l(17, c: claro ? _negro : Colors.white, p: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(nota, style: _l(15, c: claro ? const Color(0xFF45452A) : _tenue)),
                ]),
              ),
              if (icono case final i?) ...[const SizedBox(width: 8), Icon(i, size: 24, color: claro ? _negro : _gris)],
            ]),
          ),
        ),
      ),
    );
  }
}

/// A qué se juega. Abre los seis tipos, cada uno con su frase.
class _Tipos extends StatelessWidget {
  const _Tipos({required this.elegido, required this.alElegir});
  final Tipo elegido;
  final void Function(Tipo) alElegir;
  @override
  Widget build(BuildContext context) => _Fila('Se juega a ${elegido.nombre}', elegido.lema, () => _hoja<void>(context, [
            const _Rotulo('¿A qué se juega?'),
            for (final t in Tipo.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _Fila(t.nombre, t.lema, () {
                  Navigator.pop(context);
                  alElegir(t);
                }, key: ValueKey('tipo_${t.name}'), dibujo: _Muestra(t), elegida: t == elegido, icono: null),
              ),
            const SizedBox(height: 8),
            _Tecla('Cómo va ${elegido.nombre}', () => ensenaManos(context, elegido), key: const ValueKey('como_va')),
          ]), key: const ValueKey('elige_tipo'), dibujo: _Muestra(elegido));
}

/// Tantas cartitas como te dan en cada tipo.
class _Muestra extends StatelessWidget {
  const _Muestra(this.t);
  final Tipo t;
  @override
  Widget build(BuildContext context) {
    final l = switch (t) { Tipo.texas => const [48, 45], Tipo.cinco => const [32, 37, 40, 47, 48], Tipo.omaha => const [48, 49, 44, 45], Tipo.corta => const [16, 21], Tipo.pina => const [36, 41, 44], Tipo.mixta => const [48, -1] };
    return SizedBox(width: 48, height: 42, child: Stack(children: [for (final (k, c) in l.indexed) Positioned(left: k * 18 / (l.length - 1), child: Naipe(c, ancho: 30, alto: 42, abanico: true, sombra: k > 0))]));
  }
}

/// De qué va un tipo y las diez manos, de más a menos.
Future<void> ensenaManos(BuildContext context, [Tipo tipo = Tipo.texas]) => _hoja<void>(context, [
      Text(tipo.nombre, style: _l(21, p: FontWeight.w600)),
      const SizedBox(height: 6),
      Text(tipo.texto, style: _l(15)),
      const SizedBox(height: 18),
      Text('Qué gana a qué', style: _l(17, p: FontWeight.w600)),
      const SizedBox(height: 2),
      Text('Arriba, la que gana a todas.', style: _l(15, c: _gris)),
      const SizedBox(height: 10),
      for (final (t, c) in [
        ('Escalera real', [49, 45, 41, 37, 33]),
        ('Escalera de color', [32, 28, 24, 20, 16]),
        ('Póker', [36, 37, 38, 39, 21]),
        if (tipo == Tipo.corta) ('Color', [50, 38, 26, 22, 18]),
        ('Full', [44, 45, 46, 20, 21]),
        if (tipo != Tipo.corta) ('Color', [50, 38, 26, 14, 2]),
        ('Escalera', [32, 29, 26, 23, 17]),
        ('Trío', [24, 25, 26, 45, 19]),
        ('Dobles parejas', [40, 41, 16, 17, 27]),
        ('Pareja', [36, 39, 29, 22, 19]),
        ('Carta alta', [48, 37, 26, 23, 16]),
      ])
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [Expanded(child: Text(t, style: _l(15))), for (final x in c) Padding(padding: const EdgeInsets.only(left: 3), child: Naipe(x, ancho: 31, alto: 43))]),
        ),
      const SizedBox(height: 14),
      _Tecla('Entendido', () => Navigator.pop(context), key: const ValueKey('entendido'), clara: true),
    ]);

// ---------------------------------------------------------------- Sentarse

class PoquerPantalla extends StatefulWidget {
  const PoquerPantalla({super.key, required this.memoria, this.azar});
  final Memoria memoria;
  final Random? azar;
  @override
  State<PoquerPantalla> createState() => _PoquerPantallaState();
}

class _PoquerPantallaState extends State<PoquerPantalla> {
  Memoria get m => widget.memoria;
  late final _nombre = TextEditingController(text: Yo.nombreEn(m));
  late Tipo _tipo = Tipo.values[m.numero('poquer_tipo', 0).clamp(0, Tipo.values.length - 1)];
  late int _c = m.numero('poquer_cara', 0), _rivales = m.numero('poquer_rivales', 5).clamp(1, 5);
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Yo get _yo => Yo.de(m, _nombre.text);

  /// Quien no ha jugado nunca empieza con consejos. Se cambia cuando se quiera.
  Ayuda get _ayuda => Ayuda.values[m.numero('poquer_ayuda', m.numero('poquer_jugadas', 0) == 0 ? 2 : 0).clamp(0, 2)];
  Nivel get _nivel => Nivel.values[m.numero('poquer_nivel', m.numero('poquer_jugadas', 0) == 0 ? 0 : 1).clamp(0, 2)];
  Ritmo get _ritmo => Ritmo.values[m.numero('poquer_ritmo', 1).clamp(0, 1)];

  Future<void> _abre(Silla s, [String? codigo]) async {
    toque();
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Partida(silla: s, memoria: m, codigo: codigo)));
    if (mounted) setState(() => _error = null);
  }

  void _guarda(String? x) => m.guarda('poquer', x);
  void _elige(Tipo t) {
    m.ponNumero('poquer_tipo', t.index);
    setState(() => _tipo = t);
  }

  void _solo() {
    // Lo elegido la primera vez se queda, aunque luego haya partidas jugadas.
    m
      ..ponNumero('poquer_ayuda', _ayuda.index)
      ..ponNumero('poquer_nivel', _nivel.index);
    _abre(Anfitrion(_yo, rivales: _rivales, tipo: _tipo, azar: widget.azar, alGuardar: _guarda, nivel: _nivel, dura: _ritmo, ayuda: _ayuda)..empieza());
  }

  Future<void> _reune(Plan p) async {
    toque();
    final a = await Navigator.push<Anfitrion>(context, MaterialPageRoute(builder: (_) => Corro(memoria: m, plan: p, tipo: _tipo, nombre: _nombre.text.trim(), cara: _c, azar: widget.azar, alGuardar: _guarda)));
    if (a != null && mounted) await _abre(a..empieza());
  }

  Future<void> _normas() => _hoja<void>(context, [
        StatefulBuilder(builder: (context, pinta) {
          void pon(String k, int n) {
            m.ponNumero('poquer_$k', n);
            pinta(() {});
            setState(() {});
          }

          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const _Rotulo('Cuántos rivales'),
            _Numeros(1, 5, _rivales, 'rivales', (n) {
              _rivales = n;
              pon('rivales', n);
            }),
            const SizedBox(height: 24),
            const _Rotulo('Cuánto te ayudo'),
            _Opciones(Ayuda.values, _ayuda, (x) => x.nombre, 'ayuda', (x) => pon('ayuda', x.index)),
            _Nota(_ayuda.texto),
            const _Rotulo('Cómo juegan'),
            _Opciones(Nivel.values, _nivel, (x) => x.nombre, 'nivel', (x) => pon('nivel', x.index)),
            _Nota(_nivel.texto),
            const _Rotulo('Cuánto dura'),
            _Opciones(Ritmo.values, _ritmo, (x) => x.nombre, 'ritmo', (x) => pon('ritmo', x.index)),
            _Nota(_ritmo.texto),
            const _Rotulo('La mesa'),
            _Manteles(mantelEn(m), (x) => pon('mantel', x.index)),
            const SizedBox(height: 22),
            _Tecla('Listo', () => Navigator.pop(context), key: const ValueKey('listo'), clara: true),
          ]);
        }),
      ]);

  void _sigue() {
    try {
      _abre(Anfitrion.sigue(_yo, jsonDecode(m.aMedias('poquer')!) as Mensaje, alGuardar: _guarda));
    } catch (_) {
      _guarda(null);
      setState(() => _error = 'Esa partida no se puede recuperar.');
    }
  }

  bool _conNombre() {
    if (_nombre.text.trim().isNotEmpty) return true;
    setState(() => _error = 'Escribe tu nombre para que sepan quién eres.');
    return false;
  }

  Future<void> _mesa() async {
    if (!_conNombre()) return;
    final r = await redes();
    if (!mounted) return;
    if (r.isEmpty) return setState(() => _error = 'No estás en ninguna wifi. Conéctate a una o comparte la de tu móvil.');
    final a = Anfitrion(_yo, tipo: _tipo, dura: _ritmo, nivel: _nivel, ayuda: _ayuda);
    try {
      await a.abre();
    } catch (_) {
      a.dispose();
      if (mounted) setState(() => _error = 'No se ha podido abrir la mesa. Prueba otra vez en unos segundos.');
      return;
    }
    if (!mounted) return a.dispose();
    await _abre(a, codigoDe(r.first));
  }

  Future<void> _une() async {
    if (!_conNombre()) return;
    final a = await Navigator.push<InternetAddress>(context, MaterialPageRoute(builder: (_) => const Buscar()));
    if (a != null && mounted) await _abre(Invitado(_yo, a, quiere: _ayuda));
  }

  /// Tu nombre y tu cara, los que ve el resto de la mesa.
  Future<void> _quien() async {
    await _hoja<void>(context, [
      StatefulBuilder(
        builder: (context, pinta) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const _Rotulo('Cómo te llamas'),
          TextField(
            key: const ValueKey('nombre'),
            controller: _nombre,
            maxLength: 12,
            textCapitalization: TextCapitalization.words,
            cursorColor: Colors.white,
            style: _l(20, p: FontWeight.w500),
            decoration: InputDecoration(hintText: 'Tu nombre', hintStyle: _l(20, c: _gris), counterText: '', filled: true, fillColor: _panel, contentPadding: const EdgeInsets.all(16), border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none)),
          ),
          const SizedBox(height: 24),
          const _Rotulo('Tu cara'),
          Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < cuantasCaras; i++)
              Semantics(
                button: true,
                selected: i == _c,
                label: 'Cara ${i + 1}',
                child: InkResponse(
                  key: ValueKey('cara$i'),
                  onTap: () {
                    m.ponNumero('poquer_cara', i);
                    pinta(() => _c = i);
                  },
                  child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(shape: BoxShape.circle, color: i == _c ? _panel : null, border: Border.all(width: 2, color: i == _c ? _limon : const Color(0x00000000))), child: _cara(i, 48)),
                ),
              ),
          ]),
          const SizedBox(height: 24),
          _Tecla('Listo', () => Navigator.pop(context), key: const ValueKey('listo'), clara: true),
        ]),
      ),
    ]);
    m.guarda('poquer_nombre', _nombre.text.trim());
    if (mounted) setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final van = m.numero('poquer_jugadas', 0), nueva = _hechas(m) == 0 && van == 0, medias = m.aMedias('poquer') != null;
    final aprende = _Aprende(memoria: m, alVolver: () => setState(() {}));
    return Scaffold(
      backgroundColor: Colors.black,
      body: _Hueco(
        titulo: 'Póker',
        alVolver: () => Navigator.pop(context),
        extra: Semantics(button: true, label: 'Tu nombre y tu cara', child: InkResponse(key: const ValueKey('cara'), onTap: _quien, child: Padding(padding: const EdgeInsets.all(4), child: _cara(_c, 44)))),
        hijos: [
          if (_error case final e?) Padding(padding: const EdgeInsets.only(bottom: 16), child: Text(e, textAlign: TextAlign.center, style: _l(16, c: _limon))),
          if (nueva) ...[aprende, const SizedBox(height: 12)],
          Container(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            decoration: BoxDecoration(color: const Color(0xFF17171B), borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text('Contra la app', style: _l(20, p: FontWeight.w600))),
                if (van > 0) Text('${m.numero('poquer_ganadas', 0)} ganadas de $van', style: _l(15, c: _tenue)),
              ]),
              const SizedBox(height: 16),
              if (medias) ...[_Tecla('Seguir la partida', _sigue, key: const ValueKey('seguir'), alto: 60, clara: true), const SizedBox(height: 8)],
              _Tecla(medias ? 'Partida nueva' : 'Jugar ahora', _solo, key: const ValueKey('solo'), alto: 60, clara: !medias),
              const SizedBox(height: 4),
              TextButton(
                key: const ValueKey('normas'),
                style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48), padding: const EdgeInsets.symmetric(horizontal: 4)),
                onPressed: _normas,
                child: Row(children: [
                  Expanded(child: Text('$_rivales ${_rivales == 1 ? 'rival' : 'rivales'} · ${_nivel.nombre}', style: _l(15, c: _tenue))),
                  const SizedBox(width: 8),
                  Text('Cambiar', style: _l(15, p: FontWeight.w600)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          _Tipos(elegido: _tipo, alElegir: _elige),
          if (!nueva) ...[const SizedBox(height: 12), aprende],
          const SizedBox(height: 32),
          const _Rotulo('Con gente, en este móvil'),
          Row(children: [
            for (final p in Plan.values) ...[
              if (p.index > 0) const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  button: true,
                  label: p.nombre,
                  excludeSemantics: true,
                  child: Material(
                    color: _panel,
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: ValueKey('plan_${p.name}'),
                      onTap: () => _reune(p),
                      child: Padding(padding: const EdgeInsets.fromLTRB(8, 16, 8, 14), child: Column(children: [_gesto(p.dibujo, 40), const SizedBox(height: 10), FittedBox(fit: BoxFit.scaleDown, child: Text(p.nombre, style: _l(15, p: FontWeight.w600)))])),
                    ),
                  ),
                ),
              ),
            ],
          ]),
          const _Nota('El móvil pasa de mano en mano. Nadie ve las cartas de nadie.'),
          const SizedBox(height: 8),
          const _Rotulo('Cada persona con su móvil'),
          Row(children: [Expanded(child: _Tecla('Abrir mesa', _mesa, key: const ValueKey('abrir'))), const SizedBox(width: 8), Expanded(child: _Tecla('Unirme', _une, key: const ValueKey('unirme')))]),
          const _Nota('En la misma wifi, sin internet. Las fichas son de mentira.'),
        ],
      ),
    );
  }
}

/// Busca mesas abiertas en la wifi. Si no aparece, se entra con el código.
class Buscar extends StatefulWidget {
  const Buscar({super.key, this.con = _mesas, this.mias = redes});
  static Future<List<Hallada>> _mesas() => busca(puerto);
  final Future<List<Hallada>> Function() con;
  final Future<List<InternetAddress>> Function() mias;
  @override
  State<Buscar> createState() => _BuscarState();
}

class _BuscarState extends State<Buscar> {
  late final _r = Rastreador(con: widget.con, mias: widget.mias)..addListener(() => setState(() {}));

  @override
  void dispose() {
    _r.dispose();
    super.dispose();
  }

  Future<void> _codigo(String c) async {
    final a = await _r.codigo(c);
    if (a != null && mounted) Navigator.pop(context, a);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: _Hueco(titulo: 'Unirme', alVolver: () => Navigator.pop(context), hijos: [
          const SizedBox(height: 24),
          for (final h in _r.hay)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: _panel,
                borderRadius: BorderRadius.circular(22),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey('mesa_${h.nombre}'),
                  onTap: () => Navigator.pop(context, h.donde),
                  child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [_cara(h.cara, 48), const SizedBox(width: 14), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('La mesa de ${h.nombre}', style: _l(17, p: FontWeight.w500)), Text(h.empezada ? 'Ya han empezado' : '${h.cuantos} de $asientos en la mesa', style: _l(14, c: _gris))])), const Icon(Icons.arrow_forward_rounded, color: Colors.white)])),
                ),
              ),
            ),
          if (_r.hay.isEmpty) ...[
            if (!_r.sinRed) const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)),
            const SizedBox(height: 18),
            Text(_r.sinRed ? 'No estás en ninguna wifi. Conéctate a la misma que tus amigos, o a la que comparta uno de ellos desde su móvil.' : 'Buscando mesas en esta wifi…', textAlign: TextAlign.center, style: _l(15, c: _gris)),
          ],
          const Spacer(),
          const SizedBox(height: 30),
          Text('¿No aparece? Escribe el código de su pantalla', textAlign: TextAlign.center, style: _l(15, c: _gris)),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('escribe'),
            textAlign: TextAlign.center,
            maxLength: 4,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.characters,
            cursorColor: Colors.white,
            style: _l(30, p: FontWeight.w500).copyWith(letterSpacing: 10),
            decoration: InputDecoration(counterText: '', filled: true, fillColor: _panel, border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none)),
            onChanged: _codigo,
          ),
          if (_r.error case final e?) Padding(padding: const EdgeInsets.only(top: 12), child: Text(e, textAlign: TextAlign.center, style: _l(15, c: _limon))),
          const SizedBox(height: 40),
        ]),
      );
}
