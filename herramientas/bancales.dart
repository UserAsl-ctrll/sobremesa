/// Mide Bancales con el rival jugando contra sí mismo.
///   dart run herramientas/bancales.dart salir 40 1 [partidas]    cuánto gana quien sale, por tamaño: con eso se ajusta `extra`
///   dart run herramientas/bancales.dart niveles 40 1             si pensar más gana más
///   dart run herramientas/bancales.dart cartas 40 1              cuánto gana cada carta contra no llevar ninguna, y cuánto se usa
///   dart run herramientas/bancales.dart subida 40 1 60           cuánto gana en cada paso alguien que piensa 60
library;

import 'dart:io';
import 'dart:math';

import 'package:sobremesa/bancales_reglas.dart';
import 'package:sobremesa/bancales_subida.dart';

int lentas = 0;
final usadas = <Carta, int>{};

/// Juega hasta el final. Devuelve la ventaja de las negras en puntos.
(double, int) juega(Monte m, int a, int b, Random z) {
  while (!m.acabada && m.hechas < m.total * 3) {
    final r = Stopwatch()..start();
    final i = Cabeza(m, m.turno == 0 ? a : b, z).piensa().jugada;
    lentas = max(lentas, r.elapsedMilliseconds);
    if (i.$1 >= 0) usadas.update(m.manos[m.turno][i.$1].carta, (n) => n + 1, ifAbsent: () => 1);
    m.juega(i);
  }
  final p = m.puntos(finales(m, Cabeza.mapa(m, z)));
  return (p[0] - p[1], m.hechas);
}

void main(List<String> x) {
  final que = x[0], seg = x.length > 1 ? int.parse(x[1]) : 40, z = Random(x.length > 2 ? int.parse(x[2]) : 1), r = Stopwatch()..start();
  bool queda(double p) => r.elapsedMilliseconds < seg * 1000 * p;
  final piensa = x.length > 3 ? int.parse(x[3]) : 100;
  switch (que) {
    case 'salir':
      for (final (k, n) in const [5, 6, 7, 8].indexed) {
        final l = <double>[];
        var t = 0;
        while (queda((k + 1) / 4)) {
          final s = suelta(n, z.nextInt(1 << 30));
          final (d, h) = juega(Monte(n, s.alto, fuentes: s.fuentes, manos: s.manos), piensa, piensa, z);
          l.add(d);
          t += h;
        }
        l.sort();
        String con(double e) => '${100 * l.where((d) => d > e).length ~/ l.length} %';
        stdout.writeln('$n × $n: ${l.length} partidas de ${t ~/ l.length} piedras, mediana ${l[l.length ~/ 2]}; gana quien sale ${con(.5)} con 0,5, ${con(1.5)} con 1,5, ${con(2.5)} con 2,5, ${con(3.5)} con 3,5, ${con(5.5)} con 5,5');
      }
    case 'niveles':
      for (final (k, (a, b)) in const [(10, 40), (40, 130), (130, 400)].indexed) {
        var n = 0, g = 0;
        while (queda((k + 1) / 3)) {
          final s = suelta(7, z.nextInt(1 << 30)), yo = n % 2;
          final (d, _) = juega(s, yo == 0 ? b : a, yo == 0 ? a : b, z);
          if ((d > 0) == (yo == 0)) g++;
          n++;
        }
        stdout.writeln('$b gana a $a: ${100 * g ~/ n} % de $n');
      }
    case 'cartas':
      for (final (k, c) in Carta.values.indexed) {
        var n = 0, g = 0;
        usadas.clear();
        while (queda((k + 1) / Carta.values.length)) {
          final s = suelta(7, z.nextInt(1 << 30)), yo = n % 2, l = [Naipe(c)];
          final (d, _) = juega(Monte(7, s.alto, fuentes: s.fuentes, manos: yo == 0 ? [l, []] : [[], l], extra: s.extra), piensa, piensa, z);
          if ((d > 0) == (yo == 0)) g++;
          n++;
        }
        stdout.writeln('${c.nombre}: gana ${100 * g ~/ n} % de $n; la usa en ${100 * (usadas[c] ?? 0) ~/ n} de cada 100');
      }
    case 'subida':
      for (final (k, p) in subida.indexed) {
        var n = 0, g = 0, t = 0;
        while (queda((k + 1) / subida.length)) {
          final l = <Naipe>[];
          for (var i = 2; i <= k; i++) {
            final o = ofertas(l, z).first;
            final y = conCarta(l, o);
            l
              ..clear()
              ..addAll(y);
          }
          final (d, h) = juega(tablero(p, l, z.nextInt(1 << 30)), piensa, p.partidas, z);
          if (d > 0) g++;
          n++;
          t += h;
        }
        stdout.writeln('${p.nombre} (${p.n} × ${p.n}): gana ${100 * g ~/ n} % de $n, ${t ~/ n} piedras');
      }
  }
  stdout.writeln('Lo más que ha tardado una jugada: $lentas ms');
}
