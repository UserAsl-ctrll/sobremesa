/// La maqueta de Empalizada: la isla, los edificios, el muro y las ruinas, en isométrico y píxel a píxel.
///
/// Todo sale de tres piezas de `Maqueta`: `izq` (pared que mira al sur), `der` (pared que mira al este) y
/// `manto` (tejados y suelos). Para un edificio nuevo basta un caso más en `_levanta`.
library;

import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'aldea_dibujos.dart';
import 'aldea_reglas.dart';

/// Del mapa al dibujo: una casilla es un rombo de 16×8 píxeles.
Offset iso(Punto p, [double alto = 0]) => Offset((p.x - p.y) * 8, (p.x + p.y) * 4 - alto);
Punto desdeIso(Offset o) => Punto((o.dx / 8 + o.dy / 4) / 2, (o.dy / 4 - o.dx / 8) / 2);

/// Color de un píxel de pared: `s` desde la izquierda, `t` desde el suelo. Nada, transparente.
typedef Textura = Color? Function(int s, int t);

double _azar(num x, num y) {
  final v = sin(x * 127.1 + y * 311.7) * 43758.5453;
  return v - v.floorToDouble();
}

/// Ruido suave, para manchas de nieve y hiedra.
double _mancha(double x, double y) {
  final i = x.floorToDouble(), j = y.floorToDouble(), a = x - i, b = y - j, u = a * a * (3 - 2 * a), v = b * b * (3 - 2 * b);
  return (_azar(i, j) * (1 - u) + _azar(i + 1, j) * u) * (1 - v) + (_azar(i, j + 1) * (1 - u) + _azar(i + 1, j + 1) * u) * v;
}

class Maqueta extends Lienzo {
  Maqueta(super.w, super.h, this.ox, this.oy);

  /// Dónde cae el punto (0, 0) del suelo.
  final int ox, oy;

  /// Lo que pasa de esta altura no se pinta: así se ve un edificio a medio levantar.
  double tope = 999;

  void izq(double x, double y, int a, int abajo, int arriba, Textura f, {int de = 0}) {
    final u = ox + ((x - y) * 8).round(), v = oy + ((x + y) * 4).round();
    for (var i = de; i < de + a; i++) {
      for (var t = abajo; t < arriba && t < tope; t++) {
        if (f(i - de, t - abajo) case final k?) punto(u + i, v + (i >> 1) - 1 - t, k);
      }
    }
  }

  void der(double x, double y, int a, int abajo, int arriba, Textura f, {int de = 0}) {
    final u = ox + ((x - y) * 8).round(), v = oy + ((x + y) * 4).round();
    for (var i = de; i < de + a; i++) {
      for (var t = abajo; t < arriba && t < tope; t++) {
        if (f(i - de, t - abajo) case final k?) punto(u + i, v - (i >> 1) - 1 - t, k);
      }
    }
  }

  /// Una superficie con altura. Se pinta de atrás hacia delante, así lo de cerca tapa.
  void manto(double x0, double y0, double x1, double y1, double Function(double, double) alto, Color? Function(double, double) f, {double salto = 1 / 16}) {
    for (var y = y0; y < y1; y += salto) {
      for (var x = x0; x < x1; x += salto) {
        final z = alto(x, y);
        if (z > tope) continue;
        if (f(x, y) case final k?) punto(ox + (x - y) * 8, oy + (x + y) * 4 - z - 1, k);
      }
    }
  }

  /// Una caja: tapa clara, izquierda normal y derecha en sombra.
  void bloque(double x0, double y0, double x1, double y1, int z, int h, Color c, {Color? tapa}) {
    manto(x0, y0, x1, y1, (_, _) => (z + h).toDouble(), (_, _) => tapa ?? mezcla(c, .22));
    izq(x0, y1, ((x1 - x0) * 8).round(), z, z + h, (s, t) => t == h - 1 ? mezcla(c, .1) : c);
    der(x1, y1, ((y1 - y0) * 8).round(), z, z + h, (s, t) => mezcla(c, -.24));
  }

  /// Un dibujo plano, de pie en el punto dado.
  void planta(List<String> f, double x, double y, [double z = 0]) {
    final a = f.map((r) => r.length).reduce(max);
    pon(f, ox + ((x - y) * 8).round() - a ~/ 2, oy + ((x + y) * 4 - z).round() - f.length);
  }

  /// Ventana con luz y nieve en el alféizar.
  void hueco(bool izquierda, double x, double y, int de, int z, int a, int b, {bool rota = false, bool nieve_ = true}) {
    const marco = Color(0xFF4A3024);
    Color? f(int s, int t) => s == 0 || s == a + 1 || t == b + 1 || t == 0
        ? (t == 0 && nieve_ ? Colors.white : marco)
        : rota
            ? (s + t * 2) % 5 == 0 ? const Color(0xFF8FA6B8) : tintaA
            : s == a ~/ 2 + 1 && a > 3
                ? marco
                : t < 2
                    ? brasa
                    : const Color(0xFFFFD27A);
    izquierda ? izq(x, y, a + 2, z - 1, z + b + 1, f, de: de - 1) : der(x, y, a + 2, z - 1, z + b + 1, f, de: de - 1);
  }

  void puerta_(double x, double y, int de, int a, int b, [Color k = const Color(0xFF6B4632)]) => izq(x, y, a, 0, b, (s, t) => s == 0 || s == a - 1 || t == b - 1 ? mezcla(k, -.45) : s == a - 3 && t == b ~/ 2 ? const Color(0xFFFFD27A) : s.isEven ? k : mezcla(k, -.16), de: de);

