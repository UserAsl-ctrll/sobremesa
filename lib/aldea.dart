/// Pantallas de Empalizada: portada, aldea, paneles de gobierno y final.
library;

import 'dart:async';
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'aldea_caritas.dart';
import 'aldea_colores.dart';
import 'aldea_guardado.dart';
import 'aldea_guia.dart';
import 'aldea_casas.dart' show ondula;
import 'aldea_mapa.dart';
import 'aldea_minions.dart' show Figura, Muneco;
import 'aldea_pincel.dart' show Texturas, azarDe, tinta;
import 'aldea_reglas.dart';
import 'aldea_retrato.dart';
import 'memoria.dart';
import 'sonido.dart';

part 'aldea_ahora.dart';
part 'aldea_alma.dart';
part 'aldea_camino.dart';
part 'aldea_cine.dart';
part 'aldea_fuera.dart';
part 'aldea_globos.dart';
part 'aldea_hablar.dart';
part 'aldea_juicio.dart';
part 'aldea_libro.dart';
part 'aldea_mando.dart';
part 'aldea_materiales.dart';
part 'aldea_mesa.dart';
part 'aldea_oido.dart';
part 'aldea_paneles.dart';
part 'aldea_piezas.dart';
part 'aldea_plano.dart';
part 'aldea_vista.dart';

// ---------------------------------------------------------------- Portada

class AldeaPantalla extends StatefulWidget {
  const AldeaPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<AldeaPantalla> createState() => _AldeaPantallaState();
}

class _AldeaPantallaState extends State<AldeaPantalla> {
  Memoria get m => widget.memoria;
  late final Oido _oido;

  @override
  void initState() {
    super.initState();
    Oido.musica = m.numero('aldea_musica', 1) == 1;
    _oido = Oido(() => ('calma', const {'viento': .4, 'fuego': .35}));
  }

  @override
  void dispose() {
    _oido.cierra();
    super.dispose();
  }

  (Aldea, int)? _guardada() => aldeaGuardada(m);

