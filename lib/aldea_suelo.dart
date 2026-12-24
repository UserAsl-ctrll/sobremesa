/// El suelo de todo el valle de Empalizada, visto desde arriba: hierba o nieve, caminos, río, lago, cortados y el bosque de lejos.
///
/// El valle mide 150 × 200 casillas y la aldea está en el centro, en las mismas casillas que usan las reglas. No hay ningún mapa
/// guardado: cada cosa es una función del sitio (`agua`, `roca`, `camino`, `cuaja`), y se pinta por trozos según hacen falta (`Losas`).
/// Para mover un sitio o un camino basta con tocar `_sitios` o `_caminos`.
library;

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'aldea_bosque.dart';
import 'aldea_pincel.dart';
import 'aldea_reglas.dart';

/// El valle entero, en casillas.
const valleTodo = Rect.fromLTRB(-47, -72, 103, 128);

/// Lo que ven las reglas: aquí los árboles se talan, así que se pintan aparte.
const cercaDeCasa = Rect.fromLTRB(0, 0, 56, 56);

Offset deP(Punto p) => Offset(p.x, p.y);

/// Dónde puede caer cada sitio. Los dos primeros quedan a un día; los tres siguientes, a dos.
const _tierra = [Offset(70, 21), Offset(65, 58), Offset(47, -47), Offset(77, 92), Offset(41, 107)];
const _isla = Offset(-19, 55), _faro = Offset(-37, 24), _vecinas = [Offset(-22, -46), Offset(84, -38), Offset(-14, 99)];

/// Los caminos, de la puerta de casa a cada sitio: primero los cinco de tierra, luego las tres aldeas y el embarcadero.
const _caminos = [
  [Offset(28, 28), Offset(40, 28), Offset(50, 28), Offset(59, 24), Offset(70, 21)],
  [Offset(28, 28), Offset(28, 40), Offset(31, 47), Offset(40, 54), Offset(52, 59), Offset(65, 58)],
  [Offset(28, 28), Offset(28, 16), Offset(30, 4), Offset(34, -10), Offset(36, -22), Offset(42, -35), Offset(47, -47)],
  [Offset(28, 28), Offset(28, 40), Offset(31, 47), Offset(40, 54), Offset(44, 67), Offset(47, 77), Offset(60, 87), Offset(77, 92)],
  [Offset(28, 28), Offset(28, 40), Offset(31, 47), Offset(40, 54), Offset(44, 67), Offset(47, 77), Offset(43, 92), Offset(41, 107)],
  [Offset(28, 28), Offset(28, 16), Offset(30, 4), Offset(34, -10), Offset(36, -22), Offset(19, -37), Offset(-2, -43), Offset(-22, -46)],
  [Offset(28, 28), Offset(28, 16), Offset(30, 4), Offset(34, -10), Offset(36, -22), Offset(56, -33), Offset(84, -38)],
  [Offset(28, 28), Offset(28, 40), Offset(31, 47), Offset(40, 54), Offset(44, 67), Offset(47, 77), Offset(25, 88), Offset(4, 95), Offset(-14, 99)],
  [Offset(28, 28), Offset(16, 28), Offset(12, 33), Offset(13, 41), Offset(12.4, 44)],
];

/// La curva que pasa por todos los puntos, a medio paso.
List<Offset> _suaviza(List<Offset> p) => [
      for (var k = 0; k < p.length - 1; k++)
        for (var i = 0, n = ((p[k + 1] - p[k]).distance * 2).ceil(); i < n; i++)
          () {
            final a = p[max(0, k - 1)], b = p[k], c = p[k + 1], d = p[min(p.length - 1, k + 2)], t = i / n, u = t * t, v = u * t;
            return (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * u + (b * 3 - a - c * 3 + d) * v) / 2;
          }(),
      p.last,
    ];

