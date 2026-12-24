/// La maqueta de Empalizada: la isla, los edificios, el muro y las ruinas, en isométrico y píxel a píxel.
///
/// Todo sale de tres piezas de `Maqueta`: `izq` (pared que mira al sur), `der` (pared que mira al este) y
/// `manto` (tejados y suelos). Aquí está el terreno; las casas y el muro, en `aldea_edificios`.
library;

import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'aldea_dibujos.dart';
import 'aldea_reglas.dart';

part 'aldea_edificios.dart';
part 'aldea_parajes.dart';

/// Del mapa al dibujo: una casilla es un rombo de 16×8 píxeles.
Offset iso(Punto p, [double alto = 0]) => Offset((p.x - p.y) * 8, (p.x + p.y) * 4 - alto);
Punto desdeIso(Offset o) => Punto((o.dx / 8 + o.dy / 4) / 2, (o.dy / 4 - o.dx / 8) / 2);

/// Color de un píxel de pared: `s` desde la izquierda, `t` desde el suelo. Nada, transparente.
typedef Textura = Color? Function(int s, int t);

double _azar(num x, num y) {
  final v = sin(x * 127.1 + y * 311.7) * 43758.5453;
  return v - v.floorToDouble();
}

/// Ruido suave, para manchas de nieve y hiedra.
double _mancha(double x, double y) {
  final i = x.floorToDouble(), j = y.floorToDouble(), a = x - i, b = y - j, u = a * a * (3 - 2 * a), v = b * b * (3 - 2 * b);
  return (_azar(i, j) * (1 - u) + _azar(i + 1, j) * u) * (1 - v) + (_azar(i, j + 1) * (1 - u) + _azar(i + 1, j + 1) * u) * v;
}

class Maqueta extends Lienzo {
  Maqueta(super.w, super.h, this.ox, this.oy);

  /// Dónde cae el punto (0, 0) del suelo.
  final int ox, oy;

  /// Lo de fuera va a tres tintas. Lo de dentro de las casas y la gente, a color.
  bool aColor = false;
  @override
  ui.Image imagen({bool espejo = false, int desde = 0}) {
    if (!aColor) entinta();
    return super.imagen(espejo: espejo, desde: desde);
  }

  /// Lo que pasa de esta altura no se pinta: así se ve un edificio a medio levantar.
  double tope = 999;

  /// Los píxeles que dan luz de noche: ventanas, fraguas y faroles.
  final List<(int, int, Color)> luces = [];
  void brilla(num x, num y, Color k, bool luz) {
    final a = x.floor(), b = y.floor();
    if (a < 0 || b < 0 || a >= w || b >= h) return;
    punto(a, b, k);
    if (luz) luces.add((a, b, k));
  }

  void izq(double x, double y, int a, int abajo, int arriba, Textura f, {int de = 0, bool brillo = false}) {
    final u = ox + ((x - y) * 8).round(), v = oy + ((x + y) * 4).round();
    for (var i = de; i < de + a; i++) {
      for (var t = abajo; t < arriba && t < tope; t++) {
        if (f(i - de, t - abajo) case final k?) brilla(u + i, v + (i >> 1) - 1 - t, k, brillo && (k == brasa || k.r > .98 && k.g > .8));
      }
    }
  }

  void der(double x, double y, int a, int abajo, int arriba, Textura f, {int de = 0, bool brillo = false}) {
    final u = ox + ((x - y) * 8).round(), v = oy + ((x + y) * 4).round();
    for (var i = de; i < de + a; i++) {
      for (var t = abajo; t < arriba && t < tope; t++) {
        if (f(i - de, t - abajo) case final k?) brilla(u + i, v - (i >> 1) - 1 - t, k, brillo && (k == brasa || k.r > .98 && k.g > .8));
      }
    }
  }

