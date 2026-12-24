/// El traje de Pólvora: todo lo que se ve fuera del tablero. Letra, dibujos, cajas, botones y telones.
/// Está hecho a píxel, con los mismos dibujos y colores que el tablero (`polvora_escena.dart`).
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'polvora_escena.dart' show Estampas, azul, borde, cian, hueso, lugares, noche, noche2, oro, px, sangre, violeta;
import 'polvora_reglas.dart';

/// La letra de los menús: la misma del tablero.
TextStyle tx(double t, {Color color = hueso}) => px(t, color: color);

/// Un dibujo por su nombre, de los de `polvora_sprites.dart`.
class Dibujo extends StatelessWidget {
  const Dibujo(this.nombre, this.lado, {super.key, this.bando = 0, this.apagado = false}) : codigo = null;

  /// Una pieza con todo lo que lleva encima. El nombre es el del personaje, si es alguien.
  const Dibujo.pieza(int this.codigo, this.lado, {super.key, this.nombre = ''}) : bando = 0, apagado = false;
  final String nombre;
  final int? codigo;
  final double lado;
  final int bando;
  final bool apagado;

  @override
  Widget build(BuildContext context) {
    final c = codigo ?? (Ficha.values.asNameMap()[nombre] == null ? null : Ficha.values.byName(nombre).index + 1 | bando << 3);
    return RawImage(image: c == null ? Estampas.de(nombre) : Estampas.pieza(c, nombre: codigo == null ? '' : nombre), width: lado, height: lado, fit: BoxFit.contain, alignment: esPieza(c ?? 0) ? Alignment.bottomCenter : Alignment.center, filterQuality: FilterQuality.none, opacity: apagado ? const AlwaysStoppedAnimation(.35) : null);
  }
}

/// Un rectángulo con las esquinas en escalera, de dos peldaños de `p`.
Path escalones(Rect r, double p, {bool abajo = true}) {
  final b = abajo ? p : 0.0;
  return Path()
    ..addPolygon([
      Offset(r.left, r.top + 2 * p), Offset(r.left + p, r.top + 2 * p), Offset(r.left + p, r.top + p), Offset(r.left + 2 * p, r.top + p), Offset(r.left + 2 * p, r.top), //
      Offset(r.right - 2 * p, r.top), Offset(r.right - 2 * p, r.top + p), Offset(r.right - p, r.top + p), Offset(r.right - p, r.top + 2 * p), Offset(r.right, r.top + 2 * p), //
      Offset(r.right, r.bottom - 2 * b), Offset(r.right - b, r.bottom - 2 * b), Offset(r.right - b, r.bottom - b), Offset(r.right - 2 * b, r.bottom - b), Offset(r.right - 2 * b, r.bottom), //
      Offset(r.left + 2 * b, r.bottom), Offset(r.left + 2 * b, r.bottom - b), Offset(r.left + b, r.bottom - b), Offset(r.left + b, r.bottom - 2 * b), Offset(r.left, r.bottom - 2 * b),
    ], true);
}

/// Una losa como las del tablero: contorno oscuro, filo, cara y un canto que le da grosor.
class Losa extends Decoration {
  const Losa({required this.filo, required this.cara, required this.luz, required this.canto, this.grosor = 0, this.p = 3});
  final Color filo, cara, luz, canto;

  /// Lo que levanta del suelo. Un botón hundido no levanta nada.
  final double grosor, p;

  @override
  Path getClipPath(Rect rect, TextDirection textDirection) => escalones(rect.deflate(2 * p), p);
  @override
  BoxPainter createBoxPainter([VoidCallback? alCambiar]) => _LosaPintor(this);
  @override
  bool operator ==(Object other) => other is Losa && other.filo == filo && other.cara == cara && other.luz == luz && other.canto == canto && other.grosor == grosor && other.p == p;
  @override
  int get hashCode => Object.hash(filo, cara, luz, canto, grosor, p);
}

class _LosaPintor extends BoxPainter {
  _LosaPintor(this.l);
  final Losa l;
  @override
  void paint(Canvas c, Offset o, ImageConfiguration k) {
    final p = l.p, r = o & k.size!, q = Paint()..isAntiAlias = false;
    final f = r.deflate(p), d = f.deflate(p);
    c
      ..drawPath(escalones(r, p), q..color = noche)
      ..drawPath(escalones(f, p), q..color = l.filo)
      ..save()
      ..clipPath(escalones(d, p), doAntiAlias: false)
      ..drawRect(d, q..color = l.cara)
      ..drawRect(Rect.fromLTWH(d.left, d.top, d.width, p), q..color = l.luz)
      ..drawRect(Rect.fromLTRB(d.left, d.bottom - max(p, l.grosor), d.right, d.bottom), q..color = l.canto)
      ..restore();
  }
}

