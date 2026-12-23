/// Pantallas de Pólvora: elegir partida, tablero, tienda y final.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'diseno.dart' show golpe, toque;
import 'memoria.dart';
import 'polvora_escena.dart';
import 'polvora_reglas.dart';
import 'sonido.dart';

const _reglas = [
  'Ganas si dejas al otro sin piezas. Aquí el rey es una pieza más.',
  'Las piezas se mueven como en el ajedrez. Comer es disparar: el tirador mata y ocupa la casilla.',
  'Peón: avanza de frente y dispara en diagonal. Al llegar al fondo se convierte en dama.\nCaballo: salta en L.\nAlfil: en diagonal.\nTorre: en línea recta.\nDama: en todas direcciones.\nRey: una casilla, hacia donde quiera.',
  'Un barril explota si le disparas y alcanza a las ocho casillas de alrededor, también a los tuyos.',
  'Si pasan diez turnos sin bajas, el suelo empieza a caer. Las casillas agrietadas son las próximas: siempre lo verás venir. Una baja apaga la mecha.',
  'Los refuerzos que tengas en el banquillo entran en tus dos primeras filas. Gastan turno.',
  'Entre rondas compras cartuchos, que cambian las reglas a tu favor, y tiras de la máquina para conseguir piezas.',
];
const _nombresDuo = ['Rojos', 'Turquesas'];

/// Marco propio de Pólvora: fondo de noche y letra de píxeles que no crece hasta romper el tablero.
class _Marco extends StatelessWidget {
  const _Marco({required this.titulo, required this.child, this.extra});
  final String titulo;
  final Widget child;
  final Widget? extra;
  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: Scaffold(
          backgroundColor: noche,
          body: CustomPaint(
            painter: const Desierto(),
            child: SafeArea(
              child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(children: [
                  Row(children: [
                    IconButton(tooltip: 'Volver', onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back, color: hueso)),
                    Expanded(child: Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: px(20))),
                    ?extra,
                    IconButton(tooltip: 'Cómo se juega', onPressed: () => _hoja(context, 'Cómo se juega', [for (final r in _reglas) Padding(padding: const EdgeInsets.only(top: 12), child: Text(r, style: px(17)))]), icon: const Icon(Icons.help_outline, color: hueso)),
                  ]),
                  Expanded(child: child),
                ]),
              ),
            ),
          ),
          ),
        ),
      );
}

Future<void> _hoja(BuildContext context, String titulo, List<Widget> l) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: noche2,
      shape: const RoundedRectangleBorder(),
      builder: (x) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(titulo, style: px(26, color: oro)),
            ...l,
            const SizedBox(height: 20),
            BotonPixel('Entendido', () => Navigator.pop(x), key: const ValueKey('entendido')),
          ]),
        ),
      ),
    );

/// Botón cuadrado con canto, que se hunde al tocarlo.
class BotonPixel extends StatefulWidget {
  const BotonPixel(this.t, this.alTocar, {super.key, this.moneda = false, this.color = oro, this.alto = 52, this.letra = 20});
  final String t;
  final VoidCallback? alTocar;
  final Color color;
  final double alto, letra;

  /// Con el dibujo de una moneda detrás del texto.
  final bool moneda;
  @override
  State<BotonPixel> createState() => _BotonPixelState();
}

