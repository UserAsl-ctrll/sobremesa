/// El salón de Pólvora: los muros del fondo y la galería con el público que reacciona.
library;

import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'polvora_escena.dart';

/// Las rayas de televisor antiguo. Se quitan en el menú.
final rayas = ValueNotifier(false);

void _bloque(Canvas c, Paint q, double x, double y, double w, double h, Color k) => c.drawRect(Rect.fromLTWH(x, y, w, h), q..color = k);

/// Sillares de noche, siempre los mismos, con la luz de la luna cayendo desde arriba.
class Muro extends CustomPainter {
  const Muro(this.lugar);
  final int lugar;
  @override
  void paint(Canvas c, Size z) {
    final l = lugares[lugar], q = Paint()..isAntiAlias = false, azar = Random(lugar + 3);
    c.drawRect(Offset.zero & z, q..color = l.cielo);
    const alto = 26.0;
    for (var f = 0; f * alto < z.height; f++) {
      final baja = f * alto / z.height;
      for (var x = f.isEven ? 0.0 : -34.0; x < z.width; x += 68) {
        final n = azar.nextInt(9);
        if (n > 5) continue;
        final k = Color.lerp(l.cielo, l.muro, (.9 - baja * .5) * (.45 + n * .09))!;
        _bloque(c, q, x + 1, f * alto + 1, 65, alto - 3, k);
        _bloque(c, q, x + 1, f * alto + 1, 65, 2, Color.lerp(k, l.muro, .8)!);
      }
    }
  }

  @override
  bool shouldRepaint(Muro o) => o.lugar != lugar;
}

class RayasPintor extends CustomPainter {
  const RayasPintor();
  @override
  void paint(Canvas c, Size z) {
    final q = Paint()..isAntiAlias = false..color = const Color(0x1C000020);
    for (var y = 0.0; y < z.height; y += 3) {
      c.drawRect(Rect.fromLTWH(0, y, z.width, 1), q);
    }
  }

  @override
  bool shouldRepaint(RayasPintor o) => false;
}

/// La galería, con sus antorchas a cuatro imágenes por segundo. Si el móvil pide menos movimiento, no parpadean.
class Galeria extends StatefulWidget {
  const Galeria({super.key, required this.lugar, this.escena, this.roja = false, this.quieta = false});
  final int lugar;

  /// De quién toma el ánimo el público.
  final Escena? escena;

  /// Pasada la medianoche, la luna se pone roja.
  final bool roja, quieta;
  @override
  State<Galeria> createState() => _GaleriaState();
}

class _GaleriaState extends State<Galeria> {
  final _cuadro = ValueNotifier(0);
  Timer? _reloj;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reloj?.cancel();
    if (!widget.quieta && !MediaQuery.disableAnimationsOf(context)) _reloj = Timer.periodic(const Duration(milliseconds: 250), (_) => _cuadro.value++);
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _cuadro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: RepaintBoundary(child: ClipRect(child: CustomPaint(size: Size.infinite, painter: GaleriaPintor(widget.lugar, _cuadro, escena: widget.escena, roja: widget.roja)))),
      );
}

class GaleriaPintor extends CustomPainter {
  GaleriaPintor(this.lugar, this.cuadro, {this.escena, this.roja = false}) : super(repaint: Listenable.merge([cuadro, escena]));
  final int lugar;
  final ValueNotifier<int> cuadro;
  final Escena? escena;
  final bool roja;
  /// Quién mira en cada sitio.
  static const _todos = [
    ['guardia', 'dama', 'monje', 'bufon', 'tendero', 'crio'],
    ['monje', 'monje', 'crio', 'monje', 'guardia', 'monje'],
    ['tendero', 'crio', 'dama', 'tendero', 'guardia', 'crio'],
    ['crio', 'bufon', 'crio', 'tendero', 'bufon', 'crio'],
  ];
  List<String> get _gente => _todos[lugar];

