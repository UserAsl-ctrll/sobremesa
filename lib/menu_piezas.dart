/// Mantel, tablero y piezas de la historia de «Eres lo que comiste».
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'diseno.dart';
import 'menu_reglas.dart';

/// Lo que hay por la mesa. Una casilla ocupada lleva siempre el mismo objeto.
const cosas = ['m_salero', 'm_copa', 'm_pan', 'm_aceite', 'taza'];

/// Una pieza en su peana. La tuya es oscura; las demás, claras.
class Peana extends StatelessWidget {
  const Peana(this.p, this.lado, {super.key, this.tu = false, this.amiga = false, this.fuera});
  final Pieza p;
  final double lado;
  final bool tu, amiga;

  /// Color del borde cuando te la puedes comer.
  final Color? fuera;
  @override
  Widget build(BuildContext context) => Container(
        width: lado,
        height: lado,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tu ? tinta : (amiga ? const Color(0xFF9FE3C5) : crema),
          borderRadius: BorderRadius.circular(lado * .26),
          border: Border.all(color: fuera ?? (tu ? amarillo : tinta), width: fuera != null ? 4 : 2),
          boxShadow: const [BoxShadow(color: Color(0x70000000), offset: Offset(0, 4))],
        ),
        child: dibujo(p.name, lado * .68, color: tu ? amarillo : tinta),
      );
}

/// Mantel de cuadros con el tablero encima y migas alrededor.
class Tablero extends CustomPainter {
  const Tablero(this.color, {this.migas = 14});
  final Color color;
  final int migas;
  @override
  void paint(Canvas c, Size z) {
    final u = z.width / ancho, hoja = RRect.fromRectAndRadius(Offset.zero & z, Radius.circular(u * .3));
    c.save();
    c.clipRRect(hoja);
    c.drawRect(Offset.zero & z, Paint()..color = Color.lerp(color, crema, .62)!);
    final banda = Paint()..color = color.withValues(alpha: .5);
    for (var x = 0.0; x < z.width; x += u) {
      c.drawRect(Rect.fromLTWH(x, 0, u / 2, z.height), banda);
    }
    for (var y = 0.0; y < z.height; y += u) {
      c.drawRect(Rect.fromLTWH(0, y, z.width, u / 2), banda);
    }
    final r = Random(5), q = Paint()..color = const Color(0xFFC98F4A);
    for (var k = 0; k < migas; k++) {
      c.drawCircle(Offset(r.nextDouble() * z.width, r.nextDouble() * z.height), 1.4 + r.nextDouble() * 2, q);
    }
    c.restore();
    final t = Rect.fromLTWH(u, u, u * (ancho - 2), u * (alto - 2)), marco = RRect.fromRectAndRadius(t.inflate(u * .16), Radius.circular(u * .16));
    c.drawRRect(marco.shift(const Offset(0, 6)), Paint()..color = const Color(0x55000000));
    c.drawRRect(marco, Paint()..color = const Color(0xFF6B4226));
    c.drawRRect(marco.deflate(u * .05), Paint()..color = const Color(0xFF8A5A34)..style = PaintingStyle.stroke..strokeWidth = 1.5);
    for (var i = 0; i < casillas; i++) {
      if (esMantel(i)) continue;
      c.drawRect(Rect.fromLTWH(i % ancho * u, i ~/ ancho * u, u, u), Paint()..color = (i ~/ ancho + i % ancho).isEven ? const Color(0xFFF0E2C4) : const Color(0xFFCFA873));
    }
  }

  @override
  bool shouldRepaint(Tablero o) => o.color != color || o.migas != migas;
}

/// El plato que lleva debajo la pieza que hay que comerse.
class Plato extends CustomPainter {
  const Plato();
  @override
  void paint(Canvas c, Size z) {
    final o = z.center(Offset.zero), r = z.width / 2;
    c.drawCircle(o + const Offset(0, 3), r, Paint()..color = const Color(0x50000000));
    c.drawCircle(o, r, Paint()..color = Colors.white);
    c.drawCircle(o, r * .97, Paint()..color = rojo..style = PaintingStyle.stroke..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(Plato o) => false;
}

/// Punto de una casilla: redondo si es seguro, un mordisco rojo con aspa si te comen.
class Punto extends CustomPainter {
  const Punto({required this.rojo});
  final bool rojo;
  @override
  void paint(Canvas c, Size z) {
    final o = z.center(Offset.zero), r = z.width / 2;
    if (!rojo) return c.drawCircle(o, r * .8, Paint()..color = const Color(0xB3211F20));
    c.drawCircle(o, r, Paint()..color = const Color(0xFFD42F2A));
    final q = Paint()..color = Colors.white..strokeWidth = r * .32..strokeCap = StrokeCap.round, k = r * .4;
    c.drawLine(o - Offset(k, k), o + Offset(k, k), q);
    c.drawLine(o + Offset(k, -k), o + Offset(-k, k), q);
  }

  @override
  bool shouldRepaint(Punto o) => o.rojo != rojo;
}

/// Migas que anuncian el próximo paso de una ronda.
class Migas3 extends CustomPainter {
  const Migas3();
  @override
  void paint(Canvas c, Size z) {
    for (final (x, y, r) in const [(.3, .34, .1), (.62, .26, .07), (.5, .56, .12), (.24, .7, .07), (.74, .66, .09)]) {
      c.drawCircle(Offset(x * z.width, y * z.height), r * z.width, Paint()..color = const Color(0xFF9A5A1C));
      c.drawCircle(Offset(x * z.width - 1, y * z.height - 1), r * z.width * .6, Paint()..color = const Color(0xFFF0C17A));
    }
  }

  @override
  bool shouldRepaint(Migas3 o) => false;
}
