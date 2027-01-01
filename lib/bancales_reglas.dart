/// Bancales: el go en una montaña que se mueve. Las reglas y el rival, sin pantallas.
///
/// Es go: se pone una piedra por turno, un grupo sin aire se captura y gana quien se queda con más terreno.
/// Cambian dos cosas. Lo alto vale más: 1, 2 o 3 puntos. Y dos casillas con un cortado entre ellas (dos niveles de diferencia) no se tocan.
library;

import 'dart:math';
import 'dart:typed_data';

const vacia = 0, negra = 1, blanca = 2, pena = 3;
const alturas = ['valle', 'ladera', 'cumbre'];

/// Lo que suma una casilla de esa altura.
int vale(int altura) => altura + 1;

/// Agua con la que se empieza y la que da pisar un manantial. Cada piedra capturada da 1.
const aguaInicial = 3, aguaManantial = 2, maxCartas = 4;

/// Las cartas: una por turno, antes de la piedra, y cada una una vez por partida.
enum Carta {
  alzar('Alzar', 2, 'Sube un nivel una zona de 2 × 2.', 'Sube un nivel una zona de 3 × 3.'),
  hundir('Hundir', 2, 'Baja un nivel una zona de 2 × 2.', 'Baja un nivel una zona de 3 × 3.'),
  niebla('Niebla', 1, 'El rival no puede poner en una zona de 3 × 3 en su próximo turno.', 'El rival no puede poner en una zona de 3 × 3 durante dos turnos.'),
  roca('Peña', 3, 'Cae una peña en una casilla vacía: no da aire ni puntos.', 'Lo mismo, por 2 de agua.'),
  viento('Viento', 2, 'Empuja una piedra rival suelta a una casilla vacía de al lado.', 'Lo mismo, por 1 de agua.'),
  raiz('Raíz', 2, 'No pueden capturar ese grupo tuyo en el próximo turno.', 'No pueden capturar ese grupo tuyo durante dos turnos.'),
  doble('Doble', 4, 'Pones dos piedras en este turno. La segunda no puede capturar.', 'Lo mismo, por 3 de agua.'),
  cambio('Cambio', 4, 'Una piedra rival suelta pasa a ser tuya.', 'Lo mismo, por 3 de agua.');

  const Carta(this.nombre, this._coste, this._texto, this._mejor);
  final String nombre, _texto, _mejor;
  final int _coste;
  bool get _abarata => const {roca, viento, doble, cambio}.contains(this);

  /// Las que tienen que apuntar a dos sitios: a quién y hacia dónde.
  bool get dosToques => this == viento;
}

/// Una carta en la mano, mejorada o no.
class Naipe {
  const Naipe(this.carta, [this.mejor = false]);
  final Carta carta;
  final bool mejor;
  String get nombre => mejor ? '${carta.nombre} +' : carta.nombre;
  String get texto => mejor ? carta._mejor : carta._texto;
  int get coste => carta._coste - (mejor && carta._abarata ? 1 : 0);
  int get codigo => carta.index * 2 + (mejor ? 1 : 0);
  static Naipe de(int x) => Naipe(Carta.values[x ~/ 2], x.isOdd);
}

/// Lo que se hace: poner (`carta` -1) en `a`, pasar (`a` -1) o jugar la carta número `carta` de la mano sobre `a` (y `b`).
typedef Jugada = (int carta, int a, int b);
const Jugada pasar = (-1, -1, -1);
Jugada poner(int i) => (-1, i, -1);

class Monte {
  Monte(this.n, List<int> alto, {List<int>? tab, Set<int>? fuentes, List<List<Naipe>>? manos, this.extra = 0})
      : alto = Uint8List.fromList(alto),
        tab = Uint8List.fromList(tab ?? List.filled(n * n, 0)),
        fuentes = {...?fuentes},
        manos = [for (final l in manos ?? const [<Naipe>[], <Naipe>[]]) [...l]] {
    _mide();
  }

  /// Casillas de lado.
  final int n;
  final Uint8List alto, tab;

  /// Los manantiales que nadie ha pisado.
  final Set<int> fuentes;

  /// Las cartas que le quedan a cada cual.
  final List<List<Naipe>> manos;

  /// Lo que se le da a quien juega segundo por salir después. Con medio punto, no hay empates.
  final double extra;

  List<int> agua = [aguaInicial, aguaInicial], presas = [0, 0];
  int turno = 0, ko = -1, pases = 0, hechas = 0, ultima = -1;

