/// Los trastos de Empalizada: todo lo que hay por el suelo o dentro de una casa, visto desde arriba.
///
/// Cada uno es una función que pinta alrededor de (0, 0), en casillas. Para usarlo en otro sitio: `c.en(sitio, () => barril(c))`.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'aldea_bosque.dart';
import 'aldea_pincel.dart';

const madera = Color(0xFF9A6A41), maderaClara = Color(0xFFC79A64), maderaVieja = Color(0xFF7A5237), hierroK = Color(0xFF6E7486), lona = Color(0xFFD9D2C0), paja = Color(0xFFE0B95A);

/// Los colores de las mantas, y de lo que se quiera distinguir.
const mantas = [Color(0xFFB8463E), Color(0xFF3F7F8C), Color(0xFF6C8F3C), Color(0xFFC98A34), Color(0xFF7A5C9E), Color(0xFF4B6BA5)];

/// Un tablero de tablas, con sus juntas y sus clavos.
void tablas(Canvas c, Rect r, Color k, {bool tumbadas = true, double ancho = .22, int z = 1, double borde = .05}) {
  final p = Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(.05)));
  c
    ..drawPath(p, Paint()..color = k)
    ..save()
    ..clipPath(p);
  final n = ((tumbadas ? r.height : r.width) / ancho).ceil(), largo = tumbadas ? r.width : r.height;
  for (var i = 0; i < n; i++) {
    final t = azarDe(i, z), a = (tumbadas ? r.top : r.left) + i * ancho, tono = t < .33 ? oscuro(k, .1) : t > .7 ? claro(k, .1) : k;
    c.drawRect(tumbadas ? Rect.fromLTWH(r.left, a, r.width, ancho) : Rect.fromLTWH(a, r.top, ancho, r.height), Paint()..color = tono);
    c.drawLine(tumbadas ? Offset(r.left, a) : Offset(a, r.top), tumbadas ? Offset(r.right, a) : Offset(a, r.bottom), raya(oscuro(k, .5), .022));
    // Donde acaba una tabla y empieza otra.
    for (var j = azarDe(z, i) * 1.3; j < largo; j += .9 + azarDe(i, j) * .9) {
      final b = (tumbadas ? r.left : r.top) + j;
      c.drawLine(tumbadas ? Offset(b, a) : Offset(a, b), tumbadas ? Offset(b, a + ancho) : Offset(a + ancho, b), raya(oscuro(k, .5), .022));
    }
    if (t > .55) c.drawLine(tumbadas ? Offset(r.left + largo * t * .5, a + ancho * .5) : Offset(a + ancho * .5, r.top + largo * t * .5), tumbadas ? Offset(r.left + largo * t * .5 + .22, a + ancho * .55) : Offset(a + ancho * .55, r.top + largo * t * .5 + .22), raya(oscuro(k, .28), .018));
  }
  c.restore();
  if (borde > 0) c.drawPath(p, raya(tinta, borde));
}

/// Un tronco tumbado, de punta a punta.
void tronco(Canvas c, Offset a, Offset b, double g, [Color k = madera]) {
  final d = b - a, l = d.distance;
  c.en(a, () {
    c.bulto(cuadro(0, -g, l, g * 2, g * .5), k, grueso: g * .45, borde: .035);
    c.linea(l * .2, -g * .1, l * .55, 0, oscuro(k, .3), .015);
    c.bulto(redondo(Offset(l, 0), g * .5, g), const Color(0xFFE3BF88), grueso: 0, borde: .03);
  }, giro: d.direction);
}

/// Un poste clavado, visto desde arriba: el corte y sus anillos.
void poste(Canvas c, Offset o, double r, {Color k = const Color(0xFFDDB47C), int z = 0, bool nevado = false}) {
  c.bulto(redondo(o, r), const Color(0xFF7B5338), grueso: r * .3, borde: .045);
  c.drawCircle(o + Offset(r * .06, -r * .08), r * .72, Paint()..color = z.isEven ? k : claro(k, .15));
  c.drawCircle(o + Offset(r * .06, -r * .08), r * .42, raya(const Color(0xFFA87B4B), .022));
  if (z % 3 == 0) c.linea(o.dx, o.dy, o.dx + r * .55, o.dy - r * .2, const Color(0xFF9A6E43), .02);
  if (nevado && z % 4 != 0) c.drawPath(matojo(o + Offset(r * .1, -r * .15), r * .72, z, n: 5, bola: .5), Paint()..color = const Color(0xFFF4F9FD));
}

