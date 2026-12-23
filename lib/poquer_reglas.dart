/// Póker para dos a seis, en seis tipos con las mismas apuestas. Sin interfaz ni red. Las fichas no valen dinero.
///
/// Una carta es un número de 0 a 51: `carta ~/ 4` es el valor (0 = dos, 12 = as) y `carta % 4` el palo.
library;

import 'dart:math';

import 'poquer_casa.dart';

const valores = ['2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K', 'A'];
const palos = ['corazon', 'pica', 'diamante', 'trebol'];
const nombresPalo = ['corazones', 'picas', 'diamantes', 'tréboles'];
const manos = ['Carta alta', 'Pareja', 'Dobles parejas', 'Trío', 'Escalera', 'Color', 'Full', 'Póker', 'Escalera de color', 'Escalera real'];

/// Con la baraja corta el color es más raro que el full, y lo gana.
final manosCorta = [...manos]..setRange(5, 7, ['Full', 'Color']);

/// En qué se diferencia cada tipo de partida. Para añadir uno basta con otra línea, si cambia cartas o descartes.
enum Tipo {
  texas('Clásico', 'Dos cartas tuyas y cinco de todos', "El de siempre, Texas Hold'em. Tienes dos cartas y cinco son de todos. Cuenta la mejor mano de cinco."),
  cinco('Cinco cartas', 'El de casa, con descartes', 'Cinco cartas para ti y ninguna de todos. Se apuesta, cambias hasta tres y se vuelve a apostar.', cartas: 5, tras: Calle.preflop, tira: (0, 3)),
  omaha('Omaha', 'Cuatro cartas y manos enormes', 'Tienes cuatro cartas, pero cuentan justo dos tuyas y tres de la mesa. Como mucho se sube lo que hay en el bote.', cartas: 4),
  corta('Baraja corta', 'Sin cartas bajas, pura acción', 'Se juega del 6 al as. El color gana al full, y el as también vale para empezar escalera: A-6-7-8-9.'),
  pina('Piña loca', 'Tres cartas, y tiras una', 'Te dan tres cartas. Tras las apuestas de las tres primeras de la mesa, tiras una y sigues con dos.', cartas: 3, tras: Calle.flop, tira: (1, 1)),
  mixta('Mixta', 'Cambia de tipo sobre la marcha', 'Los cinco tipos, uno detrás de otro. Cambia cada vez que suben las ciegas.');

  const Tipo(this.nombre, this.lema, this.texto, {this.cartas = 2, this.tras, this.tira = (0, 0)});
  final String nombre, lema, texto;

  /// Cuántas cartas se dan a cada cual.
  final int cartas;

  /// Tras qué apuestas toca tirar cartas, y cuántas se pueden (mínimo, máximo).
  final Calle? tras;
  final (int, int) tira;
  bool get conMesa => this != cinco;

  /// La fuerza de lo que tiene un asiento con lo que hay en la mesa.
  int fuerzaDe(List<int> mias, List<int> mesa) => this == omaha ? _omaha(mias, mesa).$1 : fuerza([...mias, ...mesa], corta: this == corta);
  List<int> mejores(List<int> mias, List<int> mesa) => this == omaha ? _omaha(mias, mesa).$2 : mejorCinco([...mias, ...mesa], corta: this == corta);
  String nombreDe(List<int> mias, List<int> mesa) => mias.isEmpty ? '' : (this == corta ? manosCorta : manos)[tipoDeMano(fuerzaDe(mias, mesa))];
}

/// En Omaha cuentan dos de las propias y tres de la mesa: se prueban todas.
(int, List<int>) _omaha(List<int> mias, List<int> mesa) {
  var f = -1, cinco = const <int>[];
  final n = mesa.length;
  for (var a = 0; a < mias.length; a++) {
    for (var b = a + 1; b < mias.length; b++) {
      void prueba(List<int> l) {
        final x = fuerza(l);
        if (x > f) {
          f = x;
          cinco = l;
        }
      }

      if (n < 3) prueba([mias[a], mias[b], ...mesa]);
      for (var i = 0; i < n; i++) {
        for (var j = i + 1; j < n; j++) {
          for (var k = j + 1; k < n; k++) {
            prueba([mias[a], mias[b], mesa[i], mesa[j], mesa[k]]);
          }
        }
      }
    }
  }
  return (f, cinco);
}

