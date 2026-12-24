/// Las reglas de Cadena de almas: acertijos de una sola pieza.
///
/// Solo se mueve comiendo, y al comer te quedas con el alma: pasas a moverte como quien te has comido.
/// Hay que acabar con todos, y el rey tiene que ser el último. Cada tablero tiene una única solución, comprobada al hacerlo.
library;

import 'dart:math';

import 'polvora_reglas.dart' show Ficha;

class Cadena {
  Cadena._(this.lado, this.yo, this.f, this.quedan, this.muros);

  /// El acertijo de un nivel, desde 1. El mismo número da siempre el mismo.
  factory Cadena.nivel(int n) => Cadena.de(n * 104729, n);

  /// El de un día: igual para todo el mundo, y de dificultad media.
  factory Cadena.dia(int dia) => Cadena.de(dia * 7907 + 3, 14);

  /// Uno nuevo de esa dificultad. Se hacen varios con solución única y se escoge el que más se parece a lo que toca.
  factory Cadena.de(int semilla, int nivel) {
    final z = Random(semilla), cuantos = min(9, 3 + nivel ~/ 4), lado = cuantos < 6 ? 4 : 5, trampas = min(9, nivel ~/ 3);
    Cadena? mejor;
    var cerca = 1 << 30, buenos = 0;
    for (var t = 0; t < 3000 && buenos < 8; t++) {
      final x = _prueba(z, lado, cuantos);
      if (x == null) continue;
      buenos++;
      final d = (x._trampas() - trampas).abs();
      if (d < cerca) (mejor, cerca) = (x, d);
    }
    return mejor ?? (cuantos > 3 ? Cadena.de(semilla + 1, nivel - 4) : Cadena.de(semilla + 1, nivel));
  }

  final int lado;

  /// Dónde está la pieza y cómo se mueve ahora.
  int yo;
  Ficha f;
  final Map<int, Ficha> quedan;
  final Set<int> muros;

  bool get hecha => quedan.isEmpty;
  bool get atascada => !hecha && destinos.isEmpty;

  /// Se camina hacia delante, dejando a alguien en cada parada, y luego se mira que no haya otro camino.
  static Cadena? _prueba(Random z, int lado, int cuantos) {
    const gente = [Ficha.peon, Ficha.caballo, Ficha.caballo, Ficha.alfil, Ficha.alfil, Ficha.torre, Ficha.torre, Ficha.dama];
    final n = lado * lado, muros = {for (var k = 0; k < z.nextInt(3); k++) z.nextInt(n)}, x = Cadena._(lado, z.nextInt(n), gente[z.nextInt(gente.length)], {}, muros);
    if (muros.contains(x.yo)) return null;
    final inicio = x.yo, pieza = x.f, usadas = {x.yo}, puestos = <int, Ficha>{};
    for (var k = 0; k < cuantos; k++) {
      final l = [for (final c in x._alcance()) if (!usadas.contains(c)) c];
      if (l.isEmpty) return null;
      final a = l[z.nextInt(l.length)];
      usadas.add(a);
      x
        ..yo = a
        ..f = puestos[a] = k == cuantos - 1 ? Ficha.rey : gente[z.nextInt(gente.length)];
    }
    // Barajados: el orden en que están guardados no dice nada de la solución.
    final orden = puestos.keys.toList()..sort(), r = Cadena._(lado, inicio, pieza, {for (final c in orden) c: puestos[c]!}, muros);
    return r.soluciones(2) == 1 ? r : null;
  }

  static const _rectas = [(0, -1), (1, 0), (0, 1), (-1, 0)], _diagonales = [(1, -1), (1, 1), (-1, 1), (-1, -1)];
  static const _eles = [(1, -2), (2, -1), (2, 1), (1, 2), (-1, 2), (-2, 1), (-2, -1), (-1, -2)];

  /// Las casillas que se alcanzan desde donde está, parando en lo primero que haya.
  Iterable<int> _alcance() sync* {
    final (dirs, lejos) = switch (f) { Ficha.peon => (_diagonales, false), Ficha.caballo => (_eles, false), Ficha.alfil => (_diagonales, true), Ficha.torre => (_rectas, true), Ficha.dama => ([..._rectas, ..._diagonales], true), Ficha.rey => ([..._rectas, ..._diagonales], false) };
    for (final (dx, dy) in dirs) {
      var c = yo % lado + dx, r = yo ~/ lado + dy;
      while (c >= 0 && r >= 0 && c < lado && r < lado && !muros.contains(r * lado + c)) {
        yield r * lado + c;
        if (!lejos || quedan.containsKey(r * lado + c)) break;
        c += dx;
        r += dy;
      }
    }
  }

  /// A quién se puede comer. Al rey, solo si es el último.
  List<int> get destinos => [for (final c in _alcance()) if (quedan[c] case final x? when x != Ficha.rey || quedan.length == 1) c];

  void come(int c) {
    f = quedan.remove(c)!;
    yo = c;
  }

  Cadena copia() => Cadena._(lado, yo, f, {...quedan}, muros);

  /// Cuántas maneras hay de acabar, contando hasta `tope`.
  int soluciones(int tope) {
    if (hecha) return 1;
    var n = 0;
    for (final c in destinos) {
      n += (copia()..come(c)).soluciones(tope - n);
      if (n >= tope) break;
    }
    return n;
  }

  /// Los pasos que faltan, si desde aquí se puede acabar.
  List<int>? get solucion {
    if (hecha) return const [];
    for (final c in destinos) {
      if ((copia()..come(c)).solucion case final l?) return [c, ...l];
    }
    return null;
  }

  /// Cuántas veces hay por dónde equivocarse siguiendo el buen camino.
  int _trampas() {
    final x = copia();
    var n = 0;
    for (final c in solucion!) {
      n += x.destinos.length - 1;
      x.come(c);
    }
    return n;
  }

  int get trampas => _trampas();
}