  /// Si ya ha jugado carta en este turno, y cuántas piedras le quedan por poner en él.
  bool jugada = false;
  int quedan = 1;

  /// Dónde hay niebla, a quién estorba y cuántos turnos suyos dura.
  Set<int> niebla = {};
  int nieblaDe = -1, nieblaDura = 0;

  /// La piedra cuyo grupo no se puede capturar, y cuántos turnos del rival dura.
  int raiz = -1, raizDura = 0;

  /// Las posiciones que ya han salido: ninguna se repite.
  Set<String> vistas = {};

  /// Las vecinas de cada casilla, cuatro por casilla; -1 si no hay o si las separa un cortado.
  late Int16List veci;

  bool get acabada => pases >= 2;
  int get total => n * n;

  /// Las de al lado en el tablero, haya cortado o no.
  List<int> lados(int i) => [if (i >= n) i - n, if (i % n < n - 1) i + 1, if (i < n * (n - 1)) i + n, if (i % n > 0) i - 1];
  bool cortado(int i, int j) => (alto[i] - alto[j]).abs() > 1;
  Iterable<int> vecinas(int i) => [for (var k = i * 4; k < i * 4 + 4; k++) if (veci[k] >= 0) veci[k]];

  void _mide() {
    veci = Int16List(total * 4)..fillRange(0, total * 4, -1);
    for (var i = 0; i < total; i++) {
      var k = i * 4;
      for (final j in lados(i)) {
        if (!cortado(i, j) && tab[i] != pena && tab[j] != pena) veci[k++] = j;
      }
    }
  }

  Monte copia() => Monte(n, alto, tab: tab, fuentes: fuentes, manos: manos, extra: extra)
    ..agua = [...agua]
    ..presas = [...presas]
    ..turno = turno
    ..ko = ko
    ..pases = pases
    ..hechas = hechas
    ..ultima = ultima
    ..jugada = jugada
    ..quedan = quedan
    .._esDoble = _esDoble
    ..niebla = {...niebla}
    ..nieblaDe = nieblaDe
    ..nieblaDura = nieblaDura
    ..raiz = raiz
    ..raizDura = raizDura
    ..vistas = {...vistas};

  /// El grupo de una piedra y las casillas por las que respira.
  (Set<int>, Set<int>) grupo(int i) {
    final c = tab[i], g = {i}, aire = <int>{}, cola = [i];
    while (cola.isNotEmpty) {
      for (final j in vecinas(cola.removeLast())) {
        if (tab[j] == vacia) {
          aire.add(j);
        } else if (tab[j] == c && g.add(j)) {
          cola.add(j);
        }
      }
    }
    return (g, aire);
  }

  /// Las piedras de un color que se han quedado sin aire.
  Set<int> _sinAire(int c) {
    final fuera = <int>{}, vistos = <int>{};
    for (var i = 0; i < total; i++) {
      if (tab[i] != c || vistos.contains(i)) continue;
      final (g, a) = grupo(i);
      vistos.addAll(g);
      if (a.isEmpty) fuera.addAll(g);
    }
    return fuera;
  }

  /// Las que cayeron en la última jugada.
  Set<int> caidas = {};

  void _quita(Set<int> l, int quien) {
    caidas = {...l};
    for (final i in l) {
      tab[i] = vacia;
    }
    presas[quien] += l.length;
    agua[quien] += l.length;
    if (l.contains(raiz)) raiz = -1;
  }

  /// Una letra por casilla: esto se guarda y viaja al otro móvil.
  String get _clave => '$turno${String.fromCharCodes([for (var i = 0; i < total; i++) 65 + tab[i] + 4 * alto[i]])}';

  /// La zona de una carta que toca varias casillas, desde la que se señala.
  List<int> zona(Naipe x, int i) {
    final f = i ~/ n, c = i % n;
    List<int> caja(int a, int b) => [for (var y = f + a; y <= f + b; y++) for (var k = c + a; k <= c + b; k++) if (y >= 0 && y < n && k >= 0 && k < n) y * n + k];
    if (x.carta == Carta.niebla) return caja(-1, 1);
    if (x.carta != Carta.alzar && x.carta != Carta.hundir) return [i];
    if (x.mejor) return caja(-1, 1);
    // De 2 × 2: la casilla y las de abajo a la derecha, sin salirse nunca.
    final y = min(f, n - 2), k = min(c, n - 2);
    return [for (final a in [0, 1]) for (final b in [0, 1]) (y + a) * n + k + b];
  }

