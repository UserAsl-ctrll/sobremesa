/** Las demás piezas del taller, y las herramientas. Mismo formato que `pieces.ts`, que las junta. */
import type { Pieza } from './pieces.ts';

export const PIEZA_E: Record<string, Pieza> = {
  transistor: {
    name: 'Transistor',
    que: 'Una pieza de tres patas en la que una corriente pequeña, por la base, manda sobre una grande, del colector al emisor.',
    sirve: 'Dos cosas: encender algo que un micro no puede mover, y copiar en grande una señal débil. Todo lo que hace un ordenador sale de repetir la primera.',
    dentro: [
      'Tres capas de silicio, como un bocadillo: emisor, base y colector. La del medio, la base, es finísima.',
      'Entre la base y el emisor hay un diodo. Al pasarle corriente, el emisor suelta electrones hacia la base.',
      'Como la base es tan fina, casi todos la cruzan de largo y acaban en el colector. Por cada uno que se queda pasan cien o más: esa es su ganancia.',
      'En un NPN mandan los electrones y se enciende con la base en positivo. En un PNP es todo al revés.',
      'Cerrado no pasa nada; abierto del todo se queda con unos 0,2 V. En medio se reparte la tensión con la carga, y ahí es donde calienta.',
      'Se diferencia del MOSFET en que este gasta corriente para seguir abierto. Para mucha corriente se usa el MOSFET; para poca, este es más barato y se abre con 0,7 V.',
    ],
    lee: ['El BC547 y el 2N2222 son NPN pequeños: aguantan 0,1 y unos 0,6 A. El BC557 es el PNP que hace pareja con el BC547.', 'Con la cara plana hacia ti, el BC547 lleva colector, base y emisor. Otros llevan otro orden: se mira en su hoja.'],
    donde: 'Entre el micro y el relé de la bomba.', card: 'transistor', busca: 'transistor bipolar NPN cómo funciona por dentro',
  },
  zener: {
    name: 'Diodo zener',
    que: 'Un diodo hecho para trabajar al revés: al llegar a una tensión exacta deja pasar la corriente.',
    sirve: 'Sujetar una tensión para que no suba de ahí. Protege la entrada de un micro o sirve de referencia para comparar.',
    dentro: [
      'Es la misma unión que un diodo, pero con mucha más mezcla en el silicio, para que la zona que cierra el paso sea muy estrecha.',
      'En una zona tan estrecha, pocos voltios bastan para arrancar electrones de su sitio. En un diodo normal harían falta cientos.',
      'La tensión a la que pasa se elige al fabricarlo: los hay de 2 a 200 V.',
      'No se rompe por conducir al revés: se rompe si pasa demasiada corriente. Por eso lleva siempre una resistencia delante.',
    ],
    lee: ['La raya marca el cátodo, que aquí va hacia el positivo.', 'En un BZX55C5V1, 5V1 quiere decir 5,1 V: la V hace de coma.'],
    donde: 'A la entrada de la sonda del vivero.', card: 'zener', busca: 'diodo zener cómo funciona regulador',
  },
  puente: {
    name: 'Puente rectificador',
    que: 'Cuatro diodos en una sola pieza, puestos para que la corriente salga siempre hacia el mismo lado.',
    sirve: 'Convertir la alterna del transformador en una tensión que ya no cambia de signo. Es lo primero que hay en cualquier fuente.',
    dentro: [
      'Cuando la onda va hacia arriba conducen dos diodos; cuando va hacia abajo, los otros dos. A la salida, las dos veces es positivo.',
      'La corriente pasa siempre por dos diodos, así que se pierden dos veces 0,7 V: 1,4 en total.',
      'Lo que sale no es liso: son jorobas, cien por segundo. De alisarlas se encarga el condensador de detrás.',
      'También sirve para que no importe cómo se conecta una batería: la salida sale bien de las dos maneras.',
    ],
    lee: ['Las dos patas con la onda ~ son la entrada, y las marcadas + y −, la salida.', 'Un KBPC3510 aguanta 35 A y 1.000 V. Los grandes llevan un agujero para atornillarlos a un disipador.'],
    donde: 'En la fuente de la emisora.', card: 'rectificador', busca: 'puente de diodos rectificador onda completa',
  },
  potenciometro: {
    name: 'Potenciómetro',
    que: 'Una resistencia con un contacto que se mueve por encima al girar un eje.',
    sirve: 'Ajustar algo con la mano: un volumen, una luz, un umbral. Es un divisor de tensión que puedes mover.',
    dentro: [
      'Una pista de carbón en forma de herradura, con una pata en cada punta.',
      'Un cursor de metal roza la pista y va a la pata del centro. Al girar, un lado se acorta y el otro se alarga.',
      'La suma de los dos lados es siempre la misma: el valor que lleva escrito.',
      'Con los años la pista se desgasta o se ensucia, y entonces rasca y da saltos.',
    ],
    lee: ['Una B delante, como en B10K, dice que la resistencia sube igual en todo el giro. La A es para volumen y sube a otro ritmo, como oye el oído.', 'Los pequeños que se giran con destornillador se ajustan una vez y se dejan.'],
    donde: 'En el mando de la luz del vivero.', card: 'divisor', busca: 'potenciómetro por dentro cómo se conecta',
  },
  termistor: {
    name: 'Termistor',
    que: 'Una resistencia que cambia mucho con la temperatura.',
    sirve: 'Medir temperatura por céntimos: la del semillero, la de una batería que se está cargando o la de un disipador.',
    dentro: [
      'Una gota de óxidos metálicos cocidos, con dos hilos dentro y una capa de resina o de vidrio.',
      'Al calentarse, más electrones quedan sueltos y conduce mejor. Por eso en los NTC la resistencia baja al subir la temperatura.',
      'No es una recta: cerca de 25 °C cambia un 4 % por cada grado, y en caliente, menos. Por eso se usa su tabla.',
      'Los PTC hacen lo contrario: suben de golpe al pasar de cierta temperatura. Se usan como fusibles que se recuperan solos.',
    ],
    lee: ['Se nombran por lo que valen a 25 °C: el más común es de 10 kΩ.', 'El número B dice cuánto cambia. Uno con B de 3950 cambia más deprisa que uno de 3435, y sus tablas no son la misma.'],
    donde: 'En el semillero.', card: 'sensor', busca: 'termistor NTC 10k tabla cómo medir temperatura',
  },
  ldr: {
    name: 'Fotorresistencia',
    que: 'Una resistencia que baja cuando le da la luz.',
    sirve: 'Saber si es de día o de noche, y encender las luces solas.',
    dentro: [
      'Una pista en zigzag de sulfuro de cadmio, entre dos peines de metal.',
      'La luz suelta electrones en esa pista, y con más electrones sueltos conduce mejor.',
      'Es lenta: tarda décimas de segundo en enterarse. Para algo rápido se usa un fotodiodo o un fototransistor.',
      'El cadmio es tóxico, así que en muchos aparatos nuevos ya no se permite.',
    ],
    lee: ['No lleva nada escrito. A oscuras pasa de cientos de kilohmios y a pleno sol baja a unos cientos de ohmios.'],
    donde: 'En las farolas del camino.', card: 'sensor', busca: 'LDR fotorresistencia encender luz de noche',
  },
  transformador: {
    name: 'Transformador',
    que: 'Dos bobinas enrolladas en el mismo hierro, sin que ningún cable las una.',
    sirve: 'Cambiar una tensión alterna por otra, y separar tu aparato de la red para que no te dé la corriente.',
    dentro: [
      'La primera bobina crea un campo magnético que cambia de sentido cincuenta veces por segundo, y el hierro lo lleva hasta la segunda.',
      'Un campo que cambia empuja electrones en cualquier bobina que tenga cerca. En cada vuelta aparece la misma tensión: a más vueltas, más voltios.',
      'El hierro no es macizo: son chapas finas y barnizadas. En un bloque entero, el campo haría girar corrientes dentro y se pondría al rojo.',
      'A 50 veces por segundo hace falta mucho hierro. A 100.000 basta uno del tamaño de un dado: por eso los cargadores de ahora no pesan.',
    ],
    lee: ['Lleva la tensión de cada lado y los voltamperios que aguanta: 230 V, 12 V, 24 VA son 2 A a la salida.', 'El lado de la red es el de hilo fino y más resistencia.'],
    donde: 'En la fuente del taller.', card: 'trafo', busca: 'transformador por dentro cómo funciona núcleo laminado',
  },
  cristal: {
    name: 'Cristal de cuarzo',
    que: 'Una lámina de cuarzo que vibra siempre al mismo ritmo cuando se le da tensión.',
    sirve: 'Llevar el compás de un micro, un reloj o una radio. Se equivoca en menos de un minuto al mes; un condensador y una resistencia, en minutos al día.',
    dentro: [
      'El cuarzo se deforma al ponerle tensión, y da tensión al deformarse. Las dos cosas a la vez hacen que se quede vibrando.',
      'El ritmo depende del grosor de la lámina: cuanto más fina, más rápido. Se lima hasta clavarlo.',
      'Lleva un electrodo de metal en cada cara, sujeto con dos muelles para que pueda moverse.',
      'La cápsula va cerrada, sin humedad: cualquier mota de polvo le cambiaría el ritmo.',
    ],
    lee: ['Lleva escrita su frecuencia: 16.000 son 16 MHz.', 'Los de reloj son de 32.768 Hz, que dividido por dos quince veces da justo un segundo.'],
    donde: 'En el micro de la estación del tiempo.', card: 'resonancia', busca: 'cristal de cuarzo oscilador cómo funciona',
  },
  optoacoplador: {
    name: 'Optoacoplador',
    que: 'Un LED y un transistor que lo mira, encerrados juntos en una cápsula negra.',
    sirve: 'Pasar una señal de un circuito a otro sin que se toquen. Si un lado recibe un rayo, el otro no se entera.',
    dentro: [
      'El LED es infrarrojo, así que aunque pudieras mirar dentro no lo verías encendido.',
      'La luz cruza un hueco de plástico transparente que aguanta miles de voltios sin dejar pasar corriente.',
      'Al otro lado, la luz hace de corriente de base: cuanta más llega, más deja pasar el transistor.',
      'De lo que entra al LED solo llega una parte. Ese tanto por ciento es el CTR, y baja con los años.',
    ],
    lee: ['El PC817 lleva cuatro patas: las 1 y 2 son el LED y las 3 y 4, el transistor.', 'El punto marca la pata 1.'],
    donde: 'En el cable del sensor del pozo.', card: 'opto', busca: 'optoacoplador PC817 por dentro',
  },
  pulsador: {
    name: 'Pulsador',
    que: 'Un interruptor que solo une sus patas mientras lo aprietas.',
    sirve: 'Avisar a un aparato de que quieres algo.',
    dentro: [
      'Una lámina de metal curvada, como una tapa de tarro. Al apretar se hunde de golpe, une los dos contactos, y ese es el clic.',
      'Al soltar vuelve sola a su forma.',
      'Al cerrarse rebota varias veces en pocas milésimas. A mano no se nota, pero un micro cuenta diez pulsaciones.',
      'Los pequeños de cuatro patas las tienen unidas de dos en dos: mal girado, parece que siempre está apretado.',
    ],
    donde: 'En el timbre del almacén.', card: 'pullup', busca: 'pulsador rebote antirrebote cómo conectarlo',
  },
  motor: {
    name: 'Motor de continua',
    que: 'Una bobina que gira dentro de unos imanes cuando le pasa corriente.',
    sirve: 'Mover: abrir una compuerta, empujar agua o aire. Y girándolo a mano hace lo contrario, genera electricidad.',
    dentro: [
      'Fuera, dos imanes fijos. Dentro, varias bobinas enrolladas en el eje. Al pasar corriente, cada bobina se vuelve un imán y los otros la empujan.',
      'Cuando ha dado media vuelta habría que cambiarle el sentido o se pararía. De eso se encarga el colector: un anillo partido que gira con el eje.',
      'Las escobillas, dos trozos de carbón, rozan ese anillo y le pasan la corriente. Hacen chispas y se gastan.',
      'Al girar también genera, y esa tensión va contra la que lo mueve. Por eso gasta menos girando que parado.',
      'Los que no llevan escobillas hacen el cambio con transistores: duran mucho más, pero necesitan su circuito.',
    ],
    lee: ['Importan tres datos: la tensión, la corriente al girar y la corriente atascado.'],
    donde: 'En la compuerta del río.', card: 'motor', busca: 'motor de corriente continua por dentro escobillas colector',
  },
  temporizador: {
    name: 'Temporizador 555',
    que: 'Un chip de ocho patas que cuenta tiempo con una resistencia y un condensador.',
    sirve: 'Hacer parpadear una luz, pitar, o esperar un rato, sin escribir ningún programa. Se fabrica desde 1972.',
    dentro: [
      'Tres resistencias iguales, de 5 kΩ, parten la alimentación en tercios.',
      'Dos comparadores miran el condensador: uno avisa cuando pasa de dos tercios y el otro, cuando baja de uno.',
      'Una memoria de un solo bit recuerda cuál avisó el último, y con eso enciende o apaga la salida.',
      'Un transistor vacía el condensador cuando toca, y todo vuelve a empezar.',
    ],
    lee: ['Patas: 1 masa, 2 disparo, 3 salida, 4 reinicio, 5 control, 6 umbral, 7 descarga y 8 positivo.', 'El NE555 pide 4,5 V o más. Para menos están los de tecnología CMOS, como el TLC555.'],
    donde: 'En la baliza del puente.', card: 'temporizador', busca: 'NE555 por dentro cómo funciona patas',
  },
  operacional: {
    name: 'Amplificador operacional',
    que: 'Un chip con dos entradas y una salida, que amplifica enormemente la diferencia entre las dos.',
    sirve: 'Amplificar un sensor, comparar dos tensiones, sumar o filtrar. Lo que hace no lo decide el chip: lo deciden las resistencias que le pones alrededor.',
    dentro: [
      'La entrada son dos transistores iguales que compiten: el que recibe más tensión se lleva más corriente.',
      'Esa pequeña diferencia se amplifica cien mil veces o más.',
      'Solo, no sirve para amplificar: con una milésima de voltio ya se va al tope. Por eso se le devuelve parte de la salida a la entrada del menos.',
      'Con esa vuelta, el chip mueve la salida hasta igualar las dos entradas. De ahí sale toda su utilidad.',
      'Sus entradas casi no gastan corriente, así que no estorban a lo que miden.',
    ],
    lee: ['El LM358 trae dos en ocho patas: la 4 es masa y la 8, el positivo.', 'Un LM358 a 5 V no llega más que a unos 3,5 a la salida. Si hace falta más, se usa uno de carril a carril.'],
    donde: 'En la báscula del granero.', card: 'opamp', busca: 'amplificador operacional explicado realimentación',
  },
  micro: {
    name: 'Microcontrolador',
    que: 'Un ordenador entero en un chip: procesador, memoria y patas que leen y escriben.',
    sirve: 'Decidir. Lee sensores, sigue un programa y enciende cosas. Está en la lavadora, en el coche y en el mando de la tele.',
    dentro: [
      'El programa vive en una memoria que no se borra al apagar, y el procesador lo lee orden a orden, millones por segundo.',
      'Lo que está pensando va en otra memoria, mucho más pequeña, que se vacía al apagar.',
      'Cada pata se configura por programa: leer un 1 o un 0, dar un 1 o un 0, o algo especial, como medir una tensión.',
      'Trae hechas las piezas que siempre hacen falta: relojes, un conversor de tensión a número, PWM y puertos para hablar con otros chips.',
      'Un reloj le marca el compás. A 16 MHz, cada paso dura 62,5 milmillonésimas de segundo.',
    ],
    lee: ['El ATmega328P es el de la placa Arduino Uno. Va a 5 V; un ESP32 va a 3,3 V y lleva wifi.', 'La muesca marca la pata 1, y se cuentan al revés que el reloj.'],
    donde: 'En el panel de la casa común.', card: 'micro', busca: 'qué es un microcontrolador por dentro explicado',
  },
  placa: {
    name: 'Placa de circuito',
    que: 'Una lámina de fibra de vidrio con caminos de cobre que hacen de cables.',
    sirve: 'Sujetar las piezas y unirlas siempre igual, sin cables sueltos que se rompan o se crucen.',
    dentro: [
      'La base es fibra de vidrio con resina, que no conduce. Encima lleva cobre de 35 milésimas de milímetro.',
      'Se protege el dibujo de los caminos y se disuelve el resto del cobre con ácido.',
      'Los agujeros con metal por dentro, las vías, pasan la corriente de una cara a otra. Las placas de un móvil llevan diez capas o más.',
      'El color, casi siempre verde, es un barniz: tapa el cobre para que no se oxide y para que el estaño solo se pegue donde debe.',
      'El ancho del camino depende de la corriente: para 1 A basta con medio milímetro, y para 10 hacen falta unos siete.',
    ],
    lee: ['Las letras dicen qué va en cada sitio: R resistencia, C condensador, D diodo, Q transistor, U chip y L bobina.'],
    donde: 'Dentro de cualquier aparato del valle.', card: 'cable', busca: 'cómo se fabrica una placa de circuito impreso PCB',
  },
  protoboard: {
    name: 'Placa de pruebas',
    que: 'Un tablero con agujeros donde se pinchan las piezas para probar un circuito sin soldar.',
    sirve: 'Montar, equivocarse, cambiar una pieza y volver a probar en segundos. Aquí se hacen todas las prácticas.',
    dentro: [
      'Debajo de los agujeros hay pinzas de metal. Los cinco agujeros de cada media fila están unidos entre sí.',
      'El surco del centro separa las dos mitades: a caballo de él se ponen los chips, para que sus patas no se toquen.',
      'Las tiras largas de los lados van unidas a lo largo: una para el positivo y otra para masa. En algunas se cortan a la mitad.',
      'No es para mucha corriente: pasa de 1 A y las pinzas se calientan. Tampoco para 230 V, nunca.',
    ],
    lee: ['La raya roja es el positivo y la azul o negra, la masa.'],
    donde: 'En la mesa del taller.', card: 'serie', busca: 'cómo usar una protoboard por dentro filas unidas',
  },
  multimetro: {
    name: 'Multímetro',
    que: 'El aparato que mide tensión, corriente y resistencia, según dónde pongas la rueda.',
    sirve: 'Dejar de adivinar. Casi todas las averías se encuentran con él y un poco de orden.',
    dentro: [
      'Por dentro solo sabe medir una tensión pequeña. Todo lo demás lo convierte en eso.',
      'Para tensiones grandes usa un divisor de 10 MΩ: por eso casi no molesta a lo que mide.',
      'Para corriente, la hace pasar por una resistencia muy pequeña y mide lo que cae en ella. Por eso va en el camino, no a los lados.',
      'Para resistencia, manda él una corriente conocida. Por eso el circuito tiene que estar apagado.',
      'Dentro lleva un fusible para la corriente. Si marca siempre cero amperios, casi seguro que está fundido.',
    ],
    lee: ['El cable negro va en COM y el rojo, en V y Ω. Solo se cambia al agujero de A para medir corriente, y después se devuelve a su sitio.', 'CAT II o CAT III dice dónde es seguro: para un cuadro eléctrico, CAT III o más.'],
    donde: 'En el bolsillo de quien repara.', card: 'medir', busca: 'cómo usar un multímetro paso a paso',
  },
  soldador: {
    name: 'Soldador',
    que: 'Una punta de cobre caliente para fundir estaño y unir piezas a una placa.',
    sirve: 'Que un montaje dure. Una buena soldadura sujeta y conduce durante décadas.',
    dentro: [
      'Una resistencia calienta la punta, y un sensor la mantiene a la temperatura que pides. Lo normal son unos 350 °C.',
      'La punta es de cobre con una capa de hierro, para que el estaño no se la coma. Si se lima, se estropea.',
      'El hilo de estaño lleva dentro resina, que limpia el óxido al fundirse. Sin ella el estaño hace bolitas y no se pega.',
      'La unión no es pegamento: el estaño y el cobre se mezclan en una capa finísima.',
    ],
    lee: ['El estaño con plomo, 60/40, funde a unos 190 °C y es más fácil. Sin plomo, a unos 220.', 'El humo es de la resina: se suelda con la ventana abierta, y después se lavan las manos.'],
    donde: 'En la mesa del taller.', card: 'union', busca: 'aprender a soldar electrónica paso a paso estaño',
  },
  osciloscopio: {
    name: 'Osciloscopio',
    que: 'Un aparato que dibuja cómo cambia una tensión con el tiempo.',
    sirve: 'Ver lo que un multímetro esconde: un zumbido, un pico que dura una milésima o un reloj que no arranca.',
    dentro: [
      'Mide la tensión millones de veces por segundo y pinta cada medida como un punto. De izquierda a derecha va el tiempo y de abajo arriba, los voltios.',
      'El disparo decide cuándo empieza a dibujar. Sin él, la onda corre por la pantalla y no se ve nada.',
      'La sonda lleva un divisor de diez: así no carga el circuito, y aguanta diez veces más tensión.',
      'Su pinza de masa está unida a la tierra del enchufe. Puesta en un punto con tensión de red es un corto.',
    ],
    lee: ['Cada cuadro vale lo que diga la rueda. Si una vuelta ocupa 4 cuadros de 5 ms, dura 20 ms: son 50 Hz.'],
    donde: 'En la mesa del taller.', card: 'alterna', busca: 'cómo usar un osciloscopio para principiantes',
  },
};

