import 'dart:math';

import 'polvora_reglas.dart';

/// Las misiones: tableros cortos en los que se gana cumpliendo un encargo. Diez niveles de cada una, siempre los mismos, para poder repetirlos hasta que salgan.
const nivelesMision = 10;

/// El tablero de cada nivel. Los elige `herramientas/polvora.dart elige` entre muchos, para que la dificultad suba poco a poco.
const semillasMision = [
  [5, 19, 40, 3, 28, 21, 3, 14, 5, 4],
  [27, 10, 23, 6, 8, 4, 12, 5, 11, 7],
  [11, 5, 30, 17, 8, 9, 7, 9, 3, 8],
];

const _gente = ['Chispa', 'Lola', 'Topo', 'Berta', 'Grillo', 'Moro', 'Pepa', 'Zurdo', 'Nube', 'Canijo'];

/// Un ejército que suma unos puntos, con tres peones por lo menos.
List<Ficha> _saca(Random z, int puntos) {
  final l = [Ficha.peon, Ficha.peon, Ficha.peon];
  var q = puntos - 3;
  while (q > 0 && l.length < 9) {
    final op = [for (final f in Ficha.values) if (f != Ficha.rey && f.valor <= q && (f != Ficha.dama || puntos > 19 && !l.contains(f)) && (f != Ficha.peon || q < 3)) f];
    final f = op[z.nextInt(op.length)];
    l.add(f);
    q -= f.valor;
  }
  return l;
}

/// El nivel `n`, de 0 a 9. Con el mismo nivel sale siempre el mismo tablero.
Partida mision(Mision que, int n, {int? semilla}) {
  final s = semilla ?? semillasMision[que.index][n], z = Random(s), ancho = n < 5 ? 5 : 6, alto = 6;
  final mia = [if (que == Mision.fuga) Ficha.rey, ..._saca(z, que == Mision.fuga ? 11 : 15)], suya = _saca(z, puntosRival(que, n));
  final p = Partida.suelta(
    Combate('${que.corto} · ${n + 1}', anonimos(suya),
        ancho: ancho,
        alto: alto,
        barriles: 1 + z.nextInt(2),
        lugar: (que.index + n) % 3,
        partes: Parte.junta([Parte.barriles, Parte.armas, if (n >= 3) Parte.almas, if (n >= 6) Parte.poderes]),
        tino: .5 + n * .5),
    // El rey que se escapa lleva chaleco: un descuido no lo acaba.
    [for (final (i, f) in mia.indexed) Pistolero(i + 1, f, _gente[(n + i) % _gente.length], 0, [if (f == Ficha.rey) Rasgo.duro])],
    const [],
    semilla: s,
  );
  final medio = alto ~/ 2 * ancho;
  p.arena
    ..meta = switch (que) {
      Mision.bomba => Meta(que, [ancho + ancho ~/ 2], 1),
      Mision.fuga => Meta(que, [for (var k = 0; k < ancho; k++) k], 1),
      Mision.zona => Meta(que, [for (final f in [medio - ancho, medio]) for (var k = 1; k < ancho - 1; k++) f + k], n < 4 ? 2 : 3),
    }
    ..plazo = plazoDe(que, n);
  return p;
}

int puntosRival(Mision que, int n) => const [11, 11, 11][que.index] + n * 2 ~/ 3;

/// Los tres primeros niveles dan algún turno de más, para aprender sin prisa.
int plazoDe(Mision que, int n) => const [9, 10, 11][que.index] + max(0, 3 - n);