/// La caja de los menús.
Losa tela({Color filo = borde, bool viva = false, double p = 3}) => Losa(filo: filo, cara: viva ? azul : noche2, luz: viva ? borde : azul, canto: const Color(0xFF12163F), p: p);

/// Una marca pequeña: el hueco de un cartucho, una casilla, una ficha.
Losa marca(Color cara, {Color? filo}) => Losa(filo: filo ?? cara, cara: cara, luz: Color.lerp(cara, Colors.white, .35)!, canto: Color.lerp(cara, noche, .35)!, p: 2);

/// El borde escalonado, para las hojas que suben de abajo y la tarjeta de la portada.
class Escalon extends OutlinedBorder {
  const Escalon({super.side, this.p = 4, this.abajo = true});
  final double p;
  final bool abajo;
  @override
  Path getOuterPath(Rect r, {TextDirection? textDirection}) => escalones(r, p, abajo: abajo);
  @override
  Path getInnerPath(Rect r, {TextDirection? textDirection}) => escalones(r.deflate(side.width), p, abajo: abajo);
  @override
  void paint(Canvas c, Rect r, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    c.drawPath(Path.combine(PathOperation.difference, getOuterPath(r), getInnerPath(r)), Paint()..isAntiAlias = false..color = side.color);
  }

  @override
  Escalon copyWith({BorderSide? side}) => Escalon(side: side ?? this.side, p: p, abajo: abajo);
  @override
  ShapeBorder scale(double t) => Escalon(side: side.scale(t), p: p * t, abajo: abajo);
}

/// Las hojas que suben de abajo.
const hojaPx = Escalon(side: BorderSide(color: borde, width: 4), abajo: false);

/// Dibuja en cuadros de `p`: todo cae en la misma rejilla y nada sale suave.
class _Rejilla {
  _Rejilla(this.c, this.p);
  final Canvas c;
  final double p;
  final _q = Paint()..isAntiAlias = false;
  void caja(num x, num y, num w, num h, Color k) => c.drawRect(Rect.fromLTWH(x.floor() * p, y.floor() * p, w.floor() * p, h.floor() * p), _q..color = k);
  void bola(int x, int y, int r, Color k) {
    for (var f = -r; f <= r; f++) {
      final a = sqrt((r + .4) * (r + .4) - f * f).floor();
      caja(x - a, y + f, 2 * a + 1, 1, k);
    }
  }

  /// Un halo de puntos salteados, en vez de un degradado.
  void halo(int x, int y, int r, Color k) {
    for (var f = -r; f <= r; f++) {
      for (var g = -r; g <= r; g++) {
        final d = f * f + g * g;
        if (d <= r * r && (d < r * r * .4 ? (f + g).isEven : f.isEven && g.isEven)) caja(x + g, y + f, 1, 1, k);
      }
    }
  }
}

