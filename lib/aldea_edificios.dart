part of 'aldea_maqueta.dart';

/// Los edificios de Empalizada, por dentro y por fuera, con sus tres niveles.
///
/// Se levantan piso a piso: `_piso` pone una planta y `casa` remata con el tejado. Un edificio nuevo es un caso más
/// en `_levanta` y otro en `interior`; su altura, una línea en `_altos`.

/// Lo que mide cada uno, por nivel. Lo usan el andamio y la sombra.
const _altos = <Edificio, List<double>>{
  Edificio.tienda: [28], Edificio.cabana: [30, 45, 62], Edificio.almacen: [29, 40, 54], Edificio.taller: [30, 41, 42], Edificio.enfermeria: [30, 44, 56], //
  Edificio.escuela: [36, 53, 72], Edificio.torre: [58, 68, 76], Edificio.huerto: [22, 28, 30], Edificio.calabozo: [26], Edificio.hoguera: [4],
};
double altoDe(Edificio e, int nivel) => _altos[e]![(nivel - 1).clamp(0, _altos[e]!.length - 1)];

const _troncoE = Color(0xFFB57A45), _piedraE = Color(0xFF98A0B0), _calE = Color(0xFFF3ECDC), _oroE = Color(0xFFFFD27A), _vigaE = Color(0xFF6B4632);
const _tejas = [Color(0xFFC8423F), Color(0xFFC9782F), Color(0xFF3E6F9F), Color(0xFF8A4A66)];

extension _Obra on Maqueta {
  /// Una planta: pared al sur, pared al este en sombra y una viga arriba.
  void _piso(double a, double b, int z, int h, Textura t, {bool viga = true}) {
    final w = (a * 16).round(), d = (b * 16).round();
    izq(-a, b, w, z, z + h, (s, q) => viga && q >= h - 2 ? (q == h - 1 ? const Color(0xFFE8BE86) : _vigaE) : s == 0 || s == w - 1 ? mezcla(t(s, q) ?? tintaA, -.3) : q == h - 3 && viga ? mezcla(t(s, q) ?? tintaA, -.25) : t(s, q));
    der(a, b, d, z, z + h, (s, q) => viga && q >= h - 2 ? (q == h - 1 ? const Color(0xFFB98A5E) : const Color(0xFF4A3024)) : mezcla(t(s + 3, q) ?? tintaA, s == d - 1 || q == h - 3 ? -.45 : -.28));
  }

  /// Un cilindro con su tapa: silos, torreones, chimeneas gordas.
  void cilindro(double cx, double cy, double r, int z, int h, Textura t) {
    final a = (r * 11.3).round(), u = ox + (cx - cy) * 8, v = oy + (cx + cy) * 4;
    for (var i = -a; i <= a; i++) {
      final k = i / a, borde = sqrt(max(0, 1 - k * k)) * r * 5.65;
      for (var q = z; q < z + h && q < tope; q++) {
        final c = t(i + a, q - z);
        if (c != null) punto(u + i, v + borde - q - 1, mezcla(c, k < -.55 ? .12 : k > .75 ? -.42 : k > .2 ? -.12 - k * .22 : 0));
      }
    }
    if (z + h < tope) manto(cx - r, cy - r, cx + r, cy + r, (_, _) => (z + h).toDouble(), (x, y) => (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r ? mezcla(t(0, 0) ?? tintaA, .3) : null);
  }

  /// Un tejado en punta o una cúpula, redondos. `forma` va de 0 en el borde a 1 en el centro.
  void remate(double cx, double cy, double r, int z, double h, Color c, {bool nieve_ = true, double Function(double)? forma, Color? Function(double, double)? dibujo}) {
    manto(cx - r, cy - r, cx + r, cy + r, (x, y) {
      final d = 1 - sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)) / r;
      return z + h * (forma?.call(max(0, d)) ?? d);
    }, (x, y) {
      final d = sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)) / r, g = atan2(y - cy, x - cx), luz = cos(g - 2.5);
      if (d > 1) return null;
      if (dibujo?.call(d, g) case final k?) return luz < -.4 ? mezcla(k, -.2) : k;
      if (nieve_ && d < .42 + _azar((g * 4).floor(), 5) * .24) return luz > -.2 ? Colors.white : nieve2;
      final base = (d * r * 6).floor().isEven ? mezcla(c, .12) : c;
      return luz > .35 ? mezcla(base, .18) : luz < -.35 ? mezcla(base, -.32) : base;
    }, salto: 1 / 32);
  }

  void chimenea(double x, double y, int z, int h, bool nieve_, [Color c = _piedraE]) => this
    ..bloque(x - .22, y - .22, x + .22, y + .22, z, h, c)
    ..bloque(x - .29, y - .29, x + .29, y + .29, z + h, 2, mezcla(c, -.3), tapa: nieve_ ? Colors.white : tintaA);
}

/// Vigas cruzadas sobre cal: la planta de arriba de una casa buena.
Textura entramado(Color c) => (s, t) => s % 8 == 0 || (s % 8 - t % 12).abs() < 1 && s ~/ 8 % 2 == 0 || (s % 8 + t % 12 - 8).abs() < 1 && s ~/ 8 % 2 == 1 ? const Color(0xFF7A5038) : t == 0 ? mezcla(c, -.3) : c;
Textura ladrillo(Color c) => (s, t) => t % 3 == 0 || (s + t ~/ 3 % 2 * 3) % 6 == 0 ? mezcla(c, -.28) : _azar(s ~/ 6, t ~/ 3) > .75 ? mezcla(c, .14) : c;

class _Alzado {
  const _Alzado(this.i, this.luces);
  final ui.Image i, luces;
}

final _alzados = <String, _Alzado>{};
_Alzado _alzado(Edificio e, int nivel, int parte, bool nevado, int tono) => _alzados['${e.name}$nivel$parte$nevado${e == Edificio.cabana ? tono % 4 : 0}'] ??= () {
      final l = Maqueta(84, 146, Maquetas.pie.dx.toInt(), Maquetas.pie.dy.toInt())..aColor = !nevado, alto = altoDe(e, nivel);
      if (parte < 4) {
        // El solar y lo que se lleve levantado.
        l
          ..manto(-1.55, -1.55, 1.55, 1.55, (_, _) => 0, (x, y) => (x * 4).floor().isEven ? const Color(0xFFB98A5E) : const Color(0xFFA87A50))
          ..tope = alto * parte / 4;
      }
      _levanta(l, e, nivel, nevado, _tejas[tono % 4]);
      l
        ..tope = 999
        ..contorno();
      final q = Lienzo(l.w, l.h);
      for (final (x, y, c) in l.luces) {
        if (l.color(x, y) == c) q.punto(x, y, c);
      }
      return _Alzado(l.imagen(), q.imagen());
    }();