void barril(Canvas c, {double r = .3, Color k = madera}) {
  c
    ..sombrea(redondo(Offset.zero, r), .45)
    ..bulto(redondo(Offset.zero, r), k, grueso: r * .25)
    ..drawCircle(Offset.zero, r * .8, raya(const Color(0xFF575C6B), .04));
  for (var i = -2; i <= 2; i++) {
    c.linea(i * r * .28, -r * .62, i * r * .28, r * .62, oscuro(k, .4), .018);
  }
}

void caja(Canvas c, {double l = .56, Color k = maderaClara, bool abierta = false, Color dentro = const Color(0xFFB8463E)}) {
  final h = l / 2;
  c.sombrea(cuadro(-h, -h, l, l), .4);
  tablas(c, Rect.fromLTWH(-h, -h, l, l), k, ancho: l / 4);
  if (abierta) {
    c.bulto(cuadro(-h * .7, -h * .7, l * .7, l * .7, .03), oscuro(k, .55), grueso: 0, borde: .025);
    for (var i = 0; i < 7; i++) {
      c.bulto(redondo(Offset((i % 3 - 1) * h * .42, (i ~/ 3 - 1) * h * .42), h * .24), i.isEven ? dentro : claro(dentro, .2), grueso: .02, borde: .02);
    }
  } else {
    c
      ..linea(-h * .8, -h * .8, h * .8, h * .8, oscuro(k, .35), .06)
      ..linea(-h * .8, h * .8, h * .8, -h * .8, oscuro(k, .35), .06);
  }
}

void saco(Canvas c, {Color k = const Color(0xFFC9B083), int z = 1}) {
  final p = canto(Offset.zero, .27, .23, z, raro: .14, roma: .45);
  c
    ..sombrea(p, .25)
    ..bulto(p, k, grueso: .06)
    ..bulto(redondo(const Offset(.02, -.04), .07), oscuro(k, .25), grueso: .02, borde: .025);
}

void lenos(Canvas c, {int filas = 4, double largo = .9}) {
  c.sombrea(cuadro(-largo / 2, -filas * .09, largo, filas * .18), .4);
  for (var i = 0; i < filas; i++) {
    final y = (i - (filas - 1) / 2) * .18, d = (azarDe(i, 3) - .5) * .1;
    tronco(c, Offset(-largo / 2 + d, y), Offset(largo / 2 + d, y), .09, i.isEven ? madera : maderaVieja);
  }
}

void mesa(Canvas c, {double w = 1.1, double h = .62, Color k = maderaClara, bool puesta = true}) {
  c.sombrea(cuadro(-w / 2, -h / 2, w, h), .35);
  tablas(c, Rect.fromLTWH(-w / 2, -h / 2, w, h), k, ancho: h / 3);
  if (!puesta) return;
  c
    ..bulto(redondo(Offset(-w * .22, -h * .1), .1), const Color(0xFFE9E3D6), grueso: .02, borde: .02)
    ..bulto(redondo(Offset(w * .2, h * .12), .1), const Color(0xFFE9E3D6), grueso: .02, borde: .02)
    ..punto(Offset(-w * .22, -h * .1), .05, const Color(0xFFB5692F))
    ..bulto(redondo(Offset(w * .02, -h * .16), .06), const Color(0xFFD8993C), grueso: .02, borde: .02);
}

void silla(Canvas c, {double giro = 0, Color k = madera}) => c.en(Offset.zero, () {
      c
        ..sombrea(cuadro(-.16, -.16, .32, .32), .25)
        ..bulto(cuadro(-.16, -.16, .32, .32), k, grueso: .04, borde: .035)
        ..bulto(cuadro(-.18, -.22, .36, .09, .04), oscuro(k, .2), grueso: .02, borde: .03);
    }, giro: giro);

/// Una cama con la cabecera a la izquierda.
void cama(Canvas c, Color k, {double w = 1, double h = .54, bool hecha = true}) {
  c.sombrea(cuadro(-w / 2, -h / 2, w, h), .25);
  c.bulto(cuadro(-w / 2, -h / 2, w, h, .07), madera, grueso: .04, borde: .04);
  c.drawPath(cuadro(-w / 2 + .07, -h / 2 + .05, w - .12, h - .1, .05), Paint()..color = const Color(0xFFEFE8DA));
  c.bulto(cuadro(-w / 2 + .1, -h / 2 + .1, .2, h - .2, .08), Colors.white, grueso: .03, borde: .02);
  if (!hecha) return;
  c.bulto(cuadro(-w / 2 + .36, -h / 2 + .04, w - .41, h - .08, .05), k, grueso: .05, borde: .03);
  c.linea(-w / 2 + .46, -h / 2 + .07, -w / 2 + .46, h / 2 - .07, claro(k, .45), .035);
}

