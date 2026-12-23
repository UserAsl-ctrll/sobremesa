/// Pantallas de Empalizada: portada, aldea, paneles de gobierno y final.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'aldea_mapa.dart';
import 'aldea_reglas.dart';
import 'diseno.dart' show toque;
import 'memoria.dart';
import 'sonido.dart';

part 'aldea_paneles.dart';

TextStyle ax(double t, {Color color = tintaA}) => TextStyle(fontFamily: 'Jersey15', fontSize: t * 1.15, height: 1.14, color: color, fontWeight: FontWeight.w400);

String _dias(double x) => x > 60 ? '+60 días' : x >= 10 ? '${x.floor()} días' : '${x.toStringAsFixed(1).replaceAll('.', ',')} días';

const _guia = [
  ('Gobiernas a dieciocho personas', 'Es invierno y fuera del muro andan los muertos. Tu meta: llegar a la primavera, el día ${finInvierno + 1}, con la aldea viva y contigo al mando.'),
  ('No mueves a nadie. Das órdenes', 'Repartes los oficios, haces las leyes y decides qué se construye y qué se investiga. Cada cual come, duerme, trabaja, se enamora y se pelea por su cuenta.'),
  ('Todo el mundo recuerda', 'Si alguien pasa hambre, pierde a un ser querido o le quitas la razón, no se le olvida. Toca a una persona y verás qué siente, qué recuerda y por qué te apoya o no.'),
  ('Tres formas de mandar', 'En democracia, la asamblea puede decirte que no y te pueden echar en las urnas. En dictadura mandas y se hace, pero el miedo hace callar a la gente. En comunismo todo es de todos, vota un consejo de oficios y hay un plan que cumplir. Si fallar da miedo, te mentirán con las cuentas.'),
  ('La gente se organiza', 'Quienes piensan parecido forman facciones, cada una con su color. Piden cosas, hacen huelgas, se pelean entre sí y ayudan si se les escucha. Contentar a una suele molestar a otra. Las verás en Gente.'),
  ('Para empezar', 'Comida y leña, lo primero: cuatro días de reserva dan tranquilidad. Los muertos llegan de noche desde el tercer día, y cada siete viene una horda. El consejo de arriba te dirá lo más urgente.'),
];

class _Marco extends StatelessWidget {
  const _Marco({required this.titulo, required this.child, this.extra = const []});
  final String titulo;
  final Widget child;
  final List<Widget> extra;
  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: Scaffold(
          backgroundColor: nieve,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Column(children: [
                  Row(children: [
                    IconButton(tooltip: 'Volver', onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back, color: tintaA)),
                    Expanded(child: Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: ax(21))),
                    ...extra,
                  ]),
                  Expanded(child: child),
                ]),
              ),
            ),
          ),
        ),
      );
}

class Boton extends StatelessWidget {
  const Boton(this.t, this.alTocar, {super.key, this.sub, this.fuerte = true, this.peligro = false});
  final String t;
  final String? sub;
  final VoidCallback? alTocar;
  final bool fuerte, peligro;
  @override
  Widget build(BuildContext context) {
    final vale = alTocar != null, fondo = !vale ? nieve2 : peligro ? rojoA : fuerte ? tintaA : Colors.white, letra = !vale ? pizarra : fuerte || peligro ? Colors.white : tintaA;
    return Material(
      color: fondo,
      shape: Border.all(color: vale ? (peligro ? rojoA : tintaA) : sombraNieve, width: 2),
      child: InkWell(
        onTap: alTocar,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: sub == null ? CrossAxisAlignment.center : CrossAxisAlignment.start, children: [
              Text(t, textAlign: sub == null ? TextAlign.center : TextAlign.start, style: ax(18, color: letra)),
              if (sub != null) Text(sub!, style: ax(15, color: letra)),
            ]),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Portada

class AldeaPantalla extends StatefulWidget {
  const AldeaPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<AldeaPantalla> createState() => _AldeaPantallaState();
}

class _AldeaPantallaState extends State<AldeaPantalla> {
  Memoria get m => widget.memoria;

  /// La partida guardada, si la hay y se entiende.
  (Aldea, int)? _guardada() {
    try {
      if (m.aMedias('aldea') case final s?) {
        final j = jsonDecode(s) as Map<String, dynamic>;
        return (Aldea.deJson(j), j['mapa'] as int);
      }
    } catch (_) {
      m.guarda('aldea', null);
    }
    return null;
  }

  Future<void> _juega(Aldea a, int semilla) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AldeaJuego(aldea: a, semilla: semilla, memoria: m)));
    if (mounted) setState(() {});
  }

