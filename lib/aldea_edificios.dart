part of 'aldea_maqueta.dart';

/// Los edificios de Empalizada, por dentro y por fuera, con sus tres niveles.
///
/// Desde tan arriba, un edificio es su tejado. Por eso cada uno tiene el suyo: color, forma y un signo. Las casas, rojizas;
/// lo demás, un color que no se repite. El nivel se ve en el tamaño, en las alas y en lo que asoma.
/// Un edificio nuevo es un caso en `_levanta` y otro en `_interior`; su altura, una línea en `_altos`.

/// Lo que mide cada uno, por nivel, en píxeles de pared. Lo usan el andamio y la sombra.
const _altos = <Edificio, List<double>>{
  Edificio.tienda: [28], Edificio.cabana: [30, 42, 56], Edificio.almacen: [29, 38, 48], Edificio.taller: [30, 38, 46], Edificio.enfermeria: [30, 42, 54], //
  Edificio.escuela: [34, 48, 66], Edificio.torre: [58, 68, 76], Edificio.huerto: [20, 26, 30], Edificio.calabozo: [26], Edificio.hoguera: [4],
};
double altoDe(Edificio e, int nivel) => _altos[e]![(nivel - 1).clamp(0, _altos[e]!.length - 1)];

/// Las chimeneas de cada casa: dónde, hasta qué altura y desde qué nivel. De ahí sale también el humo.
const _chimeneas = <Edificio, List<(double, double, int, int)>>{
  Edificio.cabana: [(.85, -.7, 12, 1), (-.95, -.5, 14, 3)],
  Edificio.taller: [(-.85, -.75, 14, 1), (-.2, -.85, 20, 2), (.45, -.75, 26, 3)],
};

/// Por dónde sale el humo, contado desde el centro. Nada, si no tiene chimenea.
Offset? humoDe(Edificio e, int nivel) {
  final l = _chimeneas[e];
  if (l == null) return null;
  final (x, y, z, _) = l.lastWhere((c) => c.$4 <= nivel);
  return iso(Punto(x, y), (altoDe(e, nivel) + z) * alza);
}

const _troncoE = Color(0xFFB57A45), _piedraE = Color(0xFF98A0B0), _calE = Color(0xFFF3ECDC), _oroE = Color(0xFFFFD27A), _vigaE = Color(0xFF6B4632);
const _tejas = [Color(0xFFC8423F), Color(0xFFD9713A), Color(0xFFB5533C), Color(0xFFA8455A)];

/// Lo que se lee en cada tejado.
const _signos = <Edificio, List<String>>{
  Edificio.enfermeria: ['kkkkkkkkkkk', 'kwwwrrrwwwk', 'kwwwrrrwwwk', 'kwwwrrrwwwk', 'krrrrrrrrrk', 'krrrrrrrrrk', 'krrrrrrrrrk', 'kwwwrrrwwwk', 'kwwwrrrwwwk', 'kwwwrrrwwwk', 'kkkkkkkkkkk'],
  Edificio.escuela: ['kkkkkk.kkkkkk', 'kwwwwwkwwwwwk', 'kwddddkddddwk', 'kwwwwwkwwwwwk', 'kwddddkddddwk', 'kwwwwwkwwwwwk', 'kwdddwkwdddwk', 'kwwwwwkwwwwwk', 'kkkkkk.kkkkkk'],
  Edificio.taller: ['...kkkkk...', '.kkkyyykkk.', '.kyyyyyyyk.', 'kkyykkkyykk', 'kyyyk.kyyyk', 'kyyyk.kyyyk', 'kkyykkkyykk', '.kyyyyyyyk.', '.kkkyyykkk.', '...kkkkk...'],
  Edificio.almacen: ['kkkkkkkkkkk', 'kllllllllLk', 'klMlllllMlk', 'kllMlllMllk', 'klllMlMlllk', 'kllllMllllk', 'klllMlMlllk', 'kllMlllMllk', 'klMlllllMlk', 'kllllllllLk', 'kkkkkkkkkkk'],
};

