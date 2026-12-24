/// Los edificios de Empalizada vistos desde arriba: el tejado y, de cerca, lo que hay dentro. También el muro, las obras y las máquinas.
///
/// De lejos cada edificio se conoce por su tejado: color, forma y un signo. Un edificio nuevo es un caso en `_tejado` y otro en `_dentro`.
/// Las camas y los puestos de trabajo están donde dicen las reglas (`catres`, `_tajo`): por dentro, el sur es la puerta.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'aldea_bosque.dart';
import 'aldea_pincel.dart';
import 'aldea_reglas.dart';
import 'aldea_trastos.dart';

/// Medio ancho y medio alto de cada edificio, con su nivel.
(double, double) planta(Edificio e, int nivel) => switch (e) {
      Edificio.hoguera => (.8, .8),
      Edificio.tienda => (1.15, 1.05),
      Edificio.torre => const [(1.0, 1.0), (1.0, 1.0), (1.15, 1.15), (1.3, 1.3)][nivel],
      Edificio.huerto => (1.5, 1.35),
      _ => const [(1.35, 1.35), (1.4, 1.4), (1.5, 1.48), (1.62, 1.55)][nivel],
    };

const _marco = Rect.fromLTRB(-2.5, -2.5, 2.5, 2.5);
const _tejas = [Color(0xFFB4513C), Color(0xFFC66B3B), Color(0xFFA6473F)];

/// Los nombres de sus piezas en `assets/valle`. Donde hay otra parcela pegada, la versión sin cuartos de fuera.
String casa(Edificio e, int nivel, int parcela) {
  final n = max(1, nivel), z = n > 1 && _estrecha(parcela) ? 'z' : '';
  return switch (e) {
    Edificio.hoguera => 'hoguera1',
    Edificio.tienda => 'tienda${parcela % 4}',
    Edificio.cabana => 'cabana$n${parcela % 3}$z',
    Edificio.torre => 'torre$n',
    Edificio.calabozo => 'calabozo1',
    _ => '${e.name}$n$z',
  };
}

/// ¿Hay otra parcela tan cerca, al norte o al este, que no caben los cuartos nuevos?
bool _estrecha(int k) {
  final p = parcelas[k];
  return parcelas.any((q) => (q.y - p.y).abs() < 2.9 && q.x - p.x > .5 && q.x - p.x < 3.95 || (q.x - p.x).abs() < 3.1 && p.y - q.y > .5 && p.y - q.y < 4.1);
}

/// Una obra, por fases.
String obraDe(double avance) => 'obra${(avance * 4).floor().clamp(0, 3)}';

/// El edificio por fuera. `z` hace que dos cabañas no salgan iguales.
Estampa porFuera(Edificio e, int nivel, bool nevado, [int z = 0]) => Estampa('fuera${e.name}$nivel$nevado${z % 6}', _marco, 80, (c) => _tejado(c, e, nivel, nevado, z % 6));

/// El edificio sin tejado. `verde`, si lo del huerto ha crecido.
Estampa porDentro(Edificio e, int nivel, [int z = 0]) => Estampa('dentro${e.name}$nivel${z % 6}', _marco, 96, (c) => _dentro(c, e, nivel, z % 6));

// ---------------------------------------------------------------- Tejados

enum Techo { teja, tabla, paja, pizarra, lona }