class _BotonPixelState extends State<BotonPixel> {
  bool _hundido = false;
  @override
  Widget build(BuildContext context) {
    final vale = widget.alTocar != null, c = vale ? widget.color : const Color(0xFF3A3658);
    return Semantics(
      button: true,
      enabled: vale,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: vale ? (_) => setState(() => _hundido = true) : null,
        onTapCancel: () => setState(() => _hundido = false),
        onTapUp: vale ? (_) => setState(() => _hundido = false) : null,
        onTap: widget.alTocar,
        child: Container(
          height: widget.alto,
          padding: EdgeInsets.only(top: _hundido ? 4 : 0),
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(color: c, border: Border(bottom: BorderSide(color: Color.lerp(c, Colors.black, .4)!, width: _hundido ? 1 : 5), top: BorderSide(color: Color.lerp(c, Colors.white, .4)!, width: 2))),
            child: FittedBox(
              child: Row(children: [
                Text(widget.t, style: px(widget.letra, color: !vale ? const Color(0xFFA9A3C9) : (c.computeLuminance() > .25 ? noche : hueso))),
                if (widget.moneda) Opacity(opacity: vale ? 1 : .4, child: const Estampa('moneda', 30)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Caja extends StatelessWidget {
  const _Caja({required this.child, this.borde = const Color(0xFF453F6E), this.margen = 10});
  final Widget child;
  final Color borde;
  final double margen;
  @override
  Widget build(BuildContext context) => Container(padding: EdgeInsets.all(margen), decoration: BoxDecoration(color: noche2, border: Border.all(color: borde, width: 3)), child: child);
}

// ---------------------------------------------------------------- Elegir partida

class PolvoraPantalla extends StatefulWidget {
  const PolvoraPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<PolvoraPantalla> createState() => _PolvoraPantallaState();
}

class _PolvoraPantallaState extends State<PolvoraPantalla> {
  late int nivel = widget.memoria.numero('polvora_nivel', 1);
  Memoria get m => widget.memoria;

  Future<void> _abre(String k, Partida Function() nueva) async {
    toque('palanca');
    Partida? p;
    if (m.aMedias(k) case final s?) {
      try {
        p = Partida.deJson(jsonDecode(s) as Map<String, dynamic>);
      } catch (_) {
        m.guarda(k, null);
      }
    }
    if (p case final antes?) {
      final sigue = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: noche2,
        shape: const RoundedRectangleBorder(),
        builder: (x) => MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.25,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Tienes una partida a medias', style: px(22, color: oro)),
                const SizedBox(height: 6),
                Text(antes.duelo ? 'Vais ${antes.victorias[0]} a ${antes.victorias[1]}.' : 'Tablero ${antes.ronda + 1} de ${tableros.length}, dificultad ${dificultades[antes.nivel].toLowerCase()}.', style: px(17)),
                const SizedBox(height: 16),
                BotonPixel('Seguir', () => Navigator.pop(x, true), key: const ValueKey('seguir')),
                const SizedBox(height: 10),
                BotonPixel('Empezar de cero', () => Navigator.pop(x, false), key: const ValueKey('de_cero'), color: const Color(0xFF5B4FA0)),
              ]),
            ),
          ),
        ),
      );
      if (sigue == null || !mounted) return;
      if (!sigue) p = null;
    }
    if (!mounted) return;
    final q = p ?? nueva();
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PolvoraJuego(partida: q, memoria: m, clave: k)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final mejor = m.estrellas('polvora', nivel);
    Widget modo(String k, String t, String sub, Color c, List<(String, int)> l, VoidCallback f) => Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            button: true,
            child: GestureDetector(
              key: ValueKey(k),
              onTap: f,
              child: _Caja(
                borde: c,
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: px(22, color: c)), Text(sub, style: px(16))]),
                  ),
                  for (final (s, b) in l) Estampa(s, 48, bando: b),
                ]),
              ),
            ),
          ),
        );
    return _Marco(
      titulo: '',
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const _Rotulo(),
          Text('Ajedrez a tiros', textAlign: TextAlign.center, style: px(20, color: cian)),
          const SizedBox(height: 8),
          modo('duo', 'Duelo entre dos', 'Un móvil, dos personas. Gana quien llegue a tres.', sangre, const [('torre', 0), ('torre', 1)], () => _abre('polvora_duo', () => Partida.duelo(personas: 2))),
          modo('contra', 'Duelo contra la app', 'Las mismas armas para los dos. A tres rondas.', cian, const [('dama', 1)], () => _abre('polvora_contra', () => Partida.duelo(personas: 1, nivel: nivel))),
          modo('asalto', 'Asalto', mejor == 0 ? 'Nueve tableros y tres jefes. Unos quince minutos.' : (mejor >= tableros.length ? '¡Completado en ${dificultades[nivel].toLowerCase()}!' : 'Tu récord: $mejor de ${tableros.length} tableros'), oro, const [('peon', 0), ('barril', 0)], () => _abre('polvora_asalto', () => Partida.asalto(nivel: nivel))),
          const SizedBox(height: 20),
          Text('Cómo juega la app', style: px(18)),
          const SizedBox(height: 8),
          Row(children: [
            for (final (i, d) in dificultades.indexed)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i < 3 ? 6 : 0),
                  child: Semantics(
                    selected: i == nivel,
                    child: BotonPixel(d, () {
                      toque('paso');
                      m.ponNumero('polvora_nivel', i);
                      setState(() => nivel = i);
                    }, key: ValueKey('nivel$i'), color: i == nivel ? oro : const Color(0xFF453F6E), alto: 48, letra: 17),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 8),
          Text(const ['Para aprender: se equivoca de vez en cuando.', 'Ve dos jugadas por delante.', 'Ve tres y perdona poco.', 'Ve cinco. No regala nada.'][nivel], style: px(16, color: const Color(0xFFC9C3E6))),
        ]),
      ),
    );
  }
}

class _Rotulo extends StatelessWidget {
  const _Rotulo();
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Estampa('peon', 60),
        const SizedBox(width: 6),
        Flexible(
          child: FittedBox(
            child: Stack(children: [
              Transform.translate(offset: const Offset(0, 5), child: Text('PÓLVORA', textScaler: TextScaler.noScaling, style: px(56, color: const Color(0xFF8C1F2B)))),
              Text('PÓLVORA', textScaler: TextScaler.noScaling, style: px(56, color: oro)),
            ]),
          ),
        ),
        const SizedBox(width: 6),
        Transform.flip(flipX: true, child: const Estampa('peon', 60, bando: 1)),
      ]);
}

// ---------------------------------------------------------------- Partida

Jugada _calcula((Arena, Cabeza) x) => piensa(x.$1, x.$2, Random());

class PolvoraJuego extends StatefulWidget {
  const PolvoraJuego({super.key, required this.partida, required this.memoria, required this.clave});
  final Partida partida;
  final Memoria memoria;
  final String clave;

  /// En las pruebas se piensa en el mismo hilo.
  static bool enHilo = true;
  @override
  State<PolvoraJuego> createState() => _PolvoraJuegoState();
}

class _PolvoraJuegoState extends State<PolvoraJuego> with TickerProviderStateMixin {
  Partida get p => widget.partida;
  late final Escena escena = Escena(this)..velocidad = _rapido ? 2 : 1;
  late bool _rapido = widget.memoria.numero('polvora_rapido', 0) == 1;

