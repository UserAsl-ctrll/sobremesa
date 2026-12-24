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
const variantesArbol = 9;

/// Un árbol visto desde arriba. Las variantes de 0 a 4 son de hoja ancha; el resto, abetos.
Estampa arbol(int v, Tiempo t) => Estampa('arbol$v${t.index}', Rect.fromCircle(center: Offset.zero, radius: radioArbol * 1.2), 84, (c) => v < 5 ? _frondoso(c, v, t) : _abeto(c, v, t));

const _verdes = [Color(0xFF217045), Color(0xFF2E7F3B), Color(0xFF1C5E58), Color(0xFF3F8A3C), Color(0xFF1F5866)];
const _ocres = [Color(0xFF217045), Color(0xFFC8762B), Color(0xFF1C5E58), Color(0xFF3F8A3C), Color(0xFFB5532E)];

/// La sombra de un árbol: su propia silueta, tumbada hacia el suroeste. Va dentro de una capa, para que no se sumen.
void sombraDeArbol(Canvas c, Offset o, int v, Tiempo t, double esc) => arbol(v, t).pon(c, o + Offset(-esc * .5, esc * .46), esc: esc * 1.02, filtro: const ColorFilter.mode(Color(0xFF10142A), BlendMode.srcIn));

Path _une(Iterable<Path> l) => l.reduce((a, b) => Path.combine(PathOperation.union, a, b));

/// Una nube de bolas alrededor de un punto: así son las copas, las matas y las nubes.
Path matojo(Offset o, double r, int z, {int n = 11, double bola = .36}) => _une([
      redondo(o, r * .74),
      for (var k = 0; k < n; k++) redondo(o + Offset.fromDirection((k + azarDe(z, k) * .5) / n * 2 * pi, r * (.6 + .1 * azarDe(k, z))), r * (bola + .1 * azarDe(z + 3, k))),
    ]);

void _frondoso(Canvas c, int v, Tiempo t) {
  const r = radioArbol;
  final k = switch (t) { Tiempo.otono || Tiempo.primeras => _ocres[v], Tiempo.invierno => mezcla(_verdes[v], const Color(0xFF23484F), .45), _ => _verdes[v] };
  final fuera = matojo(Offset.zero, r, v * 13);
  c.drawPath(fuera, Paint()..color = oscuro(k, .5));
  c.save();
  c.clipPath(fuera);
  // De la sombra a la luz, cada capa más pequeña y más al sol.
  for (final (i, (rr, d, cc)) in [(.86, .1, oscuro(k, .2)), (.66, .24, k), (.44, .4, claro(k, .16)), (.2, .52, claro(k, .34))].indexed) {
    final p = matojo(Offset(d * .7, -d), r * rr, v * 13 + i * 5 + 1, n: 9 - i, bola: .4);
    c
      ..drawPath(p, Paint()..color = cc)
      ..drawPath(p, raya(oscuro(cc, .35).withValues(alpha: .5), .025));
  }
  // Hojas sueltas: arcos cortos.
  for (var i = 0; i < 26; i++) {
    final o = Offset.fromDirection(azarDe(i, v) * 2 * pi, r * .95 * sqrt(azarDe(v, i + 9)));
    c.drawArc(Rect.fromCircle(center: o, radius: .09 + .05 * azarDe(i, 4)), pi * .9, pi * 1.1, false, raya((i.isEven ? oscuro(k, .55) : claro(k, .3)).withValues(alpha: .55), .03));
  }
  if (t.nieve > 0) {
    // La nieve se queda en lo alto de cada bola.
    final cuanta = t.nevado ? 1.0 : .55;
    for (var i = 0; i < 9; i++) {
      final o = Offset.fromDirection(i / 9 * 2 * pi + v, r * (i.isEven ? .56 : .22)) + const Offset(.1, -.14), p = matojo(o, r * (.2 + .13 * azarDe(i, v + 2)) * cuanta, i + v, n: 6, bola: .45);
      c
        ..drawPath(p.shift(const Offset(-.03, .05)), Paint()..color = const Color(0xFF9FB9D2))
        ..drawPath(p, Paint()..color = const Color(0xFFF4F9FD));
    }
  }
  c
    ..restore()
    ..drawPath(fuera, raya(tinta, .06));
}

Path _estrella(double r, int n, double g, double hondo, int z) {
  final p = <Offset>[];
  for (var k = 0; k < n * 2; k++) {
    p.add(Offset.fromDirection(g + k / n * pi, k.isEven ? r * (.88 + .16 * azarDe(k, z)) : r * hondo));
  }
  return esquinas(p, .16);
}