/// Un tejado a dos aguas. La cumbrera va a lo ancho o a lo alto; la cara que mira al norte o al este va al sol.
void dosAguas(Canvas c, Rect r, Color k, Techo m, {bool tumbada = true, bool nevado = false, double alto = 1, int z = 0}) {
  final p = Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(.07)));
  c
    ..sombrea(p, alto)
    ..drawPath(p, Paint()..color = k)
    ..save()
    ..clipPath(p);
  final sol = claro(k, .13), umbria = oscuro(k, .27);
  final a = tumbada ? Rect.fromLTRB(r.left, r.top, r.right, r.center.dy) : Rect.fromLTRB(r.center.dx, r.top, r.right, r.bottom);
  final b = tumbada ? Rect.fromLTRB(r.left, r.center.dy, r.right, r.bottom) : Rect.fromLTRB(r.left, r.top, r.center.dx, r.bottom);
  for (final (cara, color) in [(a, sol), (b, umbria)]) {
    c.drawRect(cara, Paint()..color = color);
    final hilada = switch (m) { Techo.teja => .17, Techo.pizarra => .2, Techo.tabla => .26, _ => .2 };
    final fondo = tumbada ? cara.height : cara.width, largo = tumbada ? cara.width : cara.height;
    // Las filas van de la cumbrera al alero, y cada una pisa a la siguiente.
    for (var i = 0; i * hilada < fondo; i++) {
      final q = i * hilada;
      double en(double d) => tumbada ? (cara == a ? r.center.dy - d : r.center.dy + d) : (cara == a ? r.center.dx + d : r.center.dx - d);
      final x0 = en(q), x1 = en(q + hilada);
      if (m == Techo.paja) {
        for (var j = 0.0; j < largo; j += .09) {
          final u = (tumbada ? r.left : r.top) + j + azarDe(i, j * 9) * .06, t = azarDe(j * 11, i + z), col = t < .4 ? oscuro(color, .16) : claro(color, .18 * t);
          c.drawLine(tumbada ? Offset(u, x0) : Offset(x0, u), tumbada ? Offset(u + .03, x1 + (x1 - x0) * .4) : Offset(x1 + (x1 - x0) * .4, u + .03), raya(col, .04));
        }
        continue;
      }
      final ancho = switch (m) { Techo.teja => .2, Techo.pizarra => .3, _ => .9 };
      for (var j = -(i.isOdd ? ancho / 2 : 0.0); j < largo; j += ancho) {
        final t = azarDe(i * 3 + z, (j * 20).round()), u = (tumbada ? r.left : r.top) + j;
        final q = tumbada ? Rect.fromLTRB(u, min(x0, x1), u + ancho, max(x0, x1)) : Rect.fromLTRB(min(x0, x1), u, max(x0, x1), u + ancho);
        if (t < .28) c.drawRect(q, Paint()..color = oscuro(color, .13));
        if (t > .8) c.drawRect(q, Paint()..color = claro(color, .14));
        if (m == Techo.teja) {
          c.drawArc(tumbada ? Rect.fromLTWH(u, x1 - .06, ancho, .12) : Rect.fromLTWH(x1 - .06, u, .12, ancho), tumbada ? (cara == a ? pi : 0) : (cara == a ? -pi / 2 : pi / 2), pi, false, raya(oscuro(color, .42), .024));
        } else {
          c.drawLine(tumbada ? Offset(u, x0) : Offset(x0, u), tumbada ? Offset(u, x1) : Offset(x1, u), raya(oscuro(color, .45), .022));
        }
      }
      if (m != Techo.teja) c.drawLine(tumbada ? Offset(r.left, x1) : Offset(x1, r.top), tumbada ? Offset(r.right, x1) : Offset(x1, r.bottom), raya(oscuro(color, .5), .026));
    }
  }
  if (nevado) {
    // La nieve resbala: tapa la cumbrera y deja ver los aleros a trozos.
    for (final (cara, luz) in [(a, true), (b, false)]) {
      final l = <Offset>[], n = 9;
      for (var i = 0; i <= n; i++) {
        final u = (tumbada ? r.left - .1 : r.top - .1) + (tumbada ? r.width + .2 : r.height + .2) * i / n, d = (tumbada ? cara.height : cara.width) * (.52 + .44 * azarDe(i + z, luz ? 3 : 8));
        l.add(tumbada ? Offset(u, r.center.dy + (luz ? -d : d)) : Offset(r.center.dx + (luz ? d : -d), u));
      }
      final q = Path()..moveTo(tumbada ? r.left - .1 : r.center.dx, tumbada ? r.center.dy : r.top - .1);
      q.lineTo(l.first.dx, l.first.dy);
      for (var i = 0; i < l.length - 1; i++) {
        final m = (l[i] + l[i + 1]) / 2;
        q.quadraticBezierTo(l[i].dx, l[i].dy, m.dx, m.dy);
      }
      q
        ..lineTo(l.last.dx, l.last.dy)
        ..lineTo(tumbada ? r.right + .1 : r.center.dx, tumbada ? r.center.dy : r.bottom + .1)
        ..close();
      c
        ..drawPath(q.shift(const Offset(-.05, .06)), Paint()..color = const Color(0x55203050))
        ..drawPath(q, Paint()..color = luz ? const Color(0xFFF8FBFE) : const Color(0xFFCFDDEB))
        ..drawPath(q, raya(const Color(0xFF9DB4CD), .025));
    }
  }
  c.restore();
  // Cumbrera y borde.
  final v0 = tumbada ? Offset(r.left, r.center.dy) : Offset(r.center.dx, r.top), v1 = tumbada ? Offset(r.right, r.center.dy) : Offset(r.center.dx, r.bottom);
  c
    ..drawLine(v0, v1, raya(tinta, nevado ? .05 : .15))
    ..drawLine(v0, v1, raya(nevado ? Colors.white : claro(k, .28), nevado ? .03 : .09))
    ..drawPath(p, raya(tinta, .07));
}

void tiro(Canvas c, Offset o, bool nevado, {double l = .34}) {
  final p = cuadro(o.dx - l / 2, o.dy - l / 2, l, l, .04);
  c
    ..sombrea(p, .55)
    ..bulto(p, const Color(0xFF8D889B), tex: 'roca', grueso: .06, borde: .045)
    ..bulto(cuadro(o.dx - l * .26, o.dy - l * .26, l * .52, l * .52, .03), const Color(0xFF2B2733), grueso: 0, borde: .025);
  if (nevado) c.drawPath(cuadro(o.dx - l / 2 + .02, o.dy - l / 2 + .02, l * .9, .07, .03), Paint()..color = Colors.white);
}

/// Dónde sale el humo de un edificio, respecto a su centro.
Offset? tiroDe(Edificio e, int nivel) => switch (e) {
      Edificio.cabana => const Offset(0, -1.2),
      Edificio.taller => const Offset(-.78, -1.2),
      _ => null,
    };

void _entrada(Canvas c, double y, {Color k = maderaVieja}) {
  c.sombrea(cuadro(-.36, y - .1, .72, .42), .2);
  tablas(c, Rect.fromLTWH(-.36, y - .1, .72, .42), k, ancho: .14);
}