extension _Obra on Maqueta {
  /// Un cilindro con su tapa: silos, torreones, chimeneas gordas.
  void cilindro(double cx, double cy, double r, int z, int h, Textura t) {
    final a = (r * casilla).round(), n = max(1, (h * alza).round());
    for (var i = -a; i < a; i++) {
      final k = (i + .5) / a, v = oy + ((cy + sqrt(1 - k * k) * r) * casilla - z * alza).round();
      for (var q = 0; q < n; q++) {
        final alto = ((q + .5) / n * h).floor();
        if (z + alto >= tope) break;
        if (t((i + a) ~/ 2, alto) case final c?) punto(ox + (cx * casilla).round() + i, v - 1 - q, mezcla(c, k > .4 ? .1 : k < -.5 ? -.4 : -.15));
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
      final d = sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)) / r, g = atan2(y - cy, x - cx), luz = cos(g + .8);
      if (d > 1) return null;
      if (dibujo?.call(d, g) case final k?) return luz < -.4 ? mezcla(k, -.2) : k;
      if (nieve_ && d < .36 + _azar((g * 4).floor(), 5) * .22) return luz > -.2 ? Colors.white : nieve2;
      final base = (g * 6 / pi).floor().isEven ? mezcla(c, .1) : c;
      return luz > .35 ? mezcla(base, .16) : luz < -.35 ? mezcla(base, -.3) : base;
    });
  }

  /// Un tejado plano, con su pretil.
  void azotea(double x0, double y0, double x1, double y1, int z, Color suelo, Color canto, bool nevado) => manto(x0, y0, x1, y1, (_, _) => z.toDouble(), (x, y) {
        if (x < x0 + .16 || y < y0 + .16 || x > x1 - .16 || y > y1 - .16) return x > x1 - .16 || y < y0 + .16 ? mezcla(canto, .25) : canto;
        final m = _mancha(x * 1.7 + 4, y * 1.7);
        return nevado && m > .4 ? (m > .5 ? Colors.white : nieve2) : suelo;
      });

  /// Una buhardilla con luz, en la falda del tejado que mira al sur o a un lado.
  void buhardilla(double x, double y, int z, Color techo, bool nevado) => this
    ..casa(a: .3, b: .32, h: 7, r: 6, cx: x, cy: y, z: z, muro: (s, t) => t < 7 && s > 0 && s < 4 ? _oroE : _vigaE, techo: techo, nevada: nevado);

  void chimeneas(Edificio e, int nivel, bool nevado, [Color c = _piedraE]) {
    for (final (x, y, z, desde) in _chimeneas[e]!) {
      if (desde > nivel) continue;
      final h = (altoDe(e, nivel) + z).round();
      this
        ..bloque(x - .2, y - .2, x + .2, y + .2, h - 24, 24, c)
        ..manto(x - .09, y - .09, x + .09, y + .09, (_, _) => h.toDouble(), (_, _) => tintaA);
    }
  }
}

Textura troncos(Color c) => (s, t) => t % 6 < 2 ? mezcla(c, -.36) : (s * 7 + t ~/ 4 * 5) % 23 == 0 ? mezcla(c, -.2) : c;
Textura sillares(Color c) => (s, t) => (s + t ~/ 5 % 2 * 2) % 4 == 0 ? mezcla(c, -.3) : _azar(s ~/ 4, t ~/ 5) > .8 ? mezcla(c, .14) : c;
Textura encalada(Color c) => (s, t) => t < 3 ? mezcla(c, -.22) : c;
Textura tablas(Color c) => (s, t) => s % 3 == 0 ? mezcla(c, -.25) : c;

/// Vigas cruzadas sobre cal: la fachada de una casa buena.
Textura entramado(Color c) => (s, t) => s % 5 == 0 ? const Color(0xFF7A5038) : c;
Textura ladrillo(Color c) => (s, t) => (s + t ~/ 3 % 2 * 3) % 6 == 0 ? mezcla(c, -.28) : _azar(s ~/ 6, t ~/ 3) > .75 ? mezcla(c, .14) : c;

class _Alzado {
  const _Alzado(this.i, this.luces, this.chica);
  final ui.Image i, luces, chica;
}

final _alzados = <String, _Alzado>{};
_Alzado _alzado(Edificio e, int nivel, int parte, bool nevado, int tono) => _alzados['${e.name}$nivel$parte$nevado${e == Edificio.cabana ? tono % 4 : 0}'] ??= () {
      final l = Maqueta(84, 92, Maquetas.pie.dx.toInt(), Maquetas.pie.dy.toInt())..aColor = true, alto = altoDe(e, nivel);
      if (parte < 4) {
        // El solar, y las paredes que se lleven levantadas, sin techo todavía.
        final h = (alto * .55 * parte / 3).round();
        l.manto(-1.5, -1.45, 1.5, 1.45, (_, _) => 0, (x, y) => (x * 3).floor().isEven ? const Color(0xFFC9A074) : const Color(0xFFB98A5E));
        if (h > 0) {
          l
            ..bloque(-1.4, -1.4, 1.4, -1.22, 0, h, _troncoE)
            ..bloque(-1.4, -1.4, -1.22, 1.35, 0, h, _troncoE)
            ..bloque(1.22, -1.4, 1.4, 1.35, 0, h, _troncoE)
            ..bloque(-1.4, 1.17, -.3, 1.35, 0, h, _troncoE)
            ..bloque(.4, 1.17, 1.4, 1.35, 0, h, _troncoE);
        }
      } else {
        _levanta(l, e, nivel, nevado, _tejas[tono % 4]);
      }
      l.contorno();
      final q = Lienzo(l.w, l.h);
      for (final (x, y, c) in l.luces) {
        if (l.color(x, y) == c) q.punto(x, y, c);
      }
      return _Alzado(l.imagen(), q.imagen(), l.chica());
    }();

