/// El último en entrar: ordena quién llegó y descubre al culpable. Sin interfaz.
///
/// Varios personajes entran de uno en uno. Quien entra en último lugar es culpable y miente;
/// los demás dicen la verdad.
library;

const puestos = ['primer', 'segundo', 'tercer', 'cuarto', 'quinto'];

/// `orden[p]` es el puesto (desde 0) en el que entró la persona `p` del caso.
typedef Orden = List<int>;

enum Tipo { antes, despues, justo, puesto, primero, tarde, par, seguidos, miente }

/// Lo que dice `quien`. `a` y `b` son otras personas del caso, o un puesto en `Tipo.puesto`.
class Frase {
  const Frase(this.tipo, this.quien, this.a, [this.b = 0]);
  Frase.deJson(List<dynamic> j, this.quien) : tipo = Tipo.values.byName(j[0] as String), a = j[1] as int, b = j[2] as int;
  List<Object> aJson() => [tipo.name, a, b];
  final Tipo tipo;
  final int quien, a, b;

  bool cierta(Orden o) => switch (tipo) {
        Tipo.antes => o[quien] < o[a],
        Tipo.despues => o[quien] > o[a],
        Tipo.justo => o[quien] == o[a] + 1,
        Tipo.puesto => o[quien] == a,
        Tipo.primero => o[a] == 0,
        Tipo.tarde => o[a] > 1,
        Tipo.par => o[a] < o[b],
        Tipo.seguidos => (o[a] - o[b]).abs() == 1,
        Tipo.miente => o[a] == o.length - 1,
      };

  String texto(String Function(int) n) {
    final x = tipo == Tipo.puesto ? '' : n(a);
    return switch (tipo) {
      Tipo.antes => 'Entré antes que $x',
      Tipo.despues => 'Entré después de $x',
      Tipo.justo => 'Entré justo después de $x',
      Tipo.puesto => 'Entré en ${puestos[a]} lugar',
      Tipo.primero => '$x entró en primer lugar',
      Tipo.tarde => '$x no entró ni en primer ni en segundo lugar',
      Tipo.par => '$x entró antes que ${n(b)}',
      Tipo.seguidos => '$x y ${n(b)} entraron en puestos seguidos',
      Tipo.miente => '$x miente',
    };
  }
}

class Caso {
  Caso(this.quienes, this.orden, this.frases, this.dificultad, {this.pregunta = '', this.confesion = ''});
  Caso.deJson(Map<String, dynamic> j)
      : quienes = (j['quienes'] as List).cast<int>(),
        orden = (j['orden'] as List).cast<int>(),
        frases = [for (final (i, f) in (j['frases'] as List).indexed) Frase.deJson(f as List, i)],
        dificultad = j['dificultad'] as int,
        pregunta = j['pregunta'] as String,
        confesion = j['confesion'] as String;
  Map<String, Object> aJson() => {'pregunta': pregunta, 'confesion': confesion, 'quienes': quienes, 'orden': orden, 'frases': [for (final f in frases) f.aJson()], 'dificultad': dificultad};

  /// Qué personaje es cada persona del caso.
  final List<int> quienes;
  final Orden orden;
  final List<Frase> frases;
  final int dificultad;
  final String pregunta, confesion;

  int get n => quienes.length;
  int get culpable => orden.indexOf(n - 1);

  /// Frases que no cuadran con un orden: la del último debe ser falsa y las demás, ciertas.
  Set<int> fallos(Orden o) => {for (final f in frases) if (f.cierta(o) == (o[f.quien] == n - 1)) f.quien};
}

List<Orden> ordenes(int n, [List<int> r = const []]) => r.length == n ? [r] : [for (var i = 0; i < n; i++) if (!r.contains(i)) ...ordenes(n, [...r, i])];