void _tejado(Canvas c, Edificio e, int nivel, bool nevado, int z) {
  final (a, b) = planta(e, nivel);
  final r = Rect.fromLTRB(-a - .1, -b - .1, a + .1, b + .1);
  switch (e) {
    case Edificio.hoguera:
      fogon(c, nevado: nevado);
    case Edificio.tienda:
      final k = [lona, const Color(0xFFC9BE9F), const Color(0xFFBFC3B4)][z % 3], p = esquinas([Offset(-a, -b * .8), Offset(-a * .5, -b), Offset(a * .5, -b), Offset(a, -b * .8), Offset(a, b * .8), Offset(a * .5, b), Offset(-a * .5, b), Offset(-a, b * .8)], .1);
      for (final (x, y) in const [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)]) {
        c.linea(x * a * .8, y * b * .8, x * (a + .35), y * (b + .3), const Color(0xFFE9DFC6), .03);
        c.punto(Offset(x * (a + .35), y * (b + .3)), .05, maderaVieja);
      }
      c
        ..sombrea(p, .8)
        ..bulto(p, k, grueso: .1, borde: .06);
      // Los pliegues bajan de la cumbrera.
      for (final (i, x) in const [-.9, -.55, -.2, .2, .55, .9].indexed) {
        c.linea(x * a * .8, 0, x * a, -b * .92, oscuro(k, .2), .025);
        c.linea(x * a * .8, 0, x * a, b * .92, oscuro(k, .3), .025);
        if (i == z) c.bulto(cuadro(x * a * .7 - .12, b * .3, .26, .24, .03), mantas[z], grueso: .02, borde: .025);
      }
      c.drawPath(
          Path()
            ..moveTo(-a, 0)
            ..lineTo(a, 0)
            ..lineTo(a, b)
            ..lineTo(-a, b)
            ..close(),
          Paint()..color = const Color(0x24201C40));
      tronco(c, Offset(-a - .12, 0), Offset(a + .12, 0), .05);
      if (nevado) {
        for (final (x, y) in [(-.45, -.35), (.4, -.45), (.05, .3)]) {
          final q = matojo(Offset(x, y), .34, z + (x * 9).round(), n: 6);
          c
            ..drawPath(q.shift(const Offset(-.03, .04)), Paint()..color = const Color(0xFFA9BED3))
            ..drawPath(q, Paint()..color = const Color(0xFFF6FAFD));
        }
      }
    case Edificio.cabana:
      final k = _tejas[z % 3], tumbada = z % 2 == 0;
      _entrada(c, b);
      if (nivel == 3) dosAguas(c, Rect.fromLTRB(-a - .1, -b * .35, a + .1, b * .75), claro(k, .06), Techo.teja, nevado: nevado, alto: 1.1, z: z + 3);
      if (nivel >= 2) {
        dosAguas(c, r, k, Techo.teja, tumbada: tumbada, nevado: nevado, alto: .7 + nivel * .4, z: z);
        dosAguas(c, tumbada ? Rect.fromLTRB(-.6, -b * .1, .6, b + .24) : Rect.fromLTRB(-a * .1, -.62, a + .24, .62), claro(k, .05), Techo.teja, tumbada: !tumbada, nevado: nevado, alto: .3, z: z + 1);
      } else {
        dosAguas(c, r, k, Techo.teja, tumbada: tumbada, nevado: nevado, alto: 1, z: z);
      }
      tiro(c, tiroDe(e, nivel)!, nevado);
    case Edificio.almacen:
      _entrada(c, b);
      if (nivel == 3) {
        dosAguas(c, r, const Color(0xFF8C6A48), Techo.tabla, tumbada: false, nevado: nevado, alto: 1.4);
        for (final x in [-.85, .85]) {
          enPunta(c, Offset(x, -.5), .8, const Color(0xFF7F8AA0), nevado, 1.8);
        }
      } else {
        dosAguas(c, r, nivel == 1 ? const Color(0xFFD9AE58) : const Color(0xFFA9824F), nivel == 1 ? Techo.paja : Techo.tabla, tumbada: false, nevado: nevado, alto: 1.1);
        // El ventanuco por donde se sube el grano.
        c.en(const Offset(.7, .2), () {
          c.sombrea(cuadro(-.24, -.28, .48, .56), .3);
          tablas(c, const Rect.fromLTWH(-.24, -.28, .48, .56), maderaVieja, ancho: .16);
          c.linea(-.18, -.22, .18, .22, maderaClara, .05);
        });
      }
      for (final (x, y) in [(-a - .3, b * .5), (-a - .28, b * .05)]) {
        c.en(Offset(x, y), () => saco(c, z: (y * 9).round()));
      }
      c.en(Offset(a + .34, b * .55), () => barril(c, r: .25));
    case Edificio.taller:
      _entrada(c, b);
      dosAguas(c, r, const Color(0xFF5E6C86), Techo.pizarra, nevado: nevado, alto: 1.1);
      if (nivel >= 2) dosAguas(c, Rect.fromLTRB(-a * .15, -b - .1, a * .75, b * .2), const Color(0xFF6E7E9A), Techo.pizarra, tumbada: false, nevado: nevado, alto: .5, z: 2);
      tiro(c, tiroDe(e, nivel)!, nevado, l: .5);
      if (nivel == 3) tiro(c, const Offset(-.2, -.95), nevado, l: .42);
      rueda(c, Offset(a * .5, b * .55), .42, const Color(0xFFE0A33C));
    case Edificio.enfermeria:
      _entrada(c, b);
      dosAguas(c, r, const Color(0xFFE9E4DA), Techo.tabla, nevado: false, alto: 1, tumbada: false);
      if (nivel >= 2) dosAguas(c, Rect.fromLTRB(-a - .2, -b * .55, a + .2, b * .3), const Color(0xFFF3EFE6), Techo.tabla, nevado: false, alto: .4, z: 3);
      if (tiroDe(e, nivel) case final o?) tiro(c, o, nevado);
      final cruz = Path()
        ..addRect(const Rect.fromLTWH(-.17, -.58, .34, 1.16))
        ..addRect(const Rect.fromLTWH(-.58, -.17, 1.16, .34)), k = Path.combine(PathOperation.union, Path()..addRect(const Rect.fromLTWH(-.17, -.58, .34, 1.16)), cruz);
      c
        ..drawCircle(Offset.zero, .74, Paint()..color = const Color(0xFFFDFBF6))
        ..drawCircle(Offset.zero, .74, raya(tinta, .045))
        ..bulto(k, const Color(0xFFD03A3A), grueso: .05, borde: .035);
      if (nevado) copos(c, r, z);
    case Edificio.escuela:
      _entrada(c, b);
      dosAguas(c, r, const Color(0xFF3F8A72), Techo.teja, nevado: nevado, alto: 1.1, z: 1);
      if (nivel >= 2) dosAguas(c, Rect.fromLTRB(a * .1, -b - .1, a + .25, b + .1), const Color(0xFF4B9A80), Techo.teja, tumbada: false, nevado: nevado, alto: .5, z: 5);
      // El campanario.
      c.en(Offset(-a * .35, 0), () {
        final p = cuadro(-.4, -.4, .8, .8);
        c
          ..sombrea(p, 1)
          ..bulto(p, const Color(0xFF2F6D5C), grueso: .06, borde: .05);
        for (final (x, y) in const [(-.4, -.4), (.4, -.4), (-.4, .4), (.4, .4)]) {
          c.linea(0, 0, x, y, tinta, .035);
        }
        c
          ..bulto(redondo(Offset.zero, .2), const Color(0xFFE7B23F), grueso: .05, borde: .04)
          ..punto(const Offset(.04, -.05), .05, Colors.white);
      });
    case Edificio.torre:
      final p = cuadro(-a, -b, a * 2, b * 2);
      c.sombrea(p, 1.6 + nivel * .5);
      tablas(c, Rect.fromLTRB(-a, -b, a, b), nivel == 3 ? const Color(0xFF9B98A6) : maderaClara);
      for (final (x, y) in const [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)]) {
        tronco(c, Offset(x * a, -b), Offset(x * a, b), .1);
        tronco(c, Offset(-a, y * b), Offset(a, y * b), .1);
      }
      for (final (x, y) in const [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)]) {
        poste(c, Offset(x * a, y * b), .19, nevado: nevado, z: (x + y * 2).round() + 4);
      }
      // Un cobertizo pequeño, y la bandera.
      enPunta(c, Offset.zero, a * .72, nivel == 3 ? const Color(0xFF5E6C86) : const Color(0xFFA6473F), nevado, .5, lados: 4);
      tronco(c, Offset(a * .1, b), Offset(a * .1, b + .55), .05);
      c.en(Offset(a * .74, -b * .74), () => c.bulto(cuadro(-.12, -.16, .24, .32), const Color(0xFFE7B23F), grueso: .03, borde: .03));
    case Edificio.huerto:
      if (nivel == 3) {
        final p = cuadro(-a, -b, a * 2, b * 2);
        c.sombrea(p, .7);
        _dentro(c, e, nivel, z);
        c.drawPath(p, Paint()..color = const Color(0x668FD3DE));
        for (var x = -a; x <= a + .01; x += a / 3) {
          c.linea(x, -b, x, b, const Color(0xFFEAF6F6), .06);
        }
        c
          ..linea(-a, 0, a, 0, const Color(0xFFEAF6F6), .1)
          ..linea(-a * .8, -b * .8, -a * .3, -b * .25, Colors.white70, .06)
          ..drawPath(p, raya(tinta, .06));
        if (nevado) copos(c, r, z);
      } else {
        _dentro(c, e, nivel, z);
      }
    case Edificio.calabozo:
      final p = cuadro(-a, -b, a * 2, b * 2, .1);
      c
        ..sombrea(p, .9)
        ..bulto(p, const Color(0xFF83809A), tex: 'roca', grueso: .14, borde: .07);
      for (var i = 0; i < 16; i++) {
        final t = i / 16 * 4, f = t % 1 * 2 - 1, o = switch (t.floor()) { 0 => Offset(f * a, -b), 1 => Offset(a, f * b), 2 => Offset(-f * a, b), _ => Offset(-a, -f * b) };
        c.bulto(cuadro(o.dx - .17, o.dy - .17, .34, .34, .05), i.isEven ? const Color(0xFF9C98AE) : const Color(0xFF77748C), grueso: .05, borde: .04);
      }
      c.bulto(cuadro(-.6, -.6, 1.2, 1.2), const Color(0xFF22202C), grueso: 0, borde: .05);
      for (var x = -.45; x < .6; x += .225) {
        c.linea(x, -.58, x, .58, hierroK, .07);
      }
      c.linea(-.58, 0, .58, 0, hierroK, .07);
      if (nevado) copos(c, r, z);
  }
}

