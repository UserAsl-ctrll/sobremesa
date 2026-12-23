part of 'aldea_maqueta.dart';

/// Los sitios a los que se va: el suelo de cada uno y lo que hay encima.
///
/// Una pieza nueva es un caso en `_parajea`. Se dibuja desde el centro de su planta, con las mismas piezas que las casas.

typedef Pieza = ({ui.Image i, Offset pie, double alto});

const _hierroP = Color(0xFF6F737E), _cemento = Color(0xFFC9C4BC), _oxido = Color(0xFFA85B35), _aguaP = Color(0xFF45899E);

class Parajes {
  static final _piezas = <String, Pieza>{};
  static final _suelos = <String, ui.Image>{};
  static const pieSuelo = Offset(200, 8);

  /// Lo que hay en un rincón, por su nombre de `_parajes`.
  static Pieza de(String que, bool nevado) => _piezas['$que$nevado'] ??= () {
        final ya = switch (que) {
          'piso' => (Maquetas.ruina(0, nevado), Maquetas.pieRuina, 66.0),
          'hospital' => (Maquetas.ruina(1, nevado), Maquetas.pieRuina, 44.0),
          'casa' => (Maquetas.ruina(2, nevado), Maquetas.pieRuina, 14.0),
          'coche' => (Maquetas.ruina(3, nevado), Maquetas.pieRuina, 9.0),
          'ambulancia' => (Maquetas.ruina(4, nevado), Maquetas.pieRuina, 14.0),
          'casa0' => (Maquetas.edificio(Edificio.tienda, nevado: nevado), Maquetas.pie, 24.0),
          'casa1' => (Maquetas.edificio(Edificio.cabana, nevado: nevado, tono: 1), Maquetas.pie, 30.0),
          'casa2' => (Maquetas.edificio(Edificio.cabana, nivel: 2, nevado: nevado, tono: 2), Maquetas.pie, 45.0),
          'almacen' => (Maquetas.edificio(Edificio.almacen, nivel: 2, nevado: nevado), Maquetas.pie, 40.0),
          _ => null,
        };
        if (ya case (final i, final pie, final alto)) return (i: i, pie: pie, alto: alto);
        final l = Maqueta(120, 150, 60, 118), alto = _parajea(l, que, nevado);
        l.contorno();
        return (i: l.imagen(), pie: const Offset(60, 118), alto: alto);
      }();