void alfombra(Canvas c, double w, double h, Color k) {
  c.bulto(cuadro(-w / 2, -h / 2, w, h, .04), k, grueso: 0, borde: .03);
  c.drawPath(cuadro(-w / 2 + .09, -h / 2 + .09, w - .18, h - .18, .03), raya(claro(k, .5), .035));
  c.drawPath(
      Path()
        ..moveTo(0, -h * .22)
        ..lineTo(w * .2, 0)
        ..lineTo(0, h * .22)
        ..lineTo(-w * .2, 0)
        ..close(),
      Paint()..color = claro(k, .3));
}

/// Una chimenea por dentro: piedra y brasas. Pegada a la pared del norte.
void chimenea(Canvas c, {bool viva = true}) {
  for (var i = 0; i < 5; i++) {
    c.bulto(cuadro(-.45 + i * .18, -.2, .18, .22, .05), i.isEven ? const Color(0xFF8D899C) : const Color(0xFF79758B), grueso: .03, borde: .03);
  }
  c.bulto(cuadro(-.3, -.06, .6, .26, .05), const Color(0xFF33303F), grueso: 0, borde: .04);
  if (!viva) return;
  c
    ..punto(const Offset(0, .06), .17, const Color(0x66FF9A3C))
    ..punto(const Offset(-.08, .06), .08, const Color(0xFFF26B2C))
    ..punto(const Offset(.07, .05), .09, const Color(0xFFFFA23A))
    ..punto(const Offset(0, .04), .05, const Color(0xFFFFE28A));
}

void estante(Canvas c, {double w = .9, int z = 1}) {
  c
    ..sombrea(cuadro(-w / 2, -.13, w, .26), .3)
    ..bulto(cuadro(-w / 2, -.13, w, .26, .03), maderaVieja, grueso: .03, borde: .04);
  for (var i = 0; i * .13 < w - .16; i++) {
    c.bulto(cuadro(-w / 2 + .06 + i * .13, -.08, .1, .17, .02), mantas[(i + z) % 6], grueso: .02, borde: .018);
  }
}

void yunque(Canvas c) => c
  ..sombrea(redondo(Offset.zero, .24), .3)
  ..bulto(redondo(Offset.zero, .26), maderaVieja, grueso: .05)
  ..bulto(
      Path()
        ..moveTo(-.3, 0)
        ..lineTo(-.1, -.11)
        ..lineTo(.24, -.11)
        ..lineTo(.24, .11)
        ..lineTo(-.1, .11)
        ..close(),
      hierroK,
      grueso: .05,
      borde: .04);

void caldero(Canvas c, {Color k = const Color(0xFF9C5B2E)}) => c
  ..sombrea(redondo(Offset.zero, .26), .35)
  ..bulto(redondo(Offset.zero, .27), const Color(0xFF3F4150), grueso: .06)
  ..bulto(redondo(Offset.zero, .19), k, grueso: .03, borde: .02)
  ..punto(const Offset(.05, -.05), .035, claro(k, .4))
  ..linea(.05, .02, .32, -.24, maderaClara, .05);

/// Un corro de piedras con leña dentro. Las llamas van aparte, que se mueven.
void fogon(Canvas c, {double r = .62, bool nevado = false}) {
  c.drawCircle(Offset.zero, r * 1.25, Paint()
    ..color = const Color(0x662B2430)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .12));
  final n = (r * 18).round();
  for (var i = 0; i < n; i++) {
    roca(c, Offset.fromDirection(i / n * 2 * pi, r), r * .24, r * .21, i + 3, nevado && i.isEven);
  }
  c.drawCircle(Offset.zero, r * .72, Paint()..color = const Color(0xFF3A2C2C));
  for (var i = 0; i < 5; i++) {
    final g = i * 1.26;
    tronco(c, Offset.fromDirection(g, r * .66), Offset.fromDirection(g + pi, r * .1), r * .11, const Color(0xFF5E3C2A));
  }
}