  /// Por qué no se puede, o nulo si se puede.
  String? pega(Jugada m) => _hace(copia(), m);
  bool puede(Jugada m) => pega(m) == null;

  /// Hace la jugada, que tiene que poderse. Devuelve las piedras capturadas.
  Set<int> juega(Jugada m) {
    final pega = _hace(this, m);
    if (pega != null) throw StateError(pega);
    return caidas;
  }

  static String? _hace(Monte a, Jugada m) {
    a.caidas = {};
    if (a.acabada) return 'La partida ha acabado.';
    return m.$1 >= 0 ? _carta(a, m) : m.$2 < 0 ? _pasa(a) : _pone(a, m.$2);
  }

  static String? _pasa(Monte a) {
    a
      ..pases += 1
      ..ko = -1
      ..ultima = -1;
    a._acabaTurno();
    return null;
  }

  static String? _pone(Monte a, int i) {
    final yo = a.turno + 1, el = 3 - yo;
    if (a.tab[i] == pena) return 'Ahí hay una peña.';
    if (a.tab[i] != vacia) return 'Ahí ya hay una piedra.';
    if (a.niebla.contains(i) && a.nieblaDe == a.turno) return 'La niebla no te deja poner ahí en este turno.';
    if (i == a.ko) return 'Esa piedra te la acaban de quitar: juega antes en otro sitio.';
    a.tab[i] = yo;
    final caen = <int>{};
    for (final j in a.vecinas(i)) {
      if (a.tab[j] != el || caen.contains(j)) continue;
      final (g, aire) = a.grupo(j);
      if (aire.isEmpty) caen.addAll(g);
    }
    if (caen.contains(a.raiz) && a.raizDura > 0) return 'Ese grupo ha echado raíces: ahora no se puede capturar.';
    if (caen.isNotEmpty && a.jugada && a.quedan == 1 && a._esDoble) return 'La segunda piedra de Doble no puede capturar.';
    a._quita(caen, a.turno);
    final (g, aire) = a.grupo(i);
    if (aire.isEmpty) return 'Ahí tu piedra no tendría aire.';
    a.ko = caen.length == 1 && g.length == 1 && aire.length == 1 ? caen.first : -1;
    if (a.fuentes.remove(i)) a.agua[a.turno] += aguaManantial;
    a
      ..ultima = i
      ..pases = 0
      ..hechas += 1
      ..quedan -= 1;
    if (a.quedan == 0) {
      a._acabaTurno();
      if (!a.vistas.add(a._clave)) return 'El tablero quedaría como ya ha estado: juega en otro sitio.';
    }
    return null;
  }

  bool _esDoble = false;

  void _acabaTurno() {
    if (nieblaDe == turno && --nieblaDura <= 0) {
      niebla = {};
      nieblaDe = -1;
    }
    // La raíz protege de quien acaba de jugar, que es el rival de su dueño.
    if (raiz >= 0 && tab[raiz] == 2 - turno && --raizDura <= 0) raiz = -1;
    turno = 1 - turno;
    jugada = false;
    _esDoble = false;
    quedan = 1;
  }

  /// Si esa piedra rival está sola.
  bool suelta(int i) => tab[i] == 2 - turno && grupo(i).$1.length == 1;

