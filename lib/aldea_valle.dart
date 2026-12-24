/// El valle de Empalizada, visto desde muy lejos: tres terrazas con sus cortados, el lago, los bosques, los caminos y los sitios.
///
/// Un píxel de aquí son cuatro del mapa de cerca. El terreno sale de una altura por punto (`alturaValle`) y se pinta de atrás hacia
/// delante: donde el suelo baja de golpe, se ve la pared. Para mover un sitio basta con cambiarlo en `sitiosValle`; su camino va detrás.
library;

import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'aldea_dibujos.dart';
import 'aldea_maqueta.dart';
import 'aldea_reglas.dart';

const valleAncho = 360, valleAlto = 640;

/// Lo que se pinta de más por arriba y por abajo, para poder sacar cualquier sitio de debajo de los mandos.
const valleSobra = 56;

/// Dónde queda la hoguera de la aldea, y cuántos píxeles del mapa de cerca caben en uno de estos.
const casaValle = Offset(180, 300), vecesValle = 4.0;
Offset aValle(Offset dibujo) => casaValle + (dibujo - iso(centro)) / vecesValle;
Offset deValle(Offset v) => iso(centro) + (v - casaValle) * vecesValle;

// ---------------------------------------------------------------- El terreno

const _arriba = 46.0, _abajo = -44.0, _mar = 34.0;
double _suave(double t) => t <= 0 ? 0 : t >= 1 ? 1 : t * t * (3 - 2 * t);

/// Por dónde se corta la terraza de arriba y la de en medio, y cuánto tarda en bajar: casi nada en un cortado, mucho en una rampa.
double _bordeAlto(double x) => 176 - 26 * exp(-pow((x - 196) / 70, 2)) + 66 * _suave((x - 268) / 74) + 5 * sin(x * .09) + 2.4 * sin(x * .31);
double _bordeBajo(double x) => 452 + 26 * sin(x * .017 + .6) - 34 * _suave((x - 230) / 90) + 5 * sin(x * .11 + 2) + 2 * sin(x * .37);
const _rampaAlta = 212.0, _rampaBaja = 206.0;
double _costa(double x) => 616 - 74 * _suave((x - 226) / 120) + 4 * sin(x * .13) + 2 * sin(x * .41);
double _cuesta(double x, double rampa) => 1.5 + 58 * exp(-pow((x - rampa) / 15, 4));

/// Lo alto que está el suelo del valle. La aldea está a cero.
double alturaValle(double x, double y) {
  final a = _cuesta(x, _rampaAlta), b = _cuesta(x, _rampaBaja);
  return _arriba * (1 - _suave((y - _bordeAlto(x) + a / 2) / a)) + _abajo * _suave((y - _bordeBajo(x) + b / 2) / b) - _mar * _suave((y - _costa(x)) / 1.5);
}

/// Menos de 1, agua. El lago de cerca es la esquina de este.
double aguaValle(double x, double y) {
  final p = desdeIso(deValle(Offset(x, y)));
  double elipse(double cx, double cy, double rx, double ry) {
    final a = (x - cx) / rx, b = (y - cy) / ry, g = atan2(b, a);
    return sqrt(a * a + b * b) / (1 + .07 * sin(g * 3 + 1) + .05 * sin(g * 5 + 2) + .025 * sin(g * 11));
  }

  if (y > _costa(x) + 1) return .5;
  return min(lago(p.x, p.y), elipse(60, 352, 94, 62));
}

/// El río helado: baja de la sierra, salta el cortado y llega al lago. Devuelve lo lejos que está su centro.
double _rio(double x, double y) => y < 300 ? (x - (118 + 16 * sin(y * .028 + .4) + 5 * sin(y * .09) - 34 * _suave((y - 236) / 62))).abs() : 99;

// ---------------------------------------------------------------- Los sitios y sus caminos

/// Dónde está cada sitio, sobre el suelo. Lo que se ve en pantalla sube tanto como mida el terreno.
const sitiosValle = {
  Sitio.barrio: Offset(312, 312), Sitio.granja: Offset(262, 392), Sitio.hospital: Offset(306, 482), Sitio.biblioteca: Offset(246, 112), //
  Sitio.cuartel: Offset(232, 540), Sitio.isla: Offset(70, 372), Sitio.faro: Offset(24, 334),
};
const vecinasValle = [Offset(58, 118), Offset(318, 142), Offset(84, 520)];

