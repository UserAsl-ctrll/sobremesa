/// El mapa de Empalizada: el valle entero y la aldea, desde arriba, en un solo dibujo que va de lejos a cerca sin cambiar de lienzo.
///
/// Todo se mide en casillas, las mismas que usan las reglas. `Mundo` guarda desde dónde se mira y `MapaPintor` lo pinta por capas:
/// suelo, sombras, trastos, edificios, gente, muro, copas, efectos, niebla, noche y letreros.
/// Lo que hace cada cual con las manos está en `aldea_escena`; los sitios a los que se va, en `aldea_sitio`.
library;

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'aldea_bosque.dart';
import 'aldea_caritas.dart';
import 'aldea_casas.dart';
import 'aldea_colores.dart';
import 'aldea_gracias.dart';
import 'aldea_huellas.dart';
import 'aldea_viejas.dart';
import 'aldea_lugares.dart';
import 'aldea_minions.dart';
import 'aldea_pincel.dart';
import 'aldea_reglas.dart';
import 'aldea_suelo.dart';

export 'aldea_gracias.dart' show gracias, graciasValle;
export 'aldea_suelo.dart' show Valle, deP, valleTodo;

part 'aldea_capas.dart';
part 'aldea_escena.dart';
part 'aldea_obra.dart';
part 'aldea_sitio.dart';

Punto aP(Offset o) => Punto(o.dx, o.dy);

/// Por debajo de estos puntos por casilla se está mirando el valle.
const cortaValle = 9.0;

/// La pieza de un edificio en pie. Las obras van aparte, en `aldea_obra.dart`.
String _piezaDe(Casa h) => casa(h.que, h.nivel, h.parcela);

/// Lo que hay en un punto: de lejos, 'casa', 'lugar', 'vecina' o 'gracia'; de cerca, 'casa', 'muro', 'perdidos' o 'apuro'. Y su número.
typedef Toque = (String, int);

/// Cómo está el campo ese día.
Tiempo tiempoDe(Aldea a) => a.verde ? Tiempo.primavera : a.diaInv <= 3 ? Tiempo.otono : a.diaInv <= 6 || a.diaInv >= finInvierno - 1 ? Tiempo.primeras : Tiempo.invierno;

/// Algo que pasa y se va: polvo, un «+3», un golpe. `que` decide el dibujo.
class Efecto {
  Efecto(this.que, this.sitio, this.nace, {this.texto = '', this.icono = '', this.color = Colors.white});
  final String que, texto, icono;
  final Offset sitio;
  final double nace;
  final Color color;
}

/// Quien ha caído, gente o criatura. Se queda en el suelo un rato y se va borrando.
class Caido {
  Caido(this.sitio, this.giro, this.nace, {this.pinta, this.tipo = Muerto.normal, this.id = 0});
  final Offset sitio;
  final double giro, nace;
  final Pinta? pinta;
  final Muerto tipo;
  final int id;
  double get dura => pinta == null ? 7 : 16;
}

/// Lo que se ve: la aldea y desde dónde se mira.
class Mundo extends ChangeNotifier {
  Mundo(this.a, this.semilla, {this.lejos = false, this.cine = false}) {
    Texturas.listas.addListener(_repinta);
    unawaited(Texturas.carga());
  }
  final Aldea a;
  final int semilla;

  /// Para la portada: el valle, sin nadie a quien seguir.
  final bool lejos;

  /// Para la película: sin letreros, y con el suelo siempre entero.
  final bool cine;
  late final Valle valle = Valle(a.terreno);

  /// Dónde estaba cada cual antes del último paso, para que ande sin saltos.
  Map<int, Punto> antes = {};
  double parte = 1, reloj = 0;

  /// Hacia dónde mira cada cual, que gira poco a poco.
  final _giros = <int, double>{};
  double _girado = 0;

  /// Centro de la vista, en casillas, y puntos de pantalla por casilla.
  Offset vista = const Offset(28, 28);
  double escala = 0;

  /// Lo que se puede bajar de más, en puntos, cuando una tarjeta tapa la parte de abajo.
  double margen = 0;
  int elegida = -1;

  /// El edificio que se está mirando, por su parcela. Se le abre el tejado.
  int casaElegida = -1;

  /// Lo que se está decidiendo sobre el mapa: qué se levanta y en qué parcela, la parcela que se ha tocado o la zona de bosque.
  (Edificio, int)? plano;
  int solar = -1;
  Punto? zona;

  /// Puntos físicos por punto lógico. Lo dice la pantalla que lo enseña.
  double finura = 1;

  /// Cuánto tiembla la vista. Se va solo.
  double temblor = 0;
  final efectos = <Efecto>[];

  /// Quien está en el suelo, y cuándo le han dado a cada cual.
  final caidos = <Caido>[], heridos = <int, double>{};

  /// Lo que se ha pisado.
  final huellas = Huellas();

  /// El arma con la que se ha visto pelear a cada cual.
  final armados = <int, Arma>{};

