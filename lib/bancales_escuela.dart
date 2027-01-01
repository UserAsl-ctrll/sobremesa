/// Las seis jugadas que enseñan Bancales. Cada una es un tablero con una sola idea.
library;

import 'bancales_reglas.dart';

class Leccion {
  const Leccion(this.titulo, this.texto, this.hecho, this.filas, this.buenas, {this.alto = const ['11111', '11111', '11111', '11111', '11111'], this.carta});
  final String titulo, texto, hecho;

  /// `x` tuya, `o` del rival.
  final List<String> filas, alto;

  /// Las casillas que resuelven.
  final Set<int> buenas;
  final Carta? carta;

  Monte monte() => Monte(5, [for (final f in alto) for (final c in f.split('')) int.parse(c)],
      tab: [for (final f in filas) for (final c in f.split('')) c == 'x' ? negra : c == 'o' ? blanca : vacia], manos: [if (carta case final c?) [Naipe(c)] else [], []]);
}

const lecciones = [
  Leccion('Quítale el aire', 'Cada piedra respira por las casillas vacías que toca, nunca en diagonal. A la blanca solo le queda una: ocúpala.', 'Sin aire, se va del tablero. Cada captura te da 1 de agua.', ['.....', '..x..', '.xox.', '.....', '.....'], {17}),
  Leccion('Los grupos caen enteros', 'Las piedras que se tocan respiran juntas. A estas dos les queda una sola casilla de aire. Encuéntrala.', 'Dos de una vez. Cuanto más grande el grupo, mayor el premio.', ['.....', '.xx..', 'xoox.', '.x...', '.....'], {17}),
  Leccion('Salva la tuya', 'El aro rojo avisa: a tu piedra le queda un aire. Pon otra a su lado para que respire.', 'Ahora son dos y tienen tres salidas.', ['.....', '..o..', '.oxo.', '.....', '.....'], {17}),
  Leccion('Cierra tu terreno', 'Gana quien tiene más casillas: las que pisa y las que rodea del todo. Cierra la esquina de arriba.', 'Esas cuatro casillas ya son tuyas, y no hace falta llenarlas.', ['..xo.', '...o.', 'xxo..', '.oo..', '.....'], {7}),
  Leccion('El cortado no deja respirar', 'Del valle a la cumbre hay un cortado: no se tocan. La blanca está arriba y solo respira por un lado.', 'Lo alto vale más, pero se queda sin aire antes. Valle 1 punto, ladera 2 y cumbre 3.', ['.....', '.....', '.xo..', '.....', '.....'], {7}, alto: ['11111', '11211', '10200', '00000', '00000']),
  Leccion('Mueve la montaña', 'A las blancas les quedan dos aires, a la derecha. Toca tu carta, súbelos a la cumbre y déjalas en el valle.', 'Un cortado donde no lo había. Las cartas se pagan con agua, y cada una se usa una vez.', ['..x..', '.xo..', '.xo..', '..x..', '.....'], {8}, alto: ['00000', '00011', '00011', '00000', '00000'], carta: Carta.alzar),
];