void _abeto(Canvas c, int v, Tiempo t) {
  const r = radioArbol * .95;
  final k = [const Color(0xFF256047), const Color(0xFF2C6E48), const Color(0xFF1F5454), const Color(0xFF357548)][v - 5], n = 15 + v % 3;
  final fuera = _estrella(r, n, v * .7, .78, v);
  c.bulto(fuera, oscuro(k, .32), grueso: .12, borde: 0);
  for (final (i, (rr, cc)) in [(.78, oscuro(k, .1)), (.56, k), (.34, claro(k, .18))].indexed) {
    final d = Offset(.05, -.07) * (i + 1.0), p = _estrella(r * rr, n - i * 2, v + i * .37, .74, v + i).shift(d);
    c
      ..drawPath(p.shift(const Offset(-.05, .07)), Paint()..color = oscuro(k, .5).withValues(alpha: .6))
      ..drawPath(p, Paint()..color = cc)
      ..drawPath(p, raya(oscuro(k, .55).withValues(alpha: .6), .025));
    if (t.nieve > 0) {
      final q = _estrella(r * rr * (t.nevado ? .84 : .55), n - i * 2, v + i * .37 + .1, .62, v + i + 4).shift(d + const Offset(.05, -.06));
      c
        ..drawPath(q.shift(const Offset(-.03, .04)), Paint()..color = const Color(0xFFA9C2D8))
        ..drawPath(q, Paint()..color = const Color(0xFFF3F8FC));
    }
  }
  c
    ..punto(const Offset(.2, -.27), .07, t.nieve > 0 ? Colors.white : claro(k, .5))
    ..drawPath(fuera, raya(tinta, .055));
}

/// Un tocón, para donde hubo un árbol.
Estampa tocon(bool nevado) => Estampa('tocon$nevado', Rect.fromCircle(center: Offset.zero, radius: .5), 84, (c) {
      c.sombrea(redondo(Offset.zero, .26), .2);
      c.bulto(canto(Offset.zero, .32, .3, 5, n: 9, raro: .1), const Color(0xFF6E4A33), grueso: .05);
      c.bulto(redondo(const Offset(.02, -.02), .2), const Color(0xFFE0B982), grueso: .03, borde: .02);
      c.drawCircle(const Offset(.02, -.02), .11, raya(const Color(0xFFA97845), .02));
      if (nevado) c.drawPath(matojo(const Offset(.08, -.12), .16, 3, n: 5), Paint()..color = const Color(0xFFF4F9FD));
    });

/// Un arbusto o una mata de helecho.
Estampa mata(int v, Tiempo t) => Estampa('mata$v${t.index}', Rect.fromCircle(center: Offset.zero, radius: .7), 84, (c) {
      final k = t == Tiempo.invierno ? const Color(0xFF4C6B5C) : t == Tiempo.primavera ? const Color(0xFF4F9C3E) : const Color(0xFF6E8E38);
      c.sombrea(redondo(Offset.zero, .34), .25);
      if (v.isEven) {
        for (var i = 0; i < 8; i++) {
          c.en(Offset.zero, () {
            final p = Path()
              ..moveTo(0, -.06)
              ..quadraticBezierTo(.3, -.16, .52, 0)
              ..quadraticBezierTo(.3, .14, 0, .06)
              ..close();
            c.bulto(p, i.isEven ? k : claro(k, .15), grueso: .03, borde: .03);
            c.linea(.05, 0, .42, 0, oscuro(k, .4), .02);
          }, giro: i / 8 * 2 * pi + v);
        }
      } else {
        final p = matojo(Offset.zero, .48, v, n: 7);
        c.bulto(p, k, grueso: .1, borde: .045);
        for (var i = 0; i < 6; i++) {
          c.punto(Offset.fromDirection(i * 1.9, .24), .045, v == 3 ? const Color(0xFFD0433F) : claro(k, .3));
        }
      }
      if (t.nevado) c.drawPath(matojo(const Offset(.06, -.08), .26, v, n: 6), Paint()..color = const Color(0xFFF4F9FD));
    });

const variantesPiedra = 7;

/// Una piedra. A tamaño 1 mide una casilla de radio.
Estampa piedra(int v, bool nevada) => Estampa('piedra$v$nevada', Rect.fromCircle(center: Offset.zero, radius: 1.15), 72, (c) => roca(c, Offset.zero, 1, .82 + .1 * azarDe(v, 1), v, nevada));

/// Una peña a mano, para las que van sueltas y grandes.
void roca(Canvas c, Offset o, double rx, double ry, int z, bool nevada, {Color color = const Color(0xFF8A869C)}) {
  final p = canto(o, rx, ry, z, n: 8 + z % 3), k = mezcla(color, z.isEven ? const Color(0xFF7C7A96) : const Color(0xFF98929E), .4), m = min(rx, ry);
  c.bulto(p, k, tex: 'roca', fuerza: .55, grueso: m * .2, borde: min(.07, m * .1), noche: .46);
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