/// Un tejado en punta, visto desde arriba: gajos que van del borde al centro.
void enPunta(Canvas c, Offset o, double r, Color k, bool nevado, double alto, {int lados = 10}) {
  final g0 = lados == 4 ? pi / 4 : 0.0, rr = lados == 4 ? r * 1.35 : r;
  Offset en(int i, [double e = 1]) => o + Offset.fromDirection(g0 + i / lados * 2 * pi, rr * e);
  final p = Path()..addPolygon([for (var i = 0; i < lados; i++) en(i)], true);
  c.sombrea(p, alto);
  for (var i = 0; i < lados; i++) {
    final g = g0 + (i + .5) / lados * 2 * pi, luz = cos(g + pi / 4), q = Path()..addPolygon([o, en(i), en(i + 1)], true), col = luz > 0 ? claro(k, luz * .28) : oscuro(k, -luz * .34);
    c
      ..drawPath(q, Paint()..color = col)
      ..drawPath(q, raya(oscuro(k, .5), .03));
    if (nevado) {
      final s = blanda([o, en(i, .5 + .4 * azarDe(i, 2)), Offset.lerp(en(i), en(i + 1), .5)! * .8 + o * .2, en(i + 1, .5 + .4 * azarDe(i + 1, 2))]);
      c.drawPath(s, Paint()..color = luz > -.2 ? const Color(0xFFF6FAFD) : const Color(0xFFCAD8E6));
    }
  }
  c
    ..drawPath(p, raya(tinta, .06))
    ..bulto(redondo(o, .08), const Color(0xFFE7B23F), grueso: .02, borde: .03);
}

