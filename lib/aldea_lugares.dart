/// Los sitios del valle, vistos desde arriba: las ruinas, la granja, el faro, las otras aldeas. Las mismas piezas valen para el mapa y para la visita.
///
/// Una pieza nueva es un caso en `_pieza` con el nombre que use `aldea_visita`, y su altura en `altoDePieza`.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'aldea_bosque.dart';
import 'aldea_casas.dart';
import 'aldea_pincel.dart';
import 'aldea_reglas.dart';
import 'aldea_trastos.dart';

const _cemento = Color(0xFFB9B4BE), _yedra = Color(0xFF4E8A3A);

/// Lo que mide de alto cada pieza, para su sombra.
double altoDePieza(String que) => switch (que) {
      'piso' => 1.6,
      'hospital' || 'biblioteca' || 'faro' || 'silo' => 1.7,
      'granero' || 'barracon' || 'casita' => 1.3,
      'cueva' || 'iglu' => .8,
      _ => 0,
    };

/// Una pieza, por su nombre.
Estampa pieza(String que, bool nevado) => Estampa('pieza$que$nevado', const Rect.fromLTRB(-3.9, -3.7, 3.7, 3.9), 56, (c) => _pieza(c, que, nevado));

void _nieva(Canvas c, List<(double, double, double)> l) {
  for (final (i, (x, y, r)) in l.indexed) {
    final p = matojo(Offset(x, y), r, i + 3, n: 7, bola: .45);
    c
      ..drawPath(p.shift(const Offset(-.05, .06)), Paint()..color = const Color(0xFF9DB4CD))
      ..drawPath(p, Paint()..color = const Color(0xFFF6FAFD));
  }
}

void _escombro(Canvas c, List<(double, double)> l, bool nevado) {
  for (final (i, (x, y)) in l.indexed) {
    roca(c, Offset(x, y), .16 + .12 * azarDe(i, 4), .14 + .1 * azarDe(i, 6), i, nevado && i.isEven);
  }
}

/// Una casa sin techo: el suelo, los muros mordidos y lo que quedó dentro.
void _ruina(Canvas c, Rect r, Color suelo, int z, bool nevado, void Function() dentro, {List<(Offset, Offset)> tabiques = const []}) {
  final p = Path()..addRect(r);
  c.drawPath(canto(r.center, r.width * .62, r.height * .62, z, n: 11, raro: .12, roma: .45), Paint()..color = const Color(0x8C6E6474));
  c.drawPath(p, Paint()..color = suelo);
  // Baldosas, unas sí y otras no.
  for (var y = r.top; y < r.bottom - .1; y += .42) {
    for (var x = r.left; x < r.right - .1; x += .42) {
      final t = azarDe(x * 3 + z, y * 3);
      if (t < .25) c.drawRect(Rect.fromLTWH(x, y, .42, .42), Paint()..color = oscuro(suelo, .14));
      if (t > .93) c.drawPath(canto(Offset(x + .2, y + .2), .3, .26, (t * 999).floor(), n: 7), Paint()..color = const Color(0xFF6B5B4C));
    }
  }
  c.drawPath(Path.combine(PathOperation.difference, p, p.shift(const Offset(-.4, .4))), Paint()..color = const Color(0x3D1A1430));
  dentro();
  void muro(Offset a, Offset b, int k) {
    final d = b - a, n = (d.distance / .42).round();
    c.en(a, () {
      for (var i = 0; i < n; i++) {
        final t = azarDe(i + k * 7, z);
        if (t < .2) continue;
        final q = cuadro(d.distance / n * i, -.17, d.distance / n + .01, .34, t > .8 ? .1 : .03);
        c
          ..sombrea(q, t < .45 ? .25 : .6)
          ..bulto(q, t < .45 ? oscuro(_cemento, .16) : _cemento, tex: 'roca', fuerza: .35, grueso: .06, borde: .05);
        if (nevado && t > .5) c.drawPath(cuadro(d.distance / n * i + .03, -.12, d.distance / n - .05, .17, .07), Paint()..color = const Color(0xFFF6FAFD));
      }
    }, giro: d.direction);
  }

  for (final (k, (a, b)) in [...tabiques, (r.topLeft, r.topRight), (r.topLeft, r.bottomLeft), (r.topRight, r.bottomRight), (r.bottomLeft, Offset(r.center.dx - .5, r.bottom)), (Offset(r.center.dx + .5, r.bottom), r.bottomRight)].indexed) {
    muro(a, b, k);
  }
  // La yedra se come una esquina.
  for (var i = 0; i < 6; i++) {
    final o = r.topRight + Offset(-.25 * i * azarDe(i, z), .3 * i * azarDe(z, i));
    c.bulto(matojo(o, .24 + .12 * azarDe(i, 3), i + z, n: 7), nevado && i.isOdd ? const Color(0xFFE9F1F7) : _yedra, grueso: .04, borde: .04);
  }
}