int _escalera(int mascara, bool corta) {
  // El as también vale para empezar: A-2-3-4-5, o A-6-7-8-9 con la baraja corta.
  final m = corta ? (mascara | mascara >> 12 << 3) << 1 : mascara << 1 | mascara >> 12 & 1;
  for (var k = 9; k >= 0; k--) {
    if (m >> k & 31 == 31) return k + 3;
  }
  return -1;
}

/// Fuerza de la mejor mano de cinco entre las cartas dadas (hasta siete). Más es mejor; igual es empate.
int fuerza(List<int> cartas, {bool corta = false}) {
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
    final e = _escalera(color[deColor], corta);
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
  if (corta && deColor >= 0) return junta(6, altas(color[deColor], 5));
  if (tres >= 0 && par >= 0) return junta(corta ? 5 : 6, [tres, par]);
  if (deColor >= 0) return junta(5, altas(color[deColor], 5));
  final e = _escalera(todas, corta);
  if (e >= 0) return junta(4, [e]);
  if (tres >= 0) return junta(3, [tres, ...altas(todas, 2, tres)]);
  if (par2 >= 0) return junta(2, [par, par2, ...altas(todas, 1, par, par2)]);
  if (par >= 0) return junta(1, [par, ...altas(todas, 3, par)]);
  return junta(0, altas(todas, 5));
}

int tipoDeMano(int f) => f >> 20;
String nombreDeMano(List<int> cartas) => cartas.isEmpty ? '' : manos[tipoDeMano(fuerza(cartas))];

