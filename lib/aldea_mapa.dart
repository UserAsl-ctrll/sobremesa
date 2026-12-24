/// El mapa de Empalizada: el valle entero y la aldea, desde arriba, en un solo dibujo que va de lejos a cerca sin cambiar de lienzo.
///
/// Todo se mide en casillas, las mismas que usan las reglas. `Mundo` guarda desde dónde se mira y `MapaPintor` lo pinta por capas:
/// suelo, sombras, trastos, interiores, gente, muro, tejados, copas, efectos, niebla, noche y letreros.
/// Lo que hace cada cual con las manos está en `aldea_escena`; los sitios a los que se va, en `aldea_sitio`.
library;

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'aldea_bosque.dart';
import 'aldea_casas.dart';
import 'aldea_colores.dart';
import 'aldea_gracias.dart';
import 'aldea_lugares.dart';
import 'aldea_minions.dart';
import 'aldea_pincel.dart';
import 'aldea_reglas.dart';
import 'aldea_suelo.dart';
import 'aldea_trastos.dart';

export 'aldea_gracias.dart' show gracias, graciasValle;
export 'aldea_suelo.dart' show Valle, deP, valleTodo;

part 'aldea_capas.dart';
part 'aldea_escena.dart';
part 'aldea_sitio.dart';

Punto aP(Offset o) => Punto(o.dx, o.dy);

/// Por debajo de estos puntos por casilla se está mirando el valle.
const cortaValle = 9.0;

/// Entre estos dos acercamientos se van los tejados.
const _abreA = 13.0, _abreB = 18.0;

/// Lo que hay en un punto del valle: 'casa', 'lugar', 'vecina' o 'gracia', y su número.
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

/// Lo que se ve: la aldea y desde dónde se mira.
class Mundo extends ChangeNotifier {
  Mundo(this.a, this.semilla, {this.lejos = false}) {
    Texturas.listas.addListener(_repinta);
    unawaited(Texturas.carga());
  }
  final Aldea a;
  final int semilla;

  /// Para la portada: el valle, sin nadie a quien seguir.
  final bool lejos;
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

  /// Puntos físicos por punto lógico. Lo dice la pantalla que lo enseña.
  double finura = 1;

  /// Cuánto tiembla la vista. Se va solo.
  double temblor = 0;
  final efectos = <Efecto>[];

  /// Tu número en `antes`.
  static const tu = -2;
  void avisa() => notifyListeners();

  // ---- El suelo, a trozos.
  Tiempo? _tiempo;
  int _diaSuelo = -1;
  late final Losas _losas = Losas((c, z, fino) {
    valle.pinta(c, z, _tiempo!, fino: fino);
    _pisado(c, z, a, _tiempo!, fino);
  });

  void _repinta() {
    _losas.olvida();
    avisa();
  }

  /// Al volver a la app, lo guardado en la tarjeta gráfica puede haberse perdido.
  void despierta() {
    Estampa.olvida();
    _repinta();
  }

  @override
  void dispose() {
    Texturas.listas.removeListener(_repinta);
    _losas.olvida();
    super.dispose();
  }

  void avanza() {
    antes = {for (final p in a.gente) p.id: p.sitio, for (final x in a.zombis) x.id: x.sitio, for (final b in a.bichos) b.id: b.sitio, tu: a.yo.sitio};
    a.tic();
  }

  Punto donde(int id, Punto s) {
    final b = antes[id];
    if (b == null || b.a(s) > 4) return s;
    return Punto(b.x + (s.x - b.x) * parte, b.y + (s.y - b.y) * parte);
  }

  /// Gira hacia `g` sin dar saltos.
  double _gira(int id, double g, double dt) {
    final ya = _giros[id];
    if (ya == null || dt > .3) return _giros[id] = g;
    final d = (g - ya + pi) % (2 * pi) - pi;
    return _giros[id] = ya + d * (1 - exp(-dt * 11));
  }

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

  /// Hacia dónde de la pantalla queda la curiosidad `k`, contado desde la aldea.
  String rumboDe(int k) {
    final o = centroDe(k) - const Offset(28, 28);
    return o.dx.abs() > o.dy.abs() ? (o.dx < 0 ? 'a la izquierda' : 'a la derecha') : o.dy < 0 ? 'arriba' : 'abajo';
  }

