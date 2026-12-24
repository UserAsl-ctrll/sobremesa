part of 'aldea_reglas.dart';

/// El terreno de cada partida: por dónde caen el lago, los cerros, la cantera y las ruinas, y qué bosque hay.
///
/// Todo se escribe para un solo valle, el de siempre, y cada partida lo ve del derecho o en espejo, a lo ancho y a lo alto:
/// `vuelve` pasa de un punto del valle a su sitio en esta partida, y también al revés.
class Terreno {
  Terreno._(this.semilla, this.giro);
  factory Terreno(int semilla, int giro) => _hechos[(semilla, giro)] ??= Terreno._(semilla, giro);
  static final _hechos = <(int, int), Terreno>{};

  /// El espejo que le toca a una semilla.
  static int giroDe(int semilla) => semilla * 2654435761 >> 11 & 3;

  /// De 0 a 3, los cuatro espejos. Con -1, el valle de las partidas antiguas: sin espejo y sin árboles en medio.
  final int semilla, giro;
  bool get espejoX => giro > 0 && giro & 1 == 1;
  bool get espejoY => giro > 1;
  Punto vuelve(Punto p) => Punto(espejoX ? lado - p.x : p.x, espejoY ? lado - p.y : p.y);

  late final Punto cantera = vuelve(const Punto(15.9, 8.4)), ruinas = vuelve(const Punto(47, 9)), orilla = vuelve(const Punto(13, 45));

  /// Menos de 1, dentro del lago.
  double lago(double x, double y) {
    final p = vuelve(Punto(x, y)), a = p.x * 8 - 50, b = p.y * 8 - 392, g = atan2(b, a);
    return sqrt(a * a * .8 + b * b * 1.5) / (78 + 9 * sin(g * 3 + 1) + 5 * sin(g * 7));
  }

  /// Los cerros: centro, radio y altura de cada escalón.
  static const cerros = [(7.0, 4.5, 9.0, [11.0, 24.0, 38.0]), (21.0, 2.0, 3.8, [8.0, 15.0]), (3.0, 17.0, 3.6, [8.0, 14.0]), (54.0, 19.5, 3.4, [9.0])];

  /// Lo alto que está el suelo. Donde no es cero, no se anda.
  double relieve(double x, double y) {
    final p = vuelve(Punto(x, y));
    var r = 0.0;
    for (final (cx, cy, radio, pasos) in cerros) {
      final a = p.x - cx, b = p.y - cy, d = sqrt(a * a + b * b);
      if (d > radio + 1.2) continue;
      final g = atan2(b, a), t = d + .55 * sin(g * 3 + cx) + .3 * sin(g * 7 + cy);
      for (final (k, h) in pasos.indexed) {
        if (t < radio * (1 - k * .32)) r = max(r, h);
      }
    }
    return r;
  }

  /// Lo dentro que se está de un cerro, en casillas. Mayor que cero donde `relieve` lo es, pero sin escalones: para pintarlo.
  double cerro(double x, double y) {
    final p = vuelve(Punto(x, y));
    var r = -9.0;
    for (final (cx, cy, radio, _) in cerros) {
      final a = p.x - cx, b = p.y - cy, g = atan2(b, a);
      r = max(r, radio - sqrt(a * a + b * b) - .55 * sin(g * 3 + cx) - .3 * sin(g * 7 + cy));
    }
    return r;
  }

  Punto tumba(int n) => vuelve(Punto(44.2 + (n % 5) * 1.6, 44.2 + n ~/ 5 * 1.8));

  /// Dónde hay árboles (talla 0 a 4) y piedras (talla 9). Con talla -1 no hay nada: es un claro, y solo guarda el número.
  /// El número de cada uno es su sitio en la lista, y va en las partidas guardadas: la lista no puede encoger.
  late final List<(double, double, int)> bosque = _planta();
  List<(double, double, int)> _planta() {
    final z = Random(semilla), l = <(double, double, int)>[];
    for (var k = 0; k < 2800 && l.length < 330; k++) {
      final x = .6 + z.nextDouble() * (lado - 1.2), y = .6 + z.nextDouble() * (lado - 1.2), s = Punto(x, y), d = s.a(centro), v = vuelve(s);
      if (x > 14.8 && x < 41.4 && y > 14.8 && y < 42.6) continue;
      if (lago(x, y) < 1.12 || v.a(const Punto(47, 8)) < 9 || v.a(const Punto(47, 47)) < 5.4 || s.a(cantera) < 3.6) continue;
      // Nunca justo delante de un cortado, que lo taparía.
      if (relieve(x, y) != relieve(x + .8, y + .8)) continue;
      if ((x - 28).abs() < 1.6 || (y - 27).abs() < 1.6 || l.any((o) => (o.$1 - x).abs() + (o.$2 - y).abs() < 1.1)) continue;
      // Más espeso cuanto más lejos.
      if (z.nextDouble() > (d - 11) / 15) continue;
      final t = z.nextInt(5);
      // Los árboles van a corros, con mucho claro entre medias.
      final corro = sin(x * .43 + semilla) + sin(y * .47 + semilla * 1.7) + sin((x + y) * .29 + semilla * .6);
      // A un lado del camino del sur, nada: por ahí se ve llegar a quien viene.
      final abierto = y > 38 && x > 28 && x < 37;
      l.add((x, y, abierto ? -1 : k % 17 == 0 ? (k % 3 == 0 ? 9 : -1) : corro > .25 || k % 9 == 0 ? t : -1));
    }
    if (giro < 0) return l;
    // El claro donde se funda la aldea tiene sus propios árboles: son los primeros que caen.
    for (var k = 0; k < 900 && l.length < 390; k++) {
      final x = 15 + z.nextDouble() * 26, y = 15 + z.nextDouble() * 26, d = Punto(x, y).a(centro);
      if (d < 4.6 || lago(x, y) < 1.15 || l.any((o) => (o.$1 - x).abs() + (o.$2 - y).abs() < 1.7) || z.nextDouble() > (d - 3) / 11) continue;
      l.add((x, y, z.nextInt(4)));
    }
    return l;
  }
}
