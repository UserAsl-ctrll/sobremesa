/// Mide a la app en el póker: cuánto gana a formas de jugar conocidas y cuánto dura una partida.
/// Uso: dart run herramientas/poquer.dart [segundos] [tipo]   (texas, cinco, omaha, corta, pina o mixta)
library;

import 'dart:io';
import 'dart:math';

import 'package:sobremesa/poquer_reglas.dart';

void main(List<String> x) {
  final seg = x.isEmpty ? 30 : int.parse(x.first), tipo = x.length < 2 ? Tipo.texas : Tipo.values.byName(x[1]), z = Random(3), r = Stopwatch()..start();
  final rivales = <String, void Function(Mesa)>{
    'iguala siempre': (m) => m.sigue(),
    'sube siempre': (m) => m.subida(m.turno) == null ? m.sigue() : m.sube(m.subida(m.turno)!.$1 * 2),
    'va con todo': (m) => m.subida(m.turno) == null ? m.sigue() : m.sube(1 << 30),
    'solo con buenas': (m) => opciones(m.jugadores[m.turno].cartas, m.comunes, 1, z, veces: 60, tipo: m.tipo) > .6 ? m.sigue() : (m.debe(m.turno) == 0 ? m.sigue() : m.noVa()),
    'al azar': (m) => [m.sigue, m.noVa, () => m.sube(m.maxima * 2)][z.nextInt(3)](),
  };
  for (final (k, MapEntry(key: n, value: f)) in rivales.entries.indexed) {
    var gana = 0, van = 0, manos = 0;
    while (r.elapsedMilliseconds < seg * 1000 * (k + 1) / (rivales.length + 1)) {
      final m = Mesa([Jugador('a', 0), Jugador('b', 1)], z, elegido: tipo);
      while (!m.acabada) {
        m.reparte();
        while (m.calle != Calle.fin) {
          m.cerrada ? m.avanza() : (m.turno == 0 || m.cambio ? juegaApp(m, z, talante: talantes[van % talantes.length]) : f(m));
        }
      }
      if (m.clasificacion.first == 0) gana++;
      manos += m.mano;
      van++;
    }
    stdout.writeln('Contra quien $n: gana ${(100 * gana / van).round()} % de $van partidas, ${manos ~/ van} manos');
  }
  final piensa = <int>[], duran = <int>[], primeros = List.filled(5, 0);
  while (r.elapsedMilliseconds < seg * 1000) {
    final m = Mesa([for (var i = 0; i < 5; i++) Jugador('$i', i)], z, elegido: tipo);
    while (!m.acabada) {
      m.reparte();
      while (m.calle != Calle.fin) {
        if (m.cerrada) {
          m.avanza();
        } else {
          final t = r.elapsedMicroseconds;
          juegaApp(m, z);
          piensa.add(r.elapsedMicroseconds - t);
        }
      }
    }
    duran.add(m.mano);
    primeros[m.clasificacion.first]++;
  }
  duran.sort();
  piensa.sort();
  stdout.writeln('Cinco talantes juntos: ${duran.length} partidas, mediana ${duran[duran.length ~/ 2]} manos, ganan $primeros. Piensa ${piensa[piensa.length ~/ 2] / 1000} ms, y casi nunca más de ${piensa[piensa.length * 99 ~/ 100] / 1000}');
}