void pozo(Canvas c, {bool nevado = false}) {
  c.sombrea(redondo(Offset.zero, .55), .5);
  for (var i = 0; i < 11; i++) {
    roca(c, Offset.fromDirection(i / 11 * 2 * pi, .5), .19, .17, i, nevado && i % 3 == 0);
  }
  c
    ..bulto(redondo(Offset.zero, .36), const Color(0xFF1E4B5C), grueso: 0, borde: .04)
    ..drawArc(Rect.fromCircle(center: Offset.zero, radius: .24), -1, 1.2, false, raya(const Color(0xFF7FC0CC), .04));
  tronco(c, const Offset(-.75, -.06), const Offset(.75, -.06), .07);
  c.bulto(redondo(const Offset(.16, .1), .13), maderaClara, grueso: .03, borde: .03);
}

void tendedero(Canvas c, int z) {
  poste(c, const Offset(-1, 0), .1);
  poste(c, const Offset(1, 0), .1);
  c.linea(-1, 0, 1, 0, const Color(0xFFEFE7D3), .03);
  for (var i = 0; i < 4; i++) {
    c.bulto(cuadro(-.82 + i * .42, -.07, .32, .16 + .1 * azarDe(i, z), .04), mantas[(i + z) % 6], grueso: .03, borde: .03);
  }
}

void diana(Canvas c) {
  c.sombrea(redondo(Offset.zero, .32), .5);
  for (final (r, k) in [(.34, paja), (.25, const Color(0xFFF4EFE2)), (.16, const Color(0xFFC0433A)), (.07, const Color(0xFFF4EFE2))]) {
    c.bulto(redondo(Offset.zero, r), k, grueso: 0, borde: .025);
  }
  c.linea(.04, .02, .4, -.34, maderaVieja, .035);
}

/// Un puesto con su toldo a rayas.
void puesto(Canvas c, Color k, {bool nevado = false}) {
  final p = cuadro(-.95, -.55, 1.9, 1.1, .05);
  c.sombrea(p, .9);
  c.drawPath(p, Paint()..color = const Color(0xFFF1E9D8));
  for (var i = 0; i < 5; i++) {
    c.drawRect(Rect.fromLTWH(-.95 + i * .38 + .095, -.55, .19, 1.1), Paint()..color = k);
  }
  c
    ..drawRect(const Rect.fromLTWH(-.95, .15, 1.9, .4), Paint()..color = const Color(0x33202038))
    ..drawPath(p, raya(tinta, .05));
  if (nevado) c.drawPath(matojo(const Offset(.2, -.2), .42, 4, n: 7), Paint()..color = const Color(0xFFF4F9FD));
}

/// Un bancal: tierra y filas de algo verde. `crece`, de 0 a 1.
void bancal(Canvas c, double w, double h, {double crece = 1, int z = 0}) {
  c.sombrea(cuadro(-w / 2, -h / 2, w, h), .15);
  c.bulto(cuadro(-w / 2, -h / 2, w, h, .05), madera, grueso: .04);
  c.drawPath(cuadro(-w / 2 + .08, -h / 2 + .08, w - .16, h - .16, .03), Paint()..color = const Color(0xFF5B4030));
  for (var j = 0; j * .3 < h - .3; j++) {
    c.linea(-w / 2 + .12, -h / 2 + .2 + j * .3, w / 2 - .12, -h / 2 + .2 + j * .3, const Color(0xFF7A583F), .05);
    for (var i = 0; i * .27 < w - .3; i++) {
      final o = Offset(-w / 2 + .2 + i * .27, -h / 2 + .2 + j * .3), r = (.07 + .05 * azarDe(i, j + z)) * crece;
      c.bulto(matojo(o, r + .03, i + j, n: 5), const [Color(0xFF63A53C), Color(0xFF86BA3E), Color(0xFF4C9150)][(j + z) % 3], grueso: .02, borde: .018);
      if ((i + j + z) % 4 == 0) c.punto(o, .035, const Color(0xFFE0603A));
    }
  }
}

void tumba(Canvas c, int z, {bool nevado = false}) {
  c
    ..bulto(canto(const Offset(0, .3), .3, .42, z, n: 9, raro: .12, roma: .45), nevado ? const Color(0xFFDCE7F0) : const Color(0xFF7C6048), grueso: .06, borde: .04)
    ..sombrea(cuadro(-.2, -.2, .4, .12), .4);
  z.isEven ? c.bulto(cuadro(-.22, -.24, .44, .17, .07), const Color(0xFF9B98A8), grueso: .04) : tronco(c, const Offset(-.24, -.15), const Offset(.24, -.15), .06);
  if (z % 3 == 0) {
    for (var i = 0; i < 3; i++) {
      c.bulto(redondo(Offset(-.1 + i * .1, .12), .05), [const Color(0xFFE2B73E), const Color(0xFFC6596E), Colors.white][i], grueso: 0, borde: .015);
    }
  }
}