/// Un tejado plano, con su pretil.
void _plano(Canvas c, Rect r, Color k, bool nevado, {double alto = 1.2}) {
  final p = cuadro(r.left, r.top, r.width, r.height, .08);
  c
    ..sombrea(p, alto)
    ..bulto(p, _cemento, grueso: .08, borde: .07)
    ..drawPath(cuadro(r.left + .16, r.top + .16, r.width - .32, r.height - .32, .05), Paint()..color = k)
    ..drawPath(Path.combine(PathOperation.difference, cuadro(r.left + .16, r.top + .16, r.width - .32, r.height - .32, .05), cuadro(r.left - .02, r.top + .34, r.width - .32, r.height, .05)), Paint()..color = const Color(0x331A1430))
    ..drawPath(cuadro(r.left + .16, r.top + .16, r.width - .32, r.height - .32, .05), raya(tinta.withValues(alpha: .6), .03));
}

void _chapa(Canvas c, Rect r, Color k, {double alto = .7, double paso = .2, bool tumbada = false}) {
  final p = cuadro(r.left, r.top, r.width, r.height, .04);
  c
    ..sombrea(p, alto)
    ..drawPath(p, Paint()..color = k);
  for (var u = tumbada ? r.top : r.left; u < (tumbada ? r.bottom : r.right) - .05; u += paso) {
    c
      ..drawRect(tumbada ? Rect.fromLTWH(r.left, u, r.width, paso * .42) : Rect.fromLTWH(u, r.top, paso * .42, r.height), Paint()..color = claro(k, .2))
      ..drawLine(tumbada ? Offset(r.left, u) : Offset(u, r.top), tumbada ? Offset(r.right, u) : Offset(u, r.bottom), raya(oscuro(k, .4), .025));
  }
  c.drawPath(p, raya(tinta, .065));
}

void _neumaticos(Canvas c, double x, double y, [double w = .4, double h = .18]) {
  for (final (a, b) in [(-x, -y), (x, -y), (-x, y), (x, y)]) {
    c.bulto(cuadro(a - w / 2, b - h / 2, w, h, .06), const Color(0xFF3A3846), grueso: .03, borde: .045);
  }
}

void _coche(Canvas c, double l, double a, Color k, {bool furgon = false}) {
  final p = cuadro(-l, -a, l * 2, a * 2, .22);
  _neumaticos(c, l * .62, a);
  c
    ..sombrea(p, .4)
    ..bulto(p, k, grueso: .1, borde: .065);
  const cristal = Color(0xFF3E566B);
  if (furgon) {
    c.bulto(cuadro(l * .42, -a * .8, l * .26, a * 1.6, .07), cristal, grueso: .03, borde: .045);
  } else {
    c
      ..bulto(cuadro(-l * .62, -a * .8, l * 1.12, a * 1.6, .14), cristal, grueso: .03, borde: .045)
      ..bulto(cuadro(-l * .42, -a * .78, l * .68, a * 1.56, .06), claro(k, .08), grueso: .05, borde: .045);
  }
  for (final s in const [-1.0, 1.0]) {
    c.bulto(cuadro(l - .1, s * a * .62 - .08, .12, .16, .03), const Color(0xFFFFE9A6), grueso: 0, borde: .03);
  }
}

