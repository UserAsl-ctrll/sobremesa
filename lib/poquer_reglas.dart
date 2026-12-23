/// Póker sin límite (Texas Hold'em) para dos a seis. Sin interfaz ni red. Las fichas no valen dinero.
///
/// Una carta es un número de 0 a 51: `carta ~/ 4` es el valor (0 = dos, 12 = as) y `carta % 4` el palo.
library;

import 'dart:math';

const valores = ['2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K', 'A'];
const palos = ['corazon', 'pica', 'diamante', 'trebol'];
const nombresPalo = ['corazones', 'picas', 'diamantes', 'tréboles'];
const manos = ['Carta alta', 'Pareja', 'Dobles parejas', 'Trío', 'Escalera', 'Color', 'Full', 'Póker', 'Escalera de color', 'Escalera real'];

int _escalera(int mascara) {
  // El as también vale para empezar: A-2-3-4-5.
  final m = mascara << 1 | mascara >> 12 & 1;
  for (var k = 9; k >= 0; k--) {
    if (m >> k & 31 == 31) return k + 3;
  }
  return -1;
}

/// Fuerza de la mejor mano de cinco entre las cartas dadas (hasta siete). Más es mejor; igual es empate.
int fuerza(List<int> cartas) {
  final n = List.filled(13, 0), color = List.filled(4, 0);
  var todas = 0;
  for (final c in cartas) {
    n[c >> 2]++;
    color[c & 3] |= 1 << (c >> 2);
    todas |= 1 << (c >> 2);
  }
  int junta(int tipo, List<int> l) {
    var r = tipo;
    for (var i = 0; i < 5; i++) {
      r = r << 4 | (i < l.length ? l[i] : 0);
    }
    return r;
  }

  List<int> altas(int mascara, int cuantas, [int sin1 = -1, int sin2 = -1]) => [for (var v = 12, k = 0; v >= 0 && k < cuantas; v--) if (mascara >> v & 1 == 1 && v != sin1 && v != sin2 && ++k > 0) v];
  int cuantos(int m) {
    var k = 0;
    for (; m > 0; m &= m - 1) {
      k++;
    }
    return k;
  }

  final deColor = color.indexWhere((m) => cuantos(m) >= 5);
  if (deColor >= 0) {
    final e = _escalera(color[deColor]);
    if (e == 12) return junta(9, const []);
    if (e >= 0) return junta(8, [e]);
  }
  var cuatro = -1, tres = -1, par = -1, par2 = -1;
  for (var v = 12; v >= 0; v--) {
    if (n[v] == 4 && cuatro < 0) {
      cuatro = v;
    } else if (n[v] == 3 && tres < 0) {
      tres = v;
    } else if (n[v] >= 2) {
      par < 0 ? par = v : (par2 < 0 ? par2 = v : null);
    }
  }
  if (cuatro >= 0) return junta(7, [cuatro, ...altas(todas, 1, cuatro)]);
  if (tres >= 0 && par >= 0) return junta(6, [tres, par]);
  if (deColor >= 0) return junta(5, altas(color[deColor], 5));
  final e = _escalera(todas);
  if (e >= 0) return junta(4, [e]);
  if (tres >= 0) return junta(3, [tres, ...altas(todas, 2, tres)]);
  if (par2 >= 0) return junta(2, [par, par2, ...altas(todas, 1, par, par2)]);
  if (par >= 0) return junta(1, [par, ...altas(todas, 3, par)]);
  return junta(0, altas(todas, 5));
}

int tipoDeMano(int f) => f >> 20;
String nombreDeMano(List<int> cartas) => cartas.isEmpty ? '' : manos[tipoDeMano(fuerza(cartas))];

/// Las cinco cartas que forman la mejor mano.
List<int> mejorCinco(List<int> l) {
  if (l.length <= 5) return l;
  final f = fuerza(l);
  for (var i = 0; i < l.length; i++) {
    final sin = [...l]..removeAt(i);
    if (fuerza(sin) == f) return mejorCinco(sin);
  }
  return l;
}