  /// Pieza elegida: casilla, o `-1 - n` para el refuerzo n.
  int? sel;
  Jugada? ultima;
  bool ocupada = false, _cartel = false;
  List<Jugada> _posibles = [];
  Map<int, bool> _destinos = {};
  Set<int> _avisos = {};

  @override
  void initState() {
    super.initState();
    if (p.fase == Fase.juega && p.arena.ganador != null) _cierra();
    _entra();
  }

  @override
  void dispose() {
    escena.dispose();
    super.dispose();
  }

  void _guarda() => widget.memoria.guarda(widget.clave, p.fase == Fase.fin ? null : jsonEncode(p.aJson()));

  /// Empieza a mostrar la fase en la que está la partida.
  void _entra() {
    escena.pon(p.arena);
    _guarda();
    if (p.fase == Fase.coloca && p.esJefe) WidgetsBinding.instance.addPostFrameCallback((_) => _seBusca());
    _prepara();
  }

  void _prepara() {
    sel = null;
    _destinos = {};
    if (p.fase != Fase.juega || p.arena.ganador != null) return;
    _posibles = p.arena.jugadas;
    _avisos = p.persona(p.arena.turno) ? p.arena.amenazadas(p.arena.turno) : {};
    if (!p.persona(p.arena.turno)) {
      unawaited(_app());
    } else if (_posibles.first == pasar) {
      unawaited(_pasa());
    }
  }

  Future<void> _pasa() async {
    ocupada = true;
    escena.letrero((p.arena.ancho - 1) / 2, (p.arena.alto - 1) / 2, 'Sin jugadas', hueso);
    await escena.espera(900);
    if (mounted) await _juega(pasar);
  }

  Future<void> _app() async {
    ocupada = true;
    await null;
    if (!mounted) return;
    final r = Stopwatch()..start(), datos = (p.arena, p.cabeza);
    final m = PolvoraJuego.enHilo ? await compute(_calcula, datos) : _calcula(datos);
    if (!mounted) return;
    // Un respiro para que se vea qué has hecho tú antes de su respuesta.
    final falta = 380 - r.elapsedMilliseconds;
    if (falta > 0) await escena.espera(falta);
    if (mounted) await _juega(m);
  }

  Future<void> _juega(Jugada m) async {
    final ev = <Evento>[], quien = p.arena.turno, fin = p.arena.juega(m, ev);
    p.arena = fin;
    _guarda();
    setState(() {
      ocupada = true;
      sel = null;
      _destinos = {};
      _avisos = {};
      ultima = m.$1 >= 0 && m != pasar ? m : (m == pasar ? null : (m.$2, m.$2));
    });
    await escena.representa(ev, fin, quien);
    if (!mounted) return;
    if (fin.ganador case final g?) {
      Sonido.toca(p.persona(g) ? 'gana8' : 'pierde8');
      setState(() => _cartel = true);
      return;
    }
    setState(() {
      ocupada = false;
      _prepara();
    });
  }

  void _cierra() {
    final g = p.arena.ganador!;
    p.cierra();
    if (!p.duelo && g == 0) widget.memoria.gana('polvora', p.nivel, p.ronda + 1);
    if (p.duelo && p.personas == 1 && p.fase == Fase.fin) widget.memoria.ponNumero(g == 0 ? 'polvora_v' : 'polvora_d', widget.memoria.numero(g == 0 ? 'polvora_v' : 'polvora_d', 0) + 1);
  }

  void _trasCartel() {
    toque('paso');
    setState(() {
      _cierra();
      _cartel = false;
      ocupada = false;
      ultima = null;
      escena.nuevaRonda();
      _entra();
    });
  }

  void _elige(int? i) {
    sel = i;
    _destinos = {};
    if (i == null) return;
    for (final m in _posibles) {
      if (m.$1 != i) continue;
      final n = p.arena.juega(m);
      _destinos[m.$2] = n.ganador == null && n.amenazadas(p.arena.turno).contains(m.$2);
    }
  }

  void _toca(int i) {
    if (ocupada) {
      escena.prisa = 4;
      return;
    }
    if (p.fase == Fase.coloca) {
      setState(() {
        if (sel case final s?) {
          if (s != i && p.intercambia(s, i)) {
            toque('paso');
            escena.pon(p.arena);
            _guarda();
          }
          sel = null;
        } else if (p.arena.tab[i] != 0 && p.arena.tab[i] != barril && bandoDe(p.arena.tab[i]) == p.quien) {
          toque('paso');
          sel = i;
        }
      });
      return;
    }
    final c = p.arena.tab[i];
    if (sel != null && _destinos.containsKey(i)) {
      unawaited(_juega((sel!, i)));
    } else {
      setState(() => _elige(c != 0 && c != barril && bandoDe(c) == p.arena.turno && sel != i ? i : null));
      if (sel != null) toque('paso');
    }
  }

  void _refuerzo(int b, int n) {
    if (ocupada || p.fase != Fase.juega || p.arena.turno != b) return;
    toque('paso');
    setState(() => _elige(sel == -1 - n ? null : -1 - n));
  }

  void _listo() {
    toque('palanca');
    setState(() {
      sel = null;
      p.listo();
      _guarda();
      _prepara();
    });
  }