void _levanta(Maqueta l, Edificio e, int nivel, bool n, Color teja) {
  final barril = Dibujos.filas('barril'), saco = Dibujos.filas('saco'), mata = Dibujos.filas('mata');
  switch (e) {
    case Edificio.tienda:
      const r = 1.5;
      l.manto(-r, -r, r, r, (x, y) => max(0, 31 * (1 - sqrt(x * x + y * y) / r)), (x, y) {
        final d = sqrt(x * x + y * y) / r, g = atan2(y, x);
        if (d > 1) return null;
        final luz = cos(g - 2.5), franja = d > .52 && d < .72, dibujo = franja && ((g * 6).floor().isEven != (d > .62));
        final c = dibujo ? const Color(0xFFC8503C) : d > .9 ? const Color(0xFFB98A5E) : const Color(0xFFF0DFBA);
        if (n && d < .34 + _azar((g * 5).floor(), 3) * .16) return luz > 0 ? Colors.white : nieve2;
        return luz > .35 ? mezcla(c, .15) : luz < -.35 ? mezcla(c, -.26) : c;
      });
      for (var t = 0; t < 15; t++) {
        final m = ((15 - t) * .3).floor();
        for (var i = 0; i < m * 2 + 1; i++) {
          l.brilla(l.ox - 7 - m + t * .28 + i, l.oy + 5 - t - 1, t < 4 ? const Color(0xFFE8823A) : const Color(0xFF3A2430), t < 4);
        }
      }
      l.pon(const ['m....m', '.M..M.', '..MM..', '..MM..'], l.ox - 3, l.oy - 35);
    case Edificio.cabana:
      l.chimenea(.85, -.75, 12, const [22, 36, 52][nivel - 1], n);
      if (nivel == 1) {
        l
          ..casa(h: 17, r: 14, pared: troncos(_troncoE), techo: teja, nevada: n)
          ..puerta_(-1.4, 1.35, 8, 7, 14, const Color(0xFF8E2B34))
          ..hueco(true, -1.4, 1.35, 2, 6, 3, 5, nieve_: n)
          ..hueco(true, -1.4, 1.35, 17, 6, 3, 5, nieve_: n)
          ..hueco(false, 1.4, 1.35, 3, 6, 5, 5, nieve_: n)
          ..hueco(false, 1.4, 1.35, 13, 6, 5, 5, nieve_: n)
          ..planta(const ['.lll.', 'lMlMl', 'MlMlM'], 1.8, .1);
      } else {
        final alta = nivel == 3;
        l._piso(1.4, 1.35, 0, 17, alta ? sillares(_piedraE) : troncos(_troncoE));
        if (alta) l._piso(1.47, 1.42, 17, 15, entramado(_calE));
        final z = alta ? 32 : 17;
        l
          ..casa(a: 1.52, b: 1.47, h: 13, r: alta ? 17 : 15, z: z, pared: entramado(alta ? const Color(0xFFF6E3C0) : _calE), techo: teja, nevada: n)
          ..puerta_(-1.4, 1.35, 8, 7, 14, alta ? const Color(0xFF2F6B4A) : const Color(0xFF8E2B34))
          ..hueco(true, -1.4, 1.35, 2, 6, 3, 5, nieve_: n)
          ..hueco(true, -1.4, 1.35, 17, 6, 3, 5, nieve_: n)
          ..hueco(false, 1.4, 1.35, 3, 6, 4, 5, nieve_: n)
          ..hueco(false, 1.4, 1.35, 13, 6, 4, 5, nieve_: n);
        for (var p = 17; p <= z; p += 15) {
          final a = p == z ? 1.52 : 1.47, b = p == z ? 1.47 : 1.42;
          l
            ..hueco(true, -a, b, 3, p + 3, 4, 5, nieve_: n)
            ..hueco(true, -a, b, 16, p + 3, 4, 5, nieve_: n)
            ..hueco(false, a, b, 3, p + 3, 4, 5, nieve_: n)
            ..hueco(false, a, b, 14, p + 3, 4, 5, nieve_: n);
        }
        l
          ..hueco(true, -1.52, 1.47, 10, z + 16, 3, 4, nieve_: n)
          // El balcón, con sus tiestos.
          ..izq(-.75, 1.72, 12, 16, 21, (s, t) => t == 4 ? const Color(0xFFE8BE86) : t == 0 ? _vigaE : s % 3 == 0 ? _troncoE : null)
          ..izq(-.75, 1.72, 12, 21, 23, (s, t) => s % 4 == 1 ? rojoA : s % 4 == 2 ? verdeA : null);
      }
    case Edificio.almacen:
      final a = nivel == 3 ? 1.1 : 1.5, cx = nivel == 3 ? -.42 : 0.0, h = const [18, 27, 24][nivel - 1], r = const [11.0, 13.0, 13.0][nivel - 1];
      l
        ..casa(a: a, b: 1.4, h: h, r: r, cx: cx, pared: tablas(const Color(0xFFC04E3C)), techo: nivel == 1 ? const Color(0xFF7A5142) : const Color(0xFF55607A), nevada: n)
        ..izq(cx - a, 1.4, 14, 0, 15, (s, t) => s == 0 || s == 13 || t == 14 || (s - t).abs() < 1 || (s + t - 13).abs() < 1 ? _calE : const Color(0xFF8E3A30), de: nivel == 3 ? 2 : 5);
      if (nivel == 1) l.hueco(true, cx - a, 1.4, 10, 20, 3, 4, nieve_: n);
      if (nivel > 1) {
        // El pajar, con su polea.
        final de = nivel == 3 ? 5 : 8;
        l
          ..izq(cx - a, 1.4, 8, 18, 27, (s, t) => s == 0 || s == 7 || t == 8 || t == 0 ? _calE : t < 5 ? (_azar(s, t) > .4 ? _oroE : const Color(0xFFE0A63E)) : const Color(0xFF4A2A24), de: de)
          ..izq(cx - a, 1.75, 2, 30, 32, (s, t) => _vigaE, de: de + 4)
          ..izq(cx - a, 1.75, 1, 20, 30, (s, t) => const Color(0xFFE9DFC8), de: de + 5)
          ..planta(saco, cx - a + (de + 5) / 8, 1.75, 17);
      }
      if (nivel == 3) {
        l
          ..cilindro(1.02, .55, .74, 0, 40, (s, t) => t % 9 == 0 ? _vigaE : ladrillo(const Color(0xFFC9C4BC))(s, t))
          ..remate(1.02, .55, .86, 40, 14, const Color(0xFF3E6F9F), nieve_: n);
      }
      l
        ..planta(barril, 1.9, 1.3)
        ..planta(saco, 1.95, -.4)
        ..planta(barril, -.9, 1.85);
    case Edificio.taller:
      l.chimenea(-.75, -.6, 10, const [28, 40, 46][nivel - 1], n, const Color(0xFFB8604A));
      if (nivel > 1) l.chimenea(.2, -.8, 10, const [0, 32, 52][nivel - 1], n, const Color(0xFFB8604A));
      switch (nivel) {
        case 1:
          l.casa(a: 1.45, b: 1.35, h: 18, r: 12, pared: sillares(_piedraE), techo: const Color(0xFF4F6690), nevada: n);
        case 2:
          l
            .._piso(1.45, 1.35, 0, 18, sillares(_piedraE))
            ..casa(a: 1.5, b: 1.42, h: 11, r: 12, z: 18, pared: tablas(const Color(0xFFC98F58)), techo: const Color(0xFF4F6690), nevada: n)
            ..hueco(true, -1.5, 1.42, 3, 21, 5, 4, nieve_: n)
            ..hueco(true, -1.5, 1.42, 15, 21, 5, 4, nieve_: n)
            ..hueco(false, 1.5, 1.42, 9, 21, 6, 4, nieve_: n);
        default:
          l._piso(1.5, 1.45, 0, 29, ladrillo(const Color(0xFFB8604A)));
          // El tejado en dientes de sierra, con sus claraboyas.
          l.manto(-1.55, -1.5, 1.55, 1.5, (x, y) => 29 + 11 * ((y + 1.5) % 1), (x, y) {
            final f = (y + 1.5) % 1;
            return n && f < .5 && _mancha(x * 2, y * 2) > .4 ? Colors.white : f < .06 ? tintaA : mezcla(const Color(0xFF55607A), f * .4);
          }, salto: 1 / 32);
          for (final y in const [-.5, .5, 1.5]) {
            l.izq(-1.55, y, 25, 29, 40, (s, t) => s % 6 == 0 || t == 0 || t == 10 ? _vigaE : _oroE, brillo: true);
          }
          l
            ..hueco(true, -1.5, 1.45, 3, 18, 6, 5, nieve_: n)
            ..hueco(true, -1.5, 1.45, 14, 18, 6, 5, nieve_: n)
            ..hueco(false, 1.5, 1.45, 4, 18, 6, 5, nieve_: n)
            ..hueco(false, 1.5, 1.45, 14, 18, 6, 5, nieve_: n);
      }
      l
        ..izq(-1.45, 1.35, 11, 0, 14, (s, t) {
          final d = (s - 5).abs();
          return t > 13 - d * .6 ? null : d == 5 ? tintaA : t < 2 ? const Color(0xFF5B3A34) : t < 8 - d * 1.2 + (s % 3) ? (t < 5 - d ? const Color(0xFFFFF0B8) : t < 7 - d * .8 ? _oroE : brasa) : const Color(0xFF7A2B1C);
        }, de: 6, brillo: true)
        ..hueco(false, 1.45, 1.35, 8, 6, 6, 5, nieve_: n)
        ..planta(Dibujos.filas('yunque'), .6, 1.95)
        ..planta(const ['g..', 'dgM', 'g.M', '..M', '..M'], 1.95, .5);
    case Edificio.enfermeria:
      const agua = Color(0xFF2F9C94);
      Color? cruz(int s, int t) => (s - 4).abs() < 2 && t > 0 && t < 8 || (t - 4).abs() < 2 && s > 0 && s < 8 ? rojoA : Colors.white;
      if (nivel == 1) {
        l
          ..casa(h: 17, r: 14, pared: encalada(_calE), techo: agua, nevada: n)
          ..izq(-1.4, 1.35, 9, 17, 26, cruz, de: 7);
      } else if (nivel == 2) {
        l
          .._piso(1.4, 1.35, 0, 17, encalada(_calE))
          ..casa(a: 1.46, b: 1.41, h: 14, r: 14, z: 17, pared: encalada(_calE), techo: agua, nevada: n)
          ..izq(-1.46, 1.41, 9, 32, 41, cruz, de: 7);
      } else {
        // Azotea con pretil y la cruz en alto.
        for (var k = 0; k < 3; k++) {
          l._piso(1.45, 1.4, k * 16, 16, encalada(_calE));
        }
        l
          ..manto(-1.45, -1.4, 1.45, 1.4, (_, _) => 48, (x, y) => n ? (_mancha(x * 2, y * 2) > .45 ? Colors.white : nieve2) : const Color(0xFFB9C6C4))
          ..bloque(-1.5, 1.25, 1.5, 1.45, 48, 4, agua, tapa: n ? Colors.white : null)
          ..bloque(1.3, -1.4, 1.5, 1.45, 48, 4, agua, tapa: n ? Colors.white : null)
          ..izq(-.7, 1.46, 11, 46, 57, (s, t) => (s - 5).abs() < 2 && t > 0 && t < 10 || (t - 5).abs() < 2 && s > 0 && s < 10 ? rojoA : Colors.white);
      }
      for (var k = 1; k < nivel; k++) {
        final z = k * 16 + (nivel == 2 ? 1 : 0), a = nivel == 2 ? 1.46 : 1.45, b = nivel == 2 ? 1.41 : 1.4;
        for (final de in const [3, 10, 17]) {
          l
            ..hueco(true, -a, b, de, z + 4, 3, 6, nieve_: n)
            ..hueco(false, a, b, de, z + 4, 3, 6, nieve_: n);
        }
      }
      l
        ..puerta_(-1.4, 1.35, 8, 8, 14, const Color(0xFF2F8C86))
        ..hueco(true, -1.4, 1.35, 2, 6, 3, 5, nieve_: n)
        ..hueco(false, 1.4, 1.35, 3, 6, 4, 6, nieve_: n)
        ..hueco(false, 1.4, 1.35, 13, 6, 4, 6, nieve_: n);
    case Edificio.escuela:
      const azul = Color(0xFF3E5FA0), miel = Color(0xFFF0B95C);
      final z = const [0, 17, 17][nivel - 1];
      if (nivel < 3) {
        // El campanario.
        l
          ..bloque(-.5, -1.2, .4, -.3, 0, 36 + z, _calE)
          ..izq(-.5, -.3, 4, 27 + z, 34 + z, (s, t) => t == 1 || t > 1 && s > 0 && s < 3 ? _oroE : tintaA, de: 2)
          ..casa(a: .55, b: .5, h: 0, r: 11, z: 36 + z, cx: -.05, cy: -.75, pared: encalada(_calE), techo: azul, nevada: n);
      } else {
        // El observatorio: una cúpula abierta por la que asoma el telescopio.
        l
          ..cilindro(.35, -.6, .8, 0, 58, encalada(_calE))
          ..remate(.35, -.6, .9, 58, 13, const Color(0xFF5F7FB8), nieve_: n, forma: (d) => sqrt(1 - (1 - d) * (1 - d)), dibujo: (d, g) => (g - 2.2).abs() < .28 && d > .2 ? tintaA : null)
          ..pon(const ['Yy......', 'YyYy....', '..YyYy..', '....YyYy'], l.ox - 6, l.oy - 71);
      }
      if (nivel > 1) l._piso(1.4, 1.35, 0, 17, nivel == 3 ? sillares(_piedraE) : encalada(miel));
      l.casa(a: nivel == 1 ? 1.4 : 1.46, b: nivel == 1 ? 1.35 : 1.41, h: nivel == 1 ? 17 : 14, r: 12, z: z, pared: encalada(miel), techo: const Color(0xFF3E6FB4), nevada: n);
      if (nivel > 1) {
        for (final de in const [2, 10, 17]) {
          l
            ..hueco(true, -1.46, 1.41, de, 21, 3, 5, nieve_: n)
            ..hueco(false, 1.46, 1.41, de, 21, 3, 5, nieve_: n);
        }
        // El reloj, siempre a en punto.
        l.izq(-1.46, 1.41, 7, 31, 38, (s, t) => (s - 3) * (s - 3) + (t - 3) * (t - 3) > 11 ? null : (s == 3 && t > 2 && t < 6 || t == 3 && s > 2 && s < 5) ? tintaA : Colors.white, de: 8);
      }
      l
        ..puerta_(-1.4, 1.35, 8, 7, 14, azul)
        ..hueco(true, -1.4, 1.35, 2, 6, 3, 5, nieve_: n)
        ..hueco(true, -1.4, 1.35, 17, 6, 3, 5, nieve_: n)
        ..hueco(false, 1.4, 1.35, 3, 6, 4, 5, nieve_: n)
        ..hueco(false, 1.4, 1.35, 13, 6, 4, 5, nieve_: n);
    case Edificio.torre:
      final h = const [34, 42, 46][nivel - 1];
      if (nivel == 3) {
        l
          ..cilindro(0, 0, 1.05, 0, h, sillares(_piedraE))
          ..cilindro(0, 0, 1.22, h, 4, (s, t) => mezcla(_piedraE, -.12));
        for (var k = 0; k < 8; k++) {
          final g = k * pi / 4 + .4, x = cos(g) * 1.05, y = sin(g) * 1.05;
          l.bloque(x - .16, y - .16, x + .16, y + .16, h + 4, 6, _piedraE, tapa: n ? Colors.white : null);
        }
        l
          ..remate(0, 0, .95, h + 13, 17, const Color(0xFF3E5FA0), nieve_: n)
          ..caja(l.ox - 6, l.oy + 4 - h - 12, 2, 12, _vigaE)
          ..caja(l.ox + 5, l.oy + 4 - h - 12, 2, 12, _vigaE);
        for (final (de, z) in const [(-5, 14), (3, 27), (-6, 36)]) {
          for (var j = 0; j < 6; j++) {
            l.brilla(l.ox + de, l.oy + 5 - z - j, j < 2 ? brasa : _oroE, true);
            l.brilla(l.ox + de + 1, l.oy + 5 - z - j, j < 2 ? brasa : _oroE, true);
          }
        }
        for (var j = 0; j < 14; j++) {
          final w = j > 11 ? 2 : 3;
          l.caja(l.ox - 1 - w ~/ 2, l.oy + 5 - j, w + 2, 1, j == 13 ? tintaA : const Color(0xFF5B3A34));
        }
      } else {
        for (final (x, y) in const [(-.75, -.75), (.75, -.75), (-.75, .75), (.75, .75)]) {
          l.bloque(x - .13, y - .13, x + .13, y + .13, 0, h, const Color(0xFF9A6B42));
        }
        if (nivel == 2) l._piso(.88, .88, 0, 20, tablas(_troncoE));
        for (var z = nivel == 2 ? 21 : 4; z < h - 10; z += 13) {
          l
            ..izq(-.8, .85, 13, z, z + 12, (s, t) => (s - t).abs() < 1 || (s + t - 12).abs() < 1 ? const Color(0xFFD9A36B) : null)
            ..der(.85, .8, 13, z, z + 12, (s, t) => (s - t).abs() < 1 || (s + t - 12).abs() < 1 ? const Color(0xFF8A5C3A) : null);
        }
        if (nivel == 2) l..puerta_(-.88, .88, 4, 6, 12)..hueco(false, .88, .88, 5, 10, 3, 4, nieve_: n);
        l
          ..manto(-1.15, -1.15, 1.15, 1.15, (_, _) => h.toDouble(), (x, y) => (y * 5).floor().isEven ? const Color(0xFFD9A36B) : _troncoE)
          ..izq(-1.15, 1.15, 18, h - 3, h + 7, (s, t) => t == 9 ? const Color(0xFFE8BE86) : troncos(_troncoE)(s, t))
          ..der(1.15, 1.15, 18, h - 3, h + 7, (s, t) => mezcla(troncos(_troncoE)(s, t)!, -.28));
        for (final (x, y) in const [(-1.05, -1.05), (1.05, -1.05), (-1.05, 1.05), (1.05, 1.05)]) {
          l.bloque(x - .1, y - .1, x + .1, y + .1, h + 5, 11, const Color(0xFF9A6B42));
        }
        l.casa(a: 1.15, b: 1.15, h: 0, r: 12, z: h + 15, pared: tablas(const Color(0xFF34477F)), techo: const Color(0xFF3E5FA0), nevada: n);
      }
      l.pon(const ['Mrrrrr', 'Mrrrr.', 'Mrrrrr', 'M.....', 'M.....', 'M.....'], l.ox, l.oy - h - const [32, 32, 33][nivel - 1]);
    case Edificio.huerto:
      const vidrio = Color(0xFFBFE6E4);
      Color? cristal(int s, int t) => s % 6 == 0 || t % 7 == 0 ? Colors.white : t < 7 ? ((s * 3 + t) % 7 < 3 ? const Color(0xFF3F8F4F) : const Color(0xFF7CC06A)) : (s + t) % 9 == 0 ? Colors.white : vidrio;
      if (nivel == 3) {
        l
          ..cilindro(0, 0, 1.42, 0, 9, cristal)
          ..remate(0, 0, 1.45, 9, 21, vidrio, nieve_: false, forma: (d) => sqrt(1 - (1 - d) * (1 - d)), dibujo: (d, g) {
            final raya = (g * 5 / pi).abs() % 1 < .12 || (d * 5) % 1 < .14;
            return raya ? Colors.white : n && d < .16 ? Colors.white : _mancha(g * 3, d * 6) > .55 && d > .35 ? (_azar((g * 9).floor(), (d * 9).floor()) > .7 ? const Color(0xFFE8823A) : const Color(0xFF6DB56A)) : cos(g - 2.5) > .3 ? const Color(0xFFE2F5F3) : vidrio;
          })
          ..planta(const ['.bBb.', '.wBw.', '..B..', 'gggggg', '.gddg.'], 1.9, 1.2);
      } else {
        final h = nivel == 1 ? 10 : 16;
        l
          ..casa(a: 1.45, b: 1.4, h: h, r: 11, pared: cristal, techo: vidrio, nevada: false)
          ..manto(-1.6, -1.45, 1.7, 1.6, (x, y) => h + 11 * (1 - x.abs() / 1.45) + 1.6, (x, y) {
            final raya = (x.abs() * 8).round() % 5 == 0 || ((y + 2) * 8).round() % 7 == 0;
            return raya ? Colors.white : n && x.abs() < .2 + _mancha(y * 3, 4) * .3 ? Colors.white : (x * 3 + y * 5).round() % 6 == 0 ? const Color(0xFF8FCB84) : x < 0 ? const Color(0xFFD8F1EF) : vidrio;
          })
          ..puerta_(-1.45, 1.4, 8, 7, h, const Color(0xFF58A06B));
      }
      l
        ..planta(mata, -1.0, 1.85)
        ..planta(mata, 1.9, .5)
        ..planta(mata, 1.9, -.5);
    case Edificio.calabozo:
      final m = sillares(const Color(0xFF7E879B));
      l
        ..manto(-1.25, -1.25, 1.25, 1.25, (_, _) => 22, (x, y) => n ? (_mancha(x * 2, y * 2) > .4 ? Colors.white : nieve2) : _piedraE)
        ..izq(-1.25, 1.25, 20, 0, 22, m)
        ..der(1.25, 1.25, 20, 0, 22, (s, t) => mezcla(m(s, t)!, -.28));
      for (var k = 0; k < 4; k++) {
        final d = -1.25 + k * .7;
        l
          ..bloque(1.05, 1.0 - d - .85, 1.25, 1.35 - d - .85, 22, 5, const Color(0xFF8D94A6), tapa: n ? Colors.white : null)
          ..bloque(d, 1.05, d + .35, 1.25, 22, 5, const Color(0xFF9AA2B4), tapa: n ? Colors.white : null);
      }
      Color reja(int s, int t) => s.isEven ? const Color(0xFFA9B1C2) : tintaA;
      l
        ..izq(-1.25, 1.25, 5, 12, 17, reja, de: 2)
        ..puerta_(-1.25, 1.25, 9, 8, 14, const Color(0xFF454A5C))
        ..der(1.25, 1.25, 5, 11, 16, reja, de: 3)
        ..der(1.25, 1.25, 5, 11, 16, reja, de: 12);
    case Edificio.hoguera:
      l.planta(Dibujos.filas('fuego0'), 0, .4);
  }
}

