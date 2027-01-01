/// La subida: ocho tableros, montaña arriba. Cada uno estrena una cosa, y cada victoria da una carta nueva o mejora una.
library;

import 'dart:math';

import 'bancales_reglas.dart';

class Paso {
  const Paso(this.nombre, this.n, this.lomas, this.pares, this.partidas, this.suyas, this.extra, this.texto, {this.cortados = true});
  final String nombre;

  /// Lado del tablero, subidas a cada lado, parejas de manantiales, lo que piensa el rival y cuántas cartas lleva.
  final int n, lomas, pares, partidas, suyas;

  /// Lo que se le da al rival por salir segundo.
  final double extra;

  /// Lo que se estrena aquí.
  final String texto;
  final bool cortados;
}

const subida = [
  Paso('El vado', 5, 0, 0, 10, 0, .5, 'Rodea casillas vacías para quedártelas y captura lo que se quede sin aire.'),
  Paso('La acequia', 6, 1, 0, 20, 0, 1.5, 'Aquí hay cuesta: el valle vale 1 punto; la ladera, 2, y la cumbre, 3.', cortados: false),
  Paso('El molino', 6, 1, 1, 40, 0, 1.5, 'Ya tienes cartas. Se pagan con agua: captura piedras o pisa un manantial.', cortados: false),
  Paso('La cantera', 7, 2, 1, 90, 1, 2.5, 'Hay cortados: del valle a la cumbre no se pasa. Por ahí no llega el aire.'),
  Paso('El robledal', 7, 2, 1, 180, 2, 2.5, 'Tu rival ya lleva dos cartas. Tócalas para ver qué hacen.'),
  Paso('La ermita', 7, 3, 2, 320, 2, 2.5, 'Más cumbres y más agua. No lo defiendas todo: elige tu ladera.'),
  Paso('El collado', 8, 3, 2, 700, 3, 3.5, 'Un tablero más grande. Empieza por las esquinas: cuestan menos de cerrar.'),
  Paso('La cumbre', 8, 4, 2, 1800, 4, 3.5, 'El último. Tu rival lleva cuatro cartas mejoradas y no regala nada.'),
];

/// Lo que se ofrece al ganar: tres cosas distintas, entre cartas nuevas y mejoras de las que ya llevas.
List<Naipe> ofertas(List<Naipe> mano, Random z) {
  final tengo = {for (final x in mano) x.carta};
  final nuevas = [if (mano.length < maxCartas) for (final c in Carta.values) if (!tengo.contains(c)) Naipe(c)]..shuffle(z);
  final mejoras = [for (final x in mano) if (!x.mejor) Naipe(x.carta, true)]..shuffle(z);
  final r = [...nuevas.take(mejoras.isEmpty ? 3 : 2), ...mejoras.take(1)];
  for (final x in [...nuevas.skip(2), ...mejoras.skip(1)]) {
    if (r.length < 3 && !r.any((y) => y.codigo == x.codigo)) r.add(x);
  }
  return r;
}

List<Naipe> conCarta(List<Naipe> mano, Naipe x) => x.mejor ? [for (final y in mano) y.carta == x.carta ? x : y] : [...mano, x];

/// Las cartas del rival: salen de la semilla, y en la cumbre van mejoradas.
List<Naipe> suyas(Paso p, Random z) => [for (final c in ([...Carta.values]..shuffle(z)).take(p.suyas)) Naipe(c, p.suyas == maxCartas)];

Monte tablero(Paso p, List<Naipe> mias, int semilla) {
  final z = Random(semilla), h = terreno(p.n, p.lomas, z, cortados: p.cortados);
  return Monte(p.n, h, fuentes: manantiales(p.n, h, p.pares, z), manos: [mias, suyas(p, z)], extra: p.extra);
}

/// Lo que piensa el rival: menos cada vez que se pierde en el mismo paso.
int piensaEn(Paso p, int derrotas) => max(6, (p.partidas * pow(.6, derrotas)).round());

/// Una partida suelta: las mismas tres cartas para los dos. `nivel`, de 1 a 8, es lo que piensa el rival.
Monte suelta(int n, int semilla) {
  final z = Random(semilla), h = terreno(n, n ~/ 3, z), l = [for (final c in ([...Carta.values]..shuffle(z)).take(3)) Naipe(c)];
  return Monte(n, h, fuentes: manantiales(n, h, n > 7 ? 2 : 1, z), manos: [l, l], extra: extraDe(n));
}

double extraDe(int n) => n >= 8 ? 3.5 : n >= 7 ? 2.5 : 1.5;