  Future<void> _seBusca() async {
    if (!mounted) return;
    final j = p.jefe;
    golpe('bum');
    await showDialog<void>(
      context: context,
      builder: (x) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Dialog(
          backgroundColor: Colors.transparent,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 1, end: 0),
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            builder: (_, k, w) => Transform.rotate(angle: -.03 - k * .3, child: Transform.scale(scale: 1 + k * .8, child: w)),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: arena1, border: Border.all(color: tierra, width: 5)),
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('SE BUSCA', style: px(38, color: const Color(0xFF6B2A1A))),
                  Estampa(j.ejercito.last.name, 110, bando: 1),
                  Text(j.nombre, style: px(28, color: noche)),
                  Text('«${j.frase}»', textAlign: TextAlign.center, style: px(17, color: const Color(0xFF6B2A1A))),
                  const SizedBox(height: 10),
                  for (final c in p.cartuchos[1]) Padding(padding: const EdgeInsets.only(top: 8), child: _Linea(c, color: noche, ajeno: true)),
                  const SizedBox(height: 16),
                  BotonPixel('Que venga', () => Navigator.pop(x), key: const ValueKey('que_venga'), color: sangre),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _nombre(int b) => p.personas == 2 ? _nombresDuo[b] : (b == 0 ? 'Tú' : (p.esJefe ? p.jefe.nombre : 'La app'));

  String get _estado {
    final a = p.arena;
    if (p.fase == Fase.coloca) return p.personas == 2 ? '${_nombre(p.quien)}: cambiad de sitio lo que queráis' : 'Toca dos casillas para cambiarlas de sitio';
    if (a.ganador != null) return '';
    if (!p.persona(a.turno)) return '${_nombre(1)} apunta…';
    if (sel case final s?) {
      final q = s < 0 ? a.reservas[a.turno][-1 - s] : a.tab[s];
      if (_destinos.isEmpty) return '${fichaDe(q).nombre}: no puede moverse';
      return s < 0 ? '${fichaDe(q).nombre}: elige dónde entra' : '${fichaDe(q).nombre}: en rojo, donde podrían darte';
    }
    if (_avisos.isNotEmpty) return '¡Ojo! Te ${_avisos.length == 1 ? 'apuntan a una pieza' : 'apuntan a ${_avisos.length} piezas'}';
    return p.personas == 2 ? 'Turno: ${_nombre(a.turno)}' : 'Te toca';
  }

  @override
  Widget build(BuildContext context) {
    final titulo = p.duelo ? 'Duelo · ${p.victorias[0]} a ${p.victorias[1]}' : '${p.zona} · ${p.ronda + 1} de ${tableros.length}';
    if (p.fase == Fase.fin) return _Marco(titulo: titulo, child: _Final(p: p, nombre: _nombre, otra: () => Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => PolvoraJuego(partida: p.duelo ? Partida.duelo(personas: p.personas, nivel: p.nivel) : Partida.asalto(nivel: p.nivel), memoria: widget.memoria, clave: widget.clave)))));
    if (p.fase == Fase.tienda) {
      return _Marco(
        titulo: titulo,
        child: _Tienda(
          key: ValueKey('tienda${p.ronda}${p.quien}'),
          p: p,
          nombre: p.personas == 2 ? _nombre(p.quien) : null,
          guarda: _guarda,
          sigue: () => setState(() {
            p.sigue();
            _entra();
          }),
        ),
      );
    }
    final a = p.arena, cara = p.personas == 2;
    return _Marco(
      titulo: titulo,
      extra: IconButton(
        tooltip: _rapido ? 'Animaciones rápidas' : 'Animaciones normales',
        onPressed: () => setState(() {
          _rapido = !_rapido;
          escena.velocidad = _rapido ? 2 : 1;
          widget.memoria.ponNumero('polvora_rapido', _rapido ? 1 : 0);
        }),
        icon: Icon(Icons.fast_forward, color: _rapido ? cian : const Color(0xFF8A84AE)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
        child: Column(children: [
          RotatedBox(quarterTurns: cara ? 2 : 0, child: _Banda(p: p, b: 1, nombre: _nombre(1), sel: a.turno == 1 ? sel : null, alTocar: (n) => _refuerzo(1, n), cartel: p.esJefe ? _seBusca : null)),
          const SizedBox(height: 6),
          Expanded(
            child: LayoutBuilder(builder: (context, k) {
              final u = min(k.maxWidth / a.ancho, k.maxHeight / (a.alto + .25)).floorToDouble();
              return Center(
                child: SizedBox(
                  width: u * a.ancho,
                  height: u * (a.alto + .2),
                  child: Stack(clipBehavior: Clip.none, children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      width: u * a.ancho,
                      height: u * a.alto,
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: TableroPintor(escena, sel: sel != null && sel! >= 0 ? sel : null, destinos: _destinos, avisos: _avisos, grietas: a.mecha <= 6 || a.caidas > 0 ? a.agrietadas.toSet() : const {}, urgente: a.mecha <= 2, ultima: ultima, zona: p.fase == Fase.coloca ? {for (var i = 0; i < a.tab.length; i++) if (p.quien == 0 ? i ~/ a.ancho >= a.alto - 2 : i ~/ a.ancho < 2) i} : const {}),
                        ),
                      ),
                    ),
                    for (var i = 0; i < a.tab.length; i++)
                      Positioned(
                        left: i % a.ancho * u,
                        top: i ~/ a.ancho * u,
                        width: u,
                        height: u,
                        child: Semantics(
                          button: true,
                          label: _voz(i),
                          child: GestureDetector(key: ValueKey('c$i'), behavior: HitTestBehavior.opaque, onTap: () => _toca(i)),
                        ),
                      ),
                    if (_cartel) Positioned.fill(child: Center(child: _cartelRonda())),
                  ]),
                ),
              );
            }),
          ),
          const SizedBox(height: 4),
          _Mecha(a),
          const SizedBox(height: 6),
          if (p.fase == Fase.coloca) ...[
            Text(_estado, textAlign: TextAlign.center, style: px(17)),
            const SizedBox(height: 6),
            BotonPixel(cara ? 'Listo, ${_nombre(p.quien)}' : '¡A jugar!', _listo, key: const ValueKey('listo')),
          ] else
            Semantics(liveRegion: true, child: Text(_estado, maxLines: 1, overflow: TextOverflow.ellipsis, style: px(18, color: _avisos.isNotEmpty && sel == null ? sangre : hueso))),
          const SizedBox(height: 6),
          _Banda(p: p, b: 0, nombre: _nombre(0), sel: a.turno == 0 ? sel : null, alTocar: (n) => _refuerzo(0, n)),
        ]),
      ),
    );
  }

  String _voz(int i) {
    final a = p.arena, c = a.tab[i], donde = 'fila ${a.alto - i ~/ a.ancho}, columna ${i % a.ancho + 1}';
    if (a.hueco(i)) return 'Hueco, $donde';
    final que = c == 0 ? 'Vacía' : (c == barril ? 'Barril' : '${fichaDe(c).nombre} de ${_nombre(bandoDe(c))}${conChaleco(c) ? ' con chaleco' : ''}');
    return '$que, $donde${_destinos.containsKey(i) ? ', puedes ir' : ''}';
  }

  Widget _cartelRonda() {
    final g = p.arena.ganador!, bien = p.persona(g);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .2, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (_, k, w) => Transform.scale(scale: k, child: w),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: noche, border: Border.all(color: bien ? oro : sangre, width: 4)),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(p.personas == 2 ? 'Ganan ${_nombre(g)}' : (bien ? '¡Limpio!' : 'Has caído'), style: px(34, color: bien ? oro : sangre)),
            Text(p.arena.bajas[g] == 1 ? 'Una baja' : '${p.arena.bajas[g]} bajas', style: px(18)),
            const SizedBox(height: 12),
            SizedBox(width: 200, child: BotonPixel('Seguir', _trasCartel, key: const ValueKey('ronda'))),
          ]),
        ),
      ),
    );
  }
}