/// El andamio de una obra: hasta dónde llega lo levantado.
ui.Image _andamio(int h) => _otras['andamio$h'] ??= () {
      final l = Maqueta(84, 146, Maquetas.pie.dx.toInt(), Maquetas.pie.dy.toInt());
      for (final (x, y) in const [(-1.65, 1.65), (0.0, 1.7), (1.65, 1.65), (1.7, 0.0), (1.65, -1.65)]) {
        l.caja(l.ox + ((x - y) * 8).round(), l.oy + ((x + y) * 4).round() - h, 2, h, const Color(0xFFC08A57));
      }
      for (var z = 8; z < h; z += 10) {
        l
          ..izq(-1.7, 1.7, 27, z, z + 2, (s, t) => t == 0 ? _vigaE : const Color(0xFFD9A36B))
          ..der(1.7, 1.7, 27, z, z + 2, (s, t) => t == 0 ? const Color(0xFF54362A) : const Color(0xFFA9703F));
      }
      l
        ..planta(const ['.lll.', 'lMMMl', 'lllll', 'lMMMl'], 2.05, 1.4)
        ..contorno();
      return l.imagen();
    }();

final _otras = <String, ui.Image>{};

/// Por dentro, sin tejado: suelo, dos paredes con altura y los muebles. Las camas caen justo donde duerme la gente.
ui.Image _interior(Edificio e, int nivel) => _otras['i${e.name}$nivel'] ??= () {
      final l = Maqueta(84, 146, Maquetas.pie.dx.toInt(), Maquetas.pie.dy.toInt())..aColor = true;
      const a = 1.5, w = 24;
      final (suelo, muro) = switch (e) {
        Edificio.tienda => (const Color(0xFFB06A4A), const Color(0xFFF0DFBA)),
        Edificio.huerto => (const Color(0xFF8A6A4C), const Color(0xFFBFE6E4)),
        Edificio.calabozo => (const Color(0xFF6B7286), _piedraE),
        Edificio.enfermeria => (const Color(0xFFD9E3E0), _calE),
        Edificio.escuela => (const Color(0xFFC98B4E), const Color(0xFFF0B95C)),
        Edificio.taller => (const Color(0xFF8D8A8C), _piedraE),
        Edificio.cabana => (nivel == 3 ? const Color(0xFFB5794A) : const Color(0xFFC98B4E), nivel == 1 ? _troncoE : nivel == 2 ? _calE : _piedraE),
        _ => (const Color(0xFFC98B4E), const Color(0xFFC04E3C)),
      };
      if (e == Edificio.tienda) {
        // Media lona, para ver quién duerme.
        l.manto(-1.35, -1.35, 1.35, 1.35, (x, y) => 0, (x, y) => x * x + y * y > 1.8 ? null : (x * x + y * y) > 1.2 ? const Color(0xFF8E4A38) : ((x + y) * 5).floor().isEven ? const Color(0xFFC8503C) : const Color(0xFFD98A5A));
        l.manto(-1.35, -1.35, 1.35, 1.35, (x, y) => max(0, 28 * (1 - sqrt(x * x + y * y) / 1.35)), (x, y) {
          final d = sqrt(x * x + y * y) / 1.35;
          return d > 1 || x + y > -.75 ? null : d > .5 && d < .7 ? const Color(0xFFB4654A) : mezcla(const Color(0xFFD9C49C), x < y ? .1 : -.15);
        });
        l.contorno();
        return l.imagen();
      }
      final papel_ = e == Edificio.cabana || e == Edificio.almacen ? (nivel == 1 ? troncos(muro) : nivel == 2 ? entramado(muro) : sillares(muro)) : e == Edificio.huerto ? (int s, int t) => s % 6 == 0 || t % 7 == 0 ? Colors.white : muro : e == Edificio.enfermeria || e == Edificio.escuela ? encalada(muro) : sillares(muro);
      l
        ..manto(-a, -a, a, a, (_, _) => 0, (x, y) => ((y + 2) * 4 % 1) < .2 || ((x + 2) * 2 + ((y + 2) * 4).floor() * 1.3) % 4 < .14 ? mezcla(suelo, -.2) : suelo)
        // Las paredes de atrás se ven por dentro.
        ..izq(-a, -a, w, 0, 17, (s, t) => t > 14 ? Colors.white : t < 2 ? _vigaE : mezcla(papel_(s, t) ?? suelo, -.12))
        ..der(-a, a, w, 0, 17, (s, t) => t > 14 ? Colors.white : t < 2 ? _vigaE : papel_(s, t));
      void caja(double x, double y, double p, double q, int h, Color c, [Color? tapa]) => l.bloque(x, y, x + p, y + q, 0, h, c, tapa: tapa);
      const mad = _troncoE, tabla = Color(0xFFE2B27A), mantas = [Color(0xFFC8423F), Color(0xFF4E7FB5), Color(0xFFE0A63E), Color(0xFF5B9A66), Color(0xFF8A5C9A), Color(0xFFD98A5A)];
      void cama(Punto p, Color c, [int z = 0]) => l
        ..bloque(p.x - .5, p.y - .25, p.x + .5, p.y + .25, z, 2, const Color(0xFF9A6B42), tapa: c)
        ..bloque(p.x - .5, p.y - .21, p.x - .24, p.y + .21, z + 2, 1, Colors.white);
      void alfombra(Color c) => l.manto(-.35, -1.2, .3, 1.1, (_, _) => 0, (x, y) => x < -.29 || x > .24 ? _oroE : (y * 6).floor().isEven ? c : mezcla(c, .12));
      switch (e) {
        case Edificio.cabana:
          alfombra(nivel == 1 ? const Color(0xFF8E4A38) : const Color(0xFF3E5FA0));
          // Una chimenea en la pared del fondo.
          l.bloque(-.22, -1.5, .3, -1.25, 0, 15, _piedraE);
          l.izq(-.22, -1.25, 4, 1, 6, (s, t) => t < 2 ? _oroE : brasa);
          for (final (k, p) in catres.indexed) {
            cama(p, mantas[k]);
            if (k + 6 >= Edificio.cabana.camas[nivel - 1]) continue;
            // La litera de arriba, con sus postes.
            for (final (x, y) in const [(-.5, -.25), (.44, -.25), (-.5, .2), (.44, .2)]) {
              l.bloque(p.x + x, p.y + y, p.x + x + .1, p.y + y + .1, 0, 15, _vigaE);
            }
            cama(p, mantas[(k + 2) % 6], 10);
          }
          caja(-1.2, .85, .55, .45, 6, mad, tabla);
          if (nivel > 1) l.planta(const ['.yr.', '.vv.', '.dd.'], -.9, 1.1, 6);
          caja(.6, .9, .7, .4, 8, const Color(0xFF7A5142));
        case Edificio.almacen:
          for (final (k, (x, y, h)) in const [(-1.35, -1.35, 12), (-.7, -1.35, 8), (-1.35, -.7, 8), (.2, -1.35, 10), (.85, -1.35, 6), (-1.35, 0.0, 10)].indexed) {
            caja(x, y, .55, .55, h, k.isEven ? const Color(0xFFC08A57) : const Color(0xFFA9703F), k.isEven ? _oroE : null);
          }
          l
            ..planta(Dibujos.filas('barril'), .8, .1)
            ..planta(Dibujos.filas('barril'), 1.15, .5)
            ..planta(Dibujos.filas('saco'), -.7, .5)
            ..planta(Dibujos.filas('saco'), -.4, .8)
            ..planta(Dibujos.filas('pescado'), .2, .9);
        case Edificio.taller:
          caja(-1.4, -1.4, .9, .7, 14, const Color(0xFFB8604A), tintaA);
          l.izq(-1.4, -.7, 5, 1, 8, (s, t) => t < 3 ? _oroE : brasa, de: 1);
          caja(.2, -1.35, 1.1, .5, 7, mad, tabla);
          l
            ..planta(const ['.gg.yy.', 'gddgYYy'], .8, -1.1, 7)
            ..planta(Dibujos.filas('yunque'), -.1, .3);
          caja(-1.35, .3, .45, 1, 7, mad, tabla);
          if (nivel > 1) {
            // El gran engranaje.
            for (var k = 0; k < 360; k += 3) {
              final g = k * pi / 180, r = k ~/ 15 % 2 == 0 ? 7.0 : 5.0;
              for (var q = 3.0; q < r; q++) {
                l.punto(l.ox + 11 + cos(g) * q * .9, l.oy - 9 + sin(g) * q, const Color(0xFFE0A63E));
              }
            }
          }
        case Edificio.enfermeria:
          for (final p in catres.take(3 + nivel)) {
            cama(p, const Color(0xFF8FC9C3));
          }
          caja(-.25, -1.4, .5, .4, 9, Colors.white);
          l.izq(-.25, -1.0, 4, 3, 7, (s, t) => s == 1 || t == 1 ? rojoA : Colors.white);
        case Edificio.escuela:
          l.izq(-1.5, -1.5, 16, 4, 13, (s, t) => s == 0 || s == 15 || t == 0 || t == 8 ? mad : (s * 3 + t * 5) % 11 == 0 ? Colors.white : const Color(0xFF2F5B4A), de: 4);
          for (final (x, y) in const [(-1.0, -.3), (0.0, -.3), (-1.0, .6), (0.0, .6)]) {
            caja(x, y, .65, .32, 5, mad, tabla);
          }
          caja(1.0, -1.35, .4, 1.8, 11, const Color(0xFF7A5142));
          for (var k = 0; k < 9; k++) {
            l.izq(1.0 + k % 3 * .12, .46, 1, 2 + k ~/ 3 * 3, 4 + k ~/ 3 * 3, (s, t) => mantas[k % 6]);
          }
        case Edificio.huerto:
          for (var y = -1.3; y < 1; y += .75) {
            caja(-1.25, y, 2.4, .42, 3, _vigaE, const Color(0xFF4A3024));
            for (var x = -1.05; x < 1.1; x += .5) {
              l.planta(Dibujos.filas('mata').sublist(0, 3), x, y + .2, 3);
            }
          }
        case Edificio.calabozo:
          cama(catres[0], humo);
          for (var i = 0; i < 12; i++) {
            l.caja(l.ox - 12 + i * 2, l.oy - 14 + i, 1, 15, const Color(0xFFA9B1C2));
          }
        default:
      }
      // El zócalo de delante, con el hueco de la puerta.
      l
        ..izq(-a, a, w, 0, 4, (s, t) => s > 8 && s < 16 ? null : t == 3 ? Colors.white : mezcla(muro, -.1))
        ..der(a, a, w, 0, 4, (s, t) => t == 3 ? nieve2 : mezcla(muro, -.35))
        ..contorno();
      return l.imagen();
    }();

