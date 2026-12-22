/// La última croqueta: deducción en un plano. Sin interfaz.
///
/// Cuatro sospechosos y la croqueta, uno por fila y uno por columna. Las pistas son fichas de dominó.
/// Quien comparte sala con la croqueta es culpable, y siempre es una sola persona.
library;

const tam = 5, croqueta = 4;
enum Cosa { planta, lampara, taza, tele }

const nombreCosa = ['una planta', 'una lámpara', 'una taza', 'una tele'];
const nombreSala = ['la sala roja', 'la sala azul', 'la sala verde', 'la sala morada', 'la sala blanca'];

/// sala / nosala: persona `a` y sala `b`. junto / nojunto: persona `a` y cosa `b` (arriba, abajo o a los lados).
/// misma / izquierda / encima: personas `a` y `b`.
enum Tipo { sala, nosala, junto, nojunto, misma, izquierda, encima }

class Ficha {
  const Ficha(this.tipo, this.a, this.b);
  Ficha.deJson(List<dynamic> j) : tipo = Tipo.values[j[0] as int], a = j[1] as int, b = j[2] as int;
  List<int> aJson() => [tipo.index, a, b];
  final Tipo tipo;
  final int a, b;
  bool get deDos => tipo.index >= Tipo.misma.index;

  /// `x` es la casilla de `a`; `y`, la de `b` si es una persona.
  bool cumple(Plano p, int x, int y) => switch (tipo) {
        Tipo.sala => p.salas[x] == b,
        Tipo.nosala => p.salas[x] != b,
        Tipo.junto => p.junto(x, b),
        Tipo.nojunto => !p.junto(x, b),
        Tipo.misma => p.salas[x] == p.salas[y],
        Tipo.izquierda => x % tam < y % tam,
        Tipo.encima => x ~/ tam < y ~/ tam,
      };

  String texto(String Function(int) n) => switch (tipo) {
        Tipo.sala => '${n(a)} está en ${nombreSala[b]}',
        Tipo.nosala => '${n(a)} no está en ${nombreSala[b]}',
        Tipo.junto => '${n(a)} está al lado de ${nombreCosa[b]}',
        Tipo.nojunto => '${n(a)} no está al lado de ${nombreCosa[b]}',
        Tipo.misma => '${n(a)} y ${n(b)} están en la misma sala',
        Tipo.izquierda => '${n(a)} está más a la izquierda que ${n(b)}',
        Tipo.encima => '${n(a)} está más arriba que ${n(b)}',
      };
}

class Plano {
  Plano(this.salas, this.cosas, this.quienes, this.fichas, this.sitios, this.dificultad);
  Plano.deJson(Map<String, dynamic> j)
      : salas = (j['s'] as List).cast<int>(),
        cosas = {for (final c in j['o'] as List) (c as List)[0] as int: Cosa.values[c[1] as int]},
        quienes = (j['q'] as List).cast<int>(),
        fichas = [for (final f in j['f'] as List) Ficha.deJson(f as List)],
        sitios = (j['r'] as List).cast<int>(),
        dificultad = j['d'] as int;
  Map<String, Object> aJson() => {'s': salas, 'o': [for (final c in cosas.entries) [c.key, c.value.index]], 'q': quienes, 'f': [for (final f in fichas) f.aJson()], 'r': sitios, 'd': dificultad};

  final List<int> salas;
  final Map<int, Cosa> cosas;

  /// Personaje de cada sospechoso (0 a 3).
  final List<int> quienes;
  final List<Ficha> fichas;

  /// Solución: casilla de cada sospechoso y, al final, la de la croqueta.
  final List<int> sitios;
  final int dificultad;

  static List<int> vecinas(int x) => [if (x % tam > 0) x - 1, if (x % tam < tam - 1) x + 1, if (x >= tam) x - tam, if (x < tam * (tam - 1)) x + tam];
  bool junto(int x, int cosa) => vecinas(x).any((v) => cosas[v]?.index == cosa);

  int culpableDe(List<int> s) => [for (var p = 0; p < croqueta; p++) if (salas[s[p]] == salas[s[croqueta]]) p].single;
  int get culpable => culpableDe(sitios);

  /// Fichas que no cuadran con una colocación completa.
  Set<int> fallos(List<int> s) => {for (final (i, f) in fichas.indexed) if (!f.cumple(this, s[f.a], f.deDos ? s[f.b] : 0)) i};
  static bool repite(Iterable<int> s) => s.map((x) => x % tam).toSet().length < s.length || s.map((x) => x ~/ tam).toSet().length < s.length;

  /// ¿Hay exactamente un sospechoso con la croqueta?
  bool unCulpable(List<int> s) => [for (var p = 0; p < croqueta; p++) if (salas[s[p]] == salas[s[croqueta]]) p].length == 1;

  /// Razona como una persona: tacha casillas mirando una ficha o una fila/columna cada vez.
  /// Devuelve los pasos (ficha usada o -1, persona y casilla que queda) o null si habría que probar a ciegas.
  ({int coste, List<({int ficha, int quien, int casilla})> pasos})? razona() {
    final d = [for (var p = 0; p < tam; p++) {for (var x = 0; x < tam * tam; x++) if (!cosas.containsKey(x)) x}];
    final pasos = <({int ficha, int quien, int casilla})>[];
    var coste = 0;
    bool quita(int p, bool Function(int) fuera, int ficha) {
      final n = d[p].length;
      if (n == 1) return false;
      d[p].removeWhere(fuera);
      if (d[p].length == n) return false;
      coste++;
      if (d[p].length == 1) pasos.add((ficha: ficha, quien: p, casilla: d[p].single));
      return true;
    }

    var cambia = true;
    while (cambia) {
      cambia = false;
      for (final (i, f) in fichas.indexed) {
        if (f.deDos) {
          cambia |= quita(f.a, (x) => !d[f.b].any((y) => x % tam != y % tam && x ~/ tam != y ~/ tam && f.cumple(this, x, y)), i);
          cambia |= quita(f.b, (y) => !d[f.a].any((x) => x % tam != y % tam && x ~/ tam != y ~/ tam && f.cumple(this, x, y)), i);
        } else {
          cambia |= quita(f.a, (x) => !f.cumple(this, x, 0), i);
        }
      }
      for (var p = 0; p < tam; p++) {
        if (d[p].length == 1) {
          final z = d[p].single;
          for (var q = 0; q < tam; q++) {
            if (q != p) cambia |= quita(q, (x) => x % tam == z % tam || x ~/ tam == z ~/ tam, -1);
          }
        }
        // Una fila o columna en la que solo cabe una persona es suya. Y si una persona solo cabe en una fila, la fila es suya.
        for (final fila in [true, false]) {
          int l(int x) => fila ? x ~/ tam : x % tam;
          final caben = [for (var q = 0; q < tam; q++) if (d[q].any((x) => l(x) == p)) q];
          if (caben.isEmpty) return null;
          if (caben.length == 1) cambia |= quita(caben.single, (x) => l(x) != p, -1);
          final ls = {for (final x in d[p]) l(x)};
          if (ls.length == 1) {
            for (var q = 0; q < tam; q++) {
              if (q != p) cambia |= quita(q, (x) => l(x) == ls.single, -1);
            }
          }
        }
        if (d.any((s) => s.isEmpty)) return null;
      }
    }
    return d.every((s) => s.length == 1) ? (coste: coste, pasos: pasos) : null;
  }
}
