part of 'aldea.dart';

/// De qué están hechos los menús de Empalizada. Son tres cosas del mismo mundo que el mapa, con su línea de tinta y su sombra al suroeste:
///
/// - **Madera**: lo que se pulsa (tabla clara o pintada) y los tableros de arriba (oscura).
/// - **Pergamino**: lo que se lee.
/// - **Tronco**: los botones redondos y el filo de los paneles, como los de la empalizada.
///
/// Las texturas son casi blancas y las hace `herramientas/pintor/materiales.py`. El color se da aquí, al pintar.
enum _De { pergamino, marco, madera, tronco }

/// Una hoja de pergamino. Con `sombra` de 3 o más va montada en un marco de palos atados, que es lo que flota sobre el mapa.
Decoration _hoja(Color c, {Color? borde, double sombra = 0, double curva = _curva}) => _Materia(sombra >= 3 ? _De.marco : _De.pergamino, c, borde: borde, sombra: sombra, curva: curva);

/// Una tabla, o varias juntas si es alta. `veta` cambia el trozo de madera, para que dos botones seguidos no sean iguales.
Decoration _tablero(Color c, {double sombra = 1.5, int veta = 0, bool elegida = false}) => _Materia(_De.madera, c, sombra: sombra, veta: veta, elegida: elegida, curva: 8);

class _Materia extends Decoration {
  _Materia(this.que, this.color, {this.borde, this.sombra = 0, this.curva = _curva, this.veta = 0, this.elegida = false}) : nieve = que == _De.marco || que == _De.madera && color == Tono.tablero ? nevado : 0;
  final _De que;
  final Color color;
  final Color? borde;
  final double sombra, curva, nieve;
  final int veta;
  final bool elegida;

  /// Cuánta nieve hay fuera, de 0 a 1. Cuaja también encima de los marcos.
  static double nevado = 0;

  Object get _todo => (que, color, borde, sombra, curva, nieve, veta, elegida);
  @override
  bool operator ==(Object o) => o is _Materia && o._todo == _todo;
  @override
  int get hashCode => _todo.hashCode;

  static const palo = 9.0;
  @override
  EdgeInsetsGeometry get padding => que == _De.marco ? const EdgeInsets.all(5) : EdgeInsets.zero;
  @override
  bool get isComplex => true;
  @override
  Path getClipPath(Rect rect, TextDirection textDirection) => que == _De.marco ? (Path()..addRect(rect.deflate(palo - 1))) : _corte(rect);
  @override
  bool hitTest(Size size, Offset position, {TextDirection? textDirection}) => true;
  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _MateriaPintor(this, onChanged);

  /// El borde, cortado a mano. Cada punto se desvía según lo lejos que está de su esquina, así que no baila si la hoja crece.
  Path _corte(Rect r) {
    final corta = r.shortestSide / 2, redonda = curva >= corta - .5, q = que == _De.madera ? 7.0 : redonda ? corta : min(corta, curva * .55), a = redonda || r.shortestSide < 40 ? .5 : que == _De.madera ? .9 : 1.5, l = <Offset>[];
    double n(double x, int s) => (sin(x * .11 + s * 2.1) * .5 + sin(x * .29 + s * 5.3) * .33 + sin(x * .83 + s) * .3) * a;
    void lado(Offset o, Offset d, Offset fuera, double largo, int s) {
      for (var x = 0.0; x < largo; x += 6) {
        l.add(o + d * x + fuera * n(x, s));
      }
    }

    void esquina(Offset o, double g) {
      for (var k = 0; k <= (redonda ? 10 : 3); k++) {
        l.add(o + Offset.fromDirection(g + pi / 2 * k / (redonda ? 10 : 3), q - (!redonda && k.isOdd ? a * .5 : 0)));
      }
    }

    lado(Offset(r.left + q, r.top), const Offset(1, 0), const Offset(0, -1), r.width - q * 2, veta % 7);
    esquina(Offset(r.right - q, r.top + q), -pi / 2);
    lado(Offset(r.right, r.top + q), const Offset(0, 1), const Offset(1, 0), r.height - q * 2, veta % 7 + 1);
    esquina(Offset(r.right - q, r.bottom - q), 0);
    lado(Offset(r.right - q, r.bottom), const Offset(-1, 0), const Offset(0, 1), r.width - q * 2, veta % 7 + 2);
    esquina(Offset(r.left + q, r.bottom - q), pi / 2);
    lado(Offset(r.left, r.bottom - q), const Offset(0, -1), const Offset(-1, 0), r.height - q * 2, veta % 7 + 3);
    esquina(Offset(r.left + q, r.top + q), pi);
    return Path()..addPolygon(l, true);
  }
}