  /// El suelo: una losa que flota, con sus caminos de la entrada a cada rincón. `clase` es el nombre del sitio, o 'aldea'.
  static ui.Image suelo(String clase, int semilla, List<Punto> hasta, bool verde) => _suelos['$clase$semilla$verde'] ??= () {
        const n = ladoSitio, canto = 30;
        final l = Maqueta(400, 236, pieSuelo.dx.toInt(), pieSuelo.dy.toInt()), s = semilla % 89 * 1.0;
        final base = verde ? const Color(0xFF8FBF6A) : nieve, claro = verde ? const Color(0xFFA6D07A) : Colors.white, sombra = verde ? const Color(0xFF6FA257) : const Color(0xFFCBD8E2);
        final asfalto = const {'barrio', 'hospital', 'biblioteca', 'cuartel'}.contains(clase), mar = clase == 'isla' || clase == 'faro';
        final via = asfalto ? const Color(0xFF8E94A3) : clase == 'aldea' ? const Color(0xFFD9BE98) : const Color(0xFFCDB592);
        double alCamino(double x, double y) {
          var m = 99.0;
          for (final p in hasta) {
            // Primero hacia el centro y luego a la puerta: los caminos se juntan, como los de verdad.
            for (final (a, b) in [(entrada, const Punto(12, 14)), (const Punto(12, 14), p)]) {
              final dx = b.x - a.x, dy = b.y - a.y, t = (((x - a.x) * dx + (y - a.y) * dy) / max(.01, dx * dx + dy * dy)).clamp(0.0, 1.0);
              m = min(m, Punto(x, y).a(Punto(a.x + dx * t + sin(t * 7) * .3, a.y + dy * t)));
            }
          }
          return m;
        }

        Color pinta(double x, double y, int u, int v) {
          final m = _mancha(x * .6 + s, y * .6), tr = (u + v).isEven, borde = [x, y, n - x, n - y].reduce(min) + (m - .5) * 2.4;
          if (mar && borde < 1.9 && Punto(x, y).a(entrada) > 4) {
            if (borde > 1.65) return Colors.white;
            if (borde > 1.35) return const Color(0xFFBFE0E8);
            // Placas de hielo a la deriva.
            if (clase == 'isla' && _mancha(x * 1.4 + 5, y * 1.4) > .62) return tr ? Colors.white : nieve2;
            return (u + (sin(v * .5) * 7).round()) % 23 < 5 && v % 5 == 0 ? const Color(0xFF8CC7D4) : _aguaP;
          }
          final c = alCamino(x, y) + (m - .5) * .5;
          if (c < .75) {
            if (asfalto && c < .08 && (u ~/ 6).isEven) return Colors.white;
            return _mancha(x * 1.7 + 4, y * 1.7) > .62 && !verde ? claro : _azar(u, v) > .96 ? mezcla(via, -.2) : via;
          }
          if (c < 1 && tr) return via;
          if (clase == 'granja' && x < 10.5 && y > 15.5 && x > 1.5 && y < 23 && borde > .8) return (y * 2).floor().isEven ? const Color(0xFFB08B68) : base;
          if (clase == 'faro' && m > .6) return m > .66 ? const Color(0xFF8D94A6) : const Color(0xFFA9B1C2);
          return _azar(u, v) > .992 ? sombra : m > .68 || m > .64 && tr ? claro : m < .13 || m < .17 && tr ? sombra : base;
        }

        for (var v = 0; v < n * 8; v++) {
          for (var u = -(n * 8).toInt(); u < n * 8; u++) {
            final p = desdeIso(Offset(u + .5, v + .5));
            if (p.x < 0 || p.y < 0 || p.x >= n || p.y >= n) continue;
            l.punto(l.ox + u, l.oy + v, pinta(p.x, p.y, u, v));
          }
        }
        // El canto de la losa: nieve que cuelga, tierra y roca a vetas, que se deshace por abajo.
        Color? pared(int q, int t, double luz) {
          final h = canto - t, d = canto * (.55 + .45 * _mancha(q / 13 + s, 3));
          if (h > d) return null;
          if (h < 4 + _mancha(q / 5, 8) * 5) return mezcla(claro, luz * .4);
          if (mar) return mezcla(h < 14 ? _aguaP : const Color(0xFF2F7487), luz);
          final veta = (h + (_mancha(q / 9, 4) * 5).floor()) % 7;
          return mezcla(h < 13 ? const Color(0xFF9A7350) : veta == 0 ? const Color(0xFF5F667A) : const Color(0xFF868EA2), luz + (veta == 3 ? .15 : 0));
        }

        final w = (n * 8).toInt();
        l
          ..izq(0, n, w, -canto, 0, (q, t) => pared(q, t, -.05))
          ..der(n, n, w, -canto, 0, (q, t) => pared(q + 300, t, -.3));
        final z = Random(semilla + 5);
        for (var k = 0; k < 90; k++) {
          final o = iso(Punto(1.5 + z.nextDouble() * (n - 3), 1.5 + z.nextDouble() * (n - 3)));
          l.pon(verde ? const ['.a.a', 'a.a.'] : const ['.aa.', 'a..a'], l.ox + o.dx.round(), l.oy + o.dy.round() - 3, {'a': verde ? const Color(0xFF4F8A4A) : const Color(0xFFA9BCCB)});
        }
        return l.imagen();
      }();
}

