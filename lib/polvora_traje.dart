/// El traje de Pólvora: todo lo que se ve fuera del tablero. Letra, iconos, piezas dibujadas a trazo y telones.
/// El tablero sigue en píxel (`polvora_escena.dart`); lo de aquí, no.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'polvora_escena.dart' show azul, borde, cian, hueso, lugares, noche, noche2, oro, sangre, violeta;
import 'polvora_reglas.dart';

/// La letra de los menús: Rakkas para lo que se anuncia y Alegreya Sans para lo que se lee.
TextStyle tx(double t, {Color color = hueso}) => t >= 25
    ? TextStyle(fontFeatures: const [FontFeature.liningFigures()], fontFamily: 'Rakkas', fontSize: t * 1.12, height: 1.08, color: color)
    : TextStyle(fontFeatures: const [FontFeature.liningFigures()], fontFamily: 'AlegreyaSans', fontSize: t * 1.04, height: 1.2, color: color, fontWeight: t >= 19 ? FontWeight.w800 : FontWeight.w500);

const _coral = Color(0xFFFF8A8F), _cuero = Color(0xFFEDBE8C), _acero = Color(0xFFB4BEE4), _claro = Color(0xFFFFF9E8), _oro2 = Color(0xFFF0B455);
const _tinta = {
  'moneda': oro, 'estrella': oro, 'pistolero': oro, 'botin': oro, 'coleccionista': oro, 'ficha': oro, 'trucada': oro, 'bala': oro, 'gatillo': oro, 'ultimo': oro, 'hoy': oro, //
  'manzana': _coral, 'barril': _coral, 'nitro': _coral, 'granada': _coral, 'calavera': _coral, 'piromano': _coral, 'lanzallamas': _coral, 'polvora': _coral, 'doble': _coral, //
  'relicario': cian, 'animas': cian, 'frio': cian, 'relampago': cian, 'redondo': cian, 'pozo': cian, 'lapida': cian, //
  'caja': _cuero, 'cesta': _cuero, 'cestas': _cuero, 'bumeran': _cuero, 'botas': _cuero, 'matrioska': _cuero, //
  'hierro': _acero, 'yunque': _acero, 'navaja': _acero, 'cuchillo': _acero, 'canon': _acero, 'perforante': _acero, 'bayoneta': _acero, 'chaleco': _acero, 'barrera': _acero, 'trinchera': _acero,
};

/// Un dibujo por su nombre. Las seis piezas salen con cara; lo demás es un icono de `assets/polvora`.
class Dibujo extends StatelessWidget {
  const Dibujo(this.nombre, this.lado, {super.key, this.bando = 0, this.color, this.icono = false}) : codigo = null;
  const Dibujo.pieza(int this.codigo, this.lado, {super.key, this.nombre = ''}) : bando = 0, color = null, icono = false;
  final String nombre;
  final int? codigo;
  final double lado;
  final int bando;
  final Color? color;

  /// Aunque sea una pieza, solo su silueta.
  final bool icono;

  static int? _pieza(String n, int bando) {
    final f = Ficha.values.where((x) => x.name == n).firstOrNull;
    return f == null ? null : codigoPieza(bando, f);
  }

  static int codigoPieza(int bando, Ficha f) => f.index + 1 | bando << 3;

  @override
  Widget build(BuildContext context) {
    final c = codigo ?? (icono ? null : _pieza(nombre, bando));
    if (c != null && esPieza(c)) {
      final arma = armaDe(c);
      return SizedBox.square(
        dimension: lado,
        child: Stack(fit: StackFit.expand, children: [
          CustomPaint(painter: Figura(c, codigo == null ? '' : nombre)),
          if (arma != null) Align(alignment: Alignment.bottomRight, child: _icono(arma.name, lado * .46, _claro)),
        ]),
      );
    }
    return _icono(c == null ? nombre : (c == barrera ? 'barrera' : 'barril'), lado, color);
  }

  static Widget _icono(String n, double lado, Color? color) => Image.asset('assets/polvora/$n.webp', width: lado, height: lado, color: color ?? _tinta[n] ?? hueso, excludeFromSemantics: true, filterQuality: FilterQuality.medium);
}