  /// La cripta: arcos, tumbas y velas, y alguien que ya no está del todo.
  void _cripta(void Function(double, double, double, double, Color) caja, double w, double suelo, double medio, int n, Lugar l) {
    final piedra = Color.lerp(l.muro, l.canto, .5)!, hondo = Color.lerp(l.cielo, Colors.black, .4)!;
    for (var x = medio % 58 - 58; x < w; x += 58) {
      caja(x, 3, 50, suelo, piedra);
      caja(x + 4, 7, 42, suelo, hondo);
      caja(x + 8, 4, 34, 3, hondo);
      caja(x - 6, 0, 8, suelo + 2, Color.lerp(piedra, cian, .12)!);
      // Una tumba con su vela.
      caja(x + 14, suelo - 13, 14, 14, l.canto);
      caja(x + 16, suelo - 15, 10, 2, l.canto);
      caja(x + 20, suelo - 11, 2, 7, hondo);
      caja(x + 18, suelo - 9, 6, 2, hondo);
      final f = (n + x.round()) % 3;
      caja(x + 34, suelo - 6, 3, 7, hueso);
      caja(x + 34 + (f == 1 ? 1 : 0), suelo - 9, 2, 3, const Color(0xFFFFB65C));
    }
    final flota = sin(n * .35) * 2, x = (n * 1.3) % (w + 40) - 20;
    for (final (a, b, c, d) in const [(3, 0, 8, 2), (1, 2, 12, 9), (1, 11, 3, 2), (5, 11, 3, 2), (10, 11, 3, 2)]) {
      caja(x + a, 6 + flota + b, c.toDouble(), d.toDouble(), cian.withValues(alpha: .45));
    }
    caja(x + 4, 11 + flota, 2, 2, hondo);
    caja(x + 9, 11 + flota, 2, 2, hondo);
  }

  /// La estación: bóveda de cristal, reloj a punto de dar las doce y un tren que pasa por el fondo.
  void _estacion(void Function(double, double, double, double, Color) caja, double w, double suelo, double medio, int n, Lugar l) {
    final hierro = Color.lerp(l.muro, l.canto, .7)!, hondo = Color.lerp(l.cielo, Colors.black, .3)!;
    caja(0, 0, w, suelo, hondo);
    for (var x = medio % 26 - 26; x < w; x += 26) {
      caja(x, 0, 2, suelo, hierro);
      caja(x + 5, 3, 16, 9, const Color(0xFF3B2A66));
      caja(x + 5, 3, 16, 1, cian.withValues(alpha: .4));
    }
    caja(0, 14, w, 2, hierro);
    final t = (n * 5.0) % (w * 2.4) - w * .6;
    for (var v = 0; v < 4; v++) {
      caja(t - v * 34, suelo - 13, 31, 11, v == 0 ? const Color(0xFFB3202B) : const Color(0xFF3D478F));
      for (var k = 0; k < 4; k++) {
        caja(t - v * 34 + 3 + k * 7, suelo - 11, 4, 4, oro);
      }
    }
    caja(0, suelo - 2, w, 2, oro);
    caja(medio - 9, 1, 18, 18, oro);
    caja(medio - 8, 2, 16, 16, hueso);
    caja(medio - 1, 4, 2, 7, hondo);
    caja(medio - 3 + n % 2, 5, 1, 5, sangre);
    for (final s in const [-1, 1]) {
      caja(medio + s * 44 - 14, 2, 28, 10, hondo);
      caja(medio + s * 44 - 13, 3, 26, 8, azul);
      for (var k = 0; k < 5; k++) {
        if ((n ~/ 3 + k * s) % 5 != 0) caja(medio + s * 44 - 11 + k * 5, 5, 3, 1, oro);
        caja(medio + s * 44 - 11 + k * 5, 8, 3, 1, cian);
      }
    }
  }

  /// La Caja por dentro: tablas, una rendija de luz arriba y otros juegos olvidados.
  void _caja(void Function(double, double, double, double, Color) caja, double w, double suelo, double medio, int n, Lugar l) {
    final tabla = Color.lerp(l.muro, l.canto, .6)!, hondo = Color.lerp(l.cielo, Colors.black, .35)!;
    for (var f = 0; f * 9 < suelo + 12; f++) {
      caja(0, f * 9.0, w, 8, Color.lerp(tabla, l.losa2, f.isEven ? .05 : .14)!);
      caja((f * 37 % 60).toDouble(), f * 9.0 + 3, 40, 1, hondo.withValues(alpha: .4));
      caja(w * .6 + f * 11 % 50, f * 9.0 + 5, 30, 1, hondo.withValues(alpha: .4));
    }
    // La tapa, abierta un dedo.
    caja(0, 0, w, 2, const Color(0xFFFFF1CF));
    for (var k = 0; k < 6; k++) {
      caja(medio - 50 + k * 20 + (n % 8) / 4, 2, 9, suelo - 4 - k % 3 * 5, const Color(0xFFFFE3A3).withValues(alpha: .13));
    }
    for (var k = 0; k < 9; k++) {
      caja((k * 53 + n) % w, (k * 17 + n * .5) % suelo, 1, 1, hueso.withValues(alpha: .6));
    }
    // Un dado, una ficha de dominó y unas damas.
    final y = suelo - 14;
    for (var x = medio % 96 - 96; x < w; x += 96) {
      caja(x + 6, y, 15, 15, hueso);
      for (final (a, b) in const [(3, 3), (10, 3), (6, 6), (3, 10), (10, 10)]) {
        caja(x + 6 + a, y + b, 2, 2, hondo);
      }
      caja(x + 34, y - 8, 12, 23, hondo);
      caja(x + 35, y - 7, 10, 21, hueso);
      caja(x + 35, y + 3, 10, 1, hondo);
      for (final (a, b) in const [(2, 3), (6, 6), (4, 14)]) {
        caja(x + 35 + a, y - 7 + b, 2, 2, hondo);
      }
      for (var k = 0; k < 3; k++) {
        caja(x + 62, y + 10 - k * 5, 18, 4, k.isEven ? violeta : hueso);
        caja(x + 62, y + 13 - k * 5, 18, 1, hondo);
      }
    }
  }

