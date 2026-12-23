/// Pólvora: ajedrez a tiros para dos, o contra la app. Sin interfaz.
///
/// Gana quien deja al otro sin piezas en el tablero. Comer es disparar.
/// Los cartuchos cambian las reglas y valen igual para los dos bandos: un jefe es un rival con cartuchos.
library;

import 'dart:math';
import 'dart:typed_data';

enum Ficha {
  peon('Peón', 1),
  caballo('Caballo', 3),
  alfil('Alfil', 3),
  torre('Torre', 5),
  dama('Dama', 9),
  rey('Rey', 4);

  const Ficha(this.nombre, this.valor);
  final String nombre;
  final int valor;
}

enum Cartucho {
  mira('Mira telescópica', 'Tus alfiles disparan sin moverse, y pueden dar un paso recto', [Ficha.alfil]),
  canon('Cañón fijo', 'Tus torres disparan sin moverse del sitio', [Ficha.torre]),
  perforante('Bala perforante', 'El tiro de tus torres y damas atraviesa y da también a la casilla de detrás', [Ficha.torre, Ficha.dama]),
  perdigones('Perdigones', 'Al disparar, tu caballo da también a un peón rival pegado a la víctima', [Ficha.caballo]),
  doble('Doble gatillo', 'Tu primera baja de cada ronda te da otro turno', []),
  granada('Granada de bolsillo', 'La primera pieza que te maten se lleva por delante a quien disparó', []),
  chaleco('Chaleco', 'Tus peones empiezan con chaleco: aguantan un tiro', [Ficha.peon]),
  botas('Botas de montar', 'Tus peones andan y disparan también de lado', [Ficha.peon]),
  ascenso('Ascenso exprés', 'Tus peones avanzan hasta dos casillas y se vuelven dama una fila antes', [Ficha.peon]),
  herradura('Herradura', 'Tus caballos también pueden dar un paso normal, pero así no disparan', [Ficha.caballo]),
  paracaidas('Paracaídas', 'Tus refuerzos pueden caer en cualquier casilla libre', []),
  reclutas('Reclutas', 'Empiezas cada ronda con dos peones más de refuerzo', []),
  pistolero('Rey pistolero', 'Tu rey dispara a dos casillas de distancia', [Ficha.rey]),
  piromano('Pirómano', 'Las explosiones no dañan a los tuyos, y el rival empieza con un barril al lado', []),
  matrioska('Matrioska', 'Cuando matan a tu dama, en su sitio queda una torre tuya', [Ficha.dama]),
  botin('Botín', 'Ganas una moneda más por cada baja', []),
  bayoneta('Bayoneta', 'Tus peones disparan también de frente', [Ficha.peon]),
  ultimo('Último cartucho', 'Si te queda una sola pieza, también salta y dispara como un caballo', []);

  const Cartucho(this.nombre, this.texto, this.para);
  final String nombre, texto;

  /// Piezas que hacen falta para que sirva. Vacío: sirve siempre.
  final List<Ficha> para;
  int get bit => 1 << index;
}

const maxCartuchos = 5, maxReserva = 3, barril = 7, _bitChaleco = 16;
int codigo(int bando, Ficha f, {bool chaleco = false}) => f.index + 1 | bando << 3 | (chaleco ? _bitChaleco : 0);
int tipoDe(int c) => c & 7;
Ficha fichaDe(int c) => Ficha.values[(c & 7) - 1];
int bandoDe(int c) => c >> 3 & 1;
bool conChaleco(int c) => c & _bitChaleco != 0;

/// Lo que pasa en una jugada, en orden, para dibujarlo.
enum Suceso { dispara, muere, mueve, chaleco, explota, cae, llega, asciende, otraVez }

typedef Evento = (Suceso, int a, int b, int pieza);

/// Una jugada: de una casilla a otra, o el refuerzo número `-1 - desde` a una casilla.
typedef Jugada = (int desde, int hasta);
const pasar = (99, 99);

const _recto = [(0, 1), (0, -1), (1, 0), (-1, 0)], _diagonal = [(1, 1), (1, -1), (-1, 1), (-1, -1)], _todas = [..._recto, ..._diagonal];
const _salto = [(1, 2), (2, 1), (-1, 2), (-2, 1), (1, -2), (2, -1), (-1, -2), (-2, -1)];

class Arena {
  Arena(this.ancho, this.alto, this.tab, this.orden, {this.caidas = 0, this.turno = 0, this.mecha = mechaLarga, List<int>? cartas, List<List<int>>? reservas, this.usados = 0, List<int>? bajas, this.ganador})
      : cartas = cartas ?? [0, 0],
        reservas = reservas ?? [[], []],
        bajas = bajas ?? [0, 0];
  Arena.deJson(Map<String, dynamic> j)
      : this(j['w'] as int, j['h'] as int, Uint8List.fromList((j['t'] as List).cast<int>()), (j['o'] as List).cast<int>(),
            caidas: j['k'] as int, turno: j['u'] as int, mecha: j['m'] as int, cartas: (j['c'] as List).cast<int>(), reservas: [for (final r in j['r'] as List) (r as List).cast<int>().toList()], usados: j['x'] as int, bajas: (j['b'] as List).cast<int>().toList(), ganador: j['g'] as int?);
  Map<String, dynamic> aJson() => {'w': ancho, 'h': alto, 't': tab, 'o': orden, 'k': caidas, 'u': turno, 'm': mecha, 'c': cartas, 'r': reservas, 'x': usados, 'b': bajas, 'g': ganador};