  static String? _carta(Monte a, Jugada m) {
    final (k, i, j) = m;
    final yo = a.turno + 1, el = 3 - yo;
    if (k >= a.manos[a.turno].length) return 'Esa carta ya se ha jugado.';
    final x = a.manos[a.turno][k];
    if (a.jugada) return 'Solo una carta por turno.';
    if (a.agua[a.turno] < x.coste) return 'Te falta agua: cuesta ${x.coste}.';
    if (x.carta != Carta.doble && (i < 0 || i >= a.total)) return 'Elige dónde.';
    switch (x.carta) {
      case Carta.alzar || Carta.hundir:
        final sube = x.carta == Carta.alzar ? 1 : -1, l = [for (final c in a.zona(x, i)) if (a.alto[c] + sube >= 0 && a.alto[c] + sube < alturas.length) c];
        if (l.isEmpty) return sube > 0 ? 'Ahí ya está todo en lo más alto.' : 'Ahí ya está todo en lo más bajo.';
        for (final c in l) {
          a.alto[c] += sube;
        }
      case Carta.niebla:
        a
          ..niebla = {...a.zona(x, i)}
          ..nieblaDe = 1 - a.turno
          ..nieblaDura = x.mejor ? 2 : 1;
      case Carta.roca:
        if (a.tab[i] != vacia) return 'Tiene que ser una casilla vacía.';
        a.tab[i] = pena;
        a.fuentes.remove(i);
      case Carta.viento:
        if (!a.suelta(i)) return 'Tiene que ser una piedra rival suelta.';
        if (j < 0 || !a.vecinas(i).contains(j) || a.tab[j] != vacia) return 'Solo a una casilla vacía de al lado, sin cortado.';
        a.tab[i] = vacia;
        a.tab[j] = el;
      case Carta.raiz:
        if (a.tab[i] != yo) return 'Tiene que ser un grupo tuyo.';
        a
          ..raiz = i
          ..raizDura = x.mejor ? 2 : 1;
      case Carta.doble:
        a
          ..quedan = 2
          .._esDoble = true;
      case Carta.cambio:
        if (!a.suelta(i)) return 'Tiene que ser una piedra rival suelta.';
        a.tab[i] = yo;
    }
    a.agua[a.turno] -= x.coste;
    a.manos[a.turno].removeAt(k);
    a
      ..jugada = true
      ..ko = -1
      .._mide();
    final caen = a._sinAire(el);
    if (a.raizDura > 0 && a.raiz >= 0 && a.tab[a.raiz] == el) caen.removeAll(a.grupo(a.raiz).$1);
    a._quita(caen, a.turno);
    if (a._sinAire(yo).isNotEmpty) return 'Dejaría sin aire a tus propias piedras.';
    return null;
  }

  /// De quién es cada casilla ahora: 1, 2 o 0 si está en disputa. Lo vacío es de quien lo rodea del todo.
  List<int> dueno() {
    final r = List.filled(total, 0), vistos = <int>{};
    for (var i = 0; i < total; i++) {
      if (tab[i] == negra || tab[i] == blanca) r[i] = tab[i];
      if (tab[i] != vacia || !vistos.add(i)) continue;
      final zona = [i], toca = <int>{};
      for (var k = 0; k < zona.length; k++) {
        for (final j in vecinas(zona[k])) {
          if (tab[j] == vacia) {
            if (vistos.add(j)) zona.add(j);
          } else {
            toca.add(tab[j]);
          }
        }
      }
      if (toca.length == 1) {
        for (final j in zona) {
          r[j] = toca.first;
        }
      }
    }
    return r;
  }

  /// Los puntos de cada cual con esos dueños.
  List<double> puntos([List<int>? de]) {
    final d = de ?? dueno(), r = [0.0, extra];
    for (var i = 0; i < total; i++) {
      if (d[i] > 0) r[d[i] - 1] += vale(alto[i]);
    }
    return r;
  }

  Map<String, dynamic> aJson() => {
        'n': n, 'alto': [...alto], 'tab': [...tab], 'fuentes': [...fuentes], 'manos': [for (final l in manos) [for (final x in l) x.codigo]], 'extra': extra, 'agua': agua, 'presas': presas,
        'num': [turno, ko, pases, hechas, ultima, jugada ? 1 : 0, quedan, _esDoble ? 1 : 0, nieblaDe, nieblaDura, raiz, raizDura], 'niebla': [...niebla], 'vistas': [...vistas],
      };
  factory Monte.deJson(Map<String, dynamic> j) {
    List<int> l(Object? x) => (x! as List).cast<int>().toList();
    final k = l(j['num']);
    return Monte(j['n'] as int, l(j['alto']), tab: l(j['tab']), fuentes: {...l(j['fuentes'])}, manos: [for (final x in j['manos'] as List) [for (final c in l(x)) Naipe.de(c)]], extra: (j['extra'] as num).toDouble())
      ..agua = l(j['agua'])
      ..presas = l(j['presas'])
      ..turno = k[0]
      ..ko = k[1]
      ..pases = k[2]
      ..hechas = k[3]
      ..ultima = k[4]
      ..jugada = k[5] == 1
      ..quedan = k[6]
      .._esDoble = k[7] == 1
      ..nieblaDe = k[8]
      ..nieblaDura = k[9]
      ..raiz = k[10]
      ..raizDura = k[11]
      ..niebla = {...l(j['niebla'])}
      ..vistas = {...(j['vistas'] as List).cast<String>()};
  }
}

// ---------------------------------------------------------------- El terreno

