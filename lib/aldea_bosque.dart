/// Lo que crece y lo que pesa en el valle de Empalizada: árboles, arbustos, matas y piedras, vistos desde arriba.
///
/// Cada cosa tiene unas pocas variantes ya hechas (`Estampa`) y se repite a distinto tamaño. Para otro árbol basta un caso en `arbol`.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'aldea_pincel.dart';

/// Cómo está el año: decide la hierba, las hojas y cuánta nieve hay encima de todo.
enum Tiempo {
  /// Los primeros días, recién llegados.
  otono(0),

  /// La nieve empieza a cuajar, o a irse.
  primeras(.45),
  invierno(1),
  primavera(0);

  const Tiempo(this.nieve);

  /// Qué parte del suelo tapa la nieve.
  final double nieve;
  bool get nevado => nieve > .7;
}

/// Hasta dónde llega la copa de una variante a tamaño 1, en casillas.
const radioArbol = 1.5;

/// Las variantes de 0 a 4 son de hoja ancha; el resto, abetos.
const variantesArbol = 9, variantesMata = 10, variantesPiedra = 8;

/// Los nombres de las piezas (se hornean en `herramientas/pintor/hornea.py`).
String arbol(int v, Tiempo t) => 'arbol$v${t.index}';
String mata(int v, Tiempo t) => 'mata${v % variantesMata}${t.index}';
String piedra(int v, bool nevada) => 'piedra${v % variantesPiedra}${nevada ? 1 : 0}';
String tocon(bool nevado) => 'tocon${nevado ? 1 : 0}';
String caido(bool nevado) => 'tronco${nevado ? 1 : 0}';

Path _une(Iterable<Path> l) => l.reduce((a, b) => Path.combine(PathOperation.union, a, b));

/// Una nube de bolas alrededor de un punto: así son las copas, las matas y las nubes.
Path matojo(Offset o, double r, int z, {int n = 11, double bola = .36}) => _une([
      redondo(o, r * .74),
      for (var k = 0; k < n; k++) redondo(o + Offset.fromDirection((k + azarDe(z, k) * .5) / n * 2 * pi, r * (.6 + .1 * azarDe(k, z))), r * (bola + .1 * azarDe(z + 3, k))),
    ]);

/// Una peña a mano, para las que van sueltas y grandes.
void roca(Canvas c, Offset o, double rx, double ry, int z, bool nevada, {Color color = const Color(0xFF8A869C)}) {
  final p = canto(o, rx, ry, z, n: 8 + z % 3), k = mezcla(color, z.isEven ? const Color(0xFF7C7A96) : const Color(0xFF98929E), .4), m = min(rx, ry);
  c.bulto(p, k, grueso: m * .2, borde: min(.07, m * .1), noche: .46);
  c.save();
  c.clipPath(p);
  // La cara de arriba, más clara, y las aristas que bajan de ella.
  final cara = canto(o + Offset(rx * .14, -ry * .18), rx * .56, ry * .5, z + 20, n: 6, raro: .3, roma: .2);
  c.drawPath(cara, Paint()..color = claro(k, .24).withValues(alpha: .75));
  for (var i = 0; i < 4; i++) {
    final g = azarDe(z, i + 30) * 2 * pi, a = o + Offset(rx * .14 + cos(g) * rx * .5, -ry * .18 + sin(g) * ry * .45), b = o + Offset(cos(g + .2) * rx * 1.1, sin(g + .2) * ry * 1.1);
    c.drawLine(a, b, raya(tinta.withValues(alpha: .55), m * .05));
  }
  if (nevada) {
    final n = canto(o + Offset(rx * .12, -ry * .2), rx * .74, ry * .62, z + 40, n: 9, raro: .3, roma: .4);
    c
      ..drawPath(n.shift(Offset(-m * .05, m * .07)), Paint()..color = const Color(0xFF8FA6C4))
      ..drawPath(n, Paint()..color = const Color(0xFFF2F7FB));
  }
  c.restore();
}