/// El valle de una partida: el terreno de las reglas y todo lo que hay más allá.
class Valle {
  Valle._(this.t) {
    final z = Random(t.semilla * 7 + 3), uno = [0, 1]..shuffle(z), dos = [2, 3, 4]..shuffle(z);
    _orden = t.giro < 0 ? [0, 1, 2, 3, 4] : [...uno, ...dos];
    for (final l in _caminos) {
      final s = [for (final o in _suaviza(l)) vuelve(o)];
      sendas.add(s);
      for (final o in s) {
        (_cerca[((o.dx / 8).floor(), (o.dy / 8).floor())] ??= []).add(o);
      }
    }
  }
  factory Valle(Terreno t) => _hechos[t] ??= Valle._(t);
  static final _hechos = <Terreno, Valle>{};
  final Terreno t;
  late final List<int> _orden;
  final List<List<Offset>> sendas = [];
  final Map<(int, int), List<Offset>> _cerca = {};
  Offset vuelve(Offset o) => deP(t.vuelve(Punto(o.dx, o.dy)));

  static const _deTierra = [Sitio.barrio, Sitio.granja, Sitio.hospital, Sitio.biblioteca, Sitio.cuartel];
  Offset sitio(Sitio s) => s == Sitio.isla ? vuelve(_isla) : s == Sitio.faro ? vuelve(_faro) : vuelve(_tierra[_orden[_deTierra.indexOf(s)]]);
  Offset vecina(int k) => vuelve(_vecinas[k]);
  Offset get muelle => sendas[8].last;

  /// Por dónde se va a un sitio, desde el centro de la aldea. A los del agua, del muelle en línea recta.
  List<Offset> senda(Sitio s) => s.agua ? [...sendas[8], for (var k = 1; k <= 60; k++) Offset.lerp(muelle, sitio(s), k / 60)!] : sendas[_orden[_deTierra.indexOf(s)]];
  List<Offset> sendaVecina(int k) => sendas[5 + k];

  // ---------------------------------------------------------------- Qué hay en cada punto

  static double _huevo(double x, double y, double cx, double cy, double rx, double ry) {
    final a = (x - cx) / rx, b = (y - cy) / ry, g = atan2(b, a);
    return sqrt(a * a + b * b) / (1 + .07 * sin(g * 3 + 1) + .05 * sin(g * 5 + 2) + .025 * sin(g * 11));
  }

  /// Mayor que cero, agua. El lago de las reglas es la esquina de uno mucho más grande.
  double agua(double x, double y) {
    final p = t.vuelve(Punto(x, y));
    var r = 1 - t.lago(x, y);
    r = max(r, 1 - _huevo(p.x, p.y, -15, 53, 25, 16) - max(0, p.x + 6) * .045);
    // El río baja de la sierra y acaba en el lago.
    if (p.y < 47) r = max(r, (1.5 + .5 * mancha(p.y * .2, 3) - (p.x - (-13 + 6 * sin(p.y * .055) + 2.5 * sin(p.y * .14 + 1))).abs()) * .12);
    r = max(r, (1 - _huevo(p.x, p.y, 99, 124, 40, 25)) * .8);
    // La isla y el saliente del faro.
    r = min(r, _huevo(p.x, p.y, _isla.dx, _isla.dy, 6.4, 4.8) - 1);
    return r;
  }

  /// Lo lejos que queda el camino más cercano. Más allá de unas ocho casillas, da igual.
  double lejosDeCamino(double x, double y) {
    final i = (x / 8).floor(), j = (y / 8).floor();
    var r = 64.0;
    for (var dj = -1; dj <= 1; dj++) {
      for (var di = -1; di <= 1; di++) {
        for (final o in _cerca[(i + di, j + dj)] ?? const <Offset>[]) {
          final a = o.dx - x, b = o.dy - y;
          r = min(r, a * a + b * b);
        }
      }
    }
    return sqrt(r);
  }

