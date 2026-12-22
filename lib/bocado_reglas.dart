/// Eres lo que comiste: ajedrez en solitario. Sin interfaz.
///
/// Cada movimiento tiene que comerse una pieza. Tu estómago es una ficha partida, «ahora | luego»:
/// lo comido entra en «luego» y lo que había en «luego» pasa a «ahora». Cada bocado manda dos jugadas después.
/// Gana quien vacía el tablero. Si hay rey, se come en último lugar.
library;

enum Pieza {
  peon('Peón', 'Come en diagonal hacia arriba, a una casilla'),
  caballo('Caballo', 'Salta en L por encima de todo'),
  alfil('Alfil', 'Come en diagonal hasta donde vea'),
  torre('Torre', 'Come en línea recta hasta donde vea'),
  dama('Dama', 'Come en cualquier dirección hasta donde vea'),
  rey('Rey', 'Come a una casilla, en cualquier dirección');

  const Pieza(this.nombre, this.ayuda);
  final String nombre, ayuda;
}

const lado = 5;
const _recto = [(0, 1), (0, -1), (1, 0), (-1, 0)], _diagonal = [(1, 1), (1, -1), (-1, 1), (-1, -1)];

/// Casillas numeradas de 0 a 24, de arriba abajo.
class Reto {
  Reto(this.inicio, this.ahora, this.luego, this.piezas, this.huecos, this.solucion, this.dificultad);
  Reto.deJson(Map<String, dynamic> j)
      : inicio = j['i'] as int,
        ahora = Pieza.values[(j['s'] as List)[0] as int],
        luego = Pieza.values[(j['s'] as List)[1] as int],
        piezas = {for (final p in j['p'] as List) (p as List)[0] as int: Pieza.values[p[1] as int]},
        huecos = {...(j['h'] as List).cast<int>()},
        solucion = (j['r'] as List).cast<int>(),
        dificultad = j['d'] as int;
  Map<String, Object> aJson() => {'i': inicio, 's': [ahora.index, luego.index], 'p': [for (final e in piezas.entries) [e.key, e.value.index]], 'h': [...huecos], 'r': solucion, 'd': dificultad};
  final int inicio, dificultad;
  final Pieza ahora, luego;
  final Map<int, Pieza> piezas;
  final Set<int> huecos;
  final List<int> solucion;
}

class Tablero {
  const Tablero(this.yo, this.ahora, this.luego, this.piezas, this.huecos);
  Tablero.de(Reto r) : this(r.inicio, r.ahora, r.luego, r.piezas, r.huecos);
  final int yo;
  final Pieza ahora, luego;
  final Map<int, Pieza> piezas;
  final Set<int> huecos;

  bool get ganado => piezas.isEmpty;

  /// Casillas a las que llega una pieza desde donde estás. Se para en la primera pieza o hueco.
  Set<int> alcance({bool soloPiezas = true}) {
    final f = yo ~/ lado, c = yo % lado, r = <int>{};
    void mira(int df, int dc, int max) {
      for (var k = 1; k <= max; k++) {
        final x = f + df * k, y = c + dc * k, i = x * lado + y;
        if (x < 0 || y < 0 || x >= lado || y >= lado || huecos.contains(i)) return;
        if (piezas.containsKey(i)) {
          r.add(i);
          return;
        }
        if (!soloPiezas) r.add(i);
      }
    }

    switch (ahora) {
      case Pieza.peon:
        mira(-1, 1, 1);
        mira(-1, -1, 1);
      case Pieza.caballo:
        for (final (a, b) in const [(1, 2), (2, 1), (-1, 2), (-2, 1), (1, -2), (2, -1), (-1, -2), (-2, -1)]) {
          mira(a, b, 1);
        }
      case Pieza.alfil || Pieza.torre || Pieza.dama || Pieza.rey:
        for (final (a, b) in [if (ahora != Pieza.alfil) ..._recto, if (ahora != Pieza.torre) ..._diagonal]) {
          mira(a, b, ahora == Pieza.rey ? 1 : lado);
        }
    }
    return r;
  }

  /// Bocados legales: el rey solo cuando ya no queda nadie más.
  Set<int> get bocados => {for (final i in alcance()) if (piezas[i] != Pieza.rey || piezas.length == 1) i};
  Tablero come(int i) => Tablero(i, luego, piezas[i]!, {...piezas}..remove(i), huecos);

  /// Todas las formas de ganar y cuántos caminos equivocados hay. Para al pasar de `tope` soluciones.
  ({List<List<int>> soluciones, int trampas}) explora({int tope = 2}) {
    final s = <List<int>>[];
    var trampas = 0;
    void baja(Tablero t, List<int> h) {
      if (s.length >= tope) return;
      if (t.ganado) return s.add(h);
      final b = t.bocados;
      if (b.isEmpty) trampas++;
      for (final i in b) {
        baja(t.come(i), [...h, i]);
      }
    }

    baja(this, []);
    return (soluciones: s, trampas: trampas);
  }
}