/// Alguien que duerme, tapado hasta el cuello. `fase` es la respiración: 0 o 1. Con saco, al raso.
ui.Image _tuSaco(int color, int fase) => _otras['yo$color$fase'] ??= () {
      final l = Maqueta(28, 24, 14, 13)..aColor = true, k = abrigos[color % abrigos.length];
      l
        ..manto(-.6, -.32, .6, .32, (_, _) => 0, (x, y) => const Color(0xFF7A5142))
        ..manto(-.2, -.22, .46, .22, (x, y) => 2.0 + fase, (x, y) => k)
        ..izq(-.2, .22, 5, 0, 2 + fase, (s, q) => mezcla(k, -.2))
        ..der(.46, .22, 4, 0, 1 + fase, (s, q) => mezcla(k, -.4))
        ..pon(const ['.ccc.', 'ccccs', 'csksk', '.sss.'], l.ox - 7, l.oy - 7, {'c': k, 's': const Color(0xFFDDAE86), 'k': const Color(0xFF7C5239)})
        ..contorno();
      return l.imagen();
    }();

ui.Image _durmiente(Persona p, int fase, bool saco, bool espejo) => _otras['d${p.id % 84}${p.oficio?.index}${p.enferma || p.mordida >= 0}${p.menor}${p.mayor}$fase$saco$espejo'] ??= () {
      final l = Maqueta(28, 24, 14, 13)..aColor = true, t = Gente.tonos(p), k = p.id * 5 % 6, fin = p.menor ? .26 : .46;
      final manta = saco ? const [Color(0xFF6C7A3A), Color(0xFF8A5A3A), Color(0xFF4E6A8A)][p.id % 3] : const [Color(0xFFC8423F), Color(0xFF4E7FB5), Color(0xFFE0A63E), Color(0xFF5B9A66), Color(0xFF8A5C9A), Color(0xFFD98A5A)][k];
      if (saco) {
        l
          ..manto(-.6, -.32, .6, .32, (_, _) => 0, (x, y) => const Color(0xFF7A5142))
          ..bloque(-.56, -.22, -.26, .22, 0, 1, const Color(0xFFC08A57));
      }
      l
        ..manto(-.2, -.22, fin, .22, (x, y) => 2 + fase + 1.2 * (1 - (y / .22) * (y / .22)) - (x > .2 ? 1 : 0), (x, y) => ((x + 1) * 8).floor() % 4 == 0 ? mezcla(manta, .25) : mezcla(manta, .06))
        ..izq(-.2, .22, ((fin + .2) * 8).round(), 0, 2 + fase, (s, q) => mezcla(manta, -.16))
        ..der(fin, .22, 4, 0, 1 + fase, (s, q) => mezcla(manta, -.36))
        ..pon(const ['.hhh.', 'hhhhs', 'hsksk', '.sss.'], l.ox - 7, l.oy - 7, {...t, 'k': mezcla(t['s']!, -.55)});
      if (!saco) l.caja(l.ox - 4, l.oy - 4, 2, 1, Colors.white);
      l.contorno();
      return l.imagen(espejo: espejo);
    }();