void rueda(Canvas c, Offset o, double r, Color k) => c.en(o, () {
      var p = redondo(Offset.zero, r * .78);
      for (var i = 0; i < 8; i++) {
        final q = Path()..addRect(Rect.fromCenter(center: Offset(r * .8, 0), width: r * .4, height: r * .3));
        p = Path.combine(PathOperation.union, p, q.transform((Matrix4.rotationZ(i / 8 * 2 * pi)).storage));
      }
      p = Path.combine(PathOperation.difference, p, redondo(Offset.zero, r * .3));
      c
        ..drawPath(p.shift(const Offset(-.05, .06)), Paint()..color = const Color(0x66141830))
        ..bulto(p, k, grueso: .05, borde: .045);
    });

void copos(Canvas c, Rect r, int z) {
  for (var i = 0; i < 6; i++) {
    final o = Offset(r.left + r.width * (.12 + .76 * azarDe(i, z)), r.top + r.height * (.1 + .8 * azarDe(z, i + 3)));
    if (o.distance < .85) continue;
    final q = matojo(o, .2 + .14 * azarDe(i, 5), i + z, n: 6);
    c
      ..drawPath(q.shift(const Offset(-.03, .04)), Paint()..color = const Color(0xFF9DB4CD))
      ..drawPath(q, Paint()..color = const Color(0xFFF6FAFD));
  }
}

// ---------------------------------------------------------------- Por dentro

/// El suelo, las paredes de troncos y el hueco de la puerta, al sur.
void _cuarto(Canvas c, double a, double b, Color suelo, {bool piedra = false}) {
  c.sombrea(cuadro(-a, -b, a * 2, b * 2), .45);
  tablas(c, Rect.fromLTRB(-a, -b, a, b), suelo, ancho: .24, z: 3, borde: 0);
  // La sombra que echan las paredes hacia dentro.
  c.drawPath(Path.combine(PathOperation.difference, cuadro(-a, -b, a * 2, b * 2), cuadro(-a - .28, -b + .3, a * 2 - .12, b * 2)), Paint()..color = const Color(0x3A1A1430));
  const w = .1;
  void pared(Offset p, Offset q) => piedra ? sillares(c, p, q) : tronco(c, p, q, w, const Color(0xFF86603F));
  pared(Offset(-a, -b), Offset(a, -b));
  pared(Offset(-a, -b), Offset(-a, b));
  pared(Offset(a, -b), Offset(a, b));
  pared(Offset(-a, b), Offset(-.36, b));
  pared(Offset(.36, b), Offset(a, b));
  for (final (x, y) in [(-a, -b), (a, -b), (-a, b), (a, b), (-.36, b), (.36, b)]) {
    piedra ? c.bulto(cuadro(x - .15, y - .15, .3, .3, .05), const Color(0xFF9A96AA), grueso: .05, borde: .045) : poste(c, Offset(x, y), .13);
  }
  _entrada(c, b + .1);
}

void sillares(Canvas c, Offset p, Offset q) {
  final d = q - p, n = max(1, (d.distance / .3).round());
  c.en(p, () {
    for (var i = 0; i < n; i++) {
      c.bulto(cuadro(d.distance / n * i, -.12, d.distance / n, .24, .05), mezcla(const Color(0xFF8B879C), const Color(0xFFA5A1B3), azarDe(i, d.distance)), grueso: .04, borde: .04);
    }
  }, giro: d.direction);
}

