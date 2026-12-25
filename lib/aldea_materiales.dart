part of 'aldea.dart';

/// De qué están hechos los menús de Empalizada: papel de delineante, tinta y aguadas de color. Todo parece sacado del plano de la aldea.
///
/// - La línea es tinta a mano: tiembla un poco y las esquinas se pasan, como en un plano de verdad.
/// - El color es una aguada: va un pelo corrido de su línea.
/// - La sombra es lila, de una pieza y siempre al suroeste, como la de los edificios del mapa.
///
/// Un solo color pide que lo toquen: el naranja de `naranjaA`. No hay texturas: todo se pinta aquí.
enum _De { hoja, suelta, boton, disco }

/// Una hoja de papel. Con `sombra` de 3 o más flota sobre el mapa.
Decoration _hoja(Color c, {Color? borde, double sombra = 0, double curva = _curva}) => _Materia(sombra >= 3 ? _De.suelta : _De.hoja, c, borde: borde, sombra: sombra, curva: curva);

/// Lo que se pulsa. `veta` cambia el temblor de la línea, para que dos botones seguidos no sean iguales.
Decoration _tablero(Color c, {double sombra = 1.5, int veta = 0, bool elegida = false}) => _Materia(_De.boton, c, sombra: sombra, veta: veta, elegida: elegida, curva: 8);

class _Materia extends Decoration {
  const _Materia(this.que, this.color, {this.borde, this.sombra = 0, this.curva = _curva, this.veta = 0, this.elegida = false});
  final _De que;
  final Color color;
  final Color? borde;
  final double sombra, curva;
  final int veta;
  final bool elegida;

  Object get _todo => (que, color, borde, sombra, curva, veta, elegida);
  @override
  bool operator ==(Object o) => o is _Materia && o._todo == _todo;
  @override
  int get hashCode => _todo.hashCode;

  @override
  EdgeInsetsGeometry get padding => que == _De.suelta ? const EdgeInsets.all(3) : EdgeInsets.zero;
  @override
  bool get isComplex => true;
  @override
  Path getClipPath(Rect rect, TextDirection textDirection) => _corte(rect);
  @override
  bool hitTest(Size size, Offset position, {TextDirection? textDirection}) => true;
  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _MateriaPintor(this);

  /// Cuánto se desvía la línea. Depende de lo lejos que está de su esquina, así que no baila si la hoja crece.
  double _tiembla(double x, int s) => (sin(x * .11 + s * 2.1) * .5 + sin(x * .043 + s * 5.3) * .5) * .9;

  /// Los cuatro lados. Con `pasa`, cada uno se sale un poco de su esquina.
  List<Path> _lados(Rect r, double pasa) {
    Path lado(Offset o, Offset d, Offset fuera, double largo, int s) {
      final p = Path();
      for (var x = -pasa; ; x += 8) {
        final y = min(x, largo + pasa * (.6 + (s * 3 + veta) % 5 * .15)), q = o + d * y + fuera * _tiembla(y, s + veta % 7);
        x == -pasa ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
        if (x >= largo + pasa) return p;
      }
    }

    return [
      lado(r.topLeft, const Offset(1, 0), const Offset(0, -1), r.width, 1),
      lado(r.topRight, const Offset(0, 1), const Offset(1, 0), r.height, 2),
      lado(r.bottomRight, const Offset(-1, 0), const Offset(0, 1), r.width, 3),
      lado(r.bottomLeft, const Offset(0, -1), const Offset(-1, 0), r.height, 4),
    ];
  }

  Path _corte(Rect r) => que == _De.disco ? (Path()..addOval(r)) : (Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(2))));
}

/// La textura con el color puesto. Solo la usa el cartel de la portada.
Paint _tenida(String n, Color c, {Offset de = Offset.zero, bool enPie = false, double talla = 1 / 3}) {
  final h = Texturas.icono(n);
  if (h == null) return Paint()..color = c;
  final m = Matrix4.translationValues(de.dx, de.dy, 0);
  if (enPie) m.rotateZ(pi / 2);
  m.scaleByDouble(talla, talla, 1, 1);
  return Paint()
    ..shader = ImageShader(h, TileMode.repeated, TileMode.repeated, m.storage, filterQuality: FilterQuality.medium)
    ..colorFilter = ColorFilter.mode(c, BlendMode.modulate);
}

Paint _linea(double g, [Color c = tinta]) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

class _MateriaPintor extends BoxPainter {
  _MateriaPintor(this.d);
  final _Materia d;