// ---------------------------------------------------------------- El muro

/// Un tramo: empalizada, troncos dobles o piedra. `alto` va de 0 (roto) a 2 (entero).
ui.Image _muro(bool aLoLargo, int nivel, int alto, bool nevado) => _otras['m$aLoLargo$nivel$alto$nevado'] ??= () {
      final l = Maqueta(26, 56, Maquetas.pieMuro.dx.toInt(), Maquetas.pieMuro.dy.toInt())..aColor = !nevado;
      void estaca(double d, double f, int h) {
        final x = aLoLargo ? d : f, y = aLoLargo ? f : d, u = l.ox + ((x - y) * 8).round(), v = l.oy + ((x + y) * 4).round(), claro = aLoLargo ? const Color(0xFFC98F58) : const Color(0xFF9A6840), oscuro = mezcla(claro, -.42);
        l
          ..caja(u, v - h, 4, h, mezcla(claro, -.2))
          ..caja(u, v - h, 1, h, claro)
          ..caja(u + 2, v - h, 1, h, oscuro)
          ..caja(u + 3, v - h, 1, h, tintaA)
          ..caja(u + 1, v - h - 2, 1, 2, nevado ? Colors.white : claro)
          ..caja(u, v - h - 1, 1, 1, alto == 0 ? tintaA : claro)
          ..caja(u + 1, v - h - 3, 1, 1, tintaA)
          ..caja(u, v - h - 2, 1, 1, tintaA)
          ..caja(u + 2, v - h - 2, 1, 1, tintaA)
          ..caja(u, v, 4, 1, tintaA);
        if (nevado && alto > 0) l.caja(u, v - h, 2, 1, Colors.white);
        for (var z = 5; alto > 0 && z < h - 1; z += 7) {
          l
            ..caja(u, v - z, 3, 1, nivel == 2 ? const Color(0xFFA9B1C2) : const Color(0xFFE8BE86))
            ..caja(u, v - z + 1, 3, 1, oscuro);
        }
      }

      final orden = aLoLargo ? const [-.5, 0.0] : const [0.5, 0.0];
      switch (nivel) {
        case 1:
          for (final (k, d) in orden.indexed) {
            estaca(d, 0, alto == 0 ? 3 + k : alto == 1 ? (k == 0 ? 9 : 14) : 18 - k);
          }
        case 2:
          for (final (k, d) in orden.indexed) {
            estaca(d, -.28, alto == 0 ? 3 : alto == 1 ? 12 : 26 - k * 2);
          }
          for (final (k, d) in orden.indexed) {
            estaca(d, .22, alto == 0 ? 4 : alto == 1 ? (k == 0 ? 8 : 15) : 21 + k);
          }
        default:
          const c = Color(0xFFA3ABBB);
          final m = sillares(c), h = alto == 0 ? 5 : alto == 1 ? 14 : 24;
          Color cara(int s, int t) => m(s + (aLoLargo ? 0 : 3), t)!;
          if (aLoLargo) {
            l
              ..manto(-.5, -.3, .5, .3, (x, _) => h - (alto < 2 ? _azar((x * 4).floor(), 1) * 4 : 0), (_, _) => nevado ? Colors.white : mezcla(c, .25))
              ..izq(-.5, .3, 8, 0, h, (s, t) => alto < 2 && t > h - 4 && _azar(s, t) > .5 ? null : cara(s, t));
            if (alto == 2) l..bloque(-.5, -.3, 0, .3, h, 6, c, tapa: nevado ? Colors.white : null)..izq(-.5, .3, 8, 0, 2, (s, t) => mezcla(c, -.35));
          } else {
            l
              ..manto(-.3, -.5, .3, .5, (_, y) => h - (alto < 2 ? _azar((y * 4).floor(), 2) * 4 : 0), (_, _) => nevado ? Colors.white : mezcla(c, .25))
              ..der(.3, .5, 8, 0, h, (s, t) => alto < 2 && t > h - 4 && _azar(s, t) > .5 ? null : mezcla(cara(s, t), -.28));
            if (alto == 2) l..bloque(-.3, 0, .3, .5, h, 6, c, tapa: nevado ? Colors.white : null)..der(.3, .5, 8, 0, 2, (s, t) => mezcla(c, -.5));
          }
          if (alto == 0) l..planta(const ['.gg.', 'gwgd', 'dgdd'], .3, .5)..planta(const ['gg', 'gd'], -.4, .6);
      }
      return l.imagen();
    }();

