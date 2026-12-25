/// Las caritas del juego: un disco de color, dos ojos y una boca. Se leen de un vistazo, a cualquier tamaño y sin imágenes.
///
/// Un gesto nuevo es una línea en `caritas` y un caso en `_rasgos`. Lo que no es una cara (un corazón, un signo) va igual, en blanco.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'aldea_pincel.dart';

/// Cada gesto, con su color y lo que dice en voz alta.
const caritas = <String, (Color, String)>{
  'bien': (Color(0xFFFFD35C), 'contento'),
  'fiesta': (Color(0xFFFFC23D), 'risa'),
  'mal': (Color(0xFF8FB8DE), 'pena'),
  'llanto': (Color(0xFF7FAEE0), 'llanto'),
  'rayo': (Color(0xFFF0705A), 'enfado'),
  'hambre': (Color(0xFFFFA24D), 'hambre'),
  'frio': (Color(0xFFBFE6F5), 'frío'),
  'fiebre': (Color(0xFFA6CF6B), 'fiebre'),
  'miedo': (Color(0xFFC7B2E6), 'miedo'),
  'cadena': (Color(0xFFC9BBAE), 'hartazgo'),
  'sueno': (Color(0xFFB3BEE6), 'sueño'),
  'amor': (Colors.white, 'cariño'),
  'roto': (Colors.white, 'desamor'),
  'sangre': (Colors.white, 'mordedura'),
  'idea': (Colors.white, 'idea'),
  'aviso': (Color(0xFFFFE58A), 'aviso'),
  'chisme': (Colors.white, 'charla'),
  'musica': (Colors.white, 'música'),
};

/// Pinta un gesto en un disco de radio `r`. `reloj` lo hace parpadear y tiritar; a cero, se queda quieto.
void carita(Canvas c, Offset o, double r, String n, {double reloj = 0, bool pico = false}) {
  final k = caritas[n]!.$1, tirita = reloj > 0 && (n == 'frio' || n == 'miedo') ? sin(reloj * 38) * .05 : 0.0;
  c
    ..save()
    ..translate(o.dx + tirita * r, o.dy)
    ..scale(r);
  final rabo = Path()..addPolygon(const [Offset(-.78, .45), Offset(-.2, .92), Offset(-.98, 1.32)], true);
  if (pico) c.drawPath(rabo, raya(tinta, .34));
  c.drawCircle(Offset.zero, 1, raya(tinta, .34));
  if (pico) c.drawPath(rabo, Paint()..color = k);
  c.drawCircle(Offset.zero, 1, Paint()..color = k);
  if (k != Colors.white) c.drawArc(Rect.fromCircle(center: Offset.zero, radius: .8), -1.3, 1.0, false, raya(Colors.white.withValues(alpha: .55), .14));
  _rasgos(c, n, reloj > 0 && (reloj * .37 + o.dx * .31) % 1 > .96);
  c.restore();
}