  /// Turnos sin bajas hasta que cae el primer trozo de suelo, y entre un trozo y el siguiente.
  static const mechaLarga = 10, mechaCorta = 6, trozo = 3;

  final int ancho, alto;
  final Uint8List tab;

  /// Orden en el que cae el suelo, fijado antes de empezar. Las próximas `trozo` casillas se ven agrietadas.
  final List<int> orden;
  int caidas, turno, mecha;
  final List<int> cartas;
  final List<List<int>> reservas;

  /// Cartuchos de un solo uso ya gastados: 2 bits por efecto.
  int usados;
  final List<int> bajas;
  int? ganador;

  Arena copia() => Arena(ancho, alto, Uint8List.fromList(tab), orden, caidas: caidas, turno: turno, mecha: mecha, cartas: cartas, reservas: [
        [...reservas[0]],
        [...reservas[1]]
      ], usados: usados, bajas: [...bajas], ganador: ganador);

  bool tiene(int b, Cartucho c) => cartas[b] & c.bit != 0;
  bool _gastado(int b, int que) => usados & 1 << (que * 2 + b) != 0;
  void _gasta(int b, int que) => usados |= 1 << (que * 2 + b);
  static const _doble = 0, _granada = 1;

  late final List<bool> _hueco = _calculaHuecos();
  List<bool> _calculaHuecos() {
    final h = List.filled(ancho * alto, false);
    for (var i = 0; i < caidas; i++) {
      h[orden[i]] = true;
    }
    return h;
  }

  bool hueco(int i) => _hueco[i];

  /// Casillas que caerán cuando se acabe la mecha.
  Iterable<int> get agrietadas => orden.skip(caidas).take(trozo);
  int cuantas(int b) {
    var n = 0;
    for (final c in tab) {
      if (c != 0 && c != barril && bandoDe(c) == b) n++;
    }
    return n;
  }

  bool _rival(int c, int b) => c != 0 && (c == barril || bandoDe(c) != b);

  /// Jugadas de la pieza que hay en `i`.
  void deCasilla(int i, List<Jugada> r, {bool solo = false}) {
    final c = tab[i];
    if (c == 0 || c == barril) return;
    final b = bandoDe(c), f = i ~/ ancho, k = i % ancho, dir = b == 0 ? -1 : 1;
    void mira(List<(int, int)> pasos, int max, {bool anda = true, bool dispara = true}) {
      for (final (df, dk) in pasos) {
        for (var n = 1; n <= max; n++) {
          final x = f + df * n, y = k + dk * n;
          if (x < 0 || y < 0 || x >= alto || y >= ancho) break;
          final j = x * ancho + y;
          // Los huecos se sobrevuelan, pero no se puede parar en ellos.
          if (_hueco[j]) continue;
          final q = tab[j];
          if (q == 0) {
            if (anda) r.add((i, j));
          } else {
            if (dispara && _rival(q, b)) r.add((i, j));
            break;
          }
        }
      }
    }

    if (solo && fichaDe(c) != Ficha.caballo) mira(_salto, 1);
    switch (fichaDe(c)) {
      case Ficha.peon:
        mira([(dir, 0)], 1, dispara: tiene(b, Cartucho.bayoneta));
        // Solo un paso más, y sin saltar por encima de nadie.
        if (tiene(b, Cartucho.ascenso) && f + 2 * dir >= 0 && f + 2 * dir < alto && tab[i + dir * ancho] == 0 && tab[i + 2 * dir * ancho] == 0 && !_hueco[i + 2 * dir * ancho]) r.add((i, i + 2 * dir * ancho));
        mira([(dir, 1), (dir, -1)], 1, anda: false);
        if (tiene(b, Cartucho.botas)) mira(const [(0, 1), (0, -1)], 1);
      case Ficha.caballo:
        mira(_salto, 1);
        if (tiene(b, Cartucho.herradura)) mira(_todas, 1, dispara: false);
      case Ficha.alfil:
        mira(_diagonal, 9);
        if (tiene(b, Cartucho.mira)) mira(_recto, 1, dispara: false);
      case Ficha.torre:
        mira(_recto, 9);
      case Ficha.dama:
        mira(_todas, 9);
      case Ficha.rey:
        mira(_todas, 1);
        if (tiene(b, Cartucho.pistolero)) {
          final ya = {for (final x in r) if (x.$1 == i) x.$2}, n = r.length;
          mira(_todas, 2, anda: false);
          for (var q = r.length - 1; q >= n; q--) {
            if (ya.contains(r[q].$2)) r.removeAt(q);
          }
        }
    }
  }

  /// Todas las jugadas de quien tiene el turno. Nunca está vacía: si no hay ninguna, se pasa.
  List<Jugada> get jugadas {
    final r = <Jugada>[], solo = tiene(turno, Cartucho.ultimo) && cuantas(turno) == 1;
    for (var i = 0; i < tab.length; i++) {
      final c = tab[i];
      if (c != 0 && c != barril && bandoDe(c) == turno) deCasilla(i, r, solo: solo);
    }
    final vistos = <int>{};
    for (final (k, p) in reservas[turno].indexed) {
      if (vistos.add(p)) r.addAll([for (final i in aterrizajes(turno)) (-1 - k, i)]);
    }
    return r.isEmpty ? [pasar] : r;
  }