class Jugador {
  Jugador(this.nombre, this.cara, {this.id = '', this.fichas = Mesa.salida});
  Jugador.deJson(Map<String, dynamic> j)
      : this(j['nombre'] as String, j['cara'] as int, id: j['id'] as String, fichas: j['fichas'] as int);
  String nombre;
  int cara;

  /// De quién es el asiento. Vacío: juega la app.
  String id;
  int fichas;
  List<int> cartas = [];

  /// Lo puesto en esta ronda de apuestas y en toda la mano.
  int apuesta = 0, puesto = 0;
  bool fuera = false, ensena = false;
  bool get dentro => cartas.isNotEmpty && !fuera;
  bool get app => id.isEmpty;
}

enum Calle { preflop, flop, turn, river, fin }

class Mesa {
  Mesa(this.jugadores, Random z) : _z = z, boton = z.nextInt(jugadores.length);
  factory Mesa.deJson(Map<String, dynamic> j, Random z) {
    final m = Mesa([for (final x in j['jugadores'] as List) Jugador.deJson(x as Map<String, dynamic>)], z)
      ..boton = j['boton'] as int
      ..mano = j['mano'] as int
      ..caidos.addAll((j['caidos'] as List).cast<int>())
      ..mayorBote = j['mayorBote'] as int
      ..deQuien = j['deQuien'] as int;
    final f = (j['farol'] as List).cast<int>();
    m.farol = f.isEmpty ? null : (f[0], f[1]);
    return m;
  }

  /// Se guarda entre manos: al volver se reparte una nueva y nadie pierde lo apostado.
  Map<String, dynamic> aJson() => {
        'jugadores': [for (final x in jugadores) {'nombre': x.nombre, 'cara': x.cara, 'id': x.id, 'fichas': calle == Calle.fin ? x.fichas : x.fichas + x.puesto}],
        'boton': boton,
        'mano': mano,
        'caidos': caidos,
        'mayorBote': mayorBote,
        'deQuien': deQuien,
        'farol': [if (farol case (final a, final b)?) ...[a, b]],
      };

  /// Fichas con las que se empieza y ciegas. Suben cada ocho manos para que la partida acabe.
  static const salida = 250, manosPorNivel = 8;
  static const ciegasPorNivel = [(5, 10), (10, 20), (15, 30), (25, 50), (50, 100), (100, 200), (200, 400)];

  final Random _z;
  final List<Jugador> jugadores;
  int boton, mano = 0, turno = -1, maxima = 0, subidaMinima = 0;
  Calle calle = Calle.fin;
  List<int> comunes = [], _baraja = [];
  final Set<int> _pendientes = {}, _puedenSubir = {};

  /// La ronda de apuestas ha acabado y toca llamar a `avanza`.
  bool cerrada = false;

  /// Lo que gana cada asiento al final de la mano, y si hubo que enseñar.
  Map<int, int> ganan = {};
  bool descubierta = false;

  /// Quién se ha quedado sin fichas, por orden.
  final List<int> caidos = [];

  /// Para el recuerdo: el bote más grande y el farol más caro que ha colado, como (asiento, fichas).
  int mayorBote = 0, deQuien = -1;
  (int, int)? farol;

  (int, int) get ciegas => ciegasPorNivel[min(ciegasPorNivel.length - 1, max(0, mano - 1) ~/ manosPorNivel)];
  int get total => jugadores.fold(0, (s, x) => s + x.puesto);

  /// Lo recogido en el centro: no incluye lo que aún está delante de cada cual.
  int get bote => jugadores.fold(0, (s, x) => s + x.puesto - x.apuesta);
  List<int> get vivos => [for (final (i, x) in jugadores.indexed) if (x.fichas > 0) i];
  bool get acabada => calle == Calle.fin && vivos.length < 2;
  Iterable<int> get _dentro => [for (final (i, x) in jugadores.indexed) if (x.dentro) i];

  int _sigue(int i, bool Function(int) vale) {
    for (var k = 1; k <= jugadores.length; k++) {
      final j = (i + k) % jugadores.length;
      if (vale(j)) return j;
    }
    return -1;
  }