void _rasgos(Canvas c, String n, bool parpadea) {
  final p = raya(tinta, .17), lleno = Paint()..color = tinta;
  void l(List<double> q) {
    final t = Path()..moveTo(q[0], q[1]);
    for (var i = 2; i < q.length; i += 2) {
      t.lineTo(q[i], q[i + 1]);
    }
    c.drawPath(t, p);
  }

  void ojos({double y = -.16, double x = .36, double g = .135}) {
    for (final s in const [-1, 1]) {
      parpadea ? l([s * x - .12, y, s * x + .12, y]) : c.drawCircle(Offset(s * x, y), g, lleno);
    }
  }

  // Una boca en arco: con `alto` positivo, sonríe.
  void boca(double alto, {double x = .4, double y = .32}) => c.drawPath(Path()..moveTo(-x, y)..quadraticBezierTo(0, y + alto, x, y), p);
  void gota(Offset o, double k, Color q) {
    final t = Path()
      ..moveTo(o.dx, o.dy - k * 1.5)
      ..cubicTo(o.dx + k * .3, o.dy - k * .6, o.dx + k, o.dy, o.dx + k, o.dy + k * .35)
      ..arcToPoint(Offset(o.dx - k, o.dy + k * .35), radius: Radius.circular(k))
      ..cubicTo(o.dx - k, o.dy, o.dx - k * .3, o.dy - k * .6, o.dx, o.dy - k * 1.5);
    c
      ..drawPath(t, raya(tinta, .2))
      ..drawPath(t, Paint()..color = q);
  }

  Path corazon() => Path()
    ..moveTo(0, .62)
    ..cubicTo(-1.05, -.05, -.62, -.72, 0, -.24)
    ..cubicTo(.62, -.72, 1.05, -.05, 0, .62);

  switch (n) {
    case 'bien':
      ojos();
      boca(.42, y: .24);
    case 'fiesta':
      l([-.54, -.1, -.36, -.3, -.18, -.1]);
      l([.18, -.1, .36, -.3, .54, -.1]);
      final b = Path()..moveTo(-.46, .14)..lineTo(.46, .14)..quadraticBezierTo(.4, .68, 0, .68)..quadraticBezierTo(-.4, .68, -.46, .14)..close();
      c
        ..drawPath(b, p)
        ..drawPath(b, Paint()..color = const Color(0xFFB2323A));
    case 'mal':
      ojos();
      boca(-.34, y: .5);
    case 'llanto':
      l([-.54, -.16, -.2, -.16]);
      l([.2, -.16, .54, -.16]);
      boca(-.34, y: .52, x: .32);
      gota(const Offset(.42, .22), .17, const Color(0xFFE4F6FF));
    case 'rayo':
      ojos(y: -.04);
      l([-.62, -.46, -.18, -.26]);
      l([.62, -.46, .18, -.26]);
      boca(-.3, y: .5, x: .36);
    case 'hambre':
      ojos(y: -.2);
      final b = Rect.fromCenter(center: const Offset(0, .32), width: .62, height: .46), t = Rect.fromCenter(center: const Offset(.06, .5), width: .34, height: .4);
      c
        ..drawOval(b, p)
        ..drawOval(b, Paint()..color = const Color(0xFF7A2430))
        ..drawOval(t, raya(tinta, .1))
        ..drawOval(t, Paint()..color = const Color(0xFFFF8E8E));
    case 'frio':
      ojos();
      l([-.46, .36, -.28, .22, -.1, .42, .1, .22, .28, .42, .46, .28]);
    case 'fiebre':
      for (final s in const [-1.0, 1.0]) {
        l([s * .36 - .15, -.3, s * .36 + .15, 0]);
        l([s * .36 + .15, -.3, s * .36 - .15, 0]);
      }
      c.drawPath(Path()..moveTo(-.4, .4)..quadraticBezierTo(-.2, .2, 0, .4)..quadraticBezierTo(.2, .6, .4, .4), p);
    case 'miedo':
      for (final s in const [-1.0, 1.0]) {
        c
          ..drawCircle(Offset(s * .34, -.18), .25, raya(tinta, .14))
          ..drawCircle(Offset(s * .34, -.18), .25, Paint()..color = Colors.white)
          ..drawCircle(Offset(s * .34, -.16), .1, lleno);
      }
      c.drawOval(Rect.fromCenter(center: const Offset(0, .42), width: .26, height: .34), lleno);
    case 'cadena':
      l([-.56, -.2, -.18, -.2]);
      l([.18, -.2, .56, -.2]);
      c
        ..drawCircle(const Offset(-.36, -.08), .11, lleno)
        ..drawCircle(const Offset(.36, -.08), .11, lleno);
      l([-.36, .4, .36, .4]);
    case 'sueno':
      c
        ..drawPath(Path()..moveTo(-.54, -.16)..quadraticBezierTo(-.36, .04, -.18, -.16), p)
        ..drawPath(Path()..moveTo(.18, -.16)..quadraticBezierTo(.36, .04, .54, -.16), p)
        ..drawOval(Rect.fromCenter(center: const Offset(0, .4), width: .28, height: .24), lleno);
    case 'amor' || 'roto':
      c
        ..drawPath(corazon(), raya(tinta, .22))
        ..drawPath(corazon(), Paint()..color = n == 'amor' ? const Color(0xFFF0566E) : const Color(0xFFB9A3A8));
      if (n == 'roto') l([.02, -.3, -.16, -.06, .12, .1, -.04, .4]);
    case 'sangre':
      gota(const Offset(0, .1), .42, const Color(0xFFD6303C));
    case 'idea':
      c
        ..drawCircle(const Offset(0, -.16), .42, raya(tinta, .2))
        ..drawCircle(const Offset(0, -.16), .42, Paint()..color = const Color(0xFFFFD35C));
      l([-.18, .42, .18, .42]);
      l([-.12, .62, .12, .62]);
    case 'aviso':
      c
        ..drawLine(const Offset(0, -.52), const Offset(0, .12), raya(tinta, .28))
        ..drawCircle(const Offset(0, .5), .17, lleno);
    case 'chisme':
      for (final x in const [-.44, 0.0, .44]) {
        c.drawCircle(Offset(x, .02), .15, lleno);
      }
    case 'musica':
      l([-.16, .4, -.16, -.46, .44, -.58, .44, .24]);
      c
        ..drawOval(Rect.fromCenter(center: const Offset(-.32, .42), width: .4, height: .3), lleno)
        ..drawOval(Rect.fromCenter(center: const Offset(.28, .26), width: .4, height: .3), lleno);
  }
}

/// Un gesto suelto, para una ficha o un botón.
class CaritaPintor extends CustomPainter {
  const CaritaPintor(this.n);
  final String n;
  @override
  void paint(Canvas c, Size s) => carita(c, s.center(Offset.zero), s.shortestSide * .42, n);
  @override
  bool shouldRepaint(CaritaPintor o) => o.n != n;
}