/// Una pieza de ajedrez con cara, a trazo limpio. Lo que lleva encima dice quién es.
class Figura extends CustomPainter {
  const Figura(this.pieza, this.nombre);
  final int pieza;
  final String nombre;

  static const _marfil = [Color(0xFFFFFBF0), Color(0xFFF6DFB6), Color(0xFFC49C80)], _media = [Color(0xFF8C93EE), Color(0xFF4A55B8), Color(0xFF252C70)], _dorado = [Color(0xFFFFF6D2), Color(0xFFFFCB62), Color(0xFFB9772D)];

  /// Un contorno igual por los dos lados: anchura a cada altura, de arriba abajo, y todo en curvas.
  static Path _torno(List<(double, double)> l) {
    final p = Path()..moveTo(50 - l.first.$1, l.first.$2)..lineTo(50 + l.first.$1, l.first.$2);
    void baja(Iterable<(double, double)> m, double s) {
      final v = m.toList();
      for (var i = 1; i < v.length; i++) {
        final (a, b) = v[i - 1];
        final (c, d) = v[i];
        final medio = (b + d) / 2;
        p.cubicTo(50 + a * s, medio, 50 + c * s, medio, 50 + c * s, d);
      }
    }

    baja(l, 1);
    p.lineTo(50 - l.last.$1, l.last.$2);
    baja(l.reversed, -1);
    return p..close();
  }

  static Path _caja(double x0, double y0, double x1, double y1, double r) => Path()..addRRect(RRect.fromLTRBR(x0, y0, x1, y1, Radius.circular(r)));
  static Path _bola(double x, double y, double r) => Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

  /// Cuerpo, cabeza y dónde va la cara.
  static (Path, Path, Offset) _forma(Ficha f) {
    final talle = _torno(const [(9, 50), (10, 62), (21, 82)]);
    switch (f) {
      case Ficha.peon:
        return (talle, _bola(50, 33, 18.5), const Offset(50, 34));
      case Ficha.torre:
        final almena = Path()..addPolygon(const [Offset(25, 12), Offset(35, 12), Offset(35, 20), Offset(44, 20), Offset(44, 12), Offset(56, 12), Offset(56, 20), Offset(65, 20), Offset(65, 12), Offset(75, 12), Offset(72, 34), Offset(28, 34)], true);
        return (_torno(const [(19, 34), (17, 50), (23, 82)]), almena, const Offset(50, 47));
      case Ficha.alfil:
        final mitra = Path()
          ..moveTo(50, 8)
          ..cubicTo(64, 18, 72, 32, 66, 44)
          ..cubicTo(62, 53, 38, 53, 34, 44)
          ..cubicTo(28, 32, 36, 18, 50, 8)
          ..close()
          ..addOval(const Rect.fromLTWH(46, 2, 8, 8));
        return (talle, mitra, const Offset(50, 37));
      case Ficha.caballo:
        final cabeza = Path()
          ..moveTo(29, 82)
          ..cubicTo(24, 60, 25, 32, 42, 18)
          ..lineTo(43, 5)
          ..lineTo(53, 14)
          ..cubicTo(66, 16, 74, 27, 84, 40)
          ..cubicTo(88, 47, 82, 55, 75, 53)
          ..cubicTo(67, 50, 63, 49, 59, 53)
          ..cubicTo(60, 64, 68, 70, 71, 82)
          ..close();
        return (Path(), cabeza, const Offset(59, 30));
      case Ficha.dama:
        return (_torno(const [(8, 50), (11, 62), (25, 82)]), _bola(50, 37, 17), const Offset(50, 38));
      case Ficha.rey:
        return (_torno(const [(11, 50), (13, 62), (24, 82)]), _bola(50, 38, 17.5), const Offset(50, 39));
    }
  }