  Persona? enPunto(Offset toque) {
    Persona? r;
    var m = max(.55, 22 / max(escala, 1));
    for (final p in a.gente) {
      final d = (deP(donde(p.id, p.sitio)) - const Offset(0, .1) - toque).distance;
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

  /// ¿Se ha tocado el muro?
  bool muroEn(Offset toque) => a.muro.any((t) => (ondula(t.sitio, a.radio) - toque).distance < max(.7, 16 / max(escala, 1)));
}

/// Los senderos que hace la gente de tanto pasar, y el corro pelado de la hoguera.
void _pisado(Canvas c, Rect z, Aldea a, Tiempo e, bool fino) {
  if (!z.overlaps(cercaDeCasa) || !fino) return;
  double en(int i, int j) => i < 0 || j < 0 || i >= lado * 2 || j >= lado * 2 ? 0 : a.pisadas[j * lado * 2 + i].toDouble();
  final hay = a.casas.any((h) => h.que == Edificio.hoguera) || a.dia > 1;
  double pisa(double x, double y) {
    final u = x * 2 - .5, v = y * 2 - .5, i = u.floor(), j = v.floor(), s = u - i, t = v - j;
    final p = (en(i, j) * (1 - s) + en(i + 1, j) * s) * (1 - t) + (en(i, j + 1) * (1 - s) + en(i + 1, j + 1) * s) * t;
    var r = min(1.4, p / 70) - .42 - .75 * mancha(x * 1.5, y * 1.5);
    if (hay) r = max(r, (2.6 + .9 * mancha(x * .8, y * .8 + 4) - Offset(x - 28, y - 28).distance) * .6);
    return r;
  }

  final m = z.inflate(1).intersect(cercaDeCasa), p = contorno(pisa, m, .3), n = e.nevado;
  if (p.getBounds().isEmpty) return;
  c
    ..drawPath(p, raya((n ? const Color(0xFF93ABC4) : const Color(0xFF47702C)).withValues(alpha: .45), .24))
    ..drawPath(p, Texturas.de('tierra'))
    ..drawPath(p, Paint()..color = n ? const Color(0x59E4EDF5) : const Color(0x00000000))
    ..drawPath(p, raya(const Color(0xFF7D5A3C).withValues(alpha: .5), .045));
  // Cuanto más crece la aldea, más piedra hay en sus calles.
  final hechas = a.casas.where((h) => h.hecha).length;
  empedrado(c, m, pisa, (.3 + hechas * .045).clamp(.3, 1.1));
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
    if (m._tiempo != t) {
      m
        .._tiempo = t
        .._losas.olvida();
    }
    if (m._diaSuelo != a.dia) {
      // Los senderos cambian de un día para otro.
      if (m._diaSuelo >= 0) m._losas.rehaz(Rect.fromCircle(center: const Offset(28, 28), radius: 18));
      m._diaSuelo = a.dia;
    }
    final tiembla = quieto || m.temblor < .02 ? Offset.zero : Offset(sin(reloj * 61), cos(reloj * 47)) * m.temblor * .16;
    final vista = Rect.fromCenter(center: m.vista + tiembla, width: s.width / e, height: s.height / e), amplia = vista.inflate(3), lejos = m.enValle;
    final dt = (reloj - m._girado).clamp(0.0, 1.0);
    m._girado = reloj;
    c
      ..save()
      ..clipRect(Offset.zero & s)
      ..drawRect(Offset.zero & s, Paint()..color = nevado ? const Color(0xFFEEF4FA) : const Color(0xFF7DBB43))
      ..translate(s.width / 2, s.height / 2)
      ..scale(e)
      ..translate(-vista.center.dx, -vista.center.dy);
    if (m._losas.pon(c, vista, e * m.finura)) WidgetsBinding.instance.addPostFrameCallback((_) => m.avisa());
    bool ve(Offset o) => amplia.contains(o);

    // ---- Los árboles de cerca. Se apuntan ya: su sombra va debajo de todo y su copa, encima.
    final copas = <(Offset, double, int, int)>[], tocones = <(Offset, int)>[], tu = deP(m.donde(Mundo.tu, a.yo.sitio)), buscada = a.persona(m.elegida);
    for (final (k, (x, y, talla)) in a.terreno.bosque.indexed) {
      final o = Offset(x, y);
      if (talla < 0 || !ve(o)) continue;
      final dia = mios ? a.talados[k] : null;
      if (dia != null) {
        if (dia < 9999) tocones.add((o, k));
      } else if (talla == 9) {
        piedra(k % variantesPiedra, nevado).pon(c, o, esc: .55);
      } else {
        // Donde se ha levantado algo, el árbol estorba: no se pinta.
        if (mios && (a.casas.any((h) => (h.sitio.x - x).abs() < 2.7 && (h.sitio.y - y).abs() < 2.7) || a.muro.isNotEmpty && a.muro.any((q) => (q.sitio.x - x).abs() < 1.1 && (q.sitio.y - y).abs() < 1.1))) continue;
        copas.add((o, .56 + .12 * talla, m.valle.variante(x, y, k), k));
      }
    }
    if (copas.isNotEmpty) {
      c.saveLayer(amplia, Paint()..color = const Color(0x5E000000));
      for (final (o, r, v, _) in copas) {
        sombraDeArbol(c, o, v, t, r);
      }
      c.restore();
    }
    for (final (o, k) in tocones) {
      final dia = a.talados[k]!;
      a.dia - dia > 20 ? mata(k % 4, t).pon(c, o, esc: .9) : tocon(nevado).pon(c, o);
      if (a.dia == dia && a.caidas.every((z) => z.$1 != k)) c.en(o + const Offset(.9, .3), () => lenos(c, filas: 2, largo: .8), giro: .4);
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

    // ---- Los edificios, por dentro. De cerca se les va el tejado; también al que se toca, o si buscas a quien está dentro.
    final sinTejado = ((e - _abreA) / (_abreB - _abreA)).clamp(0.0, 1.0), abiertas = <Casa, double>{};
    bool bajo(Casa h, Punto p) => (h.sitio.x - p.x).abs() < 1.5 && (h.sitio.y - p.y).abs() < 1.5;
    for (final h in a.casas) {
      final o = deP(h.sitio);
      if (!ve(o)) continue;
      if (!h.hecha) {
        obra(c.en0(o), h.que, h.avance, h.parcela);
        c.restore();
        continue;
      }
      final abre = h.que == Edificio.hoguera || h.que == Edificio.torre ? 0.0 : h.parcela == m.casaElegida || buscada != null && bajo(h, buscada.sitio) ? 1.0 : sinTejado;
      abiertas[h] = abre;
      if (abre > 0) porDentro(h.que, max(1, h.nivel), h.parcela).pon(c, o);
      if (h.que == Edificio.hoguera) porFuera(h.que, 1, nevado).pon(c, o);
    }

    // ---- La gente, los animales y los muertos: de norte a sur.
    final cosas = <(double, void Function())>[], duermen = <(Offset, int)>[], roncan = <Casa>{}, golpeados = <int>{};
    // De lejos se exagera a la gente, para que se vea que hay alguien.
    final talla = (13 / (e * .75)).clamp(1.0, 2.1);
    for (final b in a.bichos) {
      if (!mios && !b.vive) continue;
      final o = deP(m.donde(b.id, b.sitio));
      if (!ve(o) || lejos && !b.vive && b.especie != Especie.lobo) continue;
      final viene = m.antes[b.id], d = viene == null ? Offset.zero : deP(b.sitio) - deP(viene), va = d.distance > .04;
      final g = m._gira(b.id, va ? d.direction : m._giros[b.id] ?? b.id * 2.4, dt), mueve = va ? reloj * 11 + b.id : null;
      cosas.add((o.dy, () => animal(c, o, b.especie, b.id, giro: g + (va ? 0 : sin(reloj * .4 + b.id) * .25), anda: mueve, esc: talla)));
    }
    final conocidas = {for (final f in a.conocidas) f.bando};
    for (final p in a.gente) {
      final o = deP(m.donde(p.id, p.sitio));
      if (!ve(o)) continue;
      final va = p.destino != null && p.sitio.a(p.destino!) > .2, cama = !va && (p.hace == Hace.duerme || p.hace == Hace.cama), casa = a.casas.where((h) => h.hecha && h.que != Edificio.hoguera && bajo(h, p.sitio)).firstOrNull;
      if (casa != null && casa.que != Edificio.huerto && casa.que != Edificio.torre && (abiertas[casa] ?? 0) < .4) {
        if (cama && p.hace == Hace.duerme) roncan.add(casa);
        continue;
      }
      final pinta = Pinta.de(p);
      if (cama) {
        final vuelta = casa == null ? p.id.isOdd : p.sitio.x > casa.sitio.x, z = casa == null ? o : o + Offset(vuelta ? .25 : -.25, 0);
        if (p.hace == Hace.duerme && (casa == null || p.plaza % 3 == 0)) duermen.add((z + const Offset(.1, -.45), p.id));
        cosas.add((o.dy - 1, () {
          if (p.id == m.elegida) _anillo(c, o, reloj);
          durmiente(c, z, pinta, saco: casa == null, vuelta: vuelta, respira: (sin(reloj * 1.5 + p.id) + 1) / 2, manta: casa == null ? null : mantas[(p.plaza + casa.parcela) % 6]);
        }));
        continue;
      }
      final protesta = p.rebelde || p.huelga >= a.dia && p.hace == Hace.protesta;
      final g = va || protesta ? null : _gestoDe(p, o, casa == null, golpeados);
      // Al pasar tú, quien te aprecia te mira y quien no te puede ver te da la espalda.
      final cercaTuyo = !va && g?.pose != Pose.golpea && p.hace != Hace.trabaja && p.sitio.a(a.yo.sitio) < 3.2 && a.enPie && !a.fuera;
      final rumbo = va ? deP(p.destino!) - deP(p.sitio) : cercaTuyo ? (p.fase > 0 ? o - tu : tu - o) : g?.mira ?? Offset(sin(reloj * .13 + p.id * 2.1), 1.2);
      final giro = m._gira(p.id, rumbo.distance < .01 ? pi / 2 : rumbo.direction, dt), fiesta = p.globo == 'fiesta' && p.globoHasta > a.paso;
      final lleva = p.lleva == 'tabla' ? 'tabla' : p.carga < 1 || !va && p.hace == Hace.trabaja ? '' : p.lleva == 'comida' && p.oficio == Oficio.pescador ? 'pescado' : p.lleva;
      cosas.add((o.dy, () {
        if (p.id == m.elegida) _anillo(c, o, reloj);
        g?.detras?.call(c, o);
        minion(c, o, pinta,
            giro: giro,
            anda: va ? reloj * 11 + p.id : null,
            pose: g?.pose ?? Pose.pie,
            golpe: g?.golpe ?? 0,
            cara: caraDe(p),
            cierra: (reloj * .31 + p.id * .377) % 1 > .97,
            arma: protesta ? null : g?.arma ?? (va && p.oficio == Oficio.guardia ? a.mejorArma : null),
            util: (g?.util ?? va && p.hace == Hace.trabaja && lleva.isEmpty) ? p.oficio : null,
            lleva: g?.pose == Pose.golpea ? '' : lleva,
            alto: fiesta || p.hace == Hace.boda ? sin(reloj * 7 + p.id).abs() * .16 : 0,
            esc: talla,
            panuelo: p.bando != null && conocidas.contains(p.bando) ? Color(p.bando!.color) : null);
        g?.delante?.call(c, o);
        if (protesta) _pancarta(c, o, a.guerra, reloj + p.id);
        if (p.globo == 'rayo' && p.globoHasta > a.paso && !quieto) _polvareda(c, o, reloj);
      }));
    }
    if (mios && !m.lejos) _tu(c, a, o: tu, suma: (k, f) => cosas.add((k, f)), dt: dt, talla: talla);
    for (final x in a.zombis) {
      final o = deP(m.donde(x.id, x.sitio));
      if (!ve(o)) continue;
      final viene = m.antes[x.id], d = viene == null ? const Offset(28, 28) - o : deP(x.sitio) - deP(viene), va = d.distance > .03, corre = x.tipo == Muerto.corredor;
      final g = m._gira(x.id, va ? d.direction : (const Offset(28, 28) - o).direction, dt);
      cosas.add((o.dy, () => criatura(c, o, x.tipo.name, 0, x.id.abs(), giro: g, anda: reloj * (corre ? 13 : 6) + x.id, golpe: va ? 0 : (sin(reloj * 7 + x.id) + 1) / 2, esc: talla)));
    }
    cosas.sort((x, y) => x.$1.compareTo(y.$1));
    for (final (_, f) in cosas) {
      f();
    }

    // ---- El muro, las puertas y lo que las guarda.
    _muro(c, a, nevado, ve);
    // ---- Los tejados.
    for (final MapEntry(key: h, value: abre) in abiertas.entries) {
      final o = deP(h.sitio), nivel = max(1, h.nivel);
      if (h.que == Edificio.hoguera) {
        llamas(c, o, a.madera <= 0 ? 0 : 1, reloj);
        continue;
      }
      if (abre < 1) porFuera(h.que, nivel, nevado, h.parcela).pon(c, o, alfa: 1 - abre);
      if (h.enObra) c.en(o, () => andamio(c, h.que, nivel));
      final tiro = tiroDe(h.que, nivel);
      if (tiro != null && a.madera > 0 && !quieto && abre < .5) _humo(c, o + tiro, reloj + h.parcela * .7);
    }
    // ---- Las copas, por encima de quien pasa por debajo.
    for (final (o, r, v, k) in copas) {
      final hacha = golpeados.contains(k), mueve = quieto ? 0.0 : hacha ? sin(reloj * 26) * .05 * ((reloj / 1.1) % 1 < .6 ? 0 : 1) : sin(reloj * .8 + o.dx) * .012;
      final tapa = !lejos && ((tu - o).distance < r * 1.4 || buscada != null && (deP(m.donde(buscada.id, buscada.sitio)) - o).distance < r * 1.4);
      arbol(v, t).pon(c, o + Offset(mueve, 0), esc: r, alfa: tapa ? .5 : 1);
    }
    for (final z in mios ? a.caidas : const <(int, int)>[]) {
      final va = (a.paso + m.parte - z.$2) / 2.4;
      if (va >= 1.8) continue;
      final (x, y, n) = a.terreno.bosque[z.$1];
      final o = Offset(x, y);
      if (va < 1) arbol(m.valle.variante(x, y, z.$1), t).pon(c, o + Offset(va * va * va * 1.4, va * va * .3), esc: .56 + .12 * n, giro: va * va * .5, alfa: 1 - va * va * .4);
      if (va > .8) _polvareda(c, o + const Offset(1.3, .3), reloj, r: 1.1, alfa: 1.8 - va);
    }

    _efectos(c, a, reloj);
    if (lejos) _viajes(c, a, reloj, talla);
    _niebla(c, a, vista);
    _noche(c, a, vista.inflate(1), abiertas);
    if (a.noche) {
      for (final (_, g, p) in _aLaVista(m)) {
        if (g.brilla && ve(deP(p))) c.en(deP(p), () => g.pinta(c, reloj, a, tu - deP(p)));
      }
      _ojos(c, a, ve, talla);
    }
    if (e > 17 && !quieto) {
      for (final (o, id) in [...duermen, for (final h in roncan) (deP(h.sitio) + const Offset(0, -.6), h.parcela)]) {
        _zetas(c, o, id, reloj);
      }
    }
    _lazos(c, a);
    _globos(c, a, e, ve);
    c.restore();
    _vineta(c, s);
    _letreros(c, s);
    _cae(c, s, a, t);
  }

  @override
  SemanticsBuilderCallback? get semanticsBuilder => null;
}

extension on Canvas {
  /// Se coloca en `o` y devuelve el lienzo. Quien llama hace `restore`.
  Canvas en0(Offset o) => this
    ..save()
    ..translate(o.dx, o.dy);
}