/// Una montaña de `n` de lado, igual para los dos: girada media vuelta, es la misma. `lomas` es cuántas subidas hay a cada lado.
List<int> terreno(int n, int lomas, Random z, {bool cortados = true}) {
  if (lomas == 0) return List.filled(n * n, 0);
  for (var intento = 0;; intento++) {
    final h = List.filled(n * n, 0);
    for (var k = 0; k < lomas; k++) {
      final cy = z.nextInt(n), cx = z.nextInt(n), r = 1.1 + z.nextDouble() * 1.3;
      for (var i = 0; i < n * n; i++) {
        final d = sqrt(pow(i ~/ n - cy, 2) + pow(i % n - cx, 2)), d2 = sqrt(pow(n - 1 - i ~/ n - cy, 2) + pow(n - 1 - i % n - cx, 2));
        if (min(d, d2) <= r) h[i] = max(h[i], 1);
        if (min(d, d2) <= r - 1) h[i] = 2;
      }
    }
    final a = Monte(n, h);
    var cortes = 0, sola = false;
    for (var i = 0; i < n * n; i++) {
      cortes += a.lados(i).where((j) => a.cortado(i, j)).length;
      if (a.vecinas(i).length < 2) sola = true;
    }
    final altas = h.where((x) => x > 0).length / h.length, cimas = h.where((x) => x == 2).length;
    if (intento > 400 || !sola && altas > .3 && altas < .62 && cimas > 1 && cimas < n * n * .2 && (cortados ? cortes >= 4 && cortes <= n * 3 : cortes == 0)) return h;
  }
}

/// Los manantiales: en el valle, repartidos igual a los dos lados y nunca pegados al borde si cabe.
Set<int> manantiales(int n, List<int> h, int pares, Random z) {
  final r = <int>{}, l = [for (var i = 0; i < n * n ~/ 2; i++) if (h[i] == 0 && i ~/ n > 0 && i % n > 0 && i % n < n - 1) i]..shuffle(z);
  for (final i in l) {
    if (r.length >= pares * 2) break;
    if (r.any((j) => (j ~/ n - i ~/ n).abs() + (j % n - i % n).abs() < 3)) continue;
    r.addAll({i, n * n - 1 - i});
  }
  return r;
}

// ---------------------------------------------------------------- El rival

/// Lo que piensa el móvil: la jugada, lo que cree que va a ganar (de 0 a 1) y de quién acabará siendo cada casilla (de -1, blancas, a 1, negras).
typedef Idea = ({Jugada jugada, double gana, List<double> mapa});

/// Juega partidas rápidas al azar, con cabeza, y se queda con lo que mejor acaba. `partidas` es lo bien que juega.
class Cabeza {
  Cabeza(Monte m, this.partidas, this.z)
      : raiz = m,
        n = m.n,
        t = m.total;
  final Monte raiz;
  final int partidas, n, t;
  final Random z;
  late final _mapa = Float64List(t);
  late final Int32List _marca = Int32List(t), _cola = Int32List(t), _libres = Int32List(t);
  int _sello = 0;

  // El tablero de las partidas rápidas.
  late Uint8List tab;
  late Int16List v;
  late Uint8List _alto;
  int ko = -1;

  /// Cuánto aire tiene el grupo de `i`, contando hasta `tope`. Deja el grupo en `_cola` y cuántas son en `_son`.
  int _son = 0, _hueco = -1;
  int _aire(int i, [int tope = 2]) {
    final c = tab[i], s = ++_sello;
    var l = 0;
    _son = 1;
    _cola[0] = i;
    _marca[i] = s;
    for (var k = 0; k < _son; k++) {
      final b = _cola[k] * 4;
      for (var q = b; q < b + 4; q++) {
        final j = v[q];
        if (j < 0) break;
        if (_marca[j] == s) continue;
        if (tab[j] == vacia) {
          _marca[j] = s;
          _hueco = j;
          if (++l >= tope) return l;
        } else if (tab[j] == c) {
          _marca[j] = s;
          _cola[_son++] = j;
        }
      }
    }
    return l;
  }

  /// Pone en el tablero rápido. Falso, y todo como estaba, si no se puede.
  bool _pon(int i, int yo) {
    if (i == ko) return false;
    tab[i] = yo;
    var caen = 0, una = -1;
    for (var q = i * 4; q < i * 4 + 4; q++) {
      final j = v[q];
      if (j < 0) break;
      if (tab[j] != 3 - yo || _aire(j, 1) > 0) continue;
      caen += _son;
      una = j;
      for (var k = 0; k < _son; k++) {
        tab[_cola[k]] = vacia;
      }
    }
    final a = _aire(i);
    if (a == 0) {
      tab[i] = vacia;
      return false;
    }
    ko = caen == 1 && _son == 1 && a == 1 ? una : -1;
    return true;
  }