  void reparte({List<int>? baraja}) {
    mano++;
    bool vivo(int i) => jugadores[i].fichas > 0;
    boton = _sigue(boton, vivo);
    _baraja = baraja ?? ([for (var c = 0; c < 52; c++) c]..shuffle(_z));
    comunes = [];
    ganan = {};
    descubierta = cerrada = false;
    calle = Calle.preflop;
    final n = vivos.length;
    for (final (i, x) in jugadores.indexed) {
      x
        ..apuesta = 0
        ..puesto = 0
        ..fuera = false
        ..ensena = false
        ..cartas = vivo(i) ? [_baraja.removeLast(), _baraja.removeLast()] : [];
    }
    // Mano a mano, el botón pone la ciega pequeña y habla primero.
    final pequena = n == 2 ? boton : _sigue(boton, (i) => jugadores[i].dentro), grande = _sigue(pequena, (i) => jugadores[i].dentro);
    _pone(pequena, ciegas.$1);
    _pone(grande, ciegas.$2);
    maxima = ciegas.$2;
    subidaMinima = ciegas.$2;
    _abre(grande);
  }

  void _pone(int i, int n) {
    final x = jugadores[i], k = min(n, x.fichas);
    x
      ..fichas -= k
      ..apuesta += k
      ..puesto += k;
  }

  void _abre(int trasQuien) {
    final con = {for (final i in _dentro) if (jugadores[i].fichas > 0) i};
    _pendientes
      ..clear()
      ..addAll(con);
    _puedenSubir
      ..clear()
      ..addAll(con);
    _pasaTurno(trasQuien);
  }

  void _pasaTurno(int i) {
    if (_dentro.length == 1) return _acaba();
    // Si solo queda alguien con fichas y no debe nada, no hay más que apostar.
    if (_pendientes.length == 1) {
      final j = _pendientes.first;
      if (jugadores[j].apuesta >= maxima && !_dentro.any((k) => k != j && jugadores[k].fichas > 0)) _pendientes.clear();
    }
    if (_pendientes.isEmpty) {
      turno = -1;
      cerrada = true;
    } else {
      turno = _sigue(i, _pendientes.contains);
    }
  }

  int debe(int i) => min(maxima - jugadores[i].apuesta, jugadores[i].fichas);

  /// Hasta dónde se puede subir, contando lo ya puesto en la ronda: (mínimo, máximo), o nada.
  (int, int)? subida(int i) {
    final x = jugadores[i], tope = x.apuesta + x.fichas;
    if (!_puedenSubir.contains(i) || tope <= maxima || !_dentro.any((k) => k != i && jugadores[k].fichas > 0)) return null;
    return (min(maxima + subidaMinima, tope), tope);
  }

  void noVa() {
    final i = turno;
    jugadores[i].fuera = true;
    _pendientes.remove(i);
    _pasaTurno(i);
  }

  /// Pasa o iguala, según haya algo que pagar.
  void sigue() {
    final i = turno;
    _pone(i, debe(i));
    _pendientes.remove(i);
    _pasaTurno(i);
  }

  void sube(int hasta) {
    final i = turno, l = subida(i);
    if (l == null) return sigue();
    final n = hasta.clamp(l.$1, l.$2), antes = maxima;
    _pone(i, n - jugadores[i].apuesta);
    maxima = n;
    final otros = {for (final k in _dentro) if (k != i && jugadores[k].fichas > 0) k};
    if (n - antes >= subidaMinima) {
      subidaMinima = n - antes;
      _puedenSubir
        ..clear()
        ..addAll(otros);
    } else {
      // Una subida corta con todo no reabre la apuesta para quien ya había hablado.
      _puedenSubir.removeWhere((k) => !_pendientes.contains(k));
    }
    _pendientes
      ..clear()
      ..addAll(otros);
    _pasaTurno(i);
  }

  /// Devuelve lo que nadie ha igualado.
  void _devuelve() {
    final l = [for (final x in jugadores) x.apuesta]..sort();
    final sobra = l.last - l[l.length - 2];
    if (sobra > 0) {
      final x = jugadores.firstWhere((x) => x.apuesta == l.last);
      x
        ..apuesta -= sobra
        ..puesto -= sobra
        ..fichas += sobra;
    }
  }