  Future<void> _nueva() async {
    toque();
    if (m.numero('aldea_guia', 0) == 0) {
      await _explica(context);
      m.ponNumero('aldea_guia', 1);
      if (!mounted) return;
    }
    var v = m.numero('aldea_primaveras', 0) == 0 ? Invierno.suave : Invierno.duro;
    final g = await _panel<Gobierno>(context, 'Cómo vas a mandar', (x, pinta) => [
          Text('El invierno', style: ax(20, color: _naranja)),
          const SizedBox(height: 6),
          _elige([for (final i in Invierno.values) (i, i.nombre)], v, (i) {
            v = i;
            pinta();
          }),
          Padding(padding: const EdgeInsets.only(top: 6, bottom: 14), child: Text('${v.texto}.', style: ax(16))),
          Text('El gobierno', style: ax(20, color: _naranja)),
          Text('Se puede cambiar a mitad de partida, pero la gente lo recordará.', style: ax(16)),
          for (final g in Gobierno.values) ...[const SizedBox(height: 12), Boton(g.o.nombre, () => Navigator.pop(x, g), key: ValueKey('gobierno_${g.name}'), sub: g.o.texto, fuerte: false)],
        ]);
    if (g == null || !mounted) return;
    final s = Random().nextInt(1 << 30);
    await _juega(Aldea(semilla: s, gobierno: g, invierno: v), s);
  }

  @override
  Widget build(BuildContext context) {
    final antes = _guardada(), record = m.numero('aldea_dias', 0);
    return _Marco(
      titulo: 'Empalizada',
      extra: [IconButton(tooltip: 'Cómo se juega', onPressed: () => _explica(context), icon: const Icon(Icons.help_outline, color: tintaA))],
      child: Stack(children: [
        const Positioned.fill(child: _Paisaje()),
        Align(
          alignment: Alignment.bottomCenter,
          child: SingleChildScrollView(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: Colors.white, border: Border.all(color: tintaA, width: 2)),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Dieciocho personas, un muro y tú al mando', style: ax(25)),
                const SizedBox(height: 6),
                Text(record == 0 ? 'Gobierna la aldea hasta la primavera.' : m.numero('aldea_primaveras', 0) > 0 ? 'Primaveras alcanzadas: ${m.numero('aldea_primaveras', 0)}. Tu mandato más largo: $record días.' : 'Tu mandato más largo: $record días.', style: ax(17, color: pizarra)),
                const SizedBox(height: 14),
                if (antes != null) ...[
                  Boton('Seguir en el día ${antes.$1.dia}', () => _juega(antes.$1, antes.$2), key: const ValueKey('aldea_seguir'), sub: '${antes.$1.gobierno.o.nombre}, ${antes.$1.gente.length} personas'),
                  const SizedBox(height: 10),
                ],
                Boton('Nueva aldea', _nueva, key: const ValueKey('aldea_nueva'), fuerte: antes == null, sub: antes == null ? null : 'La de ahora se pierde'),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

/// El campamento, quieto, detrás del menú.
class _Paisaje extends StatefulWidget {
  const _Paisaje();
  @override
  State<_Paisaje> createState() => _PaisajeState();
}

class _PaisajeState extends State<_Paisaje> {
  late final Mundo m = () {
    final a = Aldea(semilla: 11);
    // De noche, con todo el mundo junto al fuego.
    while (a.hora < 20.5) {
      a.tic();
    }
    return Mundo(a, 11)..mira = const Punto(28, 33);
  }();
  @override
  void dispose() {
    m.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: MapaPintor(m));
}

Future<void> _explica(BuildContext context) => _panel<void>(context, 'Cómo se juega', (x, _) => [
      for (final (t, s) in _guia) ...[const SizedBox(height: 12), Text(t, style: ax(20, color: const Color(0xFFA9501A))), Text(s, style: ax(17))],
      const SizedBox(height: 18),
      Boton('Entendido', () => Navigator.pop(x), key: const ValueKey('aldea_entendido')),
    ]);

/// Una hoja de papel desde abajo. `pinta` recibe cómo volver a dibujarla cuando algo cambia dentro.
Future<T?> _panel<T>(BuildContext context, String titulo, List<Widget> Function(BuildContext, VoidCallback) pinta) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: nieve,
      shape: const Border(top: BorderSide(color: tintaA, width: 3)),
      constraints: const BoxConstraints(maxWidth: 700),
      builder: (_) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: StatefulBuilder(
          builder: (x, pon) => ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(x).height * .86),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 6, 0),
                child: Row(children: [Expanded(child: Text(titulo, style: ax(26))), IconButton(key: const ValueKey('cierra'), tooltip: 'Cerrar', onPressed: () => Navigator.pop(x), icon: const Icon(Icons.close, color: tintaA))]),
              ),
              Flexible(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 2, 20, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: pinta(x, () => pon(() {}))))),
            ]),
          ),
        ),
      ),
    );