void _dentro(Canvas c, Edificio e, int nivel, int z) {
  final (a, b) = planta(e, nivel);
  void pon(double x, double y, void Function() f, [double giro = 0]) => c.en(Offset(x, y), f, giro: giro);
  switch (e) {
    case Edificio.hoguera || Edificio.torre:
      _tejado(c, e, nivel, false, z);
    case Edificio.tienda:
      final p = cuadro(-a, -b, a * 2, b * 2, .2);
      c
        ..sombrea(p, .3)
        ..bulto(p, const Color(0xFFB59F79), grueso: .1, borde: .06)
        ..drawPath(cuadro(-a + .12, -b + .12, a * 2 - .24, b * 2 - .24, .12), Paint()..color = const Color(0xFFCDB88F));
      for (final (i, o) in const [Offset(-.5, -.5), Offset(-.5, .2), Offset(.5, -.5), Offset(.5, .2)].indexed) {
        pon(o.dx, o.dy, () => cama(c, mantas[(i + z) % 6], w: .92, h: .46), o.dx > 0 ? pi : 0);
      }
      pon(0, .72, () => alfombra(c, .5, .34, mantas[(z + 3) % 6]));
    case Edificio.cabana:
      _cuarto(c, a, b, nivel == 3 ? const Color(0xFFA8794A) : const Color(0xFFB98A56), piedra: nivel == 3);
      pon(0, .15, () => alfombra(c, .62, 1.1, mantas[(z + 1) % 6]));
      for (final (i, o) in catres.indexed) {
        pon(o.x, o.y, () => cama(c, mantas[(i + z) % 6], w: .9, h: .5), o.x > 0 ? pi : 0);
      }
      pon(0, -b + .2, () => chimenea(c));
      pon(-a + .4, 1.05, () => barril(c, r: .2));
      pon(a - .45, 1.05, () => caja(c, l: .4));
      if (nivel > 1) pon(0, .92, () => mesa(c, w: .5, h: .3));
    case Edificio.almacen:
      _cuarto(c, a, b, const Color(0xFF9F7A50), piedra: nivel == 3);
      for (final (i, (x, y)) in const [(-1.05, -1.05), (-.45, -1.1), (-1.05, -.45), (1.05, -1.0), (.55, -1.05), (1.05, -.35)].indexed) {
        pon(x, y, () => i.isEven ? barril(c, r: .26) : caja(c, l: .5, abierta: true, dentro: [const Color(0xFFC94F3D), const Color(0xFFE0A33C), const Color(0xFF7FA23F)][i % 3]));
      }
      for (final (i, (x, y)) in const [(-1.0, .35), (-.62, .55), (-1.02, .8), (1.02, .35), (.72, .72), (1.05, .85)].indexed) {
        pon(x, y, () => saco(c, z: i + z));
      }
      pon(0, -.35, () => lenos(c, filas: 3, largo: .7));
    case Edificio.taller:
      _cuarto(c, a, b, const Color(0xFF8E7A66), piedra: nivel > 1);
      pon(-.8, -b + .22, () => chimenea(c));
      pon(-.72, -.35, () => yunque(c));
      pon(.7, -.95, () => mesa(c, w: 1.1, h: .5, puesta: false));
      pon(.5, -.95, () => rueda(c, Offset.zero, .16, const Color(0xFFE0A33C)));
      pon(.95, -.9, () => c.linea(-.1, .05, .12, -.06, hierroK, .06));
      pon(.95, .35, () => estante(c, w: .8), pi / 2);
      pon(-.95, .75, () => barril(c, r: .22, k: const Color(0xFF4E6C86)));
      pon(.15, .3, () => caja(c, l: .44));
      if (nivel == 3) pon(0, -.1, () => rueda(c, Offset.zero, .3, hierroK));
    case Edificio.enfermeria:
      _cuarto(c, a, b, const Color(0xFFD8CDB8), piedra: nivel == 3);
      for (final o in catres.take(min(6, 3 + nivel))) {
        pon(o.x, o.y, () => cama(c, const Color(0xFFDCEBEF), w: .9, h: .5), o.x > 0 ? pi : 0);
      }
      pon(0, -b + .24, () => estante(c, w: .7));
      pon(0, .1, () => alfombra(c, .5, .9, const Color(0xFFC94F4A)));
      pon(a - .4, 1.02, () => caldero(c, k: const Color(0xFF6FA04C)));
    case Edificio.escuela:
      _cuarto(c, a, b, const Color(0xFFC29A62), piedra: nivel == 3);
      c.bulto(cuadro(-.75, -b + .12, 1.5, .2, .03), const Color(0xFF2E5B4C), grueso: 0, borde: .045);
      c.linea(-.5, -b + .22, .1, -b + .22, Colors.white70, .03);
      for (var i = 0; i < 4; i++) {
        final x = -.7 + i % 2, y = -.1 + i ~/ 2 * .9;
        pon(x + .15, y - .3, () => mesa(c, w: .62, h: .28, puesta: false));
        c.bulto(cuadro(x + .05, y - .36, .16, .12, .02), Colors.white, grueso: 0, borde: .015);
      }
      pon(a - .2, -.4, () => estante(c, w: .9, z: 3), pi / 2);
      pon(-a + .32, 1.05, () => c.bulto(redondo(Offset.zero, .17), const Color(0xFF4B8FB5), grueso: .05, borde: .035));
    case Edificio.huerto:
      c.drawPath(cuadro(-a, -b, a * 2, b * 2, .1), Texturas.de('tierra'));
      c.drawPath(cuadro(-a, -b, a * 2, b * 2, .1), raya(oscuro(const Color(0xFFB98A5E), .4), .05));
      for (final (i, (x, y, w, h)) in const [(-.75, -.72, 1.25, 1.05), (.75, -.72, 1.25, 1.05), (-.75, .62, 1.25, 1.1), (.75, .62, 1.25, 1.1)].indexed) {
        pon(x, y, () => bancal(c, w, h, z: i));
      }
      if (nivel == 2) {
        for (var i = 0; i < 9; i++) {
          poste(c, Offset(-a + i * a / 4, -b), .08);
          poste(c, Offset(-a + i * a / 4, b), .08);
        }
        c
          ..linea(-a, -b, a, -b, maderaVieja, .05)
          ..linea(-a, b, a, b, maderaVieja, .05);
      }
      if (nivel == 1) pon(-.02, 0, () => barril(c, r: .2, k: const Color(0xFF4E7C96)));
    case Edificio.calabozo:
      _cuarto(c, a, b, const Color(0xFF77738A), piedra: true);
      pon(-.75, -.95, () => cama(c, const Color(0xFF8F8A7C), w: .9, h: .5));
      pon(.75, -.95, () => cama(c, const Color(0xFF8F8A7C), w: .9, h: .5), pi);
      for (var x = -a + .2; x < a - .1; x += .24) {
        c.bulto(redondo(Offset(x, -.35), .05), hierroK, grueso: .01, borde: .025);
      }
      c.linea(-a + .1, -.35, a - .1, -.35, hierroK, .05);
      pon(.8, .6, () => mesa(c, w: .6, h: .5));
      pon(.8, 1.05, () => silla(c, giro: pi));
  }
}