/// La pasarela por la que ronda la guardia, por dentro del muro. `lado`: 0 norte, 1 este, 2 sur, 3 oeste.
ui.Image _pasarela(int lado, int nivel) => _otras['pa$lado$nivel'] ??= () {
      final l = Maqueta(44, 44, 22, 28), piedra = nivel == 3, c = piedra ? const Color(0xFF8D94A6) : _troncoE;
      const d0 = .3, d1 = 1.65;
      final (x0, y0, x1, y1) = switch (lado) { 0 => (-.5, d0, .5, d1), 1 => (-d1, -.5, -d0, .5), 2 => (-.5, -d1, .5, -d0), _ => (d0, -.5, d1, .5) };
      if (piedra) {
        l.bloque(x0, y0, x1, y1, 0, altoPasarela, c, tapa: mezcla(c, .2));
      } else {
        l
          ..bloque(x1 - .16, y1 - .16, x1, y1, 0, altoPasarela - 2, _vigaE)
          ..bloque(x0, y0, x1, y1, altoPasarela - 2, 2, c, tapa: const Color(0xFFD9A36B))
          ..manto(x0, y0, x1, y1, (_, _) => altoPasarela.toDouble(), (x, y) => ((lado.isEven ? x : y) + 2) * 2 % 1 < .13 ? _troncoE : const Color(0xFFD9A36B));
      }
      return l.imagen();
    }();