  /// Una superficie con altura. Se pinta de atrás hacia delante, así lo de cerca tapa.
  void manto(double x0, double y0, double x1, double y1, double Function(double, double) alto, Color? Function(double, double) f, {double salto = 1 / 16}) {
    for (var y = y0; y < y1; y += salto) {
      for (var x = x0; x < x1; x += salto) {
        final z = alto(x, y);
        if (z > tope) continue;
        if (f(x, y) case final k?) punto(ox + (x - y) * 8, oy + (x + y) * 4 - z - 1, k);
      }
    }
  }

  /// Una caja: tapa clara, izquierda normal y derecha en sombra.
  void bloque(double x0, double y0, double x1, double y1, int z, int h, Color c, {Color? tapa}) {
    manto(x0, y0, x1, y1, (_, _) => (z + h).toDouble(), (_, _) => tapa ?? mezcla(c, .22));
    izq(x0, y1, ((x1 - x0) * 8).round(), z, z + h, (s, t) => t == h - 1 ? mezcla(c, .1) : c);
    der(x1, y1, ((y1 - y0) * 8).round(), z, z + h, (s, t) => mezcla(c, -.24));
  }

  /// Un dibujo plano, de pie en el punto dado.
  void planta(List<String> f, double x, double y, [double z = 0]) {
    final a = f.map((r) => r.length).reduce(max);
    pon(f, ox + ((x - y) * 8).round() - a ~/ 2, oy + ((x + y) * 4 - z).round() - f.length);
  }

  /// Ventana con luz y nieve en el alféizar.
  void hueco(bool izquierda, double x, double y, int de, int z, int a, int b, {bool rota = false, bool nieve_ = true}) {
    const marco = Color(0xFF4A3024);
    Color? f(int s, int t) => s == 0 || s == a + 1 || t == b + 1 || t == 0
        ? (t == 0 && nieve_ ? Colors.white : marco)
        : rota
            ? (s + t * 2) % 5 == 0 ? const Color(0xFF8FA6B8) : tintaA
            : s == a ~/ 2 + 1 && a > 3
                ? marco
                : t < 2
                    ? brasa
                    : const Color(0xFFFFD27A);
    // El alféizar blanco no da luz: solo el cristal.
    izquierda ? izq(x, y, a + 2, z - 1, z + b + 1, f, de: de - 1, brillo: true) : der(x, y, a + 2, z - 1, z + b + 1, f, de: de - 1, brillo: true);
  }

  void puerta_(double x, double y, int de, int a, int b, [Color k = const Color(0xFF6B4632)]) => izq(x, y, a, 0, b, (s, t) => s == 0 || s == a - 1 || t == b - 1 ? mezcla(k, -.45) : s == a - 3 && t == b ~/ 2 ? const Color(0xFFFFD27A) : s.isEven ? k : mezcla(k, -.16), de: de);

  /// Casa a dos aguas con la fachada al sur. Medidas desde el centro, en casillas; alturas, en píxeles.
  void casa({double a = 1.4, double b = 1.35, int h = 13, double r = 13, required Textura pared, required Color techo, bool nevada = true, double cx = 0, double cy = 0, int z = 0}) {
    final w = (a * 16).round(), l = (b * 16).round();
    izq(cx - a, cy + b, w, z, z + h + r.ceil(), (s, t) {
      if (t > h + r * (1 - ((s + .5) / 8 - a).abs() / a)) return null;
      return s == 0 || t == 0 ? mezcla(pared(s, t) ?? tintaA, -.25) : pared(s, t);
    });
    der(cx + a, cy + b, l, z, z + h, (s, t) => mezcla(pared(s + 3, t) ?? tintaA, t > h - 3 ? -.5 : -.28));
    double alto(double x, double y) => z + h + r * (1 - (x - cx).abs() / a) + 1.5;
    const madera = Color(0xFFF0B56A);
    manto(cx - a - .28, cy - b - .1, cx + a + .3, cy + b + .32, alto, (x, y) {
      final d = (x - cx).abs(), fila = d / .235, f = fila - fila.floor(), delante = y > cy + b + .24;
      final nieve_ = nevada && d < a * .4 + (_mancha(y * 2.6 + 7, x > cx ? 2 : 9) - .35) * a * .9;
      if (nieve_) return delante ? nieve2 : x < cx ? Colors.white : const Color(0xFFE9EEF3);
      if (delante) return f > .7 ? mezcla(madera, -.45) : madera;
      final base = x < cx ? mezcla(techo, .16) : techo;
      return f < .3 ? mezcla(base, .2) : f > .74 ? mezcla(base, -.38) : base;
    }, salto: r / a > 12 ? 1 / 32 : 1 / 16);
    // El canto del tejado.
    for (var x = cx - a - .28; x < cx + a + .3; x += 1 / 16) {
      final u = ox + (x - cy - b - .32) * 8, v = oy + (x + cy + b + .32) * 4 - alto(x, 0);
      if (alto(x, 0) < tope) caja(u, v, 1, 2, const Color(0xFF9A5B34));
    }
  }
}