// ---------------------------------------------------------------- Obras

/// Un edificio a medio hacer: el solar, los postes, las vigas y lo que falta por poner. `avance` va de 0 a 1.
void obra(Canvas c, Edificio e, double avance, int z) {
  final (a, b) = planta(e, 1);
  if (e == Edificio.hoguera) return fogon(c, r: .3 + .32 * avance);
  c
    ..drawPath(canto(Offset.zero, a * 1.32, b * 1.28, z, n: 11, raro: .1, roma: .45), Texturas.de('tierra'))
    ..drawPath(canto(Offset.zero, a * 1.32, b * 1.28, z, n: 11, raro: .1, roma: .45), raya(const Color(0x667D5A3C), .05));
  final suelo = (avance / .35).clamp(0, 1), n = (suelo * b * 2 / .24).floor();
  if (n > 0) tablas(c, Rect.fromLTWH(-a, -b, a * 2, n * .24), const Color(0xFFC79A64), ancho: .24, z: z);
  final postes = [for (var i = 0; i < 3; i++) for (var j = 0; j < 3; j++) if (i != 1 || j != 1) Offset((i - 1) * a, (j - 1) * b)];
  for (final o in postes.take((avance * 14).ceil())) {
    poste(c, o, .12);
  }
  // Las vigas, de lado a lado, y las primeras tablas del tejado.
  final vigas = ((avance - .4) / .4 * 7).clamp(0, 7).floor();
  for (var i = 0; i < vigas; i++) {
    final x = -a + i * a / 3;
    c.sombrea(Path()..addRect(Rect.fromLTWH(x - .05, -b, .1, b * 2)), .5);
    tronco(c, Offset(x, -b - .1), Offset(x, b + .1), .06, maderaClara);
  }
  if (avance > .8) {
    final h = (avance - .8) / .2 * b;
    c.sombrea(Path()..addRect(Rect.fromLTRB(-a - .1, -b - .1, a + .1, -b + h)), .6);
    tablas(c, Rect.fromLTRB(-a - .1, -b - .1, a + .1, -b + h), maderaClara, z: z + 2);
  }
  if (avance < .85) c.en(Offset(a + .25, b * .7), () => lenos(c, filas: 5 - (avance * 5).floor(), largo: .8), giro: .3);
}

/// El andamio de lo que está creciendo.
void andamio(Canvas c, Edificio e, int nivel) {
  final (a, b) = planta(e, nivel);
  for (final x in [-a - .22, a + .22]) {
    tablas(c, Rect.fromLTWH(x - .13, -b, .26, b * 2), maderaClara, tumbadas: false, ancho: .13);
    for (final y in [-b, 0.0, b]) {
      poste(c, Offset(x, y), .08);
    }
  }
}

// ---------------------------------------------------------------- El muro

/// Por dónde va el muro, a mano alzada: el cuadrado de las reglas con las esquinas comidas y los lados algo torcidos.
Offset ondula(Punto p, int radio) {
  final x = p.x - 28, y = p.y - 28, u = x / radio, v = y / radio;
  final esquina = max(0, u.abs() * v.abs() - .52) * 2.7, torcido = (mancha(p.x * .33 + 5, p.y * .33) - .5) * 1.5 * (1 - max(0, 1 - (min(u.abs(), v.abs()) * radio) / 2.5));
  final fuera = 1 - esquina / radio + torcido / radio;
  return Offset(28 + x * fuera, 28 + y * fuera);
}

/// Un trozo de muro entre dos puntos ya ondulados, con sus troncos. `vida` va de 0 a 1.
void trozoDeMuro(Canvas c, Offset p, Offset q, int nivel, double vida, int z, bool nevado) {
  final d = q - p, l = d.distance, n = max(2, (l / (nivel == 3 ? .5 : .36)).round()), fuera = Offset(d.dy, -d.dx) / l;
  for (var i = 0; i < n; i++) {
    final o = Offset.lerp(p, q, (i + .5) / n)!, k = z * 5 + i, cae = azarDe(k, 3) > vida * 1.15;
    if (cae) {
      // Un tronco caído o su tocón.
      if (k.isEven) {
        c.en(o + fuera * (azarDe(k, 8) - .5), () => tronco(c, const Offset(-.3, 0), const Offset(.35, .05), .12, maderaVieja), giro: azarDe(k, 5) * 6);
      } else {
        c.bulto(canto(o, .12, .12, k, n: 6), maderaVieja, grueso: .03, borde: .035);
      }
      continue;
    }
    if (nivel == 3) {
      c.en(o, () {
        final r = cuadro(-l / n / 2 - .01, -.33, l / n + .02, .66, .06);
        c
          ..sombrea(r, .8)
          ..bulto(r, mezcla(const Color(0xFF86829A), const Color(0xFFA29EB2), azarDe(k, 1)), tex: 'roca', fuerza: .4, grueso: .08, borde: .055);
        if (i.isEven) c.bulto(cuadro(-.15, -.36, .3, .28, .04), const Color(0xFFB0ACBF), grueso: .05, borde: .045);
        if (nevado && k % 3 != 0) c.drawPath(matojo(const Offset(0, .12), .17, k, n: 5), Paint()..color = const Color(0xFFF4F9FD));
      }, giro: d.direction);
      continue;
    }
    final a = o + fuera * ((azarDe(k, 6) - .5) * .1);
    c.sombrea(redondo(a, .2), .75);
    if (nivel == 2) {
      poste(c, a - fuera * .52, .15, z: k + 1, nevado: nevado);
    }
    poste(c, a, .2 + .025 * azarDe(k, 7), z: k, nevado: nevado);
  }
  if (nivel == 2 && vida > .4) {
    c.en(Offset.lerp(p, q, .5)! - fuera * .27, () => tablas(c, Rect.fromLTWH(-l / 2, -.13, l, .26), maderaClara, tumbadas: false, ancho: .2, z: z, borde: .035), giro: d.direction);
  }
}

