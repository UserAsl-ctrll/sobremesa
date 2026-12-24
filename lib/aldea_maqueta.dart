/// La maqueta de Empalizada: el suelo, los edificios, el muro y las ruinas, vistos casi desde el cielo y píxel a píxel.
///
/// La cámara está a `grados` del suelo y mira al norte: de cada cosa se ve el tejado y una franja de su pared del sur.
/// Todo sale de tres piezas de `Maqueta`: `pared`, `manto` (tejados y suelos) y `bloque` (una caja). Las alturas se escriben
/// en píxeles de pared, como si se mirara de frente, y `alza` dice cuánto de eso se ve. Para mover la cámara basta con `grados`.
library;

import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'aldea_dibujos.dart';
import 'aldea_reglas.dart';

part 'aldea_edificios.dart';
part 'aldea_parajes.dart';

/// Desde dónde se mira: 90 sería justo desde arriba, y no se vería ninguna pared.
const grados = 80.0;

/// Lo que mide una casilla del suelo, y lo que sube en pantalla cada píxel de altura.
const casilla = 16.0;
final double alza = 1.633 * cos(grados * pi / 180);

/// Del mapa al dibujo. `sube`, en píxeles de pantalla.
Offset iso(Punto p, [double sube = 0]) => Offset(p.x * casilla, p.y * casilla - sube);
Punto desdeIso(Offset o) => Punto(o.dx / casilla, o.dy / casilla);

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

  /// Lo mismo, como se ve desde el valle.
  ui.Image chica() => (menor(4)..contorno()).imagen();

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

  /// La pared que mira al sur: `a` columnas de dos píxeles, desde la esquina izquierda. `f` recibe columna y altura.
  void pared(double x, double y, int a, int abajo, int arriba, Textura f, {int de = 0, bool brillo = false}) {
    final u = ox + (x * casilla).round() + de * 2, v = oy + (y * casilla).round() - (abajo * alza).round(), n = max(1, ((arriba - abajo) * alza).round());
    for (var r = 0; r < n; r++) {
      final t = ((r + .5) / n * (arriba - abajo)).floor();
      if (t + abajo >= tope) break;
      for (var i = 0; i < a * 2; i++) {
        if (f(i >> 1, t) case final k?) brilla(u + i, v - 1 - r, k, brillo && (k == brasa || k.r > .98 && k.g > .8));
      }
    }
  }

  /// Una superficie con altura. Se pinta de atrás hacia delante, así lo de cerca tapa.
  void manto(double x0, double y0, double x1, double y1, double Function(double, double) alto, Color? Function(double, double) f) {
    for (var y = y0; y < y1; y += 1 / 32) {
      for (var x = x0 + 1 / 64; x < x1; x += 1 / 16) {
        final z = alto(x, y);
        if (z > tope) continue;
        if (f(x, y) case final k?) punto(ox + x * casilla, oy + y * casilla - z * alza, k);
      }
    }
  }

  /// Una caja: la tapa, clara, y su pared del sur.
  void bloque(double x0, double y0, double x1, double y1, int z, int h, Color c, {Color? tapa}) {
    manto(x0, y0, x1, y1, (_, _) => (z + h).toDouble(), (_, _) => tapa ?? mezcla(c, .22));
    final u = ox + x0 * casilla, v = oy + (y1 * casilla).round() - (z * alza).round(), n = max(1, (h * alza).round());
    if (z < tope) caja(u, v - n, max(1, ((x1 - x0) * casilla).round()), n, mezcla(c, -.18));
  }

  /// Un dibujo plano, de pie en el punto dado.
  void planta(List<String> f, double x, double y, [double z = 0]) {
    final a = f.map((r) => r.length).reduce(max);
    pon(f, ox + (x * casilla).round() - a ~/ 2, oy + (y * casilla - z * alza).round() - f.length);
  }

  /// Un dibujo tumbado, para mirarlo desde arriba: el signo que dice de quién es un tejado.
  void signo(List<String> f, double x, double y, double z) {
    final a = f.map((r) => r.length).reduce(max);
    pon(f, ox + (x * casilla).round() - a ~/ 2, oy + (y * casilla - z * alza).round() - f.length ~/ 2);
  }

  /// Ventana con luz y nieve en el alféizar.
  void hueco(double x, double y, int de, int z, int a, int b, {bool rota = false}) =>
      pared(x, y, a, z, z + b, (s, t) => rota ? (s.isEven ? const Color(0xFF8FA6B8) : tintaA) : t < b / 2 ? brasa : const Color(0xFFFFD27A), de: de, brillo: true);
  void puerta_(double x, double y, int de, int a, int b, [Color k = const Color(0xFF6B4632)]) => pared(x, y, a, 0, b, (s, t) => s == 0 || s == a - 1 ? mezcla(k, -.45) : k, de: de);

  /// Un tejado a dos aguas. El caballete va de norte a sur o, `acostado`, de este a oeste. La luz viene del nordeste.
  void tejado(double x0, double y0, double x1, double y1, int z, double r, Color techo, {bool nevado = true, bool acostado = false}) {
    final cx = (x0 + x1) / 2, cy = (y0 + y1) / 2, a = acostado ? (y1 - y0) / 2 : (x1 - x0) / 2;
    double lejos(double x, double y) => acostado ? y - cy : x - cx;
    manto(x0, y0, x1, y1, (x, y) => z + r * (1 - lejos(x, y).abs() / a) + 1.5, (x, y) {
      final d = lejos(x, y), u = acostado ? x : y, luz = acostado ? d < 0 : d > 0, w = d.abs() / a;
      if (nevado && w < .2 + (_mancha(u * 2.2 + 7, d > 0 ? 2 : 9) - .4) * .8) return luz ? Colors.white : nieve2;
      if (w < .07) return mezcla(techo, .45);
      final base = luz ? mezcla(techo, .1) : mezcla(techo, -.24);
      return (d.abs() * casilla / 4) % 1 > .74 ? mezcla(base, -.2) : base;
    });
  }

  /// Casa a dos aguas con la fachada al sur. Medidas desde el centro, en casillas; alturas, en píxeles de pared.
  void casa({double a = 1.4, double b = 1.35, int h = 13, double r = 13, required Textura muro, required Color techo, bool nevada = true, double cx = 0, double cy = 0, int z = 0}) {
    pared(cx - a, cy + b, (a * 16).round(), z, z + h + r.ceil(), (s, t) => t > h + r * (1 - ((s + .5) / 8 - a).abs() / a) ? null : muro(s, t));
    tejado(cx - a - .1, cy - b - .1, cx + a + .1, cy + b + .1, z + h, r, techo, nevado: nevada);
  }
}

