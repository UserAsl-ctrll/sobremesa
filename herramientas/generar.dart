/// Crea los niveles de los dos juegos en solitario.
/// Uso: dart run herramientas/generar.dart > assets/niveles.json
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:sobremesa/bocado_reglas.dart' as b;
import 'package:sobremesa/croqueta_reglas.dart';


/// Construye un camino de bocados y comprueba que sea el único.
b.Reto? reto(Random r, int n, List<b.Pieza> tipos, int huecos, bool rey) {
  final celdas = [for (var i = 0; i < 25; i++) i]..shuffle(r), h = {...celdas.take(huecos)};
  final inicio = celdas[huecos], ahora = tipos[r.nextInt(tipos.length)], luego = tipos[r.nextInt(tipos.length)], piezas = <int, b.Pieza>{};
  var yo = inicio, s = ahora, t = luego;
  for (var k = 0; k < n; k++) {
    final op = b.Tablero(yo, s, t, const {}, h).alcance(soloPiezas: false).where((x) => x != inicio && !piezas.containsKey(x)).toList();
    if (op.isEmpty) return null;
    yo = op[r.nextInt(op.length)];
    s = t;
    t = rey && k == n - 1 ? b.Pieza.rey : tipos[r.nextInt(tipos.length)];
    piezas[yo] = t;
  }
  // Se barajan para que el orden guardado no delate la solución.
  final orden = piezas.keys.toList()..shuffle(r);
  final x = b.Reto(inicio, ahora, luego, {for (final i in orden) i: piezas[i]!}, h, const [], 0), e = b.Tablero.de(x).explora();
  if (e.soluciones.length != 1 || {...piezas.values, ahora, luego}.length < min(tipos.length, 3)) return null;
  return b.Reto(inicio, ahora, luego, x.piezas, h, e.soluciones.single, e.trampas);
}

List<b.Reto> retos(Random r) {
  final salida = <b.Reto>[];
  const c = b.Pieza.caballo, a = b.Pieza.alfil, t = b.Pieza.torre, d = b.Pieza.dama, q = b.Pieza.peon;
  // (cuántos, piezas mínimas y máximas, tipos, huecos, rey al final)
  for (final (n, min, max, tipos, huecos, rey) in [(8, 3, 4, [t, a], 0, false), (8, 5, 6, [t, a, c], 0, false), (8, 6, 8, [t, a, c, q], 3, false), (8, 7, 9, [t, a, c, d, q], 4, true), (8, 9, 11, [t, a, c, d, q], 4, true)]) {
    final l = <b.Reto>[];
    while (l.length < 120) {
      final x = reto(r, min + r.nextInt(max - min + 1), tipos, huecos, rey);
      if (x != null && (salida.isEmpty && l.length < 30 || x.dificultad > 0)) l.add(x);
    }
    l.sort((x, y) => x.dificultad * 3 + x.piezas.length - y.dificultad * 3 - y.piezas.length);
    salida.addAll([for (var i = 0; i < n; i++) l[i * l.length * 9 ~/ (n * 10)]]);
  }
  return salida;
}

/// Reparte el plano en salas conectadas, haciéndolas crecer al azar.
List<int> salas(Random r, int n) {
  final s = List.filled(25, -1), c = [for (var i = 0; i < 25; i++) i]..shuffle(r);
  for (var i = 0; i < n; i++) {
    s[c[i]] = i;
  }
  while (s.contains(-1)) {
    final i = r.nextInt(25), v = Plano.vecinas(i);
    if (s[i] < 0) s[i] = s[v[r.nextInt(v.length)]];
  }
  return s;
}

Plano plano(Random r, int nSalas, List<Tipo> tipos, int maxFichas) {
  while (true) {
    final s = salas(r, nSalas);
    if ([for (var i = 0; i < nSalas; i++) s.where((x) => x == i).length].any((x) => x < 3 || x > 9)) continue;
    final filas = [0, 1, 2, 3, 4]..shuffle(r), sitio = [for (var p = 0; p < 5; p++) filas[p] * 5 + p]..shuffle(r);
    final libres = [for (var i = 0; i < 25; i++) if (!sitio.contains(i)) i]..shuffle(r);
    final cosas = {for (var i = 0; i < 7; i++) libres[i]: Cosa.values[i % 4]};
    final q = ([0, 1, 2, 3, 4]..shuffle(r)).take(4).toList();
    final base = Plano(s, cosas, q, const [], sitio, 0);
    if (!base.unCulpable(sitio)) continue;
    final todas = [
      for (final t in tipos)
        for (var p = 0; p < 4; p++)
          for (var x = 0; x < (t.index < 2 ? nSalas : 4); x++)
            if (t.index < 4 || (x != p && (t != Tipo.misma || p < x))) Ficha(t, p, x),
    ].where((f) => f.cumple(base, sitio[f.a], f.deDos ? sitio[f.b] : 0)).toList()..shuffle(r);
    for (var k = 0; k < 12; k++) {
      var f = (todas..shuffle(r)).take(maxFichas + 3).toList();
      Plano con(List<Ficha> l) => Plano(s, cosas, q, l, sitio, 0);
      if (con(f).razona() == null) continue;
      for (final x in [...f]) {
        final sin = f.where((y) => y != x).toList();
        if (con(sin).razona() != null) f = sin;
      }
      // Que la culpable no salga de una ficha directa y que haya variedad.
      if (f.length > maxFichas || f.map((x) => x.tipo).toSet().length < min(3, tipos.length)) continue;
      final culpable = base.culpable;
      if (f.any((x) => x.tipo == Tipo.sala && x.a == culpable)) continue;
      return Plano(s, cosas, q, f, sitio, con(f).razona()!.coste);
    }
  }
}

List<Plano> planos(Random r) {
  final salida = <Plano>[];
  for (final (n, s, t, m) in [
    (8, 3, [Tipo.sala, Tipo.junto, Tipo.izquierda], 5),
    (10, 4, [Tipo.sala, Tipo.junto, Tipo.izquierda, Tipo.encima, Tipo.nosala], 6),
    (10, 4, [Tipo.junto, Tipo.nojunto, Tipo.izquierda, Tipo.encima, Tipo.nosala, Tipo.misma], 7),
    (12, 5, [Tipo.junto, Tipo.nojunto, Tipo.izquierda, Tipo.encima, Tipo.nosala, Tipo.misma], 8),
  ]) {
    final l = [for (var i = 0; i < 60; i++) plano(r, s, t, m)]..sort((x, y) => x.dificultad - y.dificultad);
    salida.addAll([for (var i = 0; i < n; i++) l[i * l.length * 9 ~/ (n * 10)]]);
  }
  return salida;
}

void main() {
  final t = Stopwatch()..start(), r = retos(Random(5));
  stderr.writeln('retos ${r.length} en ${t.elapsedMilliseconds} ms: ${[for (final x in r) '${x.piezas.length}/${x.dificultad}']}');
  final p = planos(Random(6));
  stderr.writeln('planos ${p.length} en ${t.elapsedMilliseconds} ms: ${[for (final x in p) '${x.fichas.length}/${x.dificultad}']}');
  stdout.write(jsonEncode({'bocado': [for (final x in r) x.aJson()], 'croqueta': [for (final x in p) x.aJson()]}));
}