/// Por dónde pasa cada camino desde la puerta de la aldea. Los sitios del agua no tienen: se va en barco.
const _pasos = <Object, List<Offset>>{
  Sitio.barrio: [Offset(226, 306), Offset(262, 318)],
  Sitio.granja: [Offset(184, 334), Offset(200, 366), Offset(232, 384)],
  Sitio.hospital: [Offset(184, 334), Offset(200, 366), Offset(206, 420), Offset(206, 470), Offset(254, 490)],
  Sitio.biblioteca: [Offset(182, 262), Offset(204, 216), Offset(212, 160), Offset(214, 128)],
  Sitio.cuartel: [Offset(184, 334), Offset(200, 366), Offset(206, 420), Offset(206, 470), Offset(214, 508)],
  0: [Offset(182, 262), Offset(204, 216), Offset(212, 160), Offset(196, 122), Offset(150, 104), Offset(100, 122)],
  1: [Offset(182, 262), Offset(204, 216), Offset(212, 160), Offset(232, 138), Offset(276, 150)],
  2: [Offset(184, 334), Offset(200, 366), Offset(206, 420), Offset(206, 470), Offset(170, 506), Offset(122, 510)],
  Sitio.isla: [Offset(136, 304), Offset(110, 330)],
  Sitio.faro: [Offset(136, 304), Offset(80, 322)],
};

/// El camino entero, suavizado, de la aldea al sitio (o a la aldea vecina, por su número). Cada punto está a un píxel del anterior.
List<Offset> caminoValle(Object a) => _caminos[a] ??= () {
      final fin = a is Sitio ? sitiosValle[a]! : vecinasValle[a as int], p = [casaValle, ..._pasos[a]!, fin], r = <Offset>[];
      for (var k = 0; k < p.length - 1; k++) {
        final a = p[max(0, k - 1)], b = p[k], c = p[k + 1], d = p[min(p.length - 1, k + 2)], n = (c - b).distance.ceil();
        for (var i = 0; i < n; i++) {
          final t = i / n, u = t * t, v = u * t;
          r.add((b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * u + (b * 3 - a - c * 3 + d) * v) / 2);
        }
      }
      return r..add(fin);
    }();
final _caminos = <Object, List<Offset>>{};

/// Del suelo a la pantalla.
Offset subeValle(Offset p) => p - Offset(0, alturaValle(p.dx, p.dy).roundToDouble());

// ---------------------------------------------------------------- El dibujo

/// Los colores de una estación. Con nieve, tinta sobre papel; en primavera, el valle entero reverdece.
class Paleta {
  const Paleta(this.suelo, this.claro, this.sombra, this.pared, this.pared2, this.grieta, this.agua, this.agua2, this.orilla, this.senda, this.senda2, this.arbol, this.arbol2, this.copa);
  final Color suelo, claro, sombra, pared, pared2, grieta, agua, agua2, orilla, senda, senda2, arbol, arbol2, copa;
  static const nieve = Paleta(papelMapa, Color(0xFFEEF3F6), sombraMapa, Color(0xFFE2E8EC), Color(0xFFC3D0D9), Color(0xFF7F92A1), Color(0xFFD6E3EA), Color(0xFFE8F0F4), Color(0xFF9DB2BF), Color(0xFFDCE5EA), Color(0xFFBFCDD6), negroMapa, Color(0xFF3A4452), papelMapa);
  static const verde = Paleta(Color(0xFF9DBE45), Color(0xFFB4CE57), Color(0xFF6F9A3C), Color(0xFFD6CFC4), Color(0xFFB1A9A0), Color(0xFF837A78), Color(0xFF6C9DB8), Color(0xFF86B4C9), Color(0xFF4B7793), Color(0xFFD9C084), Color(0xFFC0A468), Color(0xFF1F4A33), Color(0xFF2F6B3A), Color(0xFF5C9A45));
}

double _ruido(num x, num y) {
  final v = sin(x * 127.1 + y * 311.7) * 43758.5453;
  return v - v.floorToDouble();
}

double _mancha(double x, double y) {
  final i = x.floorToDouble(), j = y.floorToDouble(), u = _suave(x - i), v = _suave(y - j);
  return (_ruido(i, j) * (1 - u) + _ruido(i + 1, j) * u) * (1 - v) + (_ruido(i, j + 1) * (1 - u) + _ruido(i + 1, j + 1) * u) * v;
}