void _levanta(Maqueta l, Edificio e, int nivel, bool n, Color teja) {
  final barril = Dibujos.filas('barril'), saco = Dibujos.filas('saco'), mata = Dibujos.filas('mata');
  void signo(double x, double y, double z) => l.signo(_signos[e]!, x, y, z);
  // Las ventanas del sur, una fila por planta.
  void ventanas(double a, double b, List<int> z) {
    for (final h in z) {
      for (final de in const [2, 6, 14, 18]) {
        l.hueco(-a, b, de, h, 2, 6);
      }
    }
  }

  switch (e) {
    case Edificio.tienda:
      // Una lona redonda, con su cenefa, los palos asomando y la puerta abierta al sur.
      l
        ..remate(0, 0, 1.3, 0, 30, const Color(0xFFF0DFBA), nieve_: false, dibujo: (d, g) {
          if (d > .5 && (g - pi / 2).abs() < .26) return d > .8 ? const Color(0xFFE8823A) : const Color(0xFF3A2430);
          if (d > .88) return const Color(0xFFB98A5E);
          if (d > .56 && d < .76) return (g * 6 / pi).floor().isEven ? const Color(0xFFC8503C) : const Color(0xFFE0A63E);
          return n && d < .3 ? Colors.white : (g * 4 / pi) % 1 < .1 ? const Color(0xFFD0B98E) : null;
        })
        ..signo(const ['m.m.m', '.mmm.', 'mmkmm', '.mmm.', 'm.m.m'], 0, 0, 30);
    case Edificio.cabana:
      final h = const [16, 27, 40][nivel - 1], muro = nivel == 1 ? troncos(_troncoE) : nivel == 2 ? entramado(_calE) : sillares(_piedraE);
      if (nivel > 1) {
        // Un ala que sale hacia el este, con su propio caballete.
        l
          ..pared(.4, .75, 9, 0, h - 6, muro)
          ..hueco(.4, .75, 5, 5, 2, 6)
          ..tejado(.2, -.6, 1.62, .85, h - 6, 11, teja, nevado: false, acostado: true);
      }
      if (nivel == 3) {
        l
          ..pared(-1.55, .75, 9, 0, h - 6, muro)
          ..tejado(-1.62, -.6, -.2, .85, h - 6, 11, teja, nevado: false, acostado: true);
      }
      final a = nivel == 1 ? 1.25 : .95;
      l
        ..casa(a: a, b: nivel == 1 ? 1.1 : 1.35, h: h, r: 14, muro: muro, techo: teja, nevada: n)
        ..puerta_(-a, nivel == 1 ? 1.1 : 1.35, (a * 8).round() - 2, 4, 14, const [Color(0xFF8E2B34), Color(0xFF2F6B4A), Color(0xFF2F4F8A)][nivel - 1]);
      for (var z = 5; z < h; z += 13) {
        for (final de in nivel == 1 ? const [2, 15] : const [1, 12]) {
          l.hueco(-a, nivel == 1 ? 1.1 : 1.35, de, z, 2, 6);
        }
      }
      if (nivel == 3) l.buhardilla(.42, .5, h + 4, teja, n);
      l.chimeneas(e, nivel, n);
    case Edificio.almacen:
      // Un granero ancho y pardo, con la caja pintada en el tejado y el género en la puerta.
      const pardo = Color(0xFF8A6A4A);
      final a = nivel == 3 ? 1.0 : 1.45, cx = nivel == 3 ? -.45 : 0.0, h = const [16, 24, 30][nivel - 1];
      l
        ..casa(a: a, b: nivel == 1 ? 1.1 : 1.35, h: h, r: 12, cx: cx, muro: tablas(const Color(0xFFC04E3C)), techo: pardo, nevada: false)
        ..puerta_(cx - a, nivel == 1 ? 1.1 : 1.35, (a * 8).round() - 3, 6, 15, const Color(0xFFF3ECDC));
      if (n) {
        l.manto(cx - a - .1, nivel == 1 ? -1.2 : -1.45, cx + a + .1, nivel == 1 ? -.55 : -.7, (x, y) => h + 12 * (1 - (x - cx).abs() / (a + .1)) + 1.5, (x, y) => _mancha(x * 2.4, y * 2.4) > .38 ? Colors.white : null);
      }
      if (nivel == 3) {
        l
          ..cilindro(1.02, .5, .56, 0, 40, (s, t) => ladrillo(const Color(0xFFC9C4BC))(s, t))
          ..remate(1.02, .5, .62, 40, 12, const Color(0xFF7D8A9C), nieve_: n)
          ..cilindro(1.02, -.75, .56, 0, 34, (s, t) => ladrillo(const Color(0xFFC9C4BC))(s, t))
          ..remate(1.02, -.75, .62, 34, 12, const Color(0xFF7D8A9C), nieve_: n);
      }
      signo(cx, .15, h + 8);
      l
        ..planta(barril, -1.5, 1.6)
        ..planta(saco, 1.2, 1.7)
        ..planta(barril, .7, 1.75);
    case Edificio.taller:
      // Pizarra, chimeneas y un engranaje. El último, en dientes de sierra con claraboyas.
      const pizarra_ = Color(0xFF55607A);
      final h = const [16, 24, 32][nivel - 1], b = nivel == 1 ? 1.15 : 1.35;
      l.pared(-1.4, b, 22, 0, h, nivel == 3 ? ladrillo(const Color(0xFFB8604A)) : sillares(_piedraE));
      if (nivel < 3) {
        l.tejado(-1.5, -b - .1, 1.5, b + .1, h, 13, pizarra_, nevado: n, acostado: true);
      } else {
        for (final y in const [-1.4, -.45, .5]) {
          l
            ..manto(-1.45, y, 1.45, y + .95, (_, v) => h + 12 * (1 - (v - y) / .95), (x, v) => n && v - y < .5 && _mancha(x * 2, v * 2) > .42 ? Colors.white : mezcla(pizarra_, .1))
            ..manto(-1.35, y + .72, 1.35, y + .92, (_, _) => h + 2, (x, _) => (x * 4) % 1 < .16 ? _vigaE : _oroE);
        }
      }
      // La boca de la fragua, siempre encendida.
      l
        ..pared(-1.4, b, 6, 0, 13, (s, t) => s == 0 || s == 5 ? tintaA : t < 7 ? _oroE : brasa, de: 8, brillo: true)
        ..hueco(-1.4, b, 3, 5, 2, 6)
        ..hueco(-1.4, b, 17, 5, 2, 6);
      if (nivel > 1) ventanas(1.4, b, const [18]);
      l.chimeneas(e, nivel, n, const Color(0xFFB8604A));
      if (nivel < 3) signo(.55, .25, h + 6);
      l
        ..planta(Dibujos.filas('yunque'), .95, 1.75)
        ..planta(const ['g..', 'dgM', 'g.M', '..M', '..M'], -1.1, 1.75);
    case Edificio.enfermeria:
      // Blanca y con la cruz: tiene que encontrarse a la primera.
      const agua = Color(0xFF2F9C94);
      final h = const [18, 30, 42][nivel - 1];
      if (nivel == 1) {
        l
          ..pared(-1.35, 1.15, 22, 0, h, encalada(_calE))
          ..tejado(-1.45, -1.25, 1.45, 1.25, h, 10, agua, nevado: n, acostado: true);
      } else {
        l
          ..pared(-1.45, 1.35, 23, 0, h, encalada(_calE))
          ..azotea(-1.45, -1.4, 1.45, 1.35, h, const Color(0xFFDCE6E4), agua, n);
        if (nivel == 3) {
          l
            ..bloque(-1.15, -1.1, -.5, -.6, h, 12, _calE, tapa: agua)
            ..bloque(.5, -1.1, 1.15, -.6, h, 12, _calE, tapa: agua);
        }
      }
      ventanas(nivel == 1 ? 1.35 : 1.45, nivel == 1 ? 1.15 : 1.35, [for (var z = 5; z < h - 6; z += 12) z]);
      l.puerta_(-1.35, nivel == 1 ? 1.15 : 1.35, 9, 4, 13, agua);
      signo(0, .1, h + (nivel == 1 ? 8 : 0));
    case Edificio.escuela:
      // Azul, con un libro abierto. Le crece un campanario, y luego una cúpula para mirar las estrellas.
      const azul = Color(0xFF3E6FB4);
      final h = const [17, 28, 34][nivel - 1], b = nivel == 1 ? 1.1 : 1.3;
      l
        ..pared(-1.4, b, 22, 0, h, encalada(const Color(0xFFF0B95C)))
        ..tejado(-1.5, -b - .1, 1.5, b + .1, h, 12, azul, nevado: n, acostado: true);
      ventanas(1.4, b, [for (var z = 5; z < h - 6; z += 12) z]);
      l.puerta_(-1.4, b, 9, 4, 14, const Color(0xFF2A4A86));
      if (nivel < 3) {
        l
          ..bloque(-1.25, -.95, -.45, -.15, h, 17, _calE)
          ..remate(-.85, -.55, .52, h + 17, 9, azul, nieve_: n);
      } else {
        l
          ..cilindro(-.7, -.5, .72, h, 20, encalada(_calE))
          ..remate(-.7, -.5, .78, h + 20, 12, const Color(0xFF8FA9D8), nieve_: false, forma: (d) => sqrt(1 - (1 - d) * (1 - d)), dibujo: (d, g) => (g + .7).abs() < .3 && d > .2 ? tintaA : n && d > .55 && g > 1 ? Colors.white : null)
          ..signo(const ['...yY', '..yY.', '.yY..'], -.25, -.95, h + 30);
      }
      signo(.55, .2, h + 6);
    case Edificio.torre:
      // Se ve desde lejos: una plataforma en alto, más clara que todo, y su bandera.
      final h = const [40, 48, 54][nivel - 1];
      if (nivel == 3) {
        l
          ..cilindro(0, 0, 1.0, 0, h, sillares(_piedraE))
          ..cilindro(0, 0, 1.15, h, 8, sillares(const Color(0xFFB4BBC9)))
          ..manto(-.9, -.9, .9, .9, (_, _) => h + 8, (x, y) => x * x + y * y < .78 ? const Color(0xFF7E879B) : null);
        for (var k = 0; k < 8; k++) {
          final g = k * pi / 4 + .4;
          l.bloque(cos(g) * 1.02 - .13, sin(g) * 1.02 - .13, cos(g) * 1.02 + .13, sin(g) * 1.02 + .13, h + 8, 6, _piedraE, tapa: n ? Colors.white : null);
        }
        l.hueco(-.2, .98, 0, 18, 3, 8);
      } else {
        final a = nivel == 1 ? .7 : .85;
        l
          ..pared(-a, a, (a * 16).round(), 0, h, nivel == 1 ? (s, t) => s < 2 || s > 9 || (s * 3 - t).abs() < 3 ? const Color(0xFF9A6B42) : tintaA : tablas(_troncoE))
          ..manto(-1.05, -1.05, 1.05, 1.05, (_, _) => h.toDouble(), (x, y) => (x * 4) % 1 < .2 ? _troncoE : const Color(0xFFD9A36B))
          ..pared(-1.05, 1.05, 17, h - 8, h, (s, t) => _vigaE);
        for (final (x0, y0, x1, y1) in const [(-1.05, -1.05, 1.05, -.93), (-1.05, -1.05, -.93, 1.05), (.93, -1.05, 1.05, 1.05), (-1.05, .93, 1.05, 1.05)]) {
          l.bloque(x0, y0, x1, y1, h, 7, const Color(0xFF9A6B42), tapa: n ? Colors.white : null);
        }
      }
      l
        ..remate(0, 0, nivel == 3 ? .62 : .72, h + 18, 9, const Color(0xFF3E5FA0), nieve_: n)
        ..planta(const ['Mrrrrrr', 'Mrrrrr.', 'Mrrrrrr', 'M......', 'M......'], .2, 0, h + 27);
    case Edificio.huerto:
      // Cristal: se ve lo que crece dentro.
      const vidrio = Color(0xFFBFE6E4);
      final h = const [9, 14, 9][nivel - 1];
      Color cultivo(double x, double y) => ((y + 2) * 2.2) % 1 < .3 ? const Color(0xFF8A6A4C) : _azar((x * 6).floor(), (y * 9).floor()) > .86 ? const Color(0xFFE8823A) : (x * 8).floor().isEven ? const Color(0xFF58A05A) : const Color(0xFF7CC06A);
      if (nivel == 3) {
        l
          ..cilindro(0, 0, 1.4, 0, h, (s, t) => s % 4 == 0 ? Colors.white : vidrio)
          ..remate(0, 0, 1.42, h, 20, vidrio, nieve_: false, forma: (d) => sqrt(1 - (1 - d) * (1 - d)), dibujo: (d, g) => (g * 5 / pi) % 1 < .1 || (d * 4) % 1 < .1 || d > .95 ? Colors.white : cos(g + .8) > .75 && d > .5 && d < .8 ? const Color(0xFFE8F7F5) : cultivo(cos(g) * d, sin(g) * d));
      } else {
        final b = nivel == 1 ? 1.1 : 1.35;
        l
          ..pared(-1.4, b, 22, 0, h, (s, t) => s % 4 == 0 ? Colors.white : vidrio)
          ..manto(-1.45, -b, 1.45, b, (x, _) => h + 9 * (1 - x.abs() / 1.45), (x, y) {
            if (x.abs() < .06 || x.abs() > 1.38 || y < -b + .08 || y > b - .08 || (x.abs() * 2.2) % 1 < .12 || ((y + b) * 1.15) % 1 < .07) return Colors.white;
            return ((x * 16).floor() + (y * 16).floor()) % 13 < 2 && x > 0 ? const Color(0xFFE8F7F5) : cultivo(x, y);
          });
      }
      l
        ..planta(mata, -1.2, 1.75)
        ..planta(mata, 1.2, 1.75);
    case Edificio.calabozo:
      // Piedra, y un patio con rejas por el que se ve el cielo a cuadros.
      l
        ..pared(-1.25, 1.25, 20, 0, 22, sillares(const Color(0xFF7E879B)))
        ..azotea(-1.25, -1.25, 1.25, 1.25, 22, const Color(0xFF8D94A6), const Color(0xFF5F687C), n)
        ..manto(-.65, -.65, .65, .65, (_, _) => 22, (x, y) => x.abs() > .57 || y.abs() > .57 ? const Color(0xFF454A5C) : (x * 4).abs() % 1 < .28 || (y * 4).abs() % 1 < .28 ? const Color(0xFFC3C9D6) : tintaA)
        ..puerta_(-1.25, 1.25, 8, 4, 14, const Color(0xFF454A5C));
    case Edificio.hoguera:
      l.planta(Dibujos.filas('fuego0'), 0, .4);
  }
}