  /// Un ojo propio: rellenarlo es tirar el grupo.
  bool _ojo(int i, int yo) {
    var hay = false;
    for (var q = i * 4; q < i * 4 + 4; q++) {
      final j = v[q];
      if (j < 0) break;
      if (tab[j] != yo) return false;
      hay = true;
    }
    if (!hay) return true;
    final f = i ~/ n, c = i % n, borde = f == 0 || f == n - 1 || c == 0 || c == n - 1;
    var mal = 0;
    for (final (a, b) in const [(-1, -1), (-1, 1), (1, -1), (1, 1)]) {
      if (f + a >= 0 && f + a < n && c + b >= 0 && c + b < n && tab[(f + a) * n + c + b] == 3 - yo) mal++;
    }
    return mal < (borde ? 1 : 2);
  }

  /// Junto a la última jugada: capturar lo que se deja, o salvar lo propio en peligro.
  int _urge(int ultima, int yo) {
    if (ultima < 0) return -1;
    if (tab[ultima] == 3 - yo && _aire(ultima) == 1) return _hueco;
    for (var q = ultima * 4; q < ultima * 4 + 4; q++) {
      final j = v[q];
      if (j < 0) break;
      if (tab[j] != yo || _aire(j) != 1) continue;
      final h = _hueco;
      // Alargarse solo si así gana aire.
      tab[h] = yo;
      final bien = _aire(h) > 1;
      tab[h] = vacia;
      if (bien) return h;
    }
    return -1;
  }

  /// Hasta el final, desde donde está. Devuelve la ventaja de las negras en puntos.
  double _corre(int turno, int ultima, List<int> orden) {
    var yo = turno + 1, pases = 0;
    for (var k = 0; k < t * 3 && pases < 2; k++) {
      var i = z.nextInt(8) > 0 ? _urge(ultima, yo) : -1;
      if (i < 0 || !_pon(i, yo)) {
        i = -1;
        var l = 0;
        for (var j = 0; j < t; j++) {
          if (tab[j] == vacia) _libres[l++] = j;
        }
        while (l > 0) {
          final q = z.nextInt(l), j = _libres[q];
          _libres[q] = _libres[--l];
          if (!_ojo(j, yo) && _pon(j, yo)) {
            i = j;
            break;
          }
        }
      }
      if (i < 0) {
        pases++;
        ko = -1;
      } else {
        pases = 0;
        orden.add(i * 2 + yo - 1);
      }
      ultima = i;
      yo = 3 - yo;
    }
    var s = -raiz.extra;
    for (var i = 0; i < t; i++) {
      var c = tab[i];
      if (c == vacia && v[i * 4] >= 0) c = tab[v[i * 4]];
      if (c != negra && c != blanca) continue;
      final x = c == negra ? 1 : -1;
      s += x * (_alto[i] + 1);
      _mapa[i] += x;
    }
    return s;
  }

  /// Las cartas que tiene sentido mirar ahora, con unos cuantos sitios para cada una.
  List<Jugada> _cartas(Monte m) {
    if (m.jugada) return const [];
    final r = <Jugada>[], yo = m.turno + 1;
    for (final (k, x) in m.manos[m.turno].indexed) {
      if (x.coste > m.agua[m.turno]) continue;
      // Con pocas piedras puestas aún no hay nada que torcer.
      if (m.hechas < m.n) continue;
      if (x.carta == Carta.doble) {
        r.add((k, -1, -1));
        continue;
      }
      final l = <Jugada>[];
      for (var i = 0; i < t; i++) {
        switch (x.carta) {
          case Carta.viento:
            if (m.suelta(i)) l.addAll([for (final j in m.vecinas(i)) if (m.tab[j] == vacia) (k, i, j)]);
          case Carta.cambio:
            if (m.suelta(i)) l.add((k, i, -1));
          case Carta.raiz:
            if (m.tab[i] == yo && m.grupo(i).$2.length == 1) l.add((k, i, -1));
          case Carta.roca:
            if (m.tab[i] == vacia && m.vecinas(i).any((j) => m.tab[j] == 3 - yo)) l.add((k, i, -1));
          case _:
            // Donde haya algo de alguien.
            if (m.zona(x, i).any((j) => m.tab[j] == yo || m.tab[j] == 3 - yo)) l.add((k, i, -1));
        }
      }
      l.shuffle(z);
      r.addAll(l.where(m.puede).take(10));
    }
    return r;
  }