  @override
  void paint(Canvas c, Size z) {
    final u = z.shortestSide / 100, b = bandoDe(pieza), f = fichaDe(pieza), malo = b == 1;
    c
      ..save()
      ..translate((z.width - u * 100) / 2, z.height - u * 100)
      ..scale(u);
    final tono = esLeyenda(pieza) ? _dorado : (malo ? _media : _marfil);
    final (cuerpo, cabeza, cara) = _forma(f);
    if (almaDe(pieza) != null) {
      c.drawCircle(const Offset(50, 48), 50, Paint()..shader = RadialGradient(colors: [cian.withValues(alpha: .55), cian.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: const Offset(50, 48), radius: 50)));
    }
    c.drawOval(const Rect.fromLTRB(16, 91, 84, 101), Paint()..color = const Color(0x59000010)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5));
    if (esForzudo(pieza)) {
      // Quien está forzudo es más ancho y más alto.
      c
        ..translate(50, 97)
        ..scale(1.1, 1.05)
        ..translate(-50, -97);
    }
    final luz = Paint()..shader = LinearGradient(colors: tono, stops: const [0, .45, 1]).createShader(const Rect.fromLTRB(22, 0, 80, 100));
    final sombra = Paint()..color = tono[2].withValues(alpha: .55), capa = malo ? const Color(0xFFFFD98A) : const Color(0xFF7C74C8);
    c
      ..drawPath(cuerpo, luz)
      ..drawPath(_caja(25, 79, 75, 88, 4), luz)
      ..drawPath(_caja(19, 86, 81, 97, 5), luz)
      ..drawRect(const Rect.fromLTRB(27, 86, 73, 87.4), sombra);
    if (conChaleco(pieza)) {
      c
        ..save()
        ..clipPath(f == Ficha.caballo ? cabeza : cuerpo)
        ..drawRect(const Rect.fromLTRB(0, 58, 100, 79), Paint()..color = const Color(0xFF5A6BD8))
        ..drawRect(const Rect.fromLTRB(48.5, 58, 51.5, 79), Paint()..color = noche)
        ..restore();
    }
    c.drawPath(cabeza, luz);
    if (f == Ficha.caballo) {
      final crin = Path()
        ..moveTo(42, 18)
        ..cubicTo(25, 32, 24, 60, 29, 82)
        ..lineTo(37, 82)
        ..cubicTo(33, 62, 34, 36, 48, 22)
        ..close();
      c
        ..drawPath(crin, Paint()..color = capa)
        ..drawPath(_bola(78, 45, 1.7), Paint()..color = tono[2]);
    } else {
      // El pañuelo del cuello.
      final y = f == Ficha.torre ? 60.0 : 50.0, w = f == Ficha.torre ? 19.0 : 15.0, q = Paint()..color = capa;
      c
        ..drawPath(_caja(50 - w, y, 50 + w, y + 7, 3.5), q)
        ..drawPath(Path()..addPolygon([Offset(50 - w + 4, y + 5), Offset(50 - w - 5, y + 19), Offset(50 - w + 8, y + 16)], true), q);
    }
    if (f == Ficha.alfil) c.drawLine(const Offset(56, 14), const Offset(62, 26), Paint()..color = tono[2]..strokeWidth = 2.6..strokeCap = StrokeCap.round);
    final brillo = Paint()..color = Colors.white.withValues(alpha: malo ? .22 : .7)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    c.drawOval(f == Ficha.caballo ? const Rect.fromLTWH(43, 22, 6, 14) : Rect.fromLTWH(cara.dx - 14, cara.dy - 13, 6, 11), brillo);
    if (f == Ficha.dama || f == Ficha.rey) _corona(c, f, malo);
    _cara(c, cara, malo, f);
    _lleva(c, f);
    // La mano y el cuchillo.
    if (armaDe(pieza) == null && z.shortestSide >= 40) {
      final x = f == Ficha.caballo ? 70.0 : 76.0;
      c
        ..save()
        ..translate(x, 70)
        ..rotate(.42)
        ..drawPath(Path()..addPolygon(const [Offset(-3.2, -4), Offset(-3.2, -22), Offset(2.6, -30), Offset(3.2, -4)], true), Paint()..shader = const LinearGradient(colors: [Colors.white, Color(0xFF8C97C8)]).createShader(const Rect.fromLTRB(-3, -30, 4, 0)))
        ..drawPath(_caja(-6, -5, 6, -1.6, 1.6), Paint()..color = _oro2)
        ..drawPath(_caja(-2.6, -2, 2.6, 10, 2), Paint()..color = const Color(0xFF6B4632))
        ..drawPath(_bola(0, 3, 6), luz)
        ..restore();
    }
    c.restore();
  }

  void _corona(Canvas c, Ficha f, bool malo) {
    final q = Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFEDB0), Color(0xFFE39A3A)]).createShader(const Rect.fromLTRB(26, 4, 74, 30));
    if (f == Ficha.dama) {
      c.drawPath(Path()..addPolygon(const [Offset(33, 29), Offset(26, 11), Offset(38, 18), Offset(43, 6), Offset(50, 17), Offset(57, 6), Offset(62, 18), Offset(74, 11), Offset(67, 29)], true), q);
      for (final (x, y) in const [(26.0, 10.0), (43.0, 5.5), (57.0, 5.5), (74.0, 10.0)]) {
        c.drawPath(_bola(x, y, 2.8), q);
      }
    } else {
      c
        ..drawPath(Path()..moveTo(33, 29)..cubicTo(22, 14, 40, 10, 50, 17)..cubicTo(60, 10, 78, 14, 67, 29)..close(), q)
        ..drawPath(_caja(48.4, 2, 51.6, 16, 1.2), q)
        ..drawPath(_caja(44, 5.6, 56, 8.8, 1.2), q);
    }
    c.drawPath(_bola(50, 24, 2.6), Paint()..color = malo ? sangre : violeta);
  }

  void _cara(Canvas c, Offset o, bool malo, Ficha f) {
    final ojo = Paint()..color = malo ? _claro : const Color(0xFF1A1740), ceja = Paint()..color = malo ? const Color(0xFF171C50) : const Color(0xFF8B6250)..strokeWidth = 2.2..strokeCap = StrokeCap.round..style = PaintingStyle.stroke;
    if (f == Ficha.caballo) {
      c
        ..drawOval(Rect.fromCenter(center: o, width: 6, height: 8), ojo)
        ..drawCircle(o + const Offset(1.2, -1.8), 1.2, Paint()..color = malo ? const Color(0xFF1A1740) : Colors.white)
        ..drawLine(o + Offset(-5, malo ? -8 : -6.5), o + Offset(5, malo ? -4.5 : -7), ceja);
      return;
    }
    for (final s in const [-1.0, 1.0]) {
      final p = o + Offset(s * 6.8, 0);
      c
        ..drawOval(Rect.fromCenter(center: p, width: 5.4, height: malo ? 6.4 : 8), ojo)
        ..drawCircle(p + Offset(malo ? s * -.6 : 1.1, malo ? .4 : -1.7), malo ? 1.5 : 1.3, Paint()..color = malo ? const Color(0xFF1A1740) : Colors.white)
        ..drawLine(p + Offset(-s * 3.4, malo ? -4 : -7.4), p + Offset(s * 4, malo ? -7.4 : -7), ceja);
      if (!malo) c.drawCircle(o + Offset(s * 11, 5.4), 2.8, Paint()..color = const Color(0x55FF7C6B));
    }
    c.drawPath(Path()..moveTo(o.dx - 3.6, o.dy + 7.6)..quadraticBezierTo(o.dx + (malo ? 1.5 : 0), o.dy + (malo ? 8.4 : 11), o.dx + 4.4, o.dy + (malo ? 5.8 : 7.4)), ceja..color = malo ? _claro : const Color(0xFF8B4A44)..strokeWidth = 1.8);
  }

  /// Lo que distingue a cada personaje de la aventura.
  void _lleva(Canvas c, Ficha f) {
    Paint q(int x) => Paint()..color = Color(x);
    switch (nombre) {
      case 'Ramona':
        c
          ..drawPath(_caja(29, 33.5, 71, 41, 2), q(0xFFFF9A3C))
          ..drawPath(Path()..addPolygon(const [Offset(69, 36), Offset(84, 33), Offset(80, 40), Offset(86, 47), Offset(70, 40)], true), q(0xFFE97A1E));
        for (var x = 35.0; x < 70; x += 7.5) {
          c.drawCircle(Offset(x, 37.2), 1.3, Paint()..color = _claro);
        }
      case 'Curro':
        c
          ..drawPath(Path()..moveTo(30, 29)..cubicTo(30, 6, 70, 6, 70, 29)..close(), q(0xFF6CCB9C))
          ..drawPath(_caja(28, 26, 82, 31, 2.5), q(0xFF3F9A70));
      case 'Pipo':
        c
          ..drawPath(Path()..addPolygon(const [Offset(50, 0), Offset(66, 24), Offset(34, 24)], true), q(0xFFFF9A3C))
          ..drawPath(Path()..addPolygon(const [Offset(44, 9), Offset(61, 17), Offset(64, 21), Offset(39, 16)], true), q(0xFF8E86F0))
          ..drawCircle(const Offset(50, 1.5), 3.6, Paint()..color = oro);
      case 'Lola':
        for (var k = 0; k < 5; k++) {
          c.drawCircle(Offset(40 + 5 * cos(k * pi * .4), 19 + 5 * sin(k * pi * .4)), 3.8, q(0xFFFF9A3C));
        }
        c.drawCircle(const Offset(40, 19), 3, Paint()..color = _claro);
      case 'Fermín':
        c.drawOval(const Rect.fromLTRB(32, -2, 68, 8), Paint()..color = oro..style = PaintingStyle.stroke..strokeWidth = 3);
      case 'Rosario':
        c
          ..drawPath(Path()..moveTo(32, 20)..cubicTo(34, 0, 66, 0, 68, 20)..close(), q(0xFF6F68A8))
          ..drawPath(_caja(18, 17, 82, 23, 3), q(0xFF4A4384))
          ..drawPath(_caja(33, 13, 67, 17.5, 1), Paint()..color = oro);
      case 'Bala':
        c
          ..save()
          ..clipPath(_forma(f).$2)
          ..drawRect(const Rect.fromLTRB(0, 28, 100, 34.5), q(0xFF7A6FE0))
          ..drawRect(const Rect.fromLTRB(0, 42, 100, 60), q(0xFF7A6FE0))
          ..restore();
      case 'La Tuerta':
        c
          ..drawLine(const Offset(34, 30), const Offset(66, 42), Paint()..color = oro..strokeWidth = 1.8)
          ..drawOval(const Rect.fromLTWH(37, 31, 11, 10), q(0xFF0B0D2A));
      case 'La Viuda':
        c.drawPath(Path()..moveTo(30, 28)..lineTo(70, 28)..cubicTo(72, 44, 64, 54, 50, 55)..cubicTo(36, 54, 28, 44, 30, 28)..close(), q(0x8C0B0D2A));
      case 'El Tren':
        c
          ..drawCircle(const Offset(50, 25), 9, Paint()..color = oro.withValues(alpha: .5)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5))
          ..drawCircle(const Offset(50, 25), 6, Paint()..color = _claro)
          ..drawPath(_caja(43, 0, 57, 14, 2), q(0xFF6F68A8));
      case 'Los Mellizos':
        c.drawLine(const Offset(52, 20), const Offset(66, 40), Paint()..color = const Color(0xFFFF9A3C)..strokeWidth = 2.2..strokeCap = StrokeCap.round);
      case 'Los Dos Reyes':
        c.drawPath(Path()..moveTo(50, 21)..arcToPoint(const Offset(50, 55), radius: const Radius.circular(17.5))..close(), q(0xB3FFF3D6));
    }
  }

  @override
  bool shouldRepaint(Figura o) => o.pieza != pieza || o.nombre != nombre;
}