/// El andamio de una obra: un marco de palos alrededor, a la altura por la que va.
ui.Image _andamio(int h) => _otras['andamio$h'] ??= () {
      final l = Maqueta(84, 92, Maquetas.pie.dx.toInt(), Maquetas.pie.dy.toInt())..aColor = true;
      const palo = Color(0xFFD9A36B);
      for (final x in const [-1.68, -.06, 1.56]) {
        l
          ..bloque(x, 1.5, x + .12, 1.62, 0, h, palo)
          ..bloque(x, -1.6, x + .12, -1.48, 0, h, palo);
      }
      l
        ..bloque(-1.72, -1.6, -1.52, 1.6, h - 3, 3, palo)
        ..bloque(1.52, -1.6, 1.72, 1.6, h - 3, 3, palo)
        ..bloque(-1.72, 1.45, 1.72, 1.65, h - 3, 3, palo)
        ..planta(const ['.lll.', 'lMMMl', 'lllll', 'lMMMl'], 2.05, 1.7)
        ..contorno();
      return l.imagen();
    }();

final _otras = <String, ui.Image>{};

/// Por dentro, sin tejado: el plano de la casa, con sus muebles. Las camas caen justo donde duerme la gente.
ui.Image _interior(Edificio e, int nivel) => _otras['i${e.name}$nivel'] ??= () {
      final l = Maqueta(84, 92, Maquetas.pie.dx.toInt(), Maquetas.pie.dy.toInt())..aColor = true;
      const a = 1.5;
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
        // La lona, vista por dentro: la alfombra y el borde de la tela.
        l
          ..remate(0, 0, 1.35, 0, 0, const Color(0xFFC8503C), nieve_: false, dibujo: (d, g) => d > .9 ? muro : d > .78 ? const Color(0xFFD0B98E) : d > .7 ? const Color(0xFF8E4A38) : ((cos(g) + sin(g)) * d * 6).floor().isEven ? const Color(0xFFC8503C) : const Color(0xFFD98A5A))
          ..contorno();
        return l.imagen();
      }
      void caja(double x, double y, double p, double q, int h, Color c, [Color? tapa]) => l.bloque(x, y, x + p, y + q, 0, h, c, tapa: tapa);
      l
        ..manto(-a, -a, a, a, (_, _) => 0, (x, y) => ((y + 2) * 2.6) % 1 < .16 ? mezcla(suelo, -.18) : suelo)
        ..bloque(-a, -a, a, -a + .14, 0, 17, muro)
        ..bloque(-a, -a, -a + .14, a, 0, 14, muro)
        ..bloque(a - .14, -a, a, a, 0, 14, muro);
      const mad = _troncoE, tabla = Color(0xFFE2B27A), mantas = [Color(0xFFC8423F), Color(0xFF4E7FB5), Color(0xFFE0A63E), Color(0xFF5B9A66), Color(0xFF8A5C9A), Color(0xFFD98A5A)];
      void cama(Punto p, Color c) => l
        ..bloque(p.x - .52, p.y - .27, p.x + .52, p.y + .27, 0, 5, const Color(0xFF9A6B42), tapa: c)
        ..manto(p.x - .48, p.y - .2, p.x - .22, p.y + .2, (_, _) => 5, (_, _) => Colors.white);
      void alfombra(Color c) => l.manto(-.3, -.9, .3, 1.1, (_, _) => 0, (x, y) => x.abs() > .24 || y < -.82 || y > 1.02 ? _oroE : (y * 4).floor().isEven ? c : mezcla(c, .12));
      switch (e) {
        case Edificio.cabana:
          alfombra(nivel == 1 ? const Color(0xFF8E4A38) : const Color(0xFF3E5FA0));
          l
            ..bloque(-.3, -1.42, .3, -1.1, 0, 14, _piedraE)
            ..pared(-.2, -1.1, 3, 0, 9, (s, t) => t < 4 ? _oroE : brasa);
          for (final (k, p) in catres.indexed) {
            cama(p, mantas[k]);
          }
          caja(-1.2, .85, .55, .45, 6, mad, tabla);
          if (nivel > 1) l.planta(const ['.yr.', '.vv.', '.dd.'], -.9, 1.1, 6);
          caja(.6, .95, .7, .35, 8, const Color(0xFF7A5142));
        case Edificio.almacen:
          for (final (k, (x, y, h)) in const [(-1.3, -1.25, 14), (-.65, -1.25, 9), (-1.3, -.6, 9), (.15, -1.25, 11), (.8, -1.25, 7), (-1.3, .1, 11)].indexed) {
            caja(x, y, .55, .5, h, k.isEven ? const Color(0xFFC08A57) : const Color(0xFFA9703F), k.isEven ? _oroE : null);
          }
          l
            ..planta(Dibujos.filas('barril'), .8, .1)
            ..planta(Dibujos.filas('barril'), 1.1, .6)
            ..planta(Dibujos.filas('saco'), -.4, .6)
            ..planta(Dibujos.filas('saco'), 0, .95)
            ..planta(Dibujos.filas('pescado'), .5, 1.1);
        case Edificio.taller:
          caja(-1.3, -1.3, .9, .6, 14, const Color(0xFFB8604A), tintaA);
          l.pared(-1.2, -.7, 5, 0, 10, (s, t) => t < 5 ? _oroE : brasa);
          caja(.2, -1.3, 1.1, .45, 7, mad, tabla);
          l
            ..planta(const ['.gg.yy.', 'gddgYYy'], .8, -1.0, 7)
            ..planta(Dibujos.filas('yunque'), -.1, .3);
          caja(-1.3, .3, .45, .9, 7, mad, tabla);
          if (nivel > 1) l.signo(_signos[Edificio.taller]!, .85, .35, 0);
        case Edificio.enfermeria:
          for (final p in catres.take(3 + nivel)) {
            cama(p, const Color(0xFF8FC9C3));
          }
          caja(-.25, -1.35, .5, .35, 9, Colors.white);
          l.signo(const ['.r.', 'rrr', '.r.'], 0, -1.18, 9);
        case Edificio.escuela:
          l.pared(-.95, -1.36, 15, 2, 17, (s, t) => s == 0 || s == 14 ? mad : (s * 3 + t) % 11 == 0 ? Colors.white : const Color(0xFF2F5B4A));
          for (final (x, y) in const [(-1.0, -.3), (0.0, -.3), (-1.0, .6), (0.0, .6)]) {
            caja(x, y, .65, .32, 5, mad, tabla);
          }
          caja(1.0, -1.3, .34, 1.8, 11, const Color(0xFF7A5142));
          for (var k = 0; k < 9; k++) {
            l.manto(1.04, -1.2 + k * .18, 1.28, -1.07 + k * .18, (_, _) => 11, (_, _) => mantas[k % 6]);
          }
        case Edificio.huerto:
          for (var y = -1.2; y < 1; y += .75) {
            caja(-1.25, y, 2.4, .42, 3, _vigaE, const Color(0xFF4A3024));
            for (var x = -1.05; x < 1.1; x += .5) {
              l.planta(Dibujos.filas('mata').sublist(0, 3), x, y + .3, 3);
            }
          }
        case Edificio.calabozo:
          cama(catres[0], humo);
          for (var x = -.2; x < 1.3; x += .25) {
            l.bloque(x, -.35, x + .07, -.28, 0, 16, const Color(0xFFA9B1C2));
          }
        default:
      }
      // El muro de delante, con el hueco de la puerta.
      l
        ..bloque(-a, a - .14, -.35, a, 0, 8, muro)
        ..bloque(.35, a - .14, a, a, 0, 8, muro)
        ..contorno();
      return l.imagen();
    }();