  /// Recoge las apuestas y destapa lo siguiente.
  void avanza() {
    if (!cerrada) return;
    _devuelve();
    for (final x in jugadores) {
      x.apuesta = 0;
    }
    cerrada = false;
    maxima = 0;
    subidaMinima = ciegas.$2;
    // Con todo dentro, las cartas se ven ya: así se vive lo que falta.
    if ([for (final i in _dentro) if (jugadores[i].fichas > 0) i].length <= 1) _ensenan();
    if (calle == Calle.river) return _acaba();
    calle = Calle.values[calle.index + 1];
    comunes = [...comunes, for (var k = calle == Calle.flop ? 3 : 1; k > 0; k--) _baraja.removeLast()];
    _abre(boton);
  }

  void _ensenan() {
    descubierta = true;
    for (final i in _dentro) {
      jugadores[i].ensena = true;
    }
  }

  void _acaba() {
    _devuelve();
    turno = -1;
    cerrada = false;
    final quedan = [..._dentro], bolsa = total;
    if (quedan.length == 1) {
      final i = quedan.first;
      ganan = {i: bolsa};
      if (comunes.isNotEmpty && tipoDeMano(fuerza([...jugadores[i].cartas, ...comunes])) == 0 && bolsa > (farol?.$2 ?? 0)) farol = (i, bolsa);
    } else {
      _ensenan();
      final f = {for (final i in quedan) i: fuerza([...jugadores[i].cartas, ...comunes])};
      // Un bote por cada altura de apuesta: nadie gana más de lo que ha arriesgado.
      final alturas = {for (final x in jugadores) if (x.puesto > 0) x.puesto}.toList()..sort();
      var antes = 0;
      for (final h in alturas) {
        final n = jugadores.fold(0, (s, x) => s + max(0, min(x.puesto, h) - antes));
        final aspiran = [for (final i in quedan) if (jugadores[i].puesto >= h) i];
        antes = h;
        if (aspiran.isEmpty) continue;
        final mejor = aspiran.map((i) => f[i]!).reduce(max), l = [for (final i in aspiran) if (f[i] == mejor) i];
        // Las fichas sueltas van a quien esté más cerca a la izquierda del botón.
        l.sort((a, b) => (a - boton - 1) % jugadores.length - (b - boton - 1) % jugadores.length);
        for (final (k, i) in l.indexed) {
          ganan.update(i, (v) => v + n ~/ l.length + (k < n % l.length ? 1 : 0), ifAbsent: () => n ~/ l.length + (k < n % l.length ? 1 : 0));
        }
      }
    }
    for (final MapEntry(key: i, value: n) in ganan.entries) {
      jugadores[i].fichas += n;
      if (n > mayorBote) {
        mayorBote = n;
        deQuien = i;
      }
    }
    for (final x in jugadores) {
      x.apuesta = 0;
    }
    // Si caen varias personas a la vez, queda mejor quien tenía más.
    final nuevos = [for (final (i, x) in jugadores.indexed) if (x.fichas == 0 && !caidos.contains(i)) i]..sort((a, b) => jugadores[a].puesto - jugadores[b].puesto);
    caidos.addAll(nuevos);
    calle = Calle.fin;
  }

  /// Del primer puesto al último.
  List<int> get clasificacion => [...vivos..sort((a, b) => jugadores[b].fichas - jugadores[a].fichas), ...caidos.reversed];