/// El fondo de los menús: el muro de cada sitio, a ladrillos.
class Noche extends CustomPainter {
  const Noche(this.lugar);
  final int lugar;
  @override
  void paint(Canvas c, Size z) {
    final l = lugares[lugar], g = _Rejilla(c, 3), w = (z.width / 3).ceil(), h = (z.height / 3).ceil();
    final junta = Color.lerp(l.cielo, Colors.black, .28)!, luz = Color.lerp(l.cielo, l.muro, .75)!;
    c
      ..save()
      ..clipRect(Offset.zero & z);
    g.caja(0, 0, w, h, Color.lerp(l.cielo, l.muro, .3)!);
    for (var f = 0; f * 10 < h; f++) {
      g.caja(0, f * 10 + 9, w, 1, junta);
      for (var x = f.isEven ? 0 : -12; x < w; x += 24) {
        g.caja(x + 23, f * 10, 1, 9, junta);
        g.caja(x, f * 10, 23, 1, luz);
        // Algún ladrillo, siempre el mismo, sale más claro.
        if ((f * 7 + x ~/ 12 * 5) % 11 == 0) g.caja(x, f * 10 + 1, 23, 8, Color.lerp(l.cielo, l.muro, .6)!);
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(Noche o) => o.lugar != lugar;
}

/// Dónde pasa la escena cuando alguien habla. Los cuatro sitios del juego, con su luz.
class Telon extends CustomPainter {
  const Telon(this.lugar, {this.velas = true});
  final int lugar;
  final bool velas;
  @override
  void paint(Canvas c, Size z) {
    final p = min(z.height / 52, z.width / 60).clamp(2, 6).roundToDouble(), g = _Rejilla(c, p), l = lugares[lugar], w = (z.width / p).ceil(), h = (z.height / p).ceil(), suelo = (h * .8).round(), medio = w ~/ 2;
    final fondo = Color.lerp(l.canto, l.losa2, .18)!, clara = lugar == 3 ? const Color(0xFFFFC27A) : lugar == 2 ? const Color(0xFFFFD9A0) : const Color(0xFFE9E6FF);
    c
      ..save()
      ..clipRect(Offset.zero & z);
    // El cielo, a franjas, con los puntos salteados entre una y otra.
    for (var n = 0; n < 5; n++) {
      final a = suelo * n ~/ 5, k = Color.lerp(l.cielo, fondo, n / 4)!;
      g.caja(0, a, w, suelo, k);
      if (n > 0) {
        for (var x = n % 2; x < w; x += 2) {
          g.caja(x, a - 1, 1, 1, k);
        }
      }
    }
    if (lugar == 3) {
      // Dentro de la Caja: tablones y una rendija de luz.
      final t = max(6, w ~/ 9);
      for (var x = 0; x < w; x += t) {
        g
          ..caja(x, 0, t - 1, suelo, Color.lerp(l.muro, l.canto, (x ~/ t).isEven ? .35 : .6)!)
          ..caja(x + 1, 3 + x % 5, 1, 1, l.cielo)
          ..caja(x + t - 3, suelo - 5, 1, 1, l.cielo);
      }
      for (var y = 0; y < suelo; y++) {
        final a = 2 + y * w ~/ (suelo * 5);
        for (var x = y % 2; x < 2 * a; x += 2) {
          g.caja(medio - a + x, y, 1, 1, clara.withValues(alpha: .55 * (1 - y / suelo) + .1));
        }
      }
    } else {
      final alta = w < h * 1.4, r = max(4, (min(h, w * .8) * .14).round()), y = (h * (alta ? .3 : .36)).round();
      g
        ..halo(medio, y, r * 2, clara.withValues(alpha: .28))
        ..bola(medio, y, r, clara);
      final hueco = Color.lerp(clara, l.canto, .3)!;
      if (lugar == 2) {
        // El reloj de la estación, a punto de dar las doce.
        g
          ..caja(medio, y - r + 2, 1, r - 1, l.cielo)
          ..caja(medio - 1, y - r ~/ 2, 1, r ~/ 2, l.cielo);
      } else {
        g
          ..bola(medio - r ~/ 3, y - r ~/ 4, max(1, r ~/ 4), hueco)
          ..bola(medio + r ~/ 2, y + r ~/ 4, max(1, r ~/ 5), hueco);
      }
      // Dos filas de arcos, la de delante más oscura.
      for (final (n, alto, k) in alta ? [(3, .1, .42), (1, .03, .8)] : [(5, .16, .42), (3, .06, .8)]) {
        final a = w / n, k1 = Color.lerp(fondo, l.cielo, k)!, ancho = a * .7, cima = (h * alto).round();
        g.caja(0, 0, w, cima, k1);
        for (var i = 0; i < n; i++) {
          final x0 = (a * i + (a - ancho) / 2).round(), x1 = (a * (i + 1) - (a - ancho) / 2).round(), m = (x1 - x0) / 2;
          final antes = (a * i).round(), despues = (a * (i + 1)).round();
          for (var f = cima; f < suelo; f++) {
            // La curva del arco, a escalones.
            final d = f - cima, s = d >= m ? 0 : (m - sqrt(m * m - (m - d) * (m - d))).round();
            g
              ..caja(antes, f, x0 + s - antes, 1, k1)
              ..caja(x1 - s, f, despues - x1 + s, 1, k1);
          }
          g
            ..caja(x0 - 2, suelo - 3, 3, 3, Color.lerp(k1, l.losa2, .25)!)
            ..caja(x1 - 1, suelo - 3, 3, 3, Color.lerp(k1, l.losa2, .25)!);
        }
      }
      if (lugar == 0) {
        // Dos estandartes a los lados.
        for (final x in [2, w - 11]) {
          final b = (h * .46).round();
          g
            ..caja(x, 2, 9, b, violeta)
            ..caja(x, 2, 1, b, cian)
            ..caja(x + 8, 2, 1, b, const Color(0xFF433A86))
            ..caja(x, 2 + b, 3, 2, violeta)
            ..caja(x + 6, 2 + b, 3, 2, violeta)
            ..bola(x + 4, 2 + b ~/ 2, 2, oro);
        }
      }
    }
    // El suelo, de las mismas losas que el tablero.
    for (var y = suelo, f = 0; y < h; y += 4 + f, f++) {
      final a = 12 + f * 4;
      for (var x = medio - a * (w ~/ a + 1), k = 0; x < w; x += a, k++) {
        final losa = Color.lerp((f + k).isEven ? l.losa1 : l.losa2, l.cielo, .45)!;
        g
          ..caja(x, y, a, 5 + f, losa)
          ..caja(x, y, a, 1, Color.lerp(losa, Colors.white, .25)!);
      }
    }
    // Velas a los dos lados.
    for (final x in [if (velas) ...[w * .13, w * .87], if (lugar == 1) ...[w * .25, w * .76]]) {
      final o = x.round(), y = suelo + 2;
      g
        ..halo(o, y - 9, 9, const Color(0xFFFFB45C).withValues(alpha: .4))
        ..caja(o - 1, y - 6, 3, 7, hueso)
        ..caja(o + 1, y - 6, 1, 7, const Color(0xFFC09A8C))
        ..caja(o - 1, y - 9, 3, 2, const Color(0xFFFF9A3C))
        ..caja(o, y - 11, 1, 4, oro);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(Telon o) => o.lugar != lugar || o.velas != velas;
}

/// Una barra que se llena a trozos.
class Barra extends StatelessWidget {
  const Barra(this.lleno, {super.key, this.trozos = 20});
  final double lleno;
  final int trozos;
  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < trozos; i++) Expanded(child: Container(height: 8, margin: const EdgeInsets.only(right: 2), color: i < (lleno * trozos).round() ? oro : azul)),
      ]);
}

/// Botón de los menús. Dorado, el que toca; los demás, más discretos. Al pulsarlo se hunde.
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

  static const _dorado = Losa(filo: Color(0xFFB9772D), cara: Color(0xFFFFC95C), luz: hueso, canto: Color(0xFFDDA24A), grosor: 6), //
      _rojo = Losa(filo: Color(0xFF7A0F2E), cara: Color(0xFFB5173F), luz: sangre, canto: Color(0xFF7A0F2E), grosor: 6),
      _discreto = Losa(filo: azul, cara: Color(0xFF3D478F), luz: Color(0xFF6A74C8), canto: azul, grosor: 6),
      _muerto = Losa(filo: azul, cara: noche2, luz: noche2, canto: noche2);

  @override
  Widget build(BuildContext context) {
    final vale = widget.alTocar != null, hondo = _hundido && vale, l = !vale ? _muerto : widget.color == oro ? _dorado : widget.color == sangre ? _rojo : _discreto;
    return Semantics(
      button: true,
      enabled: vale,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: vale ? (_) => setState(() => _hundido = true) : null,
        onTapCancel: () => setState(() => _hundido = false),
        onTapUp: vale ? (_) => setState(() => _hundido = false) : null,
        onTap: widget.alTocar,
        child: Container(
          height: widget.alto,
          alignment: Alignment.center,
          padding: EdgeInsets.fromLTRB(widget.alto < 50 ? 8 : 14, hondo ? 8 : 6, widget.alto < 50 ? 8 : 14, hondo ? 6 : 10),
          decoration: hondo ? Losa(filo: l.filo, cara: l.canto, luz: l.filo, canto: l.canto) : l,
          child: FittedBox(
            child: Row(children: [
              Text(widget.t, style: tx(widget.letra, color: !vale ? cian : l == _dorado ? const Color(0xFF2A1B3D) : hueso)),
              if (widget.moneda) Padding(padding: const EdgeInsets.only(left: 6), child: Dibujo('moneda', 26, apagado: !vale)),
            ]),
          ),
        ),
      ),
    );
  }
}