  Idea piensa() {
    final base = raiz, yo = base.turno;
    // Lo que se puede hacer, y qué pinta tiene antes de probarlo.
    final ramas = <_Rama>[];
    _toma(base);
    for (var i = 0; i < t; i++) {
      if (base.tab[i] != vacia || _ojo(i, yo + 1) || !base.puede(poner(i))) continue;
      ramas.add(_Rama(poner(i), yo, _pinta(base, i)));
    }
    if (ramas.isEmpty) {
      _mide(base, min(partidas, 60));
      return (jugada: pasar, gana: .5, mapa: _mapa);
    }
    final puestos = {for (final r in ramas) r.m.$2: r};
    for (final m in _cartas(base)) {
      ramas.add(_Rama(m, yo, .55)..monte = (base.copia()..juega(m)));
    }
    final orden = <int>[];
    for (var k = 0; k < partidas; k++) {
      // La que mejor pinta, sin olvidar las poco miradas.
      _Rama elige(List<_Rama> l, int veces) {
        var mejor = l.first, alta = -1e9;
        final u = log(veces + 1);
        for (final r in l) {
          final x = r.nota(u);
          if (x > alta) {
            alta = x;
            mejor = r;
          }
        }
        return mejor;
      }

      final r = elige(ramas, k), camino = [r];
      orden.clear();
      final m = r.monte ?? base;
      // Cuántas piedras le quedan a quien tiene el turno: con Doble son dos.
      var turno = yo, ultima = m.ultima, restan = m.quedan;
      void sigue() {
        if (--restan > 0) return;
        turno = 1 - turno;
        restan = 1;
      }

      _toma(m);
      if (r.monte == null) {
        _pon(r.m.$2, yo + 1);
        ultima = r.m.$2;
        sigue();
      }
      // La respuesta del rival también se mira, no se deja al azar.
      var q = r;
      while (q.veces >= 6 && camino.length < 8) {
        if (q.hijas.isEmpty) {
          for (var i = 0; i < t; i++) {
            if (tab[i] != vacia || _ojo(i, turno + 1)) continue;
            // La niebla solo estorba en la primera respuesta.
            if (camino.length < 3 && m.niebla.contains(i) && m.nieblaDe == turno) continue;
            q.hijas.add(_Rama(poner(i), turno, _pinta2(i, turno + 1, ultima)));
          }
          if (q.hijas.isEmpty) break;
        }
        final h = elige(q.hijas, q.veces);
        if (!_pon(h.m.$2, turno + 1)) {
          h.muerta = true;
          if (q.hijas.every((x) => x.muerta)) break;
          continue;
        }
        camino.add(h);
        q = h;
        ultima = h.m.$2;
        sigue();
      }
      final s = _corre(turno, ultima, orden);
      for (final c in camino) {
        // Gana o no gana, con un pellizco por cuánto: así no tira puntos cuando va por delante.
        final x = (c.quien == 0 ? s : -s);
        c.veces++;
        c.suma += (x > 0 ? 1 : 0) * .9 + .1 / (1 + exp(-x / 8));
      }
      // Lo que sale bien en cualquier momento también dice algo de jugarlo ahora.
      final x = yo == 0 ? s : -s, g = (x > 0 ? .9 : 0) + .1 / (1 + exp(-x / 8));
      for (final o in orden) {
        if (o % 2 != yo) continue;
        if (puestos[o ~/ 2] case final p?) {
          p.otras++;
          p.sumaOtras += g;
        }
      }
    }
    for (var i = 0; i < t; i++) {
      _mapa[i] /= partidas;
    }
    final mejor = ramas.reduce((a, b) => b.veces > a.veces ? b : a), gana = mejor.veces == 0 ? .5 : mejor.suma / mejor.veces;
    // Una carta se gasta: solo si de verdad mejora lo que se puede hacer sin ella.
    final cartas = [for (final r in ramas) if (r.monte != null && r.veces >= partidas ~/ 40 + 4) r];
    if (cartas.isNotEmpty) {
      final c = cartas.reduce((a, b) => b.suma / b.veces > a.suma / a.veces ? b : a);
      if (mejor.monte == null && c.suma / c.veces > gana + .03) return (jugada: c.m, gana: c.suma / c.veces, mapa: _mapa);
      if (mejor.monte != null) return (jugada: mejor.m, gana: gana, mapa: _mapa);
    }
    // Cuando ya está todo repartido, se pasa.
    if (repartido(base, _mapa) && mejor.m.$1 < 0) return (jugada: pasar, gana: gana, mapa: _mapa);
    return (jugada: mejor.m, gana: gana, mapa: _mapa);
  }