/// La textura con el color puesto. Sin cargar todavía, el color y ya está.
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
  _MateriaPintor(this.d, super.onChanged) {
    if (onChanged != null) Texturas.materiales.addListener(onChanged!);
  }
  final _Materia d;
  @override
  void dispose() {
    if (onChanged != null) Texturas.materiales.removeListener(onChanged!);
    super.dispose();
  }

  static const _sombra = Color(0x73160E1A);

  @override
  void paint(Canvas c, Offset o, ImageConfiguration i) {
    c
      ..save()
      ..translate(o.dx, o.dy);
    final r = Offset.zero & i.size!;
    switch (d.que) {
      case _De.pergamino:
        _pergamino(c, r);
      case _De.marco:
        _marco(c, r);
      case _De.madera:
        _madera(c, r);
      case _De.tronco:
        _tronco(c, r);
    }
    c.restore();
  }

  void _pergamino(Canvas c, Rect r) {
    final p = d._corte(r);
    if (d.sombra > 0) c.drawPath(p.shift(Offset(-1.5, 1.5 + d.sombra)), Paint()..color = _sombra);
    c
      ..drawPath(p, _tenida('pergamino', d.color))
      ..save()
      ..clipPath(p);
    // El filo, tostado.
    if (r.shortestSide > 40) c.drawPath(p, _linea(9, const Color(0x24743F14)));
    if (d.borde case final k?) c.drawPath(p, _linea(8, k));
    c
      ..restore()
      ..drawPath(p, _linea(1.8));
  }

  /// Sombra y luz de canto duro, como las piezas del mapa.
  void _canto(Canvas c, Path p, double g, {double fuerza = 1}) {
    c
      ..save()
      ..clipPath(p)
      ..drawPath(Path.combine(PathOperation.difference, p, p.shift(Offset(g * .8, -g))), Paint()..color = const Color(0xFF3A1D18).withValues(alpha: .42 * fuerza))
      ..drawPath(Path.combine(PathOperation.difference, p, p.shift(Offset(-g * .5, g * .6))), Paint()..color = const Color(0xFFFFF4DA).withValues(alpha: .42 * fuerza))
      ..restore();
  }

  void _madera(Canvas c, Rect r) {
    final p = d._corte(r), v = d.veta;
    if (d.sombra > 0) c.drawPath(p.shift(const Offset(-2, 4)), Paint()..color = _sombra);
    c.drawPath(p, _tenida('madera', d.color, de: Offset(-(v * 37 % 360).toDouble(), -(v * 23 % 100).toDouble())));
    // Más de un palmo de alto: son varias tablas.
    final n = max(1, (r.height / 44).floor());
    for (var k = 1; k < n; k++) {
      final y = r.top + r.height * k / n + (v + k).remainder(3) - 1;
      c
        ..drawLine(Offset(r.left + 2, y), Offset(r.right - 2, y + (k.isEven ? 1 : -1)), _linea(1.6, tinta.withValues(alpha: .34)))
        ..drawLine(Offset(r.left + 2, y + 1.6), Offset(r.right - 2, y + 1.6 + (k.isEven ? 1 : -1)), _linea(1, const Color(0x52FFF4DA)));
    }
    _canto(c, p, 3.2);
    if (r.width > 130) {
      for (final x in [r.left + 7, r.right - 7]) {
        for (final y in n > 1 ? [r.top + r.height / n / 2, r.bottom - r.height / n / 2] : [r.center.dy]) {
          c
            ..drawCircle(Offset(x, y), 2.5, Paint()..color = tinta)
            ..drawCircle(Offset(x + .5, y - .6), 1.1, Paint()..color = const Color(0xFFC9C4CC));
        }
      }
    }
    if (d.elegida) c.drawPath(d._corte(r.deflate(4)), _linea(1.8, const Color(0xE6FFF4DA)));
    c.drawPath(p, _linea(d.elegida ? 3 : 2.2));
    if (d.nieve > 0) _nieva(c, r.left + 7, r.right - 7, r.top + 1, 4.5 * d.nieve);
  }

  void _tronco(Canvas c, Rect r) {
    final h = Texturas.icono('tronco'), o = r.center, k = r.shortestSide / 2;
    if (d.sombra > 0) c.drawCircle(o + const Offset(-2, 4), k - 1, Paint()..color = _sombra);
    if (h == null) {
      c
        ..drawCircle(o, k, Paint()..color = d.color)
        ..drawCircle(o, k - 1, _linea(2));
      return;
    }
    final q = Paint()..filterQuality = FilterQuality.medium;
    if (d.color != Tono.tabla) q.colorFilter = ColorFilter.mode(d.color, BlendMode.modulate);
    c.drawImageRect(h, Rect.fromLTWH(0, 0, h.width.toDouble(), h.height.toDouble()), Rect.fromCircle(center: o, radius: k + 1), q);
  }

  /// Cuatro palos atados con cuerda por las esquinas, y el pergamino tirante en medio.
  void _marco(Canvas c, Rect r) {
    const g = _Materia.palo;
    final dentro = Path()..addRect(r.deflate(g / 2));
    c
      ..drawPath(Path()..addRect(r.shift(const Offset(-3, 6))), Paint()..color = _sombra)
      ..drawPath(dentro, _tenida('pergamino', d.color))
      ..save()
      ..clipPath(dentro)
      ..drawPath(dentro, _linea(20, const Color(0x24743F14)))
      ..drawRect(Rect.fromLTRB(r.left, r.top, r.right, r.top + g + 3), Paint()..color = const Color(0x33160E1A))
      ..drawRect(Rect.fromLTRB(r.right - g - 3, r.top, r.right, r.bottom), Paint()..color = const Color(0x33160E1A))
      ..restore();
    void palo(Rect q, bool enPie) {
      final p = d._corte(q);
      c
        ..drawPath(p, _tenida('madera', Tono.palo, de: enPie ? Offset(q.right, 0) : q.topLeft, enPie: enPie))
        ..save()
        ..clipPath(p)
        ..drawRect(enPie ? Rect.fromLTWH(q.left, q.top, 3, q.height) : Rect.fromLTRB(q.left, q.bottom - 3, q.right, q.bottom), Paint()..color = const Color(0x5E2A1414))
        ..drawRect(enPie ? Rect.fromLTRB(q.right - 2.4, q.top, q.right, q.bottom) : Rect.fromLTWH(q.left, q.top, q.width, 2.4), Paint()..color = const Color(0x4DFFF0CF))
        ..restore()
        ..drawPath(p, _linea(1.8));
    }

    palo(Rect.fromLTRB(r.left, r.top - 3, r.left + g, r.bottom + 3), true);
    palo(Rect.fromLTRB(r.right - g, r.top - 3, r.right, r.bottom + 3), true);
    palo(Rect.fromLTRB(r.left - 3, r.top, r.right + 3, r.top + g), false);
    palo(Rect.fromLTRB(r.left - 3, r.bottom - g, r.right + 3, r.bottom), false);
    if (d.nieve > 0) _nieva(c, r.left + 12, r.right - 12, r.top + 1, 6 * d.nieve);
    for (final (x, y, s) in [(r.left, r.top, 1), (r.right - g, r.top, -1), (r.left, r.bottom - g, -1), (r.right - g, r.bottom - g, 1)]) {
      final q = RRect.fromRectAndRadius(Rect.fromLTWH(x - 1.5, y - 1.5, g + 3, g + 3), const Radius.circular(3));
      c
        ..drawRRect(q, Paint()..color = const Color(0xFFE3CB97))
        ..save()
        ..clipRRect(q);
      for (var k = -2; k < 5; k++) {
        c.drawLine(Offset(x + k * 4 - 2, s > 0 ? y - 2 : y + g + 2), Offset(x + k * 4 + 6, s > 0 ? y + g + 2 : y - 2), _linea(1.2, const Color(0xFF8A6236)));
      }
      c
        ..restore()
        ..drawRRect(q, _linea(1.8));
    }
  }

  /// La nieve que se posa en lo alto, a montones desiguales.
  void _nieva(Canvas c, double x0, double x1, double y, double alto) {
    if (alto < 1.5) return;
    final p = Path()..moveTo(x0, y + 1.5);
    var k = 0;
    for (var x = x0; x < x1 - 4; k++) {
      final w = min(x1 - x, 13.0 + (k * 7 + x1.round()) % 17);
      p.quadraticBezierTo(x + w / 2, y - alto * (1.1 + (k * 5 % 4) * .3), x + w, y + (x + w >= x1 - 4 ? 1.5 : -alto * .25));
      x += w;
    }
    p
      ..lineTo(x1 - 3, y + 3)
      ..lineTo(x0 + 3, y + 3)
      ..close();
    c
      ..drawPath(p, Paint()..color = const Color(0xFFF2F7FC))
      ..save()
      ..clipPath(p)
      ..drawRect(Rect.fromLTRB(x0, y + .6, x1, y + 4), Paint()..color = const Color(0xFFB9CBE0))
      ..restore()
      ..drawPath(p, _linea(1.4));
  }
}