Color mezcla(Color c, double n) => Color.lerp(c, n > 0 ? Colors.white : tintaA, n.abs())!;

Textura troncos(Color c) => (s, t) => t % 4 == 0 ? mezcla(c, -.36) : t % 4 == 3 ? mezcla(c, .2) : (s * 7 + t ~/ 4 * 5) % 23 == 0 ? mezcla(c, -.2) : c;
Textura sillares(Color c) => (s, t) => t % 5 == 0 || (s + t ~/ 5 % 2 * 4) % 8 == 0 ? mezcla(c, -.3) : _azar(s ~/ 4, t ~/ 5) > .8 ? mezcla(c, .14) : c;
Textura encalada(Color c) => (s, t) => t < 3 ? mezcla(c, -.22) : _azar(s, t) > .96 ? mezcla(c, -.12) : c;
Textura tablas(Color c) => (s, t) => s % 4 == 0 ? mezcla(c, -.3) : s % 4 == 1 ? mezcla(c, .12) : c;

/// Las imágenes de la maqueta. Se hacen una vez y se guardan.
class Maquetas {
  static final _hechas = <String, ui.Image>{};

  /// Dónde pisa el centro del edificio dentro de su imagen.
  static const pie = Offset(42, 126), pieRuina = Offset(52, 132), pieArbol = Offset(16, 60), pieMuro = Offset(13, 46), piePasarela = Offset(22, 28), pieEsquina = Offset(24, 72), piePuerta = Offset(32, 66);

  /// `parte`: cuánto lleva levantado, de 0 a 4. `tono`, el color del tejado de las casas.
  static ui.Image edificio(Edificio e, {int nivel = 1, int parte = 4, bool nevado = true, int tono = 0}) => _alzado(e, nivel, parte, nevado, tono).i;

  /// Solo lo que da luz de ese edificio, para pintarlo encima de la noche.
  static ui.Image luces(Edificio e, {int nivel = 1, bool nevado = true, int tono = 0}) => _alzado(e, nivel, 4, nevado, tono).luces;
  static ui.Image interior(Edificio e, [int nivel = 1]) => _interior(e, nivel);
  static ui.Image pila(String que, int n) => _pila(que, n);
  static ui.Image andamio(double alto) => _andamio((alto / 6).round() * 6 + 8);
  static ui.Image durmiente(Persona p, int fase, {bool saco = false, bool espejo = false}) => _durmiente(p, fase, saco, espejo);
  static ui.Image tuSaco(int color, int fase) => _tuSaco(color, fase);
  static ui.Image muro(bool aLoLargo, int nivel, int alto, bool nevado) => _muro(aLoLargo, nivel, alto, nevado);
  static ui.Image pasarela(int lado, int nivel) => _pasarela(lado, nivel);
  static ui.Image esquina(int nivel, bool nevado) => _esquina(nivel, nevado);
  static ui.Image puerta(bool aLoLargo, int nivel, bool nevado) => _puerta(aLoLargo, nivel, nevado);