/// La mecha: cuánto falta para que caiga el suelo.
class _Mecha extends StatelessWidget {
  const _Mecha(this.a);
  final Arena a;
  @override
  Widget build(BuildContext context) {
    final n = a.mecha, k = n <= 2 ? sangre : (n <= 6 ? oro : const Color(0xFF8A84AE));
    return Semantics(
      label: 'El suelo cae en $n turnos',
      excludeSemantics: true,
      child: Row(children: [
        Text(n <= 6 || a.caidas > 0 ? 'El suelo cae en $n' : 'Mecha', style: px(15, color: k)),
        const SizedBox(width: 8),
        for (var i = 0; i < Arena.mechaLarga; i++) Expanded(child: Container(height: i == n - 1 ? 10 : 6, margin: const EdgeInsets.only(right: 3), color: i == n - 1 ? (n <= 2 ? sangre : const Color(0xFFFF9A3C)) : (i < n ? const Color(0xFFC9A06A) : noche2))),
      ]),
    );
  }
}

/// Un bando: nombre, piezas que le quedan, cartuchos y refuerzos.
class _Banda extends StatelessWidget {
  const _Banda({required this.p, required this.b, required this.nombre, required this.sel, required this.alTocar, this.cartel});
  final Partida p;
  final int b;
  final String nombre;
  final int? sel;
  final void Function(int) alTocar;
  final VoidCallback? cartel;

  @override
  Widget build(BuildContext context) {
    final r = p.arena.reservas[b], toca = p.fase == Fase.juega && p.arena.turno == b && p.arena.ganador == null, c = b == 0 ? sangre : cian;
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(color: noche2, border: Border.all(color: toca ? c : const Color(0xFF453F6E), width: 3)),
      child: Row(children: [
        Expanded(
          child: Semantics(
            button: true,
            child: GestureDetector(
              key: ValueKey('cartuchos$b'),
              behavior: HitTestBehavior.opaque,
              onTap: cartel ?? () => _hoja(context, 'Cartuchos de $nombre', p.cartuchos[b].isEmpty ? [Text('Ninguno todavía. Se consiguen entre rondas.', style: px(17))] : [for (final x in p.cartuchos[b]) Padding(padding: const EdgeInsets.only(top: 14), child: _Linea(x, ajeno: b == 1 && p.personas == 1))]),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(children: [
                    Text(nombre, style: px(17, color: c)),
                    const SizedBox(width: 8),
                    for (final x in p.cartuchos[b]) Padding(padding: const EdgeInsets.only(right: 4), child: Estampa(x.name, 22)),
                  ]),
                ),
              ),
            ),
          ),
        ),
        for (final (n, q) in r.indexed)
          Semantics(
            button: true,
            label: 'Refuerzo: ${fichaDe(q).nombre}',
            child: GestureDetector(
              key: ValueKey('refuerzo$b$n'),
              behavior: HitTestBehavior.opaque,
              onTap: () => alTocar(n),
              // Con muchos refuerzos se estrechan, para que quepan siempre.
              child: Container(width: r.length > 3 ? 34 : 44, height: 48, alignment: Alignment.center, color: toca && sel == -1 - n ? cian.withValues(alpha: .4) : null, child: Estampa(fichaDe(q).name, r.length > 3 ? 30 : 38, bando: b)),
            ),
          ),
      ]),
    );
  }
}

