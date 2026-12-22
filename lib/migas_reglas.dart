/// Guerra de migas: batalla en solitario sobre un mapa de caminos. Sin interfaz.
///
/// Los dados son la fuerza. Al chocar, los dos se restan: un 5 contra un 3 queda en 2. Si empatan, caen los dos.
/// En cada turno se juega una ficha de dominó, con sus dos órdenes, y después se mueven las hormigas.
/// Gana quien vence a todas las reinas. Se pierde sin bocadillos o sin personajes.
library;

import 'dart:math';

enum Orden {
  mover('Mover', 'Una casilla por un camino, a un sitio libre'),
  atacar('Atacar', 'Choca con una hormiga vecina: los dos dados se restan'),
  crecer('Crecer', 'Suma 2 a uno de los tuyos, hasta 6'),
  miel('Miel', 'Una hormiga se queda pegada y pierde su turno');

  const Orden(this.nombre, this.ayuda);
  final String nombre, ayuda;
}

typedef Ficha = ({Orden a, Orden b});

/// Pieza del mapa. `quien` es el personaje (0 a 4), -1 una hormiga y -2 una reina.
typedef Pieza = ({int quien, int fuerza, bool pegada});
const hormiga = -1, reina = -2, bocadillos = 3, enMano = 3, maximo = 6;

/// Lo que hace una hormiga: `a` es la casilla de destino. En `nace`, `de` es la reina.
enum Hace { avanza, ataca, come, nace }
typedef Suceso = ({Hace hace, int de, int a});

class Mapa {
  Mapa(this.x, this.y, this.caminos, this.cesta, this.piezas, this.cada, this.crias, this.acierto);
  Mapa.deJson(Map<String, dynamic> j)
      : x = [for (final n in j['x'] as List) (n as num).toDouble()],
        y = [for (final n in j['y'] as List) (n as num).toDouble()],
        caminos = [for (final c in j['c'] as List) ((c as List)[0] as int, c[1] as int)],
        cesta = j['t'] as int,
        piezas = {for (final p in j['p'] as List) (p as List)[0] as int: (quien: p[1] as int, fuerza: p[2] as int, pegada: false)},
        cada = j['k'] as int,
        crias = (j['h'] as List).cast<int>(),
        acierto = j['d'] as int;
  Map<String, Object> aJson() => {'x': x, 'y': y, 'c': [for (final (a, b) in caminos) [a, b]], 't': cesta, 'p': [for (final e in piezas.entries) [e.key, e.value.quien, e.value.fuerza]], 'k': cada, 'h': crias, 'd': acierto};

  /// Posición de cada casilla, de 0 a 1.
  final List<double> x, y;
  final List<(int, int)> caminos;
  final int cesta;
  final Map<int, Pieza> piezas;

  /// Cada cuántos turnos sale una hormiga de cada reina, y con qué fuerza. La última se repite.
  final int cada;
  final List<int> crias;

  /// Batallas que gana de cada 100 un jugador simulado que solo mira un turno.
  final int acierto;

  late final List<List<int>> vecinas = [for (var i = 0; i < x.length; i++) [for (final (a, b) in caminos) if (a == i) b else if (b == i) a]];

  /// Pasos hasta la cesta desde cada casilla.
  late final List<int> lejos = distancias(cesta);
  List<int> distancias(int desde) {
    final d = List.filled(x.length, 99)..[desde] = 0, cola = [desde];
    for (var k = 0; k < cola.length; k++) {
      for (final v in vecinas[cola[k]]) {
        if (d[v] == 99) {
          d[v] = d[cola[k]] + 1;
          cola.add(v);
        }
      }
    }
    return d;
  }
}

/// Situación del mapa. No cambia: cada orden devuelve otra.
class Campo {
  const Campo(this.mapa, this.piezas, this.quedan, this.turno);
  Campo.de(Mapa m) : this(m, m.piezas, bocadillos, 1);
  final Mapa mapa;
  final Map<int, Pieza> piezas;
  final int quedan, turno;

  Iterable<int> get mios => piezas.keys.where((i) => piezas[i]!.quien >= 0);
  bool get ganado => !piezas.values.any((p) => p.quien == reina);
  bool get perdido => quedan <= 0 || mios.isEmpty;

  /// Turnos que faltan para la próxima cría (1 = al acabar este) y su fuerza.
  int get faltan => mapa.cada - (turno - 1) % mapa.cada;
  int get cria => mapa.crias[min((turno - 1) ~/ mapa.cada, mapa.crias.length - 1)];