  void _mide(Monte m, int veces) {
    _mapa.fillRange(0, t, 0);
    for (var k = 0; k < veces; k++) {
      _toma(m);
      _corre(k.isEven ? m.turno : 1 - m.turno, -1, []);
    }
    for (var i = 0; i < t; i++) {
      _mapa[i] /= max(1, veces);
    }
  }

  void _toma(Monte m) {
    tab = Uint8List.fromList(m.tab);
    v = m.veci;
    _alto = m.alto;
    ko = m.ko;
  }

  double _pinta(Monte m, int i) {
    final x = _pinta2(i, m.turno + 1, m.ultima);
    return x + (m.fuentes.contains(i) && m.manos[m.turno].isNotEmpty ? .12 : 0);
  }

  /// Lo que promete una casilla a simple vista: capturar, salvarse, estar cerca, no pegarse al borde y estar en alto.
  double _pinta2(int i, int yo, int ultima) {
    var p = .5 + .03 * _alto[i];
    final f = i ~/ n, c = i % n, borde = min(min(f, n - 1 - f), min(c, n - 1 - c));
    if (borde == 0) p -= .12;
    for (var q = i * 4; q < i * 4 + 4; q++) {
      final j = v[q];
      if (j < 0) break;
      if (tab[j] == vacia) continue;
      final a = _aire(j, 3);
      if (tab[j] != yo) {
        p += a == 1 ? .3 : a == 2 ? .08 : .02;
      } else if (a == 1) {
        p += .18;
      }
    }
    if (ultima >= 0 && (ultima ~/ n - f).abs() + (ultima % n - c).abs() <= 2) p += .05;
    return p.clamp(0, 1);
  }

  /// De quién acabará siendo cada casilla, sin elegir jugada.
  static List<double> mapa(Monte m, Random z, [int veces = 200]) => (Cabeza(m, veces, z).._mide(m, veces))._mapa;
}

class _Rama {
  _Rama(this.m, this.quien, this.pinta);
  final Jugada m;
  final int quien;
  final double pinta;
  Monte? monte;
  int veces = 0, otras = 0;
  double suma = 0, sumaOtras = 0;
  bool muerta = false;
  final hijas = <_Rama>[];

  double nota(double u) {
    if (muerta) return -1e8;
    // Cuenta la pinta como ocho partidas ya jugadas.
    final w = (suma + pinta * 8) / (veces + 8), b = otras == 0 ? 0.0 : 60 / (60 + veces) * otras / (otras + 20);
    return w * (1 - b) + (otras == 0 ? 0 : sumaOtras / otras) * b + .35 * sqrt(u / (veces + 4));
  }
}

/// Si ya no queda nada en el aire: cada casilla tiene dueño claro, y no queda ninguna vacía entre los dos que valga algo.
bool repartido(Monte m, List<double> mapa) {
  final d = finales(m, mapa);
  for (var i = 0; i < m.total; i++) {
    if (m.tab[i] == pena || m.vecinas(i).isEmpty) continue;
    if (mapa[i].abs() < .72 || d[i] == 0) return false;
  }
  return true;
}

/// Las piedras que están perdidas: su casilla acaba siendo del otro casi siempre. Se mira por grupos.
Set<int> perdidas(Monte m, List<double> mapa) {
  final r = <int>{}, vistos = <int>{};
  for (var i = 0; i < m.total; i++) {
    final c = m.tab[i];
    if (c != negra && c != blanca || vistos.contains(i)) continue;
    final g = m.grupo(i).$1;
    vistos.addAll(g);
    final x = g.fold(0.0, (s, j) => s + mapa[j]) / g.length * (c == negra ? 1 : -1);
    if (x < -.5) r.addAll(g);
  }
  return r;
}

/// De quién es cada casilla una vez retiradas las piedras perdidas.
List<int> finales(Monte m, List<double> mapa) {
  final x = m.copia();
  for (final i in perdidas(m, mapa)) {
    x.tab[i] = vacia;
  }
  return x.dueno();
}

/// El recuento al acabar: de quién es cada casilla, las piedras perdidas y los puntos. Con la misma semilla sale igual en cualquier móvil.
({List<int> duenos, Set<int> muertas, List<double> puntos}) recuento(Monte m, int semilla) {
  final mapa = Cabeza.mapa(m, Random(semilla), 400), d = finales(m, mapa);
  return (duenos: d, muertas: perdidas(m, mapa), puntos: m.puntos(d));
}