/// Un manojo de estacas afiladas que apunta a la derecha.
void estacas(Canvas c, {int z = 0}) {
  for (var i = 0; i < 3; i++) {
    c.en(Offset(0, (i - 1) * .2), () {
      final p = Path()
        ..moveTo(-.35, -.06)
        ..lineTo(.4, -.05)
        ..lineTo(.62, 0)
        ..lineTo(.4, .05)
        ..lineTo(-.35, .06)
        ..close();
      c
        ..sombrea(p, .3)
        ..bulto(p, i.isEven ? madera : maderaVieja, grueso: .03, borde: .035)
        ..bulto(
            Path()
              ..moveTo(.42, -.05)
              ..lineTo(.62, 0)
              ..lineTo(.42, .05)
              ..close(),
            const Color(0xFFE6C693),
            grueso: 0,
            borde: .02);
    }, giro: (i - 1) * .32 + (azarDe(z, i) - .5) * .2);
  }
}

void carro(Canvas c, {bool lleno = true}) {
  c.sombrea(cuadro(-.75, -.45, 1.5, .9), .4);
  for (final y in [-.53, .53]) {
    c.bulto(cuadro(-.36, y - .07, .72, .14, .06), maderaVieja, grueso: .03, borde: .04);
  }
  tablas(c, const Rect.fromLTWH(-.75, -.42, 1.5, .84), maderaClara, ancho: .21);
  tronco(c, const Offset(-.75, -.2), const Offset(-1.35, -.12), .05);
  tronco(c, const Offset(-.75, .2), const Offset(-1.35, .12), .05);
  if (!lleno) return;
  c.en(const Offset(-.3, -.1), () => saco(c));
  c.en(const Offset(.25, .08), () => caja(c, l: .5));
  c.en(const Offset(-.25, .2), () => saco(c, z: 4, k: const Color(0xFFB59A72)));
}

void trineo(Canvas c) {
  for (final y in [-.3, .3]) {
    c.bulto(cuadro(-.8, y - .05, 1.6, .1, .05), maderaVieja, grueso: .02, borde: .035);
  }
  tablas(c, const Rect.fromLTWH(-.6, -.26, 1.15, .52), maderaClara, tumbadas: false, ancho: .2);
}

void barca(Canvas c, {Color k = const Color(0xFFB5543E), double esc = 1}) => c.en(Offset.zero, () {
      final p = Path()
        ..moveTo(-1.05, -.3)
        ..quadraticBezierTo(.2, -.62, 1.25, 0)
        ..quadraticBezierTo(.2, .62, -1.05, .3)
        ..close();
      c
        ..sombrea(p, .25)
        ..bulto(p, k, grueso: .07)
        ..save()
        ..clipPath(p.transform((Matrix4.diagonal3Values(.84, .76, 1)).storage));
      tablas(c, const Rect.fromLTWH(-1.2, -.6, 2.6, 1.2), madera, ancho: .2, borde: 0);
      c.restore();
      for (final x in [-.55, .25]) {
        c.bulto(cuadro(x, -.36, .17, .72, .03), maderaClara, grueso: .03, borde: .03);
      }
    }, sx: esc);

/// Un embarcadero que sale hacia abajo.
void muelle(Canvas c, double largo) {
  c.sombrea(cuadro(-.6, 0, 1.2, largo), .35);
  tablas(c, Rect.fromLTWH(-.6, 0, 1.2, largo), maderaClara, ancho: .26);
  for (var y = .2; y < largo; y += 1.1) {
    poste(c, Offset(-.62, y), .12);
    poste(c, Offset(.62, y), .12);
  }
}

/// Un puente de tablas, a lo largo.
void puente(Canvas c, double largo, {double ancho = 2}) {
  final r = Rect.fromCenter(center: Offset.zero, width: largo, height: ancho);
  c.sombrea(Path()..addRect(r), .4);
  tablas(c, r, maderaClara, tumbadas: false, ancho: .3);
  for (final y in [-ancho / 2, ancho / 2]) {
    tronco(c, Offset(-largo / 2 - .2, y), Offset(largo / 2 + .2, y), .1);
  }
}