  @override
  void paint(Canvas c, Size z) {
    final l = lugares[lugar], q = Paint()..isAntiAlias = false, n = cuadro.value;
    // El píxel de la galería: tantos como quepan, para que la gente se vea entera.
    final p = max(1.5, min(3.0, (z.height / 44 * 2).floorToDouble() / 2)), w = z.width / p, h = z.height / p, medio = (w / 2).roundToDouble();
    c.save();
    c.scale(p);
    void caja(double x, double y, double a, double b, Color k) => _bloque(c, q, x, y, a, b, k);
    final piedra = Color.lerp(l.muro, l.canto, .35)!, luz = Color.lerp(piedra, cian, .22)!, hondo = Color.lerp(l.cielo, Colors.black, .35)!;
    caja(0, 0, w, h, l.muro);
    for (var f = 0; f * 6 < h; f++) {
      for (var x = f.isEven ? 0.0 : -8.0; x < w; x += 16) {
        caja(x, f * 6.0, 15, 5, Color.lerp(l.muro, piedra, ((x * 7 + f * 13) % 5) / 6)!);
      }
    }

    // Ventanal del centro, con la luna, y vidrieras a los lados.
    void arco(double x, double y, double a, double b, Color k) {
      caja(x, y + 4, a, b - 4, k);
      caja(x + 1, y + 2, a - 2, 2, k);
      caja(x + 3, y, a - 6, 2, k);
    }

    final suelo = h - 15;
    void ventana(double x, double a, List<Color> vidrio) {
      arco(x - 2, 0, a + 4, suelo, luz);
      arco(x, 2, a, suelo - 2, vidrio.isEmpty ? l.cielo : hondo);
      if (vidrio.isEmpty) return;
      for (var f = 0; f * 5 < suelo - 6; f++) {
        for (var k = 0; k * 4 < a - 3; k++) {
          caja(x + 2 + k * 4, 5 + f * 5, 3, 4, vidrio[(f * 2 + k * 3 + (f * k) % 2) % vidrio.length]);
        }
      }
    }

    if (lugar == 1) _cripta(caja, w, suelo + 2, medio, n, l);
    if (lugar == 2) _estacion(caja, w, suelo + 2, medio, n, l);
    if (lugar == 3) _caja(caja, w, suelo + 2, medio, n, l);
    if (lugar == 0) {
    ventana(medio - 17, 34, const []);
    final luna = roja ? sangre : hueso;
    c.drawCircle(Offset(medio, 13), 9.5, q..color = luna.withValues(alpha: .22));
    for (final (x, y, a, b) in const [(-4, 6, 8, 14), (-6, 8, 12, 10), (-5, 7, 10, 12)]) {
      caja(medio + x, y.toDouble(), a.toDouble(), b.toDouble(), luna);
    }
    final crater = Color.lerp(luna, l.cielo, .22)!;
    caja(medio - 3, 9, 3, 2, crater);
    caja(medio + 2, 13, 2, 3, crater);
    caja(medio - 2, 16, 2, 1, crater);
    for (final (x, y) in const [(-14, 8), (-11, 17), (12, 6), (14, 15), (9, 21), (-13, 24)]) {
      if (y < suelo - 6 && (n + x) % 7 != 0) caja(medio + x, y.toDouble(), 1, 1, hueso);
    }
    caja(medio - 1, 2, 1, suelo - 2, luz.withValues(alpha: .5));
    const frio = [violeta, azul, cian, Color(0xFF454D96), oro];
    for (final s in const [-1, 1]) {
      for (var i = 0; i < 3; i++) {
        final x = medio + s * (42 + i * 46) - 8;
        ventana(x, 16, frio);
        // Estandarte entre ventanas, uno por bando.
        final e = medio + s * (24 + i * 46) + (s < 0 ? -7 : -3), k = s < 0 ? hueso : violeta;
        caja(e, 3, 10, 1, oro);
        caja(e + 1, 4, 8, 15, k);
        caja(e + 1, 19, 3, 3, k);
        caja(e + 6, 19, 3, 3, k);
        caja(e + 7, 4, 2, 15, Color.lerp(k, l.cielo, .3)!);
        caja(e + 4, 8, 2, 6, s < 0 ? violeta : hueso);
        caja(e + 3, 10, 4, 2, s < 0 ? violeta : hueso);
        // Antorcha, con su resplandor.
        final a = medio + s * (54 + i * 46) + (s < 0 ? -2 : 0), y = min(12.0, suelo - 16), v = (n + i * 2 + (s < 0 ? 1 : 0)) % 4;
        c.drawCircle(Offset(a + 1, y + 1), 9 + v % 2, q..color = const Color(0xFFFFC95C).withValues(alpha: .13));
        caja(a, y + 5, 2, 6, const Color(0xFF4A3A6B));
        caja(a - 1, y + 4, 4, 2, gris);
        caja(a - 1, y + 1, 4, 3, const Color(0xFFFFB65C));
        caja(a + const [0, 1, 0, -1][v], y - 1, 2, 2, oro);
        caja(a, y + 2, 2, 2, Colors.white);
      }
    }

    }

    // La gente, en dos filas. Los de cada lado animan a los suyos.
    final susto = escena?.susto ?? 0, t = escena?.ahora ?? 0;
    void persona(String quien, double x, double y, int lado, int i, {double alfa = 1}) {
      final animo = escena?.vitores[lado] ?? 0, salto = susto > 0 ? -min(5.0, susto * 7) : (animo > 0 ? (sin(t * 16 + i * 1.7).abs() * 4 * min(1, animo)) : ((n + i * 3) % 11 == 0 ? 1.0 : 0.0));
      final m = Estampas.persona(quien);
      c.drawImageRect(m, const Rect.fromLTWH(0, 0, 12, 14), Rect.fromLTWH(x, y - salto.roundToDouble(), 12, 14), Paint()..filterQuality = FilterQuality.none);
      if (alfa < 1) c.drawRect(Rect.fromLTWH(x, y - salto, 12, 14), Paint()..color = l.muro.withValues(alpha: 1 - alfa)..blendMode = BlendMode.srcATop);
    }

    // Las filas de atrás se pintan en una capa propia para oscurecer solo a la gente.
    if (h >= 34) {
      c.saveLayer(Rect.fromLTWH(0, 0, w, h), Paint());
      for (var i = 0; 22 + i * 13 < w / 2 + 12; i++) {
        persona(_gente[(i * 5 + 2) % 6], medio + 24 + i * 13, h - 25, 1, i + 7, alfa: .45);
        persona(_gente[(i * 5 + 4) % 6], medio - 36 - i * 13, h - 25, 0, i + 3, alfa: .45);
      }
      c.restore();
    }
    for (final (s, quien) in lugar != 0 ? const <(int, String)>[] : const [(0, 'reina'), (1, 'monarca')]) {
      final x = medio + (s == 0 ? -17 : 3);
      caja(x - 1, h - 23, 16, 20, const Color(0xFF4A3A6B));
      caja(x, h - 25, 14, 20, violeta);
      caja(x - 1, h - 26, 2, 3, oro);
      caja(x + 13, h - 26, 2, 3, oro);
      persona(quien, x + 1, h - 19, s, s);
    }
    for (var i = 0; 20 + i * 14 < w / 2 + 12; i++) {
      persona(_gente[(i * 7 + 1) % 6], medio + 20 + i * 14, h - 17, 1, i);
      persona(_gente[(i * 7 + 3) % 6], medio - 32 - i * 14, h - 17, 0, i + 5);
    }
    // La balaustrada.
    caja(0, h - 5, w, 5, l.canto);
    caja(0, h - 5, w, 1, cian);
    for (var x = medio % 6; x < w; x += 6) {
      caja(x, h - 3, 3, 3, hondo);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(GaleriaPintor o) => o.lugar != lugar || o.roja != roja || o.escena != escena;
}