/// El filo de los paneles: la empalizada vista desde arriba, tronco a tronco.
class _Filo extends StatelessWidget {
  const _Filo();
  static const alto = 27.0;
  @override
  Widget build(BuildContext context) => SizedBox(height: alto, width: double.infinity, child: ValueListenableBuilder(valueListenable: Texturas.materiales, builder: (_, v, _) => CustomPaint(painter: _FiloPintor(v, _Materia.nevado))));
}

class _FiloPintor extends CustomPainter {
  const _FiloPintor(this.listo, this.nieve);
  final bool listo;
  final double nieve;
  @override
  bool shouldRepaint(_FiloPintor o) => o.listo != listo || o.nieve != nieve;
  @override
  void paint(Canvas c, Size s) {
    final h = Texturas.icono('tronco'), n = (s.width / 21).ceil(), q = Paint()..filterQuality = FilterQuality.medium;
    for (var k = 0; k <= n; k++) {
      final o = Offset(s.width * k / n, s.height / 2 + sin(k * 2.7) * 1.6), r = 13.2 + sin(k * 5.1) * 1.3;
      if (h == null) {
        c
          ..drawCircle(o, r, Paint()..color = Tono.tabla)
          ..drawCircle(o, r, _linea(2));
        continue;
      }
      c
        ..save()
        ..translate(o.dx, o.dy)
        ..rotate(sin(k * 9.7) * .35)
        ..drawImageRect(h, Rect.fromLTWH(0, 0, h.width.toDouble(), h.height.toDouble()), Rect.fromCircle(center: Offset.zero, radius: r), q)
        ..restore();
      if (nieve > .2 && k % 4 != 1) {
        final p = Path()..addOval(Rect.fromCenter(center: o + Offset(1.5, -r * .5), width: r * 1.5, height: r * .95 * nieve));
        c
          ..drawPath(p, Paint()..color = const Color(0xFFF2F7FC))
          ..drawPath(p, _linea(1.3));
      }
    }
  }
}

/// Letras tajadas en claro con canto de tinta: el nombre de un panel.
TextStyle _tallada(double t, {Color color = const Color(0xFFFFF3D9)}) => ax(t, color: color).copyWith(shadows: [
      for (var k = 0; k < 12; k++) Shadow(color: tinta, offset: Offset.fromDirection(k * pi / 6, t * .085)),
      Shadow(color: tinta, offset: Offset(-t * .06, t * .15)),
    ]);