  /// Tu número en `antes`.
  static const tu = -2;
  void avisa() => notifyListeners();

  // ---- El suelo, a trozos.
  Tiempo? _tiempo;
  int _diaSuelo = -1;
  late Losas _losas = _tendido(null);

  /// En la película, el suelo de antes. Se queda encima hasta que el nuevo está listo: así el invierno llega de una vez.
  Losas? _saliente;
  Losas _tendido(Tiempo? t) => Losas((c, z, nivel) => valle.pinta(c, z, t ?? _tiempo!, nivel: nivel, pisa: z.overlaps(cercaDeCasa) ? _pisado(a) : null, piedra_: (.30 + a.casas.where((h) => h.hecha).length * .03).clamp(.3, .75)));

  void _repinta() {
    _losas.olvida();
    avisa();
  }

  /// Al volver a la app, lo guardado en la tarjeta gráfica puede haberse perdido.
  void despierta() {
    NochePintor.olvida();
    Estampa.olvida();
    _repinta();
  }

  @override
  void dispose() {
    Texturas.listas.removeListener(_repinta);
    _losas.olvida();
    _saliente?.olvida();
    super.dispose();
  }

  void avanza() {
    antes = {for (final p in a.gente) p.id: p.sitio, for (final x in a.zombis) x.id: x.sitio, for (final b in a.bichos) b.id: b.sitio, tu: a.yo.sitio};
    final obras = {for (final h in a.casas) h.parcela: h.nivel}, faltaban = [...a.perdidos], estaban = [...a.gente], venian = [...a.zombis], salud = {for (final p in a.gente) p.id: p.salud};
    a.tic();
    _pisan();
    caidos.removeWhere((x) => reloj - x.nace > x.dura);
    for (final p in estaban) {
      if (a.gente.contains(p)) {
        if (p.salud < salud[p.id]! - 4) heridos[p.id] = reloj;
      } else if (a.rollo.vecino(p.id)?.muerto ?? false) {
        caidos.add(Caido(deP(p.sitio), _giros[p.id] ?? pi / 2, reloj, pinta: Pinta.de(p), id: p.id));
      }
    }
    for (final x in venian) {
      if (x.tipo != Muerto.hinchado && !a.zombis.contains(x) && a.sucesos.any((s) => s.$2 == 'muere' && s.$3 == a.paso && s.$1.a(x.sitio) < .1)) caidos.add(Caido(deP(x.sitio), _giros[x.id] ?? pi / 2, reloj, tipo: x.tipo, id: x.id.abs()));
    }
    // Lo que ha cambiado se nota: una casa que se termina, un grupo que aparece, un golpe en el muro.
    for (final h in a.casas) {
      if (h.nivel <= (obras[h.parcela] ?? 0)) continue;
      anade('obra', h.sitio, texto: h.nombre, color: const Color(0xFFFFE2A0));
      temblor = max(temblor, .5);
    }
    for (final g in faltaban) {
      if (!a.perdidos.contains(g)) anade('onda', g.sitio, texto: '+${g.gente.length}', icono: 'i_gente', color: const Color(0xFFBFE4D2));
    }
    for (final (s, que, cuando) in a.sucesos) {
      if (cuando != a.paso) continue;
      switch (que) {
        case 'muere':
          anade('golpe', s, color: const Color(0xFF7FA23F));
        case 'revienta':
          anade('bum', s, color: const Color(0xFFFF9148));
          temblor = 1;
        case 'grita':
          anade('onda', s, color: const Color(0xFFFF6B5B));
        case 'sale':
          anade('polvo', s);
        case 'golpe':
          anade('golpe', s, color: const Color(0xFFE8D9B8));
          temblor = max(temblor, .3);
      }
    }
  }

  /// Quien se ha movido deja huella: la gente, por fuera de las casas; los animales sueltos y lo que viene de noche, por donde sea.
  void _pisan() {
    final ya = a.paso.toDouble(), borra = a.ventisca ? .25 : 1.0;
    void anda(int id, Punto al, Pisa que, double dura, [double esc = 1]) {
      final de = antes[id];
      if (de == null) return;
      final o = deP(de), z = deP(al), d = (z - o).distance;
      if (d < .05 || d > 4 || que == Pisa.bota && a.casas.any((h) => h.hecha && h.que != Edificio.hoguera && (h.sitio.x - al.x).abs() < 1.7 && (h.sitio.y - al.y).abs() < 1.7)) return;
      huellas.anda(id, que, o, z, ya, dura * borra, esc: esc);
    }

    for (final p in a.gente) {
      anda(p.id, p.sitio, Pisa.bota, 18, p.menor ? .8 : 1.12);
    }
    if (a.enPie && !a.fuera) anda(tu, a.yo.sitio, Pisa.bota, 18, 1.2);
    for (final b in a.bichos) {
      if (b.especie != Especie.gallina && b.especie != Especie.cabra) anda(b.id, b.sitio, Pisa.de(b.especie), b.especie == Especie.perro ? 18 : 50, 1.15);
    }
    for (final x in a.zombis) {
      anda(x.id, x.sitio, x.tipo == Muerto.saqueador ? Pisa.bota : const [Pisa.muerto, Pisa.seta, Pisa.bicho][a.plaga.index], 60, tallaDe(x.tipo));
    }
    huellas.limpia(ya);
  }

