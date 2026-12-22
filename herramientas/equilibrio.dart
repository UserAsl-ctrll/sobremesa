/// Juega miles de partidas de Picante entre rivales de la app y enseña si están equilibrados.
/// Uso: dart run herramientas/equilibrio.dart
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:sobremesa/picante_ia.dart';
import 'package:sobremesa/picante_reglas.dart';

/// Trucos simples que probaría una persona. Ninguno debería ganar mucho más de la mitad.
final trucos = <String, List<Carta>? Function(Mesa, Random)>{
  for (final (nombre, duda, honesto, n) in [('nunca duda', 0.0, true, 1), ('nunca duda y sirve todo', 0.0, true, 3), ('siempre duda', 1.0, true, 1), ('miente siempre', 0.0, false, 1), ('miente y duda la mitad', .5, false, 1), ('honesto y duda la mitad', .5, true, 2), ('honesto y duda poco', .25, true, 1)])
    nombre: (m, r) {
      if (m.obligado || m.servido != null && r.nextDouble() < duda) return null;
      final si = [for (final c in m.actual.mano) if (lleva(c, m.plato) == honesto) c];
      return si.isEmpty ? [m.actual.mano.first] : si.take(n).toList();
    },
};

/// Victorias de cada 100 de un truco contra un personaje, mano a mano.
int duelo(Cerebro ia, int rival, List<Carta>? Function(Mesa, Random) truco, int partidas) {
  final r = Random(5);
  var g = 0;
  for (var k = 0; k < partidas; k++) {
    final m = Mesa([Jugador(rival == 0 ? 1 : 0, humano: true), Jugador(rival, humano: false)], r);
    while (m.ganador == null) {
      final c = m.turno == 0 ? truco(m, r) : m.piensa(ia);
      if (c != null) {
        m.sirve(c);
      } else {
        m.destapa();
        if (m.ganador == null) m.reparte();
      }
    }
    if (m.ganador == 0) g++;
  }
  return 100 * g ~/ partidas;
}

void main() {
  final ia = Cerebro.deJson(jsonDecode(File('assets/picante_ia.json').readAsStringSync()) as Map<String, dynamic>);
  trucos.forEach((nombre, truco) {
    final gana = [for (var p = 0; p < 5; p++) duelo(ia, p, truco, 2000)];
    stdout.writeln('mano a mano, $nombre: gana $gana %');
  });
  const partidas = 10000;
  for (var n = 2; n <= 5; n++) {
    final gana = List.filled(5, 0), juega = List.filled(5, 0), r = Random(1);
    var rondas = 0, turnos = 0, destapes = 0, verdades = 0;
    for (var k = 0; k < partidas; k++) {
      final quienes = ([0, 1, 2, 3, 4]..shuffle(r)).take(n).toList(), m = Mesa([for (final p in quienes) Jugador(p, humano: false)], r);
      for (final p in quienes) {
        juega[p]++;
      }
      while (m.ganador == null) {
        turnos++;
        if (m.piensa(ia) case final c?) {
          m.sirve(c);
        } else {
          destapes++;
          if (m.destapa().verdad) verdades++;
          if (m.ganador == null) m.reparte();
        }
      }
      gana[m.jugadores[m.ganador!].personaje]++;
      rondas += m.ronda;
    }
    stdout.writeln('$n jugadores: ${(rondas / partidas).toStringAsFixed(1)} rondas, ${(turnos / partidas).round()} turnos, dudar acierta ${100 - 100 * verdades ~/ destapes} %, victorias ${[for (var p = 0; p < 5; p++) 100 * gana[p] ~/ juega[p]]}');
  }
}