  /// Mayor que cero, tierra pisada.
  double camino(double x, double y) {
    final d = lejosDeCamino(x, y);
    // Ancho y roto por los bordes, con algún corro de hierba en medio y calvas alrededor.
    return max(.35 + .9 * mancha(x * .45, y * .45) + .55 * mancha(x * 1.7 + 5, y * 1.7) + .3 * mancha(x * 4.1, y * 4.1) - .3 - d, d > 3.6 ? -1 : (mancha(x * 1.1 + 40, y * 1.1) * .7 + mancha(x * 3, y * 3) * .3 - .62 - d * .06) * 1.5);
  }

  late final _claros = [for (final s in _deTierra) sitio(s), for (var k = 0; k < 3; k++) vecina(k), sitio(Sitio.faro), sitio(Sitio.isla)];
  double _libre(double x, double y) {
    var r = 11664.0;
    for (final o in _claros) {
      final a = o.dx - x, b = o.dy - y;
      r = min(r, a * a + b * b);
    }
    return sqrt(r) - 9;
  }

  /// Mayor que cero, roca: los cortados que parten el valle en tres, los cerros de las reglas y la sierra que lo cierra.
  double roca(double x, double y) {
    final cerro = t.cerro(x, y), fuera = max(max(cercaDeCasa.left - x, x - cercaDeCasa.right), max(cercaDeCasa.top - y, y - cercaDeCasa.bottom));
    if (fuera < 0) return cerro;
    final p = t.vuelve(Punto(x, y)), n = mancha(p.x * .16, p.y * .16), m = mancha(p.x * .45 + 9, p.y * .45);
    final norte = 1.7 + 2.2 * n - (p.y - (-21 + 5 * sin(p.x * .07) + 2.4 * sin(p.x * .19))).abs(), sur = 1.5 + 2.2 * n - (p.y - (75 + 5 * sin(p.x * .06 + 1) + 2 * sin(p.x * .21))).abs();
    final sierra = max((p.x - 28).abs() - 69, (p.y - 28).abs() - 95) + n * 7 + mancha(p.x * .055 + 30, p.y * .055) * 11 + m * 2 - 7, suelta = (n - .86) * 9 + m - .4;
    var r = max(max(norte, sur), max(sierra, suelta)) + (m - .5) * 1.4;
    r = min(r, lejosDeCamino(x, y) - 2.6);
    r = min(r, _libre(x, y));
    return max(cerro, min(min(r, fuera - 1.2), -agua(x, y) * 9 - .3));
  }

  /// Mayor que cero, nieve cuajada, según lo que haya caído.
  double cuaja(double x, double y, double cuanta) {
    final n = mancha(x * .13 + 4, y * .13) * .6 + mancha(x * .42, y * .42 + 7) * .28 + mancha(x * 1.3, y * 1.3) * .12;
    return n - (1.02 - cuanta * .98);
  }

  /// Lo espeso que es el bosque, de 0 a 1.
  double espesura(double x, double y) {
    final d = Offset(x - 28, y - 28).distance, n = mancha(x * .075 + 3, y * .075 + 1) * .72 + mancha(x * .24, y * .24) * .4;
    return ((n - .5 + ((d - 40) / 160).clamp(-.1, .22)) * 3.4).clamp(0, .96);
  }

  // ---------------------------------------------------------------- Las cosas sueltas

  /// Recorre las casillas de una rejilla dentro de `z`: siempre las mismas, se pinte el trozo que se pinte.
  static void _rejilla(Rect z, double paso, int sal, void Function(double x, double y, double azar, int k) f) {
    for (var j = (z.top / paso).floor(); j <= z.bottom / paso; j++) {
      for (var i = (z.left / paso).floor(); i <= z.right / paso; i++) {
        final a = azarDe(i + sal * 17, j), b = azarDe(j, i + sal * 31), c = azarDe(i * 3 + sal, j * 5);
        f((i + .15 + a * .7) * paso, (j + .15 + b * .7) * paso, c, (azarDe(i, j + sal) * 997).floor());
      }
    }
  }