  /// Lo que quedó de la ciudad: 0 bloque de pisos, 1 hospital, 2 casa sin techo, 3 coche.
  static ui.Image ruina(int n, bool nevado) => _hechas['r$n$nevado'] ??= () {
        final l = Maqueta(104, 156, pieRuina.dx.toInt(), pieRuina.dy.toInt())..aColor = !nevado;
        const verde = Color(0xFF3F8F4F), verde2 = Color(0xFF2B6340), verde3 = Color(0xFF74B85A);
        // Hiedra que cuelga: más arriba que abajo.
        Color? hiedra(int s, int t, int h, double sitio) {
          final m = _mancha(s / 5 + sitio * 9, t / 9 + sitio);
          return m > .55 + (h - t) / h * .46 - (s - sitio * 10).abs() * -.004 ? (_azar(s, t) > .66 ? verde3 : _azar(s, t) > .3 ? verde : verde2) : null;
        }

        Color? nieveO(double x, double y, Color c) => nevado && _mancha(x * 1.6 + 3, y * 1.6) > .36 ? (_mancha(x * 1.6 + 3, y * 1.6) > .5 ? Colors.white : nieve2) : _mancha(x * 2, y * 2 + 9) < .22 ? mezcla(c, -.35) : c;
        void bloquePisos(double x0, double y0, double x1, double y1, int h, Color c, double semilla, {int z = 0, int piso = 13}) {
          final w = ((x1 - x0) * 8).round(), d = ((y1 - y0) * 8).round();
          Color cara(int s, int t, int ancho_, bool oscura) {
            final p = t % piso, col = s % 9, fila = t ~/ piso, vent = p > 3 && p < 11 && col > 1 && col < 8 && s < ancho_ - 1 && t < h - 4;
            final q = _azar(s ~/ 9 + semilla * 3, fila + (oscura ? 7 : 0));
            // Grietas que bajan por el hormigón, y ventanas que alguien tapió con tablas.
            final grieta = (s - (ancho_ * .3 + semilla * 9) % ancho_ - sin(t * .55 + semilla * 7) * 2.2 - _azar(t, semilla * 5) * 1.4).abs() < .7 && t < h * .8 && t > h * .12;
            Color k;
            if (vent && q > .82) {
              k = (col + p).isEven && (col - p + 1).abs() < 1 || p % 3 == 2 ? const Color(0xFF7A4A2C) : const Color(0xFFB9743F);
            } else if (grieta && !vent) {
              k = mezcla(c, -.55);
            } else if (vent) {
              final borde = col == 2 || col == 7 || p == 4 || p == 10;
              k = borde ? const Color(0xFF5D5F6C) : q > .72 ? ((col + p) % 4 < 2 ? const Color(0xFFB9743F) : const Color(0xFF7A4A2C)) : q > .4 ? ((col - p).abs() < 1 ? const Color(0xFF8FA6B8) : tintaA) : p > 7 ? const Color(0xFFB4C9E0) : const Color(0xFF7F98BC);
            } else {
              k = p < 1 ? mezcla(c, -.3) : _mancha(s / 3 + semilla, t / 14) > .72 ? mezcla(c, -.18) : c;
            }
            return oscura ? mezcla(k, -.26) : k;
          }

          l
            ..manto(x0, y0, x1, y1, (_, _) => (z + h).toDouble(), (x, y) => x < x0 + .16 || y < y0 + .16 || x > x1 - .2 || y > y1 - .2 ? mezcla(c, .25) : nieveO(x + semilla, y, const Color(0xFF9AA3A8)))
            ..izq(x0, y1, w, z, z + h, (s, t) => hiedra(s, t, h, semilla) ?? (t > h - 3 ? mezcla(c, .2) : cara(s, t, w, false)))
            ..der(x1, y1, d, z, z + h, (s, t) => (t > 4 ? hiedra(s + 40, t, h, semilla + .3) : null) ?? (t > h - 3 ? mezcla(c, -.1) : cara(s, t, d, true)));
        }

        void matojo(double x, double y) => l.planta(const ['..vV..', '.vVvv.', 'vvVvVv', 'VvVVvV', '.VVVV.'], x, y);
        switch (n) {
          case 0:
            bloquePisos(-1.9, -1.9, 1.9, 1.9, 66, const Color(0xFFC9C4BC), .4);
            l
              ..bloque(.3, -1.2, 1, -.5, 66, 8, const Color(0xFF6F737E), tapa: nevado ? Colors.white : null)
              ..pon(const ['.k', '.k', 'kkk', '.k', '.k', '.k', '.k'], l.ox - 14, l.oy - 82)
              // Los balcones, con ropa que nadie recogió.
              ..izq(-1.9, 2.05, 30, 28, 33, (s, t) => t == 4 || t == 0 ? Colors.white : s % 3 == 0 ? nieve2 : s > 6 && s < 11 ? rojoA : s > 17 && s < 22 ? const Color(0xFF2F8C86) : null)
              ..izq(-1.9, 2.05, 22, 41, 46, (s, t) => t == 4 || t == 0 ? Colors.white : s % 3 == 0 ? nieve2 : s > 10 && s < 15 ? const Color(0xFFE0A63E) : null);
            matojo(-1.2, 2.3);
            matojo(2.3, .8);
          case 1:
            bloquePisos(-2.6, -2.2, 0, 1.2, 46, const Color(0xFFD8D4C4), .7);
            l
              ..bloque(-.7, -1.4, 0, -.4, 46, 14, const Color(0xFFE4E0D0), tapa: nevado ? Colors.white : null)
              ..izq(-.7, -.4, 5, 49, 57, (s, t) => (s - 2).abs() < 1 && t < 7 || (t - 4).abs() < 1 ? rojoA : null);
            bloquePisos(0, -2.2, 2.6, 2.3, 24, const Color(0xFFCFCBBB), .1);
            l
              // La marquesina de urgencias.
              ..bloque(.2, 2.3, 2.2, 3, 10, 3, const Color(0xFFBDB8A6), tapa: nevado ? Colors.white : verde)
              ..bloque(.25, 2.8, .45, 3, 0, 10, const Color(0xFFBDB8A6))
              ..bloque(1.95, 2.8, 2.15, 3, 0, 10, const Color(0xFFBDB8A6));
            matojo(-2.2, 1.6);
            matojo(-1.2, 1.7);
            matojo(3, .4);
          case 2:
            final c = const Color(0xFFB8604A), t0 = sillares(c);
            l
              ..manto(-1.6, -1.6, 1.6, 1.6, (_, _) => 0, (x, y) => _mancha(x * 3, y * 3) > .5 ? (nevado ? Colors.white : const Color(0xFF8CB35A)) : const Color(0xFF9A8F88))
              ..izq(-1.6, -1.6, 26, 0, 24, (s, t) => t > 16 + _mancha(s / 4, 1) * 8 ? null : mezcla(t0(s, t)!, -.2))
              ..der(-1.6, 1.6, 26, 0, 24, (s, t) => t > 6 + s * .5 + _mancha(s / 3, 5) * 6 ? null : t0(s, t))
              ..bloque(-.6, -.4, .2, .3, 0, 4, const Color(0xFF7A5142))
              ..izq(-1.6, 1.6, 26, 0, 14, (s, t) => t > 3 + _mancha(s / 3, 8) * 9 ? null : t0(s, t))
              ..der(1.6, 1.6, 26, 0, 12, (s, t) => t > 2 + _mancha(s / 3, 3) * 8 ? null : mezcla(t0(s, t)!, -.28));
            matojo(1.2, 1.9);
          case 4:
            // La ambulancia que se quedó en la puerta, con la hiedra subiéndole por detrás.
            const c = Color(0xFFE9E6DA);
            Color? lado_(int s, int t) => s < 6 && _mancha(s / 2, t / 3) > .42 ? (_azar(s, t) > .5 ? verde : verde2) : t == 4 || t == 5 ? rojoA : s > 5 && s < 11 && (s == 8 && t > 6 && t < 12 || t == 9 && s > 5 && s < 11) ? rojoA : s > 12 && s < 17 && t > 7 && t < 12 ? const Color(0xFF6F87A0) : c;
            l
              ..bloque(-1.4, -.5, 1.0, .5, 2, 13, c, tapa: nevado ? Colors.white : const Color(0xFFD5D1C2))
              ..izq(-1.4, .5, 19, 2, 15, lado_)
              ..bloque(1.0, -.5, 1.5, .5, 2, 7, c, tapa: nevado ? Colors.white : c)
              ..der(1.0, .5, 8, 9, 14, (s, t) => (s - t).abs() < 1 ? Colors.white : const Color(0xFF6F87A0))
              ..der(1.5, .5, 8, 3, 6, (s, t) => s < 2 || s > 5 ? const Color(0xFFFFD27A) : tintaA)
              ..bloque(.3, -.3, .6, .3, 15, 2, rojoA)
              ..izq(-1.4, .5, 4, 0, 4, (s, t) => tintaA, de: 3)
              ..izq(-1.4, .5, 4, 0, 4, (s, t) => tintaA, de: 17);
            matojo(-1.5, .7);
            matojo(.2, .9);
          default:
            // Un coche que no llegó a salir.
            const c = Color(0xFFE08A3C);
            l
              ..bloque(-1.1, -.45, 1.1, .45, 2, 5, c, tapa: nevado ? Colors.white : mezcla(c, .2))
              ..bloque(-.6, -.4, .5, .4, 7, 5, const Color(0xFF8FA6B8), tapa: nevado ? Colors.white : c)
              ..izq(-1.1, .45, 4, 0, 4, (s, t) => tintaA, de: 2)
              ..izq(-1.1, .45, 4, 0, 4, (s, t) => tintaA, de: 12)
              ..der(1.1, .45, 7, 3, 5, (s, t) => s < 2 || s > 4 ? const Color(0xFFFFD27A) : tintaA);
            matojo(-1.3, .3);
        }
        l.contorno();
        return l.imagen();
      }();