  /// Maneras de cumplir una orden: desde qué casilla y hacia cuál. Crecer y miel actúan sobre la misma.
  List<({int de, int a})> opciones(Orden o) => switch (o) {
        Orden.mover => [for (final i in mios) for (final v in mapa.vecinas[i]) if (!piezas.containsKey(v)) (de: i, a: v)],
        Orden.atacar => [for (final i in mios) for (final v in mapa.vecinas[i]) if ((piezas[v]?.quien ?? 0) < 0) (de: i, a: v)],
        Orden.crecer => [for (final i in mios) if (piezas[i]!.fuerza < maximo) (de: i, a: i)],
        Orden.miel => [for (final e in piezas.entries) if (e.value.quien < 0 && !e.value.pegada) (de: e.key, a: e.key)],
      };

  Campo ordena(Orden o, int de, int a) {
    final p = {...piezas}, x = p[de]!;
    switch (o) {
      case Orden.mover:
        p[a] = p.remove(de)!;
      case Orden.atacar:
        _choca(p, de, a);
      case Orden.crecer:
        p[a] = (quien: x.quien, fuerza: min(maximo, x.fuerza + 2), pegada: false);
      case Orden.miel:
        p[a] = (quien: x.quien, fuerza: x.fuerza, pegada: true);
    }
    return Campo(mapa, p, quedan, turno);
  }

  static void _choca(Map<int, Pieza> p, int i, int j) {
    final x = p[i]!, y = p[j]!, n = min(x.fuerza, y.fuerza);
    for (final (k, z) in [(i, x), (j, y)]) {
      z.fuerza == n ? p.remove(k) : p[k] = (quien: z.quien, fuerza: z.fuerza - n, pegada: z.pegada);
    }
  }

  /// Turno de las hormigas. Los sucesos son también lo que anuncian las flechas, así que nunca engañan.
  ({Campo campo, List<Suceso> sucesos}) hormigas() {
    final p = {...piezas}, s = <Suceso>[], lejos = mapa.lejos;
    var q = quedan;
    // Primero las más cercanas a la cesta, para que dejen sitio a las de detrás.
    final orden = [for (final e in piezas.entries) if (e.value.quien == hormiga && !e.value.pegada) e.key]..sort((a, b) => lejos[a] != lejos[b] ? lejos[a] - lejos[b] : a - b);
    for (final i in orden) {
      final pasos = mapa.vecinas[i].where((v) => lejos[v] < lejos[i]).toList()
        ..sort((a, b) => (p.containsKey(a) ? 1 : 0) != (p.containsKey(b) ? 1 : 0) ? (p.containsKey(a) ? 1 : -1) : a - b);
      final v = pasos.where((v) => (p[v]?.quien ?? 0) >= 0).firstOrNull;
      if (v == null) continue;
      if (p.containsKey(v)) {
        _choca(p, i, v);
        s.add((hace: Hace.ataca, de: i, a: v));
      } else if (v == mapa.cesta) {
        p.remove(i);
        q--;
        s.add((hace: Hace.come, de: i, a: v));
      } else {
        p[v] = p.remove(i)!;
        s.add((hace: Hace.avanza, de: i, a: v));
      }
    }
    if (faltan == 1) {
      for (final i in [for (final e in piezas.entries) if (e.value.quien == reina && !e.value.pegada) e.key]) {
        final v = (mapa.vecinas[i].where((v) => !p.containsKey(v) && v != mapa.cesta).toList()..sort((a, b) => lejos[a] != lejos[b] ? lejos[a] - lejos[b] : a - b)).firstOrNull;
        if (v == null) continue;
        p[v] = (quien: hormiga, fuerza: cria, pegada: false);
        s.add((hace: Hace.nace, de: i, a: v));
      }
    }
    return (campo: Campo(mapa, {for (final e in p.entries) e.key: (quien: e.value.quien, fuerza: e.value.fuerza, pegada: false)}, q, turno + 1), sucesos: s);
  }
}

/// Las diez fichas posibles, barajadas. Al acabarse, se vuelven a barajar.
class Mazo {
  Mazo(this._azar) {
    while (mano.length < enMano) {
      roba();
    }
  }
  final Random _azar;
  final mano = <Ficha>[], _quedan = <Ficha>[];
  static List<Ficha> todas() => [for (final a in Orden.values) for (final b in Orden.values) if (a.index <= b.index) (a: a, b: b)];

  void roba() {
    if (_quedan.isEmpty) _quedan.addAll([for (final f in todas()) if (!mano.contains(f)) f]..shuffle(_azar));
    mano.add(_quedan.removeLast());
  }

  /// La ficha nueva ocupa el sitio de la gastada.
  void gasta(int i) {
    mano.removeAt(i);
    roba();
    mano.insert(i, mano.removeLast());
  }
}