/// Tú, dormido o sin sentido, tapado hasta el cuello. `fase` es la respiración: 0 o 1.
ui.Image _tuSaco(int color, int fase) => _otras['yo$color$fase'] ??= () {
      final l = Maqueta(28, 24, 14, 13)..aColor = true, k = abrigos[color % abrigos.length];
      l
        ..manto(-.6, -.26, .6, .26, (_, _) => 0, (x, y) => const Color(0xFF7A5142))
        ..manto(-.2, -.2, .46 + fase / 32, .2, (x, y) => 0, (x, y) => y > .1 ? mezcla(k, -.2) : k)
        ..pon(const ['.ccc.', 'ccccs', 'csksk', '.sss.'], l.ox - 8, l.oy - 3, {'c': k, 's': const Color(0xFFDDAE86), 'k': const Color(0xFF7C5239)})
        ..contorno();
      return l.imagen();
    }();

/// Alguien que duerme. Con saco, al raso.
ui.Image _durmiente(Persona p, int fase, bool saco, bool espejo) => _otras['d${p.id % 84}${p.oficio?.index}${p.enferma || p.mordida >= 0}${p.menor}${p.mayor}$fase$saco$espejo'] ??= () {
      final l = Maqueta(28, 24, 14, 13)..aColor = true, t = Gente.tonos(p), k = p.id * 5 % 6, fin = (p.menor ? .26 : .46) + fase / 32;
      final manta = saco ? const [Color(0xFF6C7A3A), Color(0xFF8A5A3A), Color(0xFF4E6A8A)][p.id % 3] : const [Color(0xFFC8423F), Color(0xFF4E7FB5), Color(0xFFE0A63E), Color(0xFF5B9A66), Color(0xFF8A5C9A), Color(0xFFD98A5A)][k];
      if (saco) l.manto(-.6, -.26, .6, .26, (_, _) => 0, (x, y) => const Color(0xFF7A5142));
      l
        ..manto(-.2, -.2, fin, .2, (x, y) => 0, (x, y) => y > .1 ? mezcla(manta, -.2) : ((x + 1) * 8).floor() % 4 == 0 ? mezcla(manta, .25) : mezcla(manta, .06))
        ..pon(const ['.hhh.', 'hhhhs', 'hsksk', '.sss.'], l.ox - 8, l.oy - 3, {...t, 'k': mezcla(t['s']!, -.55)})
        ..contorno();
      return l.imagen(espejo: espejo);
    }();