/// Pinta una pieza y dice cuánto mide de alto.
double _parajea(Maqueta l, String que, bool nevado) {
  final blanco = nevado ? Colors.white : null;
  Color? nieveSuelta(double x, double y, Color c) => nevado && _mancha(x * 1.8 + 3, y * 1.8) > .42 ? (_mancha(x * 1.8 + 3, y * 1.8) > .55 ? Colors.white : nieve2) : c;
  void matojo(double x, double y) => l.planta(const ['..vV..', '.vVvv.', 'vvVvVv', 'VvVVvV', '.VVVV.'], x, y);
  void rueda(double x, double y, [double z = 0]) => l.planta(const ['.kkk.', 'kkkkk', 'kkdkk', 'kkkkk', '.kkk.'], x, y, z);

  /// Un cartel pintado en la pared del sur.
  void rotulo(double x, double y, int de, int z, List<String> f, Color fondo, Color tinta) {
    final w = f.first.length;
    l.izq(x, y, w + 4, z, z + f.length + 4, (s, t) {
      final c = s - 2, r = f.length + 1 - t;
      return c >= 0 && c < w && r >= 0 && r < f.length && f[r][c] == '#' ? tinta : s == 0 || t == 0 || s == w + 3 || t == f.length + 3 ? mezcla(fondo, -.35) : fondo;
    }, de: de);
  }

  /// Un edificio de tejado plano, con su cornisa.
  void nave(double a, double b, int h, Textura t, Color techo) => l
    .._piso(a, b, 0, h, t, viga: false)
    ..manto(-a, -b, a, b, (_, _) => h.toDouble(), (x, y) => x < -a + .14 || y < -b + .14 || x > a - .16 || y > b - .16 ? mezcla(techo, .3) : nieveSuelta(x + a, y, techo));

  /// Un toldo a rayas sobre la fachada.
  void toldo(double x0, double x1, double y, int z, Color c) => l.manto(x0, y, x1, y + .55, (_, v) => z - (v - y) * 9, (x, v) => v > y + .48 ? mezcla(c, -.3) : ((x - x0) * 3.4).floor().isEven ? c : Colors.white);

  switch (que) {
    case 'tiendita':
      nave(1.35, 1.2, 21, ladrillo(const Color(0xFFB8604A)), const Color(0xFF9AA3A8));
      l
        ..hueco(true, -1.35, 1.2, 2, 4, 8, 8, rota: true)
        ..puerta_(-1.35, 1.2, 14, 6, 12);
      toldo(-1.35, 1.35, 1.2, 17, const Color(0xFFC8423F));
      rotulo(-1.35, 1.2, 3, 17, const ['###.#.#.###', '#.#.#.#.#..', '###.##..##.', '#...#.#.#..', '#...#.#.###'], const Color(0xFF2F5F6C), Colors.white);
      l.bloque(.75, 1.5, 1.2, 1.85, 0, 5, const Color(0xFF3E7F5F), tapa: blanco);
      matojo(-1.5, 1.6);
      return 28;
    case 'garaje':
      nave(1.35, 1.25, 17, (s, t) => t % 5 == 0 ? mezcla(_cemento, -.18) : _mancha(s / 3, t / 5) > .7 ? mezcla(_cemento, -.12) : _cemento, const Color(0xFF8D94A6));
      l
        // La persiana, a medio cerrar.
        ..izq(-1.35, 1.25, 15, 0, 13, (s, t) => s == 0 || s == 14 || t == 12 ? _hierroP : t < 5 ? tintaA : t % 2 == 0 ? const Color(0xFFD97F3A) : const Color(0xFFB8632A), de: 3)
        ..bloque(1.0, 1.35, 1.35, 1.7, 0, 7, _oxido, tapa: blanco);
      rueda(-1.1, 1.75);
      return 18;
    case 'caravana':
      const c = Color(0xFFF0E6CE);
      rueda(-.5, .75);
      rueda(.5, .75);
      l
        ..bloque(-1.25, -.55, 1.15, .6, 3, 13, c, tapa: blanco)
        ..izq(-1.25, .6, 19, 3, 16, (s, t) => t == 4 || t == 5 ? const Color(0xFF3E9A94) : s == 18 || t == 12 ? mezcla(c, -.15) : null)
        ..hueco(true, -1.25, .6, 2, 7, 4, 4, rota: true)
        ..izq(-1.25, .6, 5, 3, 13, (s, t) => s == 0 || s == 4 || t == 9 ? mezcla(_oxido, -.2) : _oxido, de: 11)
        ..hueco(false, 1.15, .6, 2, 8, 4, 4, rota: true)
        ..bloque(1.15, -.1, 1.7, .05, 3, 1, _hierroP);
      return 17;
    case 'granero':
      const c = Color(0xFFB8463C);
      l
        ..casa(a: 1.5, b: 1.35, h: 18, r: 17, pared: tablas(c), techo: const Color(0xFF7D5A55), nevada: nevado)
        ..izq(-1.5, 1.35, 12, 0, 14, (s, t) => s == 0 || s == 11 || t == 13 || (s - t).abs() < 1 || (s + t - 12).abs() < 1 ? Colors.white : mezcla(c, -.3), de: 6)
        ..izq(-1.5, 1.35, 6, 21, 28, (s, t) => s == 0 || s == 5 || t == 6 || t == 0 ? Colors.white : tintaA, de: 9)
        ..bloque(-1.4, 1.5, -.8, 1.95, 0, 6, const Color(0xFFE0B04E), tapa: blanco);
      return 36;
    case 'silo':
      l
        ..cilindro(0, 0, .95, 0, 42, (s, t) => t % 8 == 0 ? mezcla(_hierroP, -.1) : s % 5 == 0 ? const Color(0xFFB9C0CC) : const Color(0xFFCDD3DC))
        ..remate(0, 0, .98, 42, 9, const Color(0xFFB9543F), nieve_: nevado)
        ..izq(-.2, .95, 4, 0, 40, (s, t) => s == 0 || s == 3 || t % 3 == 0 ? const Color(0xFF7A4A2C) : null);
      return 50;
    case 'casita':
      l
        ..casa(a: 1.4, b: 1.25, h: 15, r: 14, pared: encalada(_calE), techo: const Color(0xFF4F7FA8), nevada: nevado)
        ..puerta_(-1.4, 1.25, 9, 6, 11, const Color(0xFF3E7F5F))
        ..hueco(true, -1.4, 1.25, 2, 5, 4, 5, rota: true)
        ..hueco(true, -1.4, 1.25, 16, 5, 4, 5)
        ..hueco(false, 1.4, 1.25, 7, 5, 4, 5, rota: true)
        ..chimenea(.8, -.5, 20, 11, nevado);
      matojo(1.6, 1.3);
      return 32;
    case 'tractor':
      const c = Color(0xFF4F9A54);
      l
        ..bloque(-.2, -.35, 1.0, .35, 4, 7, c, tapa: blanco)
        ..bloque(-.95, -.4, -.2, .4, 4, 5, mezcla(c, -.1))
        ..bloque(-.9, -.4, -.8, -.3, 9, 11, tintaA)
        ..bloque(-.9, .3, -.8, .4, 9, 11, tintaA)
        ..bloque(-.3, .3, -.2, .4, 9, 11, tintaA)
        ..bloque(-1.0, -.5, -.1, .5, 20, 2, const Color(0xFFE8B84E), tapa: blanco)
        ..bloque(.6, -.05, .7, .05, 11, 7, tintaA)
        ..der(1.0, .35, 6, 5, 10, (s, t) => s == 1 || s == 4 ? const Color(0xFFFFD27A) : tintaA)
        ..planta(const ['..kkkkk..', '.kkkkkkk.', 'kkkdddkkk', 'kkdYYYdkk', 'kkdYYYdkk', 'kkdYYYdkk', 'kkkdddkkk', '.kkkkkkk.', '..kkkkk..'], -.6, .75);
      rueda(.7, .55);
      return 20;
    case 'pozo':
      l
        ..cilindro(0, 0, .75, 0, 8, sillares(_piedraE))
        ..manto(-.5, -.5, .5, .5, (_, _) => 8, (x, y) => x * x + y * y < .25 ? const Color(0xFF26304F) : null)
        ..bloque(-.75, -.05, -.62, .08, 0, 24, _vigaE)
        ..bloque(.62, -.05, .75, .08, 0, 24, _vigaE)
        ..manto(-.95, -.6, .95, .7, (x, y) => 24 + 8 * (1 - (y - .05).abs() / .65), (x, y) => nevado && _mancha(x * 3, y * 3) > .4 ? Colors.white : (y * 6).floor().isEven ? const Color(0xFFB9543F) : const Color(0xFF9A4334))
        ..planta(const ['.k.', '.k.', '.k.', 'lml', 'lll', 'mmm'], 0, .1, 9);
      return 30;
    case 'gallinas':
      l
        ..casa(a: .85, b: .75, h: 9, r: 9, pared: tablas(const Color(0xFFD9A05B)), techo: const Color(0xFFC8423F), nevada: nevado)
        ..izq(-.85, .75, 5, 0, 6, (s, t) => t < 5 && s > 0 && s < 4 ? tintaA : _vigaE, de: 4)
        ..manto(-.4, .75, .1, 1.5, (_, y) => 3 - (y - .75) * 4, (x, y) => (y * 8).floor().isEven ? _vigaE : const Color(0xFFB57A45));
      for (final (x, y) in const [(-1.1, 1.1), (.9, 1.2)]) {
        l.bloque(x, y, x + .1, y + .1, 0, 7, _vigaE);
      }
      return 18;
    case 'farmacia':
      nave(1.4, 1.2, 22, encalada(const Color(0xFFE6E4DC)), const Color(0xFF9AA3A8));
      l
        ..hueco(true, -1.4, 1.2, 2, 4, 9, 9, rota: true)
        ..puerta_(-1.4, 1.2, 15, 6, 12, const Color(0xFF8FA6B8));
      rotulo(-1.4, 1.2, 7, 21, const ['..##..', '..##..', '######', '######', '..##..', '..##..'], const Color(0xFF2E8B57), Colors.white);
      l.izq(-1.4, 1.22, 22, 15, 17, (s, t) => const Color(0xFF58B07C));
      matojo(1.6, 1.1);
      return 30;
    case 'contenedor':
      const c = Color(0xFF3E7FA0);
      l
        ..izq(-1.35, .65, 21, 0, 15, (s, t) => s == 0 || t == 0 || s == 20 || t == 14 ? mezcla(c, -.35) : s % 3 == 0 ? mezcla(c, -.22) : _mancha(s / 3, t / 3) > .74 ? _oxido : c)
        ..der(1.27, .65, 10, 0, 15, (s, t) => s == 0 || t == 0 || s == 9 || t == 14 || s == 5 ? mezcla(c, -.55) : s == 3 || s == 7 ? const Color(0xFFB9C0CC) : mezcla(c, -.28))
        ..manto(-1.35, -.65, 1.27, .65, (_, _) => 15, (x, y) => nieveSuelta(x + 2, y, mezcla(c, .15)))
        ..bloque(-1.3, .95, -.8, 1.4, 0, 6, const Color(0xFFB57A45), tapa: blanco)
        ..bloque(-.7, 1.05, -.3, 1.4, 0, 4, const Color(0xFFC98A50), tapa: blanco);
      return 16;
    case 'tiendas':
      for (final (x, y, c) in [(-.55, -.45, const Color(0xFFD97F3A)), (.6, .35, const Color(0xFF4F7FA8))]) {
        l.casa(a: .62, b: .62, h: 1, r: 14, pared: (s, t) => (s - 5).abs() < 2 && t < 9 ? tintaA : c, techo: c, nevada: nevado, cx: x, cy: y);
      }
      l.planta(const ['..r..', '.rYr.', 'rYYYr', 'MMMMM', '.m.m.'], -.7, 1.15);
      return 16;
    case 'biblioteca':
      nave(2.05, 1.5, 27, sillares(const Color(0xFFE2D6BC)), const Color(0xFF9AA3A8));
      l
        // El pórtico: columnas y frontón.
        ..bloque(-1.6, 1.5, 1.6, 2.15, 0, 3, const Color(0xFFD8CBB0), tapa: blanco)
        ..izq(-2.05, 1.51, 33, 3, 22, (s, t) => s > 5 && s < 27 ? (s > 13 && s < 20 && t < 13 ? const Color(0xFF5B3A2A) : const Color(0xFFB8A98C)) : null);
      for (var k = 0; k < 5; k++) {
        l.cilindro(-1.4 + k * .7, 1.95, .13, 3, 19, (s, t) => t == 0 || t == 18 ? Colors.white : const Color(0xFFF3ECDC));
      }
      l
        ..izq(-1.6, 2.15, 26, 22, 34, (s, t) => t > 2 + 9 * (1 - (s - 12.5).abs() / 13) ? null : t < 2 || t > 1 + 9 * (1 - (s - 12.5).abs() / 13) ? Colors.white : (s - 12.5).abs() < 3 && t > 3 && t < 8 ? const Color(0xFF4F7FA8) : const Color(0xFFE2D6BC))
        ..manto(-1.6, 1.4, 1.6, 2.15, (x, _) => 24 + 9 * (1 - x.abs() / 1.6), (x, y) => y > 2.1 ? null : nieveSuelta(x, y, const Color(0xFFB8A98C)));
      matojo(-2.2, 1.7);
      matojo(2.2, .6);
      return 38;
    case 'quiosco':
      l
        ..bloque(-.7, -.6, .7, .6, 0, 14, const Color(0xFF3E7F5F))
        ..izq(-.7, .6, 9, 5, 12, (s, t) => t == 0 ? Colors.white : const [rojoA, brasa, Color(0xFF4F7FA8), Color(0xFFF3ECDC)][(s ~/ 2 + t ~/ 3) % 4], de: 1)
        ..remate(0, 0, 1.05, 14, 8, const Color(0xFFE0A63E), nieve_: nevado);
      return 22;
    case 'autobus':
      const c = Color(0xFFE8B84E);
      rueda(-.9, .85);
      rueda(.85, .85);
      l
        ..bloque(-1.6, -.6, 1.6, .7, 3, 17, c, tapa: blanco)
        ..izq(-1.6, .7, 25, 3, 20, (s, t) => t > 8 && t < 14 && s > 1 && s < 24 ? (s % 5 == 0 ? mezcla(c, -.3) : (s + t) % 6 == 0 ? Colors.white : const Color(0xFF6F87A0)) : t == 5 ? const Color(0xFFC8423F) : null)
        ..der(1.6, .7, 10, 3, 20, (s, t) => t > 8 && t < 14 && s > 0 && s < 9 ? const Color(0xFF6F87A0) : t == 3 && (s == 1 || s == 8) ? _oroE : null)
        // Libros apilados en la puerta.
        ..planta(const ['.rrr.', 'bbbbb', '.vvvv', 'oooo.'], -.2, 1.25);
      rueda(-.9, .85);
      rueda(.85, .85);
      return 21;
    case 'estatua':
      l
        ..bloque(-.65, -.65, .65, .65, 0, 4, const Color(0xFFB9C0CC), tapa: blanco)
        ..bloque(-.4, -.4, .4, .4, 4, 7, const Color(0xFFCDD3DC))
        ..planta(const ['..ggg..', '..ggg..', '..gdg..', '.ggggg.', 'ggwwwgg', 'g.www.g', '..ggg..', '..ggg..', '..g.g..', '..g.g..', '.gg.gg.'], 0, .05, 11);
      return 24;
    case 'barracon':
      const c = Color(0xFF7D8A5C);
      l
        ..izq(-1.5, 1.05, 24, 0, 17, (s, t) {
          final d = (s - 11.5) / 12;
          return t > 16 * sqrt(max(0, 1 - d * d)) ? null : s > 8 && s < 15 && t < 10 ? (s == 9 || s == 14 || t == 9 ? tintaA : const Color(0xFF5B6340)) : s % 4 == 0 ? mezcla(c, -.2) : c;
        })
        ..manto(-1.5, -1.3, 1.5, 1.05, (x, _) => 16 * sqrt(max(0, 1 - x * x / 2.25)), (x, y) => (y * 4).floor().isEven ? nieveSuelta(x * .7, y, mezcla(c, x < 0 ? .12 : -.18)) : nieveSuelta(x * .7, y, mezcla(c, x < 0 ? 0 : -.3)), salto: 1 / 32)
        ..bloque(1.2, 1.2, 1.7, 1.6, 0, 5, const Color(0xFFB59A6A), tapa: blanco)
        ..bloque(-1.7, 1.25, -1.2, 1.65, 0, 5, const Color(0xFFB59A6A), tapa: blanco);
      return 17;
    case 'torreta':
      for (final (x, y) in const [(-.6, -.6), (.5, -.6), (-.6, .5), (.5, .5)]) {
        l.bloque(x, y, x + .13, y + .13, 0, 34, _vigaE);
      }
      l
        ..izq(-.6, .63, 10, 4, 34, (s, t) => (t % 15 - s * 1.6).abs() < 1 || (t % 15 + s * 1.6 - 15).abs() < 1 ? const Color(0xFFB57A45) : null)
        ..bloque(-.85, -.85, .85, .85, 34, 3, const Color(0xFFB57A45))
        ..bloque(-.7, -.7, .7, .7, 37, 6, const Color(0xFF7D8A5C))
        ..bloque(-.7, .58, -.58, .7, 43, 8, _vigaE)
        ..bloque(.58, .58, .7, .7, 43, 8, _vigaE)
        ..remate(0, 0, 1.15, 51, 8, const Color(0xFF7D8A5C), nieve_: nevado);
      return 58;
    case 'camion':
      const c = Color(0xFF7D8A5C);
      l
        ..bloque(-1.45, -.55, .55, .6, 4, 4, mezcla(c, -.2))
        ..izq(-1.45, .6, 16, 8, 22, (s, t) => t > 9 + 4 * sqrt(max(0, 1 - pow((s - 7.5) / 8, 2))) ? null : s % 5 == 0 ? const Color(0xFFB8AE84) : const Color(0xFFCFC49A))
        ..manto(-1.45, -.55, .55, .6, (_, y) => 17 + 5 * (1 - y * y / .36), (x, y) => nieveSuelta(x + 2, y, const Color(0xFFCFC49A)))
        ..der(.55, .6, 9, 8, 20, (s, t) => const Color(0xFF9F966F))
        ..bloque(.6, -.5, 1.4, .55, 4, 9, c, tapa: blanco)
        ..izq(.6, .55, 6, 8, 13, (s, t) => s > 0 && s < 5 && t < 4 ? const Color(0xFF6F87A0) : null)
        ..der(1.4, .55, 8, 5, 13, (s, t) => t > 3 && s > 0 && s < 7 ? const Color(0xFF6F87A0) : t == 1 && (s == 1 || s == 6) ? _oroE : null);
      rueda(-1.0, .8);
      rueda(-.3, .8);
      rueda(1.0, .75);
      return 22;
    case 'iglu':
      Color bloques(double d, double g) => ((d * 7).floor() + (g * 4).floor()).isEven ? Colors.white : const Color(0xFFDCE9F2);
      l
        ..remate(0, 0, 1.35, 0, 20, const Color(0xFFDCE9F2), nieve_: false, forma: (d) => sqrt(1 - (1 - d) * (1 - d)), dibujo: (d, g) => (d * 7) % 1 < .16 ? const Color(0xFFB9D0E0) : bloques(d, g))
        ..izq(-.55, 1.5, 9, 0, 10, (s, t) => (s - 4) * (s - 4) / 20 + t * t / 90 > 1 ? null : (s - 4) * (s - 4) / 8 + t * t / 50 > 1 ? const Color(0xFFB9D0E0) : tintaA)
        ..planta(const ['r', 'r', 'k', 'k', 'k', 'k'], .9, 1.4);
      return 20;
    case 'focas':
      for (final (x, y, r, h) in const [(-.6, -.5, .8, 11.0), (.5, -.1, .7, 8.0), (-.2, .5, .75, 6.0)]) {
        l.remate(x, y, r, 0, h, const Color(0xFF8D94A6), nieve_: nevado, forma: (d) => min(1, d * 1.8));
      }
      for (final (x, y, z) in const [(-.3, .95, 0.0), (.9, .7, 0.0), (-.6, -.2, 11.0)]) {
        l.planta(const ['.........gg.', '........gkgg', '..ggggggggg.', 'ggdddddgg...', 'g.gggggg....'], x, y, z);
      }
      return 13;
    case 'cueva':
      for (final (x, y, r, h) in const [(-.7, -.7, 1.0, 26.0), (.6, -.6, .95, 20.0), (0.0, .1, 1.2, 17.0)]) {
        l.remate(x, y, r, 0, h, const Color(0xFF868EA2), nieve_: nevado, forma: (d) => min(1, pow(d * 1.5, .7).toDouble()));
      }
      l
        ..izq(-.75, 1.22, 14, 0, 14, (s, t) => (s - 6.5) * (s - 6.5) / 46 + t * t / 170 > 1 ? null : (s - 6.5) * (s - 6.5) / 28 + t * t / 120 > 1 ? const Color(0xFF5F667A) : const Color(0xFF20203A))
        ..planta(const ['w...w', 'w.w.w'], -.05, 1.0, 9);
      return 26;
    case 'varada':
      const c = Color(0xFFB9543F);
      l
        ..izq(-1.4, .6, 23, 0, 11, (s, t) => t < 4 - s * .5 || t < s - 18 || s > 14 && t > 8 && s < 18 ? null : t > 8 ? Colors.white : t % 4 == 0 ? mezcla(c, -.3) : c)
        ..manto(-1.35, -.55, 1.35, .6, (x, _) => 10, (x, y) => (y).abs() > .55 - max(0, x - .7) * .8 ? null : y > .42 || y < -.42 ? const Color(0xFFE8BE86) : nieveSuelta(x, y, const Color(0xFF8A5A3C)))
        ..bloque(-.95, -.3, -.2, .3, 10, 8, const Color(0xFFF3ECDC), tapa: const Color(0xFF4F7FA8))
        ..hueco(true, -.95, .3, 1, 12, 3, 3, rota: true)
        ..bloque(.3, -.05, .42, .07, 10, 24, _vigaE)
        ..planta(const ['wwwwww.', 'wwwww..', 'www.w..', 'w......'], .75, -.1, 26);
      return 30;
    case 'secadero':
      for (final x in const [-1.0, 0.0, .95]) {
        l
          ..bloque(x, -.05, x + .12, .08, 0, 19, _vigaE)
          ..bloque(x, .75, x + .12, .88, 0, 19, _vigaE);
      }
      for (final y in const [0.0, .82]) {
        l.izq(-1.05, y, 17, 6, 19, (s, t) => t > 11 ? const Color(0xFFB57A45) : t > 3 && s % 4 != 0 && s % 4 != 1 && (s ~/ 4 + t ~/ 9) % 3 != 2 ? (t == 4 ? const Color(0xFF4F6F8A) : const Color(0xFF9DB8C8)) : t > 9 && s % 4 == 2 ? tintaA : null);
      }
      return 19;
    case 'faro':
      for (var k = 0; k < 5; k++) {
        l.cilindro(0, 0, 1.2 - k * .12, k * 14, 14, encalada(k.isEven ? const Color(0xFFF3ECDC) : const Color(0xFFC8423F)));
      }
      l
        ..izq(-.3, 1.2, 7, 0, 11, (s, t) => s == 0 || s == 6 || t == 10 ? const Color(0xFF4A3024) : const Color(0xFF3E7F5F))
        ..cilindro(0, 0, .95, 70, 3, (s, t) => _hierroP)
        ..cilindro(0, 0, .55, 73, 10, (s, t) => s % 4 == 0 ? tintaA : _oroE)
        ..remate(0, 0, .75, 83, 9, const Color(0xFFC8423F), nieve_: nevado);
      return 90;
    // ---- Las aldeas
    case 'plaza_democracia':
      // Un corro de piedras y, en medio, la urna.
      final sitios = [for (var k = 0; k < 11; k++) (cos(k * .571) * 1.35, sin(k * .571) * 1.35)]..sort((a, b) => (a.$1 + a.$2).compareTo(b.$1 + b.$2));
      for (final (x, y) in sitios.where((s) => s.$1 + s.$2 < 0)) {
        l.bloque(x - .17, y - .17, x + .17, y + .17, 0, 5, _piedraE, tapa: blanco);
      }
      l
        ..bloque(-.3, -.3, .3, .3, 0, 9, const Color(0xFFB57A45))
        ..izq(-.3, .3, 5, 3, 7, (s, t) => Colors.white)
        ..manto(-.15, -.05, .15, .05, (_, _) => 10, (_, _) => tintaA);
      for (final (x, y) in sitios.where((s) => s.$1 + s.$2 >= 0)) {
        l.bloque(x - .17, y - .17, x + .17, y + .17, 0, 5, _piedraE, tapa: blanco);
      }
      return 10;
    case 'plaza_dictadura':
      l
        ..bloque(-1.0, -1.0, 1.0, 1.0, 0, 4, const Color(0xFFB9C0CC), tapa: blanco)
        ..bloque(-.6, -.6, .6, .6, 4, 13, const Color(0xFFCDD3DC))
        ..izq(-.6, .6, 9, 8, 13, (s, t) => s > 0 && s < 8 && t > 0 && t < 4 ? const Color(0xFFE0A63E) : null)
        // A caballo, y con el brazo en alto.
        ..planta(const [
          '......g.......', '......gg......', '..gg...g......', '..gg...g......', '..ggggg.......', '..gggg....ggg.', '..ggg....ggggg', '..gggg..ggggg.', '.ggddgggggg...', 'gggddgggggg...', 'g.ggdgggggg...', '..gggggggg....', //
          '..gg....gg....', '..g......g....', '..g......gg...', '.gg...........', //
        ], 0, .1, 17);
      return 34;
    case 'plaza_comunismo':
      l
        ..cilindro(0, 0, .95, 3, 13, (s, t) => t == 12 || t == 11 ? const Color(0xFF8D94A6) : s % 9 == 4 ? mezcla(pizarra, .12) : pizarra)
        ..manto(-.85, -.85, .85, .85, (_, _) => 15, (x, y) => x * x + y * y < .68 ? (_mancha(x * 3 + 2, y * 3) > .6 ? const Color(0xFFE8A04E) : const Color(0xFFC9782F)) : null)
        ..bloque(.15, -.1, .27, .02, 14, 14, const Color(0xFFB57A45));
      for (final (x, y) in const [(-1.2, .9), (-.2, 1.35), (.9, .95)]) {
        l.planta(const ['.r.', 'rYr', 'YYY', 'mmm'], x, y);
      }
      return 28;
    case 'arcos':
      l
        ..bloque(-.1, -.8, .05, -.65, 0, 15, _vigaE)
        ..bloque(-.1, .65, .05, .8, 0, 15, _vigaE)
        ..der(.05, .8, 13, 11, 14, (s, t) => const Color(0xFFB57A45))
        ..planta(const ['.rrr.', 'rwwwr', 'rwrwr', 'rwwwr', '.rrr.'], .5, .1, 3);
      for (final y in const [-.4, .1, .5]) {
        l.planta(const ['m.', '.m', '.m', '.m', '.m', '.m', '.m', 'm.'], .3, y, 6);
      }
      return 16;
    default:
      // Un puesto de mercado, con lo que venden encima.
      final c = switch (que) { 'puesto_comida' => const Color(0xFFD97F3A), 'puesto_madera' => const Color(0xFFA9703F), 'puesto_medicina' => const Color(0xFF58B07C), 'puesto_hierro' => const Color(0xFF6F87A0), _ => const Color(0xFFB9C0CC) };
      l
        ..bloque(-1.05, -.35, -.95, -.25, 0, 24, _vigaE)
        ..bloque(.95, -.35, 1.05, -.25, 0, 24, _vigaE)
        ..bloque(-1.0, .1, 1.0, .6, 0, 9, const Color(0xFFB57A45));
      for (var k = 0; k < 6; k++) {
        l.bloque(-.9 + k * .31, .2, -.68 + k * .31, .48, 9, 2 + k % 3, k.isEven ? c : mezcla(c, .3));
      }
      l
        ..bloque(-1.05, .6, -.95, .7, 0, 20, _vigaE)
        ..bloque(.95, .6, 1.05, .7, 0, 20, _vigaE);
      toldo(-1.2, 1.2, .3, 26, const Color(0xFF3E9A94));
      l.manto(-1.2, -.45, 1.2, .3, (_, _) => 26, (x, y) => nevado && _mancha(x * 2, y * 2) > .5 ? Colors.white : ((x + 1.2) * 3.4).floor().isEven ? const Color(0xFF3E9A94) : Colors.white);
      return 27;
  }
}
