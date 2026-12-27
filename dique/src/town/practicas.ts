/**
 * Prácticas de mesa: montajes de verdad, con piezas de céntimos y pilas. Nada de esto se enchufa a la pared.
 * Los números que tiene que marcar el aparato salen de la misma cuenta que se enseña, así no pueden decir otra cosa.
 */
import { es } from './nums.ts';

export interface Practica {
  name: string;
  /** Qué se aprende haciéndola. */
  para: string;
  piezas: string[];
  necesitas: string[];
  pasos: string[];
  /** Lo que tiene que salir, con su número. */
  debe: string[];
  /** Si no sale, dónde mirar primero. */
  falla: string[];
}
const V = 9, LED = 2;
const iLed = ((V - LED) / 470) * 1000, tau = 10e3 * 470e-6, t555 = 0.693 * (1e3 + 2 * 68e3) * 10e-6;

export const PRACTICA: Record<string, Practica> = {
  medir: {
    name: 'Medir sin quemar el aparato',
    para: 'Usar las tres escalas que resuelven casi todas las averías.',
    piezas: ['multimetro', 'resistencia'],
    necesitas: ['Un multímetro.', 'Una pila de 9 V.', 'Una resistencia de 1 kΩ.'],
    pasos: ['Cable negro en COM y rojo en V. Rueda en la V de la raya, en 20.', 'Una punta a cada borne de la pila. Apunta lo que marca.', 'Quita la pila. Rueda en Ω y una punta a cada pata de la resistencia.', 'Calcula ahora qué corriente pasará al unirlas: tensión entre resistencia.', 'Cambia el rojo al agujero de mA y la rueda a mA. Haz un anillo: pila, resistencia, aparato y vuelta a la pila.', 'Al acabar, devuelve el rojo a V. Es lo que se olvida y lo que funde el fusible.'],
    debe: ['La pila nueva marca entre 9 y 9,6 V.', 'La resistencia, entre 950 y 1050 Ω.', `La corriente, unos ${es(V / 1)} mA: es la ley de Ohm, medida por ti.`],
    falla: ['Si marca cero corriente, el anillo no está cerrado o el fusible del aparato está fundido.', 'Si sale con un menos delante, tienes las puntas cambiadas. No pasa nada.'],
  },
  led: {
    name: 'Encender un LED sin quemarlo',
    para: 'La placa de pruebas, la ley de Ohm y lo que hace la resistencia.',
    piezas: ['protoboard', 'led', 'resistencia'],
    necesitas: ['Una placa de pruebas y cables.', 'Una pila de 9 V con su conector.', 'Un LED rojo y una resistencia de 470 Ω: amarillo, violeta y marrón.'],
    pasos: ['El rojo de la pila a la tira roja, y el negro a la azul.', 'La resistencia, de la tira roja a una fila vacía.', 'El LED: la pata larga en esa misma fila y la corta en otra.', 'Un cable de esa última fila a la tira azul. Se enciende.', 'Mide la tensión en el LED, y después en la resistencia.'],
    debe: [`En el LED, unos ${LED} V. En la resistencia, unos ${V - LED}. Suman los de la pila.`, `Pasan ${V - LED} V / 470 Ω = ${es(iLed)} mA.`],
    falla: ['No se enciende: dale la vuelta al LED.', 'Sigue sin encender: mira que la resistencia y la pata larga estén en la misma fila.'],
  },
  mando: {
    name: 'Una tensión que mueves con la mano',
    para: 'El divisor de tensión, que está dentro de casi todos los sensores.',
    piezas: ['potenciometro', 'multimetro'],
    necesitas: ['La placa y la pila.', 'Un potenciómetro de 10 kΩ.', 'El multímetro.'],
    pasos: ['Las tres patas del potenciómetro, en tres filas distintas.', 'Una de las puntas a la tira roja y la otra a la azul.', 'Multímetro en V: negro en la tira azul y rojo en la pata del centro.', 'Gira despacio y mira el número.', 'Déjalo en la mitad del giro y calcula lo que tendría que marcar.'],
    debe: [`Va de 0 a ${V} V sin saltos.`, `A la mitad, ${V} × 5 / (5 + 5) = ${es(V / 2)} V.`],
    falla: ['Marca siempre lo mismo: el rojo no está en la pata del centro.', 'La pila se calienta: has unido el centro con una tira y girado hasta el tope. Quítala.'],
  },
  carga: {
    name: 'Ver cómo se llena un condensador',
    para: 'Entender el tiempo RC con tus ojos y un reloj.',
    piezas: ['electrolitico', 'resistencia'],
    necesitas: ['La placa y la pila.', 'Un condensador de 470 µF y 16 V o más.', 'Una resistencia de 10 kΩ y otra de 1 kΩ.', 'El multímetro y un reloj.'],
    pasos: ['La franja del condensador a la tira azul, y la otra pata a una fila vacía.', 'De esa fila sale la resistencia de 10 kΩ. La otra punta, de momento, al aire.', 'Multímetro en V, a los lados del condensador: tiene que marcar cero.', 'Lleva la punta suelta a la tira roja y cuenta segundos.', 'Cuando pare de subir, desconecta la pila y descárgalo con la de 1 kΩ entre sus patas.'],
    debe: [`R · C = 10 kΩ × 470 µF = ${es(tau)} s.`, `A los ${es(tau)} s marca unos ${es(V * 0.632)} V, el 63 %.`, `A los ${es(tau * 5)} s, casi los ${V}.`],
    falla: ['Va hasta un 20 % más rápido o más lento: es lo normal en un electrolítico.', 'Se calienta: está al revés. Suelta la pila sin acercar la cara.'],
  },
  transistor: {
    name: 'Encender algo con el dedo',
    para: 'Ver con tus manos que un transistor amplifica.',
    piezas: ['transistor', 'led'],
    necesitas: ['La placa y la pila.', 'Un transistor BC547.', 'Un LED, una resistencia de 470 Ω y otra de 10 kΩ.'],
    pasos: ['El transistor con la cara plana hacia ti: colector, base y emisor. Cada pata en su fila.', 'El emisor a la tira azul.', 'De la tira roja: la de 470 Ω, el LED y el colector, uno detrás de otro.', 'La de 10 kΩ, de la base a una fila vacía.', 'Une esa fila con la tira roja: el LED se enciende.', 'Quita ese cable y pon un dedo entre esa fila y la tira roja. Con la pila de 9 V no hay peligro.'],
    debe: [`Por la base entran (9 − 0,7) / 10 kΩ = ${es((V - 0.7) / 10)} mA, y por el LED pasan unos ${es(iLed)}: dieciocho veces más.`, 'Entre colector y emisor, encendido, queda menos de 0,2 V.', 'Con el dedo se enciende flojo: lo que pasa por ti son millonésimas de amperio, y el transistor las multiplica.'],
    falla: ['Está siempre encendido: colector y base están en la misma fila.', 'No enciende ni con el cable: mira el orden de las patas en su hoja.'],
  },
  noche: {
    name: 'Una luz que se enciende sola de noche',
    para: 'Juntar sensor, divisor y transistor en algo útil.',
    piezas: ['ldr', 'transistor'],
    necesitas: ['El montaje anterior, sin la resistencia de 10 kΩ.', 'Una fotorresistencia.', 'Una resistencia de 47 kΩ.'],
    pasos: ['La de 47 kΩ, de la tira roja a la base.', 'La fotorresistencia, de la base a la tira azul.', 'Con luz tiene que estar apagado. Tápala con la mano.', 'Acerca y aleja la mano hasta encontrar el punto justo donde cambia.', 'Mide la tensión de la base con luz y tapada.'],
    debe: ['Con luz, la base queda por debajo de 0,5 V, y el transistor cerrado.', 'Tapada, sube a unos 0,7 V y se enciende.', `Cambia cuando la fotorresistencia pasa de unos ${es((47 * 0.7) / (V - 0.7))} kΩ.`],
    falla: ['Se enciende al revés, con luz: has cambiado de sitio la fotorresistencia y la de 47 kΩ.', 'No se apaga nunca: hay poca luz en la mesa. Pon una de 100 kΩ en vez de la de 47.'],
  },
  baliza: {
    name: 'Una baliza con un 555',
    para: 'Tu primer chip: leer sus patas y calcular su ritmo.',
    piezas: ['temporizador', 'electrolitico'],
    necesitas: ['La placa y la pila.', 'Un NE555.', 'Resistencias de 1 kΩ, 68 kΩ y 470 Ω.', 'Condensadores de 10 µF y de 10 nF.', 'Un LED.'],
    pasos: ['El 555 a caballo del surco, con la muesca hacia arriba. La pata 1 es la primera de la izquierda.', 'La pata 1, a la tira azul. Las patas 8 y 4, a la tira roja.', 'La resistencia de 1 kΩ, de la tira roja a la pata 7. La de 68 kΩ, de la pata 7 a la 6.', 'Un cable une las patas 2 y 6. De ahí sale el condensador de 10 µF hasta la tira azul, con su franja en el lado azul.', 'El condensador de 10 nF, de la pata 5 a la tira azul.', 'De la pata 3 sale la resistencia de 470 Ω. Después, el LED, y su pata corta a la tira azul.'],
    debe: [`T = 0,693 × (1 + 2 × 68) kΩ × 10 µF = ${es(t555)} s: un destello por segundo.`, 'En la pata 6, la tensión sube y baja entre 3 y 6 V.'],
    falla: ['Encendido fijo: las patas 2 y 6 no están unidas.', 'No hace nada: mide entre las patas 8 y 1. Tienen que salir 9 V.', 'Se para a ratos: la pata 4 está al aire.'],
  },
  fuente: {
    name: 'Una fuente de 5 V',
    para: 'Montar un regulador y calcular su calor antes de encenderlo.',
    piezas: ['regulador', 'ceramico'],
    necesitas: ['La placa y la pila.', 'Un L7805CV.', 'Condensadores de 330 nF y 100 nF.', 'Una resistencia de 220 Ω, que hará de aparato conectado.'],
    pasos: ['El 7805 con el texto hacia ti: entrada, masa y salida.', 'La entrada a la pila y la masa a la tira azul.', 'El de 330 nF entre entrada y masa. El de 100 nF entre salida y masa.', 'Mide la salida sin nada conectado.', 'Pon la de 220 Ω entre salida y masa, y mide otra vez.'],
    debe: ['La salida marca entre 4,8 y 5,2 V, y no cambia al poner la resistencia.', `Por ella pasan 5 / 220 = ${es(5000 / 220)} mA.`, `El 7805 suelta (9 − 5) × ${es(5000 / 220)} mA = ${es((4 * 5) / 220)} W: ni se templa.`],
    falla: ['Sale menos de 5: la pila está gastada. Necesita 7 V o más a la entrada.', 'Quema al momento: está al revés. Suelta la pila.'],
  },
  motor: {
    name: 'Mover un motor sin quemar nada',
    para: 'MOSFET, diodo de rueda libre y corriente de arranque.',
    piezas: ['mosfet', 'motor', 'diodo'],
    necesitas: ['La placa.', 'Un portapilas con cuatro pilas AA, que son 6 V.', 'Un motor pequeño, de los de juguete.', 'Un MOSFET de nivel lógico, como el IRLZ44N.', 'Un diodo 1N4007, un pulsador y una resistencia de 10 kΩ.'],
    pasos: ['El MOSFET con el texto hacia ti: puerta, drenador y fuente.', 'La fuente a la tira azul. La de 10 kΩ, de la puerta a la azul.', 'El motor, entre la tira roja y el drenador.', 'El diodo en paralelo con el motor, con la raya hacia la roja.', 'El pulsador, de la tira roja a la puerta. Aprieta.', 'Mide los ohmios del motor, suelto y parado, y calcula lo que pide al arrancar.'],
    debe: ['Al soltar se para. Sin la de 10 kΩ seguiría girando un rato: la puerta guarda la carga.', 'Con 2 Ω de motor, al arrancar pediría 6 / 2 = 3 A. Lo miden las pilas: su tensión se hunde un instante.'],
    falla: ['Gira siempre: drenador y fuente cambiados, y conduce el diodo que lleva dentro el MOSFET.', 'El MOSFET quema: no es de nivel lógico y se queda a medio abrir.'],
  },
  soldar: {
    name: 'Tus primeras diez soldaduras',
    para: 'Que lo que montes deje de caerse.',
    piezas: ['soldador', 'placa'],
    necesitas: ['Un soldador de temperatura regulable y su soporte.', 'Estaño con resina, de 0,8 mm o menos.', 'Una placa perforada y diez resistencias baratas.', 'Gafas, una esponja húmeda y la ventana abierta.'],
    pasos: ['Ponlo a 350 °C. Limpia la punta y mójala en estaño: tiene que brillar.', 'Mete una resistencia y dobla un poco las patas por detrás.', 'Toca a la vez la pata y el cobre. Cuenta uno, dos.', 'Acerca el estaño a la pata, no a la punta. Cuando fluya, retíralo, y después el soldador.', 'Espera quieto tres segundos. Corta la pata que sobra, tapándola con la mano para que no salte.', 'Repite. A la décima te saldrá sola.'],
    debe: ['Cada una brilla y tiene forma de volcán.', 'Con el multímetro en el pitido, suena de la pata al cobre.', 'Entre dos soldaduras vecinas no suena.'],
    falla: ['Sale una bola: el cobre estaba frío. Calienta las dos cosas a la vez.', 'El estaño no se pega a la punta: está oxidada. Límpiala y vuelve a mojarla.', 'Te has quemado: diez minutos bajo el grifo de agua fresca, sin hielo.'],
  },
  micro: {
    name: 'Tu primer programa que toca el mundo',
    para: 'Que un micro lea, decida y regule.',
    piezas: ['micro', 'potenciometro', 'led'],
    necesitas: ['Una placa Arduino Uno o compatible, y su cable.', 'Un ordenador con su programa, que es gratis.', 'Un LED, una resistencia de 220 Ω y el potenciómetro de 10 kΩ.'],
    pasos: ['De la pata 9, la de 220 Ω, el LED y a GND.', 'El potenciómetro: las puntas a 5V y GND, y el centro a A0.', 'En setup escribe: pinMode(9, OUTPUT);', 'En loop escribe: analogWrite(9, analogRead(A0) / 4);', 'Súbelo y gira el mando: la luz sube y baja.', 'Con el mando a la mitad, mide la tensión media de la pata 9.'],
    debe: [`El mando a la mitad se lee como 512 de 1023, y 512 / 4 = 128 de 255: encendido un ${es((100 * 128) / 255)} % del tiempo.`, `El multímetro marca de media unos ${es((5 * 128) / 255)} V, aunque la pata solo da 0 o 5.`],
    falla: ['No sube: elige en el menú la placa y el puerto correctos.', 'La luz solo parpadea o va a saltos: el cable del centro no está en A0.'],
  },
};
export const PRACTICAS = Object.keys(PRACTICA);