/// El valle entero, sin nada que se mueva. Se hace una vez por estación.
ui.Image valle(bool verde) => _valles[verde] ??= () {
      final c = verde ? Paleta.verde : Paleta.nieve, l = Lienzo(valleAncho, valleAlto + 2 * valleSobra), fondo = List.filled(valleAncho, -99);
      Offset sube(Offset p) => subeValle(p) + Offset(0, valleSobra * 1.0);
      // ---- El suelo y las paredes, columna a columna y de atrás hacia delante.
      for (var x = 0; x < valleAncho; x++) {
        for (var y = _arriba.floor() - valleSobra - 2; y < 999; y++) {
          final fx = x + .5, fy = y + .5, h = alturaValle(fx, fy), s = (y - h).round() + valleSobra;
          final baja = s - fondo[x], cae_ = alturaValle(fx, fy - 1) - alturaValle(fx, fy + 1), pie = cae_ > 3, agua = h.abs() < 1 || h < _abajo - 9 ? aguaValle(fx, fy) : 9.0, rio = _rio(fx, fy), helado = agua < 1 || rio < 3.4;
          // La pared: placas verticales, unas al sol y otras no.
          for (var k = max(0, fondo[x] + 1); k < min(l.h, s + (pie ? 1 : 0)) && baja < 200; k++) {
            if (baja < 5 && !pie) {
              l.punto(x, k, k % 7 == 0 && (x + k) % 11 < 7 ? c.claro : c.suelo);
              continue;
            }
            final t = (k - fondo[x]) / baja, placa = _mancha(x / 5.5, y / 60) + .35 * _mancha(x / 2.2 + 9, 3), cae = _ruido(x, 5) < .1 && _mancha(x / 3, k / 9) > .35;
            l.punto(x, k, rio < 4 && t > 0 ? (_ruido(x, 2) > .6 ? c.agua : c.agua2) : t < .07 ? c.claro : cae ? c.grieta : placa > .78 ? c.pared2 : placa < .34 && t > .3 ? c.pared2 : c.pared);
          }
          fondo[x] = s;
          if (s >= l.h) break;
          if (pie) continue;
          // Al pie del cortado, su sombra.
          final alto = alturaValle(fx + 7, fy - 12) - h;
          l.punto(
            x,
            s,
            helado
                ? (agua < 1 && agua > .965 || agua >= 1 && rio > 2.6 ? c.orilla : alto > 8 ? c.orilla : (s % 7 == 0 && (x + s * 5) % 31 < 9) ? c.agua2 : c.agua)
                : alto > 8 && cae_ < .5
                    ? c.sombra
                    : _mancha(fx / 31, fy / 9) * .7 + _mancha(fx / 9 + 5, fy / 4) * .3 > .64
                        ? c.claro
                        : c.suelo,
          );
        }
      }
      // ---- Los caminos.
      for (final a in _pasos.keys) {
        if (a is Sitio && a.agua) continue;
        final m = caminoValle(a);
        for (var k = 20; k < m.length; k++) {
          final o = sube(m[k]);
          l.caja(o.dx - 1, o.dy - 1, 3, 2, c.senda);
          if (k % 3 == 0) l.punto(o.dx + (k % 2) * 2 - 1, o.dy + 1, c.senda2);
        }
      }
      // ---- Los campos de la granja, a surcos.
      for (final (cx, cy, w, h, seca) in const [(296.0, 376.0, 17, 9, false), (300.0, 398.0, 15, 8, true), (232.0, 404.0, 13, 7, false)]) {
        for (var j = -h; j <= h; j++) {
          for (var i = -w; i <= w; i++) {
            final o = sube(Offset(cx + i + j * .7, cy + j));
            l.punto(o.dx, o.dy, i.abs() == w || j.abs() == h ? c.senda2 : (i + 60) % 5 < 2 ? c.senda2 : verde ? (seca ? const Color(0xFFE4C24A) : const Color(0xFFBCCB4A)) : c.claro);
          }
        }
      }
      // ---- El bosque: corros espesos y mucho vacío entre medias.
      final arboles = bosqueValle();
      for (final (x, y, t, _) in arboles) {
        final o = sube(Offset(x, y));
        _sombraArbol(l, o, tallasValle[t], c);
      }
      for (final (x, y, t, z) in arboles) {
        _pintaArbol(l, sube(Offset(x, y)), tallasValle[t], z, c, verde);
      }
      return l.imagen();
    }();
