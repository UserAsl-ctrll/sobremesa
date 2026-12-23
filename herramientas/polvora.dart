/// Mide el equilibrio de Pólvora jugando miles de partidas contra sí misma.
/// Uso: dart run herramientas/polvora.dart asalto|cartas|piezas|duelo [segundos] [semilla]
library;

import 'dart:io';
import 'dart:math';

import 'package:sobremesa/polvora_reglas.dart';

/// Quien juega «como una persona» en las medidas.
const persona = Cabeza('persona', 2, 2500, .5);

int juega(Arena a, Cabeza c0, Cabeza c1, Random z) {
  var n = 0;
  while (a.ganador == null) {
    a = a.juega(piensa(a, a.turno == 0 ? c0 : c1, z));
    if (++n > 600) throw 'no acaba';
  }
  return a.ganador!;
}

void main(List<String> x) {
  final seg = x.length > 1 ? int.parse(x[1]) : 40, z = Random(x.length > 2 ? int.parse(x[2]) : 1), reloj = Stopwatch()..start();
  bool queda(double parte) => reloj.elapsedMilliseconds < seg * 1000 * parte;
  switch (x.first) {
    case 'asalto':
      for (var nivel = 0; nivel < 4; nivel++) {
        final llega = List.filled(9, 0), gana = List.filled(9, 0);
        var n = 0, turnos = 0, poderes = 0;
        final retos = {for (final r in Reto.values) r: [0, 0]};
        while (queda((nivel + 1) / 4)) {
          n++;
          final p = Partida.asalto(nivel: nivel, semilla: z.nextInt(1 << 30));
          while (p.fase != Fase.fin) {
            p.listo();
            llega[p.ronda]++;
            while (p.arena.ganador == null) {
              final m = piensa(p.arena, p.arena.turno == 0 ? persona : p.cabeza, z);
              if (m.$1 >= poder) poderes++;
              p.aplica(m);
              turnos++;
            }
            if (p.arena.ganador == 0) {
              gana[p.ronda]++;
              retos[p.reto]![0]++;
              if (p.marcas.cumple(p.reto!)) retos[p.reto]![1]++;
            }
            p.cierra();
            if (p.fase == Fase.tienda) {
              p.compraSola(z);
              p.sigue();
            }
          }
        }
        if (n > 0) stdout.writeln('${dificultades[nivel]}: $n asaltos, completos ${(100 * gana[8] / n).round()} %, turnos por asalto ${turnos ~/ n}. Por tablero: ${[for (var i = 0; i < 9; i++) llega[i] == 0 ? '-' : '${(100 * gana[i] / llega[i]).round()}'].join(' ')}. Poderes por tablero ${(poderes / llega.reduce((a, b) => a + b)).toStringAsFixed(1)}. Retos: ${[for (final MapEntry(key: r, value: v) in retos.entries) '${r.name} ${v[0] == 0 ? '-' : (100 * v[1] / v[0]).round()}'].join(', ')}');
      }
    case 'cartas':
      // Mismo ejército para los dos; uno lleva el cartucho. 50 % sería inútil.
      for (final c in Cartucho.values) {
        var n = 0, g = 0;
        while (queda((c.index + 1) / Cartucho.values.length)) {
          final e = [Ficha.peon, Ficha.peon, Ficha.peon, Ficha.caballo, Ficha.alfil, Ficha.torre, if (c.para.contains(Ficha.dama)) Ficha.dama, if (c.para.contains(Ficha.rey)) Ficha.rey], b = n % 2;
          final r = c == Cartucho.paracaidas || n % 4 > 1 ? [Ficha.caballo] : <Ficha>[];
          final a = monta(5, 6, [anonimos(e), anonimos(e)], [anonimos(r), anonimos(r)], [b == 0 ? c.bit : 0, b == 1 ? c.bit : 0], z.nextInt(3), z, empieza: n ~/ 2 % 2);
          if (juega(a, persona, persona, z) == b) g++;
          n++;
        }
        stdout.writeln('${c.nombre.padRight(20)} gana ${(100 * g / n).round()} % de $n');
      }
    case 'piezas':
      // Con el mismo grupo de base, qué gana a qué: ninguna pieza debería mandar sola.
      const c = Ficha.caballo, a = Ficha.alfil, t = Ficha.torre, d = Ficha.dama, p = Ficha.peon, r = Ficha.rey;
      const pares = [([d], [c, a]), ([d], [t, c]), ([d], [c, c]), ([d], [t, a]), ([t], [c]), ([t], [a]), ([c], [a]), ([r], [c])];
      for (final (k, (x1, x2)) in pares.indexed) {
        var n = 0, g = 0;
        while (queda((k + 1) / pares.length)) {
          final b = n % 2, e1 = anonimos([p, p, p, c, a, ...x1]), e2 = anonimos([p, p, p, c, a, ...x2]);
          if (juega(monta(5, 6, b == 0 ? [e1, e2] : [e2, e1], [[], []], [0, 0], z.nextInt(3), z, empieza: n ~/ 2 % 2), persona, persona, z) == b) g++;
          n++;
        }
        stdout.writeln('${x1.map((f) => f.nombre).join('+')} contra ${x2.map((f) => f.nombre).join('+')}: ${(100 * g / n).round()} % de $n');
      }
    case 'duelo':
      var n = 0, primero = 0, turnos = 0;
      final veces = <int, int>{};
      while (queda(.6)) {
        final p = Partida.duelo(personas: 2, semilla: z.nextInt(1 << 30));
        while (p.fase != Fase.fin) {
          p.listo();
          p.listo();
          final e = p.arena.turno;
          while (p.arena.ganador == null) {
            p.aplica(piensa(p.arena, persona, z));
            turnos++;
          }
          n++;
          if (p.arena.ganador == e) primero++;
          p.cierra();
          if (p.fase == Fase.subasta) {
            p.puja(z.nextInt(p.dinero + 1));
            p.puja(z.nextInt(p.dinero + 1));
            p.adjudica();
          }
          while (p.fase == Fase.tienda) {
            p.compraSola(z);
            p.sigue();
          }
        }
        veces.update(p.victorias[0] + p.victorias[1], (v) => v + 1, ifAbsent: () => 1);
      }
      stdout.writeln('Quien empieza gana ${(100 * primero / n).round()} % de $n rondas; ${turnos ~/ n} turnos por ronda; rondas por duelo $veces');
      for (var k = 0; k < 3; k++) {
        var g = 0, m = 0;
        while (queda(.6 + .4 * (k + 1) / 3)) {
          final b = m % 2, a = monta(5, 6, [anonimos(salidaDuelo), anonimos(salidaDuelo)], [[], []], [0, 0], 1, z, empieza: m ~/ 2 % 2);
          if (juega(a, cabezas[b == 0 ? k + 1 : k], cabezas[b == 1 ? k + 1 : k], z) == b) g++;
          m++;
        }
        stdout.writeln('${cabezas[k + 1].nombre} gana a ${cabezas[k].nombre} ${m == 0 ? '-' : (100 * g / m).round()} % de $m');
      }
  }
}