/// A qué altura anda la guardia cuando hay pasarela.
const altoPasarela = 11;

/// Las esquinas del muro, cuando ya no es una empalizada.
ui.Image _esquina(int nivel, bool n) => _otras['es$nivel$n'] ??= () {
      final l = Maqueta(48, 90, 24, 72)..aColor = !n;
      if (nivel == 2) {
        l
          .._piso(.8, .8, 0, 30, troncos(_troncoE))
          ..hueco(true, -.8, .8, 5, 18, 3, 4, nieve_: n)
          ..hueco(false, .8, .8, 5, 18, 3, 4, nieve_: n)
          ..casa(a: .85, b: .85, h: 0, r: 11, z: 30, pared: tablas(_troncoE), techo: const Color(0xFF7A5142), nevada: n);
      } else {
        l
          ..cilindro(0, 0, .95, 0, 34, sillares(const Color(0xFFA3ABBB)))
          ..cilindro(0, 0, 1.08, 34, 4, (s, t) => const Color(0xFF8D94A6))
          ..remate(0, 0, 1.12, 38, 20, const Color(0xFF3E5FA0), nieve_: n)
          ..pon(const ['Mrrrr', 'Mrrr.', 'M....', 'M....'], l.ox, l.oy - 62);
        for (final de in const [-6, 3]) {
          l.caja(l.ox + de, l.oy + 5 - 26, 2, 6, tintaA);
        }
      }
      l.contorno();
      return l.imagen();
    }();

