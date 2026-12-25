/// El retrato de cada persona de Empalizada: dibujo limpio, para fichas y conversaciones.
///
/// La cara sale de la persona (piel, pelo, edad, oficio) y de lo que siente. Es la misma gente que se ve menuda en el mapa.
/// Todo está en una hoja de 100 × 100. Para un oficio nuevo basta un caso más en `_gorro`.
library;

import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'aldea_colores.dart';
import 'aldea_reglas.dart';

Color _mas(Color c, double n) => Color.lerp(c, n > 0 ? Colors.white : tintaA, n.abs())!;

class Retrato extends StatefulWidget {
  const Retrato(this.p, this.tam, {super.key, this.cara, this.vivo = false});
  final Persona p;
  final double tam;
  final Cara? cara;

  /// Parpadea de vez en cuando. Solo en grande: en una lista distrae.
  final bool vivo;
  @override
  State<Retrato> createState() => _RetratoState();
}

class _RetratoState extends State<Retrato> {
  Timer? _reloj;
  bool _cierra = false;

  void _espera() => _reloj = Timer(Duration(milliseconds: _cierra ? 130 : 2300 + widget.p.id * 631 % 1900), () {
        setState(() => _cierra = !_cierra);
        _espera();
      });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reloj?.cancel();
    if (widget.vivo && !MediaQuery.disableAnimationsOf(context)) _espera();
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p, k = widget.cara ?? caraDe(p);
    return SizedBox.square(dimension: widget.tam, child: CustomPaint(painter: _RetratoPintor(_Rasgos.de(p), k, _cierra || k == Cara.alegre && p.animo > 85)));
  }
}

/// Tu retrato: una capucha del color de tu abrigo.
class TuRetrato extends StatelessWidget {
  const TuRetrato(this.color, {super.key});
  final int color;
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _RetratoPintor(_Rasgos.tuyos(color), Cara.alegre, false), child: const SizedBox.expand());
}

/// Lo que hace falta saber de alguien para dibujarle. Es un `record` con nombre para comparar sin esfuerzo.
class _Rasgos {
  const _Rasgos(this.piel, this.pelo, this.ropa, this.rizo, this.oficio, {this.gorro, this.barba = false, this.menor = false, this.mayor = false, this.enferma = false, this.rebelde = false, this.marcas = const [], this.capucha = false});
  factory _Rasgos.de(Persona p) {
    return _Rasgos(p.enferma || p.mordida >= 0 ? const Color(0xFFA9C98A) : pieles[p.id * 3 % 4], pelos[peloDe(p)], p.menor ? const Color(0xFFE0B04C) : colorDe(p.oficio), p.id * 7 % 5, p.menor ? null : p.oficio, //
        gorro: p.menor ? const [Color(0xFFD8434E), Color(0xFF4E8CC4), Color(0xFF58A878), Color(0xFFE48FAB)][p.id % 4] : null,
        barba: conBarba(p),
        menor: p.menor,
        mayor: p.mayor,
        enferma: p.enferma || p.mordida >= 0,
        rebelde: p.rebelde,
        marcas: [for (final c in p.marcas) (c.que, c.duele)]);
  }
  factory _Rasgos.tuyos(int color) => _Rasgos(pieles[1], pelos[1], abrigos[color % abrigos.length], 0, null, capucha: true);
  final Color piel, pelo, ropa;
  final int rizo;
  final Oficio? oficio;
  final Color? gorro;
  final bool barba, menor, mayor, enferma, rebelde, capucha;

  /// Las cicatrices, y si todavía duelen. Las que ya no, se pintan de oro.
  final List<(Marca, bool)> marcas;

  Object get _todo => (piel, pelo, ropa, rizo, oficio, gorro, barba, menor, mayor, enferma, rebelde, capucha, marcas.join());
  @override
  bool operator ==(Object o) => o is _Rasgos && o._todo == _todo;
  @override
  int get hashCode => _todo.hashCode;
}

