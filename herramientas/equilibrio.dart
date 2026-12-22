/// Juega miles de partidas de Picante entre rivales de la app y enseña si están equilibrados.
/// Uso: dart run herramientas/equilibrio.dart
library;

import 'dart:io';
import 'dart:math';

import 'package:sobremesa/picante_reglas.dart';

void main() {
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
        if (m.piensa() case final c?) {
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
