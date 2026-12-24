/// Pantallas de Empalizada: portada, aldea, paneles de gobierno y final.
library;

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'aldea_guardado.dart';
import 'aldea_mapa.dart';
import 'aldea_reglas.dart';
import 'memoria.dart';
import 'sonido.dart';

part 'aldea_camino.dart';
part 'aldea_alma.dart';
part 'aldea_fuera.dart';
part 'aldea_hablar.dart';
part 'aldea_paneles.dart';
part 'aldea_piezas.dart';

String _dias(double x) => x > 60 ? '+60 d' : x >= 10 ? '${x.floor()} d' : '${x.toStringAsFixed(1).replaceAll('.', ',')} d';

const _guia = [
  ('Gobiernas a dieciocho personas', 'Es invierno y fuera del muro andan los muertos. Tu meta: llegar a la primavera, el día ${finInvierno + 1}, con la aldea viva y contigo al mando.'),
  ('Eres uno más', 'Tu figura lleva capucha y una flecha encima. Toca el suelo para andar y toca a alguien para hablar, echar una mano o hacerle un regalo. El día no da para todo el mundo: elegir con quién estás también es gobernar.'),
  ('Gánate a la gente', 'Cada persona te aprecia más o menos, y se fía o no de tu palabra. Lo que prometes queda apuntado. Quien te quiere te avisa y te defiende. Quien no, primero deja de saludarte, luego habla mal de ti y al final actúa: siempre hay tiempo de arreglarlo.'),
  ('Das órdenes, no empujones', 'Llevas la economía, las leyes y las decisiones gordas. Las casas, el muro, los amores y las peleas son cosa suya: la aldea crece sola con lo que haya.'),
  ('Todo el mundo recuerda', 'Si alguien pasa hambre, pierde a un ser querido o le quitas la razón, no se le olvida. Y lo que vive le cambia: quien era alegre puede acabar con rencor, y al revés. En su ficha verás cómo era, cómo es y por qué.'),
  ('Todo se comenta', 'Perdonas un robo: una persona ve bondad y otra ve debilidad. Cada cual se lo cuenta a los suyos y la noticia corre. En Diario verás qué se dice, quién lo mueve, y podrás dar tu versión.'),
  ('Cada cual quiere algo', 'Aprender un oficio, conquistar a alguien, vengarse, irse o quitarte el puesto. Por las tardes se dedican a ello. Con confianza te lo cuentan, y puedes ayudar o frenarlo.'),
  ('Aprenden solos', 'Cada aldea esconde la mejor manera de pescar, cazar, talar, picar y explorar. La gente prueba, compara y se lo cuenta junto al fuego. Si muere quien sabía y no se lo enseñó a nadie, se pierde.'),
  ('Animales', 'Los perros avisan de los ataques. Gallinas y cabras dan de comer. Los ciervos salen de la caza que queda: si se acaban, bajan los lobos. A un animal suelto se le gana con comida y paciencia.'),
  ('Tres formas de mandar', 'En democracia, la asamblea puede decirte que no y te pueden echar en las urnas. En dictadura mandas y se hace, pero el miedo hace callar a la gente. En comunismo todo es de todos, vota un consejo de oficios y hay un plan que cumplir. Si fallar da miedo, te mentirán con las cuentas.'),
  ('La gente se organiza', 'Quienes piensan parecido forman facciones, cada una con su color. Piden cosas, hacen huelgas, se pelean entre sí y ayudan si se les escucha. Contentar a una suele molestar a otra. Las verás en Gente.'),
  ('Hay más mundo', 'Mandas gente a buscar comida, hierro o medicinas, y cada salida tiene su riesgo. También hay otras aldeas: comercian, piden ayuda, exigen tributo o vienen a robar. Si montas máquinas en las puertas, la guardia las usará.'),
  ('Vete tú también', 'Desde Mundo puedes salir en persona a las ruinas o a ver otra aldea. Alguien se queda al mando y decide a su manera. En las ruinas, busca sin hacer ruido y vuelve antes de que se vaya la luz. En las aldeas, pasea, habla y haz tratos cara a cara.'),
  ('Más de un invierno', 'Con el buen tiempo puedes dejar pasar los años. Quien era pequeño crece, tus leyes se vuelven costumbre y llega otro invierno, cada uno con su prueba. Hasta cinco. Luego se ve qué queda de ti.'),
  ('Para empezar', 'Comida y leña, lo primero: cuatro días de reserva dan tranquilidad. Los muertos llegan de noche desde el tercer día, y cada siete viene una horda. El consejo de arriba te dirá lo más urgente.'),
];

// ---------------------------------------------------------------- Portada

class AldeaPantalla extends StatefulWidget {
  const AldeaPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<AldeaPantalla> createState() => _AldeaPantallaState();
}