class _RetratoPintor extends CustomPainter {
  _RetratoPintor(this.r, this.cara, this.cierra);
  final _Rasgos r;
  final Cara cara;
  final bool cierra;
  @override
  bool shouldRepaint(_RetratoPintor o) => o.r != r || o.cara != cara || o.cierra != cierra;

  static const _tinta = Color(0xFF22161A);

  /// La línea de fuera, como la de las piezas del mapa.
  static final _canto = Paint()
    ..color = _tinta
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas c, Size s) {
    c
      ..save()
      ..scale(s.width / 100, s.height / 100)
      ..clipRect(const Rect.fromLTWH(0, 0, 100, 100));
    final cy = r.menor ? 55.0 : 50.0, rx = r.menor ? 22.0 : 23.0, ry = r.menor ? 22.0 : 26.0, cabeza = Rect.fromCenter(center: Offset(50, cy), width: rx * 2, height: ry * 2);
    void forma(Path p, Color k, [bool linea = true]) {
      c.drawPath(p, Paint()..color = k);
      if (linea) c.drawPath(p, _canto);
    }

    void ovalo(double x, double y, double w, double h, Color k, [bool linea = false]) {
      final q = Rect.fromCenter(center: Offset(x, y), width: w, height: h);
      c.drawOval(q, Paint()..color = k);
      if (linea) c.drawOval(q, _canto);
    }

    void trazo(Path p, Color k, double g) => c.drawPath(p, Paint()
      ..color = k
      ..style = PaintingStyle.stroke
      ..strokeWidth = g
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round);

    // El cráneo: ancho arriba y mentón suave.
    final craneo = Path()
      ..moveTo(50 - rx, cy - 4)
      ..cubicTo(50 - rx, cy - ry - 4, 50 + rx, cy - ry - 4, 50 + rx, cy - 4)
      ..cubicTo(50 + rx, cy + ry * .62, 50 + rx * .55, cy + ry, 50, cy + ry)
      ..cubicTo(50 - rx * .55, cy + ry, 50 - rx, cy + ry * .62, 50 - rx, cy - 4)
      ..close();

    // Por detrás: la capucha o la melena.
    if (r.capucha) {
      forma(Path()..addOval(Rect.fromCenter(center: Offset(50, cy - 1), width: 76, height: 80)), _mas(r.ropa, -.22));
      ovalo(50, cy, 66, 70, r.ropa);
      ovalo(50, cy + 2, 54, 60, _mas(r.ropa, -.45), true);
    } else if (r.rizo > 2 || r.menor && r.rizo.isEven) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(50, cy + 6), width: rx * 2 + 12, height: ry * 2 + 4), const Radius.circular(24)), Paint()..color = _mas(r.pelo, -.2));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(50, cy + 6), width: rx * 2 + 12, height: ry * 2 + 4), const Radius.circular(24)), _canto);
    }

    // El cuerpo: hombros, cuello y bufanda.
    final h = r.menor ? 84.0 : 81.0, ancho = r.menor ? 30.0 : 37.0;
    forma(
        Path()
          ..moveTo(50 - ancho, 101)
          ..cubicTo(50 - ancho, h + 2, 50 - ancho * .6, h - 2, 42, h - 3)
          ..lineTo(58, h - 3)
          ..cubicTo(50 + ancho * .6, h - 2, 50 + ancho, h + 2, 50 + ancho, 101)
          ..close(),
        r.ropa);
    forma(
        Path()
          ..moveTo(50 - ancho, 101)
          ..cubicTo(50 - ancho, h + 2, 50 - ancho * .6, h - 2, 42, h - 3)
          ..quadraticBezierTo(30, h + 6, 32, 101)
          ..close(),
        _mas(r.ropa, -.24), false);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(50, h - 4), width: 18, height: 16), const Radius.circular(6)), Paint()..color = _mas(r.piel, -.26));
    final bufanda = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(50, h + 2), width: 34, height: 10), const Radius.circular(5));
    c
      ..drawRRect(bufanda, Paint()..color = _mas(r.ropa, r.oficio == Oficio.sanador ? -.12 : .3))
      ..drawRRect(bufanda, _canto);

    // La cabeza.
    if (!r.capucha) {
      ovalo(50 - rx, cy + 3, 9, 12, _mas(r.piel, -.2), true);
      ovalo(50 + rx, cy + 3, 9, 12, _mas(r.piel, -.05), true);
    }
    forma(craneo, r.piel);
    c
      ..save()
      ..clipPath(craneo);
    // La luz viene de la derecha, y la sombra acaba de golpe.
    c.drawPath(Path.combine(PathOperation.difference, craneo, craneo.shift(const Offset(5.5, -4))), Paint()..color = _mas(Color.lerp(r.piel, const Color(0xFFB0503C), .3)!, -.12));
    if (r.barba) {
      forma(
          Path()
            ..moveTo(50 - rx - 2, cy + 3)
            ..quadraticBezierTo(50 - rx + 5, cy + 9, 39, cy + 10)
            ..quadraticBezierTo(50, cy + 6.5, 61, cy + 10)
            ..quadraticBezierTo(50 + rx - 5, cy + 9, 50 + rx + 2, cy + 3)
            ..lineTo(50 + rx + 2, cy + ry + 4)
            ..lineTo(50 - rx - 2, cy + ry + 4)
            ..close(),
          r.pelo);
    }
    // Las mejillas: el frío, o la risa.
    final rubor = r.enferma ? const Color(0xFF6E9A4F) : Color.lerp(r.piel, const Color(0xFFE2574C), cara == Cara.alegre || cara == Cara.enfado ? .55 : .32)!;
    if (!r.barba) {
      for (final x in [36.0, 64.0]) {
        c.drawOval(Rect.fromCenter(center: Offset(x, cy + 8), width: 11, height: 7), Paint()
          ..color = rubor.withValues(alpha: .55));
      }
    }
    c
      ..restore()
      ..drawPath(craneo, _canto);
    _pelo(c, cy, rx, ry, cabeza, craneo);
    _cara(c, cy, trazo, ovalo);
    for (final (m, duele) in r.marcas) {
      _marca(c, cy, rx, m, duele, trazo);
    }
    if (!r.capucha) _gorro(c, cy, rx, ry, forma, ovalo, trazo);
    if (r.enferma) {
      forma(
          Path()
            ..moveTo(70, cy - 14)
            ..quadraticBezierTo(75, cy - 6, 70, cy - 4)
            ..quadraticBezierTo(65, cy - 6, 70, cy - 14),
          const Color(0xFF7CC4EE));
    }
    c.restore();
  }

  /// Cada cicatriz tiene su sitio, para que quepan tres. La superada se repasa en oro, como una taza arreglada.
  void _marca(Canvas c, double cy, double rx, Marca m, bool duele, void Function(Path, Color, double) trazo) {
    const oro = Color(0xFFF2B01E), carne = Color(0xFFB23A3A);
    void raya(List<(double, double)> l, Color k, double g) {
      final p = Path()..moveTo(50 + l.first.$1, cy + l.first.$2);
      for (final (x, y) in l.skip(1)) {
        p.lineTo(50 + x, cy + y);
      }
      if (!duele) trazo(p, _tinta, g + 1.6);
      trazo(p, duele ? k : oro, g);
    }

    void mancha(double x, double y, double w, double h, Color k) {
      if (!duele) return raya([(x - w * .5, y + h * .4), (x - w * .15, y - h * .3), (x + w * .1, y + h * .2), (x + w * .5, y - h * .5)], oro, 1.9);
      c.drawOval(Rect.fromCenter(center: Offset(50 + x, cy + y), width: w, height: h), Paint()..color = k.withValues(alpha: .62));
    }

    switch (m) {
      case Marca.hielo:
        mancha(.5, 7, 9, 6, const Color(0xFF5C8FD6));
      case Marca.altura:
        raya([(-5.5, 3.6), (5.5, 2.4)], const Color(0xFFFBF3E2), 4.6);
        if (duele) raya([(-1.4, 3.1), (1.4, 2.9)], const Color(0xFFCFA98A), 2.6);
      case Marca.fuego:
        mancha(-14, 10, 13, 13, carne);
        if (duele) mancha(-12, 14, 8, 8, const Color(0xFF8E2C2C));
      case Marca.colmillo:
        for (final d in const [0.0, 4.4, 8.8]) {
          raya([(8 + d, 5), (5 + d, 15)], carne, 1.8);
        }
      case Marca.bosque:
        raya([(-9, 19), (3, 21.5)], carne, 1.8);
        raya([(-6, 22), (-1, 17.5)], carne, 1.6);
      case Marca.hambre:
        for (final d in const [-1.0, 1.0]) {
          raya([(d * 18, 7), (d * 13.5, 13), (d * 13, 18)], _mas(r.piel, -.42), 2);
        }
      case Marca.silla:
        // Un crespón en la solapa.
        raya([(17, 34), (22, 42)], _tinta, 4.4);
        raya([(22, 34), (17, 42)], _tinta, 4.4);
      case Marca.fiebre:
        for (final d in const [-9.5, 9.5]) {
          raya([(d - 5, 6), (d, 8.4), (d + 5, 6)], const Color(0xFF7B5C8E), 2);
        }
      case Marca.celda:
        mancha(9.5, 6, 14, 7, const Color(0xFF6B4A8E));
      case Marca.soledad:
        raya([(-rx + 1, -10), (-rx + 3, 2), (-rx + 1, 9)], const Color(0xFFE9E6EE), 3.4);
    }
  }

  /// Cinco cortes. El flequillo sigue la forma del cráneo.
  void _pelo(Canvas c, double cy, double rx, double ry, Rect cabeza, Path craneo) {
    final q = Paint()..color = r.pelo, alto = cy - ry - 1.5;
    void mata(Path p) => c
      ..drawPath(p, q)
      ..save()
      ..clipPath(p)
      ..drawPath(Path.combine(PathOperation.difference, p, p.shift(const Offset(5, -3))), Paint()..color = _mas(r.pelo, -.3))
      ..restore()
      ..drawPath(p, _canto);
    Path casco(double baja, double izq, double der) => Path()
      ..moveTo(50 - rx - 2, cy + baja)
      ..cubicTo(50 - rx - 4, alto - 7, 50 + rx + 4, alto - 7, 50 + rx + 2, cy + baja)
      ..quadraticBezierTo(50 + rx - 1, cy - 8, 50 + der, cy - 12)
      ..quadraticBezierTo(50, cy - 17, 50 - izq, cy - 12)
      ..quadraticBezierTo(50 - rx + 1, cy - 8, 50 - rx - 2, cy + baja)
      ..close();
    switch (r.rizo) {
      case 0:
        mata(Path()
              ..moveTo(50 - rx - 2, cy + 1)
              ..cubicTo(50 - rx - 5, alto - 8, 50 + rx + 5, alto - 8, 50 + rx + 2, cy + 1)
              ..quadraticBezierTo(50 + rx - 2, cy - 9, 50 + 12, cy - 13)
              ..quadraticBezierTo(44, cy - 9, 50 - rx + 3, cy - 12)
              ..quadraticBezierTo(50 - rx, cy - 5, 50 - rx - 2, cy + 1)
              ..close());
      case 1:
        // Primero la línea de todos los rizos y luego su color: queda una sola mata.
        for (final k in [_canto, q]) {
          for (var i = 0; i < 7; i++) {
            final g = pi + pi * i / 6;
            c.drawCircle(Offset(50 + cos(g) * (rx - 1), cy - 5 + sin(g) * (ry - 6)), 8.5, k);
          }
        }
        c.drawPath(casco(-4, 13, 13), q);
      case 2:
        c
          ..drawCircle(Offset(50, alto - 3), 9, q)
          ..drawCircle(Offset(50, alto - 3), 9, _canto);
        mata(casco(0, 14, 14));
      case 3:
        mata(Path()
              ..moveTo(50 - rx - 3, cy + 12)
              ..cubicTo(50 - rx - 7, alto - 8, 50 + rx + 7, alto - 8, 50 + rx + 3, cy + 12)
              ..quadraticBezierTo(50 + rx - 2, cy - 6, 52, cy - 15)
              ..quadraticBezierTo(50 - rx + 2, cy - 6, 50 - rx - 3, cy + 12)
              ..close());
      default:
        mata(Path()
              ..moveTo(50 - rx - 3, cy + 10)
              ..cubicTo(50 - rx - 7, alto - 8, 50 + rx + 7, alto - 8, 50 + rx + 3, cy + 10)
              ..lineTo(50 + rx - 2, cy - 8)
              ..quadraticBezierTo(50, cy - 11, 50 - rx + 2, cy - 8)
              ..close());
    }
  }

  /// Los ojos, las cejas y la boca: lo que siente.
  void _cara(Canvas c, double cy, void Function(Path, Color, double) trazo, void Function(double, double, double, double, Color) ovalo) {
    final ey = cy + 1, susto = cara == Cara.susto;
    for (final d in const [-1, 1]) {
      final x = 50 + d * 9.5;
      if (cierra) {
        trazo(
            Path()
              ..moveTo(x - 4, ey + 1)
              ..quadraticBezierTo(x, cara == Cara.alegre ? ey - 3.5 : ey + 3, x + 4, ey + 1),
            _tinta, 2.2);
      } else {
        if (susto) ovalo(x, ey, 11, 12, Colors.white);
        ovalo(x, ey, susto ? 5 : 6.4, susto ? 5.5 : 8, _tinta);
        ovalo(x + 1.3, ey - 1.8, 2.2, 2.4, Colors.white);
        if (cara == Cara.triste) ovalo(x + 1, ey + 2, 1.6, 1.4, const Color(0xBFFFFFFF));
      }
      // La punta de dentro y la de fuera.
      final (dentro, fuera, curva) = switch (cara) {
        Cara.enfado => (3.4, -1.6, 0.0),
        Cara.triste => (-2.6, 1.6, -.6),
        Cara.susto => (-3.6, -1.2, -1.6),
        Cara.alegre => (-.6, -.2, -2.2),
        Cara.normal => (0.0, .4, -1.4),
      };
      final by = ey - 8.6;
      trazo(
          Path()
            ..moveTo(x - d * 4.6, by + dentro)
            ..quadraticBezierTo(x, by + (dentro + fuera) / 2 + curva, x + d * 5, by + fuera),
          _mas(r.pelo, r.mayor ? -.12 : -.3), 2.5);
      if (r.mayor) {
        trazo(
            Path()
              ..moveTo(x + d * 7, ey + 1)
              ..lineTo(x + d * 9.4, ey - .4),
            _mas(r.piel, -.22), 1);
      }
    }
    trazo(
        Path()
          ..moveTo(50.6, ey + 4)
          ..quadraticBezierTo(53.6, ey + 8.4, 49.6, ey + 8.8),
        _mas(r.piel, -.26), 1.7);
    final by = cy + 14.5, labio = Color.lerp(r.piel, const Color(0xFF7A1F2A), .75)!;
    switch (cara) {
      case Cara.normal:
        trazo(
            Path()
              ..moveTo(45.6, by)
              ..quadraticBezierTo(50.5, by + 1.8, 55, by - .6),
            labio, 2);
      case Cara.alegre:
        final boca = Path()
          ..moveTo(42.6, by - 1.6)
          ..quadraticBezierTo(50, by + .4, 57.4, by - 1.6)
          ..quadraticBezierTo(56, by + 7, 50, by + 7)
          ..quadraticBezierTo(44, by + 7, 42.6, by - 1.6)
          ..close();
        c
          ..drawPath(boca, Paint()..color = const Color(0xFF6E2030))
          ..save()
          ..clipPath(boca)
          ..drawRect(Rect.fromLTWH(42, by - 3, 16, 4.4), Paint()..color = Colors.white)
          ..drawOval(Rect.fromCenter(center: Offset(50, by + 7), width: 9, height: 5), Paint()..color = const Color(0xFFE4707A))
          ..restore();
      case Cara.triste:
        trazo(
            Path()
              ..moveTo(45, by + 2.4)
              ..quadraticBezierTo(50, by - 2.2, 55, by + 2.4),
            labio, 2);
        ovalo(38.6, ey + 8.6, 3, 4.6, const Color(0xFF7CC4EE));
      case Cara.enfado:
        trazo(
            Path()
              ..moveTo(44.6, by + 2)
              ..quadraticBezierTo(50, by - 1.4, 55.4, by + 2),
            labio, 2.6);
      case Cara.susto:
        ovalo(50, by + 2, 6.5, 7.5, const Color(0xFF6E2030));
    }
    if (r.menor) {
      for (final (x, y) in const [(36.0, 5.6), (39.0, 7.4), (61.0, 7.4), (64.0, 5.6)]) {
        ovalo(x, cy + y, 1.3, 1.3, _mas(r.piel, -.3));
      }
    }
  }

  /// Lo que lleva en la cabeza según el oficio.
  void _gorro(Canvas c, double cy, double rx, double ry, void Function(Path, Color, [bool]) forma, void Function(double, double, double, double, Color, [bool]) ovalo, void Function(Path, Color, double) trazo) {
    final borde = cy - 11, alto = cy - ry - 4;
    void casquete(Color k, {double sube = 6, double aire = 3, double baja = 0}) {
      final p = Path()
        ..moveTo(50 - rx - aire, borde + baja)
        ..cubicTo(50 - rx - aire, alto - sube, 50 + rx + aire, alto - sube, 50 + rx + aire, borde + baja)
        ..quadraticBezierTo(50, borde - 3 + baja, 50 - rx - aire, borde + baja)
        ..close();
      forma(p, k);
      c
        ..save()
        ..clipPath(p)
        ..drawPath(Path.combine(PathOperation.difference, p, p.shift(const Offset(6, -3))), Paint()..color = _mas(k, -.24))
        ..restore()
        ..drawPath(p, _canto);
    }

    void vuelta(Color k, {double ancho = 4, double alto = 9}) {
      final q = RRect.fromRectAndRadius(Rect.fromLTRB(50 - rx - ancho, borde - 5, 50 + rx + ancho, borde - 5 + alto), Radius.circular(alto / 2));
      c
        ..drawRRect(q, Paint()..color = k)
        ..drawRRect(q, _canto);
    }

    void ala(Color k, double ancho, [double grosor = 9]) => ovalo(50, borde - 1, ancho * 2, grosor, k, true);

    if (r.rebelde) {
      casquete(rojoA, sube: 4);
      forma(
          Path()
            ..moveTo(50 - rx - 2, borde - 3)
            ..lineTo(13, borde + 6)
            ..lineTo(19, borde - 4)
            ..close(),
          _mas(rojoA, -.2));
      return;
    }
    if (r.gorro case final k?) {
      casquete(k, sube: 8);
      vuelta(_mas(k, .32));
      ovalo(50, alto - 5, 13, 13, Colors.white, true);
      return;
    }
    switch (r.oficio) {
      case Oficio.cazador:
        casquete(const Color(0xFF8A5A38), sube: 5);
        trazo(
            Path()
              ..moveTo(68, borde - 6)
              ..quadraticBezierTo(78, borde - 20, 75, borde - 29),
            const Color(0xFFD8434E), 4);
        ala(const Color(0xFF6B4632), 36);
        vuelta(const Color(0xFFD9A441), ancho: 0, alto: 4);
      case Oficio.pescador:
        casquete(const Color(0xFFFFD27A), sube: 6);
        ala(const Color(0xFFE9B24A), 38, 11);
      case Oficio.carnicero:
        casquete(Colors.white, sube: 2, aire: 1);
        vuelta(const Color(0xFFDDE5EC), ancho: 1, alto: 8);
      case Oficio.lenador:
        casquete(const Color(0xFFC2512F), sube: 9);
        vuelta(const Color(0xFF8E3A22));
        ovalo(50, alto - 6, 12, 12, const Color(0xFFFFF4E4), true);
      case Oficio.constructor:
        casquete(const Color(0xFFF0B63F), sube: 7);
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(46, alto - 1, 54, borde - 2), const Radius.circular(4)), Paint()..color = const Color(0xFFFFD98A));
        ala(const Color(0xFFD99C2B), 31, 7);
      case Oficio.herrero:
        vuelta(const Color(0xFF3D4259), ancho: 1, alto: 6);
        for (final x in const [40.0, 60.0]) {
          ovalo(x, borde - 4, 16, 14, const Color(0xFF9AA3B5), true);
          ovalo(x, borde - 4, 11, 9.5, const Color(0xFF26304F));
          ovalo(x + 2, borde - 6, 3.4, 2.6, const Color(0x99FFFFFF));
        }
      case Oficio.guardia:
        ovalo(50, alto - 6, 8, 16, rojoA, true);
        casquete(const Color(0xFFAEB8C8), sube: 6, aire: 4);
        for (final x in [50 - rx - 5, 50 + rx - 2]) {
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, borde - 2, 7, 24), const Radius.circular(3.5)), Paint()..color = const Color(0xFF8F9AAE));
        }
        vuelta(const Color(0xFF6C7890), alto: 5);
      case Oficio.sanador:
        casquete(Colors.white, sube: 5, aire: 4, baja: 2);
        c
          ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(50, borde - 10), width: 4, height: 12), const Radius.circular(1.5)), Paint()..color = rojoA)
          ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(50, borde - 10), width: 12, height: 4), const Radius.circular(1.5)), Paint()..color = rojoA);
      case Oficio.educador:
        casquete(const Color(0xFF5C4585), sube: 0, aire: 1);
        forma(
            Path()
              ..moveTo(50, alto - 11)
              ..lineTo(86, alto + 1)
              ..lineTo(50, alto + 12)
              ..lineTo(14, alto + 1)
              ..close(),
            const Color(0xFF7D62A8));
        trazo(
            Path()
              ..moveTo(50, alto + 1)
              ..lineTo(76, alto + 5)
              ..lineTo(76, alto + 17),
            const Color(0xFFFFD27A), 2);
      case Oficio.inventor:
        for (final x in const [40.5, 59.5]) {
          c
            ..drawCircle(Offset(x, cy + 1), 8.4, Paint()..color = const Color(0x33BFE6FF))
            ..drawCircle(Offset(x, cy + 1), 8.4, Paint()
              ..color = const Color(0xFFD99C2B)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4);
        }
        trazo(
            Path()
              ..moveTo(48.4, cy)
              ..quadraticBezierTo(50, cy - 1.6, 51.6, cy),
            const Color(0xFFD99C2B), 2.4);
      case Oficio.explorador:
        casquete(const Color(0xFF7C9A45), sube: 8, aire: 4);
        for (final x in [50 - rx - 6, 50 + rx - 3]) {
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, borde - 4, 9, 27), const Radius.circular(4.5)), Paint()..color = const Color(0xFF5F7A32));
        }
        vuelta(const Color(0xFFF1E6CF), alto: 8);
      case Oficio.hogar:
        casquete(const Color(0xFFD98CA4), sube: 6, aire: 4, baja: 1);
        for (final (x, y) in const [(34.0, -8.0), (44.0, -15.0), (55.0, -10.0), (65.0, -15.0), (48.0, -4.0)]) {
          ovalo(x, borde + y, 3.2, 3.2, Colors.white);
        }
      case Oficio.cantero:
        casquete(const Color(0xFF9A917B), sube: 5);
        ala(const Color(0xFF7A725F), 32, 8);
        ovalo(50, borde - 9, 11, 11, const Color(0xFFFFE6A6), true);
        ovalo(50, borde - 9, 6, 6, Colors.white);
      case null:
        break;
    }
  }
}
