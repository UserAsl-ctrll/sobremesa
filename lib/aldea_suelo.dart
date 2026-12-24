/// El suelo de todo el valle de Empalizada, visto desde arriba: hierba o nieve, caminos, río, lago, cortados y el bosque de lejos.
///
/// El valle mide 150 × 200 casillas y la aldea está en el centro, en las mismas casillas que usan las reglas. No hay ningún mapa
/// guardado: cada cosa es una función del sitio (`agua`, `roca`, `camino`, `cuaja`), y se pinta por trozos según hacen falta (`Losas`).
/// Para mover un sitio o un camino basta con tocar `_sitios` o `_caminos`.
library;

import 'dart:math';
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

  double _libre(double x, double y) {
    var r = 99.0;
    for (final o in [for (final s in _deTierra) sitio(s), for (var k = 0; k < 3; k++) vecina(k), sitio(Sitio.faro), sitio(Sitio.isla)]) {
      r = min(r, (o - Offset(x, y)).distance - 9);
    }
    return r;
  }

  /// Mayor que cero, roca: los cortados que parten el valle en tres, los cerros de las reglas y la sierra que lo cierra.
  double roca(double x, double y) {
    if (cercaDeCasa.contains(Offset(x, y))) {
      if (t.relieve(x, y) case final h when h > 0) return .5 + h / 9;
      return max(t.relieve(x + .7, y), max(t.relieve(x - .7, y), max(t.relieve(x, y + .7), t.relieve(x, y - .7)))) > 0 ? -.2 : -1;
    }
    final p = t.vuelve(Punto(x, y)), n = mancha(p.x * .16, p.y * .16), m = mancha(p.x * .45 + 9, p.y * .45);
    final norte = 1.7 + 2.2 * n - (p.y - (-21 + 5 * sin(p.x * .07) + 2.4 * sin(p.x * .19))).abs(), sur = 1.5 + 2.2 * n - (p.y - (75 + 5 * sin(p.x * .06 + 1) + 2 * sin(p.x * .21))).abs();
    final sierra = max((p.x - 28).abs() - 69, (p.y - 28).abs() - 95) + n * 7 + m * 2 - 1, suelta = (n - .86) * 9 + m - .4;
    var r = max(max(norte, sur), max(sierra, suelta)) + (m - .5) * 1.4;
    r = min(r, lejosDeCamino(x, y) - 2.6);
    r = min(r, _libre(x, y));
    return min(r, -agua(x, y) * 9 - .3);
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

  /// Un trozo del suelo. `fino` es para verlo de cerca: matas, piedrecillas y orillas con detalle.
  void pinta(Canvas c, Rect z, Tiempo e, {bool fino = true}) {
    final paso = fino ? .3 : .6, m = z.inflate(1.5), hierba = Texturas.de(e == Tiempo.primeras ? 'otono' : 'hierba');
    c.drawRect(m, hierba);
    // Aguadas de verde, claras y oscuras, para que ningún prado sea igual que otro.
    for (final (sal, tope, color) in [(3.0, .55, const Color(0x3D14522A)), (31.0, .62, const Color(0x420E4A2C)), (60.0, .6, const Color(0x38D3EE74)), (90.0, .68, const Color(0x30E8F58E))]) {
      c.drawPath(contorno((x, y) => mancha(x * .16 + sal, y * .16) * .7 + mancha(x * .55 + sal, y * .55) * .3 - tope, m, paso * 1.6), Paint()..color = color);
    }
    if (e.nieve > 0) {
      final n = contorno((x, y) => cuaja(x, y, e.nieve), m, paso);
      c
        ..drawPath(n.shift(const Offset(-.1, .12)), Paint()..color = const Color(0xFF3E5A3A).withValues(alpha: .35))
        ..drawPath(n, Texturas.de('nieve'))
        ..drawPath(n, raya(const Color(0xFF9DB6CE), .07));
    }
    // ---- Caminos
    if (sendas.any((l) => l.any(m.inflate(2).contains))) {
      final t = contorno(camino, m, paso);
      c
        ..drawPath(t, raya((e.nevado ? const Color(0xFF93ABC4) : const Color(0xFF47702C)).withValues(alpha: .5), .3))
        ..drawPath(t, Texturas.de('tierra'))
        ..drawPath(t, Paint()..color = e.nevado ? const Color(0x4DE4EDF5) : const Color(0x00000000))
        ..drawPath(t, raya(const Color(0xFF7D5A3C).withValues(alpha: .55), .05));
      if (fino) empedrado(c, m, camino, .5);
    }
    // ---- Agua
    final w = contorno(agua, m, paso);
    if (w.getBounds().overlaps(m)) {
      final helado = e.nevado, orilla = contorno((x, y) => agua(x, y) + .045 + .03 * mancha(x, y), m, paso);
      c
        ..drawPath(orilla, helado ? (Paint()..color = const Color(0xFFD3E1EC)) : Texturas.de('tierra'))
        ..drawPath(orilla, raya(tinta.withValues(alpha: .25), .05))
        ..drawPath(w, Texturas.de(helado ? 'hielo' : 'agua'))
        ..save()
        ..clipPath(w)
        ..drawPath(w, raya(oscuro(helado ? const Color(0xFF7FA9C2) : const Color(0xFF14404E), .1).withValues(alpha: .55), .7))
        ..restore()
        ..drawPath(w, raya(helado ? const Color(0xFFF4FAFD) : const Color(0xFFBFE4E2), .09));
      if (!helado) _olas(c, m);
      if (fino) c.drawPath(contorno((x, y) => agua(x, y) - .06 - .03 * mancha(x * .7, y * .7), m, paso), raya(Colors.white.withValues(alpha: .35), .05));
      if (helado) {
        final n = contorno((x, y) => min(agua(x, y) - .02, mancha(x * .2, y * .2) * .7 + mancha(x * .8, y * .8) * .3 - .62), m, paso);
        c.drawPath(n, Texturas.de('nieve')..color = const Color(0xDDFFFFFF));
      }
    }
    // ---- Roca: primero el macizo oscuro, luego las piedras.
    final r = contorno((x, y) => roca(x, y) - .15, m, paso * 1.3), rocas = <(Offset, double, double, int)>[];
    final hayRoca = r.getBounds().overlaps(m);
    if (hayRoca) {
      c
        ..drawPath(r.shift(const Offset(-.75, .7)), Paint()
          ..color = sombra
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .12))
        ..drawPath(r, Paint()..color = const Color(0xFF45415A))
        ..drawPath(r, raya(tinta, .12));
      // De dentro a fuera: peñas grandes en medio y cascajo en el borde.
      for (final (paso, sal, desde, hasta, r0) in [(4.6, 5, 3.6, 99.0, 3.5), (3.0, 6, 1.7, 5.2, 2.25), (1.9, 10, .55, 2.3, 1.35), (1.1, 7, -.05, .9, .72)]) {
        _rejilla(z.inflate(4.5), paso, sal, (x, y, a, k) {
          final v = roca(x, y);
          if (v < desde || v > hasta) return;
          rocas.add((Offset(x, y), r0 * (.72 + .5 * a), azarDe(k, 2) * 6.3, k));
        });
      }
    }
    // Piedras sueltas por el campo.
    _rejilla(m, 3.7, 8, (x, y, a, k) {
      if (a > .16 || agua(x, y) > -.05 || lejosDeCamino(x, y) < 1.5 || roca(x, y) > -.5 || enAldea(x, y)) return;
      rocas.add((Offset(x, y), .28 + a * 3.4, 0, k));
    });
    final copas = arboles(z);
    c.saveLayer(m, Paint()..color = const Color(0x5E000000));
    final negro = Paint()
      ..color = const Color(0xFF10142A)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .07);
    for (final (o, s, _, _) in rocas) {
      if (!hayRoca || roca(o.dx, o.dy) < .3) c.drawOval(Rect.fromCenter(center: o + Offset(-s * .28, s * .26), width: s * 2.05, height: s * 1.75), negro);
    }
    for (final (o, s, v) in copas) {
      sombraDeArbol(c, o, v, e, s);
    }
    c.restore();
    for (final (o, s, _, k) in rocas) {
      piedra(k % variantesPiedra, e.nevado).pon(c, o, esc: s);
    }
    if (fino) {
      _rejilla(m, 1.9, 9, (x, y, a, k) {
        if (a > .17 || agua(x, y) > -.06 || lejosDeCamino(x, y) < 1.4 || roca(x, y) > .1 || enAldea(x, y)) return;
        mata(k % 4, e).pon(c, Offset(x, y), esc: .5 + a * 3);
      });
    }
    for (final (o, s, v) in copas) {
      arbol(v, e).pon(c, o, esc: s);
    }
  }

  /// Espuma: rizos largos que el viento lleva hacia la orilla.
  void _olas(Canvas c, Rect m) => _rejilla(m.inflate(4), 5.5, 14, (x, y, a, k) {
        final h = agua(x, y);
        if (h < .1 || a > .55) return;
        final l = 1.6 + 2.2 * azarDe(k, 5), g = .5 + azarDe(k, 6) * .7;
        c.en(Offset(x, y), () {
          final p = Path()
            ..moveTo(-l, l * .22)
            ..quadraticBezierTo(-l * .2, -l * .3, l, l * .1)
            ..quadraticBezierTo(-l * .1, -l * .16, -l, l * .22);
          c
            ..drawPath(p, Paint()..color = const Color(0x80DDF3F2))
            ..drawPath(p, raya(const Color(0x99F2FBFB), .05));
          for (var i = 0; i < 5; i++) {
            c.drawCircle(Offset(l * (.5 + azarDe(i, k) * .6), l * (.02 + .16 * azarDe(k, i))), .05 + .07 * azarDe(i + 2, k), Paint()..color = const Color(0xA6F2FBFB));
          }
        }, giro: g);
      });

  /// Donde se vive: ahí no crece nada solo.
  bool enAldea(double x, double y) => (x - 28).abs() < 13.5 && (y - 28).abs() < 13.5;
}