/// Una puerta: dos postes gordos y las hojas, abiertas de día y cerradas de noche.
void puerta(Canvas c, double abierta, bool nevado) {
  for (final s in [-1.0, 1.0]) {
    c.en(Offset(s * 1.5, 0), () {
      final r = Rect.fromLTWH(s > 0 ? -1.42 : 0, -.1, 1.42, .2);
      c.sombrea(Path()..addRect(r), .5);
      tablas(c, r, madera, tumbadas: false, ancho: .24);
      c.linea(r.left + .1, 0, r.right - .1, 0, hierroK, .05);
    }, giro: s * abierta * 1.45);
    c.sombrea(redondo(Offset(s * 1.5, 0), .3), 1);
    poste(c, Offset(s * 1.5, 0), .3, z: 2, nevado: nevado);
    c.bulto(redondo(Offset(s * 1.5, 0), .1), const Color(0xFFC0433A), grueso: .02, borde: .03);
  }
}

// ---------------------------------------------------------------- Máquinas

/// Lo que dispara desde una puerta, apuntando a la derecha. `tira`, de 0 a 1, es el golpe del disparo.
void maquina(Canvas c, Maquina m, double tira) {
  switch (m) {
    case Maquina.catapulta:
      for (final (x, y) in const [(-.6, -.5), (-.6, .5), (.6, -.5), (.6, .5)]) {
        c.bulto(cuadro(x - .2, y - .07, .4, .14, .06), maderaVieja, grueso: .03, borde: .04);
      }
      c.sombrea(cuadro(-.8, -.4, 1.6, .8), .5);
      tronco(c, const Offset(-.8, -.36), const Offset(.8, -.36), .08);
      tronco(c, const Offset(-.8, .36), const Offset(.8, .36), .08);
      tronco(c, const Offset(.2, -.5), const Offset(.2, .5), .08);
      tronco(c, const Offset(-.6, -.45), const Offset(-.6, .45), .07);
      tronco(c, Offset(.3, 0), Offset(-1.05 + tira * 2, 0), .07, maderaClara);
      c.en(Offset(-1.05 + tira * 2, 0), () {
        c.bulto(redondo(Offset.zero, .22), maderaVieja, grueso: .05);
        if (tira < .3) roca(c, Offset.zero, .16, .15, 3, false);
      });
    case Maquina.escorpion:
      c
        ..sombrea(redondo(Offset.zero, .5), .4)
        ..bulto(redondo(Offset.zero, .42), madera, grueso: .06);
      tronco(c, const Offset(-.8, 0), const Offset(.6, 0), .1, maderaClara);
      final p = Path()
        ..moveTo(.1, -1)
        ..quadraticBezierTo(.7, 0, .1, 1);
      c
        ..drawPath(p, raya(tinta, .17))
        ..drawPath(p, raya(const Color(0xFF8A5B38), .1))
        ..linea(.1, -1, -.5 + tira * .6, 0, const Color(0xFFF1E8D2), .025)
        ..linea(.1, 1, -.5 + tira * .6, 0, const Color(0xFFF1E8D2), .025);
      if (tira < .3) {
        c
          ..linea(-.5, 0, .95, 0, hierroK, .05)
          ..bulto(Path()..addPolygon(const [Offset(1.15, 0), Offset(.9, -.09), Offset(.9, .09)], true), hierroK, grueso: 0, borde: .02);
      }
    case Maquina.canon:
      for (final y in [-.36, .36]) {
        c.bulto(cuadro(-.34, y - .09, .68, .18, .08), maderaVieja, grueso: .03, borde: .045);
      }
      final p = Path()
        ..addRRect(RRect.fromRectAndCorners(Rect.fromLTWH(-.6 - tira * .2, -.22, 1.5, .44), topLeft: const Radius.circular(.2), bottomLeft: const Radius.circular(.2), topRight: const Radius.circular(.05), bottomRight: const Radius.circular(.05)));
      c
        ..sombrea(p, .4)
        ..bulto(p, const Color(0xFF4A4E5E), grueso: .1, borde: .055)
        ..bulto(cuadro(.74 - tira * .2, -.27, .18, .54, .04), const Color(0xFF5D6274), grueso: .05, borde: .05);
      for (final x in [-.2, .3]) {
        c.linea(x - tira * .2, -.21, x - tira * .2, .21, const Color(0xFFE0A33C), .05);
      }
  }
}