/// Las cinco cartas que forman la mejor mano.
List<int> mejorCinco(List<int> l, {bool corta = false}) {
  if (l.length <= 5) return l;
  final f = fuerza(l, corta: corta);
  for (var i = 0; i < l.length; i++) {
    final sin = [...l]..removeAt(i);
    if (fuerza(sin, corta: corta) == f) return mejorCinco(sin, corta: corta);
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
  Mesa(this.jugadores, Random z, {this.elegido = Tipo.texas, this.ritmo = Ritmo.normal}) : _z = z, boton = z.nextInt(jugadores.length);
  factory Mesa.deJson(Map<String, dynamic> j, Random z) {
    final m = Mesa([for (final x in j['jugadores'] as List) Jugador.deJson(x as Map<String, dynamic>)], z, elegido: Tipo.values.asNameMap()[j['tipo']] ?? Tipo.texas, ritmo: Ritmo.values.asNameMap()[j['ritmo']] ?? Ritmo.normal)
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
        'tipo': elegido.name,
        'ritmo': ritmo.name,
        'boton': boton,
        'mano': mano,
        'caidos': caidos,
        'mayorBote': mayorBote,
        'deQuien': deQuien,
        'farol': [if (farol case (final a, final b)?) ...[a, b]],
      };

  /// Fichas con las que se empieza y ciegas. Suben cada pocas manos para que la partida acabe.
  static const salida = 250;
  static const ciegasPorNivel = [(5, 10), (10, 20), (15, 30), (25, 50), (50, 100), (100, 200), (200, 400)];

  final Random _z;
  final List<Jugador> jugadores;

  /// Cada cuánto suben las ciegas y cuándo se acaba.
  final Ritmo ritmo;

  /// El tipo de la partida, y el de esta mano: solo son distintos en la mixta.
  final Tipo elegido;
  Tipo get tipo => elegido == Tipo.mixta ? Tipo.values[_nivel % (Tipo.values.length - 1)] : elegido;
  int get _nivel => max(0, mano - 1) ~/ ritmo.manosPorNivel;
  int boton, mano = 0, turno = -1, maxima = 0, subidaMinima = 0;
  Calle calle = Calle.fin;
  List<int> comunes = [], _baraja = [];
  final Set<int> _pendientes = {}, _puedenSubir = {};

  /// La ronda de apuestas ha acabado y toca llamar a `avanza`.
  bool cerrada = false;

  /// Toca tirar cartas, no apostar. Van por turnos, también quien ya no tiene fichas.
  bool cambio = false, _cambiado = false;
  bool get _faltaCambio => tipo.tras != null && !_cambiado;

  /// Lo que gana cada asiento al final de la mano, y si hubo que enseñar.
  Map<int, int> ganan = {};
  bool descubierta = false;

  /// Quién se ha quedado sin fichas, por orden.
  final List<int> caidos = [];

  /// Para el recuerdo: el bote más grande y el farol más caro que ha colado, como (asiento, fichas).
  int mayorBote = 0, deQuien = -1;
  (int, int)? farol;

  (int, int) get ciegas => ciegasPorNivel[min(ciegasPorNivel.length - 1, _nivel)];
  int get total => jugadores.fold(0, (s, x) => s + x.puesto);

  /// Lo recogido en el centro: no incluye lo que aún está delante de cada cual.
  int get bote => jugadores.fold(0, (s, x) => s + x.puesto - x.apuesta);
  List<int> get vivos => [for (final (i, x) in jugadores.indexed) if (x.fichas > 0) i];
  bool get acabada => calle == Calle.fin && (vivos.length < 2 || ritmo.acabaConUno && caidos.isNotEmpty);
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
    _baraja = baraja ?? ([for (var c = tipo == Tipo.corta ? 16 : 0; c < 52; c++) c]..shuffle(_z));
    comunes = [];
    ganan = {};
    descubierta = cerrada = cambio = _cambiado = false;
    calle = Calle.preflop;
    final n = vivos.length;
    for (final (i, x) in jugadores.indexed) {
      x
        ..apuesta = 0
        ..puesto = 0
        ..fuera = false
        ..ensena = false
        ..cartas = vivo(i) ? [for (var k = 0; k < tipo.cartas; k++) _baraja.removeLast()] : [];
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
    final minimo = min(maxima + subidaMinima, tope);
    // En Omaha, lo más que se sube es el bote.
    return (minimo, tipo == Tipo.omaha ? max(minimo, min(tope, maxima + total + debe(i))) : tope);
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
    if (_faltaCambio && calle == tipo.tras) {
      cambio = true;
      _pendientes.addAll(_dentro);
      turno = _sigue(boton, _pendientes.contains);
      return;
    }
    // Con todo dentro, las cartas se ven ya: así se vive lo que falta.
    if ([for (final i in _dentro) if (jugadores[i].fichas > 0) i].length <= 1 && !_faltaCambio) _ensenan();
    if (calle == Calle.river) return _acaba();
    calle = tipo.conMesa ? Calle.values[calle.index + 1] : Calle.river;
    if (tipo.conMesa) comunes = [...comunes, for (var k = calle == Calle.flop ? 3 : 1; k > 0; k--) _baraja.removeLast()];
    _abre(boton);
  }

  /// Si estas cartas se pueden tirar ahora.
  bool valeCambio(List<int> l) => cambio && l.length >= tipo.tira.$1 && l.length <= tipo.tira.$2 && l.toSet().length == l.length && l.every(jugadores[turno].cartas.contains);

  /// Tira esas cartas. Con cinco cartas, llegan otras tantas al mismo hueco.
  void cambia(List<int> l) {
    if (!valeCambio(l)) return;
    final i = turno, x = jugadores[i];
    x.cartas = [for (final c in x.cartas) if (!l.contains(c)) c else if (!tipo.conMesa) _baraja.removeLast()];
    _pendientes.remove(i);
    if (_pendientes.isNotEmpty) {
      turno = _sigue(i, _pendientes.contains);
      return;
    }
    turno = -1;
    cambio = false;
    _cambiado = cerrada = true;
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
      if (calle != Calle.preflop && tipoDeMano(tipo.fuerzaDe(jugadores[i].cartas, comunes)) == 0 && bolsa > (farol?.$2 ?? 0)) farol = (i, bolsa);
    } else {
      _ensenan();
      final f = {for (final i in quedan) i: tipo.fuerzaDe(jugadores[i].cartas, comunes)};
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
    final cinco = {for (final i in ganan.keys) if (descubierta && (comunes.length == 5 || !tipo.conMesa)) ...tipo.mejores(jugadores[i].cartas, comunes)};
    return {
      'yo': yo,
      'tipo': tipo.index,
      'mixta': elegido == Tipo.mixta,
      'cambio': cambio,
      'cambiado': _cambiado,
      'estrena': (mano - 1) % ritmo.manosPorNivel == 0,
      'suben': ritmo.manosPorNivel,
      'calle': calle.index,
      'jugadores': [
        for (final (i, x) in jugadores.indexed)
          {'nombre': x.nombre, 'cara': x.cara, 'app': x.app, 'fichas': x.fichas, 'apuesta': x.apuesta, 'fuera': x.fuera, 'juega': x.cartas.isNotEmpty, 'cartas': i == yo || x.ensena ? x.cartas : const <int>[], 'ensena': x.ensena, 'gana': ganan[i] ?? 0, 'mano': x.ensena && (comunes.length >= 3 || !tipo.conMesa) ? tipo.nombreDe(x.cartas, comunes) : ''}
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
      'debe': turno == yo && !cambio ? debe(yo) : 0,
      'subida': turno == yo && !cambio ? [if (subida(yo) case (final a, final b)?) ...[a, b]] : const <int>[],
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

/// Los rivales fáciles entran con casi todo, casi nunca suben y no se tiran faroles. Los difíciles aprietan.
List<Talante> talantesDe(Nivel n) => switch (n) {
      Nivel.facil => const [Talante(-.2, .15, 0), Talante(-.14, .25, 0), Talante(-.25, .1, .02), Talante(-.1, .2, 0), Talante(-.18, .3, .01)],
      Nivel.normal => talantes,
      Nivel.dificil => const [Talante(.03, .8, .1), Talante(.05, .85, .14), Talante(.01, .75, .08), Talante(.04, .9, .18), Talante(.02, .7, .12)],
    };

const talantes = [Talante(.02, .55, .06), Talante(.06, .7, .1), Talante(-.03, .35, .03), Talante(.03, .85, .16), Talante(0, .5, .08)];

/// Qué tira la app con cinco cartas: guarda lo que ya vale y lo que está a una carta de valer.
List<int> suelta(List<int> l) {
  final t = tipoDeMano(fuerza(l)), n = List.filled(13, 0), color = List.filled(4, 0);
  if (t >= 4) return const [];
  for (final c in l) {
    n[c >> 2]++;
    color[c & 3]++;
  }
  final cuatro = color.indexOf(4);
  if (t < 2 && cuatro >= 0) return [for (final c in l) if (c & 3 != cuatro) c];
  if (t == 0) {
    // Cuatro seguidas, abiertas por los dos lados.
    for (var v = 8; v >= 0; v--) {
      if (n[v] + n[v + 1] + n[v + 2] + n[v + 3] == 4 && v < 9) return [for (final c in l) if (c >> 2 < v || c >> 2 > v + 3) c];
    }
    return ([...l]..sort()).take(3).toList();
  }
  return [for (final c in l) if (n[c >> 2] == 1) c];
}

/// La carta que menos falta hace en la piña: la que deja la mejor mano ahora.
int _sobra(List<int> tres, List<int> flop) {
  var peor = 0, f = -1;
  for (var i = 0; i < 3; i++) {
    final x = fuerza([for (var k = 0; k < 3; k++) if (k != i) tres[k], ...flop]);
    if (x > f) {
      f = x;
      peor = i;
    }
  }
  return peor;
}

/// Probabilidad de ganar contra `rivales` manos al azar, repartiendo muchas veces lo que falta por ver.
double opciones(List<int> mias, List<int> comunes, int rivales, Random z, {int veces = 220, Tipo tipo = Tipo.texas, bool cambiado = false}) {
  final resto = [for (var c = tipo == Tipo.corta ? 16 : 0; c < 52; c++) if (!mias.contains(c) && !comunes.contains(c)) c];
  final faltan = tipo.conMesa ? 5 - comunes.length : 0, n = tipo.cartas, k = faltan + n * rivales + (tipo == Tipo.cinco ? 3 * (rivales + 1) : 0);
  var s = 0.0;
  for (var v = 0; v < veces; v++) {
    for (var i = 0; i < k; i++) {
      final j = i + z.nextInt(resto.length - i), t = resto[i];
      resto[i] = resto[j];
      resto[j] = t;
    }
    final mesa = [...comunes, for (var i = 0; i < faltan; i++) resto[i]];
    var usadas = faltan + n * rivales;
    int vale(List<int> l, bool tira) {
      if (tira && tipo == Tipo.cinco) {
        final fuera = suelta(l);
        l = [for (final c in l) if (!fuera.contains(c)) c, for (var i = 0; i < fuera.length; i++) resto[usadas++]];
      }
      if (tipo == Tipo.pina && l.length == 3) l = [...l]..removeAt(_sobra(l, mesa.sublist(0, 3)));
      return tipo.fuerzaDe(l, mesa);
    }

    final yo = vale(mias, !cambiado);
    var empatan = 1, gano = true;
    for (var r = 0; r < rivales && gano; r++) {
      final f = vale(resto.sublist(faltan + n * r, faltan + n * (r + 1)), true);
      if (f > yo) gano = false;
      if (f == yo) empatan++;
    }
    if (gano) s += 1 / empatan;
  }
  return s / veces;
}

/// Las cartas que conviene tirar.
List<int> queTira(Tipo tipo, List<int> mias, List<int> comunes, int rivales, Random z) {
  if (tipo == Tipo.cinco) return suelta(mias);
  // En la piña, se queda con las dos que más ganan.
  final l = [for (final c in mias) opciones([for (final d in mias) if (d != c) d], comunes, rivales, z, veces: 90, tipo: tipo)];
  return [mias[l.indexOf(l.reduce(max))]];
}

const _plurales = ['doses', 'treses', 'cuatros', 'cincos', 'seises', 'sietes', 'ochos', 'nueves', 'dieces', 'jotas', 'reinas', 'reyes', 'ases'];
const _sueltas = ['dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', 'nueve', 'diez', 'jota', 'reina', 'rey', 'as'];

/// «Pareja de reyes», «Color al as». Dice lo que hace falta para saber quién gana.
String nombreLargo(int f, {bool corta = false}) {
  final t = (corta ? manosCorta : manos)[tipoDeMano(f)], a = f >> 16 & 15, b = f >> 12 & 15;
  return switch (t) {
    'Carta alta' => 'Carta alta, ${_sueltas[a]}',
    'Pareja' || 'Trío' || 'Póker' => '$t de ${_plurales[a]}',
    'Dobles parejas' => 'Dobles parejas de ${_plurales[a]} y ${_plurales[b]}',
    'Full' => 'Full de ${_plurales[a]} y ${_plurales[b]}',
    'Escalera real' => t,
    _ => '$t al ${_sueltas[a]}'.replaceFirst('al reina', 'a la reina').replaceFirst('al jota', 'a la jota'),
  };
}

/// Juega el turno de la app. Solo mira sus cartas y lo que está a la vista.
void juegaApp(Mesa m, Random z, {Talante? talante, Nivel nivel = Nivel.normal}) {
  final i = m.turno, x = m.jugadores[i], t = talante ?? talantesDe(nivel)[i % 5], rivales = m._dentro.length - 1;
  if (m.cambio) {
    return m.cambia(queTira(m.tipo, x.cartas, m.comunes, rivales, z));
  }
  final pago = m.debe(i), bolsa = m.total, sub = m.subida(i), ciega = m.ciegas.$2;
  final p = opciones(x.cartas, m.comunes, rivales, z, tipo: m.tipo, cambiado: m._cambiado, veces: m.tipo == Tipo.omaha ? 70 : 220), justo = 1 / (rivales + 1);
  // Quien apuesta fuerte no suele llevar cualquier cosa: cuanto más pide, más se exige.
  final presion = pago == 0 ? 0.0 : (pago / max(1, bolsa)).clamp(0.0, 1.0), real = p - presion * (pago > ciega ? (m.tipo == Tipo.corta || m.tipo == Tipo.pina ? .06 : .12) : .04);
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