// ---------------------------------------------------------------- El muro

/// Un tramo de una casilla: empalizada, troncos dobles o piedra. `alto` va de 0 (roto) a 2 (entero).
ui.Image _muro(bool aLoLargo, int nivel, int alto, bool nevado) => _otras['m$aLoLargo$nivel$alto$nevado'] ??= () {
      final l = Maqueta(24, 32, Maquetas.pieMuro.dx.toInt(), Maquetas.pieMuro.dy.toInt())..aColor = true;
      const claro = Color(0xFFC98F58), piedra = Color(0xFFA3ABBB);
      // Un trozo: `d` a lo largo del muro y `f` a través, desde el centro.
      void trozo(double d0, double d1, double f0, double f1, int h, Color c, [Color? tapa]) => aLoLargo ? l.bloque(d0, f0, d1, f1, 0, h, c, tapa: tapa) : l.bloque(f0, d0, f1, d1, 0, h, c, tapa: tapa);
      if (nivel == 3) {
        final h = alto == 0 ? 4 : alto == 1 ? 14 : 24;
        for (final (k, d) in const [-.5, 0.0].indexed) {
          final z = alto == 1 ? h - k * 5 : h + (alto == 2 && k == 0 ? 7 : 0);
          trozo(d, d + .5, -.32, .32, z, piedra, nevado ? Colors.white : null);
          if (alto == 2) trozo(d, d + .5, -.12, .12, z, piedra, k == 0 ? piedra : mezcla(piedra, -.25));
        }
      } else {
        // Troncos de punta: desde arriba, una fila de puntas con su sombra entre una y otra.
        for (var k = 0; k < 4; k++) {
          final d = -.5 + k * .25, h = alto == 0 ? 2 + k % 2 * 3 : alto == 1 ? 7 + k % 3 * 4 : (nivel == 2 ? 26 : 18) - k % 2 * 2;
          trozo(d, d + .25, nivel == 2 ? -.3 : -.16, .16, h, claro, tintaA);
          trozo(d + .03, d + .2, nivel == 2 ? -.24 : -.1, .1, h, claro, alto == 0 ? mezcla(claro, -.3) : nevado ? Colors.white : mezcla(claro, .25));
        }
      }
      l.contorno();
      return l.imagen();
    }();