  @override
  void paint(Canvas c, Offset o, ImageConfiguration i) {
    final r = Offset.zero & i.size!, p = d._corte(r), disco = d.que == _De.disco, boton = d.que == _De.boton, suelta = d.que == _De.suelta;
    c
      ..save()
      ..translate(o.dx, o.dy);
    if (d.sombra > 0) c.drawPath(p.shift(suelta ? const Offset(-5, 7) : const Offset(-2.5, 3.5)), Paint()..color = suelta ? const Color(0xB3645A8C) : Tono.sombra);
    // La aguada va corrida: debajo asoma el papel.
    final lisa = d.color.computeLuminance() > .82 || d.color.computeLuminance() < .12;
    c.drawPath(p, Paint()..color = lisa ? d.color : Color.lerp(d.color, Tono.clara, .55)!);
    if (!lisa) {
      c
        ..save()
        ..clipPath(p)
        ..drawPath(p.shift(const Offset(2, -2)), Paint()..color = d.color)
        ..restore();
    }
    if (d.borde case final k?) c.drawPath(d._corte(r.deflate(2.5)), _linea(5, k));
    final g = d.elegida ? 2.8 : suelta ? 2.2 : 1.7;
    if (disco) {
      c
        ..drawCircle(r.center, r.shortestSide / 2, _linea(g))
        ..drawArc(r.inflate(1.2).shift(const Offset(.8, .6)), -2.4 + d.veta % 5, 1.7, false, _linea(1));
    } else {
      for (final l in d._lados(r, r.shortestSide < 30 ? 1 : boton ? 3 : 4)) {
        c.drawPath(l, _linea(g));
      }
      // La elegida lleva la línea repasada.
      if (d.elegida) {
        for (final l in d._lados(r.deflate(4), 0)) {
          c.drawPath(l, _linea(1));
        }
      }
    }
    c.restore();
  }
}

/// Lo que asoma por encima de un panel: la aldea a lo lejos, con sus pinos y sus tejados.
class _Filo extends StatelessWidget {
  const _Filo();
  static const alto = 27.0;
  @override
  Widget build(BuildContext context) => const SizedBox(height: alto, width: double.infinity, child: CustomPaint(painter: _FiloPintor()));
}

class _FiloPintor extends CustomPainter {
  const _FiloPintor();
  @override
  bool shouldRepaint(_FiloPintor o) => false;
  @override
  void paint(Canvas c, Size s) {
    var x = 12.0;
    for (var k = 0; x < s.width - 14; k++) {
      final o = Offset(x, s.height + 1);
      switch (k * 7 % 11) {
        case 1 || 6:
          casita(c, o, 1 + (k % 3) * .12);
          x += 27;
        case 3 || 9:
          x += 20;
        default:
          pino(c, o, .82 + (k * 5 % 7) * .07);
          x += 11 + (k * 3 % 5);
      }
    }
  }
}

/// Un pino de plano, con el pie en `o`.
void pino(Canvas c, Offset o, double t, {Color color = Tono.pino}) {
  final p = Path()..moveTo(o.dx, o.dy - 22 * t);
  for (final (x, y) in const [(4.0, -14.0), (2.0, -14.0), (6.0, -8.0), (3.0, -8.0), (7.5, -2.5), (-7.5, -2.5), (-3.0, -8.0), (-6.0, -8.0), (-2.0, -14.0), (-4.0, -14.0)]) {
    p.lineTo(o.dx + x * t, o.dy + y * t);
  }
  p.close();
  c
    ..drawLine(o, o - Offset(0, 3 * t), _linea(1.6))
    ..drawPath(p, Paint()..color = color)
    ..drawPath(p, _linea(1.3));
}

/// Una casa de plano, con su tejado rojo.
void casita(Canvas c, Offset o, double t) {
  final cuerpo = Rect.fromLTRB(o.dx - 1 * t, o.dy - 9 * t, o.dx + 16 * t, o.dy), techo = Path()..addPolygon([o + Offset(-4, -8) * t, o + Offset(1, -17) * t, o + Offset(14, -17) * t, o + Offset(19, -8) * t], true);
  c
    ..drawRect(cuerpo, Paint()..color = Tono.clara)
    ..drawRect(cuerpo, _linea(1.3))
    ..drawRect(Rect.fromLTWH(o.dx + 3 * t, o.dy - 5.5 * t, 4 * t, 5.5 * t), _linea(1.1))
    ..drawPath(techo, Paint()..color = Tono.teja)
    ..drawPath(techo, _linea(1.3))
    ..drawLine(o + Offset(5, -16.5) * t, o + Offset(3.4, -8.5) * t, _linea(.8))
    ..drawLine(o + Offset(10, -16.5) * t, o + Offset(11.4, -8.5) * t, _linea(.8));
}

/// Tres pasadas de rotulador detrás de un título.
class _Rotulador extends CustomPainter {
  const _Rotulador(this.color);
  final Color color;
  @override
  bool shouldRepaint(_Rotulador o) => o.color != color;
  @override
  void paint(Canvas c, Size s) {
    final q = _linea(s.height * .36, color.withValues(alpha: .62));
    for (var k = 0; k < 3; k++) {
      final y = s.height * (.2 + .3 * k);
      c.drawPath(
          Path()
            ..moveTo(-4 + (k * 7 % 5) * 2, y)
            ..quadraticBezierTo(s.width * .5, y - 3 + k * 2, s.width - (k * 11 % 7) * 5, y - 2),
          q);
    }
  }
}

/// Un nombre en grande sobre un fondo oscuro.
TextStyle _tallada(double t, {Color color = Tono.crema}) => ax(t, color: color);