String _deOtro(String t) => t.replaceAllMapped(RegExp(r'\b(Tus|tus|Tu|tu|tuyos|tuya|te|Empiezas|Ganas)\b'), (m) => const {'Tus': 'Sus', 'tus': 'sus', 'Tu': 'Su', 'tu': 'su', 'tuyos': 'suyos', 'tuya': 'suya', 'te': 'le', 'Empiezas': 'Empieza', 'Ganas': 'Gana'}[m[0]]!);

class _Linea extends StatelessWidget {
  const _Linea(this.c, {this.color = hueso, this.ajeno = false});
  final Cartucho c;

  /// Si es del rival, el texto habla de «sus» piezas.
  final bool ajeno;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(5), color: noche, child: Estampa(c.name, 32)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(c.nombre, style: px(18, color: color == hueso ? oro : color)), Text(ajeno ? _deOtro(c.texto) : c.texto, style: px(16, color: color))])),
      ]);
}

// ---------------------------------------------------------------- Tienda

class _Tienda extends StatefulWidget {
  const _Tienda({super.key, required this.p, required this.nombre, required this.guarda, required this.sigue});
  final Partida p;
  final String? nombre;
  final VoidCallback guarda, sigue;
  @override
  State<_Tienda> createState() => _TiendaState();
}