/// El fondo de los menús: noche, con luna arriba y un damero que apenas se adivina.
class Noche extends CustomPainter {
  const Noche(this.lugar);
  final int lugar;
  @override
  void paint(Canvas c, Size z) {
    final l = lugares[lugar], r = Offset.zero & z;
    c
      ..drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(l.cielo, l.muro, .9)!, l.cielo, Color.lerp(l.cielo, Colors.black, .35)!]).createShader(r))
      ..drawRect(r, Paint()..shader = RadialGradient(center: const Alignment(.75, -1), radius: 1.1, colors: [l.canto.withValues(alpha: .75), l.canto.withValues(alpha: 0)]).createShader(r));
    final q = Paint()..color = const Color(0x07FFFFFF), u = z.width / 4;
    for (var y = 0; y * u < z.height; y++) {
      for (var x = y % 2; x < 4; x += 2) {
        c.drawRect(Rect.fromLTWH(x * u, y * u, u, u), q);
      }
    }
  }

  @override
  bool shouldRepaint(Noche o) => o.lugar != lugar;
}

/// Dónde pasa la escena cuando alguien habla. Los cuatro sitios del juego, en capas y con su luz.
class Telon extends CustomPainter {
  const Telon(this.lugar, {this.velas = true});
  final int lugar;
  final bool velas;
  @override
  void paint(Canvas c, Size z) {
    final l = lugares[lugar], r = Offset.zero & z, w = z.width, h = z.height, suelo = h * .8;
    Paint liso(Color k) => Paint()..color = k;
    void brilla(Offset o, double radio, Color k, [double a = .8]) => c.drawCircle(o, radio, Paint()..shader = RadialGradient(colors: [k.withValues(alpha: a), k.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: o, radius: radio)));
    final fondo = Color.lerp(l.canto, l.losa2, .18)!;
    c
      ..save()
      ..clipRect(r)
      ..drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [l.cielo, fondo]).createShader(r));
    final luna = Offset(w * .5, h * .34), clara = lugar == 3 ? const Color(0xFFFFC27A) : lugar == 2 ? const Color(0xFFFFD9A0) : const Color(0xFFE9E6FF);
    brilla(luna, h * .75, clara, .5);
    if (lugar == 3) {
      // Dentro de la Caja: tablones y una rendija de luz.
      for (var x = 0.0; x < w; x += w / 7) {
        c.drawRect(Rect.fromLTWH(x, 0, w / 7 - 2, suelo), liso(Color.lerp(l.muro, l.canto, (x / w * 7).round().isEven ? .35 : .6)!));
      }
      c.drawPath(Path()..addPolygon([Offset(w * .47, 0), Offset(w * .53, 0), Offset(w * .8, h), Offset(w * .2, h)], true), Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [clara.withValues(alpha: .5), clara.withValues(alpha: 0)]).createShader(r));
    } else {
      c.drawCircle(luna, h * .13, liso(clara));
      if (lugar == 0) {
        for (final (x, y, s) in const [(-.35, -.2, .3), (.4, .2, .22), (-.1, .5, .18)]) {
          c.drawCircle(luna + Offset(x * h * .13, y * h * .13), h * .13 * s, liso(const Color(0x22302C70)));
        }
      }
      if (lugar == 2) {
        // El reloj de la estación, a punto de dar las doce.
        final q = Paint()..color = l.cielo..strokeWidth = h * .014..strokeCap = StrokeCap.round;
        c
          ..drawLine(luna, luna + Offset(0, -h * .1), q)
          ..drawLine(luna, luna + Offset(-h * .025, -h * .065), q);
      }
      // Tres filas de arcos, cada una más cerca y más oscura.
      for (var k = 0; k < 3; k++) {
        final n = const [5, 3, 1][k], ancho = w / n * (k == 2 ? 1.02 : 1), k1 = Color.lerp(fondo, l.cielo, const [.35, .68, 1.0][k])!, hueco = ancho * const [.62, .68, .8][k], alto = h * const [.2, .12, .03][k];
        final muro = Path()..fillType = PathFillType.evenOdd..addRect(Rect.fromLTWH(0, 0, w, suelo));
        for (var i = 0; i < n; i++) {
          final x = (w - ancho * n) / 2 + ancho * (i + .5);
          muro
            ..moveTo(x - hueco / 2, suelo)
            ..lineTo(x - hueco / 2, alto + hueco * .45)
            ..cubicTo(x - hueco / 2, alto + hueco * .1, x - hueco * .12, alto, x, alto - (lugar == 0 ? hueco * .1 : 0))
            ..cubicTo(x + hueco * .12, alto, x + hueco / 2, alto + hueco * .1, x + hueco / 2, alto + hueco * .45)
            ..lineTo(x + hueco / 2, suelo)
            ..close();
        }
        c.drawPath(muro, liso(k1));
      }
      if (lugar == 0) {
        // Dos estandartes a los lados.
        for (final x in [w * .045, w * .955]) {
          final a = w * .05;
          c
            ..drawPath(Path()..addPolygon([Offset(x - a, h * .06), Offset(x + a, h * .06), Offset(x + a, h * .5), Offset(x, h * .44), Offset(x - a, h * .5)], true), liso(violeta))
            ..drawCircle(Offset(x, h * .22), a * .42, liso(oro));
        }
      }
    }
    c.drawRect(Rect.fromLTRB(0, suelo, w, h), Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(l.canto, l.losa2, .35)!, l.cielo]).createShader(Rect.fromLTRB(0, suelo, w, h)));
    // Velas a los dos lados.
    for (final (x, s) in [if (velas) ...[(w * .13, 1.0), (w * .87, .8)], if (lugar == 1) (w * .24, .6), if (lugar == 1) (w * .77, 1.2)]) {
      final a = h * .09 * s, y = suelo + h * .03;
      brilla(Offset(x, y - a * 1.5), h * .26, const Color(0xFFFFB45C), .55);
      c
        ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - a * .17, y - a, a * .34, a), Radius.circular(a * .08)), liso(_claro))
        ..drawPath(Path()..moveTo(x, y - a * 1.75)..quadraticBezierTo(x + a * .28, y - a * 1.2, x, y - a * 1.05)..quadraticBezierTo(x - a * .28, y - a * 1.2, x, y - a * 1.75), liso(const Color(0xFFFFD27A)));
    }
    // Se deshace por abajo en el fondo del menú.
    c
      ..drawRect(r, Paint()..shader = LinearGradient(begin: const Alignment(0, .55), end: Alignment.bottomCenter, colors: [l.cielo.withValues(alpha: 0), l.cielo]).createShader(r))
      ..restore();
  }

  @override
  bool shouldRepaint(Telon o) => o.lugar != lugar;
}