  Punto donde(int id, Punto s) {
    final b = antes[id];
    if (b == null || b.a(s) > 4) return s;
    return Punto(b.x + (s.x - b.x) * parte, b.y + (s.y - b.y) * parte);
  }

  /// ¿Está en la cama? Quien cumple encierro, también, de noche.
  bool acostada(Persona p) => p.hace == Hace.duerme || p.hace == Hace.cama || p.hace == Hace.encierro && a.deNoche && a.hay(Edificio.calabozo);

  /// La casa y la cama de quien está acostado bajo techo: dónde tiene la cabeza y hacia dónde los pies.
  (Casa, Offset, double)? camaDe(Persona p) {
    if (!acostada(p) || p.destino != null && p.sitio.a(p.destino!) > .2) return null;
    final h = a.casas.where((h) => h.hecha && h.que != Edificio.hoguera && (h.sitio.x - p.sitio.x).abs() < 1.5 && (h.sitio.y - p.sitio.y).abs() < 1.5).firstOrNull;
    if (h == null) return null;
    final l = Estampa.camasDe(_piezaDe(h)), giro = giroDe(h.que, h.parcela);
    if (l.isEmpty) return null;
    final k = h.que == Edificio.enfermeria || h.que == Edificio.calabozo ? [for (final q in a.gente) if (q.hace == p.hace) q].indexOf(p) : p.plaza;
    var (o, g) = l[max(0, k) % l.length];
    // Con literas hay más gente que camas: a quien le toca abajo se le ve a los pies.
    if (k >= l.length) o += Offset.fromDirection(g, .45);
    return (h, deP(h.sitio) + Offset(o.dx * cos(giro) - o.dy * sin(giro), o.dx * sin(giro) + o.dy * cos(giro)), g + giro);
  }

  /// Dónde se ve a alguien: en su cama, si está acostado, o por donde va.
  Offset sitioDe(Persona p) => camaDe(p)?.$2 ?? deP(donde(p.id, p.sitio));

  /// Gira hacia `g` sin dar saltos.
  double _gira(int id, double g, double dt) {
    final ya = _giros[id];
    if (ya == null || dt > .3) return _giros[id] = g;
    final d = (g - ya + pi) % (2 * pi) - pi;
    return _giros[id] = ya + d * (1 - exp(-dt * 11));
  }

  /// Por dónde va cada pie: la zancada sale de lo que se ha andado, así nadie patina ni corre en el sitio.
  final _zancadas = <int, (Offset, double)>{};
  double zancada(int id, Offset o, double dt) {
    final (antes, fase) = _zancadas[id] ?? (o, id * 1.7);
    final d = (o - antes).distance, r = fase + (d > 3 ? 0 : min(d * 6, dt * 15));
    _zancadas[id] = (o, r);
    return r;
  }

  /// Los pasos que lleva dados: cada media vuelta cae un pie.
  int pisadas(int id) => ((_zancadas[id]?.$2 ?? 0) / pi).floor();

  void anade(String que, Punto s, {String texto = '', String icono = '', Color color = Colors.white}) {
    efectos
      ..removeWhere((e) => reloj - e.nace > 3)
      ..add(Efecto(que, deP(s), reloj, texto: texto, icono: icono, color: color));
  }

  // ---------------------------------------------------------------- La cámara

  void arrastra(Offset d) => vista -= d / escala;

  /// Lo más lejos que se puede mirar: el valle llena la pantalla.
  static double _minima(Size s) => max(s.width / valleTodo.width, s.height / valleTodo.height);

  /// La de siempre: la hoguera, las casas y el muro alrededor.
  double justa(Size s) => min(s.width, s.height * .72) / (a.muro.isEmpty ? 15.5 : 19);

  /// La de verlo todo.
  double delValle(Size s) => max(_minima(s), min(s.width, s.height * .8) / 92);
  bool get enValle => escala < cortaValle;

  /// De 0, el valle entero, a 1, encima de la gente.
  double get cerca => ((escala - cortaValle) / 25).clamp(0, 1);
  bool get nevada => tiempoDe(a).nevado;

  void encuadra(Size s) {
    if (escala == 0) escala = lejos ? delValle(s) : justa(s);
    escala = escala.clamp(_minima(s), 90);
    final w = s.width / escala / 2, h = s.height / escala / 2, abajo = margen / escala;
    double dentro(double x, double de, double al) => de > al ? (de + al) / 2 : x.clamp(de, al);
    vista = Offset(dentro(vista.dx, valleTodo.left + w, valleTodo.right - w), dentro(vista.dy, valleTodo.top + h, valleTodo.bottom - h + abajo));
  }