  /// Lo único que sale de la mesa hacia un asiento: nunca lleva las cartas tapadas de los demás.
  Map<String, dynamic> vista(int yo) {
    final cinco = {for (final i in ganan.keys) if (descubierta && comunes.length == 5) ...mejorCinco([...jugadores[i].cartas, ...comunes])};
    return {
      'yo': yo,
      'jugadores': [
        for (final (i, x) in jugadores.indexed)
          {'nombre': x.nombre, 'cara': x.cara, 'app': x.app, 'fichas': x.fichas, 'apuesta': x.apuesta, 'fuera': x.fuera, 'juega': x.cartas.isNotEmpty, 'cartas': i == yo || x.ensena ? x.cartas : const <int>[], 'ensena': x.ensena, 'gana': ganan[i] ?? 0, 'mano': x.ensena && comunes.length >= 3 ? nombreDeMano([...x.cartas, ...comunes]) : ''}
      ],
      'comunes': comunes,
      'bote': calle == Calle.fin ? ganan.values.fold(0, (a, b) => a + b) : bote,
      'boton': boton,
      'turno': turno,
      'mano': mano,
      'ciegas': [ciegas.$1, ciegas.$2],
      'fin': calle == Calle.fin,
      'acabada': acabada,
      'brillan': cinco.toList(),
      'maxima': maxima,
      'debe': turno == yo ? debe(yo) : 0,
      'subida': turno == yo ? [if (subida(yo) case (final a, final b)?) ...[a, b]] : const <int>[],
      'puestos': acabada ? clasificacion : const <int>[],
      'mayorBote': [deQuien, mayorBote],
      'farol': [if (farol case (final a, final b)?) ...[a, b]],
    };
  }
}

// ---------------------------------------------------------------- La app

/// Cómo juega cada rival: cuánto exige para entrar, cuánto aprieta y cuánto se tira faroles.
class Talante {
  const Talante(this.exige, this.aprieta, this.farol);
  final double exige, aprieta, farol;
}

const talantes = [Talante(.02, .55, .06), Talante(.06, .7, .1), Talante(-.03, .35, .03), Talante(.03, .85, .16), Talante(0, .5, .08)];

/// Probabilidad de ganar contra `rivales` manos al azar, repartiendo muchas veces lo que falta por ver.
double opciones(List<int> mias, List<int> comunes, int rivales, Random z, {int veces = 220}) {
  final resto = [for (var c = 0; c < 52; c++) if (!mias.contains(c) && !comunes.contains(c)) c];
  var s = 0.0;
  for (var n = 0; n < veces; n++) {
    final faltan = 5 - comunes.length, k = faltan + 2 * rivales;
    for (var i = 0; i < k; i++) {
      final j = i + z.nextInt(resto.length - i), t = resto[i];
      resto[i] = resto[j];
      resto[j] = t;
    }
    final mesa = [...comunes, ...resto.take(faltan)], yo = fuerza([...mias, ...mesa]);
    var empatan = 1, gano = true;
    for (var r = 0; r < rivales && gano; r++) {
      final f = fuerza([resto[faltan + 2 * r], resto[faltan + 2 * r + 1], ...mesa]);
      if (f > yo) gano = false;
      if (f == yo) empatan++;
    }
    if (gano) s += 1 / empatan;
  }
  return s / veces;
}

/// Juega el turno de la app. Solo mira sus cartas y lo que está a la vista.
void juegaApp(Mesa m, Random z, {Talante? talante}) {
  final i = m.turno, x = m.jugadores[i], t = talante ?? talantes[i % talantes.length], rivales = m._dentro.length - 1;
  final pago = m.debe(i), bolsa = m.total, sub = m.subida(i), ciega = m.ciegas.$2;
  final p = opciones(x.cartas, m.comunes, rivales, z), justo = 1 / (rivales + 1);
  // Quien apuesta fuerte no suele llevar cualquier cosa: cuanto más pide, más se exige.
  final presion = pago == 0 ? 0.0 : (pago / max(1, bolsa)).clamp(0.0, 1.0), real = p - presion * (pago > ciega ? .14 : .04);
  final hace = pago / (bolsa + pago);
  int apuesta(double parte) => m.maxima + max(ciega, (bolsa * parte).round() ~/ 5 * 5);
  if (sub != null) {
    final fuerte = real > justo * 1.45 + .06 || real > .72;
    if (fuerte && z.nextDouble() < t.aprieta) return m.sube(real > .85 && z.nextDouble() < .25 ? sub.$2 : apuesta(.45 + z.nextDouble() * .5));
    if (pago <= bolsa * .25 && z.nextDouble() < t.farol / rivales) return m.sube(apuesta(.5 + z.nextDouble() * .3));
  }
  if (pago == 0 || real > hace + t.exige) return m.sigue();
  m.noVa();
}
