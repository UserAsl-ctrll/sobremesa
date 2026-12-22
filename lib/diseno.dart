/// Colores, letras y piezas que comparten los tres juegos. El aspecto de la app se cambia aquí.
library;

import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'sonido.dart';

const carbon = Color(0xFF211F20), pizarra = Color(0xFF353133), crema = Color(0xFFF3EEE2), tinta = Color(0xFF211F20), tenue = Color(0xFFB8B2AC);
const rojo = Color(0xFFF2504B), verde = Color(0xFF23B685), azul = Color(0xFF4FC3D9), amarillo = Color(0xFFFFC93C), morado = Color(0xFFB794E0);

/// Personajes de la casa. También son los platos de Picante.
const nombres = ['Plátano', 'Piña', 'Cactus', 'Aguacate', 'Tostada'];
const caras = ['platano', 'pina', 'cactus', 'aguacate', 'tostada'];

TextStyle letra(double t, {Color color = crema, FontWeight peso = FontWeight.w500}) => TextStyle(fontFamily: 'Figtree', fontSize: t, height: 1.3, color: color, fontWeight: peso);
TextStyle titular(double t, {Color color = crema}) => TextStyle(fontFamily: 'BagelFatOne', fontSize: t, height: 1.1, color: color);
Color oscuro(Color c) => Color.lerp(c, Colors.black, .28)!;

Widget dibujo(String nombre, double lado, {Color? color}) => SvgPicture.asset('assets/svg/$nombre.svg', width: lado, height: lado, excludeFromSemantics: true, colorFilter: color == null ? null : ColorFilter.mode(color, BlendMode.srcIn));

void toque([String sonido = 'nota1']) {
  HapticFeedback.selectionClick();
  Sonido.toca(sonido);
}

void golpe(String sonido) {
  HapticFeedback.heavyImpact();
  Sonido.toca(sonido);
}

/// Marco de todas las pantallas: título, volver, reglas y contenido centrado.
class Pantalla extends StatelessWidget {
  const Pantalla({super.key, required this.titulo, required this.child, this.reglas, this.extra, this.fondo = carbon});
  final String titulo;
  final Widget child;
  final List<String>? reglas;
  final Widget? extra;
  final Color fondo;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: fondo,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(children: [
                    IconButton(tooltip: 'Volver', onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_rounded, color: crema)),
                    Expanded(child: Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2), style: titular(20))),
                    ?extra,
                    if (reglas case final r?) IconButton(tooltip: 'Cómo se juega', onPressed: () => ensenaReglas(context, r), icon: const Icon(Icons.help_outline_rounded, color: crema)),
                  ]),
                ),
                Expanded(child: child),
              ]),
            ),
          ),
        ),
      );
}

Future<void> ensenaReglas(BuildContext context, List<String> r) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pizarra,
      builder: (_) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Cómo se juega', style: titular(26)),
          for (final t in r) Padding(padding: const EdgeInsets.only(top: 14), child: Text(t, style: letra(17))),
          const SizedBox(height: 22),
          Boton('Entendido', () => Navigator.pop(context), key: const ValueKey('entendido'), color: amarillo),
        ]),
      ),
    );

class Boton extends StatelessWidget {
  const Boton(this.t, this.alTocar, {super.key, this.color = pizarra});
  final String t;
  final VoidCallback? alTocar;
  final Color color;
  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: alTocar,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          backgroundColor: color,
          foregroundColor: color.computeLuminance() > .25 ? tinta : crema,
          disabledBackgroundColor: const Color(0xFF2D2A2B),
          disabledForegroundColor: const Color(0xFF969089),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: titular(18),
        ),
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, maxLines: 1)),
      );
}

class Estrellas extends StatelessWidget {
  const Estrellas(this.n, {super.key, this.lado = 20, this.color = amarillo});
  final int n;
  final double lado;
  final Color color;
  @override
  Widget build(BuildContext context) => Semantics(label: '$n de 3 estrellas', child: Row(mainAxisSize: MainAxisSize.min, children: [for (var i = 0; i < 3; i++) Icon(i < n ? Icons.star_rounded : Icons.star_outline_rounded, size: lado, color: i < n ? color : color.withValues(alpha: .45))]));
}

/// Ficha de dominó de color crema con dos mitades y la raya discontinua en medio.
class Domino extends StatelessWidget {
  const Domino(this.a, this.b, {super.key, this.alto = 44, this.color = crema});
  final Widget a, b;
  final double alto;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        width: alto * 2,
        height: alto,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(alto * .2), boxShadow: const [BoxShadow(color: Color(0x66000000), offset: Offset(0, 3))]),
        child: CustomPaint(painter: const Raya(), child: Row(children: [Expanded(child: Center(child: a)), Expanded(child: Center(child: b))])),
      );
}

