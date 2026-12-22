/// Picante: juego de faroles para 2 a 5. Sin interfaz.
///
/// En cada ronda se pide un plato. Sirves de 1 a 3 cartas boca abajo y dices que todas lo llevan.
/// El siguiente te cree y sirve, o destapa. Quien se equivoca come un picante; con tres, fuera.
library;

import 'dart:math';

import 'picante_ia.dart';

/// Carta partida: lleva dos comidas (o la misma dos veces).
typedef Carta = ({int a, int b});

bool lleva(Carta c, int plato) => c.a == plato || c.b == plato;
bool doble(Carta c, int plato) => c.a == plato && c.b == plato;

/// Manera de jugar de cada personaje: cuánto más o menos de lo normal duda, miente y se lanza. 1 es lo normal.
typedef Caracter = ({double duda, double farol, double lanzado, String mania});
const caracteres = <Caracter>[
  (duda: 1, farol: 1.35, lanzado: 1, mania: 'Miente por deporte'),
  (duda: 1, farol: 1, lanzado: 1.6, mania: 'Sirve a lo grande'),
  (duda: 1.35, farol: 1, lanzado: 1, mania: 'No se fía de nadie'),
  (duda: .75, farol: 1, lanzado: 1, mania: 'Se lo cree casi todo'),
  (duda: 1, farol: .7, lanzado: 1, mania: 'Miente lo justo'),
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

  Grupo _agrupa(List<Carta> l) => (dobles: l.where((c) => doble(c, plato)).length, buenas: l.where((c) => lleva(c, plato) && !doble(c, plato)).length, malas: l.where((c) => !lleva(c, plato)).length);

  /// Qué haría la app: null para destapar o las cartas que sirve. Solo mira su propia mano y lo que es público.
  /// Parte de lo aprendido en el entrenamiento y le da el toque de su personaje.
  List<Carta>? piensa(Cerebro cerebro) {
    if (obligado) return null;
    final c = caracteres[actual.personaje], mano = _agrupa(actual.mano), n = servido?.cartas.length ?? 0;
    final rival = jugadores[servido?.quien ?? _sigue(turno)].mano.length, op = jugadas(mano, n, rival), p = cerebro.pesos(mano, n, rival);
    for (var i = 0; i < p.length; i++) {
      final j = op[i];
      p[i] *= j == null ? c.duda : (j.malas > 0 ? c.farol : 1) * (j.total > 1 ? c.lanzado : 1);
    }
    var x = _azar.nextDouble() * p.fold(0.0, (a, b) => a + b), i = 0;
    while (i < p.length - 1 && (x -= p[i]) >= 0) {
      i++;
    }
    final j = op[i];
    if (j == null) return null;
    final m = [...actual.mano]..shuffle(_azar);
    return [...m.where((c) => doble(c, plato)).take(j.dobles), ...m.where((c) => lleva(c, plato) && !doble(c, plato)).take(j.buenas), ...m.where((c) => !lleva(c, plato)).take(j.malas)]..shuffle(_azar);
  }
}