class _TiendaState extends State<_Tienda> with SingleTickerProviderStateMixin {
  Partida get p => widget.p;
  late final AnimationController _giro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));

  /// Rodillos ya parados. Con la máquina quieta, tres.
  int parados = 3;

  @override
  void dispose() {
    _giro.dispose();
    super.dispose();
  }

  void _haz(VoidCallback f, [String sonido = 'moneda8']) {
    toque(sonido);
    setState(f);
    widget.guarda();
  }

  Future<void> _tira() async {
    _haz(p.tira, 'palanca');
    setState(() => parados = 0);
    // Cada rodillo se para solo al rato; tocar la máquina lo para antes.
    while (mounted && parados < 3) {
      final n = parados;
      await _giro.forward(from: 0).orCancel.catchError((_) {});
      if (mounted && parados == n) _para();
    }
  }

  void _para() {
    if (parados >= 3) return;
    setState(() => parados++);
    if (parados == 3 && p.gordo) {
      golpe('premio8');
    } else {
      golpe('tope');
    }
    _giro.stop();
  }

  @override
  Widget build(BuildContext context) {
    final yo = p.quien, mis = p.cartuchos[yo], elegir = p.salida.isNotEmpty && parados == 3;
    Widget titulo(String t, [String? sub]) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(t, style: px(20, color: oro)), const SizedBox(width: 10), if (sub != null) Expanded(child: Text(sub, textAlign: TextAlign.end, style: px(15, color: const Color(0xFFC9C3E6))))]),
        );
    return Column(children: [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text(widget.nombre == null ? 'La trastienda' : 'Compra ${widget.nombre}', style: px(26))),
              if (!p.duelo) ...[const Estampa('moneda', 34), Text('${p.dinero}', key: const ValueKey('dinero'), style: px(26, color: oro))],
            ]),
            if (p.duelo) Text(p.premios[1] > 0 ? 'Quien pierde la ronda elige primero y se lleva un cartucho de más.' : 'Una tirada para quien ganó la ronda.', style: px(16, color: const Color(0xFFC9C3E6))),
            const SizedBox(height: 10),
            _maquina(elegir),
            if (p.oferta.isNotEmpty && (!p.duelo || p.premios[1] > 0)) ...[
              titulo('Cartuchos', mis.length >= maxCartuchos ? 'Llevas cinco: tira uno para coger otro' : '${mis.length} de $maxCartuchos'),
              for (final c in p.oferta) _oferta(c),
              if (!p.duelo)
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(width: 190, child: BotonPixel('Otros tres · ${Partida.precioBaraja}', moneda: true, p.dinero >= Partida.precioBaraja ? () => _haz(p.rebaraja, 'palanca') : null, key: const ValueKey('rebaraja'), color: const Color(0xFF5B4FA0), alto: 48, letra: 17)),
                ),
            ],
            if (!p.duelo && p.caidos[0].isNotEmpty) ...[
              titulo('Enfermería', 'Recupera a quien cayó'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (i, f) in p.caidos[0].indexed)
                  _figura(f, 0, 'cura$i', '${Partida.cura(f)}', p.dinero >= Partida.cura(f) && !p.lleno ? () => _haz(() => p.curar(i)) : null),
              ]),
            ],
            titulo('Tu banda', 'Toca para cambiar entre tablero y banquillo'),
            _Caja(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Tablero ${p.ejercitos[yo].length} de ${Partida.maxTablero}', style: px(15)),
                Wrap(children: [for (final (i, f) in p.ejercitos[yo].indexed) _mia(f, yo, 'e$i', true)]),
                Text('Banquillo ${p.reservas[yo].length} de $maxReserva', style: px(15)),
                if (p.reservas[yo].isEmpty) const SizedBox(height: 46),
                Wrap(children: [for (final (i, f) in p.reservas[yo].indexed) _mia(f, yo, 'b$i', false)]),
              ]),
            ),
            if (mis.isNotEmpty) ...[
              titulo('Tus cartuchos'),
              for (final c in mis)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    Expanded(child: _Linea(c)),
                    const SizedBox(width: 8),
                    SizedBox(width: 92, child: BotonPixel(p.duelo ? 'Tirar' : 'Vender · 2', moneda: !p.duelo, () => _haz(() => p.tiraCartucho(c)), key: ValueKey('vende_${c.name}'), color: const Color(0xFF453F6E), alto: 48, letra: 15)),
                  ]),
                ),
            ],
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        child: BotonPixel(
          p.salida.isNotEmpty ? 'Elige una pieza' : 'Siguiente ronda',
          p.salida.isNotEmpty
              ? null
              : () {
                  toque('paso');
                  widget.sigue();
                },
          key: const ValueKey('siguiente'),
        ),
      ),
    ]);
  }

  Widget _maquina(bool elegir) {
    final girando = parados < 3, gratis = p.premios[0] > 0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: girando ? _para : null,
      child: Container(
        key: const ValueKey('maquina'),
        padding: const EdgeInsets.all(12),
        decoration: const BoxDecoration(color: Color(0xFF9C2436), border: Border(top: BorderSide(color: Color(0xFFFF7A6B), width: 4), bottom: BorderSide(color: Color(0xFF5C0F20), width: 8), left: BorderSide(color: Color(0xFF7A1728), width: 4), right: BorderSide(color: Color(0xFF7A1728), width: 4))),
        child: Column(children: [
          Text(
            girando ? 'Toca para parar' : (elegir ? (p.gordo ? '¡PREMIO! Te llevas dos' : 'Quédate con una') : (gratis ? 'Una tirada gratis' : 'Tira de la palanca')),
            style: px(20, color: oro),
          ),
          const SizedBox(height: 10),
          Row(children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Semantics(
                    button: elegir,
                    label: elegir ? p.salida[i].nombre : 'Rodillo ${i + 1}',
                    child: GestureDetector(
                      key: ValueKey('rodillo$i'),
                      onTap: elegir
                          ? () => _haz(() => p.elige(i))
                          : (girando ? _para : null),
                      child: AspectRatio(
                        aspectRatio: .86,
                        child: Container(
                          decoration: BoxDecoration(color: hueso, border: Border.all(color: elegir ? oro : const Color(0xFF3B0A15), width: 4)),
                          clipBehavior: Clip.hardEdge,
                          child: AnimatedBuilder(
                            animation: _giro,
                            builder: (_, _) => LayoutBuilder(builder: (_, k) {
                              final l = min(k.maxWidth, k.maxHeight);
                              if (i < parados) {
                                return Center(child: p.salida.isEmpty ? Text('?', style: px(l * .6, color: const Color(0xFFB98350))) : Estampa(p.salida[i].name, l * .9, bando: p.quien));
                              }
                              final v = _giro.value * 14 + i * 1.7 + parados * 3, n = v.floor(), r = v - n;
                              return Stack(children: [
                                for (final d in const [-1, 0, 1]) Positioned(left: 0, right: 0, top: (d + r) * k.maxHeight, height: k.maxHeight, child: Center(child: Estampa(Ficha.values[(n - d + i * 2) % 6].name, l * .9, bando: p.quien))),
                              ]);
                            }),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            _Palanca(activa: !girando && p.hayTirada, alTirar: _tira),
          ]),
          const SizedBox(height: 8),
          Text(
            elegir ? (p.lleno ? 'Estás al completo: sustituye a tu pieza más floja' : 'Toca la que quieras') : (gratis ? 'Siempre te llevas algo' : (p.duelo ? 'No te quedan tiradas' : 'Cada tirada, ${Partida.precioTirada} monedas. Siempre te llevas algo')),
            textAlign: TextAlign.center,
            style: px(15),
          ),
        ]),
      ),
    );
  }

  Widget _oferta(Cartucho c) {
    final gratis = p.premios[1] > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: _Caja(
        child: Row(children: [
          Expanded(child: _Linea(c)),
          const SizedBox(width: 8),
          SizedBox(width: 84, child: BotonPixel(gratis ? 'Gratis' : '${Partida.precio(c)}', moneda: !gratis, p.hayCartucho(c) ? () => _haz(() => p.compra(c)) : null, key: ValueKey('compra_${c.name}'), color: gratis ? cian : oro, alto: 48)),
        ]),
      ),
    );
  }

  Widget _figura(Ficha f, int b, String k, String pie, VoidCallback? alTocar) => Semantics(
        button: true,
        label: 'Recuperar ${f.nombre} por $pie',
        excludeSemantics: true,
        child: GestureDetector(
          key: ValueKey(k),
          onTap: alTocar,
          child: Opacity(opacity: alTocar == null ? .45 : 1, child: _Caja(margen: 4, borde: alTocar == null ? const Color(0xFF453F6E) : oro, child: Column(mainAxisSize: MainAxisSize.min, children: [Estampa(f.name, 42, bando: b), Row(mainAxisSize: MainAxisSize.min, children: [const Estampa('moneda', 18), Text(pie, style: px(16, color: oro))])]))),
        ),
      );

  Widget _mia(Ficha f, int b, String k, bool alBanquillo) => Semantics(
        button: true,
        label: '${f.nombre}, pasar al ${alBanquillo ? 'banquillo' : 'tablero'}',
        child: GestureDetector(
          key: ValueKey(k),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            var vale = false;
            setState(() => vale = p.cambia(f, alBanquillo: alBanquillo));
            if (vale) {
              toque('paso');
              widget.guarda();
            }
          },
          child: Padding(padding: const EdgeInsets.all(2), child: Estampa(f.name, 44, bando: b)),
        ),
      );
}