  /// El bosque de lejos: sitio, tamaño y variante.
  List<(Offset, double, int)> arboles(Rect z) {
    final l = <(Offset, double, int)>[];
    _rejilla(z.inflate(3), 2.15, 1, (x, y, a, k) {
      if (cercaDeCasa.contains(Offset(x, y)) || a > espesura(x, y)) return;
      if (agua(x, y) > -.09 || lejosDeCamino(x, y) < 2.3 || _libre(x, y) < 0 || roca(x, y) > .25) return;
      l.add((Offset(x, y), .62 + .62 * azarDe(k, 3) + (k % 23 == 0 ? .5 : 0), variante(x, y, k)));
    });
    return l;
  }

  /// Aquí y allá, bosque de hoja ancha; hacia los bordes, abetos.
  int variante(double x, double y, int k) => mancha(x * .06 + 20, y * .06) + (azarDe(k, 9) - .5) * .5 > .72 ? 5 + k % 4 : k % 5;

  // ---------------------------------------------------------------- Pintar

  /// Las distancias de una zona, en casillas y de -4 a 8, como colores: rojo, el agua; verde, la tierra pisada; azul, la roca.
  /// Se pintan como una malla, y la tarjeta gráfica pone lo de en medio.
  static ui.Image campo(Rect m, double paso, {required double Function(double x, double y) agua, required double Function(double x, double y) tierra, double Function(double x, double y)? roca}) {
    final w = (m.width / paso).round() + 1, h = (m.height / paso).round() + 1, ag = Float64List(w * h), sitio = Float32List(w * h * 2), color = Int32List(w * h);
    for (var j = 0, k = 0; j < h; j++) {
      for (var i = 0; i < w; i++, k++) {
        ag[k] = agua(m.left + i * paso, m.top + j * paso);
      }
    }
    int byte(double v) => ((v + 4) * 21.25).clamp(0, 255).round();
    for (var j = 0, k = 0; j < h; j++) {
      for (var i = 0; i < w; i++, k++) {
        final x = m.left + i * paso, y = m.top + j * paso;
        // El agua no se mide en casillas: con lo que cambia al lado se sabe a cuántas queda la orilla.
        final gx = i == 0 ? ag[k + 1] - ag[k] : ag[k] - ag[k - 1], gy = j == 0 ? ag[k + w] - ag[k] : ag[k] - ag[k - w], a = ag[k] * paso / max(1e-4, sqrt(gx * gx + gy * gy));
        sitio
          ..[k * 2] = i.toDouble()
          ..[k * 2 + 1] = j.toDouble();
        color[k] = 0xFF000000 | byte(a) << 16 | byte(tierra(x, y)) << 8 | (roca == null ? 0 : byte(roca(x, y)));
      }
    }
    final n = Uint16List((w - 1) * (h - 1) * 6);
    for (var j = 0, k = 0; j < h - 1; j++) {
      for (var i = 0; i < w - 1; i++) {
        final a = j * w + i;
        n
          ..[k++] = a
          ..[k++] = a + 1
          ..[k++] = a + w
          ..[k++] = a + 1
          ..[k++] = a + w + 1
          ..[k++] = a + w;
      }
    }
    const fino = 2.0;
    final g = ui.PictureRecorder(), c = Canvas(g)..scale(fino), v = ui.Vertices.raw(VertexMode.triangles, sitio, colors: color, indices: n);
    c.drawVertices(v, BlendMode.dst, Paint());
    final f = g.endRecording(), i = f.toImageSync(((w - 1) * fino).round(), ((h - 1) * fino).round());
    f.dispose();
    v.dispose();
    return i;
  }

