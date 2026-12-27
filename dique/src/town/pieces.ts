/**
 * El taller: qué es cada pieza que se toca en el juego, para qué sirve, cómo está hecha por dentro y por qué funciona así.
 * El dibujo de cada una está en `render/piece.ts`; aquí van las palabras. Ninguna regla del juego depende de este archivo.
 */
import { PIEZA_E } from './componentes.ts';

export interface Pieza {
  /** Cómo se llama, si no lo dice ya su dibujo. */
  name?: string;
  /** Qué es, en una frase. */
  que: string;
  /** Para qué sirve, y qué pasa si no está. */
  sirve: string;
  /** Cómo está hecha y por qué eso le da sus propiedades. */
  dentro: string[];
  /** Cómo se lee lo que lleva escrito, si lleva algo. */
  lee?: string[];
  /** Dónde aparece en el valle. */
  donde: string;
  /** La ficha del temario donde se usa. */
  card?: string;
  busca?: string;
}

export const PIEZA: Record<string, Pieza> = {
  regulador: {
    name: 'Regulador',
    que: 'Un chip de tres patas que recibe una tensión cualquiera y deja a la salida siempre la misma.',
    sirve: 'Dar 5 V limpios a lo que se quema con 12. El 7805 es el de toda la vida; el conmutado hace lo mismo sin tirar tanto en calor.',
    dentro: [
      'En el lineal, un transistor en serie hace de grifo: se abre o se cierra lo justo para que a la salida queden 5 V.',
      'Una referencia fija y un comparador miran la salida todo el tiempo y corrigen el grifo. No hay nada que ajustar.',
      'La tensión que sobra se queda en ese transistor, y por la corriente que pasa se convierte en calor: (entrada − salida) · corriente.',
      'Trae dos protecciones: limita la corriente y se corta solo si se calienta demasiado. Por eso un 7805 sin disipador da 5 V a ratos.',
      'El conmutado no hace de grifo, sino de interruptor: abre y cierra miles de veces por segundo y una bobina alisa el resultado. Por eso apenas se calienta.',
    ],
    lee: ['En 7805, el 78 es de tensión positiva y el 05, los voltios de salida: un 7812 da 12.', 'Visto de frente y con las patas hacia abajo: entrada, masa y salida.', 'La letra importa: un L7805CV aguanta 1,5 A, y un L78L05, con su cápsula pequeña, solo 0,1.'],
    donde: 'Entre la línea de las placas y las bombas del cultivo hidropónico.',
    card: 'regulador',
    busca: 'regulador 7805 cómo funciona disipador',
  },
  disipador: {
    name: 'Disipador',
    que: 'Un trozo de aluminio con aletas que se atornilla a una pieza para que su calor llegue al aire.',
    sirve: 'Que el chip no pase de su temperatura. Sin él, una cápsula TO-220 sube unos 50 grados por cada vatio.',
    dentro: [
      'No enfría por debajo del aire: solo hace más fácil el camino del calor. Con el aire a 40 °C, el chip siempre estará por encima.',
      'Las aletas dan más superficie en el mismo sitio, y es la superficie la que suelta el calor.',
      'Los caminos se suman, como resistencias en serie: del chip a la chapa, de la chapa al disipador y del disipador al aire.',
      'Entre las dos superficies va pasta térmica: el aire que queda en los poros aísla, y la pasta lo echa fuera.',
    ],
    lee: ['Se vende por sus °C/W: cuantos menos, mejor. Uno de 10 °C/W sube 10 grados por cada vatio que tenga que sacar.', 'Se monta con las aletas de pie, para que el aire caliente suba entre ellas, y nunca encerrado en una caja sin rejillas.'],
    donde: 'En el regulador de las placas y en el MOSFET de la bomba.',
    card: 'termica',
    busca: 'cómo elegir disipador TO-220 resistencia térmica',
  },
  resistencia: {
    que: 'Un trozo de material que deja pasar la corriente a duras penas, y siempre la misma para la misma tensión.',
    sirve: 'Fijar cuánta corriente pasa por algo que no sabe limitarse solo -un LED-, repartir una tensión en dos trozos, o convertir electricidad en calor a propósito.',
    dentro: [
      'Un tubito de cerámica con una capa finísima de carbono o de metal por fuera, y dos tapas metálicas con sus patillas.',
      'En esa capa se corta un surco en espiral: cuanto más largo es el camino que le queda a la corriente, más ohmios tiene. Así se ajusta el valor pieza a pieza.',
      'En la fábrica se va cortando mientras se mide: se para en cuanto llega al valor. De ahí vienen las tolerancias, el ±5 % o el ±1 %.',
      'Lo que la mata es el calor: cada una aguanta unos vatios, y pasados, la capa se quema y se abre.',
    ],
    lee: [
      'Cuatro bandas: las dos primeras son cifras, la tercera dice cuántos ceros van detrás y la cuarta, lo que puede equivocarse.',
      'Marrón 1, rojo 2, naranja 3, amarillo 4, verde 5, azul 6, violeta 7, gris 8, blanco 9, negro 0.',
      'Amarillo, violeta, marrón y oro: 4, 7, un cero y ±5 %, o sea 470 Ω.',
      'Las de cinco bandas llevan tres cifras, y las pequeñas de montaje superficial llevan el número impreso: 471 son 470 Ω.',
    ],
    donde: 'En el piloto del almacén y en el sensor del aljibe.',
    card: 'ohm',
    busca: 'código de colores de resistencias explicado',
  },
  electrolitico: {
    que: 'Un almacén pequeño de electricidad: se llena y se vacía muchas veces por segundo, y por eso aguanta lo que una batería no puede seguir.',
    sirve: 'Alisar una tensión que va a saltos y aguantar los bajones cuando algo arranca de golpe. Sin uno de estos, un motor al arrancar apaga el aparato que tiene al lado.',
    dentro: [
      'Dos láminas de aluminio enrolladas como un canuto, con papel empapado en electrolito entre ellas.',
      'Lo que aísla no es el papel: es una capa de óxido de un grosor ridículo sobre una de las láminas. Como el aislante es tan fino, cabe mucha carga en muy poco sitio.',
      'Esa capa solo se mantiene si la corriente va en un sentido: por eso tiene un lado positivo y otro negativo, y al revés se hincha y revienta.',
      'El electrolito es líquido y con los años se seca, sobre todo si está caliente. Por eso en un aparato viejo lo primero que se cambia son estos.',
    ],
    lee: ['Lleva escrito lo que guarda y lo que aguanta: 470 µF y 25 V.', 'La raya con los signos menos marca el negativo, y de fábrica la pata larga es el positivo.'],
    donde: 'En las placas de la ciudad y en el contador del aljibe.',
    card: 'condensador',
    busca: 'condensador electrolítico por dentro cómo funciona',
  },
  ceramico: {
    que: 'Otro almacén, mucho más pequeño y más rápido, y sin lado positivo ni negativo.',
    sirve: 'Quitarle el ruido a la alimentación justo al lado de cada chip, y dejar pasar las señales rápidas sin dejar pasar la continua.',
    dentro: [
      'Muchas placas metálicas muy finas, una encima de otra, con cerámica entre ellas; todas las pares van a una patilla y todas las impares a la otra.',
      'Al apilar decenas de placas se suma mucha superficie en un grano del tamaño de un arroz.',
      'La cerámica aguanta el calor y el tiempo, así que estos no se secan como los electrolíticos.',
    ],
    lee: ['Un número de tres cifras: las dos primeras, y la tercera dice cuántos ceros le siguen, en picofaradios.', '104 son 10 y cuatro ceros: 100.000 pF, que son 100 nF.'],
    donde: 'En cualquier placa, pegado a los chips.',
    card: 'condensador',
    busca: 'condensador cerámico código 104 cómo se lee',
  },
  diodo: {
    que: 'Una pieza que solo deja pasar la corriente en un sentido.',
    sirve: 'Que la batería no se vacíe hacia el panel de noche, convertir la corriente alterna en continua, y dar salida a la corriente de una bobina cuando se corta.',
    dentro: [
      'Dos trozos de silicio pegados, preparados de distinta manera: uno con sobra de electrones y otro con huecos donde caben.',
      'En la frontera se forma una zona que no deja pasar a nadie. Empujando en un sentido, esa zona se estrecha y la corriente pasa; en el otro, se ensancha y cierra el paso.',
      'Para abrir esa frontera hacen falta unos 0,7 V, y por eso un diodo de silicio siempre se queda con esa tensión. Los Schottky, hechos de otra manera, se quedan con la mitad.',
      'El tamaño del trozo de silicio decide cuántos amperios aguanta.',
    ],
    lee: ['La raya pintada marca el lado por el que sale la corriente.', 'El número es el modelo: un 1N4007 aguanta 1 A y 1.000 V.'],
    donde: 'Entre la placa y la batería, y en paralelo con la bobina del relé.',
    card: 'diodo',
    busca: 'cómo funciona un diodo unión PN explicado',
  },
  led: {
    que: 'Un diodo hecho de un material en el que la electricidad, al pasar, sale en forma de luz.',
    sirve: 'Avisar de que algo está encendido, y hoy también alumbrar: por cada vatio da varias veces más luz que una bombilla de hilo.',
    dentro: [
      'Un chip de medio milímetro metido en una copa que hace de espejo, y un hilo de oro finísimo que lleva la corriente a la cara de arriba.',
      'Todo ello ahogado en una resina transparente que además hace de lente: la forma de la punta decide si la luz sale en un haz o abierta.',
      'El color no se pinta: lo decide el material del chip, porque cada uno suelta la energía en un salto distinto. Por eso un LED azul cae 3 V y uno rojo 2.',
      'El blanco es un LED azul con un polvo amarillo encima que se traga parte del azul y lo devuelve en amarillo. Juntos se ven blancos.',
    ],
    lee: ['La pata larga es el positivo, y el lado plano del borde marca el negativo.'],
    donde: 'El piloto del almacén.',
    card: 'led',
    busca: 'cómo está hecho un LED por dentro',
  },
  mosfet: {
    que: 'Un interruptor sin piezas que se muevan: una tensión en su puerta abre o cierra el paso entre las otras dos patas.',
    sirve: 'Encender una bomba o un motor desde un sensor o un micro, que no pueden con esa corriente, y conmutarlo miles de veces por segundo sin desgastarse.',
    dentro: [
      'Una placa de silicio con dos islas, la fuente y el drenador, y entre ellas un camino que normalmente está cortado.',
      'Encima, una placa metálica -la puerta- separada por un aislante. Al poner tensión ahí, su campo atrae electrones a la superficie y abre un canal entre las dos islas.',
      'La puerta no toca nada: es un condensador. No consume corriente para mantenerse abierta, solo un pellizco cada vez que cambia.',
      'Abierto del todo se comporta como una resistencia pequeña, su Rds(on), y lo que disipa es I² por esa resistencia. La chapa metálica es la que saca ese calor al disipador.',
      'Si la puerta no recibe bastante tensión, el canal se queda a medio abrir: la resistencia sube y la pieza se quema. Para mandarlos desde 3,3 V se hacen los de nivel lógico.',
    ],
    donde: 'El que enciende la bomba desde el sensor del aljibe.',
    card: 'mosfet',
    busca: 'MOSFET cómo funciona canal puerta explicado',
  },
  fusible: {
    que: 'Un hilo preparado para ser lo más débil del circuito.',
    sirve: 'Que cuando algo salga mal, lo que se rompa sea una pieza de céntimos y no el cable de dentro de la pared.',
    dentro: [
      'Un hilo de una aleación concreta dentro de un tubo de cristal o cerámica, con una tapa metálica en cada punta.',
      'Por el hilo pasa la misma corriente que por el circuito, y como tiene algo de resistencia, se calienta con I² por R. Pasado su límite, se funde por el punto más fino.',
      'No es instantáneo: los rápidos cortan en milésimas, y los lentos aguantan un rato el arranque de un motor sin saltar.',
      'Los de cerámica rellenos de arena apagan el arco que se forma al cortar; por eso se usan donde hay mucha corriente.',
    ],
    lee: ['Lleva marcado lo que aguanta y hasta qué tensión: 16 A y 250 V.'],
    donde: 'En la línea del taller, pegado a la batería.',
    card: 'fusible',
    busca: 'tipos de fusibles rápido lento cómo funcionan',
  },
  rele: {
    que: 'Un interruptor que se cierra con un imán, y el imán lo haces tú con una bobina.',
    sirve: 'Mandar mucha corriente desde un hilo que lleva muy poca, y dejar los dos lados completamente separados: lo que conmuta no toca lo que manda.',
    dentro: [
      'Una bobina enrollada sobre un hierro. Al pasarle corriente, el hierro tira de una lámina.',
      'Esa lámina lleva un contacto en la punta, que al bajar junta los dos bornes de potencia. Un muelle la devuelve cuando se quita la corriente.',
      'Entre la bobina y los contactos solo hay aire y plástico: por eso se puede conmutar algo peligroso desde un aparato de 5 V.',
      'Al cortar la bobina salta una punta de tensión enorme, que es lo que se lleva por delante el transistor que la manda. De ahí el diodo en paralelo.',
      'Es mecánico, así que se gasta: tiene un número de maniobras contadas, y hace clic.',
    ],
    donde: 'El que enciende la bomba.',
    card: 'bobina',
    busca: 'relé por dentro cómo funciona bobina contactos',
  },
  bobina: {
    que: 'Hilo de cobre enrollado, muchas veces sobre un núcleo de hierro.',
    sirve: 'Guardar energía un instante y suavizar los cambios de corriente. Es lo que hay dentro de un transformador, de un relé y de cualquier fuente conmutada.',
    dentro: [
      'Al pasar corriente por el hilo aparece un campo magnético alrededor, y el núcleo lo concentra.',
      'Ese campo guarda energía. Para crearlo hay que empujar, y por eso la corriente de una bobina sube despacio en vez de aparecer de golpe.',
      'Y al revés: si se le corta el paso, el campo devuelve lo que tenía como una punta de tensión. Cuanto más rápido el corte, más alta la punta.',
      'El núcleo se satura: pasada cierta corriente deja de ayudar y la bobina se comporta como un simple trozo de hilo.',
    ],
    donde: 'En el relé de la bomba.',
    card: 'bobina',
    busca: 'inductancia bobina campo magnético explicado',
  },
  integrado: {
    que: 'Un trozo de silicio del tamaño de una uña con miles o millones de transistores grabados, metido en una cápsula con patas.',
    sirve: 'Hacer en una pieza lo que necesitaría una placa entera: amplificar, medir, contar, decidir. Los chips de la radio del valle son de estos.',
    dentro: [
      'El chip se graba sobre una oblea de silicio en capas, por luz: se cubre, se ilumina a través de un dibujo y se ataca lo que ha quedado al descubierto. Decenas de veces, una capa encima de otra.',
      'De una oblea salen cientos de chips. Se prueban uno a uno y los que no pasan se tiran: por eso el precio depende de cuántos salen buenos.',
      'Cada chip se pega a un marco metálico y se le sueldan hilos finísimos de oro o aluminio desde sus pastillas hasta cada pata.',
      'Después se envuelve todo en plástico negro. La cápsula no es adorno: protege de la luz y la humedad, y conduce el calor hacia fuera.',
      'La muesca o el punto marcan la pata 1, y a partir de ahí se cuentan en el sentido contrario al reloj.',
    ],
    donde: 'En la radio y en los aparatos de medida.',
    card: 'adc',
    busca: 'cómo se fabrica un chip de silicio litografía',
  },
  celda: {
    que: 'Una pila recargable: guarda electricidad en forma de química y la devuelve cuando se le pide.',
    sirve: 'Pasar la noche. Es lo que convierte unas placas que solo dan de día en una casa con luz a las once.',
    dentro: [
      'Láminas apiladas o enrolladas: una de cobre con grafito, otra de aluminio con el material que da nombre a la celda, y entre las dos un separador muy fino empapado.',
      'Al cargar, los iones de litio viajan de un lado al otro y se meten entre las capas de grafito; al descargar, vuelven. La electricidad va por fuera, por el circuito.',
      'La tensión no la elige el fabricante: la fija la química. Una celda de litio-hierro-fosfato da 3,2 V, y para 12 V se ponen cuatro en serie.',
      'El separador es lo único que impide que las dos caras se toquen. Si se perfora, se queman: por eso no se aplastan ni se perforan.',
      'La capacidad en amperios hora se mide descargando despacio; tirando fuerte salen menos, y en frío todavía menos.',
    ],
    donde: 'El banco que aguanta la noche de la casa común.',
    card: 'bms',
    busca: 'celda LiFePO4 por dentro cómo funciona',
  },
  celula: {
    que: 'Una lámina de silicio que, cuando le da la luz, separa cargas y empuja corriente.',
    sirve: 'Es la pieza con la que el valle tiene electricidad sin quemar nada.',
    dentro: [
      'Silicio preparado de dos maneras distintas, una capa sobre otra. En la frontera entre las dos aparece un campo eléctrico fijo.',
      'Cuando un fotón entra, le arranca un electrón a un átomo. El campo de la frontera manda el electrón a un lado y el hueco al otro, y si hay un cable fuera, el electrón da la vuelta por él.',
      'Por eso cada célula da siempre la misma tensión -medio voltio y pico-, llueva o haga sol: lo que cambia con la luz es la corriente.',
      'Las cintas finas de la cara son de plata y recogen la corriente; estorban un poco a la luz, y por eso son lo más finas posible.',
      'Una placa de 36 células en serie da unos 18 V, que es justo lo que hace falta para cargar una batería de 12.',
    ],
    donde: 'Las placas del tejado de la casa común.',
    card: 'panel',
    busca: 'célula fotovoltaica cómo funciona unión PN',
  },
  union: {
    que: 'Lo que hace que dos cables sean uno solo, y el punto por donde más empalmes fallan.',
    sirve: 'Llevar la corriente de un sitio a otro sin dejarse por el camino tensión ni calor.',
    dentro: [
      'Un terminal engarzado no se aprieta y ya está: la tenaza deforma el metal hasta que los hilos de cobre y el terminal quedan sin aire en medio. Eso se llama unión en frío y, bien hecha, aguanta décadas.',
      'En una regleta el tornillo aprieta los hilos contra una placa. Funciona, pero se afloja con el calor y el frío, y hay que volver a apretarla de vez en cuando.',
      'Soldar junta los metales con estaño fundido, pero el estaño se agrieta si la unión se mueve: no vale donde haya vibración.',
      'Retorcer y tapar con cinta deja aire entre los hilos. El aire no conduce, así que la corriente pasa por unos pocos puntos de contacto, que se calientan, se oxidan y conducen todavía peor. Cada día un poco más.',
    ],
    donde: 'En el empalme del cable de la bomba.',
    card: 'union',
    busca: 'engarzar terminales crimpado correcto cables',
  },
  sonda: {
    que: 'Un bulbo de cristal especial que genera una tensión pequeñísima según lo ácida que esté el agua que lo rodea.',
    sirve: 'Saber el pH de verdad, que es lo que decide si una planta puede coger el hierro del suelo o se queda amarilla rodeada de él.',
    dentro: [
      'El bulbo es de un vidrio que deja que los iones de hidrógeno se asomen a su superficie. Cuanto más ácido hay fuera, más se desequilibra respecto al líquido de dentro.',
      'Ese desequilibrio es una tensión: unos 59 mV por cada punto de pH, y cero al llegar a 7.',
      'Dentro lleva un hilo de plata en una solución conocida, que es la referencia contra la que se compara.',
      'Da tan poquísima corriente que un multímetro normal la hunde solo con medirla: hace falta un amplificador de entrada muy alta.',
      'El vidrio se va gastando y la pendiente baja de los 59 mV. Cuando cae por debajo de 50, la sonda ya no mide: se cambia.',
    ],
    donde: 'En el depósito de la huerta.',
    card: 'calibracion',
    busca: 'electrodo de pH cómo funciona vidrio Nernst',
  },
};
Object.assign(PIEZA, PIEZA_E);
export const PIEZAS = Object.keys(PIEZA);