  Offset alDibujo(Offset o, Size s) => vista + (o - s.center(Offset.zero)) / escala;
  Offset enPantalla(Offset o, Size s) => (o - vista) * escala + s.center(Offset.zero);

  // ---------------------------------------------------------------- Qué hay en un punto

  Offset lugarEn(int k) => valle.sitio(a.lugares[k].sitio);

  /// Lo que hay en el valle, mirando de lejos.
  Toque? enElValle(Offset toque) {
    Toque? r;
    var d = max(4.0, 26 / max(escala, 1));
    void mira(String que, int k, Offset o, [double sobra = 0]) {
      final x = (o - toque).distance - sobra;
      if (x < d) {
        d = x;
        r = (que, k);
      }
    }

    for (final (k, g) in graciasValle.indexed) {
      mira('gracia', k, valle.vuelve(g.sitio));
    }
    for (var k = 0; k < a.lugares.length; k++) {
      mira('lugar', k, lugarEn(k), 6);
    }
    for (var k = 0; k < a.vecinas.length; k++) {
      mira('vecina', k, valle.vecina(k), 7);
    }
    final o = toque - const Offset(28, 28);
    if (r?.$1 != 'gracia' && o.dx.abs() < 17 && o.dy.abs() < 17) return ('casa', 0);
    return r;
  }

  /// Cuántas curiosidades han salido ya.
  int get cuantasGracias => _aLaVista(this).length;

  /// La curiosidad que hay en un punto, por su número. Si no hay, -1.
  int graciaEn(Offset toque) {
    var r = -1, m = max(1.1, 26 / max(escala, 1));
    for (final (k, _, p) in _aLaVista(this)) {
      final d = (deP(p) - toque).distance;
      if (d < m) {
        m = d;
        r = k;
      }
    }
    return r;
  }

  Offset centroDe(int k) => deP(_aLaVista(this)[k].$3);

  /// ¿Hay una casa vieja en ese punto?
  bool viejaEn(Offset toque) => enPie(a).any((v) => (v.sitio - toque).distance < 1.5);

  /// Lo que cuentan las huellas que hay en un punto, si las hay.
  String? huellaEn(Offset toque) {
    final p = huellas.en(toque, max(.5, 16 / max(escala, 1)), a.paso + parte);
    return p == null ? null : Huellas.cuenta(p, a.paso + parte, (o) => valle.agua(o.dx, o.dy) > 0);
  }

  /// Hacia dónde de la pantalla queda la curiosidad `k`, contado desde la aldea.
  String rumboDe(int k) {
    final o = centroDe(k) - const Offset(28, 28);
    return o.dx.abs() > o.dy.abs() ? (o.dx < 0 ? 'a la izquierda' : 'a la derecha') : o.dy < 0 ? 'arriba' : 'abajo';
  }

  Persona? enPunto(Offset toque) {
    Persona? r;
    var m = max(.55, 22 / max(escala, 1));
    for (final p in a.gente) {
      final d = (sitioDe(p) - const Offset(0, .1) - toque).distance;
      if (d < m) {
        m = d;
        r = p;
      }
    }
    return r;
  }

  /// El animal de casa, o que se deja ganar, que hay en un punto.
  Bicho? bichoEn(Offset toque) {
    for (final b in a.bichos) {
      if (b.especie.deCasa && (deP(donde(b.id, b.sitio)) - toque).distance < max(.5, 20 / max(escala, 1))) return b;
    }
    return null;
  }

  /// El edificio que hay en un punto.
  Casa? casaEn(Offset toque) {
    for (final h in a.casas) {
      final (w, k) = planta(h.que, max(1, h.nivel));
      final d = toque - deP(h.sitio);
      if (d.dx.abs() < w + .15 && d.dy.abs() < k + .15) return h;
    }
    return null;
  }

  /// Lo que se puede mirar de cerca: un grupo perdido, un edificio o el muro.
  Toque? enAldea(Offset toque) {
    final r = max(1.3, 30 / max(escala, 1));
    for (final g in a.perdidos) {
      if ((deP(g.sitio) - toque).distance < r || (deP(g.sitio) + Offset(0, -34 / max(escala, 1)) - toque).distance < r) return ('perdidos', g.id);
    }
    for (final x in a.pendientes) {
      if (x.sitio case final s? when (deP(s) - toque).distance < r || (deP(s) + Offset(0, -34 / max(escala, 1)) - toque).distance < r) return ('apuro', x.id);
    }
    if (casaEn(toque) case final h?) return ('casa', h.parcela);
    return a.muro.isNotEmpty && muroEn(toque) ? ('muro', 0) : null;
  }

  /// La parcela libre que hay en un punto, o -1.
  int solarEn(Offset toque) => a.solares.firstWhere((k) => (deP(parcelas[k]).dx - toque.dx).abs() < 1.5 && (deP(parcelas[k]).dy - toque.dy).abs() < 1.5, orElse: () => -1);

