/// Cómo se ve Bancales: terrazas de arroz con luz de mañana, piedras lisas y letra con serifa. Nada de esto lo usa otro juego.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'bancales_reglas.dart';

const papel = Color(0xFFF3F0E6), tinta = Color(0xFF22312C), suave = Color(0xFF5B6B62), raya = Color(0xFFCFCBB8);
const musgo = Color(0xFF3F6B49), rio = Color(0xFF2C7186), coral = Color(0xFFC8432B), sol = Color(0xFFE2A72E);

/// El suelo de cada altura, y el talud que lo sostiene.
const suelos = [Color(0xFFA9D2CB), Color(0xFF93BE72), Color(0xFFF0CC6C)], taludes = [Color(0xFF6E8F84), Color(0xFF5C7F4B), Color(0xFFB98A3C)];
const _cortado = Color(0xFF4A3B33);

TextStyle titulo(double l, {Color color = tinta}) => TextStyle(fontFamily: 'YoungSerif', fontFeatures: const [FontFeature.liningFigures()], fontSize: l, color: color, height: 1.15);
TextStyle letra(double l, {Color color = tinta, bool gorda = false}) => TextStyle(fontFamily: 'Inter', fontSize: l, color: color, height: 1.3, fontWeight: gorda ? FontWeight.w700 : FontWeight.w500);

/// Dónde cae cada casilla. Se mira desde el sur y un poco desde arriba: lo alto sube en la pantalla y enseña su talud.
class Traza {
  Traza(this.n, Size s) : lado = min(s.width / n, s.height / (n + _sube * 2 + _base)) {
    x = (s.width - lado * n) / 2;
    y = (s.height - lado * (n + _sube * 2 + _base)) / 2 + lado * _sube * 2;
  }
  static const _sube = .17, _base = .2;
  static double alto(int n, double ancho) => ancho / n * (n + _sube * 2 + _base);
  final int n;
  final double lado;
  late final double x, y;
  double get sube => lado * _sube;
  double get base => lado * _base;
  Rect casilla(int i, [double altura = 0]) => Rect.fromLTWH(x + i % n * lado, y + i ~/ n * lado - altura * sube, lado, lado);
}

/// Lo que se pinta: un tablero, o el paso de uno a otro.
class Vista {
  const Vista(this.a, {this.de, this.t = 1, this.caen = const {}, this.sombra = -1, this.mala = false, this.zona = const {}, this.marca = const {}, this.duenos, this.mapa, this.muertas = const {}, this.avisa = true});
  final Monte a;
  final Monte? de;
  final double t;

  /// Las que se van en este paso, o las que se irían con lo que se está mirando.
  final Set<int> caen;

  /// Dónde se pondría la piedra, y si no se puede.
  final int sombra;
  final bool mala;

  /// Lo que toca una carta, y las casillas a las que puede ir.
  final Set<int> zona, marca;

  /// De quién es lo vacío, lo que apunta a ser de cada cual, y las perdidas al contar.
  final List<int>? duenos;
  final List<double>? mapa;
  final Set<int> muertas;
  final bool avisa;
}

class Terrazas extends CustomPainter {
  const Terrazas(this.v);
  final Vista v;
  @override
  bool shouldRepaint(Terrazas o) => true;