  Future<void> _juega(Aldea a, int semilla) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AldeaJuego(aldea: a, semilla: semilla, memoria: m)));
    if (mounted) setState(() {});
  }

  /// Alguien te ha mandado su valle.
  Future<void> _conCodigo() async {
    _toque();
    final v = await _panelCodigo(context, pierde: _guardada() != null);
    if (v != null && mounted) await _nueva(v);
  }

  Future<void> _nueva([(int, Invierno)? valle]) async {
    _toque();
    // La primera vez no se pregunta nada: se juega, y ya se elegirá en la siguiente.
    if (m.numero('aldea_guia', 0) == 0) {
      m.ponNumero('aldea_guia', 1);
      final s = valle?.$1 ?? Random().nextInt(1 << 30);
      return _juega(Aldea(semilla: s, invierno: valle?.$2 ?? Invierno.suave), s);
    }
    var v = valle?.$2 ?? (m.numero('aldea_primaveras', 0) == 0 ? Invierno.suave : Invierno.duro);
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
                    color: abrigo == k ? salvia : Tono.tabla,
                    relleno: const EdgeInsets.all(3),
                    alTocar: () {
                      _toque();
                      abrigo = k;
                      m.ponNumero('aldea_abrigo', k);
                      pinta();
                    },
                    child: AspectRatio(aspectRatio: 1, child: ClipOval(child: Center(child: LayoutBuilder(builder: (_, b) => Muneco(Figura.tuya(k), b.maxWidth, busto: true))))),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          Text(valle == null ? 'El invierno' : 'El invierno del código: ${v.nombre.toLowerCase()}', style: ax(Letra.titulo, color: _naranja)),
          if (valle == null) ...[
            const SizedBox(height: 6),
            _elige([for (final i in Invierno.values) (i, i.nombre)], v, (i) {
              v = i;
              pinta();
            }),
          ],
          Padding(padding: const EdgeInsets.only(top: 6, bottom: 14), child: Text('${v.texto}.', style: ax(Letra.texto))),
          Text('El gobierno', style: ax(Letra.titulo, color: _naranja)),
          Text('Se puede cambiar a mitad de partida, pero la gente lo recordará.', style: ax(Letra.texto)),
          for (final g in Gobierno.values) ...[
            const SizedBox(height: 12),
            Boton(g.o.nombre, () => Navigator.pop(x, g), key: ValueKey('gobierno_${g.name}'), sub: g.o.texto, fuerte: false, dibujo: Container(width: 46, height: 46, alignment: Alignment.center, decoration: _hoja(banderas[g]!), child: Icono(const {Gobierno.democracia: 'i_apoyo', Gobierno.dictadura: 'i_ley', Gobierno.comunismo: 'i_oficio'}[g]!, 30))),
          ],
        ], icono: 'i_ley');
    if (g == null || !mounted) return;
    final s = valle?.$1 ?? Random().nextInt(1 << 30);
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
                    Row(children: [
                      _redonda('i_atras', 'Volver', () => Navigator.maybePop(context)),
                      const Spacer(),
                      _redonda(Sonido.activo ? 'i_sonido' : 'i_mudo', Sonido.activo ? 'Quitar el sonido' : 'Poner el sonido', () {
                        m.cambiaSonido();
                        _toque();
                        setState(() {});
                      }, key: const ValueKey('aldea_sonido')),
                      const SizedBox(width: 8),
                      _redonda('i_ayuda', 'Cómo se juega', () => _explica(context)),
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
                                padding: const EdgeInsets.all(20),
                                decoration: _hoja(papel, sombra: 5, curva: 28),
                                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                  Text('Un claro en el bosque, cuatro minions y tú al mando', style: ax(Letra.cabecera)),
                                  const SizedBox(height: 6),
                                  Text(record == 0 ? 'Gobierna la aldea hasta la primavera.' : veces > 0 ? 'Primaveras alcanzadas: $veces. Tu mandato más largo: $record días.' : 'Tu mandato más largo: $record días.', style: ax(Letra.texto, color: pizarra)),
                                  const SizedBox(height: 14),
                                  if (antes != null) ...[
                                    Boton('Seguir en el ${antes.$1.ciclo > 1 ? 'invierno ${antes.$1.ciclo}, ' : ''}día ${antes.$1.diaInv}', () => _juega(antes.$1, antes.$2), key: const ValueKey('aldea_seguir'), sub: '${antes.$1.gobierno.o.nombre}, ${antes.$1.gente.length} personas', dibujo: const Icono('i_ritmo1', 26)),
                                    const SizedBox(height: 10),
                                  ],
                                  Boton('Nueva aldea', _nueva, key: const ValueKey('aldea_nueva'), fuerte: antes == null, sub: antes == null ? null : 'La de ahora se pierde'),
                                  const SizedBox(height: 10),
                                  if (cronicasDe(m) case final l when l.isNotEmpty) ...[
                                    Boton('Tu libro', () => unawaited(_abreLibro(context, m)), key: const ValueKey('aldea_libro'), fuerte: false, sub: '${l.length == 1 ? 'Una crónica' : '${l.length} crónicas'}, ${leyendasDe(m).length} de ${Leyenda.values.length} leyendas'),
                                    const SizedBox(height: 10),
                                  ],
                                  Boton('Tengo un código', () => unawaited(_conCodigo()), key: const ValueKey('aldea_codigo'), fuerte: false),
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

/// El nombre del juego, en letras de madera con su canto de tinta.
class _Rotulo extends StatelessWidget {
  const _Rotulo(this.t);
  final String t;
  @override
  Widget build(BuildContext context) {
    final l = ax(74).copyWith(height: 1.1, letterSpacing: 1, color: null);
    Widget capa(Paint p, [Offset de = Offset.zero]) => Transform.translate(offset: de, child: Text(t, textScaler: TextScaler.noScaling, style: l.copyWith(foreground: p)));
    return Semantics(
      label: t,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: ValueListenableBuilder(
          valueListenable: Texturas.materiales,
          builder: (_, _, _) => Stack(children: [
            capa(_linea(15), const Offset(-4, 7)),
            capa(_linea(15)),
            capa(Paint()..color = const Color(0xFF8A4A22), const Offset(-2, 3.5)),
            capa(_tenida('madera', const Color(0xFFFFC98A), talla: .5)),
            capa(_linea(1.6, const Color(0x8CFFF6E0)), const Offset(.8, -.8)),
          ]),
        ),
      ),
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

Future<void> _explica(BuildContext context) => _panel<void>(context, 'Cómo se juega', (x, _) => [
      Text('Tú decides y ellos lo hacen. Llega a la primavera, el día ${finInvierno + 1}, con la aldea viva y contigo al mando.', style: ax(Letra.boton)),
      for (final (i, t, s, _) in _consejos)
        _caja([
          Row(children: [Icono(i, 28), const SizedBox(width: 10), Expanded(child: Text(t, style: ax(Letra.titulo, color: _naranja)))]),
          const SizedBox(height: 4),
          Text(s, style: ax(Letra.texto)),
        ]),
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

class _AldeaJuegoState extends State<AldeaJuego> with TickerProviderStateMixin {
  late final Mundo mundo = Mundo(widget.aldea, widget.semilla);
  late final Ticker _reloj = createTicker(_late);
  late final AppLifecycleListener _vida;
  late final Oido _oido;
  late final _golpes = _Golpes(mundo);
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

  /// El vuelo entre el valle y la aldea: de dónde a dónde, y a qué tamaño.
  late final AnimationController _vuelo = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..addListener(_vuela);
  (Offset, double) _sale = (Offset.zero, 1), _va = (Offset.zero, 1);
  Size _marco = Size.zero;

  /// El sitio del valle que has tocado, y el último paso que se ha enseñado.
  Toque? _sitio;

  /// El medidor que se mira, si te has elegido a ti, si solo se ve la aldea, y el aviso que se ha abierto.
  Sector? _mide;
  bool _yo = false, _limpio = false;
  String _abierta = '';

  /// Lo que acaba de llegar: su clave, y hasta cuándo se ve el letrero. Y si llevas una cara en el dedo.
  String _asoma = '';
  double _asomaHasta = 0;
  int _ultimoP = 0;
  bool _lleva = false;

  static String _claveDe(Pendiente x) => '#${x.id}';
  Pendiente? get _pendiente => a.pendientes.where((x) => x.espera && _claveDe(x) == _abierta).firstOrNull;

  /// La orden que espera a que señales dónde, y el consejo que se está leyendo.
  Orden? _orden;
  int _consejo = -1;
  String _visto = '';

  /// Por qué tarjeta de bienvenida va quien juega por primera vez.
  late int _saludo = a.paso == 0 ? widget.memoria.numero('aldea_saludo', 0) : _bienvenida.length;

  void _vuela() {
    final t = Curves.easeInOutCubic.transform(_vuelo.value);
    mundo
      ..escala = _sale.$2 * pow(_va.$2 / _sale.$2, t)
      ..vista = Offset.lerp(_sale.$1, _va.$1, t)!
      ..encuadra(_marco)
      ..avisa();
    if (_vuelo.isCompleted) setState(() {});
  }

  /// Lleva la vista a un punto del dibujo. Sin animaciones, de golpe.
  void _vuelaA(Offset o, double escala) {
    _sigue = false;
    _sale = (mundo.vista, mundo.escala);
    _va = (o, escala);
    if (MediaQuery.disableAnimationsOf(context)) {
      _vuelo.value = 1;
      return _vuela();
    }
    unawaited(_vuelo.forward(from: 0));
  }

  void _acerca([Punto p = centro]) => _vuelaA(deP(p), mundo.justa(_marco));
  void _aleja([Offset? o]) => _vuelaA(o ?? deP(centro), mundo.delValle(_marco));

  @override
  void initState() {
    super.initState();
    _ciclo = a.ciclo;
    a.sinParar();
    _ultimoP = a.pendientes.fold(0, (n, x) => max(n, x.id));
    if (a.pendientes.where((x) => x.espera).firstOrNull case final x?) _abierta = _claveDe(x);
    _oido = Oido(_fondo);
    unawaited(WakelockPlus.enable().catchError((Object _) {}));
    _vida = AppLifecycleListener(onShow: mundo.despierta, onHide: () {
      _pon(0);
      _guarda();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (a.asuntos.isNotEmpty) {
        _enfoca(a.asuntos.first);
      } else if (_pendiente case final x?) {
        _mira(x);
      }
    });
  }

  /// Un consejo cada vez, y solo cuando viene a cuento.
  void _miraConsejos() {
    if (_consejo >= 0 && !_consejos[_consejo].$4(a)) _consejo = -1;
    if (_consejo >= 0 || _saludo < _bienvenida.length || a.fuera || a.asuntos.isNotEmpty || a.oferta.isNotEmpty) return;
    final vistos = widget.memoria.numero('aldea_consejos', 0);
    _consejo = [for (var k = 0; k < _consejos.length; k++) if (vistos >> k & 1 == 0 && _consejos[k].$4(a)) k].firstOrNull ?? -1;
    if (_consejo >= 0) widget.memoria.ponNumero('aldea_consejos', vistos | 1 << _consejo);
  }

  void _coge(Ventaja? v) {
    _toque();
    v == null ? a.ningunaVentaja() : a.coge(v);
    _leidas = a.cronica.length;
    _guarda();
    setState(() => v == null ? null : _di('${v.nombre}. ${v.texto}.'));
    if (_saludo >= _bienvenida.length) _pon(_antes);
  }

  /// La campana suena ya. Las otras dos esperan a que toques el mapa.
  void _manda3(Orden o) {
    _toque();
    if (o == Orden.campana) {
      a.ordena(o, a.yo.sitio);
      _son('alarma');
      _orden = null;
      _leidas = a.cronica.length;
      _di('Suena la campana. Todo el mundo fuera de la cama.');
      if (ritmo == 0) _pon(1);
    } else {
      _orden = _orden == o ? null : o;
      if (_orden != null && mundo.enValle) _acerca(centro);
    }
    setState(() {});
  }

  @override
  void dispose() {
    unawaited(WakelockPlus.disable().catchError((Object _) {}));
    _oido.cierra();
    _vida.dispose();
    _reloj.dispose();
    _vuelo.dispose();
    mundo.dispose();
    super.dispose();
  }

  /// Lo que suena por debajo, según la aldea y según a dónde miras.
  (String?, Map<String, double>) _fondo() {
    if (a.fuera) return (musicaDe(a), ambienteDe(a, cerca: .5, fuego: a.asuntos.firstOrNull?.tipo == 'fogata' ? 1 : 0));
    final v = mundo.vista;
    return (musicaDe(a), ambienteDe(a, cerca: mundo.cerca, fuego: mundo.enValle ? 0 : (1 - (v - deP(centro)).distance / 14).clamp(0, 1), agua: mundo.enValle ? 0 : (mundo.valle.agua(v.dx, v.dy) / .3 + 1).clamp(0, 1)));
  }

  void _guarda() => guardaAldea(widget.memoria, a, widget.semilla);

  void _pon(int r) {
    if (r > 0 && (a.final_ != null || a.asuntos.isNotEmpty || a.oferta.isNotEmpty && !a.fuera || a.visita != null || _abierto)) return;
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
    if (!a.fuera) _golpes.oye(dt, _marco);
    // De día, con calma. De noche, si no pasa nada, corre.
    // Si vas andando, no se te hace esperar.
    var paso = a.yo.destino != null && !a.ataque && !a.guerra ? max(ritmos[ritmo], ritmos[2]) : ritmos[ritmo];
    // Con un globo abierto el tiempo va despacio, para leer. Y mientras algo espera, no corre.
    if (_pendiente != null || _lleva) {
      paso = min(paso, despacio);
    } else if (a.pendientes.any((x) => x.espera)) {
      paso = min(paso, ritmos[2]);
    }
    _debe += dt * paso * (a.fuera ? prisaDeViaje : !a.ataque && !a.guerra && (a.hora < 6 || a.hora > 22.6) ? prisaDeNoche : 1);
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
        _son('campana');
        return;
      }
      // Despacio, el reloj va de diez en diez minutos.
      if (ritmo < 3 || a.paso % 3 == 0) cambia = true;
      if (a.paso % 3 == 0) _miraConsejos();
      if (a.oferta.isNotEmpty && !a.fuera && a.asuntos.isEmpty) {
        _debe = 0;
        _pon(0);
        _guarda();
        _son('hallazgo');
        return;
      }
      a.fuera ? _leidas = a.cronica.length : _suena();
      if (a.dia != _dia) {
        _dia = a.dia;
        _guarda();
        if (ritmo < 4 && a.dia <= gracias.length && !a.fuera && widget.memoria.numero('aldea_gracias', 0) >> (a.dia - 1) & 1 == 0) {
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
        _Golpes.ladra(a);
        if (ritmo > 1) _pon(1);
        _acerca(a.zombis.reduce((x, y) => x.sitio.a(centro) < y.sitio.a(centro) ? x : y).sitio.hacia(centro, 5));
      }
      _atacaban = a.ataque;
      // Aparece algo que hacer: si urge, o si se estaba dejando pasar el rato, se para.
      if (a.paso % 6 == 0) {
        final n = a.ahora;
        if (n != null && n.id != _visto && (n.urge || ritmo == 4)) {
          _visto = n.id;
          if (n.urge) _son('campana');
          _avisaDe(n.id, abre: n.urge);
        }
        _visto = n?.id ?? '';
      }
      if (a.pendientes.lastOrNull case final x? when x.id > _ultimoP && !a.fuera) {
        _ultimoP = x.id;
        _son(_asuntosMalos.contains(x.clave) ? 'cuerno' : 'campana', fuerza: .6);
        _avisaDe(_claveDe(x));
        cambia = true;
      }
      if (a.asuntos.isNotEmpty || a.final_ != null) {
        _debe = 0;
        _para();
        return;
      }
    }
    mundo.parte = _debe.clamp(0, 1);
    if (_sigue) {
      final o = deP(mundo.donde(Mundo.tu, a.yo.sitio));
      mundo.vista = Offset.lerp(mundo.vista, o, min(1, dt * 3))!;
      if (a.yo.destino == null) _sigue = false;
    }
    mundo.avisa();
    if (cambia || mundo.reloj > _noticiaHasta && _noticia != null) setState(() {});
  }

  /// Llega algo que atender: se dice a un lado y el tiempo baja al paso normal, pero no se para.
  void _avisaDe(String clave, {bool abre = false}) {
    _limpio = false;
    _asoma = clave;
    _asomaHasta = mundo.reloj + 6;
    if (abre && _abajoLibre && _abierta.isEmpty) _abierta = clave;
    if (ritmo > 1) _pon(1);
  }

  /// No hay nada elegido en el mapa.
  bool get _abajoLibre => _tocada < 0 && _sitio == null && _mide == null && !_yo;

  /// La vista, a donde pasa, por debajo del globo.
  void _mira(Pendiente x) {
    final p = x.asunto == null ? null : a.persona(x.asunto!.quien), s = x.sitio ?? (x.clave == 'protesta' ? plaza : p?.sitio);
    mundo.elegida = p?.id ?? -1;
    if (s != null && mundo.escala > 0) _bajoElGlobo(s);
    mundo.avisa();
  }

  void _bajoElGlobo(Punto s) {
    final e = mundo.enValle ? mundo.justa(_marco) : mundo.escala;
    _vuelaA(deP(s) - Offset(0, _alto * .2 / e), e);
  }

  /// Abre o recoge lo que espera a un lado.
  void _despliega(String clave) {
    _toque();
    final ya = _abierta == clave;
    _suelta();
    if (ya) return;
    setState(() {
      _abierta = clave;
      _asoma = '';
    });
    if (_pendiente case final x?) _mira(x);
  }

  void _resuelve(Pendiente x, int i) {
    _toque();
    final r = a.resuelve(x, i);
    _suelta();
    _leidas = a.cronica.length;
    if (r.isNotEmpty) _di(r);
    _guarda();
    if (a.final_ != null) return unawaited(_acaba());
    if (a.asuntos.isNotEmpty) _para();
  }

  void _envia(Pendiente x, Persona p) {
    _toque();
    _di(a.envia(x, p));
    _suelta();
    _guarda();
    if (ritmo == 0) _pon(1);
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
    _toque();
    mundo.elegida = a.persona(id) == null ? -1 : id;
    setState(() => _tocada = id);
    mundo.avisa();
  }

  void _suelta() {
    mundo
      ..elegida = -1
      ..casaElegida = -1
      ..solar = -1
      ..plano = null
      ..zona = null;
    setState(() {
      _tocada = -1;
      _sitio = null;
      _mide = null;
      _yo = false;
      _abierta = '';
    });
    mundo.avisa();
  }

  void _tocaMapa(Offset o) {
    if (a.asuntos.isNotEmpty || a.oferta.isNotEmpty) return;
    if (_orden case final x?) {
      a.ordena(x, aP(o));
      mundo.anade('onda', aP(o), color: brasa);
      _son(x == Orden.fuego ? 'mosquete' : 'martillo1');
      _orden = null;
      if (ritmo == 0) _pon(1);
      return setState(() {});
    }
    if (mundo.enValle) return _tocaValle(o);
    // Con un edificio en la mano, se lleva de un solar a otro.
    if (mundo.plano case (final q, _)?) {
      final k = mundo.solarEn(o);
      return k < 0 ? null : _planea(q, k);
    }
    // Te has buscado: el suelo es un paseo.
    final paseo = _yo;
    if ((deP(mundo.donde(Mundo.tu, a.yo.sitio)) - o).distance < max(.7, 22 / mundo.escala)) return _buscate();
    final p = mundo.enPunto(o), b = p == null ? mundo.bichoEn(o) : null;
    if (p != null || b != null) return _toca(p?.id ?? b!.id);
    final habia = _tocada >= 0 || _sitio != null || _mide != null || _abierta.isNotEmpty;
    _suelta();
    final g = mundo.graciaEn(o);
    if (g >= 0) return _curiosea(g);
    final t = mundo.enAldea(o);
    if (t case ('apuro', final id)) {
      if (a.pendientes.where((x) => x.id == id).firstOrNull case final x?) x.espera ? _despliega(_claveDe(x)) : setState(() => _di('${a.persona(x.quien)?.nombre ?? 'Alguien'} se encarga.'));
      return;
    }
    if (t != null) {
      _toque();
      mundo
        ..casaElegida = t.$1 == 'casa' ? t.$2 : -1
        ..avisa();
      return setState(() => _sitio = t);
    }
    if (paseo) {
      if (!a.enPie) return setState(() => _di('Todavía no te tienes en pie.'));
      a.ve(aP(o));
      _yo = true;
      return _anda();
    }
    // Un solar libre es una pregunta; un trozo de bosque, otra.
    final k = mundo.solarEn(o);
    if (k >= 0 && a.hay(Edificio.hoguera)) {
      _toque();
      mundo
        ..solar = k
        ..avisa();
      return setState(() => _sitio = ('solar', k));
    }
    if (mundo.arbolEn(o)) {
      _toque();
      mundo
        ..zona = aP(o)
        ..avisa();
      return setState(() => _sitio = ('bosque', 0));
    }
    // Las huellas se leen. Y si no hay nada, se quitan los mandos: solo la aldea.
    if (mundo.huellaEn(o) case final x?) return setState(() => _di(x));
    if (!habia) setState(() => _limpio = !_limpio);
  }

  /// Un edificio sobre un solar, a ver cómo queda.
  void _planea(Edificio q, int k) {
    _toque();
    mundo
      ..solar = k
      ..plano = (q, k)
      ..avisa();
    setState(() {
      _abierta = '';
      _tocada = -1;
      _sitio = ('solar', k);
    });
    // Que la tarjeta no lo tape.
    _vuelaA(deP(parcelas[k]) + Offset(0, _alto * .18 / mundo.justa(_marco)), mundo.justa(_marco));
  }

  void _buscate() {
    _toque();
    _suelta();
    setState(() => _yo = true);
    _acerca(a.yo.sitio);
  }

  /// Mirando de lejos: a la aldea se baja, y de lo demás sale su tarjeta.
  void _tocaValle(Offset o) {
    final t = mundo.enElValle(o);
    if (t == null) return _suelta();
    if (t.$1 == 'casa') {
      _toque();
      _suelta();
      return _acerca(centro);
    }
    if (t.$1 == 'gracia') return _curiosea(gracias.length + t.$2);
    _toque();
    setState(() {
      _tocada = -1;
      _sitio = t;
    });
    // Que la tarjeta no lo tape.
    _vuelaA((t.$1 == 'lugar' ? mundo.lugarEn(t.$2) : mundo.valle.vecina(t.$2)) + Offset(0, _alto * .08 / mundo.escala), mundo.escala);
  }

  /// Manda ya al mejor equipo. El resto de opciones está en el panel del mundo.
  void _manda(int lugar, int aldea, Mision m, Viaje v, List<Persona> l) {
    _toque();
    if (!a.manda(lugar, aldea, m, v, l)) return;
    _di('${l.map((p) => p.nombre).join(', ')} salen hacia ${aldea >= 0 ? a.vecinas[aldea].nombre : a.lugares[lugar].sitio.nombre}');
    _leidas = a.cronica.length;
    _guarda();
    _suelta();
  }

  /// Una de las cosas raras que hay por la nieve. Se apunta cuáles has visto, de una partida a otra. Tras las de la aldea van las del valle.
  void _curiosea(int k) {
    _toque();
    final eran = widget.memoria.numero('aldea_gracias', 0), son = eran | 1 << k;
    if (son != eran) {
      widget.memoria.ponNumero('aldea_gracias', son);
      _son('hallazgo');
    }
    final n = [for (var i = 0; i < gracias.length + graciasValle.length; i++) if (son >> i & 1 == 1) i].length;
    setState(() => _di('${k < gracias.length ? gracias[k].frase(a) : graciasValle[k - gracias.length].frase}\nCuriosidad $n de ${gracias.length + graciasValle.length}'));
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
    // Suena lo que se ha usado, no la mejor arma que haya en la aldea.
    if (a.disparos.where((d) => d.$4 == a.paso).firstOrNull case final d?) _son(switch (d.$3) { Arma.mosquete => 'mosquete', Arma.arco || Arma.ballesta => 'flecha', _ => 'tajo' }, fuerza: .7);
    if (a.tiros.any((d) => d.$4 == a.paso)) _son(a.tiros.last.$3 == Maquina.canon ? 'mosquete' : 'flecha');
    if (a.cronica.length == _leidas) return;
    final (_, t, g) = a.cronica.last;
    _leidas = a.cronica.length;
    _noticia = t;
    _noticiaHasta = mundo.reloj + (g ? 6 : 3.5);
    if (t.contains('horda') || t.contains('ventisca') || t.startsWith('Arde') || t.startsWith('¡') || t.contains('humo en el horizonte') || t.contains('agujero')) {
      _son('campana');
    } else if (t.startsWith('Muere') || t.contains('ya no es')) {
      _son('pena');
    } else if (t.contains('descubre')) {
      _son('hallazgo');
    } else if (t.startsWith('Terminada')) {
      _son('obra');
    }
  }

  /// Algo pide respuesta, o se ha acabado.
  void _para() {
    mundo.parte = 1;
    _pon(0);
    _guarda();
    if (a.final_ != null) return unawaited(_acaba());
    final s = a.asuntos.first;
    if (s.tipo == 'primavera') {
      widget.memoria.ponNumero('aldea_primaveras', widget.memoria.numero('aldea_primaveras', 0) + 1);
      // Primero se ve lo que habéis hecho; luego se decide qué viene.
      unawaited(_enPrimavera());
    }
    _enfoca(s);
    _son(const {'mordida', 'protesta', 'plaga', 'huelga', 'choque', 'tributo'}.contains(s.tipo) ? 'cuerno' : 'campana');
  }

  /// Lleva la vista a donde pasa, por debajo de la tarjeta del asunto.
  void _enfoca(Asunto x) {
    if (a.fuera) return;
    final p = a.persona(x.quien), s = x.tipo == 'puerta' ? a.puertaDel(a.caso!.puerta).hacia(centro, 1.5) : x.tipo == 'protesta' ? plaza : p?.sitio;
    mundo.elegida = p?.id ?? -1;
    if (s != null && mundo.escala > 0) {
      _bajoElGlobo(s);
    }
    mundo.avisa();
  }

  /// La película y, al salir, lo que queda escrito.
  Future<void> _enPrimavera() async {
    if (a.marcas['cronica'] == a.ciclo) return;
    a.marcas['cronica'] = a.ciclo;
    final c = a.cronicaFinal;
    guardaCronica(widget.memoria, c);
    await _estreno();
    if (mounted) await _leeCronica(context, a, c);
  }

  /// La película, una sola vez por final. Si no hay nada que contar, no sale.
  Future<void> _estreno() async {
    if (!a.hayPelicula || a.marcas['cine'] == a.dia) return;
    a.marcas['cine'] = a.dia;
    _guarda();
    await _proyecta(context, a, todo: a.final_ != null);
  }

  Future<void> _acaba() async {
    if (a.dia > widget.memoria.numero('aldea_dias', 0)) widget.memoria.ponNumero('aldea_dias', a.dia);
    guardaCronica(widget.memoria, a.cronicaFinal);
    await _estreno();
    if (!mounted) return;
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
      ..vista = deP(centro)
      ..avisa();
    _son('campana');
    await _abre(() => _panelAnos(context, a));
  }

  void _responde(int i) {
    _toque();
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
    if (a.final_ != null) return unawaited(_acaba());
    if (a.ciclo != _ciclo) {
      unawaited(_otroInvierno());
    } else if (a.asuntos.isNotEmpty) {
      _para();
    } else if (a.caso?.fase == Pesquisa.mirar) {
      // Se queda parado delante de la puerta: lo siguiente es mirarla.
      setState(() {});
    } else {
      _pon(_antes);
    }
    mundo.avisa();
  }

  /// Abre un panel con el tiempo parado, y luego sigue como iba.
  Future<void> _abre(Future<void> Function() f) async {
    if (_abierto) return;
    _toque();
    final r = ritmo;
    _pon(0);
    _abierto = true;
    await f();
    _abierto = false;
    if (!mounted) return;
    _guarda();
    _tocada = -1;
    _sitio = null;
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
        backgroundColor: tintaA,
        body: a.visita != null ? _EnSitio(a, key: ValueKey(a.visita), alSalir: _salesDelSitio, alGuardar: _guarda) : a.fuera ? _camino(asunto) : LayoutBuilder(builder: (context, z) {
          final s = z.biggest;
          _alto = s.height;
          _marco = s;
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
                  _vuelo.stop();
                  mundo
                    ..escala = _escala0 * d.scale
                    ..arrastra(d.localFocalPoint - _foco)
                    ..encuadra(s)
                    ..avisa();
                  _foco = d.localFocalPoint;
                },
                onTapUp: (d) => _tocaMapa(mundo.alDibujo(d.localPosition, s)),
                child: DragTarget<int>(
                  onWillAcceptWithDetails: (_) => _pendiente?.sitio != null,
                  onAcceptWithDetails: (d) {
                    if (_pendiente case final x?) {
                      if (a.persona(d.data) case final p?) _envia(x, p);
                    }
                  },
                  builder: (_, _, _) => RepaintBoundary(child: CustomPaint(painter: _alFuego.contains(asunto?.tipo) ? NochePintor(a, mundo, gente: _corro(a), alto: asunto!.tipo == 'puerta_juicio' ? .235 : .78) : MapaPintor(mundo, quieto: quieto), size: Size.infinite)),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: _Calla(_limpio && asunto == null && a.oferta.isEmpty && !a.ataque && !(a.ahora?.urge ?? false), Column(children: [
                      _cabecera(),
                      const SizedBox(height: 6),
                      _medidores(),
                      const SizedBox(height: 6),
                      if (asunto == null && a.oferta.isNotEmpty && _saludo >= _bienvenida.length)
                        Expanded(child: Align(alignment: Alignment.topCenter, child: _Cartas(a, _coge)))
                      else if (asunto == null) ...[
                        Expanded(
                          child: Stack(children: [
                            if (_pendiente == null && _saludo >= _bienvenida.length) Align(alignment: Alignment.bottomRight, child: _lupa(s)),
                            _lado(),
                          ]),
                        ),
                        const SizedBox(height: 8),
                        _abajo(),
                      ] else
                        Expanded(child: Align(alignment: asunto.tipo == 'puerta_juicio' ? Alignment.bottomCenter : Alignment.topCenter, child: asunto.tipo == 'puerta_juicio' ? _Juicio(a, asunto, _responde, key: ValueKey(a.caso), alCuaderno: () => unawaited(_abre(() => _panelCaso(context, a)))) : _Tarjeta(a, asunto, _responde))),
                    ])),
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

  /// De viaje: el mapa grande, o la fogata, y encima una hoja. Lo de casa ya no depende de ti.
  Widget _camino(Asunto? asunto) => Stack(children: [
        Positioned.fill(
          child: asunto?.tipo == 'fogata' ? RepaintBoundary(child: CustomPaint(painter: NochePintor(a, mundo), size: Size.infinite)) : _ValleChico(a, a.tuya!.lugar, a.tuya!.aldea, lleno: true),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: LayoutBuilder(
                  builder: (_, z) => Column(children: [
                    _cabecera(),
                    const Spacer(),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: z.maxHeight * (asunto?.tipo == 'fogata' ? .64 : .78)),
                      child: asunto == null ? SingleChildScrollView(child: _EnCamino(a)) : _Tarjeta(a, asunto, _responde),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]);

  /// La barra de quien has tocado, o los mandos de siempre.
  Widget _abajo() {
    void va(Quiere q) {
      _toque();
      a.veA(_tocada, q);
      _anda();
    }

    if (a.persona(_tocada) case final p?) return _BarraPersona(a, p, alHacer: va, alVer: () => unawaited(_ficha(p)), alCerrar: _suelta, alDecir: (t) => setState(() => _di(t)));
    if (a.bicho(_tocada) case final b?) return _BarraBicho(a, b, alIr: () => va(Quiere.bicho), alCerrar: _suelta);
    if (_sitio case ('perdidos', final k)) {
      if (a.perdidos.where((g) => g.id == k).firstOrNull case final g?) {
        return _barraPerdidos(a, g, alCerrar: _suelta, alMandar: () {
          _toque();
          final p = a.busca(g);
          setState(() => _di(p == null ? 'Ahora no puede ir nadie.' : '${p.nombre} sale a buscar.'));
          if (ritmo == 0) _pon(_antes);
        }, alIr: () {
          _toque();
          a.ve(g.sitio);
          _suelta();
          _anda();
        });
      }
    }
    if (_sitio case ('solar', final k)) {
      return _BarraSolar(a, k, mundo.plano?.$1, alElegir: (q) => _planea(q, k), alPedir: (p) {
        _pide(p, en: k);
      }, alCerrar: _suelta);
    }
    if (_sitio case ('bosque', _) when mundo.zona != null) {
      final s = mundo.zona!;
      return _barraBosque(a, s, alTalar: () {
        final ya = a.tala != null && a.tala!.a(s) < .5;
        _toque('tajo');
        a.talaEn(ya ? null : s);
        _suelta();
        setState(() => _di(ya ? 'Vuelven a talar donde les pille mejor.' : 'Se tala ahí hasta que no quede nada.'));
      }, alCerrar: _suelta);
    }
    if (_mide case final s?) {
      return _barraMedida(a, _medidas(a).firstWhere((m) => m.sector == s), alPoner: () {
        _toque();
        a.prioriza(s);
        setState(() {});
      }, alCuentas: () => unawaited(_abre(() => _panelCuentas(context, a))), alCerrar: _suelta);
    }
    if (_yo) return _barraTuya(a, alCerrar: _suelta);
    if (_sitio case ('muro', _)) return _barraMuro(a, alPedir: _pide, alCerrar: _suelta);
    if (_sitio case ('casa', final k)) {
      if (a.casas.where((h) => h.parcela == k).firstOrNull case final h?) return _barraCasa(a, h, alPedir: _pide, alVer: (p) => unawaited(_ficha(p)), alCerrar: _suelta);
    }
    if (_sitio case final t? when t.$1 == 'lugar' || t.$1 == 'vecina') return _BarraSitio(a, t, alMandar: _manda, alCerrar: _suelta, alElegir: () => unawaited(_abre(() => _panelMundo(context, a, enLugar: t.$1 == 'lugar' ? t.$2 : -1, enAldea: t.$1 == 'vecina' ? t.$2 : -1))));
    return _loDeAhora();
  }

  void _pide(Proyecto p, {int en = -1}) {
    _toque('martillo1');
    a.pide(p, en: en);
    if (en >= 0) _suelta();
    setState(() => _di(a.alcanza(p) ? 'Pedido: ${p.nombre.toLowerCase()}. Va lo primero.' : 'Sitio guardado. ${a.loQueFalta(p)}'));
  }

  /// Volver, la franja del día y el paso del tiempo.
  Widget _cabecera() {
    return Row(children: [
      _redonda('i_atras', 'Volver', () => Navigator.maybePop(context), tam: 48),
      const SizedBox(width: 6),
      Expanded(child: _Franja(a)),
      const SizedBox(width: 6),
      Tecla(key: ValueKey(ritmo == 0 ? 'corre' : 'pausa'), dice: ritmo == 0 ? 'Seguir' : 'Parar', minimo: 48, redonda: true, color: ritmo == 0 ? naranjaA : Tono.tabla, relleno: const EdgeInsets.all(12), alTocar: () => _pon(ritmo == 0 ? _antes : 0), child: Icono(ritmo == 0 ? 'i_ritmo1' : 'i_ritmo0', 28)),
      const SizedBox(width: 6),
      Tecla(
        key: const ValueKey('prisa'),
        dice: _antes == 4 ? 'Deprisa, hasta que pase algo. Cambiar' : 'Velocidad $_antes de 3. Cambiar',
        minimo: 48,
        redonda: true,
        relleno: const EdgeInsets.all(8),
        alTocar: () {
          _toque();
          _antes = _antes % 4 + 1;
          ritmo == 0 ? setState(() {}) : _pon(_antes);
        },
        child: Center(widthFactor: 1, heightFactor: 1, child: SizedBox(width: 34, child: Text(_antes == 4 ? '»' : '×$_antes', textAlign: TextAlign.center, textScaler: TextScaler.noScaling, style: ax(Letra.boton).copyWith(fontSize: 18)))),
      ),
    ]);
  }

  /// Acercar o alejar, encontrarte y todo lo demás que se puede mandar.
  Widget _lupa(Size s) {
    // Si lo de abajo ocupa mucho, sobran por este orden: buscarte, la lupa, mandar y las obras.
    return LayoutBuilder(builder: (_, z) {
      final n = z.maxHeight ~/ 56;
      return Column(mainAxisSize: MainAxisSize.min, children: [
        if (n > 2)
          _redonda(mundo.enValle ? 'i_mas' : 'i_menos', mundo.enValle ? 'Ver la aldea' : 'Ver el valle', () {
            _toque();
            _suelta();
            mundo.enValle ? _acerca() : _aleja();
          }, key: const ValueKey('lupa0')),
        if (n > 3 && !mundo.enValle)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Tecla(key: const ValueKey('lupa1'), dice: 'Ir a donde estás', minimo: 48, redonda: true, color: _yo ? salvia : Tono.tabla, relleno: const EdgeInsets.all(10), alTocar: _buscate, child: const CustomPaint(size: Size.square(28), painter: _CoronaPintor())),
          ),
        if (n > 0) Padding(padding: const EdgeInsets.only(top: 8), child: _BotonObras(a, () => unawaited(_abre(_ordenes.first.$5)))),
        if (n > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Stack(clipBehavior: Clip.none, children: [
              _redonda('i_lista', 'Más cosas que mandar', _mandar, key: const ValueKey('mandar')),
              if (_ordenes.any((o) => o.$6)) Positioned(right: 0, top: 0, child: _punto()),
            ]),
          ),
      ]);
    });
  }

  /// Fuego, comida, techo y confianza. Y al otro lado, lo que se persigue ahora.
  Widget _medidores() {
    final libre = a.asuntos.isEmpty && a.oferta.isEmpty;
    return Row(children: [
      for (final m in _medidas(a)) ...[
        _Medidor(m, a.prioridades.contains(m.sector), _mide == m.sector, () {
          if (!libre) return;
          _toque();
          final ya = _mide == m.sector;
          _suelta();
          if (!ya) setState(() => _mide = m.sector);
        }),
        const SizedBox(width: 4),
      ],
      const Spacer(),
      _Meta(a, libre ? () => unawaited(_abre(() => a.pesquisa && a.hordaCerca == null ? _panelCaso(context, a) : _panelMeta(context, a))) : null),
    ]);
  }

  /// Lo que se puede mandar, cada cosa con su frase.
  List<_Orden> get _ordenes => [
        ('obras', 'Obras', 'Qué se levanta, dónde y en qué orden', 'i_obra', () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AldeaMesa(a: a))), false),
        ('economia', 'Economía', 'Qué dos cosas van primero: comida, leña, muro…', 'i_oficio', () => _panelEconomia(context, a), false),
        ('gente', 'Gente', 'Quién te apoya, quién no, y qué piden', 'i_gente', () => _panelGente(context, a), a.conocidas.any((x) => x.trato < -12 && a.puedeHablar(x)) || a.promesas.any((x) => x.hasta - a.dia < 2) || a.enemigos.isNotEmpty || a.hechos.any((h) => a.dia - h.dia < 3 && a.puedeExplicar(h) && a.vaMal(h))),
        ('mundo', 'Mundo', 'Mandar gente fuera, tratar con otras aldeas o ir tú', 'i_mundo', () => _panelMundo(context, a), false),
        ('leyes', 'Leyes', 'Las normas de la aldea. Se votan, o no', 'i_ley', () => _panelLeyes(context, a), false),
        ('aldea', 'Aldea', 'Casas, inventos y vuestra historia', 'm_casa', () => _panelAldea(context, a), false),
      ];

  Future<void> _mandar() async {
    _Orden? o;
    await _abre(() async => o = await _panelMandar(context, _ordenes, widget.memoria));
    if (o != null && mounted) await _abre(o!.$5);
  }

  /// Lo que falta por mandar abajo: las órdenes de la batalla, o nada. Los avisos van a un lado.
  Widget _loDeAhora() {
    if (_saludo < _bienvenida.length) return const SizedBox();
    if (_orden != null) return const Align(alignment: Alignment.centerLeft, child: _Tira('Toca en el mapa dónde', icono: 'i_centro'));
    return a.ataque && !a.guerra || a.hordaCerca != null && a.ahora == null ? _tresOrdenes(a, _orden, _manda3) : const SizedBox();
  }

  /// A un lado, un disco por cada cosa que espera. A su derecha, el globo abierto o, si no, lo último que se ha dicho.
  Widget _lado() {
    if (_saludo < _bienvenida.length) {
      final (i, t, b) = _bienvenida[_saludo];
      return Align(
        alignment: Alignment.topCenter,
        child: _Aviso(key: const ValueKey('ahora'), claveTitulo: const ValueKey('ahora_texto'), dibujo: Icono(i, 40), titulo: t, dentro: [
          _Opcion(b, () {
            _toque();
            if (_saludo == 0) _acerca(centro);
            setState(() => _saludo++);
            widget.memoria.ponNumero('aldea_saludo', _saludo);
            if (_saludo == _bienvenida.length) _pon(1);
          }, key: const ValueKey('ahora_boton'), fuerte: true),
        ]),
      );
    }
    final p = _orden != null || a.ataque && !a.guerra ? null : a.ahora, l = [for (final x in a.pendientes) if (x.espera) x], x = l.contains(_pendiente) ? _pendiente : null, mio = p != null && _abierta == p.id;
    String nombra(Pendiente x) => x.asunto?.titulo ?? apuros[x.clave]!.titulo;
    final reciente = mundo.reloj <= _asomaHasta;
    return LayoutBuilder(
      builder: (_, z) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (p != null || l.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (p != null) _Disco(key: const ValueKey('aviso'), dice: p.texto, dibujo: Icono(p.icono, 26), queda: p.urge ? 1 : 0, mal: p.urge, abierto: mio, alTocar: () => _abrePaso(p)),
              for (final x in l)
                Padding(
                  padding: EdgeInsets.only(top: p != null || x != l.first ? 6 : 0),
                  child: _Disco(
                    key: ValueKey('lado_${x.id}'),
                    dice: nombra(x),
                    dibujo: a.persona(x.asunto?.quien ?? x.otro) != null ? _figura(a.persona(x.asunto?.quien ?? x.otro)!, 26) : Icono(x.asunto == null ? apuros[x.clave]!.icono : _iconoAsunto(x.asunto!), 26),
                    queda: (x.hasta - a.paso) / (x.hasta - x.desde),
                    mal: (x.hasta - a.paso) < (x.hasta - x.desde) * .3,
                    abierto: x == _pendiente,
                    alTocar: () => _despliega(_claveDe(x)),
                  ),
                ),
            ]),
          ),
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: z.maxHeight * .82),
            child: x != null
                ? AnimatedOpacity(
                    opacity: _lleva ? .3 : 1,
                    duration: const Duration(milliseconds: 120),
                    child: x.asunto != null
                        ? _Tarjeta(a, x.asunto!, (i) => _resuelve(x, i), alCerrar: () => _despliega(_abierta))
                        : _TarjetaApuro(a, x, alMandar: (p) => _envia(x, p), alCoger: (v) => mounted ? setState(() => _lleva = v) : null, alCerrar: () => _despliega(_abierta)),
                  )
                : mio
                    ? _Aviso(
                        key: const ValueKey('ahora'),
                        claveTitulo: const ValueKey('ahora_texto'),
                        titulo: p.texto,
                        banda: p.urge ? Tono.peligro : null,
                        cierra: 'ahora_luego',
                        alCerrar: () {
                          _toque();
                          _abierta = '';
                          setState(() => a.luego(p));
                        },
                        dentro: [_Opcion(p.boton, () => _hazPaso(p), key: const ValueKey('ahora_boton'), fuerte: true)],
                      )
                    : _consejo >= 0
                        ? _Consejo(_consejo, () {
                            _toque();
                            setState(() => _consejo = -1);
                          })
                        : reciente && p != null && _asoma == p.id
                            ? _Tira(p.texto, alTocar: () => _abrePaso(p))
                            : reciente && l.any((x) => _claveDe(x) == _asoma)
                                ? Padding(padding: EdgeInsets.only(top: 54.0 * ((p == null ? 0 : 1) + l.indexWhere((x) => _claveDe(x) == _asoma))), child: _Tira(nombra(l.firstWhere((x) => _claveDe(x) == _asoma)), alTocar: () => _despliega(_asoma)))
                                : _noticia != null && mundo.reloj <= _noticiaHasta
                                    ? _Tira(_noticia!)
                                    : const SizedBox(),
          ),
        ),
      ]),
    );
  }

  void _abrePaso(Paso p) {
    _despliega(p.id);
    if (_abierta != p.id || mundo.enValle) return;
    if (p.sitio ?? a.persona(p.quien)?.sitio case final s?) _bajoElGlobo(s);
  }

  void _hazPaso(Paso p) {
    _toque();
    _abierta = '';
    // Lo que se construye se decide en el mapa.
    if (p.obra?.que case final q? when a.solares.isNotEmpty) {
      a.luego(p);
      return _planea(q, a.solares.first);
    }
    final q = a.persona(p.quien);
    if (p.haz == null) {
      a.luego(p);
      if (q != null) unawaited(_abre(() => _panelHabla(context, a, q)));
      return;
    }
    final t = a.hazPaso(p);
    _leidas = a.cronica.length;
    setState(() => _di(t));
    _guarda();
    // Lo que se manda, se ve: el valle si alguien sale, y su cara si es de alguien.
    if (p.lugar >= 0) {
      _aleja();
    } else if (p.sitio case final s?) {
      _acerca(s);
    } else if (q != null) {
      _acerca(q.sitio);
    }
    if (p.id == 'semana') {
      unawaited(_abre(() => _proyecta(context, a, corta: true)));
    } else if (p.id == 'caso_mirar') {
      unawaited(_abre(() => _panelCaso(context, a)));
    } else if (ritmo == 0) {
      _pon(_antes);
    }
  }
}

/// Lo último que ha pasado.
class _Papel extends StatelessWidget {
  const _Papel(this.t);
  final String t;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: _hoja(Tono.clara, sombra: 2),
        child: Row(mainAxisSize: MainAxisSize.min, children: [const Icono('i_libro', 22), const SizedBox(width: 8), Flexible(child: Text(t, style: ax(Letra.texto)))]),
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 18),
                    child: Row(children: [
                      Icono(_iconoDe(Edificio.cabana, max(1, a.etapa.index)), 72),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(a.retirada ? 'Dejas la silla' : 'Fin de tu mandato', style: ax(Letra.boton, color: a.primavera || a.retirada ? tintaA : naranjaA)),
                          Text(a.final_ ?? '', style: ax(Letra.titulo, color: a.primavera || a.retirada ? tintaA : Tono.crema)),
                        ]),
                      ),
                    ]),
                  ),
                  _pagina(a.cronicaFinal, a: a),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: _hoja(papel, sombra: 5, curva: 28),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
                      if (a.hayPelicula) ...[const SizedBox(height: 10), Boton('Vuestra película', () => unawaited(_proyecta(context, a, todo: true)), key: const ValueKey('aldea_pelicula'), fuerte: false, sub: 'Veinte segundos, y un cartel para compartir')],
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

/// Se quita de en medio para que solo quede la aldea.
class _Calla extends StatelessWidget {
  const _Calla(this.calla, this.child);
  final bool calla;
  final Widget child;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        excluding: calla,
        child: IgnorePointer(ignoring: calla, child: AnimatedOpacity(opacity: calla ? 0 : 1, duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 260), child: child)),
      );
}