  static const pieMuelle = Offset(40, 34);

  /// Un muelle de tablas sobre el agua, con sus postes y un farol.
  static ui.Image muelle() => _hechas['muelle'] ??= () {
        final l = Maqueta(80, 64, pieMuelle.dx.toInt(), pieMuelle.dy.toInt());
        for (final (x, y) in const [(-1.9, .35), (-.2, .35), (1.5, .35)]) {
          l.bloque(x, y, x + .22, y + .22, -4, 10, const Color(0xFF6B4632));
        }
        l
          ..manto(-2, -.4, 2, .4, (_, _) => 4, (x, y) => (x * 8).floor() % 4 == 0 ? const Color(0xFF7A5136) : (x * 8).floor() % 8 < 4 ? const Color(0xFFC08A57) : const Color(0xFFB07A49))
          ..izq(-2, .4, 32, 2, 4, (s, t) => s % 4 == 3 ? tintaA : const Color(0xFF6B4632))
          ..der(2, .4, 6, 2, 4, (s, t) => const Color(0xFF573726))
          ..bloque(-1.95, -.42, -1.75, -.22, 4, 12, const Color(0xFF6B4632))
          ..bloque(-2, -.47, -1.7, -.17, 16, 4, const Color(0xFFFFD27A))
          ..contorno();
        return l.imagen(espejo: true);
      }();