// ---------------------------------------------------------------- Las losas

/// El suelo ya pintado, a trozos. Hay tres finuras: el valle entero, la aldea y de cerca. Solo se hacen los trozos que se ven, y se
/// sueltan los que hace más que no se miran.
class Losas {
  Losas(this.pinta);

  /// Lo que se pinta en un trozo. El lienzo ya está en casillas.
  final void Function(Canvas c, Rect z, bool fino) pinta;
  static const _niveles = [(6.0, 50.0, 14), (24.0, 14.0, 96), (72.0, 9.0, 34)];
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
  bool pon(Canvas c, Rect vista, double finura, {int cuantas = 3}) {
    final n = finura > 34 ? 2 : finura > 9 ? 1 : 0;
    final (px, l, tope) = _niveles[n];
    var falta = false, quedan = cuantas;
    for (var j = (vista.top / l).floor(); j * l < vista.bottom; j++) {
      for (var i = (vista.left / l).floor(); i * l < vista.right; i++) {
        final z = Rect.fromLTWH(i * l, j * l, l, l), k = (n, i, j);
        var h = _hechas.remove(k);
        if (h == null) {
          if (quedan <= 0) {
            falta = true;
            continue;
          }
          quedan--;
          final g = ui.PictureRecorder(), d = Canvas(g);
          d
            ..scale(px)
            ..translate(-z.left, -z.top)
            ..clipRect(z.inflate(1 / px));
          pinta(d, z, n > 0);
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

/// Piedras planas hundidas en la tierra de un sendero. `cuantas`, de 0 a 1; con 1, casi una calzada.
void empedrado(Canvas c, Rect z, double Function(double x, double y) camino, double cuantas) {
  for (var j = (z.top / .55).floor(); j * .55 < z.bottom; j++) {
    for (var i = (z.left / .62).floor(); i * .62 < z.right; i++) {
      final a = azarDe(i * 3, j * 7), o = Offset(i * .62 + (j.isEven ? .31 : 0) + a * .16, j * .55 + azarDe(j, i) * .14);
      // Van a corros: aquí un trozo empedrado, allí tierra.
      if (mancha(o.dx * .34 + 9, o.dy * .34) * .8 + a * .2 > cuantas || camino(o.dx, o.dy) < .32) continue;
      final p = canto(o, .29 + .05 * a, .25 + .05 * a, i * 31 + j, n: 7, raro: .2, roma: .34), k = mezcla(const Color(0xFFA89A86), const Color(0xFFC3B7A2), a);
      c
        ..drawPath(p.shift(const Offset(-.03, .04)), Paint()..color = const Color(0x665A4330))
        ..drawPath(p, Paint()..color = k)
        ..drawPath(p, raya(const Color(0xFF6B5A4B).withValues(alpha: .7), .035));
    }
  }
}