  @override
  void paint(Canvas c, Size s) {
    final m = v.a, n = m.n, g = Traza(n, s), l = g.lado, k = Curves.easeInOutCubic.transform(v.t.clamp(0, 1));
    final alto = [for (var i = 0; i < m.total; i++) v.de == null ? m.alto[i].toDouble() : v.de!.alto[i] + (m.alto[i] - v.de!.alto[i]) * k];
    final p = Paint();
    // El borde de la mesa de tierra.
    final todo = Rect.fromLTWH(g.x, g.y, l * n, l * n), r0 = Radius.circular(l * .28);
    c.drawRRect(RRect.fromRectAndRadius(todo.shift(Offset(0, g.base + l * .1)), r0), p..color = tinta.withValues(alpha: .10));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(todo.left, todo.top + l, todo.right, todo.bottom + g.base), r0), p..color = taludes[0]);
    c.drawRRect(RRect.fromRectAndRadius(todo, r0), p..color = suelos[0]);
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(todo, r0));
    _textura(c, g, 0, alto);
    c.restore();
    _encima(c, g, 0, alto);
    for (var z = 1; z < suelos.length; z++) {
      final capa = Path();
      var hay = false;
      bool esta(int f, int q) => f >= 0 && f < n && q >= 0 && q < n && alto[f * n + q] >= z;
      for (var i = 0; i < m.total; i++) {
        final f = i ~/ n, q = i % n;
        if (alto[i] >= z) {
          hay = true;
          final a = esta(f - 1, q), d = esta(f, q + 1), b = esta(f + 1, q), e = esta(f, q - 1), r = Radius.circular(l * .3);
          Radius en(bool x, bool y) => x || y ? Radius.zero : r;
          capa.addRRect(RRect.fromRectAndCorners(g.casilla(i).inflate(.3), topLeft: en(a, e), topRight: en(a, d), bottomLeft: en(b, e), bottomRight: en(b, d)));
        } else if (alto[i] > z - 1) {
          // Una que está subiendo o bajando.
          final x = alto[i] - (z - 1), q = g.casilla(i, alto[i]);
          c.drawRect(Rect.fromLTRB(q.left, q.top, q.right, q.bottom + x * g.sube), p..color = taludes[z]);
          c.drawRect(q, p..color = Color.lerp(suelos[z - 1], suelos[z], x)!);
        }
      }
      if (hay) {
        c.drawPath(capa.shift(Offset(l * .07, -(z - 1) * g.sube + l * .05)), p..color = tinta.withValues(alpha: .16));
        for (var d = 0.0; d < 1; d += .2) {
          c.drawPath(capa.shift(Offset(0, -(z - 1 + d) * g.sube)), p..color = taludes[z]);
        }
        c.drawPath(capa.shift(Offset(0, -z * g.sube)), p..color = suelos[z]);
        c.save();
        c.clipPath(capa.shift(Offset(0, -z * g.sube)));
        _textura(c, g, z, alto);
        c.restore();
      }
      _encima(c, g, z, alto);
    }
    _cortados(c, g, alto);
    _niebla(c, g, alto);
    _senales(c, g, alto);
  }

  /// Unas pocas rayas que dicen qué es: agua en el valle, arroz en la ladera, paja en la cumbre.
  void _textura(Canvas c, Traza g, int z, List<double> alto) {
    final n = g.n, l = g.lado;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = max(1, l * .03);
    for (var i = 0; i < n * n; i++) {
      if (alto[i] != z) continue;
      final r = g.casilla(i, z.toDouble()), a = Random(i * 31 + z);
      c.drawRect(r, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = tinta.withValues(alpha: .13));
      Offset en(double x, double y) => Offset(r.left + x * l, r.top + y * l);
      final x = .15 + a.nextDouble() * .5, y = .18 + a.nextDouble() * .6;
      switch (z) {
        case 0:
          p.color = Colors.white.withValues(alpha: .55);
          c.drawLine(en(x, y), en(x + .2, y), p);
          c.drawLine(en(x + .08, y + .09), en(x + .18, y + .09), p);
        case 1:
          p.color = musgo.withValues(alpha: .38);
          for (final d in const [-.06, 0.0, .06]) {
            c.drawLine(en(x + .1, y + .1), en(x + .1 + d, y - .02), p);
          }
        case _:
          p.color = Colors.white.withValues(alpha: .6);
          c.drawLine(en(x, y), en(x + .1, y - .05), p);
      }
    }
  }

  /// Lo que hay sobre una altura: manantiales, peñas y piedras.
  void _encima(Canvas c, Traza g, int z, List<double> alto) {
    final m = v.a, l = g.lado;
    for (var i = 0; i < m.total; i++) {
      if (alto[i] <= z - 1 || alto[i] > z || z == 0 && alto[i] != 0) continue;
      final r = g.casilla(i, alto[i]), o = r.center;
      if (m.fuentes.contains(i)) {
        final p = Paint()..color = rio;
        c.drawCircle(o, l * .3, Paint()..color = Colors.white.withValues(alpha: .55));
        gota(c, o, l * .17, p);
      }
      if (m.tab[i] == pena) {
        final h = v.de != null && v.de!.tab[i] != pena ? (1 - v.t) * l * 1.2 : 0.0;
        _pena(c, o.translate(0, -h), l);
      }
      final antes = v.de?.tab[i] ?? m.tab[i], ahora = m.tab[i];
      if (ahora == negra || ahora == blanca) {
        final nueva = v.de != null && antes != ahora;
        final k = nueva ? Curves.easeOutCubic.transform(v.t) : 1.0;
        piedra(c, o.translate(0, -(1 - k) * l * .7), l * (1 + (1 - k) * .3), ahora, alfa: v.muertas.contains(i) ? .3 : min(1, k * 2));
      } else if (v.de != null && (antes == negra || antes == blanca) && v.t < 1) {
        // Las capturadas saltan y se van.
        piedra(c, o.translate(0, -sin(v.t * pi / 2) * l * .6), l * (1 - v.t * .3), antes, alfa: 1 - v.t);
      }
    }
  }

  static void _pena(Canvas c, Offset o, double l) {
    Path forma(double k) => Path()
      ..addPolygon([for (final (x, y) in const [(-.34, .2), (-.3, -.1), (-.08, -.32), (.16, -.27), (.35, .02), (.31, .24), (.02, .31)]) o + Offset(x * l * k, y * l * k)], true);
    c.drawPath(forma(1).shift(Offset(l * .05, l * .07)), Paint()..color = tinta.withValues(alpha: .25));
    c.drawPath(forma(1), Paint()..color = const Color(0xFF7C8079));
    c.drawPath(
        Path()
          ..addPolygon([for (final (x, y) in const [(-.3, -.1), (-.08, -.32), (.16, -.27), (.04, -.02), (-.14, .04)]) o + Offset(x * l, y * l)], true),
        Paint()..color = const Color(0xFFA9ADA3));
  }

  /// Un canto liso, de lado `l` de casilla.
  static void piedra(Canvas c, Offset o, double l, int color, {double alfa = 1}) {
    if (alfa <= 0) return;
    final r = Rect.fromCenter(center: o, width: l * .78, height: l * .7), n = color == negra;
    c.drawOval(r.shift(Offset(l * .05, l * .1)), Paint()..color = tinta.withValues(alpha: .28 * alfa));
    c.drawOval(r.shift(Offset(0, l * .045)), Paint()..color = (n ? const Color(0xFF0E1614) : const Color(0xFFB9B4A4)).withValues(alpha: alfa));
    c.drawOval(
        r,
        Paint()
          ..shader = RadialGradient(center: const Alignment(-.35, -.5), radius: .95, colors: [for (final x in n ? const [Color(0xFF5A6C66), Color(0xFF25332F), Color(0xFF17211E)] : const [Color(0xFFFFFFFF), Color(0xFFFAF7EE), Color(0xFFDDD8C8)]) x.withValues(alpha: alfa)], stops: const [0, .5, 1]).createShader(r));
  }

  static void gota(Canvas c, Offset o, double r, Paint p) => c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy - r * 1.35)
        ..cubicTo(o.dx + r * .5, o.dy - r * .5, o.dx + r, o.dy - r * .1, o.dx + r, o.dy + r * .35)
        ..arcToPoint(Offset(o.dx - r, o.dy + r * .35), radius: Radius.circular(r))
        ..cubicTo(o.dx - r, o.dy - r * .1, o.dx - r * .5, o.dy - r * .5, o.dx, o.dy - r * 1.35),
      p);

  /// Donde no se pasa: una raya gruesa con dientes hacia abajo.
  void _cortados(Canvas c, Traza g, List<double> alto) {
    final n = g.n, l = g.lado;
    final p = Paint()
      ..color = _cortado
      ..strokeCap = StrokeCap.round
      ..strokeWidth = l * .085;
    final q = Paint()
      ..color = _cortado
      ..strokeCap = StrokeCap.round
      ..strokeWidth = l * .04;
    for (var i = 0; i < n * n; i++) {
      for (final j in [if (i % n < n - 1) i + 1, if (i < n * (n - 1)) i + n]) {
        if ((alto[i] - alto[j]).abs() <= 1.5) continue;
        final arriba = alto[i] > alto[j] ? i : j, r = g.casilla(arriba, alto[arriba]), x = l * .1;
        final de = j == i + 1 ? (arriba == i ? r.topRight : r.topLeft) + Offset(0, x) : (arriba == i ? r.bottomLeft : r.topLeft) + Offset(x, 0);
        final a = de + (j == i + 1 ? Offset(0, l - 2 * x) : Offset(l - 2 * x, 0));
        final hacia = (j == i + 1 ? const Offset(1, 0) : const Offset(0, 1)) * (arriba == i ? 1 : -1) * (l * (j != i + 1 && arriba == i ? .26 : .13));
        c.drawLine(de, a, p);
        for (final k in const [.12, .37, .62, .87]) {
          final o = Offset.lerp(de, a, k)!;
          c.drawLine(o, o + hacia, q);
        }
      }
    }
  }

  void _niebla(Canvas c, Traza g, List<double> alto) {
    final l = g.lado, p = Paint()..maskFilter = MaskFilter.blur(BlurStyle.normal, l * .12);
    for (final i in v.a.niebla) {
      final o = g.casilla(i, alto[i]).center, a = Random(i);
      p.color = Colors.white.withValues(alpha: .62);
      for (var k = 0; k < 3; k++) {
        c.drawCircle(o + Offset((a.nextDouble() - .5) * l * .7, (a.nextDouble() - .5) * l * .5), l * (.24 + a.nextDouble() * .14), p);
      }
    }
  }

  void _senales(Canvas c, Traza g, List<double> alto) {
    final m = v.a, l = g.lado;
    Offset en(int i) => g.casilla(i, alto[i]).center;
    final aro = Paint()..style = PaintingStyle.stroke;
    // De quién es o va a ser cada casilla.
    for (var i = 0; i < m.total; i++) {
      final d = v.mapa != null ? (v.mapa![i].abs() < .25 ? 0 : v.mapa![i] > 0 ? 1 : 2) : v.duenos?[i] ?? 0;
      if (d == 0 || m.tab[i] == pena || (m.tab[i] == d)) continue;
      final w = l * (v.mapa != null ? .16 + .2 * v.mapa![i].abs() : .24), r = RRect.fromRectAndRadius(Rect.fromCenter(center: en(i), width: w, height: w * .9), Radius.circular(l * .05));
      c.drawRRect(r, Paint()..color = d == 1 ? const Color(0xFF17211E) : Colors.white);
      c.drawRRect(r, aro
        ..strokeWidth = 1
        ..color = tinta.withValues(alpha: .5));
    }
    if (v.avisa) {
      final vistos = <int>{};
      for (var i = 0; i < m.total; i++) {
        if (m.tab[i] != negra && m.tab[i] != blanca || vistos.contains(i)) continue;
        final (x, aire) = m.grupo(i);
        vistos.addAll(x);
        if (aire.length != 1) continue;
        for (final j in x) {
          c.drawOval(Rect.fromCenter(center: en(j), width: l * .86, height: l * .78), aro
            ..strokeWidth = l * .07
            ..color = coral);
        }
      }
    }
    if (m.raiz >= 0) {
      for (final j in m.grupo(m.raiz).$1) {
        for (var k = 0; k < 6; k++) {
          final a = k * pi / 3 + .5, d = Offset(cos(a), sin(a) * .9);
          c.drawLine(en(j) + d * l * .34, en(j) + d * l * .5, Paint()
            ..color = musgo
            ..strokeWidth = l * .07
            ..strokeCap = StrokeCap.round);
        }
      }
    }
    if (m.ultima >= 0 && m.tab[m.ultima] != vacia && m.tab[m.ultima] != pena) {
      c.drawCircle(en(m.ultima), l * .09, Paint()..color = m.tab[m.ultima] == negra ? Colors.white : tinta);
    }
    for (final i in v.marca) {
      c.drawCircle(en(i), l * .13, Paint()..color = sol);
      c.drawCircle(en(i), l * .13, aro
        ..strokeWidth = 1.2
        ..color = tinta);
    }
    for (final i in v.zona) {
      c.drawRRect(RRect.fromRectAndRadius(g.casilla(i, alto[i]).deflate(l * .05), Radius.circular(l * .14)), aro
        ..strokeWidth = l * .07
        ..color = v.mala ? coral : tinta);
    }
    if (v.de == null) {
      for (final i in v.caen) {
        final o = en(i), d = l * .15, p = Paint()
          ..color = coral
          ..strokeWidth = l * .1
          ..strokeCap = StrokeCap.round;
        c.drawLine(o + Offset(-d, -d), o + Offset(d, d), p);
        c.drawLine(o + Offset(d, -d), o + Offset(-d, d), p);
      }
    }
    if (v.sombra >= 0) {
      final o = en(v.sombra);
      if (!v.mala) piedra(c, o, l, m.turno + 1, alfa: .72);
      c.drawOval(Rect.fromCenter(center: o, width: l * .92, height: l * .84), aro
        ..strokeWidth = l * .07
        ..color = v.mala ? coral : sol);
    }
  }
}