  /// La cerca del corral: el fondo por un lado y el frente por otro, para que los animales queden en medio.
  static ui.Image cerca(bool frente) => _hechas['cerca$frente'] ??= () {
        final l = Maqueta(80, 56, pieMuelle.dx.toInt(), pieMuelle.dy.toInt() - 4), a = Animales.corralX, b = Animales.corralY;
        const palo = Color(0xFFC08A57);
        void poste(double x, double y) => l.bloque(x - .06, y - .06, x + .06, y + .06, 0, 7, palo);
        Color? barra(int s, int t) => t == 1 || t == 4 ? palo : t == 0 || t == 3 ? const Color(0xFF6B4632) : null;
        for (var k = 0; k < 3; k++) {
          frente ? poste(-a + k * a, b) : poste(-a + k * a, -b);
        }
        for (var k = 0; k < 5; k++) {
          poste(frente ? a : -a, -b + k * b / 2);
        }
        frente ? l.izq(-a, b, (a * 16).round(), 1, 6, barra) : l.izq(-a, -b, (a * 16).round(), 1, 6, barra);
        l.der(frente ? a : -a, b, (b * 16).round(), 1, 6, barra);
        l.contorno();
        return l.imagen();
      }();

  /// Lo que mide cada talla de árbol.
  static const alturas = [11, 17, 25, 37, 54];