Color mezcla(Color c, double n) => Color.lerp(c, n > 0 ? Colors.white : tintaA, n.abs())!;

/// Las imágenes de la maqueta. Se hacen una vez y se guardan.
class Maquetas {
  static final _hechas = <String, ui.Image>{};

  /// Dónde pisa el centro del edificio dentro de su imagen.
  static const pie = Offset(42, 60), pieRuina = Offset(52, 72), pieArbol = Offset(16, 24), pieMuro = Offset(12, 20), piePasarela = Offset(22, 22), pieEsquina = Offset(24, 44), piePuerta = Offset(32, 36);

  /// `parte`: cuánto lleva levantado, de 0 a 4. `tono`, el color del tejado de las casas.
  static ui.Image edificio(Edificio e, {int nivel = 1, int parte = 4, bool nevado = true, int tono = 0}) => _alzado(e, nivel, parte, nevado, tono).i;

  /// El edificio y la ruina, como se ven desde el valle: cuatro veces más pequeños.
  static ui.Image edificioChico(Edificio e, {int nivel = 1, int parte = 4, bool nevado = true, int tono = 0}) => _alzado(e, nivel, parte, nevado, tono).chica;
  static ui.Image ruinaChica(int n, bool nevado) {
    ruina(n, nevado);
    return _hechas['r$n$nevado chica']!;
  }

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
        final l = Maqueta(104, 128, pieRuina.dx.toInt(), pieRuina.dy.toInt())..aColor = true;
        const verde = Color(0xFF3F8F4F), verde2 = Color(0xFF2B6340), verde3 = Color(0xFF74B85A);
        Color hiedra(num x, num y) => _azar(x, y) > .66 ? verde3 : _azar(x, y) > .3 ? verde : verde2;
        // Un bloque de pisos: la azotea con su pretil y su boquete, la hiedra que ha subido por una esquina y las ventanas al sur.
        void bloquePisos(double x0, double y0, double x1, double y1, int h, Color c, double semilla, {bool roto = false}) {
          l
            ..manto(x0, y0, x1, y1, (_, _) => h.toDouble(), (x, y) {
              if (roto && (x - x1 + .9) * (x - x1 + .9) + (y - y0 - .9) * (y - y0 - .9) < .5 + _mancha(x * 4, y * 4) * .5) return ((y - y0) * 4).floor().isEven ? tintaA : const Color(0xFF5D5F6C);
              if ((x - x0) + (y1 - y) < .9 + _mancha(x * 3 + semilla, y * 3) * 1.3) return hiedra((x * 16).floor(), (y * 16).floor());
              if (x < x0 + .14 || y < y0 + .14 || x > x1 - .14 || y > y1 - .14) return mezcla(c, .25);
              final m = _mancha(x * 1.6 + semilla * 9, y * 1.6);
              return nevado && m > .3 ? (m > .42 ? Colors.white : nieve2) : const Color(0xFF9AA3A8);
            })
            ..pared(x0, y1, ((x1 - x0) * 8).round(), 0, h, (s, t) {
              final q = _azar(s ~/ 4 + semilla * 3, t ~/ 13);
              if (_mancha(s / 4 + semilla * 9, t / 14) > .5 + t / h * .3 && s < (x1 - x0) * 4) return hiedra(s, t);
              return t % 13 > 4 && t % 13 < 11 && s % 4 != 0 ? (q > .8 ? const Color(0xFFB9743F) : tintaA) : mezcla(c, -.12);
            });
        }

