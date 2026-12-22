/// Picante: juego de faroles para 2 a 5. Sin interfaz.
///
/// En cada ronda se pide un plato. Sirves de 1 a 3 cartas boca abajo y dices que todas lo llevan.
/// El siguiente te cree y sirve, o destapa. Quien se equivoca come un picante; con tres, fuera.
library;

import 'dart:math';

/// Carta partida: lleva dos comidas (o la misma dos veces).
typedef Carta = ({int a, int b});

bool lleva(Carta c, int plato) => c.a == plato || c.b == plato;
bool doble(Carta c, int plato) => c.a == plato && c.b == plato;

/// Manera de jugar de cada personaje: cuánto dice la verdad, con cuánta duda destapa y cuánto se lanza.
typedef Caracter = ({double honesto, double duda, double lanzado, String mania});
const caracteres = <Caracter>[
  (honesto: .62, duda: .33, lanzado: .75, mania: 'Miente por deporte'),
  (honesto: .78, duda: .33, lanzado: .95, mania: 'Sirve a lo grande'),
  (honesto: .86, duda: .41, lanzado: .55, mania: 'No se fía de nadie'),
  (honesto: .78, duda: .24, lanzado: .85, mania: 'Se lo cree casi todo'),
  (honesto: .97, duda: .34, lanzado: .60, mania: 'Casi nunca miente'),
];

class Jugador {
  Jugador(this.personaje, {required this.humano});
  final int personaje;
  final bool humano;
  List<Carta> mano = [];
  int picantes = 0;
  bool get fuera => picantes >= maxPicantes;
}

const maxPicantes = 3, enMano = 5, maxServidas = 3;

typedef Servido = ({int quien, List<Carta> cartas});
typedef Destape = ({Servido servido, int quien, bool verdad, int come, int picantes});

class Mesa {
  Mesa(this.jugadores, this._azar) {
    turno = _azar.nextInt(jugadores.length);
    reparte();
  }

  final List<Jugador> jugadores;
  final Random _azar;
  int turno = 0, plato = 0, ronda = 0;
  Servido? servido;

  List<int> get vivos => [for (var i = 0; i < jugadores.length; i++) if (!jugadores[i].fuera) i];
  int? get ganador => vivos.length == 1 ? vivos.single : null;
  Jugador get actual => jugadores[turno];

  /// Las últimas cartas de una mano siempre se destapan.
  bool get obligado => servido != null && jugadores[servido!.quien].mano.isEmpty;

  static List<Carta> baraja() => [for (var k = 0; k < 2; k++) for (var a = 0; a < 5; a++) for (var b = a; b < 5; b++) (a: a, b: b)];

  void reparte() {
    final m = baraja()..shuffle(_azar);
    ronda++;
    plato = _azar.nextInt(5);
    servido = null;
    for (final j in jugadores) {
      j.mano = j.fuera ? [] : [for (var i = 0; i < enMano; i++) m.removeLast()];
    }
  }

  int _sigue(int i) {
    do {
      i = (i + 1) % jugadores.length;
    } while (jugadores[i].fuera);
    return i;
  }

  void sirve(List<Carta> cartas) {
    assert(!obligado && cartas.isNotEmpty && cartas.length <= maxServidas);
    for (final c in cartas) {
      if (!actual.mano.remove(c)) throw StateError('Esa carta no está en la mano');
    }
    servido = (quien: turno, cartas: cartas);
    turno = _sigue(turno);
  }

  /// Destapa lo último servido y reparte el picante. No empieza la ronda siguiente.
  Destape destapa() {
    final s = servido!, verdad = s.cartas.every((c) => lleva(c, plato)), come = verdad ? turno : s.quien;
    // Un doble del plato pica el doble a quien dudó.
    final n = verdad && s.cartas.any((c) => doble(c, plato)) ? 2 : 1;
    final d = (servido: s, quien: turno, verdad: verdad, come: come, picantes: n);
    jugadores[come].picantes = min(maxPicantes, jugadores[come].picantes + n);
    turno = jugadores[come].fuera ? _sigue(come) : come;
    return d;
  }

  /// Qué haría la app: null para destapar o las cartas que sirve. Solo mira su propia mano y lo que es público.
  List<Carta>? piensa() {
    final c = caracteres[actual.personaje], mano = actual.mano;
    if (obligado || mano.isEmpty) return null;
    if (servido case final s?) {
      if (_creible(s) + (_azar.nextDouble() - .5) * .16 < c.duda) return null;
    }
    final buenas = [for (final x in mano) if (lleva(x, plato)) x]..shuffle(_azar), malas = [for (final x in mano) if (!lleva(x, plato)) x]..shuffle(_azar);
    if (buenas.isNotEmpty && (malas.isEmpty || _azar.nextDouble() < c.honesto)) {
      var n = 1;
      while (n < min(maxServidas, buenas.length) && _azar.nextDouble() < c.lanzado) {
        n++;
      }
      return buenas.take(n).toList();
    }
    final n = _azar.nextDouble() < c.lanzado * .5 ? 2 : 1;
    return [...malas, ...buenas].take(min(n, mano.length)).toList();
  }

  /// Probabilidad estimada de que lo servido sea verdad.
  double _creible(Servido s) {
    final sinVer = baraja();
    for (final x in actual.mano) {
      sinVer.remove(x);
    }
    final total = sinVer.length, con = sinVer.where((x) => lleva(x, plato)).length, n = s.cartas.length, mano = jugadores[s.quien].mano.length + n;
    var tiene = 0.0;
    for (var k = n; k <= mano; k++) {
      tiene += _comb(con, k) * _comb(total - con, mano - k) / _comb(total, mano);
    }
    return tiene * .85;
  }

  static double _comb(int n, int k) {
    if (k < 0 || k > n) return 0;
    var r = 1.0;
    for (var i = 0; i < k; i++) {
      r = r * (n - i) / (i + 1);
    }
    return r;
  }
}