  /// Casa a dos aguas con la fachada al sur. Medidas desde el centro, en casillas; alturas, en píxeles.
  void casa({double a = 1.4, double b = 1.35, int h = 13, double r = 13, required Textura pared, required Color techo, bool nevada = true, double cx = 0, double cy = 0, int z = 0}) {
    final w = (a * 16).round(), l = (b * 16).round();
    izq(cx - a, cy + b, w, z, z + h + r.ceil(), (s, t) {
      if (t > h + r * (1 - ((s + .5) / 8 - a).abs() / a)) return null;
      return s == 0 || t == 0 ? mezcla(pared(s, t) ?? tintaA, -.25) : pared(s, t);
    });
    der(cx + a, cy + b, l, z, z + h, (s, t) => mezcla(pared(s + 3, t) ?? tintaA, t > h - 3 ? -.5 : -.28));
    double alto(double x, double y) => z + h + r * (1 - (x - cx).abs() / a) + 1.5;
    const madera = Color(0xFFF0B56A);
    manto(cx - a - .28, cy - b - .1, cx + a + .3, cy + b + .32, alto, (x, y) {
      final d = (x - cx).abs(), fila = d / .235, f = fila - fila.floor(), delante = y > cy + b + .24;
      final nieve_ = nevada && d < a * .4 + (_mancha(y * 2.6 + 7, x > cx ? 2 : 9) - .35) * a * .9;
      if (nieve_) return delante ? nieve2 : x < cx ? Colors.white : const Color(0xFFE9EEF3);
      if (delante) return f > .7 ? mezcla(madera, -.45) : madera;
      final base = x < cx ? mezcla(techo, .16) : techo;
      return f < .3 ? mezcla(base, .2) : f > .74 ? mezcla(base, -.38) : base;
    }, salto: r / a > 12 ? 1 / 32 : 1 / 16);
    // El canto del tejado.
    for (var x = cx - a - .28; x < cx + a + .3; x += 1 / 16) {
      final u = ox + (x - cy - b - .32) * 8, v = oy + (x + cy + b + .32) * 4 - alto(x, 0);
      if (alto(x, 0) < tope) caja(u, v, 1, 2, const Color(0xFF9A5B34));
    }
  }
}

Color mezcla(Color c, double n) => Color.lerp(c, n > 0 ? Colors.white : tintaA, n.abs())!;

Textura troncos(Color c) => (s, t) => t % 4 == 0 ? mezcla(c, -.36) : t % 4 == 3 ? mezcla(c, .2) : (s * 7 + t ~/ 4 * 5) % 23 == 0 ? mezcla(c, -.2) : c;
Textura sillares(Color c) => (s, t) => t % 5 == 0 || (s + t ~/ 5 % 2 * 4) % 8 == 0 ? mezcla(c, -.3) : _azar(s ~/ 4, t ~/ 5) > .8 ? mezcla(c, .14) : c;
Textura encalada(Color c) => (s, t) => t < 3 ? mezcla(c, -.22) : _azar(s, t) > .96 ? mezcla(c, -.12) : c;
Textura tablas(Color c) => (s, t) => s % 4 == 0 ? mezcla(c, -.3) : s % 4 == 1 ? mezcla(c, .12) : c;

/// Las imágenes de la maqueta. Se hacen una vez y se guardan.
class Maquetas {
  static final _hechas = <String, ui.Image>{};

  /// Dónde pisa el centro del edificio dentro de su imagen.
  static const pie = Offset(34, 80), pieRuina = Offset(52, 132), pieArbol = Offset(14, 40), pieMuro = Offset(10, 34);

  static ui.Image edificio(Edificio e, {int parte = 4, bool nevado = true}) => _hechas['e${e.name}$parte$nevado'] ??= () {
        final l = Maqueta(68, 98, pie.dx.toInt(), pie.dy.toInt()), alto = e == Edificio.torre ? 46.0 : 26.0;
        if (parte < 4) {
          // El solar y lo que se lleve levantado, con andamio.
          l
            ..manto(-1.5, -1.5, 1.5, 1.5, (_, _) => 0, (x, y) => (x * 4).floor().isEven ? const Color(0xFFB98A5E) : const Color(0xFFA87A50))
            ..tope = alto * parte / 4;
        }
        _levanta(l, e, nevado);
        if (parte < 4) {
          l.tope = 999;
          final h = (alto * parte / 4).round() + 9;
          for (final (x, y) in const [(-1.55, 1.55), (0.0, 1.6), (1.55, 1.55), (1.6, 0.0), (1.55, -1.55)]) {
            l.caja(l.ox + ((x - y) * 8).round(), l.oy + ((x + y) * 4).round() - h, 2, h, const Color(0xFFC08A57));
          }
          for (var z = 7; z < h; z += 9) {
            l
              ..izq(-1.6, 1.6, 26, z, z + 2, (s, t) => t == 0 ? const Color(0xFF6B4632) : const Color(0xFFD9A36B))
              ..der(1.6, 1.6, 26, z, z + 2, (s, t) => t == 0 ? const Color(0xFF54362A) : const Color(0xFFA9703F));
          }
          l.planta(const ['.lll.', 'lMMMl', 'lllll', 'lMMMl'], 1.9, 1.4);
        }
        l.contorno();
        return l.imagen();
      }();