  /// Abetos de cinco tallas y tres siluetas, en blanco y negro: ramas de tinta y la nieve que se les queda encima.
  static ui.Image arbol(int talla, bool verde, [int silueta = 0]) => _hechas['a$talla$verde$silueta'] ??= () {
        final h = alturas[talla.clamp(0, 4)], x = pieArbol.dx.toInt(), y = pieArbol.dy.toInt(), l = Lienzo(x * 2 + 1, y + 3), z = Random(talla * 7 + silueta), ancho = h * const [.2, .15, .24][silueta] + 1.4, piso = 4 + talla ~/ 3;
        // Una mancha pálida al pie, donde la nieve se hunde.
        l.elipse(x.toDouble(), y.toDouble(), ancho * .8, 2.4, (u, v) => verde ? const Color(0xFF6F9A3C) : const Color(0xFFE3EAEE));
        for (var k = 0; k < h; k++) {
          final r = k % piso, m = (ancho * (k / h) * (.6 + .4 * r / (piso - 1)) + z.nextDouble() * 1.2).round();
          for (var i = -m; i <= m; i++) {
            // Copos gordos arriba de cada rama; tinta por debajo, en el borde y en el tronco.
            final copo = _azar((i + k ~/ 3) ~/ 2 + talla * 5, k ~/ 2 + silueta * 9), nieve_ = i.abs() < m && copo < const [.72, .55, .34, .3, .3, .3][r] * (verde ? .5 : 1) && (i != 0 || r == 0);
            l.punto(x + i, y - h + k, verde ? (nieve_ ? const Color(0xFF5C9A45) : copo > .8 ? const Color(0xFF2F6B3A) : const Color(0xFF1F4A33)) : nieve_ ? papelMapa : negroMapa);
          }
        }
        l.caja(x, y - 1, 1, 2, negroMapa);
        return l.imagen();
      }();

  /// El margen del suelo dentro de su imagen: el punto (0, 0) del mapa.
  static const pieIsla = Offset(456, 54);