  /// Dónde puede entrar un refuerzo: tus dos filas, o cualquier sitio con Paracaídas.
  List<int> aterrizajes(int b) => [
        for (var i = 0; i < tab.length; i++)
          if (tab[i] == 0 && !_hueco[i] && (tiene(b, Cartucho.paracaidas) || (b == 0 ? i ~/ ancho >= alto - 2 : i ~/ ancho < 2))) i
      ];

  /// Un tiro en `i`. Devuelve si hubo baja.
  bool _da(int i, List<Evento>? ev) {
    final c = tab[i];
    if (c == 0) return false;
    if (c == barril) {
      _explota(i, ev);
      return false;
    }
    if (conChaleco(c)) {
      tab[i] = c & ~_bitChaleco;
      ev?.add((Suceso.chaleco, i, i, c));
      return false;
    }
    tab[i] = 0;
    bajas[1 - bandoDe(c)]++;
    ev?.add((Suceso.muere, i, i, c));
    if (tipoDe(c) == 5 && tiene(bandoDe(c), Cartucho.matrioska)) {
      tab[i] = codigo(bandoDe(c), Ficha.torre);
      ev?.add((Suceso.llega, i, i, tab[i]));
    }
    return true;
  }

  void _explota(int i, List<Evento>? ev) {
    tab[i] = 0;
    ev?.add((Suceso.explota, i, i, barril));
    for (final (df, dk) in _todas) {
      final x = i ~/ ancho + df, y = i % ancho + dk;
      if (x < 0 || y < 0 || x >= alto || y >= ancho) continue;
      final c = tab[x * ancho + y];
      if (c == 0 || c != barril && tiene(bandoDe(c), Cartucho.piromano)) continue;
      _da(x * ancho + y, ev);
    }
  }

  void _asciende(int i, List<Evento>? ev) {
    final c = tab[i];
    if (tipoDe(c) != 1) return;
    final b = bandoDe(c), margen = tiene(b, Cartucho.ascenso) ? 1 : 0, f = i ~/ ancho;
    if (b == 0 ? f > margen : f < alto - 1 - margen) return;
    tab[i] = codigo(b, Ficha.dama, chaleco: conChaleco(c));
    ev?.add((Suceso.asciende, i, i, tab[i]));
  }

  /// El tablero después de la jugada. No cambia este.
  Arena juega(Jugada m, [List<Evento>? ev]) {
    final (a, z) = m;
    final n = copia(), yo = turno, antes = bajas[0] + bajas[1];
    var otra = false;
    if (a < 0) {
      final p = n.reservas[yo].removeAt(-1 - a);
      n.tab[z] = p;
      ev?.add((Suceso.llega, z, z, p));
      n._asciende(z, ev);
    } else if (m != pasar) {
      final c = tab[a], q = tab[z], f = fichaDe(c);
      if (q == 0) {
        n.tab[a] = 0;
        n.tab[z] = c;
        ev?.add((Suceso.mueve, a, z, c));
        n._asciende(z, ev);
      } else {
        ev?.add((Suceso.dispara, a, z, c));
        final baja = n._da(z, ev);
        if (baja) {
          if (tiene(yo, Cartucho.perforante) && (f == Ficha.torre || f == Ficha.dama)) {
            final df = (z ~/ ancho - a ~/ ancho).sign, dk = (z % ancho - a % ancho).sign, x = z ~/ ancho + df, y = z % ancho + dk;
            if (x >= 0 && y >= 0 && x < alto && y < ancho && _rival(n.tab[x * ancho + y], yo)) n._da(x * ancho + y, ev);
          }
          if (tiene(yo, Cartucho.perdigones) && f == Ficha.caballo) {
            int? mejor;
            for (final (df, dk) in _todas) {
              final x = z ~/ ancho + df, y = z % ancho + dk;
              if (x < 0 || y < 0 || x >= alto || y >= ancho) continue;
              final j = x * ancho + y, v = n.tab[j];
              if (tipoDe(v) == 1 && bandoDe(v) != yo) mejor = j;
            }
            if (mejor != null) n._da(mejor, ev);
          }
          final quieta = f == Ficha.alfil && tiene(yo, Cartucho.mira) || f == Ficha.torre && tiene(yo, Cartucho.canon);
          var en = a;
          if (!quieta && n.tab[a] != 0 && n.tab[z] == 0) {
            n.tab[z] = n.tab[a];
            n.tab[a] = 0;
            en = z;
            ev?.add((Suceso.mueve, a, z, c));
          }
          if (tiene(1 - yo, Cartucho.granada) && !_gastado(1 - yo, _granada) && n.tab[en] != 0) {
            n._gasta(1 - yo, _granada);
            ev?.add((Suceso.explota, en, en, 0));
            n._da(en, ev);
          }
          if (n.tab[en] != 0) {
            n._asciende(en, ev);
          }
          if (tiene(yo, Cartucho.doble) && !_gastado(yo, _doble)) {
            n._gasta(yo, _doble);
            otra = true;
          }
        }
      }
    }
    // Una baja vuelve a encender la mecha desde el principio; sin bajas, se consume.
    if (n.bajas[0] + n.bajas[1] > antes) {
      n.mecha = max(n.mecha, caidas == 0 ? mechaLarga : mechaCorta);
    } else if (--n.mecha <= 0) {
      for (final i in agrietadas) {
        final c = n.tab[i];
        n.tab[i] = 0;
        if (c != 0 && c != barril) n.bajas[1 - bandoDe(c)]++;
        ev?.add((Suceso.cae, i, i, c));
      }
      n.caidas = min(orden.length, caidas + trozo);
      n.mecha = mechaCorta;
    }
    final v0 = n.cuantas(0), v1 = n.cuantas(1);
    if (v0 == 0 || v1 == 0) {
      n.ganador = v0 > 0 ? 0 : (v1 > 0 ? 1 : (n.bajas[0] != n.bajas[1] ? (n.bajas[0] > n.bajas[1] ? 0 : 1) : 1 - yo));
    } else if (otra) {
      ev?.add((Suceso.otraVez, 0, 0, yo));
    } else {
      n.turno = 1 - yo;
    }
    return n;
  }