  /// ¿Hay ahí bosque que talar?
  bool arbolEn(Offset toque) => semilla == a.semilla && a.terreno.bosque.indexed.any((x) => x.$2.$3 >= 0 && x.$2.$3 != 9 && !a.talados.containsKey(x.$1) && (Offset(x.$2.$1, x.$2.$2) - toque).distance < 1.3) && a.arbolesEn(aP(toque)) > 0;

  /// ¿Se ha tocado el muro?
  bool muroEn(Offset toque) => a.muro.any((t) => (ondula(t.sitio, a.radio) - toque).distance < max(.7, 16 / max(escala, 1)));
}

/// Los senderos que hace la gente de tanto pasar, y el corro pelado de la hoguera.
double Function(double x, double y) _pisado(Aldea a) {
  double en(int i, int j) => i < 0 || j < 0 || i >= lado * 2 || j >= lado * 2 ? 0 : a.pisadas[j * lado * 2 + i].toDouble();
  final hay = a.casas.any((h) => h.que == Edificio.hoguera) || a.dia > 1;
  return (x, y) {
    final u = x * 2 - .5, v = y * 2 - .5, i = u.floor(), j = v.floor(), s = u - i, t = v - j;
    final p = (en(i, j) * (1 - s) + en(i + 1, j) * s) * (1 - t) + (en(i, j + 1) * (1 - s) + en(i + 1, j + 1) * s) * t;
    final r = min(1.1, p / 80) - .45;
    return hay ? max(r, 2.3 + .8 * mancha(x * .8, y * .8 + 4) - Offset(x - 28, y - 28).distance) : r;
  };
}

class MapaPintor extends CustomPainter {
  MapaPintor(this.m, {this.quieto = false}) : super(repaint: m);
  final Mundo m;

  /// Para quien pide menos movimiento.
  final bool quieto;
  @override
  bool shouldRepaint(MapaPintor o) => o.m != m;

