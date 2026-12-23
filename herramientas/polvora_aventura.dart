/// Mide la aventura de Pólvora: cuánto gana a la primera, en cada combate, quien empieza, quien se defiende y quien sabe.
/// Uso: dart run herramientas/polvora_aventura.dart novato|normal|experto [segundos] [semilla]
library;

import 'dart:io';
import 'dart:math';

import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/polvora_viaje.dart';

const gente = {'novato': Cabeza('novato', 1, 250, 2.2, .42), 'normal': Cabeza('normal', 2, 900, 1.3, .15), 'experto': Cabeza('experto', 3, 5000, .3, .01)};
void sube(Viaje v) {
  for (var q = v.sube; q != null; q = v.sube) {
    v.aprende(q, v.opcionesDe(q).first);
  }
}

void main(List<String> x) {
  final quien = x[0], yo = gente[quien]!, seg = x.length > 1 ? int.parse(x[1]) : 40, r = Stopwatch()..start(), z = Random(x.length > 2 ? int.parse(x[2]) : 1);
  final prim = <String, List<int>>{}, orden = <String>[];
  var viajes = 0, muertos = 0, jug = 0, comb = 0, max3 = 0, derr = 0;
  final tinos = <double>[];
  while (r.elapsed.inSeconds < seg) {
    final v = Viaje(semilla: z.nextInt(1 << 30));
    while (!v.acabado) {
      final n = v.opciones.length;
      v.elegida = z.nextInt(n);
      final p = v.parada!;
      if (p.pelea) {
        var seguidas = 0;
        while (true) {
          final g = v.partida(p), nom = '${v.cap}.${v.paso} ${p.nombre}';
          g.listo();
          while (g.arena.ganador == null) {
            g.aplica(piensa(g.arena, g.arena.turno == 0 ? yo : g.cabeza, z));
          }
          jug += g.arena.hechas;
          comb++;
          g.cierra();
          final s = v.acaba(g);
          final l = prim.putIfAbsent(nom, () {
            orden.add(nom);
            return [0, 0, 0, 0, 0];
          });
          if (seguidas == 0) {
            l[0]++;
            if (s.gana) l[1]++;
          }
          l[2]++;
          l[3] += g.arena.hechas;
          l[4] += v.banda.length;
          if (s.gana) break;
          derr++;
          if (++seguidas >= 3) max3++;
          if (seguidas > 25) {
            stdout.writeln('ATASCO $nom');
            break;
          }
        }
        sube(v);
        if (v.premio == 2) {
          v.cobra(cartucho: v.botin.firstOrNull);
        } else {
          v.cobra(gente: z.nextInt(3) > 0);
        }
      } else if (p.tipo == Tipo.tienda) {
        for (final g in v.genero) {
          if (g.$2 <= v.monedas) v.compra(g);
        }
      } else {
        final o = p.opciones;
        o[z.nextInt(o.length)].hace(v);
        sube(v);
      }
      v.sigue();
    }
    viajes++;
    muertos += v.caidos.length;
    tinos.add(v.tino);
  }
  stdout.writeln(
    '$quien: $viajes aventuras, ${(comb / viajes).toStringAsFixed(1)} combates, ${(jug / comb).toStringAsFixed(1)} jugadas, derrotas ${(derr / viajes).toStringAsFixed(1)}, tres seguidas ${(max3 / viajes).toStringAsFixed(2)}, caídos ${(muertos / viajes).toStringAsFixed(1)}, tino final ${(tinos.reduce((a, b) => a + b) / viajes).toStringAsFixed(1)}',
  );
  for (final n in orden..sort()) {
    final l = prim[n]!;
    stdout.writeln('  ${n.padRight(34)} a la primera ${100 * l[1] ~/ l[0]} %  jugadas ${(l[3] / l[2]).toStringAsFixed(0)}  banda ${(l[4] / l[2]).toStringAsFixed(1)}');
  }
}