  /// Piezas de `b` que el otro podría matar si le tocara ahora.
  Set<int> amenazadas(int b) {
    final x = copia()..turno = 1 - b;
    return {for (final (a, z) in x.jugadas) if (a >= 0 && a != 99 && tab[z] != 0 && tab[z] != barril) z};
  }
}

// ---------------------------------------------------------------- Pensar

/// Cuánto piensa la app: jugadas por delante, tableros que mira y margen de error.
class Cabeza {
  const Cabeza(this.nombre, this.hondo, this.nodos, this.descuido);
  final String nombre;
  final int hondo, nodos;

  /// Se conforma con una jugada hasta este valor peor que la mejor. Nunca juega a perder.
  final double descuido;
}

const cabezas = [Cabeza('Tranquila', 1, 400, 1.6), Cabeza('Despierta', 2, 2500, .7), Cabeza('Dura', 3, 6000, .3), Cabeza('Leyenda', 5, 30000, 0)];

double _nota(Arena a) {
  if (a.ganador case final g?) return g == a.turno ? 1000 : -1000;
  var s = 0.0;
  final yo = a.turno, centro = (a.ancho - 1) / 2;
  for (var i = 0; i < a.tab.length; i++) {
    final c = a.tab[i];
    if (c == 0 || c == barril) continue;
    final f = fichaDe(c), b = bandoDe(c), fila = b == 0 ? a.alto - 1 - i ~/ a.ancho : i ~/ a.ancho;
    var v = f.valor + (conChaleco(c) ? 2.2 : 0) + .8;
    if (f == Ficha.peon) v += fila * fila * .07;
    v -= (i % a.ancho - centro).abs() * .06 - fila * .03;
    s += b == yo ? v : -v;
  }
  if (a.mecha <= 4) {
    for (final i in a.agrietadas) {
      final c = a.tab[i];
      if (c != 0 && c != barril) s += (bandoDe(c) == yo ? -1 : 1) * fichaDe(c).valor * (5 - a.mecha) * .12;
    }
  }
  for (final b in [0, 1]) {
    var v = 0.0;
    for (final p in a.reservas[b]) {
      v += fichaDe(p).valor * .75 + .4;
    }
    if (a.tiene(b, Cartucho.granada) && !a._gastado(b, Arena._granada)) v += 1.5;
    if (a.tiene(b, Cartucho.doble) && !a._gastado(b, Arena._doble)) v += 1;
    s += b == yo ? v : -v;
  }
  return s;
}

class _Busca {
  _Busca(this.tope);
  final int tope;
  int vistos = 0;

  double baja(Arena a, int hondo, double alfa, double beta) {
    vistos++;
    if (a.ganador != null) return _nota(a) * (1 + hondo * .01);
    final quieto = hondo <= 0;
    var mejor = -9999.0;
    if (quieto) {
      mejor = _nota(a);
      if (mejor >= beta || hondo < -3 || vistos > tope) return mejor;
      if (mejor > alfa) alfa = mejor;
    }
    final l = ordena(a, a.jugadas);
    for (final m in l) {
      if (quieto && (m.$1 < 0 || m == pasar || a.tab[m.$2] == 0)) break;
      final n = a.juega(m), v = n.turno == a.turno && n.ganador == null ? baja(n, hondo - 1, alfa, beta) : (n.ganador != null ? (n.ganador == a.turno ? 1000.0 + hondo : -1000.0 - hondo) : -baja(n, hondo - 1, -beta, -alfa));
      if (v > mejor) mejor = v;
      if (v > alfa) alfa = v;
      if (alfa >= beta || vistos > tope && !quieto) break;
    }
    return mejor;
  }

  /// Primero los tiros, del más valioso al menos.
  static List<Jugada> ordena(Arena a, List<Jugada> l) {
    int peso(Jugada m) => m.$1 < 0 || m == pasar || a.tab[m.$2] == 0 ? -1 : (a.tab[m.$2] == barril ? 0 : fichaDe(a.tab[m.$2]).valor * 10 - fichaDe(a.tab[m.$1]).valor);
    final con = [for (final m in l) (peso(m), m)]..sort((x, y) => y.$1 - x.$1);
    return [for (final x in con) x.$2];
  }
}

