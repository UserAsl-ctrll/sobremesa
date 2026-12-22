/// Crea casos con solución única en los que hacen falta todas las frases.
///
/// Uso: dart run herramientas/casos.dart > casos.json
/// Salen sin pregunta ni confesión: esos textos se escriben a mano en `assets/ultimo.json`.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:sobremesa/ultimo_reglas.dart';

List<Frase> frasesDe(int q, int n) => [
      for (var a = 0; a < n; a++)
        if (a != q) ...[
          for (final t in [Tipo.antes, Tipo.despues, Tipo.justo, Tipo.primero, Tipo.miente, if (n > 3) Tipo.tarde]) Frase(t, q, a),
          for (var b = 0; b < n; b++)
            if (b != q && b != a) ...[Frase(Tipo.par, q, a, b), if (a < b && n > 3) Frase(Tipo.seguidos, q, a, b)],
        ],
      for (var k = 0; k < n; k++) Frase(Tipo.puesto, q, k),
    ];

/// Imita a una persona: supone culpable a cada cual y va tachando puestos frase a frase.
/// Devuelve cuántos pasos cuesta, o null si en algún momento habría que probar a ciegas.
int? razona(Caso c) {
  final n = c.n;
  var total = 0, vivas = 0;
  for (var z = 0; z < n; z++) {
    var libres = [for (final o in ordenes(n)) if (o[z] == n - 1) o];
    var pasos = 1;
    // Cada paso usa una sola frase sobre lo que ya se sabe de cada persona.
    final puede = [for (var p = 0; p < n; p++) {for (final o in libres) o[p]}];
    var cambia = true, roto = false;
    while (cambia && !roto) {
      cambia = false;
      for (final f in c.frases) {
        final ok = [for (final o in libres) if ([for (var p = 0; p < n; p++) p].every((p) => puede[p].contains(o[p])) && f.cierta(o) != (f.quien == z)) o];
        if (ok.isEmpty) {
          roto = true;
          pasos++;
          break;
        }
        for (var p = 0; p < n; p++) {
          final s = {for (final o in ok) o[p]};
          if (s.length < puede[p].length) {
            puede[p].retainAll(s);
            cambia = true;
            pasos++;
          }
        }
      }
    }
    total += pasos;
    if (!roto) {
      vivas++;
      if (puede.any((s) => s.length > 1)) return null;
    }
  }
  return vivas == 1 ? total : null;
}

Caso crea(int n, Random azar) {
  final todos = ordenes(n), f = [for (var q = 0; q < n; q++) frasesDe(q, n)];
  while (true) {
    final o = todos[azar.nextInt(todos.length)];
    final fr = [
      for (var q = 0; q < n; q++) () {
          final l = [for (final x in f[q]) if (x.cierta(o) != (o[q] == n - 1)) x];
          return l[azar.nextInt(l.length)];
        }(),
    ];
    final tipos = [for (final x in fr) x.tipo];
    if (tipos.toSet().length < min(n, 4) || tipos.where((t) => t == Tipo.miente).length > 1) continue;
    final quienes = ([0, 1, 2, 3, 4]..shuffle(azar)).take(n).toList();
    final c = Caso(quienes, o, fr, 0);
    if (todos.where((x) => c.fallos(x).isEmpty).length != 1) continue;
    // Si sobra una frase, el caso tiene paja.
    bool sobra(int q) => todos.where((x) => c.fallos(x).difference({q}).isEmpty).length == 1;
    if (n > 3 && [for (var q = 0; q < n; q++) q].any(sobra)) continue;
    final d = razona(c);
    if (d != null) return Caso(quienes, o, fr, d);
  }
}

void main() {
  final azar = Random(12), salida = <Caso>[], firmas = <String>{};
  for (final (n, cuantos) in [(3, 3), (4, 5), (5, 12)]) {
    // Reserva amplia, repartida de fácil a difícil, sin repetir combinación de frases ni abusar de un culpable.
    final l = [for (var i = 0; i < 250; i++) crea(n, azar)]..sort((a, b) => a.dificultad - b.dificultad);
    for (var i = 0; i < cuantos; i++) {
      for (var j = i * (l.length - 1) ~/ (cuantos - 1); ; j = (j + (i * 2 < cuantos ? 1 : -1)) % l.length) {
        final c = l[j], firma = '$n${([for (final f in c.frases) f.tipo.name]..sort())}', k = c.quienes[c.culpable];
        final seguido = salida.isNotEmpty && salida.last.quienes[salida.last.culpable] == k;
        final veces = salida.where((x) => x.quienes[x.culpable] == k).length;
        if (seguido || veces >= 4 || !firmas.add(firma)) continue;
        salida.add(c);
        break;
      }
    }
  }
  stdout.writeln(const JsonEncoder.withIndent(' ').convert([for (final c in salida) c.aJson()]));
}