/// La pasarela por la que ronda la guardia, por dentro del muro. `lado`: 0 norte, 1 este, 2 sur, 3 oeste.
ui.Image _pasarela(int lado, int nivel) => _otras['pa$lado$nivel'] ??= () {
      final l = Maqueta(44, 44, 22, 22)..aColor = true, c = nivel == 3 ? const Color(0xFF8D94A6) : _troncoE;
      const d0 = .32, d1 = 1.15;
      final (x0, y0, x1, y1) = switch (lado) { 0 => (-.5, d0, .5, d1), 1 => (-d1, -.5, -d0, .5), 2 => (-.5, -d1, .5, -d0), _ => (d0, -.5, d1, .5) };
      l
        ..bloque(x0, y0, x1, y1, 0, altoPasarela, c)
        ..manto(x0, y0, x1, y1, (_, _) => altoPasarela.toDouble(), (x, y) => ((lado.isEven ? x : y) + 2) * 2 % 1 < .13 ? c : mezcla(c, .3));
      return l.imagen();
    }();

/// A qué altura anda la guardia cuando hay pasarela, en píxeles de pared.
const altoPasarela = 11;

/// Las esquinas del muro, cuando ya no es una empalizada.
ui.Image _esquina(int nivel, bool n) => _otras['es$nivel$n'] ??= () {
      final l = Maqueta(48, 72, 24, 44)..aColor = true;
      if (nivel == 2) {
        l
          ..pared(-.8, .8, 13, 0, 30, troncos(_troncoE))
          ..hueco(-.8, .8, 5, 14, 3, 8)
          ..remate(0, 0, 1.0, 30, 12, const Color(0xFF7A5142), nieve_: n, forma: (d) => d);
      } else {
        l
          ..cilindro(0, 0, .95, 0, 38, sillares(const Color(0xFFA3ABBB)))
          ..remate(0, 0, 1.08, 38, 20, const Color(0xFF3E5FA0), nieve_: n)
          ..planta(const ['Mrrrr', 'Mrrr.', 'M....', 'M....'], .1, 0, 56);
      }
      l.contorno();
      return l.imagen();
    }();