/// La puerta: dos postes con farol, y con los años, un arco de piedra.
ui.Image _puerta(bool aLoLargo, int nivel, bool n) => _otras['p$aLoLargo$nivel$n'] ??= () {
      final l = Maqueta(64, 84, 32, 66)..aColor = !n, alto = const [27, 34, 34][nivel - 1], g = nivel == 3 ? .42 : .17, d = 1.35, c = nivel == 3 ? const Color(0xFFA3ABBB) : const Color(0xFF9A6B42);
      void poste(double q) {
        final (x, y) = aLoLargo ? (q, 0.0) : (0.0, q);
        l.bloque(x - g, y - g, x + g, y + g, 0, alto, c, tapa: n ? Colors.white : null);
        if (nivel == 3) {
          final m = sillares(c);
          l
            ..izq(x - g, y + g, (g * 16).round(), 0, alto, m)
            ..der(x + g, y + g, (g * 16).round(), 0, alto, (s, t) => mezcla(m(s, t)!, -.28))
            ..bloque(x - g - .08, y - g - .08, x + g + .08, y + g + .08, alto, 4, mezcla(c, -.1), tapa: n ? Colors.white : null);
        }
      }

      poste(-d);
      final z = nivel == 3 ? 22 : alto - 5, h = nivel == 3 ? 10 : 4;
      if (aLoLargo) {
        if (nivel == 3) l.manto(-d, -.3, d, .3, (_, _) => (z + h).toDouble(), (_, _) => n ? Colors.white : mezcla(c, .2));
        l.izq(-d, .1, (d * 16).round(), z, z + h, (s, t) => nivel == 3 ? sillares(c)(s, t) : t == h - 1 ? const Color(0xFFE8BE86) : _troncoE);
      } else {
        if (nivel == 3) l.manto(-.3, -d, .3, d, (_, _) => (z + h).toDouble(), (_, _) => n ? Colors.white : mezcla(c, .2));
        l.der(.1, d, (d * 16).round(), z, z + h, (s, t) => nivel == 3 ? mezcla(sillares(c)(s, t)!, -.28) : t == h - 1 ? const Color(0xFFC08A57) : const Color(0xFF8A5C3A));
      }
      poste(d);
      l
        ..pon(const ['.k.', 'yyy', 'ywy', 'yoy', '.k.'], l.ox - 1, l.oy - z)
        ..contorno();
      return l.imagen();
    }();

/// Lo que hay guardado, a la vista: cuanto más hay, más alto el montón. `n`, de 1 a 4.
ui.Image _pila(String que, int n) => _otras['pila$que$n'] ??= () {
      final l = Maqueta(44, 44, 20, 32), z = Random(n);
      switch (que) {
        case 'madera':
          for (var f = 0; f < n; f++) {
            for (var k = 0; k < 5 - f; k++) {
              final y = -.7 + f * .14 + k * .29;
              l
                ..bloque(-.55, y, .55, y + .27, f * 3, 3, k.isEven ? const Color(0xFF94623F) : const Color(0xFFA9703F))
                ..der(.55, y + .27, 2, f * 3, f * 3 + 3, (s, t) => t == 1 ? const Color(0xFFF0C98A) : const Color(0xFFC08A57));
            }
          }
        case 'piedra':
          for (var k = 0; k < n * 4; k++) {
            final f = k ~/ 6, a = -.55 + k % 3 * .36 + f * .1 + z.nextDouble() * .06, b = -.45 + k % 6 ~/ 3 * .4 + f * .08;
            l.bloque(a, b, a + .33, b + .36, f * 4, 4, Color.lerp(const Color(0xFF868EA2), const Color(0xFFB4BBC9), z.nextDouble())!);
          }
        default:
          for (var k = 0; k < n + 1; k++) {
            final f = k ~/ 3, a = -.55 + k % 3 * .4 + f * .2, b = -.2 + (k % 3 == 1 ? .28 : 0);
            l.bloque(a, b, a + .4, b + .4, f * 6, 5, const Color(0xFFC08A57), tapa: const [Color(0xFFC62F3B), Color(0xFF8FC0DE), Color(0xFFE0A63E)][k % 3]);
          }
      }
      l.contorno();
      return l.imagen();
    }();