/// La jugada que elige la app.
Jugada piensa(Arena a, Cabeza c, Random z) {
  final l = _Busca.ordena(a, a.jugadas..shuffle(z));
  if (l.length == 1) return l.first;
  final b = _Busca(c.nodos);
  var notas = <(double, Jugada)>[for (final m in l) (0, m)];
  for (var h = 1; h <= c.hondo; h++) {
    final r = <(double, Jugada)>[];
    var alfa = -9999.0;
    for (final (_, m) in notas) {
      // Con margen de error hace falta la nota exacta de cada jugada, no solo la de la mejor.
      final n = a.juega(m), corte = alfa - c.descuido - .01;
      final v = n.ganador != null ? (n.ganador == a.turno ? 2000.0 : -2000.0) : (n.turno == a.turno ? b.baja(n, h - 1, corte, 9999) : -b.baja(n, h - 1, -9999, -corte));
      if (b.vistos > c.nodos && h > 1) break;
      r.add((v, m));
      if (v > alfa) alfa = v;
    }
    if (r.length < notas.length && h > 1) break;
    r.sort((x, y) => y.$1.compareTo(x.$1));
    notas = r;
    if (notas.first.$1 >= 900) break;
  }
  final buenas = [for (final x in notas) if (x.$1 >= notas.first.$1 - c.descuido) x.$2];
  return notas.first.$1 >= 900 ? notas.first.$2 : buenas[z.nextInt(buenas.length)];
}

// ---------------------------------------------------------------- Montar un tablero

/// Coloca los dos ejércitos: peones delante, el resto detrás. El bando 1, arriba.
Arena monta(int ancho, int alto, List<List<Ficha>> ejercitos, List<List<Ficha>> reservas, List<int> cartas, int barriles, Random z, {int empieza = 0}) {
  final tab = Uint8List(ancho * alto), res = <List<int>>[[], []];
  for (final b in [0, 1]) {
    int en(int fila, int k) => (b == 0 ? alto - 1 - fila : fila) * ancho + k;
    // Del centro hacia fuera.
    final cols = [for (var k = 0; k < ancho; k++) k]..sort((x, y) => (2 * x - ancho + 1).abs().compareTo((2 * y - ancho + 1).abs()));
    final delante = [for (final k in cols) en(1, k)], detras = [for (final k in cols) en(0, k)];
    final e = [...ejercitos[b]]..sort((x, y) => y.valor - x.valor);
    for (final f in e) {
      final l = f == Ficha.peon ? (delante.isNotEmpty ? delante : detras) : (detras.isNotEmpty ? detras : delante);
      if (l.isEmpty) {
        res[b].add(codigo(b, f));
      } else {
        tab[l.removeAt(0)] = codigo(b, f);
      }
    }
    res[b].addAll([for (final f in reservas[b]) codigo(b, f), if (cartas[b] & Cartucho.reclutas.bit != 0) ...[codigo(b, Ficha.peon), codigo(b, Ficha.peon)]]);
    if (cartas[b] & Cartucho.chaleco.bit != 0) {
      final l = [for (var i = 0; i < tab.length; i++) if (tab[i] == codigo(b, Ficha.peon)) i];
      for (final i in l) {
        tab[i] |= _bitChaleco;
      }
    }
  }
  // Barriles repartidos en espejo, para que no favorezcan a nadie.
  final medio = [for (var i = 2 * ancho; i < (alto / 2).ceil() * ancho; i++) if (tab[i] == 0) i]..shuffle(z);
  for (final i in medio.take((barriles + 1) ~/ 2)) {
    tab[i] = barril;
    if (barriles > 1) tab[ancho * alto - 1 - i] = barril;
  }
  for (final b in [0, 1]) {
    if (cartas[b] & Cartucho.piromano.bit == 0) continue;
    final f = b == 0 ? 2 : alto - 3, l = [for (var k = 0; k < ancho; k++) if (tab[f * ancho + k] == 0) f * ancho + k]..shuffle(z);
    for (final i in l.take(1)) {
      tab[i] = barril;
    }
  }
  double lejos(int i) => max((i % ancho - (ancho - 1) / 2).abs() / ancho, (i ~/ ancho - (alto - 1) / 2).abs() / alto);
  final azar = [for (var i = 0; i < tab.length; i++) z.nextDouble() * .12];
  final orden = [for (var i = 0; i < tab.length; i++) i]..sort((x, y) => (lejos(y) + azar[y]).compareTo(lejos(x) + azar[x]));
  return Arena(ancho, alto, tab, orden, cartas: [...cartas], reservas: res, turno: empieza);
}

// ---------------------------------------------------------------- Partida

enum Fase { coloca, juega, tienda, fin }

class Jefe {
  const Jefe(this.nombre, this.frase, this.ejercito, this.cartuchos, this.barriles);
  final String nombre, frase;
  final List<Ficha> ejercito;
  final List<Cartucho> cartuchos;
  final int barriles;
}

const _p = Ficha.peon, _c = Ficha.caballo, _a = Ficha.alfil, _t = Ficha.torre, _d = Ficha.dama, _r = Ficha.rey;