// ---------------------------------------------------------------- La aldea

class AldeaJuego extends StatefulWidget {
  const AldeaJuego({super.key, required this.aldea, required this.semilla, required this.memoria});
  final Aldea aldea;
  final int semilla;
  final Memoria memoria;
  @override
  State<AldeaJuego> createState() => _AldeaJuegoState();
}

/// Pasos por segundo. Un día son 144.
const _ritmos = [0.0, 3.0, 9.0, 24.0];

class _AldeaJuegoState extends State<AldeaJuego> with SingleTickerProviderStateMixin {
  late final Mundo mundo = Mundo(widget.aldea, widget.semilla);
  late final Ticker _reloj = createTicker(_late);
  late final AppLifecycleListener _vida;
  Aldea get a => widget.aldea;
  int ritmo = 0, _antes = 1;
  Duration _ultimo = Duration.zero;
  double _debe = 0;
  bool _abierto = false, _atacaban = false;
  late int _dia = a.dia, _leidas = a.cronica.length;

  /// Lo último que ha pasado, encima del mapa.
  String? _noticia;
  double _noticiaHasta = 0;
  double _escala0 = 1, _alto = 0;
  Offset _foco = Offset.zero;

  @override
  void initState() {
    super.initState();
    unawaited(WakelockPlus.enable().catchError((Object _) {}));
    _vida = AppLifecycleListener(onHide: () {
      _pon(0);
      _guarda();
    });
    _noticia = a.paso == 0 ? 'Reparte los oficios y pon el tiempo en marcha' : 'Día ${a.dia}. Pon el tiempo en marcha';
    _noticiaHasta = double.infinity;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && a.asuntos.isNotEmpty) _enfoca(a.asuntos.first);
    });
  }

  @override
  void dispose() {
    unawaited(WakelockPlus.disable().catchError((Object _) {}));
    _vida.dispose();
    _reloj.dispose();
    mundo.dispose();
    super.dispose();
  }

  void _guarda() => widget.memoria.guarda('aldea', a.final_ == null ? jsonEncode({...a.aJson(), 'mapa': widget.semilla}) : null);

  void _pon(int r) {
    if (r > 0 && (a.final_ != null || a.asuntos.isNotEmpty || _abierto)) return;
    if (r > 0) _antes = r;
    if (r > 0 && !_reloj.isActive) {
      _ultimo = Duration.zero;
      unawaited(_reloj.start());
    }
    if (r == 0 && _reloj.isActive) _reloj.stop();
    if (mounted) setState(() => ritmo = r);
  }

  void _late(Duration t) {
    final dt = min(.1, (t - _ultimo).inMicroseconds / 1e6);
    _ultimo = t;
    mundo.reloj += dt;
    // De noche, sin nada que ver, el tiempo corre el doble.
    _debe += dt * _ritmos[ritmo] * (!a.ataque && !a.guerra && (a.hora < 6 || a.hora > 22.2) ? 2 : 1);
    var cambia = false;
    while (_debe >= 1) {
      _debe -= 1;
      mundo.avanza();
      if (a.paso % 3 == 0) cambia = true;
      _suena();
      if (a.dia != _dia) {
        _dia = a.dia;
        _guarda();
      }
      if (a.ataque && !_atacaban) {
        // Se ve por dónde vienen, y con calma.
        if (ritmo > 1) _pon(1);
        mundo.mira = a.zombis.reduce((x, y) => x.sitio.a(centro) < y.sitio.a(centro) ? x : y).sitio.hacia(centro, 5);
      }
      _atacaban = a.ataque;
      if (a.asuntos.isNotEmpty || a.final_ != null) {
        _debe = 0;
        _para();
        return;
      }
    }
    mundo.parte = _debe.clamp(0, 1);
    mundo.avisa();
    if (cambia || mundo.reloj > _noticiaHasta && _noticia != null) setState(() {});
  }

  void _suena() {
    if (a.disparos.any((d) => d.$4 == a.paso)) Sonido.toca(a.mejorArma == Arma.mosquete ? 'disparo' : 'tajo');
    if (a.cronica.length == _leidas) return;
    final (_, t, g) = a.cronica.last;
    _leidas = a.cronica.length;
    _noticia = t;
    _noticiaHasta = mundo.reloj + (g ? 6 : 3.5);
    if (t.contains('horda') || t.contains('ventisca') || t.startsWith('Arde') || t.contains('agujero')) {
      Sonido.toca('campana');
    } else if (t.startsWith('Muere') || t.contains('ya no es')) {
      Sonido.toca('mala');
    } else if (t.contains('descubre')) {
      Sonido.toca('poder');
    } else if (t.startsWith('Terminada')) {
      Sonido.toca('martillo');
    }
  }

  /// Algo pide respuesta, o se ha acabado.
  void _para() {
    mundo.parte = 1;
    _pon(0);
    _guarda();
    if (a.final_ != null) return _acaba();
    final s = a.asuntos.first;
    if (s.tipo == 'primavera') widget.memoria.ponNumero('aldea_primaveras', widget.memoria.numero('aldea_primaveras', 0) + 1);
    _enfoca(s);
    Sonido.toca(const {'mordida', 'protesta', 'plaga', 'huelga', 'choque'}.contains(s.tipo) ? 'peligro' : 'campana');
  }

  /// Lleva la vista a donde pasa, dejando sitio debajo para la tarjeta del asunto.
  void _enfoca(Asunto x) {
    final p = a.persona(x.quien), s = x.tipo == 'protesta' ? plaza : p?.sitio;
    mundo.elegida = p?.id ?? -1;
    if (s != null && mundo.escala > 0) {
      mundo
        ..margen = _alto * .5 / mundo.escala / pz
        ..mira = Punto(s.x, s.y + _alto * .33 / mundo.escala / pz);
    }
    mundo.avisa();
  }

  void _acaba() {
    if (a.dia > widget.memoria.numero('aldea_dias', 0)) widget.memoria.ponNumero('aldea_dias', a.dia);
    unawaited(Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => AldeaFinal(a: a))));
  }

  void _responde(int i) {
    toque();
    final r = a.responde(i);
    mundo
      ..elegida = -1
      ..margen = 0;
    _leidas = a.cronica.length;
    if (r.isNotEmpty) {
      _noticia = r;
      _noticiaHasta = mundo.reloj + 6;
    }
    _guarda();
    if (a.final_ != null) return _acaba();
    if (a.asuntos.isNotEmpty) {
      _para();
    } else {
      _pon(_antes);
    }
    mundo.avisa();
  }

  /// Abre un panel con el tiempo parado, y luego sigue como iba.
  Future<void> _abre(Future<void> Function() f) async {
    if (_abierto) return;
    toque();
    final r = ritmo;
    _pon(0);
    _abierto = true;
    await f();
    _abierto = false;
    if (!mounted) return;
    _guarda();
    mundo
      ..elegida = -1
      ..avisa();
    _leidas = a.cronica.length;
    setState(() {});
    if (r > 0) _pon(r);
  }

  Future<void> _ficha(Persona p) => _abre(() {
        mundo
          ..elegida = p.id
          ..avisa();
        return _panelPersona(context, a, p);
      });

  @override
  Widget build(BuildContext context) {
    final quieto = MediaQuery.disableAnimationsOf(context), asunto = a.asuntos.firstOrNull;
    return _Marco(
      titulo: 'Día ${a.dia}, ${a.hora.floor()}:${((a.hora % 1) * 60).round().toString().padLeft(2, '0')}',
      extra: [
        for (final (i, k) in const [(0, Icons.pause), (1, Icons.play_arrow), (2, Icons.fast_forward), (3, Icons.skip_next)])
          IconButton(
            key: ValueKey('ritmo$i'),
            tooltip: const ['Parar', 'Despacio', 'Deprisa', 'Muy deprisa'][i],
            visualDensity: VisualDensity.compact,
            onPressed: () => _pon(i),
            style: IconButton.styleFrom(backgroundColor: ritmo == i ? tintaA : null, shape: const RoundedRectangleBorder()),
            icon: Icon(k, color: ritmo == i ? Colors.white : tintaA, size: 22),
          ),
        const SizedBox(width: 6),
      ],
      child: Column(children: [
        _cifras(),
        Expanded(
          child: LayoutBuilder(builder: (context, z) {
            final s = z.biggest;
            _alto = s.height;
            return Stack(children: [
              Positioned.fill(
                child: GestureDetector(
                  key: const ValueKey('mapa'),
                  onScaleStart: (d) {
                    _escala0 = mundo.escala;
                    _foco = d.localFocalPoint;
                  },
                  onScaleUpdate: (d) {
                    final o = d.localFocalPoint - _foco;
                    _foco = d.localFocalPoint;
                    mundo
                      ..escala = _escala0 * d.scale
                      ..mira = Punto(mundo.mira.x - o.dx / mundo.escala / pz, mundo.mira.y - o.dy / mundo.escala / pz)
                      ..encuadra(s)
                      ..avisa();
                  },
                  onTapUp: (d) {
                    final p = mundo.enPunto(mundo.alMapa(d.localPosition, s));
                    if (p != null && a.asuntos.isEmpty) unawaited(_ficha(p));
                  },
                  child: RepaintBoundary(child: CustomPaint(painter: MapaPintor(mundo, quieto: quieto), size: Size.infinite)),
                ),
              ),
              if (_noticia != null && mundo.reloj <= _noticiaHasta && asunto == null)
                Positioned(left: 10, right: 58, top: 10, child: IgnorePointer(child: _Papel(_noticia!)))
              else if (asunto == null && a.consejo != null)
                Positioned(left: 10, right: 58, top: 10, child: IgnorePointer(child: _Papel(a.consejo!, aviso: true))),
              Positioned(
                right: 6,
                top: 6,
                child: Column(children: [
                  for (final (t, i, f) in [('Acercar', Icons.add, 1.5), ('Alejar', Icons.remove, 1 / 1.5)])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: IconButton(tooltip: t, style: IconButton.styleFrom(backgroundColor: Colors.white, shape: const RoundedRectangleBorder(side: BorderSide(color: tintaA, width: 2))), onPressed: () => mundo
                        ..escala *= f
                        ..encuadra(s)
                        ..avisa(), icon: Icon(i, color: tintaA)),
                    ),
                ]),
              ),
              if (asunto != null)
                Align(alignment: Alignment.bottomCenter, child: ConstrainedBox(constraints: BoxConstraints(maxHeight: s.height * .94), child: _asunto(asunto))),
            ]);
          }),
        ),
        if (asunto == null) _mandos(),
      ]),
    );
  }

  Widget _cifras() {
    Widget c(String t, String v, bool mal) => Expanded(
          flex: v.endsWith('días') ? 4 : 3,
          child: Column(children: [
            FittedBox(child: Text(v, style: ax(20, color: mal ? rojoA : tintaA))),
            FittedBox(child: Text(t, style: ax(14, color: pizarra))),
          ]),
        );
    final d = a.comidaVista / max(1, a.gastoComida), m = a.maderaVista / max(1, a.gastoMadera);
    return Semantics(
      button: true,
      label: 'Ver las cuentas',
      child: InkWell(
        key: const ValueKey('cuentas'),
        onTap: a.asuntos.isEmpty ? () => _abre(() => _panelCuentas(context, a)) : null,
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 5),
          decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: tintaA, width: 2))),
          child: Row(children: [
            c('Comida', _dias(d), d < 2.5),
            c('Leña', _dias(m), m < 2.5),
            c('Gente', '${a.gente.length}', a.gente.length < 8),
            c('Ánimo', '${a.animo.round()}', a.animo < 40),
            c(a.callan ? 'Dicen apoyo' : 'Apoyo', '${a.apoyo.round()}', a.apoyo < 40),
          ]),
        ),
      ),
    );
  }

  Widget _mandos() => Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: tintaA, width: 2))),
        child: Row(children: [
          for (final (k, t, i, f) in <(String, String, IconData, Future<void> Function())>[
            ('trabajo', 'Oficios', Icons.handyman, () => _panelTrabajo(context, a)),
            ('leyes', 'Leyes', Icons.gavel, () => _panelLeyes(context, a)),
            ('obras', 'Obras', Icons.cabin, () => _panelObras(context, a)),
            ('saber', 'Inventos', Icons.lightbulb, () => _panelSaber(context, a)),
            ('gente', 'Gente', Icons.groups, () => _panelGente(context, a)),
            ('diario', 'Diario', Icons.menu_book, () => _panelDiario(context, a)),
          ])
            Expanded(
              child: InkWell(
                key: ValueKey('panel_$k'),
                onTap: () => _abre(f),
                child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Column(children: [Icon(i, color: tintaA, size: 24), FittedBox(child: Text(t, style: ax(15)))])),
              ),
            ),
        ]),
      );

  Widget _asunto(Asunto s) {
    final p = a.persona(s.quien);
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: nieve, border: Border.all(color: tintaA, width: 3)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (p != null) Padding(padding: const EdgeInsets.only(right: 12), child: Retrato(p, 44)),
            Expanded(child: Text(s.titulo, style: ax(23))),
            if (p?.bando != null && const {'exige', 'huelga', 'choque'}.contains(s.tipo)) Container(width: 16, height: 28, color: Color(p!.bando!.color)),
          ]),
          const SizedBox(height: 6),
          Text(s.texto, style: ax(17)),
          for (final (i, (t, sub)) in s.opciones.indexed) ...[const SizedBox(height: 8), Boton(t, () => _responde(i), key: ValueKey('opcion$i'), sub: sub, fuerte: false)],
        ]),
      ),
    );
  }
}

