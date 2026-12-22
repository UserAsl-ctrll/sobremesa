/// Entrena a los rivales de Picante: juega rondas contra sí misma y se queda con lo que no se deja explotar
/// (minimización de arrepentimiento, el método de las IA de póker).
/// Uso: dart run herramientas/entrena.dart > assets/picante_ia.json
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:sobremesa/picante_ia.dart';

class Nodo {
  Nodo(this.jugadas) : pena = Float64List(jugadas.length), suma = Float64List(jugadas.length), plan = Float64List(jugadas.length);
  final List<Grupo?> jugadas;
  final Float64List pena, suma, plan;

  void decide() {
    var t = 0.0;
    for (final x in pena) {
      if (x > 0) t += x;
    }
    for (var i = 0; i < plan.length; i++) {
      plan[i] = t > 0 ? max(0, pena[i]) / t : 1 / plan.length;
    }
  }
}

final nodos = <int, Nodo>{};
final r = Random(1);

int elige(List<double> p) {
  var x = r.nextDouble();
  for (var i = 0; i < p.length - 1; i++) {
    if ((x -= p[i]) < 0) return i;
  }
  return p.length - 1;
}

/// Picantes que gana quien aprende (`yo` = 0 si le toca) desde esta situación.
double juega(Grupo mia, Grupo otra, Grupo? servido, bool aprende, double peso) {
  final n = servido?.total ?? 0, s = nodos[situacion(mia, n, otra.total)] ??= Nodo(jugadas(mia, n, otra.total));
  s.decide();
  double tras(Grupo? j) {
    if (j == null) {
      final gana = servido!.malas > 0 ? 1.0 : (servido.dobles > 0 ? -2.0 : -1.0);
      return aprende ? gana : -gana;
    }
    return juega(otra, mia.menos(j), j, !aprende, peso);
  }

  if (!aprende) {
    for (var i = 0; i < s.plan.length; i++) {
      s.suma[i] += peso * s.plan[i];
    }
    return tras(s.jugadas[elige(s.plan)]);
  }
  final plan = [...s.plan], v = [for (final j in s.jugadas) tras(j)];
  var media = 0.0;
  for (var i = 0; i < v.length; i++) {
    media += plan[i] * v[i];
  }
  for (var i = 0; i < v.length; i++) {
    s.pena[i] = max(0, s.pena[i] + v[i] - media);
  }
  return media;
}

void main(List<String> arg) {
  final rondas = arg.isEmpty ? 1500000 : int.parse(arg.first), t = Stopwatch()..start();
  // En la baraja hay, para cada plato, 2 dobles, 8 sencillas y 20 malas.
  final m = [for (var i = 0; i < 30; i++) i < 2 ? 0 : (i < 10 ? 1 : 2)];
  Grupo mano(int desde) {
    final c = [0, 0, 0];
    for (var i = desde; i < desde + 5; i++) {
      c[m[i]]++;
    }
    return (dobles: c[0], buenas: c[1], malas: c[2]);
  }

  for (var k = 1; k <= rondas; k++) {
    for (var i = 0; i < 10; i++) {
      final j = i + r.nextInt(30 - i), x = m[i];
      m[i] = m[j];
      m[j] = x;
    }
    juega(mano(0), mano(5), null, k.isEven, k / rondas);
  }
  stderr.writeln('${nodos.length} situaciones, $rondas rondas, ${t.elapsed.inSeconds} s');
  stdout.write(jsonEncode({
    for (final e in nodos.entries)
      if (e.value.suma.any((x) => x > 0)) '${e.key}': [for (final x in e.value.suma) (1000 * x / e.value.suma.reduce((a, b) => a + b)).round()],
  }));
}
