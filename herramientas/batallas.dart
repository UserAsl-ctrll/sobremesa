/// Crea los mapas de Guerra de migas y mide su dificultad jugando miles de batallas.
/// Uso: dart run herramientas/batallas.dart > assets/batallas.json (con un número, 0 a 2, solo ese capítulo)
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:sobremesa/migas_reglas.dart';

Mapa? crea(Random r, int filas, int personajes, List<int> reinas, int cada, List<int> crias) {
  // Rejilla de 3 columnas con huecos, un poco torcida para que parezca un mapa.
  final celdas = [for (var f = 0; f < filas; f++) for (var c = 0; c < 3; c++) if (r.nextDouble() < .86) (f, c)], n = celdas.length;
  if (n < filas * 2 + 1) return null;
  double r2(double v) => (v * 1000).round() / 1000;
  final x = [for (final (_, c) in celdas) r2(.15 + .35 * c + (r.nextDouble() - .5) * .11)], y = [for (final (f, _) in celdas) r2(.09 + .82 * f / (filas - 1) + (r.nextDouble() - .5) * .05)];
  final caminos = <(int, int)>[];
  for (var i = 0; i < n; i++) {
    for (var j = i + 1; j < n; j++) {
      final df = celdas[j].$1 - celdas[i].$1, dc = (celdas[j].$2 - celdas[i].$2).abs();
      if (df + dc == 1 && r.nextDouble() < .72) caminos.add((i, j));
      // Diagonales, sin que se crucen dos.
      if (df == 1 && dc == 1 && r.nextDouble() < .28 && !caminos.any((k) => celdas[k.$1].$1 == celdas[i].$1 && celdas[k.$2].$1 == celdas[j].$1 && celdas[k.$1].$2 == celdas[j].$2 && celdas[k.$2].$2 == celdas[i].$2)) caminos.add((i, j));
    }
  }
  final abajo = [for (var i = 0; i < n; i++) if (celdas[i].$1 == filas - 1) i], arriba = [for (var i = 0; i < n; i++) if (celdas[i].$1 == 0) i]..shuffle(r);
  if (abajo.isEmpty || arriba.length < reinas.length) return null;
  final cesta = abajo[r.nextInt(abajo.length)], m = Mapa(x, y, caminos, cesta, {}, cada, crias, 0);
  if (m.lejos.contains(99)) return null;
  final nidos = arriba.take(reinas.length).toList(), cerca = [for (var i = 0; i < n; i++) if (m.lejos[i] <= 2) i]..shuffle(r);
  if (nidos.any((i) => m.lejos[i] < filas - 1 || m.vecinas[i].length < 2 && reinas.length == 1) || cerca.length < personajes) return null;
  final quienes = [0, 1, 2, 3, 4]..shuffle(r);
  return Mapa(x, y, caminos, cesta, {for (final (k, i) in nidos.indexed) i: (quien: reina, fuerza: reinas[k], pegada: false), for (var k = 0; k < personajes; k++) cerca[k]: (quien: quienes[k], fuerza: 2 + (k + 1) % 2, pegada: false)}, cada, crias, 0);
}

/// Cuánto le gusta una situación al jugador simulado.
double valor(Campo c, List<List<int>> nidos) {
  if (c.perdido) return -1000;
  if (c.ganado) return 1000.0 + c.quedan * 50;
  var v = c.quedan * 60.0;
  for (final e in c.piezas.entries) {
    final p = e.value;
    if (p.quien == reina) v -= 14 + p.fuerza * 7;
    if (p.quien == hormiga) v -= 4 + p.fuerza * (1.5 + 6 / (1 + c.mapa.lejos[e.key]));
    if (p.quien >= 0) v += 10 + p.fuerza * 4 - 2.5 * [for (final d in nidos) d[e.key]].reduce(min);
  }
  return v;
}

/// Mejor resultado de jugar una ficha en cualquier orden, tras el turno de las hormigas.
(double, Campo) mejor(Campo c, Ficha f, List<List<int>> nidos) {
  var m = (double.negativeInfinity, c);
  void prueba(Campo c) {
    final s = c.ganado ? c : c.hormigas().campo, v = valor(s, nidos);
    if (v > m.$1) m = (v, s);
  }

  for (final (a, b) in [(f.a, f.b), if (f.a != f.b) (f.b, f.a)]) {
    prueba(c);
    for (final x in c.opciones(a)) {
      final d = c.ordena(a, x.de, x.a);
      prueba(d);
      if (d.ganado) continue;
      for (final y in d.opciones(b)) {
        prueba(d.ordena(b, y.de, y.a));
      }
    }
  }
  return m;
}

