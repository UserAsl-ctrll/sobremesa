/// Mide La mazmorra: hasta dónde llega quien juega mirando un paso, un turno entero o a lo loco.
///
///     dart run herramientas/mazmorra.dart [bajadas] [nivel, de 0 a 3] [quién, de 0 a 3]
library;

import 'dart:io';
import 'dart:math';

import 'package:sobremesa/polvora_mazmorra_reglas.dart';

/// Cómo de buena es la situación si se acabara el turno ahora.
double _vale(Mazmorra m) {
  if (m.momento == Momento.muerto) return -1000;
  if (m.momento != Momento.juega) return 500 + m.vida * 30;
  final meta = m.engranaje >= 0 ? m.engranaje : m.llave ? m.salida : (m.llaveEn >= 0 ? m.llaveEn : m.rivales.firstWhere((r) => r.llave).en);
  int lejos(int a, int b) => max((a % Mazmorra.ancho - b % Mazmorra.ancho).abs(), (a ~/ Mazmorra.ancho - b ~/ Mazmorra.ancho).abs());
  final n = m.copia()..acaba();
  if (n.momento == Momento.muerto) return -900;
  return n.vida * 30 + (m.llave ? 40 : 0) + (m.engranaje < 0 ? 40 : 0) + (m.escudo ? 12 : 0) - lejos(m.rey, meta) * (m.mecha < 3 ? 12 : 6) - m.rivales.fold(0, (s, r) => s + r.vida) * 6;
}

/// La mejor manera de jugar la mano, mirando `hondo` cartas seguidas.
(double, List<(int, int)>) _busca(Mazmorra m, int hondo) {
  var mejor = _vale(m), van = <(int, int)>[];
  if (hondo == 0 || m.momento != Momento.juega) return (mejor, van);
  final vistas = <Truco>{};
  for (var i = 0; i < m.mano.length; i++) {
    if (!m.puede(i) || !vistas.add(m.mano[i])) continue;
    for (final z in m.destinos(m.mano[i])) {
      final (v, l) = _busca(m.copia()..juega(i, z), hondo - 1);
      if (v > mejor) (mejor, van) = (v, [(i, z), ...l]);
    }
  }
  return (mejor, van);
}

Mazmorra bajada(int semilla, int hondo, int nivel, Maestro quien) {
  final m = Mazmorra(semilla, nivel, quien), azar = Random(semilla);
  while (m.momento != Momento.muerto && m.momento != Momento.libre && m.turnos < 400) {
    if (m.momento == Momento.premio) {
      const gusto = [Truco.reina, Truco.mecha, Truco.salto, Truco.trago, Truco.disparo, Truco.carrera, Truco.jaula, Truco.chaleco, Truco.reloj, Truco.sesgo, Truco.cuchillo, Truco.empujon, Truco.paso];
      m.elige(hondo == 0 ? m.oferta[azar.nextInt(m.oferta.length)] : gusto.firstWhere(m.oferta.contains));
      continue;
    }
    if (hondo == 0) {
      // A lo loco: cartas al azar mientras pueda.
      for (var n = 0; n < 3; n++) {
        final l = [for (var i = 0; i < m.mano.length; i++) if (m.puede(i)) i];
        if (l.isEmpty) break;
        final i = l[azar.nextInt(l.length)], d = m.destinos(m.mano[i]).toList();
        m.juega(i, d[azar.nextInt(d.length)]);
      }
    } else {
      final (_, l) = _busca(m, hondo);
      if (l.isNotEmpty) {
        m.juega(l.first.$1, l.first.$2);
        continue;
      }
    }
    m.acaba();
  }
  return m;
}

void main(List<String> x) {
  final cuantas = int.tryParse(x.firstOrNull ?? '') ?? 200, nivel = int.tryParse(x.elementAtOrNull(1) ?? '') ?? 0, quien = Maestro.values[int.tryParse(x.elementAtOrNull(2) ?? '') ?? 0];
  stdout.writeln('${quien.nombre}, nivel $nivel');
  for (final (h, t) in const [(0, 'a lo loco'), (1, 'una carta'), (2, 'dos cartas'), (3, 'el turno')]) {
    final n = h == 3 ? cuantas ~/ 4 : cuantas, l = [for (var s = 1; s <= n; s++) bajada(s, h, nivel, quien)];
    final caen = [for (var p = 0; p < Mazmorra.sotanos; p++) l.where((m) => m.momento == Momento.muerto && m.piso == p).length];
    final libres = l.where((m) => m.momento == Momento.libre).toList();
    stdout.writeln('$t: salen ${(100 * libres.length / n).round()} % de $n · caen en cada sótano $caen · turnos por sótano ${(l.fold(0, (s, m) => s + m.turnos) / l.fold(0, (s, m) => s + m.piso + 1)).toStringAsFixed(1)} · bajas ${(l.fold(0, (s, m) => s + m.bajas) / n).toStringAsFixed(1)} · atascadas ${l.where((m) => m.turnos >= 400).length}');
  }
}