/// El dibujo de cada carta.
class DibujoCarta extends StatelessWidget {
  const DibujoCarta(this.carta, this.lado, {super.key});
  final Carta carta;
  final double lado;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(lado), painter: _Grabado(carta));
}

class _Grabado extends CustomPainter {
  const _Grabado(this.x);
  final Carta x;
  @override
  bool shouldRepaint(_Grabado o) => o.x != x;
  @override
  void paint(Canvas c, Size s) {
    final l = s.width, p = Paint();
    final t = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = l * .08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = tinta;
    Offset o(double x, double y) => Offset(x * l, y * l);
    void caja(double x, double y, double w, double h, Color k) => c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x * l, y * l, w * l, h * l), Radius.circular(l * .06)), p..color = k);
    void flecha(double x, double a, double b) {
      final d = b < a ? .14 : -.14;
      c.drawLine(o(x, a), o(x, b), t);
      c.drawLine(o(x, b), o(x - .13, b + d), t);
      c.drawLine(o(x, b), o(x + .13, b + d), t);
    }

    switch (x) {
      case Carta.alzar || Carta.hundir:
        final sube = x == Carta.alzar;
        caja(.06, .7, .88, .22, suelos[0]);
        caja(.28, sube ? .5 : .62, .44, sube ? .42 : .3, taludes[1]);
        caja(.28, sube ? .5 : .62, .44, .18, suelos[1]);
        sube ? flecha(.5, .42, .08) : flecha(.5, .08, .48);
      case Carta.niebla:
        for (final (x, y, w) in const [(.12, .3, .62), (.26, .52, .62), (.1, .74, .56)]) {
          c.drawLine(o(x, y), o(x + w, y), t
            ..strokeWidth = l * .15
            ..color = y == .52 ? const Color(0xFF8FA39B) : const Color(0xFFB9C6BF));
        }
      case Carta.roca:
        Terrazas._pena(c, o(.5, .52), l * 1.25);
      case Carta.viento:
        for (final (y, w) in const [(.3, .56), (.52, .74), (.74, .44)]) {
          c.drawPath(
              Path()
                ..moveTo(.1 * l, y * l)
                ..lineTo((.1 + w) * l, y * l)
                ..arcToPoint(o(.1 + w - .02, y - .16), radius: Radius.circular(l * .09), clockwise: false),
              t..color = rio);
        }
      case Carta.raiz:
        for (final (x, y) in const [(.2, .92), (.38, .96), (.62, .96), (.8, .92)]) {
          c.drawLine(o(.5, .5), o(x, y), t..color = musgo);
        }
        Terrazas.piedra(c, o(.5, .38), l * .8, negra);
      case Carta.doble:
        Terrazas.piedra(c, o(.34, .38), l * .7, negra);
        Terrazas.piedra(c, o(.64, .62), l * .7, negra);
      case Carta.cambio:
        Terrazas.piedra(c, o(.5, .5), l, blanca);
        c.save();
        c.clipRect(Rect.fromLTWH(0, 0, l * .5, l));
        Terrazas.piedra(c, o(.5, .5), l, negra);
        c.restore();
    }
  }
}

/// Una piedra suelta, para los marcadores.
class Canto extends StatelessWidget {
  const Canto(this.color, this.lado, {super.key});
  final int color;
  final double lado;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(lado), painter: _Suelto((c) => Terrazas.piedra(c, Offset(lado / 2, lado / 2), lado * 1.2, color)));
}

/// Una gota, para el agua.
class Gota extends StatelessWidget {
  const Gota(this.lado, {super.key, this.color = rio});
  final double lado;
  final Color color;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(lado * .8, lado), painter: _Suelto((c) => Terrazas.gota(c, Offset(lado * .4, lado * .56), lado * .36, Paint()..color = color)));
}

class _Suelto extends CustomPainter {
  const _Suelto(this.pinta);
  final void Function(Canvas) pinta;
  @override
  void paint(Canvas c, Size s) => pinta(c);
  @override
  bool shouldRepaint(_Suelto o) => false;
}