class Raya extends CustomPainter {
  const Raya({this.vertical = true});
  final bool vertical;
  @override
  void paint(Canvas c, Size z) {
    final q = Paint()..color = const Color(0xFFA39C92)..strokeWidth = 2..strokeCap = StrokeCap.round, l = vertical ? z.height : z.width;
    for (var k = l * .14; k < l * .84; k += l * .2) {
      c.drawLine(vertical ? Offset(z.width / 2, k) : Offset(k, z.height / 2), vertical ? Offset(z.width / 2, k + l * .11) : Offset(k + l * .11, z.height / 2), q);
    }
  }

  @override
  bool shouldRepaint(Raya o) => false;
}

/// Dorso rayado de las cartas.
class Rayado extends CustomPainter {
  const Rayado([this.color = tinta]);
  final Color color;
  @override
  void paint(Canvas c, Size z) {
    c.clipRRect(RRect.fromRectAndRadius(Offset.zero & z, const Radius.circular(8)));
    final q = Paint()..color = color..strokeWidth = 1.6;
    for (var x = -z.height; x < z.width; x += 7) {
      c.drawLine(Offset(x, z.height), Offset(x + z.height, 0), q);
    }
  }

  @override
  bool shouldRepaint(Rayado o) => o.color != color;
}

/// Dado con puntos. Por encima de 6 se enseñan dos.
class Dado extends StatelessWidget {
  const Dado(this.n, {super.key, this.lado = 24, this.color = crema, this.punto = tinta});
  final int n;
  final double lado;
  final Color color, punto;
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'fuerza $n',
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final v in [if (n > 6) 6, n > 6 ? n - 6 : n])
            Container(
              width: lado,
              height: lado,
              margin: EdgeInsets.only(left: n > 6 ? 1 : 0),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(lado * .24), border: Border.all(color: tinta, width: 1.5)),
              child: CustomPaint(painter: _Puntos(v, punto)),
            ),
        ]),
      );
}

class _Puntos extends CustomPainter {
  const _Puntos(this.n, this.color);
  final int n;
  final Color color;
  @override
  void paint(Canvas c, Size z) {
    final q = Paint()..color = color;
    for (final (x, y) in [if (n.isOdd) (0, 0), if (n > 1) ...[(-1, -1), (1, 1)], if (n > 3) ...[(1, -1), (-1, 1)], if (n == 6) ...[(-1, 0), (1, 0)]]) {
      c.drawCircle(Offset(z.width * (.5 + x * .26), z.height * (.5 + y * .26)), z.width * .11, q);
    }
  }

  @override
  bool shouldRepaint(_Puntos o) => o.n != n || o.color != color;
}

/// Raíles y nodos grabados en el tablero, un tono más oscuro que su color.
class Grabado extends CustomPainter {
  const Grabado(this.color);
  final Color color;
  @override
  void paint(Canvas c, Size z) {
    final q = Paint()..color = oscuro(color)..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round, f = Paint()..color = oscuro(color);
    const m = 11.0, r = 10.0;
    c.drawPath(Path()..moveTo(m, z.height * .62)..lineTo(m, m + r)..quadraticBezierTo(m, m, m + r, m)..lineTo(z.width * .34, m), q);
    c.drawPath(Path()..moveTo(z.width - m, z.height * .38)..lineTo(z.width - m, z.height - m - r)..quadraticBezierTo(z.width - m, z.height - m, z.width - m - r, z.height - m)..lineTo(z.width * .66, z.height - m), q);
    c.drawCircle(Offset(m, z.height * .62), 5, f);
    c.drawCircle(Offset(z.width - m, z.height * .38), 5, f);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(z.width * .34 + 12, m), width: 26, height: 11), const Radius.circular(6)), f);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(z.width * .66 - 12, z.height - m), width: 26, height: 11), const Radius.circular(6)), f);
  }

  @override
  bool shouldRepaint(Grabado o) => o.color != color;
}

/// Hojas que caen desde arriba. Siempre las mismas: el azar lleva semilla.
class Hojas extends CustomPainter {
  const Hojas();
  @override
  void paint(Canvas c, Size z) {
    final r = Random(11);
    const colores = [Color(0xFF0F6B4F), Color(0xFF23B685), Color(0xFFC3D9C4), Color(0xFF14895F)];
    for (var i = 0; i < 17; i++) {
      final x = (i + .5) / 17, borde = (x - .5).abs() * 2, l = 26 + r.nextDouble() * 34;
      c.save();
      c.translate(x * z.width + r.nextDouble() * 12 - 6, r.nextDouble() * z.height * (.12 + .75 * borde * borde));
      c.rotate((x - .5) * -1.5 + r.nextDouble() * .8 - .4);
      c.drawPath(Path()..moveTo(0, -l)..quadraticBezierTo(l * .62, -l * .1, 0, l)..quadraticBezierTo(-l * .62, -l * .1, 0, -l), Paint()..color = colores[r.nextInt(4)]);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(Hojas o) => false;
}

/// Entrada con rebote, para lo que tiene que celebrarse.
class Rebote extends StatelessWidget {
  const Rebote({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(tween: Tween(begin: .3, end: 1), duration: const Duration(milliseconds: 650), curve: Curves.elasticOut, builder: (_, v, w) => Transform.scale(scale: v, child: w), child: child);
}