  static void _levanta(Maqueta l, Edificio e, bool n) {
    const tronco = Color(0xFFB57A45), piedra = Color(0xFF98A0B0), cal = Color(0xFFF3ECDC), oro = Color(0xFFFFD27A);
    final barril = Dibujos.filas('barril'), saco = Dibujos.filas('saco'), mata = Dibujos.filas('mata');
    void chimenea(double x, double y, int z, int h, [Color c = piedra]) {
      l
        ..bloque(x - .22, y - .22, x + .22, y + .22, z, h, c)
        ..bloque(x - .28, y - .28, x + .28, y + .28, z + h, 2, mezcla(c, -.3), tapa: n ? Colors.white : tintaA);
    }

    switch (e) {
      case Edificio.tienda:
        const r = 1.3;
        l.manto(-r, -r, r, r, (x, y) => max(0, 27 * (1 - sqrt(x * x + y * y) / r)), (x, y) {
          final d = sqrt(x * x + y * y) / r, g = atan2(y, x);
          if (d > 1) return null;
          final luz = cos(g - 2.5), franja = d > .52 && d < .72, dibujo = franja && ((g * 6).floor().isEven != (d > .62));
          final c = dibujo ? const Color(0xFFC8503C) : d > .9 ? const Color(0xFFB98A5E) : const Color(0xFFF0DFBA);
          if (n && d < .34 + _azar((g * 5).floor(), 3) * .16) return luz > 0 ? Colors.white : nieve2;
          return luz > .35 ? mezcla(c, .15) : luz < -.35 ? mezcla(c, -.26) : c;
        });
        for (var t = 0; t < 14; t++) {
          final m = ((14 - t) * .28).floor();
          l.caja(l.ox - 7 - m + t * .28, l.oy + 5 - t - 1, m * 2 + 1, 1, t < 3 ? const Color(0xFFE8823A) : const Color(0xFF3A2430));
        }
        l.pon(const ['m....m', '.M..M.', '..MM..', '..MM..'], l.ox - 3, l.oy - 31);
      case Edificio.cabana:
        chimenea(.8, -.7, 10, 19);
        l
          ..casa(pared: troncos(tronco), techo: const Color(0xFFC8423F), nevada: n)
          ..puerta_(-1.4, 1.35, 8, 7, 11, const Color(0xFF8E2B34))
          ..hueco(true, -1.4, 1.35, 9, 16, 4, 4)
          ..hueco(false, 1.4, 1.35, 6, 4, 5, 5, nieve_: n)
          ..planta(const ['.lll.', 'lMlMl', 'MlMlM'], 1.75, .4);
      case Edificio.almacen:
        l
          ..casa(a: 1.5, b: 1.4, h: 14, r: 10, pared: tablas(const Color(0xFFC04E3C)), techo: const Color(0xFF7A5142), nevada: n)
          ..izq(-1.5, 1.4, 14, 0, 13, (s, t) => s == 0 || s == 13 || t == 12 || (s - t).abs() < 1 || (s + t - 13).abs() < 1 ? cal : const Color(0xFF8E3A30), de: 5)
          ..izq(-1.5, 1.4, 5, 16, 20, (s, t) => oro, de: 10)
          ..planta(barril, 1.75, .9)
          ..planta(saco, 1.95, .2)
          ..planta(barril, -.9, 1.85);
      case Edificio.taller:
        chimenea(-.75, -.6, 8, 28, const Color(0xFFB8604A));
        l
          ..casa(a: 1.45, b: 1.35, h: 13, r: 11, pared: sillares(piedra), techo: const Color(0xFF4F6690), nevada: n)
          ..izq(-1.45, 1.35, 11, 0, 11, (s, t) {
            final d = (s - 5).abs();
            return t > 10 - d * .6 ? null : d == 5 ? tintaA : t < 2 ? const Color(0xFF5B3A34) : t < 7 - d * 1.2 + (s % 3) ? (t < 5 - d ? const Color(0xFFFFF0B8) : t < 6 - d * .8 ? oro : brasa) : const Color(0xFF7A2B1C);
          }, de: 6)
          ..hueco(false, 1.45, 1.35, 8, 4, 6, 4, nieve_: n)
          ..planta(Dibujos.filas('yunque'), .6, 1.95)
          ..planta(const ['g..', 'dgM', 'g.M', '..M', '..M'], 1.9, .7);
      case Edificio.enfermeria:
        l
          ..casa(pared: encalada(cal), techo: const Color(0xFF2F9C94), nevada: n)
          ..puerta_(-1.4, 1.35, 8, 7, 11, const Color(0xFF2F8C86))
          ..izq(-1.4, 1.35, 7, 13, 20, (s, t) => (s - 3).abs() < 1 && t > 0 && t < 6 || (t - 3).abs() < 1 && s > 0 && s < 6 ? rojoA : Colors.white, de: 8)
          ..hueco(false, 1.4, 1.35, 3, 4, 4, 5, nieve_: n)
          ..hueco(false, 1.4, 1.35, 12, 4, 4, 5, nieve_: n);
      case Edificio.escuela:
        l
          ..bloque(-.5, -1.2, .4, -.3, 0, 32, cal)
          ..izq(-.5, -.3, 4, 24, 30, (s, t) => t == 1 || t > 1 && s > 0 && s < 3 ? oro : tintaA, de: 2);
        final base = l.tope;
        l
          ..casa(a: .55, b: .5, h: 0, r: 11, z: 32, cx: -.05, cy: -.75, pared: encalada(cal), techo: const Color(0xFF3E5FA0), nevada: n)
          ..tope = base
          ..casa(h: 13, r: 11, pared: encalada(const Color(0xFFF0B95C)), techo: const Color(0xFF3E6FB4), nevada: n)
          ..puerta_(-1.4, 1.35, 8, 7, 11, const Color(0xFF3E5FA0))
          ..hueco(true, -1.4, 1.35, 2, 5, 3, 4, nieve_: n)
          ..hueco(true, -1.4, 1.35, 17, 5, 3, 4, nieve_: n)
          ..hueco(false, 1.4, 1.35, 3, 5, 4, 4, nieve_: n)
          ..hueco(false, 1.4, 1.35, 12, 5, 4, 4, nieve_: n);
      case Edificio.torre:
        for (final (x, y) in const [(-.75, -.75), (.75, -.75), (-.75, .75), (.75, .75)]) {
          l.bloque(x - .12, y - .12, x + .12, y + .12, 0, 31, const Color(0xFF9A6B42));
        }
        for (final z in const [4, 17]) {
          l
            ..izq(-.8, .85, 13, z, z + 12, (s, t) => (s - t).abs() < 1 || (s + t - 12).abs() < 1 ? const Color(0xFFD9A36B) : null)
            ..der(.85, .8, 13, z, z + 12, (s, t) => (s - t).abs() < 1 || (s + t - 12).abs() < 1 ? const Color(0xFF8A5C3A) : null);
        }
        l
          ..manto(-1.1, -1.1, 1.1, 1.1, (_, _) => 31, (x, y) => (y * 5).floor().isEven ? const Color(0xFFD9A36B) : tronco)
          ..izq(-1.1, 1.1, 18, 28, 37, (s, t) => t == 8 ? const Color(0xFFE8BE86) : troncos(tronco)(s, t))
          ..der(1.1, 1.1, 18, 28, 37, (s, t) => mezcla(troncos(tronco)(s, t)!, -.28))
          ..bloque(-.2, -.2, .3, .3, 37, 5, oro);
        for (final (x, y) in const [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)]) {
          l.bloque(x - .1, y - .1, x + .1, y + .1, 36, 11, const Color(0xFF9A6B42));
        }
        l
          ..casa(a: 1.1, b: 1.1, h: 0, r: 11, z: 46, pared: tablas(const Color(0xFF34477F)), techo: const Color(0xFF3E5FA0), nevada: n)
          ..pon(const ['Mrrrrr', 'Mrrrr.', 'Mrrrrr', 'M.....', 'M.....'], l.ox, l.oy - 66);
      case Edificio.huerto:
        const vidrio = Color(0xFFBFE6E4);
        Color? cristal(int s, int t) => s % 6 == 0 || t % 7 == 0 ? Colors.white : t < 6 ? ((s * 3 + t) % 7 < 3 ? const Color(0xFF3F8F4F) : const Color(0xFF7CC06A)) : (s + t) % 9 == 0 ? Colors.white : vidrio;
        l
          ..casa(a: 1.45, b: 1.4, h: 9, r: 11, pared: cristal, techo: vidrio, nevada: false)
          ..manto(-1.6, -1.45, 1.7, 1.6, (x, y) => 9 + 11 * (1 - x.abs() / 1.45) + 1.6, (x, y) {
            final raya = (x.abs() * 8).round() % 5 == 0 || ((y + 2) * 8).round() % 7 == 0;
            return raya ? Colors.white : n && x.abs() < .2 + _mancha(y * 3, 4) * .3 ? Colors.white : (x * 3 + y * 5).round() % 6 == 0 ? const Color(0xFF8FCB84) : x < 0 ? const Color(0xFFD8F1EF) : vidrio;
          })
          ..puerta_(-1.45, 1.4, 8, 7, 10, const Color(0xFF58A06B))
          ..planta(mata, -1.0, 1.85)
          ..planta(mata, 1.9, .5)
          ..planta(mata, 1.9, -.5);
      case Edificio.calabozo:
        final m = sillares(const Color(0xFF7E879B));
        l
          ..manto(-1.2, -1.2, 1.2, 1.2, (_, _) => 20, (x, y) => n ? (_mancha(x * 2, y * 2) > .4 ? Colors.white : nieve2) : piedra)
          ..izq(-1.2, 1.2, 19, 0, 20, m)
          ..der(1.2, 1.2, 19, 0, 20, (s, t) => mezcla(m(s, t)!, -.28));
        for (var k = 0; k < 4; k++) {
          final d = -1.2 + k * .67;
          l
            ..bloque(1.0, 1.0 - d - .8, 1.2, 1.35 - d - .8, 20, 5, const Color(0xFF8D94A6), tapa: n ? Colors.white : null)
            ..bloque(d, 1.0, d + .35, 1.2, 20, 5, const Color(0xFF9AA2B4), tapa: n ? Colors.white : null);
        }
        Color reja(int s, int t) => s.isEven ? const Color(0xFFA9B1C2) : tintaA;
        l
          ..izq(-1.2, 1.2, 5, 10, 15, reja, de: 2)
          ..puerta_(-1.2, 1.2, 9, 8, 12, const Color(0xFF454A5C))
          ..der(1.2, 1.2, 5, 9, 14, reja, de: 3)
          ..der(1.2, 1.2, 5, 9, 14, reja, de: 11);
      case Edificio.hoguera:
        l.planta(Dibujos.filas('fuego0'), 0, .4);
    }
  }

  /// Por dentro, sin tejado: suelo de tablas, dos paredes y los muebles.
  static ui.Image interior(Edificio e) => _hechas['i${e.name}'] ??= () {
        final l = Maqueta(68, 98, pie.dx.toInt(), pie.dy.toInt());
        const a = 1.45, w = 23;
        final (suelo, muro) = switch (e) {
          Edificio.huerto => (const Color(0xFF8A6A4C), const Color(0xFFBFE6E4)),
          Edificio.calabozo => (const Color(0xFF6B7286), const Color(0xFF98A0B0)),
          Edificio.enfermeria => (const Color(0xFFD9E3E0), const Color(0xFFF3ECDC)),
          Edificio.escuela => (const Color(0xFFC98B4E), const Color(0xFFF0B95C)),
          Edificio.taller => (const Color(0xFF8D8A8C), const Color(0xFF98A0B0)),
          _ => (const Color(0xFFC98B4E), const Color(0xFFB57A45)),
        };
        l
          ..manto(-a, -a, a, a, (_, _) => 0, (x, y) => ((y + 2) * 4 % 1) < .2 || ((x + 2) * 2 + ((y + 2) * 4).floor() * 1.3) % 4 < .14 ? mezcla(suelo, -.2) : suelo)
          // Las paredes de atrás se ven por dentro.
          ..izq(-a, -a, w, 0, 11, (s, t) => t > 9 ? Colors.white : troncos(mezcla(muro, -.1))(s, t))
          ..der(-a, a, w, 0, 11, (s, t) => t > 9 ? Colors.white : troncos(muro)(s, t));
        void cama(double x, double y, Color c) => l
          ..bloque(x, y, x + .95, y + .5, 0, 3, const Color(0xFF9A6B42), tapa: c)
          ..bloque(x, y, x + .28, y + .5, 3, 1, Colors.white);
        void caja(double x, double y, double p, double q, int h, Color c, [Color? tapa]) => l.bloque(x, y, x + p, y + q, 0, h, c, tapa: tapa);
        const mad = Color(0xFFB57A45), rojo = Color(0xFFC8423F), azul = Color(0xFF4E7FB5);
        switch (e) {
          case Edificio.cabana:
            cama(-1.35, -1.3, rojo);
            cama(-1.35, -.55, azul);
            cama(.3, -1.3, const Color(0xFFE0A63E));
            caja(-.1, .1, .6, .5, 5, mad, const Color(0xFFE2B27A));
            caja(-1.3, .5, .4, .5, 7, const Color(0xFF7A5142));
          case Edificio.almacen:
            for (final (x, y, h) in const [(-1.3, -1.3, 9), (-.7, -1.3, 6), (-1.3, -.7, 6), (.3, -1.3, 7)]) {
              caja(x, y, .5, .5, h, const Color(0xFFC08A57));
            }
            l
              ..planta(Dibujos.filas('barril'), .8, .1)
              ..planta(Dibujos.filas('barril'), 1.1, .6)
              ..planta(Dibujos.filas('saco'), -.9, .6)
              ..planta(Dibujos.filas('saco'), -.6, .9);
          case Edificio.taller:
            caja(-1.35, -1.35, .8, .6, 10, const Color(0xFFB8604A), tintaA);
            l.izq(-1.35, -.75, 4, 1, 6, (s, t) => t < 3 ? const Color(0xFFFFD27A) : brasa, de: 1);
            caja(.2, -1.3, 1, .45, 5, mad, const Color(0xFFE2B27A));
            l.planta(Dibujos.filas('yunque'), -.1, .3);
            caja(-1.3, .4, .4, .9, 5, mad, const Color(0xFFE2B27A));
          case Edificio.enfermeria:
            for (final (x, y) in const [(-1.35, -1.3), (-1.35, -.45), (.35, -1.3), (.35, -.45)]) {
              cama(x, y, const Color(0xFF8FC9C3));
            }
            caja(-1.3, .5, .5, .5, 7, Colors.white);
            l.izq(-1.3, 1.0, 3, 2, 5, (s, t) => s == 1 || t == 1 ? rojoA : Colors.white, de: 1);
          case Edificio.escuela:
            l.izq(-1.45, -1.45, 14, 3, 9, (s, t) => s == 0 || s == 13 || t == 0 || t == 5 ? mad : (s * 3 + t * 5) % 11 == 0 ? Colors.white : const Color(0xFF2F5B4A), de: 5);
            for (final (x, y) in const [(-1.0, -.6), (0.0, -.6), (-1.0, .3), (0.0, .3)]) {
              caja(x, y, .6, .35, 4, mad, const Color(0xFFE2B27A));
            }
          case Edificio.huerto:
            for (var y = -1.2; y < 1; y += .75) {
              caja(-1.2, y, 2.3, .42, 2, const Color(0xFF6B4632), const Color(0xFF4A3024));
              for (var x = -1.0; x < 1; x += .55) {
                l.planta(Dibujos.filas('mata').sublist(0, 3), x, y + .2, 2);
              }
            }
          case Edificio.calabozo:
            for (var i = 0; i < 12; i++) {
              l.caja(l.ox - 12 + i * 2, l.oy - 12 + i, 1, 13, const Color(0xFFA9B1C2));
            }
            cama(-1.3, -1.3, humo);
          default:
        }
        // El zócalo de delante.
        l
          ..izq(-a, a, w, 0, 3, (s, t) => s > 8 && s < 16 ? null : mezcla(muro, t == 2 ? .2 : -.1))
          ..der(a, a, w, 0, 3, (s, t) => mezcla(muro, t == 2 ? 0 : -.35))
          ..contorno();
        return l.imagen();
      }();

  /// Un tramo de empalizada: dos troncos afilados. `alto` va de 0 (roto) a 2 (entero).
  static ui.Image muro(bool aLoLargo, int alto, bool nevado) => _hechas['m$aLoLargo$alto$nevado'] ??= () {
        final l = Maqueta(20, 38, pieMuro.dx.toInt(), pieMuro.dy.toInt());
        for (var k = 0; k < 2; k++) {
          final i = k * 4, u = l.ox + (aLoLargo ? i - 4 : i - 4), v = l.oy + (aLoLargo ? (i - 4) ~/ 2 : -(i - 4) ~/ 2), h = alto == 0 ? 3 + k : (alto == 1 ? (k == 0 ? 9 : 14) : 18 - k);
          final claro = aLoLargo ? const Color(0xFFC98F58) : const Color(0xFF9A6840), medio = mezcla(claro, -.2), oscuro = mezcla(claro, -.42);
          l
            ..caja(u, v - h, 4, h, medio)
            ..caja(u, v - h, 1, h, claro)
            ..caja(u + 2, v - h, 1, h, oscuro)
            ..caja(u + 3, v - h, 1, h, tintaA)
            ..caja(u + 1, v - h - 2, 1, 2, nevado ? Colors.white : claro)
            ..caja(u, v - h - 1, 1, 1, alto == 0 ? tintaA : claro)
            ..caja(u + 1, v - h - 3, 1, 1, tintaA)
            ..caja(u, v - h - 2, 1, 1, tintaA)
            ..caja(u + 2, v - h - 2, 1, 1, tintaA)
            ..caja(u, v, 4, 1, tintaA);
          if (nevado && alto > 0) l.caja(u, v - h, 2, 1, Colors.white);
          if (alto > 0) {
            for (final z in const [5, 11]) {
              if (z < h - 1) l..caja(u, v - z, 3, 1, const Color(0xFFE8BE86))..caja(u, v - z + 1, 3, 1, oscuro);
            }
          }
        }
        return l.imagen();
      }();

  /// La puerta: dos postes, un travesaño y un farol.
  static ui.Image puerta(bool aLoLargo) => _hechas['p$aLoLargo'] ??= () {
        final l = Maqueta(44, 52, 22, 42);
        void poste(double d) => aLoLargo ? l.bloque(d - .16, -.16, d + .16, .16, 0, 27, const Color(0xFF9A6B42), tapa: Colors.white) : l.bloque(-.16, d - .16, .16, d + .16, 0, 27, const Color(0xFF9A6B42), tapa: Colors.white);
        final orden = aLoLargo ? const [-1.1, 1.1] : const [-1.1, 1.1];
        poste(orden.first);
        aLoLargo ? l.izq(-1.1, .1, 18, 22, 26, (s, t) => t == 3 ? const Color(0xFFE8BE86) : const Color(0xFFB57A45)) : l.der(.1, 1.1, 18, 22, 26, (s, t) => t == 3 ? const Color(0xFFC08A57) : const Color(0xFF8A5C3A));
        poste(orden.last);
        l
          ..pon(const ['.k.', 'yyy', 'ywy', 'yoy', '.k.'], l.ox - 1, l.oy - 22)
          ..contorno();
        return l.imagen();
      }();

  /// Lo que quedó de la ciudad: 0 bloque de pisos, 1 hospital, 2 casa sin techo, 3 coche.
  static ui.Image ruina(int n, bool nevado) => _hechas['r$n$nevado'] ??= () {
        final l = Maqueta(104, 156, pieRuina.dx.toInt(), pieRuina.dy.toInt());
        const verde = Color(0xFF3F8F4F), verde2 = Color(0xFF2B6340), verde3 = Color(0xFF74B85A);
        // Hiedra que cuelga: más arriba que abajo.
        Color? hiedra(int s, int t, int h, double sitio) {
          final m = _mancha(s / 5 + sitio * 9, t / 9 + sitio);
          return m > .62 + (h - t) / h * .5 - (s - sitio * 10).abs() * -.004 ? (_azar(s, t) > .66 ? verde3 : _azar(s, t) > .3 ? verde : verde2) : null;
        }

        Color? nieveO(double x, double y, Color c) => nevado && _mancha(x * 1.6 + 3, y * 1.6) > .36 ? (_mancha(x * 1.6 + 3, y * 1.6) > .5 ? Colors.white : nieve2) : _mancha(x * 2, y * 2 + 9) < .22 ? mezcla(c, -.35) : c;
        void bloquePisos(double x0, double y0, double x1, double y1, int h, Color c, double semilla, {int z = 0, int piso = 13}) {
          final w = ((x1 - x0) * 8).round(), d = ((y1 - y0) * 8).round();
          Color cara(int s, int t, int ancho_, bool oscura) {
            final p = t % piso, col = s % 9, fila = t ~/ piso, vent = p > 3 && p < 11 && col > 1 && col < 8 && s < ancho_ - 1 && t < h - 4;
            final q = _azar(s ~/ 9 + semilla * 3, fila + (oscura ? 7 : 0));
            Color k;
            if (vent) {
              final borde = col == 2 || col == 7 || p == 4 || p == 10;
              k = borde ? const Color(0xFF5D5F6C) : q > .72 ? ((col + p) % 4 < 2 ? const Color(0xFFB9743F) : const Color(0xFF7A4A2C)) : q > .4 ? ((col - p).abs() < 1 ? const Color(0xFF8FA6B8) : tintaA) : p > 7 ? const Color(0xFFB4C9E0) : const Color(0xFF7F98BC);
            } else {
              k = p < 1 ? mezcla(c, -.3) : _mancha(s / 3 + semilla, t / 14) > .72 ? mezcla(c, -.18) : c;
            }
            return oscura ? mezcla(k, -.26) : k;
          }

          l
            ..manto(x0, y0, x1, y1, (_, _) => (z + h).toDouble(), (x, y) => x < x0 + .16 || y < y0 + .16 || x > x1 - .2 || y > y1 - .2 ? mezcla(c, .25) : nieveO(x + semilla, y, const Color(0xFF9AA3A8)))
            ..izq(x0, y1, w, z, z + h, (s, t) => hiedra(s, t, h, semilla) ?? (t > h - 3 ? mezcla(c, .2) : cara(s, t, w, false)))
            ..der(x1, y1, d, z, z + h, (s, t) => (t > 4 ? hiedra(s + 40, t, h, semilla + .3) : null) ?? (t > h - 3 ? mezcla(c, -.1) : cara(s, t, d, true)));
        }

        void matojo(double x, double y) => l.planta(const ['..vV..', '.vVvv.', 'vvVvVv', 'VvVVvV', '.VVVV.'], x, y);
        switch (n) {
          case 0:
            bloquePisos(-1.9, -1.9, 1.9, 1.9, 66, const Color(0xFFC9C4BC), .4);
            l
              ..bloque(.3, -1.2, 1, -.5, 66, 8, const Color(0xFF6F737E), tapa: nevado ? Colors.white : null)
              ..pon(const ['.k', '.k', 'kkk', '.k', '.k', '.k', '.k'], l.ox - 14, l.oy - 82)
              // Los balcones, con ropa que nadie recogió.
              ..izq(-1.9, 2.05, 30, 28, 33, (s, t) => t == 4 || t == 0 ? Colors.white : s % 3 == 0 ? nieve2 : s > 6 && s < 11 ? rojoA : s > 17 && s < 22 ? const Color(0xFF2F8C86) : null)
              ..izq(-1.9, 2.05, 22, 41, 46, (s, t) => t == 4 || t == 0 ? Colors.white : s % 3 == 0 ? nieve2 : s > 10 && s < 15 ? const Color(0xFFE0A63E) : null);
            matojo(-1.2, 2.3);
            matojo(2.3, .8);
          case 1:
            bloquePisos(-2.6, -2.2, 0, 1.2, 46, const Color(0xFFD8D4C4), .7);
            l
              ..bloque(-.7, -1.4, 0, -.4, 46, 14, const Color(0xFFE4E0D0), tapa: nevado ? Colors.white : null)
              ..izq(-.7, -.4, 5, 49, 57, (s, t) => (s - 2).abs() < 1 && t < 7 || (t - 4).abs() < 1 ? rojoA : null);
            bloquePisos(0, -2.2, 2.6, 2.3, 24, const Color(0xFFCFCBBB), .1);
            l
              // La marquesina de urgencias.
              ..bloque(.2, 2.3, 2.2, 3, 10, 3, const Color(0xFFBDB8A6), tapa: nevado ? Colors.white : verde)
              ..bloque(.25, 2.8, .45, 3, 0, 10, const Color(0xFFBDB8A6))
              ..bloque(1.95, 2.8, 2.15, 3, 0, 10, const Color(0xFFBDB8A6));
            matojo(-2.2, 1.6);
            matojo(-1.2, 1.7);
            matojo(3, .4);
          case 2:
            final c = const Color(0xFFB8604A), t0 = sillares(c);
            l
              ..manto(-1.6, -1.6, 1.6, 1.6, (_, _) => 0, (x, y) => _mancha(x * 3, y * 3) > .5 ? (nevado ? Colors.white : const Color(0xFF8CB35A)) : const Color(0xFF9A8F88))
              ..izq(-1.6, -1.6, 26, 0, 24, (s, t) => t > 16 + _mancha(s / 4, 1) * 8 ? null : mezcla(t0(s, t)!, -.2))
              ..der(-1.6, 1.6, 26, 0, 24, (s, t) => t > 6 + s * .5 + _mancha(s / 3, 5) * 6 ? null : t0(s, t))
              ..bloque(-.6, -.4, .2, .3, 0, 4, const Color(0xFF7A5142))
              ..izq(-1.6, 1.6, 26, 0, 14, (s, t) => t > 3 + _mancha(s / 3, 8) * 9 ? null : t0(s, t))
              ..der(1.6, 1.6, 26, 0, 12, (s, t) => t > 2 + _mancha(s / 3, 3) * 8 ? null : mezcla(t0(s, t)!, -.28));
            matojo(1.2, 1.9);
          default:
            // Un coche que no llegó a salir.
            const c = Color(0xFFE08A3C);
            l
              ..bloque(-1.1, -.45, 1.1, .45, 2, 5, c, tapa: nevado ? Colors.white : mezcla(c, .2))
              ..bloque(-.6, -.4, .5, .4, 7, 5, const Color(0xFF8FA6B8), tapa: nevado ? Colors.white : c)
              ..izq(-1.1, .45, 4, 0, 4, (s, t) => tintaA, de: 2)
              ..izq(-1.1, .45, 4, 0, 4, (s, t) => tintaA, de: 12)
              ..der(1.1, .45, 7, 3, 5, (s, t) => s < 2 || s > 4 ? const Color(0xFFFFD27A) : tintaA);
            matojo(-1.3, .3);
        }
        l.contorno();
        return l.imagen();
      }();

  /// Pinos nevados de cinco tallas; en primavera, algunos son robles.
  static ui.Image arbol(int talla, bool verde) => _hechas['a$talla$verde'] ??= () {
        final l = Maqueta(28, 44, pieArbol.dx.toInt(), pieArbol.dy.toInt()), z = Random(talla), h = 17 + talla * 4, x = l.ox, y = l.oy;
        if (verde && talla.isEven) {
          final r = h * .34;
          l.caja(x - 1, y - 7, 3, 8, const Color(0xFF8E3A3F));
          for (var j = -r; j <= r; j++) {
            for (var i = -r * 1.1; i <= r * 1.1; i++) {
              final d = sqrt(i * i * .82 + j * j) + sin(i * 2 + j) * .6;
              if (d <= r) l.punto(x + i, y - r - 5 + j, (i * 2 + j * 3).round() % 7 == 0 && i + j < 1 ? const Color(0xFFFFD27A) : i + j < -r * .4 ? const Color(0xFF8FCB6A) : i + j > r * .5 ? const Color(0xFF2F6E57) : const Color(0xFF549A62));
            }
          }
          l.contorno();
          return l.imagen();
        }
        l.caja(x - 1, y - 2, 2, 3, const Color(0xFF4A3024));
        for (var k = 0; k < h - 2; k++) {
          final m = max(0, (k * .33 - (k % 5 == 0 ? 2.5 : k % 5 == 1 ? 1.4 : 0))).floor() + (k > 3 ? z.nextInt(2) : 0);
          for (var i = -m; i <= m; i++) {
            final borde = i.abs() == m || z.nextInt(6) == 0;
            l.punto(x + i, y - h + k, borde ? tintaA : verde ? (i < 0 ? const Color(0xFF5FA05A) : const Color(0xFF2C5F46)) : (i + k).isEven ? (i <= m * .3 ? Colors.white : const Color(0xFF9FB4C4)) : i < 0 ? const Color(0xFF3F5668) : tintaA);
          }
        }
        return l.imagen();
      }();

  static final _bosques = <int, List<(double, double, int)>>{};

  /// Dónde hay árboles (talla 0 a 4) y piedras (talla 9).
  static List<(double, double, int)> bosque(int semilla) => _bosques[semilla] ??= () {
        final z = Random(semilla), l = <(double, double, int)>[];
        for (var k = 0; k < 2400 && l.length < 300; k++) {
          final x = .6 + z.nextDouble() * (lado - 1.2), y = .6 + z.nextDouble() * (lado - 1.2), s = Punto(x, y), d = s.a(centro);
          if (x > muroA - 2.2 && x < muroB + 2.4 && y > muroA - 2.2 && y < muroB + 3.6) continue;
          if (_lago(x, y) < 1.12 || s.a(const Punto(47, 8)) < 9 || s.a(const Punto(45, 45)) < 6) continue;
          if ((x - 28).abs() < 1.6 || (y - 27).abs() < 1.6 || l.any((o) => (o.$1 - x).abs() + (o.$2 - y).abs() < 1.1)) continue;
          // Más espeso cuanto más lejos.
          if (z.nextDouble() > (d - 11) / 17) continue;
          l.add((x, y, k % 17 == 0 ? 9 : z.nextInt(5)));
        }
        return l;
      }();

  /// Menos de 1, dentro del lago.
  static double _lago(double x, double y) {
    final a = x * 8 - 50, b = y * 8 - 392, g = atan2(b, a);
    return sqrt(a * a * .8 + b * b * 1.5) / (78 + 9 * sin(g * 3 + 1) + 5 * sin(g * 7));
  }

  /// El margen de la isla dentro de su imagen: el punto (0, 0) del mapa.
  static const pieIsla = Offset(456, 10);

  /// La isla entera: el suelo y el corte de tierra. No cambia en toda la partida.
  static ui.Image isla(int semilla, {bool verde = false}) => _hechas['isla$semilla$verde'] ??= () {
        final l = Maqueta(912, 530, pieIsla.dx.toInt(), pieIsla.dy.toInt());
        final suelo = verde ? const Color(0xFF8FBF6A) : nieve, claro = verde ? const Color(0xFFA6D07A) : Colors.white, sombra = verde ? const Color(0xFF6FA257) : const Color(0xFFCBD8E2), tierra = verde ? const Color(0xFFCBB083) : const Color(0xFFE2D5C8), barro = verde ? const Color(0xFFB28F66) : const Color(0xFFCDB49C);
        const caminos = [(Punto(28, 39), Punto(15, 45)), (Punto(39, 28), Punto(46, 12)), (Punto(28, 17), Punto(28, 0)), (Punto(17, 28), Punto(0, 24)), (Punto(28, 39), Punto(30, 56)), (Punto(39, 28), Punto(56, 31)), (Punto(28, 39), Punto(43, 43))];
        double alCamino(Punto p) {
          var m = 99.0;
          for (final (a, b) in caminos) {
            final dx = b.x - a.x, dy = b.y - a.y, t = (((p.x - a.x) * dx + (p.y - a.y) * dy) / (dx * dx + dy * dy)).clamp(0.0, 1.0);
            m = min(m, p.a(Punto(a.x + dx * t, a.y + dy * t + sin(t * 9) * .5)));
          }
          return m;
        }

        final arboles = bosque(semilla);
        Color pinta(double x, double y, int u, int v) {
          final d = _lago(x, y), tr = (u + v).isEven;
          if (d < 1) {
            if (d > .97) return verde ? const Color(0xFFE8D6A0) : Colors.white;
            if (d > .92) return verde ? const Color(0xFF9FD8CF) : const Color(0xFFDDEFF5);
            if (d > .82) return const Color(0xFF78B4C6);
            final onda = (u + (sin(v * .5) * 7).round()) % 31 < 7 && v % 7 == 0;
            return onda ? const Color(0xFF8CC7D4) : d < .5 ? const Color(0xFF2F7487) : const Color(0xFF45899E);
          }
          final m = _mancha(x * .55 + semilla % 97, y * .55);
          if (x > muroA && x < muroB && y > muroA && y < muroB) {
            // El suelo pisado: más barro cuanto más cerca del fuego y de los caminos.
            final b = min(Punto(x, y).a(centro) / 6, min((x - 28).abs(), (y - 28).abs()) / 1.5) + (m - .5) * 1.1;
            return b < .55 || b < .8 && tr ? barro : b < 1.1 || b < 1.35 && tr ? tierra : _azar(u, v) > .985 ? sombra : mezcla(tierra, .45);
          }
          final c = alCamino(Punto(x, y)) + (m - .5) * .5;
          if (c < .5 || c < .8 && tr) return tierra;
          if (verde && x > 40 && x < 54 && y > 20 && y < 27) return (x * 2).floor().isEven ? const Color(0xFFF0C04E) : const Color(0xFFDBA23A);
          if (verde && x > 42 && x < 54 && y > 33 && y < 39) return (y * 2).floor().isEven ? const Color(0xFF9A6A48) : const Color(0xFF7FB35A);
          return _azar(u, v) > .992 ? sombra : m > .68 || m > .64 && tr ? claro : m < .13 ? sombra : m < .17 && tr ? sombra : suelo;
        }

        for (var v = 0; v < 448; v++) {
          for (var u = -448; u < 448; u++) {
            final p = desdeIso(Offset(u + .5, v + .5));
            if (p.x >= 0 && p.y >= 0 && p.x < lado && p.y < lado) l.punto(l.ox + u, l.oy + v, pinta(p.x, p.y, u, v));
          }
        }
        // Las sombras, todas hacia el mismo lado.
        final gris = verde ? const Color(0xFF5E9150) : const Color(0xFFB4C6D6);
        for (final (x, y, t) in arboles) {
          final o = iso(Punto(x, y)), h = t == 9 ? 8 : 15 + t * 4;
          for (var k = 0; k < h * 1.1; k++) {
            // Dientes de sierra a los dos lados, como la copa.
            final w = t == 9 ? 2 : ((h * 1.1 - k) * .17 + (k % 5) * .5).floor();
            for (var j = -w; j <= w; j++) {
              final u = o.dx.round() + k, v = o.dy.round() + (k * .4).round() + j, q = desdeIso(Offset(u + .5, v + .5));
              if (q.x < lado && q.y < lado && q.x > 0 && q.y > 0 && _lago(q.x, q.y) > 1) l.punto(l.ox + u, l.oy + v, gris);
            }
          }
        }
        // Matas y pisadas sueltas.
        final z = Random(semilla + 5);
        for (var k = 0; k < 420; k++) {
          final x = z.nextDouble() * lado, y = z.nextDouble() * lado;
          if (_lago(x, y) < 1.08 || x > muroA - 1 && x < muroB + 1 && y > muroA - 1 && y < muroB + 1) continue;
          final o = iso(Punto(x, y));
          l.pon(verde ? const ['.a.a', 'a.a.'] : const ['.aa.', 'a..a'], l.ox + o.dx.round(), l.oy + o.dy.round() - 3, {'a': verde ? const Color(0xFF4F8A4A) : const Color(0xFFA9BCCB)});
        }
        // El corte de la isla: nieve que asoma, tierra, roca y, donde llega el lago, cascada.
        double fondo(double i) => 27 + _mancha(i / 14, 3) * 14 + _mancha(i / 4, 8) * 6;
        Color? corte(int s, int t0, bool derecha) {
          final t = 52 - 1 - t0, x = derecha ? 56.0 : s / 8, y = derecha ? 56 - s / 8 : 56.0;
          if (_lago(x, y - .1) < .95) {
            return t > 44 - (s % 7) * 2 ? ((s + t).isEven && t < 50 ? const Color(0xFFBFE3EA) : null) : t < 2 ? Colors.white : (s + (t ~/ 9)) % 5 == 0 ? Colors.white : (s * 3 + t ~/ 5) % 7 < 2 ? const Color(0xFF9AD0DC) : const Color(0xFF5CA3B7);
          }
          if (t > fondo(s + (derecha ? 500 : 0))) return null;
          if (t < 3 + _mancha(s / 3, 1) * 5) return derecha ? (verde ? const Color(0xFF6FA257) : const Color(0xFFD6E0E8)) : (verde ? const Color(0xFF86B862) : Colors.white);
          final capa = t + _mancha(s / 11, 6) * 6, roca = _azar(s ~/ 6, t ~/ 4) > .86;
          final c = roca ? const Color(0xFFB9A79A) : capa < 13 ? const Color(0xFFE8935A) : capa < 23 ? const Color(0xFFD0604F) : const Color(0xFF8E3F4C);
          return mezcla(c, (t % 5 == 0 && s % 9 < 5 ? -.16 : 0) + (derecha ? .1 : -.14));
        }

        l
          ..izq(0, 56, 448, -52, 0, (s, t) => corte(s, t, false))
          ..der(56, 56, 448, -52, 0, (s, t) => corte(s, t, true))
          ..contorno();
        return l.imagen();
      }();

  /// Una esquina de puntos, para el fondo.
  static ui.Image trama() => _hechas['trama'] ??= () {
        final l = Lienzo(64, 64);
        for (var y = 0; y < 64; y++) {
          for (var x = 0; x < 64; x++) {
            final d = sqrt((64 - x) * (64 - x) + (64 - y) * (64 - y));
            if (d > 66 && (d > 78 ? (x + y).isEven : x.isEven && y.isEven)) l.punto(x, y, const Color(0x22000000));
          }
        }
        return l.imagen();
      }();
  static ui.Image nube(int n) => _hechas['nube$n'] ??= () {
        final l = Lienzo(64, 22);
        for (final (x, y, r) in n == 0 ? const [(16, 14, 7), (28, 10, 9), (42, 13, 7), (52, 16, 4)] : const [(12, 15, 5), (24, 12, 7), (36, 15, 5)]) {
          for (var j = -r; j <= r; j++) {
            for (var i = -r; i <= r; i++) {
              if (i * i + j * j <= r * r && y + j < 19) l.punto(x + i, y + j, j > r * .3 ? const Color(0xCCDCE6EA) : const Color(0xE6FFFFFF));
            }
          }
        }
        return l.imagen();
      }();
}