/// La puerta: dos postes con farol y una viga; con los años, de piedra.
ui.Image _puerta(bool aLoLargo, int nivel, bool n) => _otras['p$aLoLargo$nivel$n'] ??= () {
      final l = Maqueta(64, 68, 32, 36)..aColor = true, alto = const [27, 34, 34][nivel - 1], g = nivel == 3 ? .4 : .22, c = nivel == 3 ? const Color(0xFFA3ABBB) : const Color(0xFF9A6B42);
      const d = 1.35;
      void poste(double q) {
        final (x, y) = aLoLargo ? (q, 0.0) : (0.0, q);
        l
          ..bloque(x - g, y - g, x + g, y + g, 0, alto + 6, c, tapa: n ? Colors.white : mezcla(c, .25))
          ..manto(x - .1, y - .1, x + .1, y + .1, (_, _) => alto + 6, (_, _) => _oroE);
      }

      poste(-d);
      aLoLargo ? l.bloque(-d + g, -.12, d - g, .12, alto - 5, 5, c, tapa: const Color(0xFFE8BE86)) : l.bloque(-.12, -d + g, .12, d - g, alto - 5, 5, c, tapa: const Color(0xFFE8BE86));
      poste(d);
      l.contorno();
      return l.imagen();
    }();

/// Lo que hay guardado, a la vista: cuanto más hay, más grande el montón. `n`, de 1 a 4.
ui.Image _pila(String que, int n) => _otras['pila$que$n'] ??= () {
      final l = Maqueta(44, 44, 20, 32)..aColor = true, z = Random(n);
      switch (que) {
        case 'madera':
          for (var f = 0; f < n; f++) {
            for (var k = 0; k < 5 - f; k++) {
              final y = -.7 + f * .14 + k * .27;
              l
                ..bloque(-.6, y, .55, y + .25, f * 3, 3, k.isEven ? const Color(0xFF94623F) : const Color(0xFFA9703F))
                ..bloque(.45, y, .6, y + .25, f * 3, 3, const Color(0xFFF0C98A));
            }
          }
        case 'piedra':
          for (var k = 0; k < n * 4; k++) {
            final f = k ~/ 6, a = -.55 + k % 3 * .36 + f * .1 + z.nextDouble() * .06, b = -.45 + k % 6 ~/ 3 * .4 + f * .08;
            l.bloque(a, b, a + .33, b + .36, f * 5, 5, Color.lerp(const Color(0xFF868EA2), const Color(0xFFB4BBC9), z.nextDouble())!);
          }
        default:
          for (var k = 0; k < n + 1; k++) {
            final f = k ~/ 3, a = -.55 + k % 3 * .4 + f * .2, b = -.2 + (k % 3 == 1 ? .28 : 0);
            l.bloque(a, b, a + .4, b + .4, f * 6, 6, const Color(0xFFC08A57), tapa: const [Color(0xFFC62F3B), Color(0xFF8FC0DE), Color(0xFFE0A63E)][k % 3]);
          }
      }
      l.contorno();
      return l.imagen();
    }();