/// Una jugada cualquiera: ficha, orden de las mitades y destinos al azar.
(int, Campo) alguna(Campo c, Mazo z, Random r) {
  final i = r.nextInt(enMano), f = z.mano[i], alReves = r.nextBool();
  for (final o in alReves ? [f.b, f.a] : [f.a, f.b]) {
    final op = c.opciones(o);
    if (op.isEmpty || c.ganado) continue;
    final x = op[r.nextInt(op.length)];
    c = c.ordena(o, x.de, x.a);
  }
  return (i, c.ganado || c.perdido ? c : c.hormigas().campo);
}

/// Juega batallas valorando `mira` jugadas por turno: 1 es al azar, 6 una persona normal y 0 todas.
({int gana, double turnos}) mide(Mapa m, int partidas, int mira, {int semilla = 1}) {
  var g = 0, t = 0;
  final nidos = [for (final e in m.piezas.entries) if (e.value.quien == reina) m.distancias(e.key)];
  for (var k = 0; k < partidas; k++) {
    final r = Random(semilla * 1000 + k), z = Mazo(r);
    var c = Campo.de(m);
    while (!c.ganado && !c.perdido && c.turno < 50) {
      var alto = double.negativeInfinity;
      late Campo sig;
      late int gastada;
      if (mira == 0) {
        for (var h = 0; h < enMano; h++) {
          final x = mejor(c, z.mano[h], nidos);
          if (x.$1 > alto) (alto, sig, gastada) = (x.$1, x.$2, h);
        }
      }
      for (var h = 0; h < mira; h++) {
        final (i, x) = alguna(c, z, r);
        final v = valor(x, nidos);
        if (h == 0 || v > alto) (alto, sig, gastada) = (v, x, i);
      }
      c = sig;
      z.gasta(gastada);
    }
    if (c.ganado && !c.perdido) g++;
    t += c.turno;
  }
  return (gana: 100 * g ~/ partidas, turnos: t / partidas);
}

/// Busca mapas de un capítulo. Las metas son victorias de una persona normal, de más a menos.
void main(List<String> arg) {
  const capitulos = [
    (4, 2, [6], 2, [2, 2, 3, 3, 4], [100, 98, 97, 95, 93]),
    (4, 3, [9], 2, [2, 3, 4, 5], [96, 92, 88, 84, 78]),
    (5, 3, [6, 6], 3, [2, 2, 3, 3, 4], [85, 76, 68, 60, 50]),
  ];
  final salida = <Mapa>[], t = Stopwatch()..start();
  for (final (k, (filas, personajes, reinas, cada, crias, metas)) in capitulos.indexed) {
    if (arg.isNotEmpty && arg.first != '$k') continue;
    final r = Random(20 + k), notas = <Mapa, int>{}, fin = t.elapsed.inSeconds + 40;
    while (notas.length < 45 && t.elapsed.inSeconds < fin) {
      final m = crea(r, filas, personajes, reinas, cada, crias);
      if (m == null) continue;
      final n = mide(m, 100, 6);
      // Fuera los mapas que se ganan sin pensar, los injustos y los que duran demasiado o demasiado poco.
      if (n.turnos < 5 || n.turnos > 28 || mide(m, 60, 1).gana > [75, 45, 25][k] || mide(m, 25, 0).gana < 88) continue;
      notas[m] = n.gana;
    }
    stderr.writeln('capítulo ${k + 1}: ${notas.length} candidatos, ${notas.values.toList()..sort()}');
    for (final meta in metas) {
      final m = (notas.keys.toList()..sort((a, b) => (notas[a]! - meta).abs() - (notas[b]! - meta).abs())).first, n = notas.remove(m)!;
      stderr.writeln('  persona normal $n %, todas las jugadas ${mide(m, 60, 0, semilla: 3).gana} %, al azar ${mide(m, 100, 1, semilla: 3).gana} %, ${mide(m, 100, 6, semilla: 3).turnos.round()} turnos, ${m.x.length} casillas');
      salida.add(Mapa(m.x, m.y, m.caminos, m.cesta, m.piezas, m.cada, m.crias, n));
    }
  }
  stdout.write(jsonEncode([for (final m in salida) m.aJson()]));
}