/// Dos por zona; en cada asalto toca uno. Así no se repite siempre la misma partida.
const jefes = [
  [Jefe('Los Mellizos', 'Donde cae uno, cae otro.', [_p, _p, _p, _c, _c], [Cartucho.perdigones], 0), Jefe('El Abuelo', 'He enterrado a mejores reyes que tú.', [_p, _p, _p, _r, _t], [Cartucho.pistolero], 0)],
  [Jefe('Mecha Corta', 'Me encanta el olor a pólvora.', [_p, _p, _p, _c, _a, _t], [Cartucho.piromano, Cartucho.granada], 2), Jefe('La Tuerta', 'No me hace falta moverme.', [_p, _p, _p, _a, _a, _t], [Cartucho.mira, Cartucho.chaleco], 1)],
  [Jefe('La Viuda', 'Me vestí de negro para tu entierro.', [_p, _p, _p, _p, _a, _t, _d], [Cartucho.matrioska, Cartucho.granada], 1), Jefe('El Tren', 'Próxima parada: el suelo.', [_p, _p, _p, _p, _c, _t, _t], [Cartucho.perforante, Cartucho.doble, Cartucho.chaleco], 0)],
];
const zonas = ['La cantina', 'La mina', 'La estación'];
const dificultades = ['Suave', 'Normal', 'Dura', 'Leyenda'];

/// Ancho, alto, puntos del rival y barriles de cada tablero. Los jefes traen lo suyo.
const tableros = [(5, 5, 8, 0), (5, 6, 10, 1), (5, 6, 0, 0), (5, 6, 14, 2), (6, 6, 16, 2), (6, 6, 0, 0), (6, 6, 19, 2), (6, 7, 22, 2), (6, 7, 0, 0)];
const inicial = [_p, _p, _p, _c, _a, _t];
const salidaDuelo = [_p, _p, _p, _c, _a, _t];

/// Peso de cada figura en la máquina.
const _bombo = [_p, _p, _p, _c, _c, _c, _c, _a, _a, _a, _a, _t, _t, _t, _d, _r, _r];

class Partida {
  Partida._(this.duelo, this.personas, this.nivel, this.semilla) : dinero = 4;

  /// Dos personas, o una contra la app. Gana quien llega a tres rondas.
  Partida.duelo({required int personas, int nivel = 1, int? semilla}) : this._base(true, personas, nivel, semilla);

  /// Nueve tableros seguidos contra la app.
  Partida.asalto({int nivel = 1, int? semilla}) : this._base(false, 1, nivel, semilla);
  Partida._base(this.duelo, this.personas, this.nivel, int? s)
      : semilla = s ?? Random().nextInt(1 << 30),
        dinero = 4 {
    ejercitos = [
      [...duelo ? salidaDuelo : inicial],
      [...duelo ? salidaDuelo : const <Ficha>[]]
    ];
    prepara();
  }

  factory Partida.deJson(Map<String, dynamic> j) {
    List<List<Ficha>> f(String k) => [for (final l in j[k] as List) [for (final x in l as List) Ficha.values[x as int]]];
    return Partida._(j['duelo'] as bool, j['personas'] as int, j['nivel'] as int, j['semilla'] as int)
      ..ejercitos = f('ejercitos')
      ..reservas = f('reservas')
      ..cartuchos = [for (final l in j['cartuchos'] as List) [for (final x in l as List) Cartucho.values[x as int]]]
      ..caidos = f('caidos')
      ..victorias = (j['victorias'] as List).cast<int>().toList()
      ..ronda = j['ronda'] as int
      ..tiradas = j['tiradas'] as int
      ..dinero = j['dinero'] as int
      ..fase = Fase.values[j['fase'] as int]
      ..quien = j['quien'] as int
      .._ultimo = j['ultimo'] as int
      .._colocados = j['colocados'] as int
      ..premios = [for (final x in j['premios'] as List) x as int]
      ..salida = [for (final x in j['salida'] as List) Ficha.values[x as int]]
      ..oferta = [for (final x in j['oferta'] as List) Cartucho.values[x as int]]
      ..arena = Arena.deJson(j['arena'] as Map<String, dynamic>);
  }
  Map<String, dynamic> aJson() {
    List<List<int>> f(List<List<Enum>> l) => [for (final x in l) [for (final y in x) y.index]];
    return {'duelo': duelo, 'personas': personas, 'nivel': nivel, 'semilla': semilla, 'ejercitos': f(ejercitos), 'reservas': f(reservas), 'cartuchos': f(cartuchos), 'caidos': f(caidos), 'victorias': victorias, 'ronda': ronda, 'tiradas': tiradas, 'dinero': dinero, 'fase': fase.index, 'quien': quien, 'ultimo': _ultimo, 'colocados': _colocados, 'premios': premios, 'salida': [for (final f in salida) f.index], 'oferta': [for (final c in oferta) c.index], 'arena': arena.aJson()};
  }

  final bool duelo;
  final int personas, nivel, semilla;
  late List<List<Ficha>> ejercitos;
  List<List<Ficha>> reservas = [[], []], caidos = [[], []];
  List<List<Cartucho>> cartuchos = [[], []];
  List<int> victorias = [0, 0];
  int ronda = 0, tiradas = 0, dinero;
  Fase fase = Fase.coloca;

  /// A quién le toca colocar o comprar.
  int quien = 0;

  /// Lo que puede llevarse gratis quien está en la tienda: [tiradas de máquina, cartuchos].
  List<int> premios = [0, 0];
  List<Cartucho> oferta = [];

  /// Figuras que ha sacado la máquina y aún no se han recogido.
  List<Ficha> salida = [];
  late Arena arena;

  /// El azar depende de la semilla y de cuántas veces se ha usado: al reanudar, sale lo mismo.
  Random get _z => Random(semilla + 7919 * ronda + 104729 * tiradas++);
  bool persona(int b) => b == 0 || personas == 2;
  static const rondasDuelo = 3;
  bool get esJefe => !duelo && ronda % 3 == 2;
  Jefe get jefe => jefes[ronda ~/ 3][Random(semilla + ronda).nextInt(2)];
  String get zona => zonas[min(2, ronda ~/ 3)];