class _Papel extends StatelessWidget {
  const _Papel(this.t, {this.aviso = false});
  final String t;
  final bool aviso;
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: aviso ? const Color(0xFFFFE7B8) : Colors.white, border: Border.all(color: tintaA, width: 2)),
          child: Text(t, style: ax(16)),
        ),
      );
}

// ---------------------------------------------------------------- Final

class AldeaFinal extends StatelessWidget {
  const AldeaFinal({super.key, required this.a});
  final Aldea a;
  @override
  Widget build(BuildContext context) => _Marco(
        titulo: 'Fin de tu mandato',
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
          Text(a.final_ ?? '', style: ax(25)),
          const SizedBox(height: 12),
          for (final (t, v) in [
            ('Invierno', a.invierno.nombre),
            ('Días al mando', '${a.dia}'),
            ('Personas vivas', '${a.gente.length}'),
            ('Personas enterradas', '${a.muertos}'),
            ('Muertos vivientes abatidos', '${a.bajas}'),
            ('Inventos', '${a.inventos.length} de ${Invento.values.length}'),
            ('Apoyo real al final', '${a.apoyoReal.round()} de 100'),
          ])
            Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [Expanded(child: Text(t, style: ax(18, color: pizarra))), Text(v, style: ax(20))])),
          const SizedBox(height: 16),
          Text('Lo que contarán de vosotros', style: ax(22, color: const Color(0xFFA9501A))),
          ..._cronica(a, soloGordo: true),
          const SizedBox(height: 18),
          Boton('Volver al menú', () => Navigator.pop(context), key: const ValueKey('aldea_menu')),
        ]),
      );
}