/// Se arrastra hacia abajo o se toca.
class _Palanca extends StatefulWidget {
  const _Palanca({required this.activa, required this.alTirar});
  final bool activa;
  final VoidCallback alTirar;
  @override
  State<_Palanca> createState() => _PalancaState();
}

class _PalancaState extends State<_Palanca> with SingleTickerProviderStateMixin {
  late final AnimationController _k = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
  @override
  void dispose() {
    _k.dispose();
    super.dispose();
  }

  Future<void> _tira() async {
    if (!widget.activa) return;
    widget.alTirar();
    await _k.animateTo(1, duration: const Duration(milliseconds: 120)).orCancel.catchError((_) {});
    if (mounted) await _k.reverse().orCancel.catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: widget.activa,
        label: 'Palanca',
        child: GestureDetector(
          key: const ValueKey('palanca'),
          behavior: HitTestBehavior.opaque,
          onTap: _tira,
          onVerticalDragUpdate: widget.activa ? (d) => _k.value += d.delta.dy / 70 : null,
          onVerticalDragEnd: widget.activa ? (_) => _k.value > .5 ? _tira() : _k.reverse() : null,
          child: SizedBox(width: 48, height: 104, child: AnimatedBuilder(animation: _k, builder: (_, _) => CustomPaint(painter: _PalancaPintor(_k.value, widget.activa)))),
        ),
      );
}

class _PalancaPintor extends CustomPainter {
  const _PalancaPintor(this.k, this.activa);
  final double k;
  final bool activa;
  @override
  void paint(Canvas c, Size z) {
    final q = Paint()..isAntiAlias = false;
    void caja(double x, double y, double w, double h, Color k) => c.drawRect(Rect.fromLTWH(x, y, w, h), q..color = k);
    final y = 12 + k * 64, eje = z.height * .56;
    caja(8, eje - 14, 20, 28, const Color(0xFF5B6478));
    caja(8, eje - 14, 20, 4, const Color(0xFF9AA5B8));
    caja(18, min(y, eje), 8, (y - eje).abs(), const Color(0xFF9AA5B8));
    caja(24, min(y, eje), 2, (y - eje).abs(), const Color(0xFF5B6478));
    final r = activa ? oro : const Color(0xFF8A84AE);
    caja(10, y - 8, 24, 16, r);
    caja(14, y - 12, 16, 24, r);
    caja(14, y - 8, 6, 6, Colors.white);
  }

  @override
  bool shouldRepaint(_PalancaPintor o) => o.k != k || o.activa != activa;
}

// ---------------------------------------------------------------- Final

class _Final extends StatelessWidget {
  const _Final({required this.p, required this.nombre, required this.otra});
  final Partida p;
  final String Function(int) nombre;
  final VoidCallback otra;

  @override
  Widget build(BuildContext context) {
    final g = p.campeon!, bien = p.persona(g);
    final t = p.duelo ? (p.personas == 2 ? '¡Ganan los ${nombre(g).toLowerCase()}!' : (g == 0 ? '¡Duelo ganado!' : 'Gana la app')) : (g == 0 ? '¡Asalto completo!' : 'Fin del asalto');
    final sub = p.duelo ? '${p.victorias[0]} a ${p.victorias[1]}' : (g == 0 ? 'Has limpiado los nueve tableros en ${dificultades[p.nivel].toLowerCase()}.' : 'Has caído en el tablero ${p.ronda + 1} de ${tableros.length}${p.esJefe ? ', ante ${p.jefe.nombre}' : ''}.');
    final l = p.duelo || g == 0 ? p.cartuchos[g] : p.cartuchos[0], e = p.duelo ? p.ejercitos[g] : p.ejercitos[0];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: px(36, color: bien ? oro : sangre))),
        Text(sub, textAlign: TextAlign.center, style: px(19)),
        const SizedBox(height: 16),
        _Caja(borde: bien ? oro : const Color(0xFF453F6E), child: Wrap(alignment: WrapAlignment.center, children: [for (final f in e) Estampa(f.name, 54, bando: p.duelo ? g : 0)])),
        for (final c in l) Padding(padding: const EdgeInsets.only(top: 12), child: _Linea(c)),
        const SizedBox(height: 22),
        BotonPixel(p.duelo ? 'Revancha' : 'Otro asalto', () {
          toque('palanca');
          otra();
        }, key: const ValueKey('otra')),
        const SizedBox(height: 10),
        BotonPixel('Salir', () => Navigator.pop(context), key: const ValueKey('salir'), color: const Color(0xFF5B4FA0)),
      ]),
    );
  }
}