  /// Lo poco que se pinta en la nieve: motas, el lago helado por la orilla y los cortados. Lo demás es papel.
  static ui.Image isla(int semilla, {bool verde = false, int radio = 11}) => _hechas['isla$semilla$verde$radio'] ??= () {
        final l = Lienzo(912, 574), ox = pieIsla.dx.toInt(), oy = pieIsla.dy.toInt(), papel = verde ? pradoMapa : papelMapa, agua = verde ? const Color(0xFF6C9DB8) : aguaMapa;
        for (var v = -40; v < 518; v++) {
          for (var u = -456; u < 456; u++) {
            final p = desdeIso(Offset(u + .5, v + .5)), d = u < -180 ? lago(p.x, p.y) : 9.0;
            if (d < 1) {
              final onda = (u + (sin(v * .5) * 9).round()) % 43 < 8 && v % 9 == 0;
              l.punto(ox + u, oy + v, d > .985 ? negroMapa : d > .955 && (u + v).isEven ? sombraMapa : onda && d < .9 ? (verde ? const Color(0xFF86B4C9) : papelMapa) : agua);
              continue;
            }
            if (p.x < 0 || p.y < 0 || p.x >= lado || p.y >= lado) continue;
            final z = relieve(p.x, p.y).round();
            if (z == 0) continue;
            // El cortado, rayado a pluma. Arriba, nieve.
            final sur = relieve(p.x, p.y + .5) < z, este = relieve(p.x + .5, p.y) < z;
            for (var t = 0; t < z; t++) {
              final k = _mancha(u / 3.2, t / 7);
              l.punto(ox + u, oy + v - t, sur || este ? (verde ? (k > .8 ? const Color(0xFF837A78) : k > .5 ? const Color(0xFFB1A9A0) : const Color(0xFFD6CFC4)) : k > .8 ? negroMapa : k > .5 ? sombraMapa : papel) : papel);
            }
            l.punto(ox + u, oy + v - z, (sur || este) && _azar(u ~/ 4, v ~/ 2) > .5 ? (verde ? const Color(0xFF6F9A3C) : negroMapa) : papel);
          }
        }
        return l.imagen();
      }();

  static ui.Image motas(bool verde) => _hechas['motas$verde'] ??= () {
        final l = Lienzo(240, 240), z = Random(4);
        for (var k = 0; k < 150; k++) {
          l.punto(z.nextInt(240), z.nextInt(240), (verde ? const [Color(0xFFB4CE57), Color(0xFF8BB03D), Color(0xFFFFE27A)] : const [Color(0xFFDDE5EA), Color(0xFFE6ECF0), Color(0xFFCCD7DE)])[k % 3]);
        }
        return l.imagen();
      }();

  static String _firmaCaminos = '';
  static ui.Image? _caminos;

  /// Los caminos que ha abierto la gente andando. En un pueblo ya están empedrados. Se rehacen una vez al día.
  static ui.Image caminos(Aldea a, int semilla, bool verde) {
    final f = '$semilla ${a.semilla} ${a.dia} ${a.etapa.index} $verde';
    if (f == _firmaCaminos && _caminos != null) return _caminos!;
    _firmaCaminos = f;
    final l = Lienzo(912, 574), piedra_ = a.etapa.index > 1;
    const ancho = lado * 2;
    for (final (k, n) in a.pisadas.indexed) {
      if (n < 12) continue;
      final p = Punto((k % ancho) / 2 + .25, (k ~/ ancho) / 2 + .25);
      if (lago(p.x, p.y) < 1.05) continue;
      // Huellas sueltas: más juntas cuanto más se pasa. En un pueblo, el suelo se empiedra.
      final o = iso(p) + pieIsla, mucho = min(1.0, n / 90), empedrado = piedra_ && n > 55 && a.dentro(p);
      for (var h = 0; h < 5; h++) {
        final r = _azar(k + h * 31, h), g = _azar(h * 17, k);
        if (r > .12 + mucho * .5) continue;
        l.caja((o.dx + r * 20 % 9 - 4).floor(), (o.dy + g * 5 - 2).floor(), empedrado ? 3 : 2, 1, verde ? (empedrado ? const Color(0xFFC9C2B4) : const Color(0xFFC0A468)) : empedrado || mucho > .7 ? sombraMapa : const Color(0xFFD5DFE5));
      }
    }
    return _caminos = l.imagen();
  }
}