  /// Quién ha ganado todo, si se ha acabado.
  int? get campeon => fase != Fase.fin ? null : (duelo ? (victorias[0] >= rondasDuelo ? 0 : 1) : arena.ganador);

  /// La app piensa más según la dificultad y, en el asalto, un poco más cada zona.
  Cabeza get cabeza {
    if (duelo) return cabezas[nivel];
    final c = cabezas[nivel], zona = ronda ~/ 3, s = nivel < 3 ? cabezas[nivel + 1] : c;
    return zona == 0 ? c : Cabeza(c.nombre, zona == 2 && nivel > 0 ? s.hondo : c.hondo, zona == 2 ? s.nodos : c.nodos, c.descuido - (c.descuido - s.descuido) * zona / 2);
  }

  void prepara() {
    final z = _z;
    if (duelo) {
      arena = monta(5, 6, ejercitos, reservas, [for (final l in cartuchos) mascara(l)], ronda == 0 ? 1 : z.nextInt(3), z, empieza: ronda == 0 ? z.nextInt(2) : 1 - _ultimo);
    } else {
      final (w, h, puntos, barriles) = tableros[ronda];
      final e = esJefe ? [...jefe.ejercito] : _rival(z, puntos + extraRival[nivel]);
      if (esJefe && nivel == 3) e.add(_c);
      cartuchos[1] = esJefe ? [...jefe.cartuchos] : (nivel >= 2 && ronda > 2 ? [Cartucho.values.where((c) => sirve(c, e) && c != Cartucho.ultimo).elementAt(z.nextInt(7))] : []);
      arena = monta(w, h, [ejercitos[0], e], [reservas[0], const []], [for (final l in cartuchos) mascara(l)], esJefe ? jefe.barriles : barriles, z);
    }
    fase = Fase.coloca;
    quien = duelo && personas == 2 ? 1 - arena.turno : 0;
    _colocados = 0;
  }

  static const extraRival = [-2, 0, 0, -1];
  int _ultimo = 0, _colocados = 0;

  /// Ejército al azar que suma unos puntos, siempre con al menos dos peones.
  static List<Ficha> _rival(Random z, int puntos) {
    final e = <Ficha>[_p, _p];
    var q = puntos - 2;
    while (q > 0 && e.length < 9) {
      final op = [for (final f in Ficha.values) if (f.valor <= q && (f != _d || puntos > 15 && !e.contains(_d)) && (f != _r || !e.contains(_r)) && (f != _p || q < 3 || e.where((x) => x == _p).length < 4)) f];
      if (op.isEmpty) break;
      final f = op[z.nextInt(op.length)];
      e.add(f);
      q -= f.valor;
    }
    return e;
  }

  static int mascara(List<Cartucho> l) => l.fold(0, (m, c) => m | c.bit);
  static bool sirve(Cartucho c, List<Ficha> e) => c.para.isEmpty || c.para.any(e.contains);

  /// Cambia de sitio dos casillas de tus dos filas antes de empezar.
  bool intercambia(int a, int b) {
    bool mia(int i) => (quien == 0 ? i ~/ arena.ancho >= arena.alto - 2 : i ~/ arena.ancho < 2) && arena.tab[i] != barril;
    if (fase != Fase.coloca || !mia(a) || !mia(b)) return false;
    final t = arena.tab[a];
    arena.tab[a] = arena.tab[b];
    arena.tab[b] = t;
    return true;
  }

  void listo() {
    if (duelo && personas == 2 && ++_colocados < 2) {
      quien = 1 - quien;
    } else {
      fase = Fase.juega;
    }
  }

  /// Cierra la ronda cuando alguien ha ganado: reparte premios y abre la tienda.
  void cierra() {
    final g = arena.ganador!;
    _ultimo = g;
    victorias[g]++;
    if (duelo) {
      if (victorias[g] >= rondasDuelo) {
        fase = Fase.fin;
        return;
      }
      // Quien pierde elige primero y se lleva más: así la partida sigue viva.
      _abre(1 - g);
      _abreParaApp();
    } else {
      if (g == 1 || ronda == tableros.length - 1) {
        fase = Fase.fin;
        return;
      }
      _bajas();
      dinero += 5 + ronda ~/ 3 + (cartuchos[0].contains(Cartucho.botin) ? arena.bajas[0] : 0);
      final era = esJefe;
      _abre(0);
      // Cada jefe deja un cartucho gratis.
      premios = [0, era ? 1 : 0];
    }
  }

  /// Las piezas muertas pasan a la enfermería. Un peón ascendido vuelve como peón.
  void _bajas() {
    final vivas = [for (final c in arena.tab) if (c != 0 && c != barril && bandoDe(c) == 0) fichaDe(c), for (final c in arena.reservas[0]) fichaDe(c)], antes = [...ejercitos[0], ...reservas[0]];
    final quedan = <Ficha>[];
    for (final f in antes) {
      if (vivas.remove(f)) {
        quedan.add(f);
      } else if (f == _p && vivas.where((x) => x == _d).length > antes.where((x) => x == _d).length - quedan.where((x) => x == _d).length) {
        vivas.remove(_d);
        quedan.add(f);
      } else {
        caidos[0].add(f);
      }
    }
    reservas[0] = [];
    ejercitos[0] = quedan;
    _reparte(0);
  }