void _pieza(Canvas c, String que, bool nevado) {
  void pon(double x, double y, void Function() f, [double giro = 0]) => c.en(Offset(x, y), f, giro: giro);
  switch (que) {
    case 'piso':
      _ruina(c, const Rect.fromLTRB(-2, -2, 2, 2), const Color(0xFFC7B79B), 3, nevado, () {
        pon(-1.4, -1.5, () => cama(c, mantas[1]));
        pon(1.2, -1.4, () => mesa(c, w: .9, h: .5));
        pon(1.3, 1.1, () => alfombra(c, .9, .7, mantas[0]));
        pon(-1.4, 1.3, () => estante(c, w: .8));
        c.bulto(cuadro(-.5, .9, .55, .95, .2), Colors.white, grueso: .05, borde: .045);
        c.drawOval(const Rect.fromLTWH(-.42, 1.05, .39, .66), Paint()..color = const Color(0xFFB9DCE8));
      }, tabiques: const [(Offset(-2, .2), Offset(-.4, .2)), (Offset(.3, -2), Offset(.3, -.6))]);
      _escombro(c, const [(2.3, 1.6), (2.5, 2.1), (1.8, 2.4), (-2.4, -1.2), (.1, 2.5)], nevado);
    case 'casa':
      _ruina(c, const Rect.fromLTRB(-1.6, -1.5, 1.6, 1.5), const Color(0xFFB98F63), 9, nevado, () {
        pon(-.95, -1, () => cama(c, mantas[3]));
        pon(.9, -.9, () => mesa(c, w: .8, h: .5, puesta: false));
        pon(.95, .8, () => silla(c, giro: 2));
      }, tabiques: const [(Offset(0, -1.5), Offset(0, -.2))]);
      // Un trozo de tejado que no se cayó.
      dosAguas(c, const Rect.fromLTRB(-1.75, .1, -.1, 1.65), const Color(0xFFA6473F), Techo.teja, nevado: nevado, alto: .7, z: 5);
      _escombro(c, const [(1.9, 1.2), (1.6, 1.8), (.2, 1.9)], nevado);
    case 'coche':
      c.en(Offset.zero, () {
        _coche(c, 1.05, .5, const Color(0xFF4B86A8));
        // Lo que cupo en la baca.
        c
          ..bulto(cuadro(-.4, -.32, .36, .6, .06), const Color(0xFFC98A34), grueso: .05, borde: .045)
          ..bulto(cuadro(0, -.3, .26, .34, .05), const Color(0xFFB8463E), grueso: .04, borde: .04)
          ..bulto(cuadro(.02, .08, .24, .22, .05), const Color(0xFF6C8F3C), grueso: .03, borde: .04);
      }, giro: -.5);
      if (nevado) _nieva(c, const [(.7, -.45, .24), (-.75, .45, .2)]);
    case 'garaje':
      _chapa(c, const Rect.fromLTRB(-1.5, -1.4, 1.5, 1.2), const Color(0xFF9A5A3E), alto: 1);
      c.bulto(cuadro(-.95, 1, 1.9, .34, .03), const Color(0xFF2B2733), grueso: 0, borde: .05);
      pon(1.1, 1.65, () => c
        ..bulto(redondo(Offset.zero, .26), const Color(0xFF3A3846), grueso: .05, borde: .05)
        ..bulto(redondo(Offset.zero, .11), const Color(0xFF8C8A98), grueso: 0, borde: .035));
      if (nevado) _nieva(c, const [(-.8, -.8, .45), (.5, -.3, .5), (-.4, .5, .32)]);
    case 'caravana':
      c.en(Offset.zero, () {
        _neumaticos(c, .0, .62, .5, .2);
        final p = cuadro(-1.25, -.6, 2.5, 1.2, .3);
        c
          ..sombrea(p, .7)
          ..bulto(p, const Color(0xFFF2EBDD), grueso: .1, borde: .065)
          ..drawRect(const Rect.fromLTWH(-1.2, .18, 2.4, .16), Paint()..color = const Color(0xFFE07B39))
          ..bulto(cuadro(-.4, -.3, .62, .42, .07), const Color(0xFF8FC4D2), grueso: .03, borde: .045)
          ..linea(1.25, 0, 1.75, 0, hierroK, .09);
      }, giro: .35);
      if (nevado) _nieva(c, const [(.6, .1, .3)]);
    case 'granero':
      dosAguas(c, const Rect.fromLTRB(-1.75, -1.8, 1.75, 1.8), const Color(0xFFB23A34), Techo.tabla, tumbada: false, nevado: nevado, alto: 1.5);
      c.bulto(cuadro(-.6, 1.75, 1.2, .3, .03), const Color(0xFFF3EBDD), grueso: 0, borde: .05);
      c
        ..linea(-.55, 1.78, .55, 2.02, const Color(0xFFB23A34), .06)
        ..linea(-.55, 2.02, .55, 1.78, const Color(0xFFB23A34), .06);
      for (final (x, y) in const [(2.05, .9), (2.15, 1.5), (-2.1, 1.4)]) {
        pon(x, y, () => c
          ..sombrea(redondo(Offset.zero, .3), .4)
          ..bulto(redondo(Offset.zero, .32), paja, grueso: .07)
          ..drawCircle(Offset.zero, .17, raya(oscuro(paja, .3), .035)));
      }
    case 'silo':
      enPunta(c, Offset.zero, 1.15, const Color(0xFFA9B4C4), nevado, 2.4, lados: 14);
      pon(.0, 1.3, () => c.bulto(cuadro(-.2, -.1, .4, .3), hierroK, grueso: .03, borde: .045));
    case 'casita':
      porFuera(Edificio.cabana, 2, nevado, 4).pon(c, Offset.zero, esc: 1.1);
      pon(-2, 1, () => bancal(c, .8, 1.3, crece: nevado ? .2 : 1));
    case 'tractor':
      c.en(Offset.zero, () {
        for (final s in const [-1.0, 1.0]) {
          c
            ..bulto(cuadro(-.85, s * .56 - .17, .95, .34, .1), const Color(0xFF3A3846), grueso: .06, borde: .055)
            ..bulto(cuadro(.62, s * .42 - .1, .46, .2, .07), const Color(0xFF3A3846), grueso: .04, borde: .05);
        }
        final p = cuadro(-.6, -.3, 1.75, .6, .12);
        c
          ..sombrea(p, .7)
          ..bulto(p, const Color(0xFF3F8F4A), grueso: .1, borde: .06)
          ..bulto(cuadro(-.62, -.36, .72, .72, .1), const Color(0xFFF0C23C), grueso: .06, borde: .055)
          ..bulto(redondo(const Offset(.75, -.1), .07), tinta, grueso: 0, borde: .03);
      }, giro: -.4);
      if (nevado) _nieva(c, const [(-.2, .1, .22)]);
    case 'pozo':
      pozo(c, nevado: nevado);
    case 'gallinas':
      dosAguas(c, const Rect.fromLTRB(-1.1, -1, .5, .3), const Color(0xFFC98A44), Techo.paja, nevado: nevado, alto: .7);
      for (var x = -1.2; x <= 1.3; x += .28) {
        poste(c, Offset(x, 1.15), .07);
      }
      for (var y = -.9; y <= 1.1; y += .28) {
        poste(c, Offset(1.3, y), .07);
      }
      c
        ..linea(-1.2, 1.15, 1.3, 1.15, maderaClara, .05)
        ..linea(1.3, -.9, 1.3, 1.15, maderaClara, .05);
      for (final (x, y) in const [(.0, .75), (.95, -.4)]) {
        c.bulto(redondo(Offset(x, y), .17, .14), paja, grueso: .03, borde: .035);
        c.punto(Offset(x, y), .06, Colors.white);
      }
    case 'hospital':
      _plano(c, const Rect.fromLTRB(-2.6, -2.2, 2.6, 1.2), const Color(0xFFDAD6DE), nevado, alto: 1.8);
      _plano(c, const Rect.fromLTRB(-1.2, .6, 1.2, 2.5), const Color(0xFFCBC6D2), nevado, alto: 1);
      c
        ..drawCircle(const Offset(-1.3, -.6), .95, Paint()..color = const Color(0xFF7C798C))
        ..drawCircle(const Offset(-1.3, -.6), .8, raya(Colors.white, .09))
        ..linea(-1.62, -1, -1.62, -.2, Colors.white, .15)
        ..linea(-.98, -1, -.98, -.2, Colors.white, .15)
        ..linea(-1.62, -.6, -.98, -.6, Colors.white, .15)
        ..bulto(cuadro(-.18, 1, .36, 1.1, .02), const Color(0xFFD23B3B), grueso: .04, borde: .04)
        ..bulto(cuadro(-.55, 1.37, 1.1, .36, .02), const Color(0xFFD23B3B), grueso: .04, borde: .04);
      for (final (x, y) in const [(.9, -1.5), (1.8, -1.4), (1.7, .3)]) {
        c
          ..sombrea(cuadro(x - .28, y - .28, .56, .56), .4)
          ..bulto(cuadro(x - .28, y - .28, .56, .56), const Color(0xFF9FA5B8), grueso: .05, borde: .05)
          ..drawCircle(Offset(x, y), .17, raya(const Color(0xFF5E6478), .04));
      }
      // La esquina que se hundió.
      c.drawPath(canto(const Offset(2.2, -.5), .75, .6, 4, n: 9), Paint()..color = const Color(0xFF3A3444));
      _escombro(c, const [(1.9, -.7), (2.3, -.3), (2.5, -.8), (2, -.2), (2.9, .3)], nevado);
      if (nevado) _nieva(c, const [(.4, -.4, .5), (-2.1, .8, .32), (-.7, -1.8, .3)]);
    case 'farmacia':
      _plano(c, const Rect.fromLTRB(-1.5, -1.3, 1.5, 1.2), const Color(0xFFEDE9E0), nevado);
      c
        ..bulto(cuadro(-.17, -.75, .34, 1.1, .02), const Color(0xFF3FA05A), grueso: .04, borde: .04)
        ..bulto(cuadro(-.55, -.37, 1.1, .34, .02), const Color(0xFF3FA05A), grueso: .04, borde: .04);
      pon(0, 1.35, () => _toldo(c, 2.4, const Color(0xFF3FA05A)));
      if (nevado) _nieva(c, const [(-1, -.8, .34), (.95, .4, .28)]);
    case 'tiendita':
      _plano(c, const Rect.fromLTRB(-1.5, -1.3, 1.5, 1.1), const Color(0xFFC9A07A), nevado);
      pon(0, 1.3, () => _toldo(c, 2.7, const Color(0xFFD23B3B)));
      pon(-1.2, 1.95, () => caja(c, l: .46, abierta: true, dentro: const Color(0xFFE0A33C)));
      pon(-.6, 2, () => caja(c, l: .46, abierta: true, dentro: const Color(0xFF7FA23F)));
      if (nevado) _nieva(c, const [(-.6, -.5, .5), (.8, -.1, .34)]);
    case 'ambulancia':
      c.en(Offset.zero, () {
        _coche(c, 1.3, .6, const Color(0xFFF4F1EA), furgon: true);
        c
          ..drawRect(const Rect.fromLTWH(-1.2, -.5, 1.6, .13), Paint()..color = const Color(0xFFD23B3B))
          ..drawRect(const Rect.fromLTWH(-1.2, .37, 1.6, .13), Paint()..color = const Color(0xFFD23B3B))
          ..linea(-.42, -.25, -.42, .25, const Color(0xFFD23B3B), .15)
          ..linea(-.67, 0, -.17, 0, const Color(0xFFD23B3B), .15)
          ..bulto(cuadro(.2, -.3, .16, .28, .04), const Color(0xFF4B86D8), grueso: .02, borde: .035)
          ..bulto(cuadro(.2, .02, .16, .28, .04), const Color(0xFFD23B3B), grueso: .02, borde: .035);
      }, giro: .3);
      if (nevado) _nieva(c, const [(-.9, -.6, .26)]);
    case 'contenedor':
      c.en(const Offset(-.1, -.4), () => _chapa(c, const Rect.fromLTRB(-1.3, -.55, 1.3, .55), const Color(0xFF3F7F9C), alto: .9), giro: -.06);
      c.en(const Offset(.3, .85), () => _chapa(c, const Rect.fromLTRB(-1.2, -.5, 1.2, .5), const Color(0xFFC9682F), alto: .7), giro: .1);
      if (nevado) _nieva(c, const [(-.7, -.4, .34), (.8, .9, .3)]);
    case 'tiendas':
      porFuera(Edificio.tienda, 1, nevado, 1).pon(c, const Offset(-.75, -.6), esc: .82, giro: -.15);
      porFuera(Edificio.tienda, 1, nevado, 2).pon(c, const Offset(.9, .5), esc: .82, giro: .35);
      pon(-.5, 1, () => fogon(c, r: .34, nevado: nevado));
    case 'biblioteca':
      _plano(c, const Rect.fromLTRB(-2.4, -2, 2.4, 1.3), const Color(0xFFD8CBB2), nevado, alto: 1.8);
      enPunta(c, const Offset(0, -.45), 1.15, const Color(0xFF4F9183), nevado, .8, lados: 12);
      for (var x = -1.8; x <= 1.9; x += .6) {
        c
          ..sombrea(redondo(Offset(x, 1.65), .16), .7)
          ..bulto(redondo(Offset(x, 1.65), .17), const Color(0xFFEFE8DA), grueso: .04, borde: .045);
      }
      for (var k = 0; k < 3; k++) {
        c.drawRect(Rect.fromLTWH(-1.5 - k * .1, 1.95 + k * .16, 3 + k * .2, .16), Paint()..color = k.isEven ? const Color(0xFFC9C3B4) : const Color(0xFFE2DCCC));
      }
      c.drawPath(cuadro(-1.7, 1.95, 3.4, .48, .02), raya(tinta, .05));
      if (nevado) _nieva(c, const [(-1.8, -1.4, .4), (1.8, .7, .36)]);
    case 'quiosco':
      enPunta(c, Offset.zero, .95, const Color(0xFF3F8A62), nevado, .9, lados: 8);
      for (final (i, x) in const [-.6, -.2, .2, .6].indexed) {
        c.bulto(cuadro(x - .15, 1, .3, .24, .02), mantas[i], grueso: .02, borde: .035);
      }
    case 'autobus':
      c.en(Offset.zero, () {
        _neumaticos(c, 1.05, .62);
        final p = cuadro(-1.75, -.6, 3.5, 1.2, .16);
        c
          ..sombrea(p, .7)
          ..bulto(p, const Color(0xFFEFB42F), grueso: .11, borde: .065)
          ..bulto(cuadro(1.32, -.48, .24, .96, .06), const Color(0xFF3E566B), grueso: .03, borde: .045)
          ..linea(-1.6, -.42, 1.2, -.42, tinta, .05)
          ..linea(-1.6, .42, 1.2, .42, tinta, .05);
        for (final x in const [-1.1, -.1, .8]) {
          c.bulto(cuadro(x - .2, -.2, .4, .4, .05), claro(const Color(0xFFEFB42F), .2), grueso: .04, borde: .045);
        }
      }, giro: -.18);
      for (final (i, (x, y)) in const [(-1.2, 1.05), (-.8, 1.2), (-.35, 1.05)].indexed) {
        pon(x, y, () => c.bulto(cuadro(-.13, -.1, .26, .2, .02), mantas[i + 1], grueso: .02, borde: .035), i * .5);
      }
      if (nevado) _nieva(c, const [(-.6, -.1, .36), (.5, .05, .28)]);
    case 'estatua':
      c
        ..sombrea(redondo(Offset.zero, .85), .3)
        ..bulto(redondo(Offset.zero, .92), const Color(0xFFBDB8C6), tex: 'roca', grueso: .1, borde: .06)
        ..bulto(redondo(Offset.zero, .6), const Color(0xFFD4CFDC), grueso: .08, borde: .05);
      c
        ..bulto(redondo(const Offset(0, .04), .36, .26), const Color(0xFF6FA08C), grueso: .06, borde: .05)
        ..bulto(cuadro(-.24, .16, .48, .28, .03), const Color(0xFF8DBBA8), grueso: .03, borde: .045)
        ..linea(0, .18, 0, .42, tinta, .03)
        ..bulto(redondo(const Offset(0, -.08), .2), const Color(0xFF7FB09C), grueso: .06, borde: .05);
      if (nevado) _nieva(c, const [(0, -.16, .15)]);
    case 'barracon':
      dosAguas(c, const Rect.fromLTRB(-1.9, -1.4, 1.9, 1.3), const Color(0xFF6B7345), Techo.tabla, nevado: nevado, alto: 1.2);
      c.bulto(cuadro(-.4, 1.25, .8, .26, .03), const Color(0xFF3A3846), grueso: 0, borde: .05);
      for (final x in const [-1.4, 1.35]) {
        pon(x, 1.65, () => saco(c, k: const Color(0xFF9A9268)));
      }
    case 'torreta':
      porFuera(Edificio.torre, 1, nevado, 0).pon(c, Offset.zero, esc: 1.05);
    case 'camion':
      c.en(Offset.zero, () {
        _neumaticos(c, 1, .62);
        c
          ..sombrea(cuadro(-1.5, -.6, 3, 1.2), .8)
          ..bulto(cuadro(.65, -.52, .9, 1.04, .14), const Color(0xFF6B7345), grueso: .09, borde: .06)
          ..bulto(cuadro(1.05, -.42, .2, .84, .05), const Color(0xFF3E566B), grueso: .03, borde: .04)
          ..bulto(cuadro(-1.5, -.62, 2.1, 1.24, .1), const Color(0xFF8A8A5C), grueso: .12, borde: .065);
        for (final x in const [-1.05, -.5, .05]) {
          c.linea(x, -.58, x, .58, const Color(0xFF6B6B45), .05);
        }
        c.bulto(Path()..addPolygon([for (var i = 0; i < 10; i++) const Offset(-.75, 0) + Offset.fromDirection(-pi / 2 + i * pi / 5, i.isEven ? .28 : .12)], true), const Color(0xFFF3EBDD), grueso: 0, borde: .035);
      }, giro: .25);
      if (nevado) _nieva(c, const [(-1, .1, .26)]);
    case 'iglu':
      c
        ..sombrea(redondo(Offset.zero, 1.3), .7)
        ..bulto(cuadro(-.45, .8, .9, 1.05, .25), const Color(0xFFDFECF5), grueso: .1, borde: .06)
        ..bulto(cuadro(-.26, 1.55, .52, .28, .1), const Color(0xFF33405A), grueso: 0, borde: .05)
        ..bulto(redondo(Offset.zero, 1.35), const Color(0xFFEFF7FC), grueso: .2, borde: .07);
      for (final r in const [.45, .88]) {
        c.drawCircle(const Offset(.08, -.1), r, raya(const Color(0xFF9DB9D0), .04));
      }
      for (var k = 0; k < 9; k++) {
        final g = k * 2 * pi / 9;
        c.drawLine(const Offset(.08, -.1) + Offset.fromDirection(g, .88), Offset.fromDirection(g, 1.32), raya(const Color(0xFF9DB9D0), .04));
        if (k < 5) c.drawLine(const Offset(.08, -.1) + Offset.fromDirection(g * 1.8 + .3, .45), const Offset(.08, -.1) + Offset.fromDirection(g * 1.8 + .3, .88), raya(const Color(0xFF9DB9D0), .04));
      }
    case 'focas':
      _escombro(c, const [(-1.3, -.8), (1.2, -1), (1.4, .8), (-1.2, 1), (0, -1.3)], nevado);
      for (final (i, (x, y, g)) in const [(-.5, -.3, .4), (.6, .2, 2.6), (-.1, .9, -.3)].indexed) {
        pon(x, y, () {
          final k = [const Color(0xFF7F8AA0), const Color(0xFF6A7288), const Color(0xFFB7BECC)][i], p = blanda(const [Offset(-.85, 0), Offset(-.4, -.24), Offset(.2, -.34), Offset(.62, -.18), Offset(.7, 0), Offset(.62, .18), Offset(.2, .34), Offset(-.4, .24)]);
          for (final s in const [-1.0, 1.0]) {
            c
              ..bulto(redondo(Offset(.1, s * .36), .16, .1), oscuro(k, .15), grueso: .02, borde: .04)
              ..bulto(redondo(Offset(-.78, s * .12), .16, .08), oscuro(k, .15), grueso: .02, borde: .04);
          }
          c
            ..sombrea(p, .2)
            ..bulto(p, k, grueso: .09, borde: .055)
            ..punto(const Offset(.6, 0), .045, tinta);
          for (final s in const [-1.0, 1.0]) {
            c.punto(Offset(.42, s * .12), .035, tinta);
          }
        }, g);
      }
    case 'cueva':
      for (var k = 0; k < 11; k++) {
        final g = k * 2 * pi / 11, r = 1.45 + .3 * azarDe(k, 3);
        if ((g - pi / 2).abs() < .45) continue;
        roca(c, Offset(cos(g) * r, sin(g) * r * .9), .62 + .25 * azarDe(k, 5), .55 + .2 * azarDe(k, 8), k, nevado);
      }
      for (var k = 0; k < 6; k++) {
        final g = k * pi / 3 + .4;
        roca(c, Offset(cos(g) * .8, sin(g) * .7 - .2), .55, .5, k + 20, nevado);
      }
      c
        ..bulto(canto(const Offset(0, .75), .72, .62, 6, n: 9, raro: .1, roma: .45), const Color(0xFF1C1826), grueso: 0, borde: .08)
        ..punto(const Offset(-.16, .7), .05, const Color(0xFFFFE04A))
        ..punto(const Offset(.1, .7), .05, const Color(0xFFFFE04A));
    case 'varada':
      c.en(Offset.zero, () => barca(c, k: const Color(0xFF4F8296), esc: 1.35), giro: .5);
      c.drawPath(canto(const Offset(.35, .3), .3, .22, 5, n: 7), Paint()..color = const Color(0xFF2B2430));
      for (final (x, y, g) in const [(1.1, 1.0, .8), (-1.2, .9, -.4)]) {
        pon(x, y, () => tablas(c, const Rect.fromLTWH(-.4, -.09, .8, .18), maderaVieja, ancho: .18), g);
      }
      if (nevado) _nieva(c, const [(-.7, -.5, .3)]);
    case 'secadero':
      for (final y in const [-.75, 0.0, .75]) {
        poste(c, Offset(-1.1, y), .11, nevado: nevado);
        poste(c, Offset(1.1, y), .11, nevado: nevado, z: 1);
        c.linea(-1.1, y, 1.1, y, const Color(0xFFEFE7D3), .04);
        for (var k = 0; k < 5; k++) {
          c.bulto(redondo(Offset(-.8 + k * .4, y + .2), .08, .2), k.isEven ? const Color(0xFF8FB9CC) : const Color(0xFFD99A6C), grueso: .03, borde: .035);
        }
      }
    case 'faro':
      c
        ..sombrea(redondo(Offset.zero, 1.3), 3)
        ..bulto(redondo(Offset.zero, 1.45), const Color(0xFFBDB8C6), tex: 'roca', grueso: .12, borde: .07);
      for (final (r, k) in const [(1.18, Color(0xFFD23B3B)), (.95, Color(0xFFF4F0E6)), (.74, Color(0xFFD23B3B))]) {
        c.bulto(redondo(Offset.zero, r), k, grueso: .07, borde: .05);
      }
      c
        ..bulto(redondo(Offset.zero, .5), const Color(0xFFFFE58A), grueso: .06, borde: .06)
        ..bulto(redondo(Offset.zero, .22), const Color(0xFF6E3036), grueso: .04, borde: .045);
      for (var k = 0; k < 8; k++) {
        c.drawLine(Offset.fromDirection(k * pi / 4, .22), Offset.fromDirection(k * pi / 4, .5), raya(tinta, .035));
      }
      pon(0, 1.6, () => tablas(c, const Rect.fromLTWH(-.3, -.15, .6, .4), maderaVieja, ancho: .14));
    case 'plaza_democracia':
      // Un corro de bancos y la urna en medio.
      for (var k = 0; k < 7; k++) {
        final g = k * 2 * pi / 7 + .3;
        c.en(Offset.fromDirection(g, 1.7), () {
          c.sombrea(cuadro(-.15, -.45, .3, .9), .25);
          tablas(c, const Rect.fromLTWH(-.15, -.45, .3, .9), maderaClara, tumbadas: false, ancho: .15);
        }, giro: g);
      }
      c
        ..sombrea(cuadro(-.35, -.28, .7, .56), .5)
        ..bulto(cuadro(-.35, -.28, .7, .56), const Color(0xFF3E74A8), grueso: .06, borde: .055)
        ..linea(-.17, 0, .17, 0, tinta, .06)
        ..bulto(cuadro(-.09, -.16, .18, .16, .01), Colors.white, grueso: 0, borde: .025);
    case 'plaza_dictadura':
      // Quien manda, a caballo, en bronce y encima de todo el mundo.
      c
        ..sombrea(cuadro(-1.25, -1.05, 2.5, 2.1), .4)
        ..bulto(cuadro(-1.25, -1.05, 2.5, 2.1), const Color(0xFFB4AFBE), tex: 'roca', grueso: .1, borde: .065)
        ..sombrea(cuadro(-.95, -.7, 1.9, 1.4), .8)
        ..bulto(cuadro(-.95, -.7, 1.9, 1.4), const Color(0xFFD4CFDC), grueso: .09, borde: .055);
      const bronce = Color(0xFFC18B3C);
      for (final (x, y) in const [(.45, .26), (.3, -.26), (-.45, .26), (-.5, -.26)]) {
        c.bulto(redondo(Offset(x, y), .16, .08), oscuro(bronce, .2), grueso: .02, borde: .04);
      }
      c
        ..bulto(redondo(Offset.zero, .62, .28), bronce, grueso: .07, borde: .055)
        ..bulto(canto(const Offset(.68, 0), .26, .15, 4, n: 7, raro: .1, roma: .5), bronce, grueso: .05, borde: .05)
        ..linea(.1, -.1, .5, -.5, tinta, .17)
        ..linea(.1, -.1, .5, -.5, claro(bronce, .15), .1)
        ..bulto(redondo(const Offset(-.05, 0), .2, .3), claro(bronce, .12), grueso: .05, borde: .05)
        ..bulto(redondo(const Offset(0, -.02), .17), claro(bronce, .28), grueso: .05, borde: .05);
      if (nevado) _nieva(c, const [(.02, -.04, .13)]);
    case 'plaza_comunismo':
      // Una olla en la que cabría un caballo.
      c
        ..drawCircle(Offset.zero, 1.5, Paint()..color = const Color(0x552B2430))
        ..sombrea(redondo(Offset.zero, 1.1), .9)
        ..bulto(redondo(Offset.zero, 1.15), const Color(0xFF4B4F60), grueso: .14, borde: .07)
        ..bulto(redondo(Offset.zero, .88), const Color(0xFFC9782F), grueso: .08, borde: .055);
      for (final (i, (x, y)) in const [(-.35, -.2), (.3, .25), (.1, -.45), (-.2, .4), (.5, -.15)].indexed) {
        c.bulto(redondo(Offset(x, y), .12), const [Color(0xFFE0603A), Color(0xFF86BA3E), Color(0xFFF1D27A)][i % 3], grueso: .03, borde: .03);
      }
      c
        ..linea(.2, 0, 1.45, -.75, tinta, .17)
        ..linea(.2, 0, 1.45, -.75, maderaClara, .1);
      for (final (i, (x, y)) in const [(-1.5, .8), (-1.1, 1.35), (1.3, 1.1), (1.65, .4), (-1.7, -.3)].indexed) {
        c.bulto(redondo(Offset(x, y), .16), const Color(0xFFE9E3D6), grueso: .03, borde: .04);
        c.punto(Offset(x, y), .09, i.isEven ? const Color(0xFFC9782F) : const Color(0xFFD9D2C0));
      }
    case 'arcos':
      for (final x in const [-1.1, 0.0, 1.1]) {
        pon(x, -.6, () => diana(c));
      }
      pon(-.6, .8, () => barril(c, r: .22));
      pon(.7, .8, () => lenos(c, filas: 2, largo: .7));
    case 'casa0':
      porFuera(Edificio.tienda, 1, nevado, 0).pon(c, Offset.zero);
    case 'casa1' || 'casa2':
      porFuera(Edificio.cabana, que == 'casa1' ? 1 : 2, nevado, que == 'casa1' ? 1 : 5).pon(c, Offset.zero);
    case 'almacen':
      porFuera(Edificio.almacen, 2, nevado).pon(c, Offset.zero);
    default:
      // Un puesto de mercado, con lo que venden.
      final k = switch (que) { 'puesto_comida' => const Color(0xFFD97F3A), 'puesto_madera' => const Color(0xFFA9703F), 'puesto_medicina' => const Color(0xFF58B07C), _ => const Color(0xFF6E7F9E) };
      pon(0, -.3, () => puesto(c, k, nevado: nevado));
      for (var i = 0; i < 3; i++) {
        pon(-.6 + i * .6, .65, () => caja(c, l: .46, abierta: true, dentro: k));
      }
  }
}

void _toldo(Canvas c, double w, Color k) {
  final p = cuadro(-w / 2, -.3, w, .6, .04), n = (w / .34).round();
  c
    ..sombrea(p, .4)
    ..drawPath(p, Paint()..color = const Color(0xFFF7F1E4));
  for (var i = 0; i < n; i += 2) {
    c.drawRect(Rect.fromLTWH(-w / 2 + i * w / n, -.3, w / n, .6), Paint()..color = k);
  }
  c.drawPath(p, raya(tinta, .055));
}