class _AldeaPantallaState extends State<AldeaPantalla> {
  Memoria get m => widget.memoria;

  (Aldea, int)? _guardada() => aldeaGuardada(m);

  Future<void> _juega(Aldea a, int semilla) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AldeaJuego(aldea: a, semilla: semilla, memoria: m)));
    if (mounted) setState(() {});
  }

  Future<void> _nueva() async {
    toque();
    if (m.numero('aldea_guia', 0) == 0) {
      await _explica(context, primera: true);
      m.ponNumero('aldea_guia', 1);
      if (!mounted) return;
    }
    var v = m.numero('aldea_primaveras', 0) == 0 ? Invierno.suave : Invierno.duro;
    var abrigo = m.numero('aldea_abrigo', 0);
    final g = await _panel<Gobierno>(context, 'Cómo vas a mandar', (x, pinta) => [
          Text('Tu abrigo', style: ax(Letra.titulo, color: _naranja)),
          const SizedBox(height: 6),
          Row(children: [
            for (var k = 0; k < abrigos.length; k++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: k == 0 ? 0 : 4),
                  child: Tecla(
                    key: ValueKey('abrigo$k'),
                    dice: 'Abrigo ${const ['rojo', 'azul', 'amarillo', 'morado', 'verde', 'negro'][k]}',
                    elegida: abrigo == k,
                    color: abrigo == k ? salvia : Colors.white,
                    relleno: const EdgeInsets.all(3),
                    alTocar: () {
                      toque();
                      abrigo = k;
                      m.ponNumero('aldea_abrigo', k);
                      pinta();
                    },
                    child: AspectRatio(aspectRatio: 1, child: RawImage(image: Gente.tuBusto(k), fit: BoxFit.contain, filterQuality: FilterQuality.none)),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          Text('El invierno', style: ax(Letra.titulo, color: _naranja)),
          const SizedBox(height: 6),
          _elige([for (final i in Invierno.values) (i, i.nombre)], v, (i) {
            v = i;
            pinta();
          }),
          Padding(padding: const EdgeInsets.only(top: 6, bottom: 14), child: Text('${v.texto}.', style: ax(Letra.texto))),
          Text('El gobierno', style: ax(Letra.titulo, color: _naranja)),
          Text('Se puede cambiar a mitad de partida, pero la gente lo recordará.', style: ax(Letra.texto)),
          for (final g in Gobierno.values) ...[
            const SizedBox(height: 12),
            Boton(g.o.nombre, () => Navigator.pop(x, g), key: ValueKey('gobierno_${g.name}'), sub: g.o.texto, fuerte: false, dibujo: Container(width: 46, height: 46, alignment: Alignment.center, decoration: _hoja(_banderas[g]!), child: Icono(const {Gobierno.democracia: 'i_apoyo', Gobierno.dictadura: 'i_ley', Gobierno.comunismo: 'i_oficio'}[g]!, 30))),
          ],
        ], icono: 'i_ley');
    if (g == null || !mounted) return;
    final s = Random().nextInt(1 << 30);
    await _juega(Aldea(semilla: s, gobierno: g, invierno: v)..yo.color = abrigo, s);
  }

  @override
  Widget build(BuildContext context) {
    final antes = _guardada(), record = m.numero('aldea_dias', 0), veces = m.numero('aldea_primaveras', 0);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: Scaffold(
        body: Stack(children: [
          const Positioned.fill(child: PaisajeAldea()),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Tecla(dice: 'Volver', relleno: const EdgeInsets.all(10), alTocar: () => Navigator.maybePop(context), child: const Icono('i_atras', 22)),
                      Tecla(dice: 'Cómo se juega', relleno: const EdgeInsets.all(10), alTocar: () => _explica(context), child: const Icono('i_ayuda', 22)),
                    ]),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (_, z) => SingleChildScrollView(
                          reverse: true,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: z.maxHeight),
                            child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              const Padding(padding: EdgeInsets.fromLTRB(8, 18, 8, 12), child: FittedBox(child: _Rotulo('Empalizada'))),
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: _hoja(papel, sombra: 5),
                                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                  Text('Dieciocho personas, un muro y tú al mando', style: ax(Letra.cabecera)),
                                  const SizedBox(height: 6),
                                  Text(record == 0 ? 'Gobierna la aldea hasta la primavera.' : veces > 0 ? 'Primaveras alcanzadas: $veces. Tu mandato más largo: $record días.' : 'Tu mandato más largo: $record días.', style: ax(Letra.texto, color: pizarra)),
                                  const SizedBox(height: 14),
                                  if (antes != null) ...[
                                    Boton('Seguir en el ${antes.$1.ciclo > 1 ? 'invierno ${antes.$1.ciclo}, ' : ''}día ${antes.$1.diaInv}', () => _juega(antes.$1, antes.$2), key: const ValueKey('aldea_seguir'), sub: '${antes.$1.gobierno.o.nombre}, ${antes.$1.gente.length} personas', dibujo: const Icono('i_ritmo1', 26)),
                                    const SizedBox(height: 10),
                                  ],
                                  Boton('Nueva aldea', _nueva, key: const ValueKey('aldea_nueva'), fuerte: antes == null, sub: antes == null ? null : 'La de ahora se pierde'),
                                ]),
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// El nombre del juego, en letras gordas con canto de tinta.
class _Rotulo extends StatelessWidget {
  const _Rotulo(this.t);
  final String t;
  @override
  Widget build(BuildContext context) {
    final l = ax(74).copyWith(height: 1, letterSpacing: 2);
    return Semantics(
      label: t,
      excludeSemantics: true,
      child: Stack(children: [
        for (final d in const [Offset(0, 9), Offset(0, 5), Offset.zero])
          Transform.translate(
            offset: d,
            child: Text(t, textScaler: TextScaler.noScaling, style: l.copyWith(color: null, foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = 12..strokeJoin = StrokeJoin.miter..color = d.dy > 0 && d.dy < 9 ? rojoA : tintaA)),
          ),
        Text(t, textScaler: TextScaler.noScaling, style: l.copyWith(color: papel)),
      ]),
    );
  }
}

/// El campamento de lejos, quieto, a media mañana y con todas las curiosidades puestas. Se calcula una sola vez.
class PaisajeAldea extends StatelessWidget {
  const PaisajeAldea({super.key});
  static final Mundo _m = () {
    final a = Aldea(semilla: 11);
    while (a.hora < 11) {
      a.tic();
    }
    return Mundo(a, 11, lejos: true);
  }();
  @override
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(painter: MapaPintor(_m), size: Size.infinite));
}

/// El nombre del juego en letras gordas, para su menú y para la portada.
class RotuloAldea extends StatelessWidget {
  const RotuloAldea({super.key});
  @override
  Widget build(BuildContext context) => const FittedBox(child: _Rotulo('Empalizada'));
}

/// La primera vez, solo lo que hace falta para empezar. El resto, cuando se pide.
const _paraEmpezar = {0, 1, 3, 14};

Future<void> _explica(BuildContext context, {bool primera = false}) => _panel<void>(context, 'Cómo se juega', (x, _) => [
      for (final (i, (t, s)) in _guia.indexed)
        if (!primera || _paraEmpezar.contains(i)) _caja([
          Row(children: [Icono(const ['i_gente', 'i_centro', 'amor', 'i_oficio', 'i_animo', 'chisme', 'corazon', 'i_idea', 'i_caza', 'i_ley', 'i_apoyo', 'i_mundo', 'trineo', 'i_sol', 'i_comida'][i], 28), const SizedBox(width: 10), Expanded(child: Text(t, style: ax(Letra.titulo, color: _naranja)))]),
          const SizedBox(height: 4),
          Text(s, style: ax(Letra.texto)),
        ]),
      if (primera) Padding(padding: const EdgeInsets.only(top: 12), child: Text('Lo demás se descubre jugando. Está todo en el botón «?» de la portada.', style: ax(Letra.texto, color: pizarra))),
      const SizedBox(height: 18),
      Boton('Entendido', () => Navigator.pop(x), key: const ValueKey('aldea_entendido')),
    ], icono: 'i_ayuda', color: salvia);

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

  /// En qué invierno estabas la última vez que se miró. Se pone al empezar: si no, el cambio no se vería.
  int _ciclo = 1;

  /// Lo último que ha pasado, encima del mapa.
  String? _noticia;
  double _noticiaHasta = 0;
  double _escala0 = 1, _alto = 0;
  Offset _foco = Offset.zero;

  /// A quién has tocado: una persona o un animal, por su número. Y si la vista va detrás de ti.
  int _tocada = -1;
  bool _sigue = false;

  @override
  void initState() {
    super.initState();
    _ciclo = a.ciclo;
    unawaited(WakelockPlus.enable().catchError((Object _) {}));
    _vida = AppLifecycleListener(onHide: () {
      _pon(0);
      _guarda();
    });
    _noticia = a.paso == 0 ? 'Toca el suelo para andar y a la gente para hablar' : 'Día ${a.cuando(a.dia)}. Pon el tiempo en marcha';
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

  void _guarda() => guardaAldea(widget.memoria, a, widget.semilla);

  void _pon(int r) {
    if (r > 0 && (a.final_ != null || a.asuntos.isNotEmpty || a.visita != null || _abierto)) return;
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
    _debe += dt * _ritmos[ritmo] * (a.fuera || !a.ataque && !a.guerra && (a.hora < 6 || a.hora > 22.2) ? 2 : 1);
    var cambia = false;
    while (_debe >= 1) {
      _debe -= 1;
      final con = a.yo.ayuda ? a.persona(a.yo.con) : null;
      mundo.avanza();
      if (con != null && !a.yo.ayuda && con.charlado['ayuda'] == a.dia) _di('Has pasado dos horas con ${con.nombre}. ${a.lazo(con).nombre}.');
      if (a.yo.llegado && !a.yo.ayuda && a.asuntos.isEmpty && a.final_ == null) {
        _debe = 0;
        mundo.parte = 1;
        unawaited(_llega());
        return;
      }
      // De viaje no te enteras de lo que pasa en casa.
      if (a.visita != null) {
        _debe = 0;
        _pon(0);
        _guarda();
        Sonido.toca('campana');
        return;
      }
      if (a.paso % 3 == 0) cambia = true;
      a.fuera ? _leidas = a.cronica.length : _suena();
      if (a.dia != _dia) {
        _dia = a.dia;
        _guarda();
        if (a.dia <= gracias.length && !a.fuera && widget.memoria.numero('aldea_gracias', 0) >> (a.dia - 1) & 1 == 0) {
          _di('Hay algo raro en la nieve, ${mundo.rumboDe(a.dia - 1)}. Tócalo.');
        }
        if (a.ciclo != _ciclo) {
          _debe = 0;
          unawaited(_otroInvierno());
          return;
        }
      }
      if (a.ataque && !_atacaban && !a.fuera) {
        // Se ve por dónde vienen, y con calma.
        if (ritmo > 1) _pon(1);
        mundo.mira(a.zombis.reduce((x, y) => x.sitio.a(centro) < y.sitio.a(centro) ? x : y).sitio.hacia(centro, 5));
      }
      _atacaban = a.ataque;
      if (a.asuntos.isNotEmpty || a.final_ != null) {
        _debe = 0;
        _para();
        return;
      }
    }
    mundo.parte = _debe.clamp(0, 1);
    if (_sigue) {
      final o = iso(mundo.donde(Mundo.tu, a.yo.sitio));
      mundo.vista = Offset.lerp(mundo.vista, o, min(1, dt * 3))!;
      if (a.yo.destino == null) _sigue = false;
    }
    mundo.avisa();
    if (cambia || mundo.reloj > _noticiaHasta && _noticia != null) setState(() {});
  }

  void _di(String t) {
    _noticia = t;
    _noticiaHasta = mundo.reloj + 6;
  }

  /// Pone el tiempo en marcha para que puedas andar, y la vista te acompaña.
  void _anda() {
    _sigue = true;
    if (ritmo == 0) _pon(1);
    setState(() {});
  }

  void _toca(int id) {
    toque();
    mundo.elegida = a.persona(id) == null ? -1 : id;
    setState(() => _tocada = id);
    mundo.avisa();
  }

  void _suelta() {
    mundo.elegida = -1;
    setState(() => _tocada = -1);
    mundo.avisa();
  }

  void _tocaMapa(Offset o) {
    if (a.asuntos.isNotEmpty) return;
    final p = mundo.enPunto(o), b = p == null ? mundo.bichoEn(o) : null;
    if (p != null || b != null) return _toca(p?.id ?? b!.id);
    if (_tocada >= 0) _suelta();
    final g = mundo.graciaEn(o);
    if (g >= 0) return _curiosea(g);
    if (!a.enPie) return setState(() => _di('Todavía no te tienes en pie.'));
    a.ve(desdeIso(o));
    _anda();
  }

  /// Una de las cosas raras que hay por la nieve. Se apunta cuáles has visto, de una partida a otra.
  void _curiosea(int k) {
    toque();
    final eran = widget.memoria.numero('aldea_gracias', 0), son = eran | 1 << k;
    if (son != eran) {
      widget.memoria.ponNumero('aldea_gracias', son);
      Sonido.toca('poder');
    }
    final n = [for (var i = 0; i < gracias.length; i++) if (son >> i & 1 == 1) i].length;
    setState(() => _di('${gracias[k].frase(a)}\nCuriosidad $n de ${gracias.length}'));
  }

  /// Has llegado hasta quien buscabas.
  Future<void> _llega() async {
    final p = a.persona(a.yo.con), b = a.bicho(a.yo.con), q = a.yo.quiere;
    a.deja();
    if (b != null) {
      if (a.puedeAcariciar(b)) _di(a.acaricia(b));
      _suelta();
      return;
    }
    if (p == null) return;
    if (q == Quiere.regalar) return _abre(() => _panelRegala(context, a, p));
    if (q == Quiere.hablar && a.puedeCharlar(p)) await _abre(() => _panelHabla(context, a, p));
  }

  void _suena() {
    if (a.disparos.any((d) => d.$4 == a.paso)) Sonido.toca(a.mejorArma == Arma.mosquete ? 'disparo' : 'tajo');
    if (a.tiros.any((d) => d.$4 == a.paso)) Sonido.toca(a.tiros.last.$3 == Maquina.canon ? 'disparo' : 'martillo');
    if (a.cronica.length == _leidas) return;
    final (_, t, g) = a.cronica.last;
    _leidas = a.cronica.length;
    _noticia = t;
    _noticiaHasta = mundo.reloj + (g ? 6 : 3.5);
    if (t.contains('horda') || t.contains('ventisca') || t.startsWith('Arde') || t.startsWith('¡') || t.contains('humo en el horizonte') || t.contains('agujero')) {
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
    Sonido.toca(const {'mordida', 'protesta', 'plaga', 'huelga', 'choque', 'tributo'}.contains(s.tipo) ? 'peligro' : 'campana');
  }

  /// Lleva la vista a donde pasa, dejando sitio debajo para la tarjeta del asunto.
  void _enfoca(Asunto x) {
    if (a.fuera) return;
    final p = a.persona(x.quien), s = x.tipo == 'protesta' ? plaza : p?.sitio;
    mundo.elegida = p?.id ?? -1;
    if (s != null && mundo.escala > 0) {
      mundo
        ..margen = _alto * .5
        ..mira(s, sube: _alto * .24);
    }
    mundo.avisa();
  }

  void _acaba() {
    if (a.dia > widget.memoria.numero('aldea_dias', 0)) widget.memoria.ponNumero('aldea_dias', a.dia);
    unawaited(Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => AldeaFinal(a: a))));
  }

  /// Han pasado los años: se para todo y se cuenta qué ha cambiado.
  Future<void> _otroInvierno() async {
    _ciclo = a.ciclo;
    _dia = a.dia;
    _noticia = null;
    mundo
      ..elegida = -1
      ..margen = 0
      ..parte = 1
      ..mira(a.yo.sitio)
      ..avisa();
    Sonido.toca('campana');
    await _abre(() => _panelAnos(context, a));
  }

  void _responde(int i) {
    toque();
    final r = a.responde(i), nuevo = a.visita != null;
    if (nuevo) {
      _guarda();
      return setState(() {});
    }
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
    if (a.ciclo != _ciclo) {
      unawaited(_otroInvierno());
    } else if (a.asuntos.isNotEmpty) {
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
    _tocada = -1;
    mundo
      ..elegida = -1
      ..avisa();
    _leidas = a.cronica.length;
    if (a.final_ != null) return _acaba();
    setState(() {});
    if (a.ciclo != _ciclo) return _otroInvierno();
    // Si te has ido, el camino se pasa deprisa.
    if (r > 0 || a.fuera) _pon(a.fuera ? 3 : r);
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
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: Scaffold(
        backgroundColor: a.fuera && a.visita == null ? _cieloCamino(a.hora) : tintaA,
        body: a.visita != null ? _EnSitio(a, key: ValueKey(a.visita), alSalir: _salesDelSitio, alGuardar: _guarda) : a.fuera ? _camino(asunto) : LayoutBuilder(builder: (context, z) {
          final s = z.biggest;
          _alto = s.height;
          mundo.finura = MediaQuery.devicePixelRatioOf(context);
          return Stack(children: [
            Positioned.fill(
              child: GestureDetector(
                key: const ValueKey('mapa'),
                onScaleStart: (d) {
                  _escala0 = mundo.escala;
                  _foco = d.localFocalPoint;
                },
                onScaleUpdate: (d) {
                  _sigue = false;
                  mundo
                    ..escala = _escala0 * d.scale
                    ..arrastra(d.localFocalPoint - _foco)
                    ..encuadra(s)
                    ..avisa();
                  _foco = d.localFocalPoint;
                },
                onTapUp: (d) => _tocaMapa(mundo.alDibujo(d.localPosition, s)),
                child: RepaintBoundary(child: CustomPaint(painter: MapaPintor(mundo, quieto: quieto), size: Size.infinite)),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(children: [
                      _cabecera(),
                      const SizedBox(height: 6),
                      _cifras(),
                      const SizedBox(height: 8),
                      if (asunto == null) ...[
                        Expanded(
                          child: Stack(children: [
                            Align(alignment: Alignment.topCenter, child: IgnorePointer(child: _noticia != null && mundo.reloj <= _noticiaHasta ? _Papel(_noticia!) : a.consejo != null ? _Papel(a.consejo!, aviso: true) : const SizedBox())),
                            Align(alignment: Alignment.bottomRight, child: _lupa(s)),
                          ]),
                        ),
                        const SizedBox(height: 8),
                        _abajo(),
                      ] else
                        Expanded(child: Align(alignment: Alignment.bottomCenter, child: _Tarjeta(a, asunto, _responde))),
                    ]),
                  ),
                ),
              ),
            ),
          ]);
        }),
      ),
    );
  }

  /// Se acaba la visita: a casa, y deprisa.
  void _salesDelSitio() {
    _guarda();
    setState(() {});
    a.asuntos.isNotEmpty ? _para() : _pon(3);
  }

  static Color _cieloCamino(double h) => h > 20 || h < 6 ? const Color(0xFF31405F) : h > 17 || h < 8 ? const Color(0xFFE0A48A) : const Color(0xFFA9C4C9);

  /// De viaje: el mapa grande y nada más. Lo de casa ya no depende de ti.
  Widget _camino(Asunto? asunto) => SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(children: [
                _cabecera(),
                const SizedBox(height: 8),
                if (asunto == null)
                  Expanded(child: Center(child: SingleChildScrollView(child: _EnCamino(a))))
                else ...[
                  if (asunto.tipo == 'fogata') Expanded(child: RepaintBoundary(child: CustomPaint(painter: NochePintor(a, mundo), size: Size.infinite))),
                  asunto.tipo == 'fogata'
                      ? ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .67), child: _Tarjeta(a, asunto, _responde))
                      : Expanded(child: Align(alignment: Alignment.bottomCenter, child: _Tarjeta(a, asunto, _responde))),
                ],
              ]),
            ),
          ),
        ),
      );

  /// La barra de quien has tocado, o los mandos de siempre.
  Widget _abajo() {
    void va(Quiere q) {
      toque();
      a.veA(_tocada, q);
      _anda();
    }

    if (a.persona(_tocada) case final p?) return _BarraPersona(a, p, alHacer: va, alVer: () => unawaited(_ficha(p)), alCerrar: _suelta);
    if (a.bicho(_tocada) case final b?) return _BarraBicho(a, b, alIr: () => va(Quiere.bicho), alCerrar: _suelta);
    return _mandos();
  }

  /// Volver, el día con el sol o la luna por donde van, y el paso del tiempo.
  Widget _cabecera() {
    final h = a.hora, sol = h >= 6 && h < 20, t = sol ? (h - 6) / 14 : ((h + 4) % 24) / 10;
    return Row(children: [
      Tecla(dice: 'Volver', minimo: 52, relleno: const EdgeInsets.all(14), alTocar: () => Navigator.maybePop(context), child: const Icono('i_atras', 20)),
      const SizedBox(width: 6),
      Expanded(
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: _hoja(sol ? papel : Tono.noche),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Flexible(child: FittedBox(alignment: Alignment.centerLeft, fit: BoxFit.scaleDown, child: Text('${a.ciclo > 1 ? 'Invierno ${a.ciclo}, día' : 'Día'} ${a.diaInv}, ${h.floor()}:${((h % 1) * 60).round().toString().padLeft(2, '0')}', style: ax(Letra.boton, color: sol ? tintaA : Colors.white)))),
            SizedBox(
              height: 12,
              child: Stack(children: [
                Align(child: Container(height: 2, color: sol ? papel2 : Tono.nocheClara)),
                Align(alignment: Alignment(t.clamp(0, 1) * 2 - 1, 0), child: Icono(sol ? 'i_sol' : 'i_luna', 12)),
              ]),
            ),
          ]),
        ),
      ),
      const SizedBox(width: 6),
      Tecla(key: ValueKey(ritmo == 0 ? 'corre' : 'pausa'), dice: ritmo == 0 ? 'Seguir' : 'Parar', minimo: 52, color: ritmo == 0 ? naranjaA : papel, relleno: const EdgeInsets.all(15), alTocar: () => _pon(ritmo == 0 ? _antes : 0), child: Icono(ritmo == 0 ? 'i_ritmo1' : 'i_ritmo0', 18)),
      const SizedBox(width: 6),
      Tecla(
        key: const ValueKey('prisa'),
        dice: 'Velocidad $_antes de 3. Cambiar',
        minimo: 52,
        color: papel,
        relleno: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        alTocar: () {
          toque();
          _antes = _antes % 3 + 1;
          ritmo == 0 ? setState(() {}) : _pon(_antes);
        },
        child: Center(widthFactor: 1, heightFactor: 1, child: SizedBox(width: 30, child: Text('×$_antes', textAlign: TextAlign.center, textScaler: TextScaler.noScaling, style: ax(Letra.titulo)))),
      ),
    ]);
  }

  /// Acercar o alejar, y volver a donde estás. Con dos dedos se hace lo mismo.
  Widget _lupa(Size s) {
    final cerca = mundo.escala > mundo.justa(s) * 1.4;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (final (n, (t, i, f)) in [
        (cerca ? 'Alejar' : 'Acercar', cerca ? 'i_menos' : 'i_mas', () => cerca ? mundo.escala = mundo.justa(s) : mundo.escala = mundo.justa(s) * 3),
        ('Ir a donde estás', 'i_centro', () => mundo.mira(a.yo.sitio)),
      ].indexed)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Tecla(key: ValueKey('lupa$n'), dice: t, minimo: 52, color: papel, relleno: const EdgeInsets.all(14), alTocar: () {
            f();
            mundo
              ..encuadra(s)
              ..avisa();
            setState(() {});
          }, child: Icono(i, 20)),
        ),
    ]);
  }

  Widget _cifras() {
    final d = a.comidaVista / max(1, a.gastoComida), m = a.maderaVista / max(1, a.gastoMadera);
    Widget c(String i, String t, String v, bool mal) => Expanded(
          child: Column(children: [
            FittedBox(child: Row(children: [const SizedBox(width: 4), Icono(i, 22), const SizedBox(width: 4), Text(v, style: ax(Letra.titulo, color: mal ? rojoA : tintaA)), const SizedBox(width: 4)])),
            FittedBox(child: Text(t, style: ax(Letra.nota, color: mal ? rojoA : pizarra))),
          ]),
        );
    return Tecla(
      key: const ValueKey('cuentas'),
      dice: 'Ver las cuentas',
      color: papel,
      relleno: const EdgeInsets.fromLTRB(6, 7, 6, 5),
      alTocar: a.asuntos.isEmpty ? () => _abre(() => _panelCuentas(context, a)) : () {},
      child: Row(children: [
        c('i_comida', 'Comida', _dias(d), d < 2.5),
        c('i_lena', 'Leña', _dias(m), m < 2.5),
        c('i_gente', 'Gente', '${a.gente.length}', a.gente.length < 8),
        c('i_animo', 'Ánimo', '${a.animo.round()}', a.animo < 40),
        c('i_apoyo', a.callan ? '¿Apoyo?' : 'Apoyo', '${a.apoyo.round()}', a.apoyo < 40),
      ]),
    );
  }

  Widget _mandos() => Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
        decoration: _hoja(Tono.noche, sombra: 3),
        child: Row(children: [
          for (final (k, t, i, f, avisa) in <(String, String, String, Future<void> Function(), bool)>[
            ('economia', 'Economía', 'i_oficio', () => _panelEconomia(context, a), a.comidaVista < a.gastoComida * 2.5 || a.maderaVista < a.gastoMadera * 2.5),
            ('leyes', 'Leyes', 'i_ley', () => _panelLeyes(context, a), false),
            ('aldea', 'Aldea', 'i_obra', () => _panelAldea(context, a), a.alRaso.isNotEmpty),
            ('mundo', 'Mundo', 'i_mundo', () => _panelMundo(context, a), false),
            ('gente', 'Gente', 'i_gente', () => _panelGente(context, a), a.conocidas.any((x) => x.trato < -12 && a.puedeHablar(x)) || a.promesas.any((x) => x.hasta - a.dia < 2) || a.enemigos.isNotEmpty || a.hechos.any((h) => a.dia - h.dia < 3 && a.puedeExplicar(h) && a.vaMal(h))),
          ])
            Expanded(
              child: Semantics(
                button: true,
                child: InkWell(
                  key: ValueKey('panel_$k'),
                  onTap: () => _abre(f),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Column(children: [
                      Stack(clipBehavior: Clip.none, children: [
                        Icono(i, 30),
                        // Un punto rojo: ahí hay algo que hacer.
                        if (avisa) Positioned(right: -5, top: -3, child: Container(width: 11, height: 11, decoration: BoxDecoration(color: Tono.punto, border: Border.all(color: Colors.white, width: 2)))),
                      ]),
                      const SizedBox(height: 3),
                      SizedBox(height: 20, child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, textScaler: TextScaler.noScaling, style: ax(Letra.nota, color: Colors.white)))),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      );
}

/// Algo que pide respuesta: qué pasa, a quién y qué se puede hacer.
class _Tarjeta extends StatelessWidget {
  const _Tarjeta(this.a, this.s, this.alResponder);
  final Aldea a;
  final Asunto s;
  final void Function(int) alResponder;
  @override
  Widget build(BuildContext context) {
    final p = a.quienSea(s.quien), mal = const {'mordida', 'protesta', 'plaga', 'huelga', 'choque', 'tributo', 'robo', 'trama', 'abuso', 'plan_fallo', 'sitio_cae', 'sitio_caes', 'sitio_noche', 'recelo'}.contains(s.tipo);
    final banda = p?.bando != null && const {'exige', 'huelga', 'choque'}.contains(s.tipo) ? Color(p!.bando!.color) : mal ? Tono.peligro : salvia;
    final dibujo = switch (s.tipo) {
      'forasteros' => 'i_puerta',
      'plaga' => 'i_medicina',
      'visita' || 'socorro' => 'm_aldea',
      'trueque' => 'trineo',
      'tributo' => 'i_aviso',
      'plan' || 'plan_fallo' => 'i_oficio',
      'eleccion' || 'congreso' => 'i_apoyo',
      'primavera' => 'i_sol',
      'fogata' => 'i_luna',
      'recelo' || 'despedida' || 'sitio_puerta' => 'i_puerta',
      'sitio_diario' => 'i_libro',
      'sitio_noche' => 'i_luna',
      'sitio_caes' => 'i_calavera',
      'sitio_otros' => 'i_gente',
      _ when s.tipo.startsWith('ajena_') => 'm_aldea',
      _ when s.tipo.startsWith('camino_') => 'i_mundo',
      _ => 'i_aviso',
    };
    return Container(
      decoration: _hoja(papel, sombra: 4),
      padding: const EdgeInsets.all(2),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: banda, border: const Border(bottom: BorderSide(color: tintaA, width: 2))),
            child: Row(children: [
              p != null ? _sello(p, 60, papel) : _lamina(_dibujo(dibujo), ancho: 66, alto: 66, fondo: papel),
              const SizedBox(width: 12),
              Expanded(child: Text(s.titulo, style: ax(Letra.cabecera))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(s.texto, style: ax(Letra.boton)),
              const SizedBox(height: 4),
              for (final (i, (t, sub)) in s.opciones.indexed) ...[const SizedBox(height: 8), Boton(t, () => alResponder(i), key: ValueKey('opcion$i'), sub: sub, fuerte: false)],
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Lo último que ha pasado, o el consejo de ahora.
class _Papel extends StatelessWidget {
  const _Papel(this.t, {this.aviso = false});
  final String t;
  final bool aviso;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: _hoja(aviso ? Tono.aviso : Colors.white),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Icono(aviso ? 'i_idea' : 'i_libro', 20), const SizedBox(width: 8), Flexible(child: Text(t, style: ax(Letra.texto)))]),
      );
}

// ---------------------------------------------------------------- Final

class AldeaFinal extends StatelessWidget {
  const AldeaFinal({super.key, required this.a});
  final Aldea a;
  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: Scaffold(
          backgroundColor: a.primavera || a.retirada ? salvia : Tono.noche,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
                  Center(child: Stack(alignment: Alignment.bottomCenter, children: [RawImage(image: Maquetas.edificio(Edificio.tienda, nevado: !a.verde), scale: .4, filterQuality: FilterQuality.none), Padding(padding: const EdgeInsets.only(left: 150, bottom: 22), child: RawImage(image: Dibujos.de('tumba'), scale: .3, filterQuality: FilterQuality.none))])),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: _hoja(papel, sombra: 5),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(a.retirada ? 'Dejas la silla' : 'Fin de tu mandato', style: ax(Letra.boton, color: _naranja)),
                      Text(a.final_ ?? '', style: ax(Letra.cabecera)),
                      const SizedBox(height: 10),
                      for (final (i, t, v) in [
                        ('i_luna', 'Inviernos', '${a.ciclo}, ${a.invierno.nombre.toLowerCase()}'),
                        ('i_sol', 'Días al mando', '${a.dia}'),
                        ('i_gente', 'Personas vivas', '${a.gente.length}'),
                        ('i_tumba', 'Personas enterradas', '${a.muertos}'),
                        ('i_calavera', 'Muertos vivientes abatidos', '${a.bajas}'),
                        ('i_idea', 'Inventos', '${a.inventos.length} de ${Invento.values.length}'),
                        ('i_apoyo', 'Apoyo real al final', '${a.apoyoReal.round()} de 100'),
                      ])
                        Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [Icono(i, 24), const SizedBox(width: 10), Expanded(child: Text(t, style: ax(Letra.boton, color: pizarra))), Flexible(child: Text(v, textAlign: TextAlign.end, style: ax(Letra.titulo)))])),
                      const SizedBox(height: 12),
                      Boton('Volver al menú', () => Navigator.pop(context), key: const ValueKey('aldea_menu')),
                    ]),
                  ),
                  _caja([
                    Text('Lo que queda de ti', style: ax(Letra.titulo, color: _naranja)),
                    for (final (i, t) in a.legado.indexed) Padding(padding: const EdgeInsets.only(top: 6), child: Text(t, key: ValueKey('legado$i'), style: ax(Letra.boton))),
                  ], viva: true),
                  ?_libro(a),
                  const SizedBox(height: 4),
                  _caja([Text('Lo que contarán de vosotros', style: ax(Letra.titulo, color: _naranja)), ..._cronica(a, soloGordo: true)], viva: true),
                ]),
              ),
            ),
          ),
        ),
      );
}