  static const maxTablero = 9;
  void _reparte(int b) {
    while (ejercitos[b].length > maxTablero && reservas[b].length < maxReserva) {
      ejercitos[b].sort((x, y) => x.valor - y.valor);
      reservas[b].add(ejercitos[b].removeAt(0));
    }
  }

  void _abre(int b) {
    fase = Fase.tienda;
    quien = b;
    premios = b == _ultimo ? [1, 0] : [1, 1];
    baraja();
  }

  /// Tres cartuchos que sirvan a tu ejército y que no tengas.
  void baraja() {
    final todas = [...ejercitos[quien], ...reservas[quien]];
    oferta = ([for (final c in Cartucho.values) if (!cartuchos[quien].contains(c) && sirve(c, todas) && !(duelo && c == Cartucho.botin)) c]..shuffle(_z)).take(3).toList();
  }

  static const precioTirada = 3, precioBaraja = 1;
  static int precio(Cartucho c) => const {Cartucho.doble: 6, Cartucho.perforante: 6, Cartucho.granada: 6, Cartucho.mira: 4, Cartucho.canon: 5, Cartucho.ascenso: 4, Cartucho.ultimo: 4, Cartucho.botin: 4, Cartucho.pistolero: 4}[c] ?? 5;
  static int cura(Ficha f) => f == _p ? 1 : (f == _d ? 3 : 2);

  bool get hayTirada => salida.isEmpty && (premios[0] > 0 || !duelo && dinero >= precioTirada);
  bool hayCartucho(Cartucho c) => cartuchos[quien].length < maxCartuchos && (premios[1] > 0 || !duelo && dinero >= precio(c));

  /// Tira de la palanca: tres figuras. Con tres iguales te llevas dos; si no, eliges una.
  void tira() {
    if (premios[0] > 0) {
      premios[0]--;
    } else {
      dinero -= precioTirada;
    }
    final z = _z;
    // Uno de cada nueve intentos es un premio gordo; los demás salen del bombo.
    salida = z.nextInt(9) == 0 ? List.filled(3, _bombo[z.nextInt(14)]) : [for (var i = 0; i < 3; i++) _bombo[z.nextInt(_bombo.length)]];
  }

  bool get gordo => salida.isNotEmpty && salida.toSet().length == 1;
  void elige(int i) {
    recibe(gordo ? salida.take(2) : [salida[i]]);
    salida = [];
  }

  bool get lleno => ejercitos[quien].length + reservas[quien].length >= maxTablero + maxReserva;
  void recibe(Iterable<Ficha> l) {
    for (final f in l) {
      if (lleno) {
        // Sin sitio, la nueva sustituye a la de menos valor, si mejora.
        final e = ejercitos[quien]..sort((x, y) => x.valor - y.valor);
        if (e.first.valor >= f.valor) continue;
        e[0] = f;
      } else {
        ejercitos[quien].add(f);
        _reparte(quien);
      }
    }
  }

  void compra(Cartucho c) {
    if (premios[1] > 0) {
      premios[1]--;
    } else {
      dinero -= precio(c);
    }
    cartuchos[quien].add(c);
    oferta.remove(c);
  }

  void tiraCartucho(Cartucho c) {
    cartuchos[quien].remove(c);
    if (!duelo) dinero += 2;
  }

  void rebaraja() {
    dinero -= precioBaraja;
    baraja();
  }

  void curar(int i) {
    dinero -= cura(caidos[0][i]);
    recibe([caidos[0].removeAt(i)]);
  }

  /// Pasa una pieza del tablero al banquillo o al revés.
  bool cambia(Ficha f, {required bool alBanquillo}) {
    final (de, a, tope) = alBanquillo ? (ejercitos[quien], reservas[quien], maxReserva) : (reservas[quien], ejercitos[quien], maxTablero);
    if (a.length >= tope || alBanquillo && de.length < 2 || !de.remove(f)) return false;
    a.add(f);
    return true;
  }

  /// Sale de la tienda. En un duelo pasa a la otra persona; si es la app, compra sola.
  void sigue() {
    if (duelo && quien != _ultimo) {
      _abre(_ultimo);
      if (!persona(quien)) {
        compraSola(_z);
        sigue();
      }
      return;
    }
    ronda++;
    prepara();
  }

  /// La compra de la app: lo gratis, lo mejor que salga y, en el asalto, mientras haya dinero.
  void compraSola(Random z) {
    for (var i = 0; i < 12; i++) {
      final op = <void Function()>[
        if (hayTirada)
          () {
            tira();
            elige(salida.indexOf(salida.reduce((x, y) => y.valor > x.valor ? y : x)));
          },
        for (final c in oferta) if (hayCartucho(c)) () => compra(c),
      ];
      final herido = quien == 0 && !duelo ? caidos[0].indexWhere((f) => cura(f) <= dinero) : -1;
      if (herido >= 0) {
        curar(herido);
      } else if (op.isEmpty) {
        return;
      } else {
        op[z.nextInt(op.length)]();
      }
    }
  }

  /// En un duelo contra la app, si pierde ella le toca comprar primero.
  void _abreParaApp() {
    if (fase == Fase.tienda && !persona(quien)) {
      compraSola(_z);
      sigue();
    }
  }
}