        void matojo(double x, double y) => l.planta(const ['..vV..', '.vVvv.', 'vvVvVv', 'VvVVvV', '.VVVV.'], x, y);
        final blanco = nevado ? Colors.white : null;
        switch (n) {
          case 0:
            bloquePisos(-1.9, -1.7, 1.9, 1.7, 66, const Color(0xFFC9C4BC), .4, roto: true);
            l
              ..bloque(-.4, -.5, .5, .3, 66, 14, const Color(0xFF6F737E), tapa: blanco)
              ..signo(const ['r...r', '.r.r.', '..r..', '.r.r.', 'r...r'], 1.1, .9, 66);
            matojo(2.2, 1.6);
          case 1:
            bloquePisos(-2.6, -1.9, .1, 1.3, 46, const Color(0xFFD8D4C4), .7);
            l.signo(const ['...rrr...', '...rrr...', '...rrr...', 'rrrrrrrrr', 'rrrrrrrrr', 'rrrrrrrrr', '...rrr...', '...rrr...', '...rrr...'], -1.1, -.6, 46);
            bloquePisos(.1, -1.9, 2.6, 1.9, 24, const Color(0xFFCFCBBB), .1, roto: true);
            l.bloque(.5, 1.9, 2.2, 2.5, 10, 6, const Color(0xFFBDB8A6), tapa: blanco ?? verde);
            matojo(-2.2, 1.9);
          case 2:
            // Una casa sin techo: se ve el suelo, y lo que queda de las paredes.
            const c = Color(0xFFB8604A);
            l
              ..manto(-1.6, -1.6, 1.6, 1.6, (_, _) => 0, (x, y) => _mancha(x * 3, y * 3) > .5 ? (nevado ? Colors.white : const Color(0xFF8CB35A)) : const Color(0xFF9A8F88))
              ..bloque(-1.6, -1.6, 1.6, -1.4, 0, 22, c)
              ..bloque(-1.6, -1.6, -1.4, .7, 0, 16, c)
              ..bloque(1.4, -1.6, 1.6, -.2, 0, 14, c)
              ..bloque(-.6, -.4, .2, .3, 0, 6, const Color(0xFF7A5142))
              ..bloque(-1.6, 1.4, -.4, 1.6, 0, 8, c)
              ..bloque(.9, 1.4, 1.6, 1.6, 0, 12, c);
            matojo(1.2, 1.4);
          case 4:
            // La ambulancia que se quedó en la puerta, con la hiedra subiéndole por detrás.
            const c = Color(0xFFE9E6DA);
            l
              ..bloque(-1.4, -.55, 1.0, .55, 2, 15, c)
              ..bloque(1.0, -.5, 1.5, .5, 2, 8, c, tapa: const Color(0xFF6F87A0))
              ..bloque(.55, -.3, .75, .3, 17, 2, rojoA, tapa: rojoA)
              ..signo(const ['...r...', '...r...', '...r...', 'rrrrrrr', '...r...', '...r...', '...r...'], -.25, 0, 17);
            matojo(-1.4, .5);
          default:
            // Un coche que no llegó a salir.
            const c = Color(0xFFE08A3C);
            l
              ..bloque(-1.1, -.5, 1.1, .5, 2, 7, c, tapa: blanco ?? mezcla(c, .2))
              ..bloque(-.6, -.42, .5, .42, 9, 5, const Color(0xFF8FA6B8), tapa: const Color(0xFF6F87A0))
              ..manto(-.4, -.38, .3, .38, (_, _) => 14, (_, _) => blanco ?? c);
        }
        l.contorno();
        _hechas['r$n$nevado chica'] = l.chica();
        return l.imagen();
      }();

  static const pieMuelle = Offset(40, 34);

  /// Un muelle de tablas sobre el agua, con sus postes y un farol.
  static ui.Image muelle() => _hechas['muelle'] ??= () {
        final l = Maqueta(80, 64, pieMuelle.dx.toInt(), pieMuelle.dy.toInt())..aColor = true;
        for (final x in const [-1.9, -.2, 1.5]) {
          for (final y in const [-.6, .45]) {
            l.bloque(x, y, x + .22, y + .18, 0, 12, const Color(0xFF6B4632));
          }
        }
        l
          ..bloque(-2, -.45, 2, .45, 0, 6, const Color(0xFF7A5136))
          ..manto(-2, -.45, 2, .45, (_, _) => 6, (x, y) => (x * 4) % 1 < .25 ? const Color(0xFF7A5136) : (x * 4).floor().isEven ? const Color(0xFFC08A57) : const Color(0xFFB07A49))
          ..bloque(-1.95, -.42, -1.7, -.17, 6, 14, const Color(0xFF6B4632), tapa: const Color(0xFFFFD27A))
          ..contorno();
        return l.imagen();
      }();

  /// La cerca del corral: el fondo por un lado y el frente por otro, para que los animales queden en medio.
  static ui.Image cerca(bool frente) => _hechas['cerca$frente'] ??= () {
        final l = Maqueta(80, 56, 40, 30), a = Animales.corralX, b = Animales.corralY;
        const palo = Color(0xFFC08A57);
        void barra(double x0, double y0, double x1, double y1) => l.bloque(x0, y0, x1, y1, 0, 8, palo);
        if (frente) {
          barra(-a, b, a, b + .13);
        } else {
          barra(-a, -b, a, -b + .13);
          barra(-a, -b, -a + .13, b);
          barra(a - .13, -b, a, b);
        }
        l.contorno();
        return l.imagen();
      }();

  /// Lo que mide cada talla de árbol.
  static const alturas = <double>[11, 17, 25, 37, 54];

  /// Lo ancho que es cada talla de árbol, desde el tronco.
  static const copas = [4.0, 5.5, 7.5, 10.0, 13.0];

  /// Abetos de cinco tallas y tres siluetas, vistos desde arriba: pisos de ramas en estrella, con la nieve en medio y la punta algo al norte.
  static ui.Image arbol(int talla, bool verde, [int silueta = 0]) => _hechas['a$talla$verde$silueta'] ??= () {
        final n = talla.clamp(0, 4), radio = copas[n], x = pieArbol.dx, y = pieArbol.dy, l = Lienzo(33, 40), puntas = 6 + n ~/ 2 + silueta, pisos = n < 1 ? 1 : n < 3 ? 2 : 3;
        for (var k = 0; k < pisos; k++) {
          final r = radio * (1 - k / pisos * .92), sube = alturas[n] * alza * k / pisos, gira = k * .9 + silueta;
          l.elipse(x, y - sube, r + 1, r + 1, (u, v) {
            final d = sqrt(u * u + v * v) * (r + 1), g = atan2(v, u), onda = cos(g * puntas + gira), punta = r * (.8 + .2 * onda), luz = u - v > -.15;
            if (d > punta) return null;
            final borde = d > punta - 1.15;
            if (verde) return borde ? const Color(0xFF2F6B3A) : luz ? const Color(0xFF5C9A45) : const Color(0xFF3B7A3E);
            return borde ? const Color(0xFF9DB0BC) : luz ? papelMapa : sombraMapa;
          });
        }
        l.contorno();
        return l.imagen();
      }();

  /// El margen del suelo dentro de su imagen: el punto (0, 0) del mapa. El lago se sale del mapa por el oeste y por el sur.
  static const pieIsla = Offset(96, 48);

  /// Lo poco que se pinta en la nieve: el lago helado por la orilla y los cortados. Lo demás es papel.
  static ui.Image isla(bool verde) => _hechas['isla$verde'] ??= () {
        final l = Lienzo(1040, 1040), ox = pieIsla.dx.toInt(), oy = pieIsla.dy.toInt(), papel = verde ? pradoMapa : papelMapa, agua = verde ? const Color(0xFF6C9DB8) : aguaMapa;
        for (var v = 600; v < 1040 - oy; v++) {
          for (var u = -ox; u < 300; u++) {
            final p = desdeIso(Offset(u + .5, v + .5)), d = lago(p.x, p.y);
            if (d >= 1) continue;
            final onda = (u + (sin(v * .5) * 9).round()) % 43 < 8 && v % 13 == 0;
            l.punto(ox + u, oy + v, d > .985 ? negroMapa : d > .965 && (u + v).isEven ? sombraMapa : onda && d < .9 ? (verde ? const Color(0xFF86B4C9) : papelMapa) : agua);
          }
        }
        for (final (cx, cy, radio, _) in cerros) {
          for (var v = ((cy - radio - 2) * casilla).floor(); v < (cy + radio + 2) * casilla; v++) {
            for (var u = ((cx - radio - 2) * casilla).floor(); u < (cx + radio + 2) * casilla; u++) {
              final p = desdeIso(Offset(u + .5, v + .5)), z = relieve(p.x, p.y);
              if (z == 0 || p.x < 0 || p.y < 0) continue;
              // La pared que da al sur, rayada a pluma. Arriba, nieve. El canto se marca donde el suelo baja.
              final sube = (z * alza).round(), sur = relieve(p.x, p.y + .5) < z, canto = relieve(p.x + .12, p.y) < z || relieve(p.x - .12, p.y) < z || relieve(p.x, p.y - .12) < z;
              for (var t = 0; sur && t < sube; t++) {
                final k = _mancha(u / 3.2, t / 7);
                l.punto(ox + u, oy + v - t, verde ? (k > .8 ? const Color(0xFF837A78) : k > .5 ? const Color(0xFFB1A9A0) : const Color(0xFFD6CFC4)) : k > .8 ? negroMapa : k > .5 ? sombraMapa : const Color(0xFFE2E8EC));
              }
              l.punto(ox + u, oy + v - sube, canto && _azar(u ~/ 5, v ~/ 5) > .35 ? (verde ? const Color(0xFF6F9A3C) : sombraMapa) : papel);
            }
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
    final l = Lienzo((lado * casilla).round(), (lado * casilla).round()), piedra_ = a.etapa.index > 1;
    const ancho = lado * 2;
    for (final (k, n) in a.pisadas.indexed) {
      if (n < 12) continue;
      final p = Punto((k % ancho) / 2 + .25, (k ~/ ancho) / 2 + .25);
      if (lago(p.x, p.y) < 1.05) continue;
      // Huellas sueltas: más juntas cuanto más se pasa. En un pueblo, el suelo se empiedra.
      final o = iso(p), mucho = min(1.0, n / 90), empedrado = piedra_ && n > 55 && a.dentro(p);
      for (var h = 0; h < 5; h++) {
        final r = _azar(k + h * 31, h), g = _azar(h * 17, k);
        if (r > .12 + mucho * .5) continue;
        l.caja((o.dx + r * 20 % 9 - 4).floor(), (o.dy + g * 9 - 4).floor(), empedrado ? 3 : 2, empedrado ? 2 : 1, verde ? (empedrado ? const Color(0xFFC9C2B4) : const Color(0xFFC0A468)) : empedrado || mucho > .7 ? sombraMapa : const Color(0xFFD5DFE5));
      }
    }
    return _caminos = l.imagen();
  }
}