/** Lo que se hace con las manos: cómo se conecta cada pieza, y cómo saber si está rota. Todas las piezas del taller lo llevan. */
export interface Mano {
  usa: string[];
  prueba: string[];
}
const APAGA = 'Con el circuito apagado y la pieza suelta, o al menos una pata fuera.';
export const MANO: Record<string, Mano> = {
  resistencia: {
    usa: ['No tiene lado: da igual cómo se ponga.', 'Saca su calor, V · I, y ponla del doble de vatios que eso.', 'Si no tienes el valor justo, dos en serie suman y dos iguales en paralelo dan la mitad.'],
    prueba: [APAGA, 'Rueda en Ω: tiene que marcar su valor, con el margen de su última banda.', 'Si no marca nada, está abierta. Es como mueren casi todas, y suelen verse tostadas.'],
  },
  electrolitico: {
    usa: ['La pata larga al positivo y la franja a masa. Al revés revienta.', 'Elige uno que aguante al menos una vez y media la tensión que va a ver.', 'Va cerca de lo que tiene que alimentar, no al otro lado del cable.'],
    prueba: ['Primero descárgalo con una resistencia de 1 kΩ entre las patas, y comprueba que marca 0 V.', 'Mira la tapa: hinchada o mojada, está muerto.', 'Rueda en el símbolo del condensador: si da menos del 80 % de lo escrito, se cambia.', 'Sin esa escala, en Ω: el número sube poco a poco. Si se queda en cero, está en corto.'],
  },
  ceramico: {
    usa: ['No tiene lado.', 'Uno de 100 nF pegado a las patas de alimentación de cada chip. Si está a cinco centímetros, no sirve de nada.', 'Con tensión guardan menos de lo que dicen: se elige de bastante más tensión que la que va a ver.'],
    prueba: [APAGA, 'En Ω no tiene que marcar nada. Si marca pocos ohmios, está en corto.', 'Es la avería típica de un aparato que no enciende: un cerámico roto que une el positivo con masa.'],
  },
  diodo: {
    usa: ['La corriente sale por la raya.', 'Elige uno que aguante el doble de la corriente y de la tensión que va a ver.', 'En una bobina va en paralelo y al revés: la raya hacia el positivo.'],
    prueba: [APAGA, 'Rueda en el símbolo del diodo, rojo en la pata sin raya: marca entre 0,5 y 0,7 V. Un Schottky, unos 0,2.', 'Del revés no tiene que marcar nada.', 'Cero en los dos sentidos es un corto; nada en los dos es que está abierto.'],
  },
  led: {
    usa: ['La pata larga al positivo, y siempre con su resistencia en serie.', 'R = (tensión − la del LED) / corriente. Con 10 mA ya se ve bien.', 'Varios en paralelo, cada uno con su resistencia: si comparten una, el primero se lleva casi todo.'],
    prueba: ['Rueda en el símbolo del diodo, rojo en la pata larga: se enciende un poco.', 'Los azules y blancos piden unos 3 V, y con algunos aparatos no llegan a encender aunque estén bien.', 'Nunca lo pruebes directo a una pila de 9 V: se quema al instante.'],
  },
  mosfet: {
    usa: ['De canal N: la fuente a masa, y la carga entre el positivo y el drenador.', 'Una resistencia de 10 kΩ de la puerta a la fuente, para que quede cerrado cuando nadie manda.', 'Si lo manda un micro, que su hoja diga Rds(on) a 4,5 V o menos, no solo a 10.', 'La electricidad de tus dedos lo puede matar: toca algo metálico antes de cogerlo.'],
    prueba: ['Une las tres patas un momento para vaciar la puerta.', 'Rueda en el diodo, rojo en la fuente y negro en el drenador: marca unos 0,5 V. Al revés, nada.', 'Toca la puerta con el rojo dejando el negro en la fuente: ahora entre drenador y fuente conduce.', 'Si entre drenador y fuente marca cero siempre, está quemado. Es lo más común.'],
  },
  fusible: {
    usa: ['En el positivo, y lo más cerca posible de la batería: lo que quede antes de él no está protegido.', 'Más que la corriente normal y menos que lo que aguanta el cable.', 'Si salta, primero se busca por qué. Poner uno mayor es quemar el cable.'],
    prueba: ['Fuera del circuito, rueda en el pitido: si pita, está bien.', 'Sin sacarlo y con tensión: mide entre sus dos puntas. Si sale la tensión de la batería, está fundido.'],
  },
  rele: {
    usa: ['La bobina lleva siempre un diodo en paralelo, con la raya al positivo.', 'Una pata de un micro no puede con ella: se pone un transistor en medio.', 'Los contactos: COM es el común, NO se une al activarlo y NC está unido en reposo.'],
    prueba: ['En Ω, la bobina marca entre 50 y 500. Si no marca, está cortada.', 'Al darle su tensión hace clic, y entre COM y NO tiene que pitar.', 'Si hace clic pero no pasa corriente, los contactos están quemados.'],
  },
  bobina: {
    usa: ['No tiene lado, salvo que lleve varias.', 'Mira dos números: los microhenrios y la corriente a la que se satura.', 'Nunca se le corta la corriente de golpe sin un diodo que le dé salida.'],
    prueba: [APAGA, 'En Ω marca casi cero: es un hilo. Si no marca nada, está cortada.', 'Los microhenrios no los ve un multímetro normal: hace falta un medidor LCR.'],
  },
  integrado: {
    usa: ['Busca la muesca y cuenta desde la pata 1. Al revés, se quema.', 'Un condensador de 100 nF entre su positivo y masa, pegado al chip.', 'Las entradas que no uses, a masa o al positivo.'],
    prueba: ['Lo primero, siempre: mide entre su pata de positivo y su pata de masa. Sin alimentación no hay nada que mirar.', 'Tócalo: si quema sin hacer nada, está roto o al revés.', 'Si le llega alimentación y lo que entra es correcto, pero no sale nada, se cambia.'],
  },
  regulador: {
    usa: ['La entrada tiene que ir 2 V o más por encima de la salida.', 'Un condensador a la entrada y otro a la salida, pegados. Sin ellos puede ponerse a oscilar.', 'Calcula el calor, (entrada − salida) · corriente, antes de encender. Si pasa de 1 W, disipador.'],
    prueba: ['Con tensión, el negro a masa y el rojo a la entrada: tienen que llegar 7 V o más.', 'Pasa el rojo a la salida: 5 V, con un 4 % de margen.', 'Si da 5 V sin carga y baja al conectarla, o le falta entrada o se está calentando.'],
  },
  disipador: {
    usa: ['Pasta en capa fina, lo justo para tapar los poros. Mucha empeora.', 'La chapa del chip suele estar unida a una pata: si el disipador toca otra cosa, se pone una lámina aislante.', 'Aletas de pie y aire alrededor.'],
    prueba: ['Con todo en marcha, a los diez minutos, mide la temperatura junto al chip.', 'Si el chip quema y el disipador está frío, el calor no pasa: falta pasta o el tornillo está flojo.'],
  },
  celda: {
    usa: ['Siempre con su fusible en el positivo y su circuito de protección.', 'En serie, todas iguales y cargadas igual. No se mezclan viejas y nuevas.', 'No se cargan por debajo de 0 °C: se estropean por dentro sin que se note.'],
    prueba: ['Mide la tensión de cada una. En litio-hierro, por debajo de 2,5 V está dañada.', 'Mide otra vez con algo encendido: si se hunde, su resistencia interna es alta.', 'Hinchada, caliente o con olor dulce: no se carga más. Se lleva fuera, lejos de lo que arda, y a reciclar.'],
  },
  celula: {
    usa: ['Al sol y sin ninguna sombra: una sola célula tapada frena a todas las de su fila.', 'Con un regulador de carga entre la placa y la batería.', 'De día una placa siempre da tensión: se tapa antes de tocar sus cables.'],
    prueba: ['Al sol y sin conectar, mide la tensión: tiene que salir la de vacío de su etiqueta.', 'Con el multímetro en 10 A y las puntas en sus dos cables, mide el corto: da casi la corriente de la etiqueta a pleno sol.', 'Esto se hace con una placa suelta. Con varias en serie hay tensión de sobra para hacerte daño.'],
  },
  union: {
    usa: ['Pela lo justo: que no quede cobre a la vista ni plástico dentro.', 'Terminal, cable y tenaza del mismo tamaño.', 'Tira con fuerza: si sale, estaba mal.', 'Tápala con funda termorretráctil. La cinta se despega con el calor.'],
    prueba: ['Con corriente pasando, mide la tensión entre un lado y otro de la unión: tiene que dar casi cero.', 'Si da más de unas décimas, se rehace.', 'Una unión templada al tacto ya está mal.'],
  },
  sonda: {
    usa: ['Se calibra con dos patrones, uno de pH 7 y otro de pH 4, y se enjuaga entre uno y otro.', 'La punta no se seca nunca: se guarda en su líquido, no en agua destilada.', 'Va a una entrada muy alta, por un cable corto y apantallado.'],
    prueba: ['En el patrón de 7 tiene que dar cerca de 0 mV, con unos 30 de margen.', 'Entre los dos patrones tiene que haber más de 150 mV.', 'Si tarda más de un minuto en asentarse, límpiala. Si sigue igual, está gastada.'],
  },
  transistor: {
    usa: ['NPN: el emisor a masa, y la carga entre el positivo y el colector.', 'Siempre con resistencia en la base: sin ella se quema la base o la pata del micro.', 'Para abrirlo del todo, dale a la base una décima parte de la corriente de la carga.'],
    prueba: [APAGA, 'Rueda en el diodo, rojo en la base: hacia el emisor y hacia el colector marca unos 0,65 V.', 'Con el negro en la base no marca nada en ninguno de los dos. Si es un PNP, sale todo al revés.', 'Entre colector y emisor no tiene que marcar en ningún sentido. Si marca cero, está roto.'],
  },
  zener: {
    usa: ['Al revés que un diodo: la raya hacia el positivo.', 'Con su resistencia delante, siempre.', 'Calcula lo que se traga cuando no hay nada conectado detrás: es su peor momento.'],
    prueba: ['Con el multímetro solo se ve la mitad: en el símbolo del diodo marca unos 0,7 V en un sentido.', 'Para ver su tensión: ponlo con 1 kΩ a una fuente de más voltios y mide entre sus patas.'],
  },
  puente: {
    usa: ['La alterna a las dos patas con la onda. Da igual cuál.', 'Detrás, el condensador, con el + y el − en su sitio.', 'Más de 2 A: atornillado a algo de metal.'],
    prueba: [APAGA, 'En el símbolo del diodo, rojo en − y negro en +: marca unos 1,1 V, que son dos diodos seguidos.', 'De cada pata de alterna al + hay un diodo, y del − a cada una, otro. Los cuatro tienen que marcar unos 0,55 V.'],
  },
  potenciometro: {
    usa: ['Una punta al positivo, la otra a masa, y del centro sale la tensión que eliges.', 'Usando solo el centro y una punta es una resistencia variable.', 'No es para potencia: con una bombilla o un motor se quema la pista.'],
    prueba: ['Entre las dos puntas, en Ω: su valor entero, y no cambia al girar.', 'Entre el centro y una punta: sube y baja suave. Si da saltos, la pista está gastada.'],
  },
  termistor: {
    usa: ['Con una resistencia fija formando un divisor. Si es de 10 kΩ, la fija también.', 'No tiene lado.', 'Bien pegado a lo que mide y tapado del aire.'],
    prueba: ['En Ω, a temperatura de casa: cerca de su valor.', 'Apriétalo entre los dedos: un NTC baja poco a poco. Si no se mueve, está roto.'],
  },
  ldr: {
    usa: ['En un divisor, con una resistencia fija de unos 10 kΩ.', 'Que no vea la luz que ella misma enciende: se pondría a parpadear.'],
    prueba: ['En Ω: tápala con la mano y sube mucho; ponla al sol y baja.'],
  },
  transformador: {
    usa: ['Solo alterna. Con continua se quema.', 'El lado de la red lleva fusible, y sus bornes se tapan: ahí hay 230 V.', 'Se elige por voltamperios: tensión por corriente de salida, y un 30 % más.'],
    prueba: ['Desenchufado, en Ω: el lado de la red marca decenas o cientos, y el de salida, muy poco.', 'Entre un lado y otro no puede marcar nada. Si marca, no aísla: se tira.', 'Entre los bobinados y el hierro, tampoco.'],
  },
  cristal: {
    usa: ['Pegado a las dos patas de reloj del micro, con dos condensadores de unos 22 pF a masa.', 'Pistas cortas y nada ruidoso cerca.', 'No tiene lado, pero no le gustan los golpes.'],
    prueba: ['Con el multímetro no se puede: siempre marca abierto.', 'Se mira con un osciloscopio y su sonda de diez, o se prueba con otro igual.'],
  },
  optoacoplador: {
    usa: ['El LED de dentro lleva su resistencia, como cualquier LED.', 'La salida es un transistor: resistencia al positivo, y de ahí se lee. Sale del revés.', 'Las dos masas, separadas siempre.'],
    prueba: ['Entre las patas 1 y 2, en el símbolo del diodo: marca alrededor de 1 V.', 'Deja encendido ese LED con otra pila y su resistencia: entre 4 y 3 tiene que conducir, y al apagarlo, no.'],
  },
  pulsador: {
    usa: ['Entre la entrada y masa, con una resistencia de 10 kΩ al positivo.', 'En los de cuatro patas usa dos en diagonal: así nunca te equivocas.', 'No le hagas llevar la corriente de un motor: que mande a un transistor.'],
    prueba: ['Rueda en el pitido: pita al apretar y calla al soltar.', 'Si pita siempre, está girado o en corto.'],
  },
  motor: {
    usa: ['Con un transistor o un MOSFET que aguante la corriente de arranque, no la de giro.', 'Un diodo en paralelo, y 100 nF soldados entre los bornes para el ruido.', 'Para que gire al revés se le cambian los cables, o se usa un puente de cuatro transistores.'],
    prueba: ['En Ω, girando el eje a mano: pocos ohmios en todas las posiciones. Si en alguna no marca, una bobina está cortada o las escobillas no tocan.', 'Conectado, mide la corriente: si pide mucha y no gira, está atascado.'],
  },
  temporizador: {
    usa: ['La 8 al positivo, la 1 a masa y la 4 al positivo.', 'Para que se repita: 2 y 6 unidas al condensador, R1 del positivo a la 7 y R2 de la 7 a la 6.', 'Un condensador de 10 nF de la 5 a masa, y uno de 100 nF en la alimentación.'],
    prueba: ['Mide entre 8 y 1: tiene que haber alimentación.', 'Pon un condensador grande para que vaya lento y mira la 3: sube y baja.', 'Mide la 6: tiene que ir y venir entre un tercio y dos tercios de la alimentación.'],
  },
  operacional: {
    usa: ['De la salida a la entrada del menos va la resistencia que manda.', 'La señal, a la entrada del más.', 'Comprueba hasta dónde llega su salida con tu alimentación.', 'El que no uses de los dos: la salida a su menos, y su más a masa.'],
    prueba: ['Si está amplificando, sus dos entradas marcan lo mismo. Si son distintas y la salida está en un tope, algo falla.', 'Únele la salida con el menos y ponle 1 V en el más: tiene que salir 1 V.'],
  },
  micro: {
    usa: ['100 nF en cada pata de alimentación, y la de reinicio al positivo con 10 kΩ.', 'Comprueba si es de 3,3 o de 5 V antes de conectarle nada.', 'Ninguna pata mueve un motor, un relé ni una tira de luces: transistor en medio.'],
    prueba: ['Alimentación en sus patas, reinicio en alto y reloj en marcha, en ese orden.', 'Cárgale un programa que solo haga parpadear una pata. Si parpadea, el chip está bien y el fallo es tuyo.'],
  },
  placa: {
    usa: ['Primero las piezas bajas y después las altas.', 'Caminos anchos para la corriente y cortos para lo rápido.', 'Una cara casi entera de masa quita la mitad de los problemas de ruido.'],
    prueba: ['Mírala a contraluz y con lupa: grietas, estaño que une dos caminos, zonas tostadas.', 'Antes de darle tensión, en Ω entre positivo y masa. Si marca casi cero, hay un corto.', 'Rueda en el pitido: sigue el camino de una pieza a la siguiente.'],
  },
  protoboard: {
    usa: ['Cada pata de una pieza, en una fila distinta. Dos en la misma fila están unidas.', 'Los chips, a caballo del surco.', 'Une las tiras de los dos lados: rojo con rojo y azul con azul.', 'Cables cortos y de colores: rojo positivo, negro masa.'],
    prueba: ['Con el pitido, comprueba que las tiras largas no están cortadas a la mitad.', 'Si algo falla al moverlo, es un agujero flojo: cambia de fila.'],
  },
  multimetro: {
    usa: ['Tensión: rueda en V, una punta a cada lado, con el circuito encendido.', 'Corriente: cable rojo en A, abre el circuito y métete en medio.', 'Resistencia y pitido: con todo apagado.', 'Si no sabes cuánto va a salir, empieza por la escala más grande.'],
    prueba: ['Junta las puntas en el pitido: tiene que sonar.', 'Antes de fiarte de un cero, mide algo que sabes que tiene tensión, después lo tuyo, y otra vez lo primero.', 'Mide una pila nueva: 1,5 V y un poco. Si se va mucho, cambia la del aparato.'],
  },
  soldador: {
    usa: ['Limpia la punta y ponle una gota de estaño.', 'Calienta a la vez la pata y el cobre, uno o dos segundos.', 'Acerca el estaño a la pieza, no a la punta. Cuando fluya, quita el estaño y después el soldador.', 'No soples ni muevas hasta que se enfríe.'],
    prueba: ['Buena: brillante y con forma de volcán, que sube por la pata.', 'Mala: una bola, o mate y con grumos. Se recalienta con un poco de estaño nuevo.', 'Mueve la pieza: si la soldadura se mueve, está fría.'],
  },
  osciloscopio: {
    usa: ['La pinza a la masa del circuito y la punta a lo que quieres ver.', 'Ajusta los voltios hasta que la onda llene media pantalla, y el tiempo hasta ver dos o tres vueltas.', 'Pon el disparo a media altura de la onda: se queda quieta.'],
    prueba: ['Conecta la sonda a la señal de prueba que trae delante: sale una onda cuadrada.', 'Si las esquinas salen redondas o con picos, se gira el tornillo de la sonda.', 'Si la onda sale diez veces mayor o menor, la escala de la sonda no coincide.'],
  },
};