  /// Un trozo del suelo. `nivel`, de 0 (el valle entero) a 2 (de cerca). `pisa` es lo que ha pisado la gente, en casillas, y `piedra`
  /// cuánta tienen ya las calles de la aldea.
  void pinta(Canvas c, Rect z, Tiempo e, {int nivel = 2, double Function(double x, double y)? pisa, double piedra_ = 0}) {
    final fino = nivel > 0, paso = fino ? .4 : 1.0, margen = fino ? 2.0 : 3.0;
    // A casillas enteras de la malla: así dos trozos vecinos miden en los mismos sitios y no se ve la junta.
    final m = Rect.fromLTRB(((z.left - margen) / paso).floor() * paso, ((z.top - margen) / paso).floor() * paso, ((z.right + margen) / paso).ceil() * paso, ((z.bottom + margen) / paso).ceil() * paso);
    double tierra(double x, double y) {
      final d = lejosDeCamino(x, y), t = d > 5 ? -4.0 : .75 + .8 * mancha(x * .45, y * .45) - d;
      return pisa == null ? t : max(t, pisa(x, y));
    }

    final q = Texturas.suelo(campo(m, paso, agua: agua, tierra: tierra, roca: roca), m, nivel, nieve: e.nieve, otono: e == Tiempo.primavera ? 0 : .8, adoquin: .42, pueblo: (const Offset(28, 28), 14, piedra_));
    if (q != null) {
      c.drawRect(z.inflate(.1), q);
    } else {
      _liso(c, m, e, paso);
    }
    _crece(c, z, e, fino);
  }

  /// Sin sombreador: cada suelo con su color y su contorno.
  void _liso(Canvas c, Rect m, Tiempo e, double paso) {
    c.drawRect(m, Texturas.de(e == Tiempo.primeras ? 'otono' : 'hierba'));
    if (e.nieve > 0) c.drawPath(contorno((x, y) => cuaja(x, y, e.nieve), m, paso), Texturas.de('nieve'));
    for (final (f, k) in [(camino, 'tierra'), (agua, e.nevado ? 'hielo' : 'agua'), (roca, 'roca')]) {
      final p = contorno(f, m, paso);
      c
        ..drawPath(p, Texturas.de(k))
        ..drawPath(p, raya(tinta.withValues(alpha: .5), .06));
    }
  }

  /// Lo que crece y lo que hay suelto: matas, piedras, troncos caídos y el bosque de lejos.
  void _crece(Canvas c, Rect z, Tiempo e, bool fino) {
    final m = z.inflate(1.5), cosas = <(String, Offset, double)>[], copas = arboles(z);
    // Piedras sueltas por el campo, casi todas junto a otra cosa.
    _rejilla(m, 2.6, 8, (x, y, a, k) {
      final r = roca(x, y), w = agua(x, y);
      if (a > (r > -2.4 ? .34 : w > -.12 ? .22 : .07) || w > -.02 || lejosDeCamino(x, y) < 1.6 || r > -.4 || enAldea(x, y)) return;
      final t = .16 + .34 * azarDe(k, 4) * azarDe(k, 8);
      cosas.add((k % 19 == 0 && r < -2 ? caido(e.nevado) : piedra(k, e.nevado), Offset(x, y), k % 19 == 0 && r < -2 ? .8 : t));
      if (k.isEven) cosas.add((piedra(k + 3, e.nevado), Offset(x + t * 1.5, y + .3), t * .5));
    });
    // Lo verde se arrima: al borde del camino, al pie de la roca, a la orilla y a la linde del bosque.
    if (fino) {
      _rejilla(m, 1.05, 9, (x, y, a, k) {
        if (enAldea(x, y)) return;
        final d = lejosDeCamino(x, y), r = roca(x, y), w = agua(x, y);
        if (w > -.03 || d < 1.7 || r > -.15) return;
        final corro = mancha(x * .33 + 8, y * .33), arrima = max(r > -1.6 ? .42 : 0, max(d < 3 ? .20 : 0, w > -.10 ? .30 : 0));
        if (a > arrima + (corro - .52) * 1.1 + .03) return;
        cosas.add((mata(corro > .66 && k % 3 > 0 ? (k % 2 == 0 ? 4 : 7) : k, e), Offset(x, y), .55 + .5 * azarDe(k, 6)));
      });
    }
    c.capaDeSombras(m.inflate(1), () {
      for (final (n, o, s) in cosas) {
        c.sombraDe(n, o, esc: s);
      }
      for (final (o, s, v) in copas) {
        c.sombraDe(arbol(v, e), o, esc: s);
      }
    });
    for (final (n, o, s) in cosas) {
      c.pieza(n, o, esc: s);
    }
    for (final (o, s, v) in copas) {
      c.pieza(arbol(v, e), o, esc: s);
    }
  }