final _valles = <bool, ui.Image>{};

/// Lo que mide cada abeto del valle.
const tallasValle = [7, 10, 14, 19, 26];

/// Dónde hay abetos: x, y, talla y número. Ya ordenados de atrás hacia delante.
List<(double, double, int, int)> bosqueValle() => _bosque ??= () {
      final z = Random(5), l = <(double, double, int, int)>[], libres = [for (final p in sitiosValle.values) (p, 24.0), for (final p in vecinasValle) (p, 27.0)], sendas = [for (final a in _pasos.keys) if (a is! Sitio || !a.agua) ...caminoValle(a)];
      for (var k = 0; k < 14000; k++) {
        final x = z.nextDouble() * valleAncho, y = -8 + z.nextDouble() * 660, p = Offset(x, y), d = Offset((x - casaValle.dx) / 118, (y - casaValle.dy) / 62).distance;
        // La espesura, en manchas grandes; hacia los bordes se cierra.
        final borde = max((x - 180).abs() / 180 - .72, 0) * 1.5, n = _mancha(x / 46 + 3, y / 30 + 1) + .35 * _mancha(x / 17, y / 11) + borde;
        if (n < .8 || d < 1 || z.nextDouble() > (n - .74) * 5) continue;
        if (y > _costa(x) - 6 || aguaValle(x, y) < 1.12 || _rio(x, y) < 9) continue;
        final h = alturaValle(x, y);
        if ((alturaValle(x, y + 5) - h).abs() > 3 || (alturaValle(x, y - 3) - h).abs() > 3) continue;
        if (libres.any((o) => (o.$1 - p).distance < o.$2) || sendas.any((o) => (o.dx - x).abs() < 6 && o.dy < y + 5 && o.dy > y - 15)) continue;
        if (Rect.fromLTRB(210, 362, 326, 414).contains(p)) continue;
        if (l.any((o) => (o.$1 - x).abs() < 4 && (o.$2 - y).abs() < 2.6)) continue;
        final t = z.nextInt(40) == 0 ? 4 : n > 1.05 ? 1 + z.nextInt(3) : z.nextInt(3);
        l.add((x, y, t, k));
      }
      return l..sort((a, b) => a.$2.compareTo(b.$2));
    }();
List<(double, double, int, int)>? _bosque;

/// Un abeto suelto, para los que se pueden talar.
ui.Image arbolValle(int h, int silueta, bool verde) {
  final l = Lienzo(17, h + 2);
  _pintaArbol(l, Offset(8, h * 1.0), h, silueta, verde ? Paleta.verde : Paleta.nieve, verde);
  return l.imagen();
}

void _sombraArbol(Lienzo l, Offset o, int h, Paleta c) {
  for (var k = 0; k < h; k++) {
    final m = ((h - k) * .2 + (k % 3) * .4).round();
    for (var i = -m; i <= m; i++) {
      final x = (o.dx - k * .62 + i).floor(), y = (o.dy + k * .5).floor();
      if (x < 0 || y < 0 || x >= l.w || y >= l.h) continue;
      final ya = l.color(x, y);
      if (ya == c.suelo || ya == c.claro) l.punto(x, y, c.sombra);
    }
  }
}

void _pintaArbol(Lienzo l, Offset o, int h, int z, Paleta c, bool verde) {
  final ancho = h * const [.26, .21, .3][z % 3] + .6, piso = h > 11 ? 4 : 3;
  for (var k = 0; k < h; k++) {
    final r = k % piso, m = (ancho * (k / h) * (.62 + .38 * r / (piso - 1)) + _ruido(z, k) * .9).round();
    for (var i = -m; i <= m; i++) {
      final n = _ruido(o.dx.floor() + i + z, k ~/ 1 + z * 3), luz = i > 0 || n > .75;
      final copo = n < (verde ? const [.5, .3, .12, .1] : const [.66, .42, .22, .16])[r] && (i != 0 || r == 0);
      l.punto(o.dx + i, o.dy - h + k, copo && luz ? c.copa : copo ? (verde ? c.arbol2 : c.copa) : i > m * .3 && n > .5 ? c.arbol2 : c.arbol);
    }
  }
  l.punto(o.dx, o.dy, c.arbol);
}