/// Caja de los menús: noche algo más clara, borde fino y esquina redonda.
BoxDecoration tela({Color filo = borde, double curva = 18, bool viva = false}) => BoxDecoration(
      borderRadius: BorderRadius.circular(curva),
      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: viva ? const [Color(0xFF343C8C), noche2] : [Color.lerp(noche2, azul, .75)!.withValues(alpha: .94), noche2.withValues(alpha: .94)]),
      border: Border.all(color: filo == borde ? borde.withValues(alpha: .6) : filo.withValues(alpha: .85), width: filo == borde ? 1 : 1.6),
      boxShadow: const [BoxShadow(color: Color(0x40000014), blurRadius: 14, offset: Offset(0, 6))],
    );

/// Botón de los menús. Dorado, el que toca; los demás, más discretos.
class BotonNoche extends StatefulWidget {
  const BotonNoche(this.t, this.alTocar, {super.key, this.moneda = false, this.color = oro, this.alto = 54, this.letra = 20});
  final String t;
  final VoidCallback? alTocar;
  final Color color;
  final double alto, letra;

  /// Con el dibujo de una moneda detrás del texto.
  final bool moneda;
  @override
  State<BotonNoche> createState() => _BotonNocheState();
}

class _BotonNocheState extends State<BotonNoche> {
  bool _hundido = false;
  @override
  Widget build(BuildContext context) {
    final vale = widget.alTocar != null, fuerte = widget.color == oro, mal = widget.color == sangre, letra = !vale ? cian.withValues(alpha: .75) : (fuerte ? const Color(0xFF2A1B3D) : hueso);
    return Semantics(
      button: true,
      enabled: vale,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: vale ? (_) => setState(() => _hundido = true) : null,
        onTapCancel: () => setState(() => _hundido = false),
        onTapUp: vale ? (_) => setState(() => _hundido = false) : null,
        onTap: widget.alTocar,
        child: AnimatedScale(
          scale: _hundido ? .965 : 1,
          duration: const Duration(milliseconds: 90),
          child: Container(
            height: widget.alto,
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: widget.alto < 50 ? 6 : 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: !vale ? const [Color(0xFF232959), Color(0xFF1D2250)] : fuerte ? const [Color(0xFFFFEFBF), _oro2] : mal ? const [Color(0xFFD92F55), Color(0xFFA31B41)] : const [Color(0xFF3D4693), Color(0xFF2C3473)]),
              border: Border.all(color: fuerte && vale ? const Color(0xFFFFF7DC) : hueso.withValues(alpha: vale ? .22 : .08)),
              boxShadow: vale ? [BoxShadow(color: fuerte ? const Color(0x55F0B455) : const Color(0x40000014), blurRadius: fuerte ? 18 : 8, offset: const Offset(0, 5))] : null,
            ),
            child: FittedBox(
              child: Row(children: [
                Text(widget.t, style: tx(widget.letra, color: letra).copyWith(fontWeight: FontWeight.w800)),
                if (widget.moneda) Padding(padding: const EdgeInsets.only(left: 6), child: Dibujo('moneda', 26, color: letra)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