  @override
  void paint(Canvas c, Size s) {
    m.encuadra(s);
    final a = m.a, e = m.escala, t = tiempoDe(a), nevado = t.nevado, reloj = m.reloj, mios = m.semilla == a.semilla;
    // En la película, los senderos cambian según crece la aldea.
    final suelo = m.cine ? a.casas.length ~/ 6 : a.dia;
    if (m.cine && (m._tiempo != t || m._diaSuelo != suelo)) {
      if (m._tiempo != null) m._saliente == null ? m._saliente = m._losas : m._losas.olvida();
      m
        .._losas = m._tendido(t)
        .._diaSuelo = suelo;
    }
    if (m._tiempo != t) {
      if (!m.cine) m._losas.olvida();
      m._tiempo = t;
    }
    if (m._diaSuelo != suelo) {
      // Los senderos cambian de un día para otro.
      if (m._diaSuelo >= 0) m._losas.rehaz(Rect.fromCircle(center: const Offset(28, 28), radius: 18));
      m._diaSuelo = suelo;
    }
    final tiembla = quieto || m.temblor < .02 ? Offset.zero : Offset(sin(reloj * 61), cos(reloj * 47)) * m.temblor * .16;
    final vista = Rect.fromCenter(center: m.vista + tiembla, width: s.width / e, height: s.height / e), amplia = vista.inflate(3), lejos = m.enValle;
    final dt = (reloj - m._girado).clamp(0.0, 1.0);
    m
      .._girado = reloj
      ..temblor *= exp(-dt * 4);
    c
      ..save()
      ..clipRect(Offset.zero & s)
      ..drawRect(Offset.zero & s, Texturas.de(nevado ? 'nieve' : t == Tiempo.otono ? 'otono' : 'hierba'))
      ..translate(s.width / 2, s.height / 2)
      ..scale(e)
      ..translate(-vista.center.dx, -vista.center.dy);
    final falta = m._losas.pon(c, vista, e * m.finura, base: m.cine);
    if (falta) {
      m._saliente?.pon(c, vista, e * m.finura, base: true, cuantas: 1);
      WidgetsBinding.instance.addPostFrameCallback((_) => m.avisa());
    } else {
      m._saliente?.olvida();
      m._saliente = null;
    }
    bool ve(Offset o) => amplia.contains(o);

    // ---- Los árboles de cerca. Se apuntan ya: su sombra va debajo de todo y su copa, encima.
    final copas = <(Offset, double, int, int)>[], tocones = <(Offset, int)>[], piedras = <(Offset, int)>[], tu = deP(m.donde(Mundo.tu, a.yo.sitio)), buscada = a.persona(m.elegida);
    final muro = [for (final q in a.muro) ondula(q.sitio, a.radio)];
    for (final (k, (x, y, talla)) in a.terreno.bosque.indexed) {
      final o = Offset(x, y);
      if (talla < 0 || !ve(o)) continue;
      final dia = mios ? a.talados[k] : null;
      if (dia != null) {
        if (dia < 9999) tocones.add((o, k));
      } else if (talla == 9) {
        piedras.add((o, k));
      } else {
        // Donde se ha levantado algo, el árbol estorba: no se pinta.
        if (mios && (a.casas.any((h) => (h.sitio.x - x).abs() < 2.7 && (h.sitio.y - y).abs() < 2.7) || muro.any((q) => (q - o).distanceSquared < 4.6) || a.tumbas.any((q) => (deP(q) - o).distanceSquared < 10) || a.enCasa(Especie.gallina) + a.enCasa(Especie.cabra) > 0 && (Animales.corral.x - x).abs() < 1.9 && (Animales.corral.y - y).abs() < 2.7)) continue;
        copas.add((o, .56 + .12 * talla, m.valle.variante(x, y, k), k));
      }
    }
    final viejas = mios ? [for (final v in enPie(a)) if (ve(v.sitio) && (m.plano == null || !v.estorba(parcelas[m.plano!.$2]))) v] : const <Vieja>[];
    c.capaDeSombras(amplia, () {
      _muro(c, a, nevado, ve, sombra: true);
      for (final (o, k) in piedras) {
        c.sombraDe(piedra(k, nevado), o, esc: .55);
      }
      for (final h in a.casas) {
        if (ve(deP(h.sitio))) c.en(deP(h.sitio), () => h.hecha ? c.sombraDe(_piezaDe(h), Offset.zero) : _enObras(c, h, nevado, sombra: true), giro: giroDe(h.que, h.parcela));
      }
      for (final v in viejas) {
        c.sombraDe(v.pieza, v.sitio);
      }
      for (final (o, r, v, _) in copas) {
        c.sombraDe(arbol(v, t), o, esc: r);
      }
    });
    // ---- Lo que se ha pisado.
    if (mios && !m.cine && !lejos) {
      m.huellas
        ..amanece(m.semilla, a.dia, a.muro.isEmpty ? 12 : a.radio.toDouble(), (o) => m.valle.agua(o.dx, o.dy) < -.12 && m.valle.roca(o.dx, o.dy) < .1 && a.terreno.bosque.every((b) => (Offset(b.$1, b.$2) - o).distanceSquared > .8))
        ..pinta(c, a.paso + m.parte, nevado, ve);
    }
    for (final (o, k) in piedras) {
      c.pieza(piedra(k, nevado), o, esc: .55);
    }
    for (final (o, k) in tocones) {
      final dia = a.talados[k]!;
      c.pieza(a.dia - dia > 20 ? mata(k, t) : tocon(nevado), o);
      if (a.dia == dia && a.caidas.every((z) => z.$1 != k)) c.cosa(caido(nevado), o + const Offset(.9, .3), giro: .4, esc: .8);
    }

    // ---- Los sitios del valle.
    _lugares(c, vista, nevado);
    // ---- Lo que hay por el suelo.
    _trastos(c, a, nevado, ve, lejos);
    for (final (_, g, p) in _aLaVista(m)) {
      if (!ve(deP(p))) continue;
      c.en(deP(p), () => g.pinta(c, reloj, a, tu - deP(p)));
    }
    if (lejos) {
      for (final g in graciasValle) {
        final o = m.valle.vuelve(g.sitio);
        if (amplia.inflate(9).contains(o)) c.en(o, () => g.pinta(c, reloj));
      }
    }

    // ---- Las casas de quien vivió aquí antes.
    for (final v in viejas) {
      c.en(v.sitio, () {
        if (!lejos) _matas(c, 1.45, 1.42, 700 + v.k * 31, t);
        c.pieza(v.pieza, Offset.zero);
        if (nevado) c.pieza('${v.pieza}_n', Offset.zero);
        for (final (que, o, g) in v.cuerdas) {
          c.pieza(que, o, giro: g);
        }
      }, giro: v.giro);
    }

    if (mios) {
      // La que estorba a una obra se va desmontando de arriba abajo.
      for (final (v, f) in cayendo(a)) {
        c.en(v.sitio, () => _trozo(c, Path()..addRect(Rect.fromLTRB(-4, 2.4 - (f * 9).ceil() / 9 * 4.8, 4, 4)), () => c.pieza(v.pieza, Offset.zero)), giro: v.giro);
      }
      if (!m.cine && !lejos) _planos(c, a, e);
      for (final (que, o, g) in cuerdasDeCalle(a)) {
        if (ve(o)) c.cosa(que, o, giro: g, alto: .3);
      }
    }

    // ---- Los edificios, siempre abiertos: se ve lo que pasa dentro.
    final hechas = <Casa>[];
    bool bajo(Casa h, Punto p) => (h.sitio.x - p.x).abs() < 1.5 && (h.sitio.y - p.y).abs() < 1.5;
    for (final h in a.casas) {
      final o = deP(h.sitio);
      if (!ve(o)) continue;
      c.en(o, () {
        if (!h.hecha) return _enObras(c, h, nevado);
        if (!lejos) _alrededor(c, h, t);
        if (h.enObra) return _creciendo(c, h, nevado);
        c.pieza(_piezaDe(h), Offset.zero);
        if (nevado) c.pieza('${_piezaDe(h)}_n', Offset.zero);
      }, giro: giroDe(h.que, h.parcela));
      if (!h.hecha) continue;
      hechas.add(h);
    }

    // ---- La gente, los animales y los muertos: de norte a sur.
    final cosas = <(double, void Function())>[], duermen = <(Offset, int)>[], golpeados = <int>{};
    // De lejos se exagera a la gente, para que se vea que hay alguien.
    final talla = (13 / (e * .75)).clamp(1.0, 2.1);
    if (mios) {
      for (final x in m.caidos) {
        final t = reloj - x.nace, alfa = ((x.dura - t) / 2).clamp(0.0, 1.0);
        if (alfa <= 0 || !ve(x.sitio)) continue;
        x.pinta == null ? abatida(c, x.sitio, x.tipo, a.plaga.index, x.id, giro: x.giro, t: t * 2.6, esc: talla, alfa: alfa) : tumbado(c, x.sitio, x.pinta!, giro: x.giro, t: t * 2.2, esc: talla, alfa: alfa);
      }
    }
    for (final b in a.bichos) {
      if (!mios && !b.vive) continue;
      final o = deP(m.donde(b.id, b.sitio));
      if (!ve(o) || lejos && !b.vive && b.especie != Especie.lobo) continue;
      final viene = m.antes[b.id], d = viene == null ? Offset.zero : deP(b.sitio) - deP(viene), va = d.distance > .04;
      final g = m._gira(b.id, va ? d.direction : m._giros[b.id] ?? b.id * 2.4, dt), pie = m.zancada(b.id, o, dt), mueve = va ? pie : null;
      cosas.add((o.dy, () => bicho(c, o, b.especie, b.id, giro: g + (va ? 0 : sin(reloj * .4 + b.id) * .25), anda: mueve, esc: talla)));
    }
    final conocidas = {for (final f in a.conocidas) f.bando}, ataca = a.ataque;
    for (final p in a.gente) {
      final o = m.sitioDe(p);
      if (!ve(o)) continue;
      final va = p.destino != null && p.sitio.a(p.destino!) > .2, cama = !va && m.acostada(p), casa = a.casas.where((h) => h.hecha && h.que != Edificio.hoguera && bajo(h, p.sitio)).firstOrNull;
      final pinta = Pinta.de(p), pie = m.zancada(p.id, o, dt);
      if (cama) {
        final techo = m.camaDe(p), giro = techo?.$3 ?? (p.id.isOdd ? pi : 0.0);
        if (p.hace == Hace.duerme && (techo == null || p.plaza % 3 == 0)) duermen.add((o + const Offset(.1, -.45), p.id));
        cosas.add((o.dy - 1, () {
          if (p.id == m.elegida) _anillo(c, o, reloj, k: Colors.white, r: .56 * talla);
          durmiente(c, o, pinta, saco: techo == null, giro: giro, respira: (sin(reloj * 1.5 + p.id) + 1) / 2);
        }));
        continue;
      }
      final protesta = p.rebelde || p.huelga >= a.dia && p.hace == Hace.protesta;
      final g = va || protesta ? null : _gestoDe(p, o, casa == null, golpeados);
      // Al pasar tú, quien te aprecia te mira y quien no te puede ver te da la espalda.
      final cercaTuyo = !va && g?.pose != Pose.golpea && p.hace != Hace.trabaja && p.sitio.a(a.yo.sitio) < 3.2 && a.enPie && !a.fuera;
      final rumbo = va ? deP(p.destino!) - deP(p.sitio) : cercaTuyo ? (p.fase > 0 ? o - tu : tu - o) : g?.mira ?? Offset(sin(reloj * .13 + p.id * 2.1), 1.2);
      final giro = m._gira(p.id, rumbo.distance < .01 ? pi / 2 : rumbo.direction, dt), fiesta = p.globo == 'fiesta' && p.globoHasta > a.paso;
      final lleva = p.lleva == 'tabla' ? 'tabla' : p.carga < 1 || !va && (p.hace == Hace.trabaja || p.hace == Hace.almuerzo) ? '' : p.lleva == 'comida' && p.oficio == Oficio.pescador ? 'pescado' : p.lleva;
      final golpeada = (reloj - (m.heridos[p.id] ?? -9)) / .55, corre = va && ((ataca && p.hace != Hace.trabaja) || p.hace == Hace.huye || p.hace == Hace.rescate || p.menor && p.hace != Hace.escuela);
      cosas.add((o.dy, () {
        if (p.id == m.elegida) _anillo(c, o, reloj, k: Colors.white, r: .56 * talla, lleva: a.tarea(p).$2);
        g?.detras?.call(c, o);
        minion(c, o, pinta,
            giro: giro,
            anda: va ? pie : null,
            corre: corre,
            pose: golpeada < 1 ? Pose.herida : g?.pose ?? Pose.pie,
            golpe: golpeada < 1 ? golpeada : g?.golpe ?? 0,
            arma: protesta ? null : g?.arma ?? (va && p.oficio == Oficio.guardia ? a.mejorArma : null),
            util: (g?.util ?? va && p.hace == Hace.trabaja && lleva.isEmpty) ? p.oficio : null,
            lleva: g?.pose == Pose.golpea ? '' : lleva,
            alto: fiesta || p.hace == Hace.boda ? sin(reloj * 7 + p.id).abs() * .16 : 0,
            esc: talla,
            panuelo: p.bando != null && conocidas.contains(p.bando) ? Color(p.bando!.color) : null);
        g?.delante?.call(c, o);
        if (protesta) _pancarta(c, o, a.guerra, reloj + p.id);
        if (p.globo == 'rayo' && p.globoHasta > a.paso && !quieto) _polvareda(c, o, reloj, alfa: .45);
      }));
    }
    if (mios && !m.lejos) _tu(c, a, o: tu, suma: (k, f) => cosas.add((k, f)), dt: dt, talla: talla);
    for (final x in a.zombis) {
      final o = deP(m.donde(x.id, x.sitio));
      if (!ve(o)) continue;
      final viene = m.antes[x.id], d = viene == null ? const Offset(28, 28) - o : deP(x.sitio) - deP(viene), va = d.distance > .03, pie = m.zancada(x.id, o, dt);
      final g = m._gira(x.id, va ? d.direction : (const Offset(28, 28) - o).direction, dt);
      cosas.add((o.dy, () => criatura(c, o, x.tipo, a.plaga.index, x.id.abs(), giro: g, anda: pie, golpe: va ? 0 : (sin(reloj * 7 + x.id) + 1) / 2, esc: talla)));
    }
    cosas.sort((x, y) => x.$1.compareTo(y.$1));
    for (final (_, f) in cosas) {
      f();
    }

    // ---- El muro, las puertas y lo que las guarda.
    _muro(c, a, nevado, ve);
    // ---- El fuego y el humo de las casas.
    for (final h in hechas) {
      final o = deP(h.sitio);
      if (h.que == Edificio.hoguera) {
        llamas(c, o, a.madera <= 0 ? 0 : 1, reloj);
        continue;
      }
      final tiro = tiroDe(h.que, h.nivel, h.parcela);
      if (tiro != null && a.madera > 0 && !quieto && (a.hora < 9 || a.hora > 18)) _humo(c, o + tiro, reloj + h.parcela * .7);
    }
    // ---- Las copas, por encima de quien pasa por debajo.
    for (final (o, r, v, k) in copas) {
      final hacha = golpeados.contains(k), mueve = quieto ? 0.0 : hacha ? sin(reloj * 26) * .05 * ((reloj / 1.5) % 1 < .6 ? 0 : 1) : sin(reloj * .8 + o.dx) * .012;
      final tapa = !lejos && ((tu - o).distance < r * 1.4 || buscada != null && (deP(m.donde(buscada.id, buscada.sitio)) - o).distance < r * 1.4);
      c.pieza(arbol(v, t), o + Offset(mueve, 0), esc: r, alfa: tapa ? .5 : 1);
    }
    for (final z in mios ? a.caidas : const <(int, int)>[]) {
      final va = (a.paso + m.parte - z.$2) / 2.4;
      if (va >= 1.8) continue;
      final (x, y, n) = a.terreno.bosque[z.$1];
      final o = Offset(x, y);
      if (va < 1) c.pieza(arbol(m.valle.variante(x, y, z.$1), t), o + Offset(va * va * va * 1.4, va * va * .3), esc: .56 + .12 * n, giro: va * va * .5, alfa: 1 - va * va * .4);
      if (va > .8) _polvareda(c, o + const Offset(1.3, .3), reloj, r: 1.1, alfa: 1.8 - va);
    }

    if (mios) _mando(c, a, reloj, talla);
    _efectos(c, a, reloj);
    if (lejos) _viajes(c, a, reloj, talla);
    _niebla(c, a, vista);
    _noche(c, a, vista.inflate(1), hechas);
    if (a.noche) {
      for (final (_, g, p) in _aLaVista(m)) {
        if (g.brilla && ve(deP(p))) c.en(deP(p), () => g.pinta(c, reloj, a, tu - deP(p)));
      }
      _ojos(c, a, ve, talla);
    }
    if (e > 17 && !quieto) {
      for (final (o, id) in duermen) {
        _zetas(c, o, id, reloj);
      }
    }
    if (!m.cine) _lazos(c, a);
    _globos(c, a, e, ve);
    if (mios && !m.lejos && !m.cine) {
      _gritos(c, a, e, ve);
      _apuros(c, a, e, ve);
    }
    c.restore();
    _vineta(c, s);
    if (!m.cine) _letreros(c, s);
    _cae(c, s, a, t);
  }

  @override
  SemanticsBuilderCallback? get semanticsBuilder => null;
}