  /// Donde se vive: ahí no crece nada solo.
  bool enAldea(double x, double y) => (x - 28).abs() < 13.5 && (y - 28).abs() < 13.5;
}

// ---------------------------------------------------------------- Las losas

/// El suelo ya pintado, a trozos. Hay tres finuras: el valle entero, la aldea y de cerca. Solo se hacen los trozos que se ven, y se
/// sueltan los que hace más que no se miran.
class Losas {
  Losas(this.pinta);

  /// Lo que se pinta en un trozo. El lienzo ya está en casillas.
  final void Function(Canvas c, Rect z, int nivel) pinta;
  static const _niveles = [(6.0, 50.0, 14), (24.0, 14.0, 96), (72.0, 9.0, 34)];
  static const _todas = 999;
  final _hechas = <(int, int, int), ui.Image>{};

  void olvida() {
    for (final i in _hechas.values) {
      i.dispose();
    }
    _hechas.clear();
  }

  /// Rehace solo lo que toca esa zona.
  void rehaz(Rect z) => _hechas.removeWhere((k, i) {
        final l = _niveles[k.$1].$2, toca = Rect.fromLTWH(k.$2 * l, k.$3 * l, l, l).overlaps(z);
        if (toca) i.dispose();
        return toca;
      });

  /// Pinta lo que se ve. `finura` son los píxeles de pantalla por casilla. Devuelve si falta algo por hacer: se hacen pocas por imagen, para no dar tirones.
  /// Con `base`, lo que falta se ve de momento con poco detalle: en la película, la cámara no espera.
  bool pon(Canvas c, Rect vista, double finura, {int cuantas = 3, bool base = false}) {
    final n = finura > 34 ? 2 : finura > 9 ? 1 : 0;
    if (base && n > 0) pon(c, vista, 0, cuantas: _todas);
    final (px, l, tope) = _niveles[n];
    final reloj = Stopwatch()..start();
    var falta = false, quedan = cuantas;
    for (var j = (vista.top / l).floor(); j * l < vista.bottom; j++) {
      for (var i = (vista.left / l).floor(); i * l < vista.right; i++) {
        final z = Rect.fromLTWH(i * l, j * l, l, l), k = (n, i, j);
        var h = _hechas.remove(k);
        if (h == null) {
          // Uno por imagen siempre; más, solo si sobra tiempo.
          if (cuantas != _todas && (quedan <= 0 || quedan < cuantas && reloj.elapsedMilliseconds > 5)) {
            falta = true;
            continue;
          }
          quedan--;
          final g = ui.PictureRecorder(), d = Canvas(g);
          d
            ..scale(px)
            ..translate(-z.left, -z.top)
            ..clipRect(z.inflate(1 / px));
          pinta(d, z, n);
          final f = g.endRecording();
          h = f.toImageSync((l * px).round(), (l * px).round());
          f.dispose();
        }
        // Al volver a ponerla queda la última: las que sobran son las primeras.
        _hechas[k] = h;
        c.drawImageRect(h, Rect.fromLTWH(0, 0, h.width.toDouble(), h.height.toDouble()), z.inflate(.004), Paint()..filterQuality = FilterQuality.medium);
      }
    }
    final suyas = [for (final k in _hechas.keys) if (k.$1 == n) k];
    for (var k = 0; k < suyas.length - tope; k++) {
      _hechas.remove(suyas[k])!.dispose();
    }
    return falta;
  }
}
