/**
 * Lo que se enseña alrededor de cada ficha: un ejemplo resuelto con otros números, cómo se hace eso de verdad con las manos,
 * y qué buscar si se quiere ver hecho. Aquí no hay reglas de juego: es el libro.
 * El ejemplo no cuenta como pista, porque lleva números distintos a los del problema: enseña el camino, no la respuesta.
 */
import { NOTE_E } from './electronica.ts';

export interface Note {
  /** Un caso resuelto paso a paso, con números que no son los del problema. */
  ejemplo: string[];
  /** Cómo se monta o se hace de verdad, con las manos. Lo que no sale en la fórmula. */
  monta?: string[];
  /** Qué escribir para verlo hecho en vídeo. No es un enlace: es una búsqueda, que no caduca. */
  busca?: string;
}

export const NOTE: Record<string, Note> = {
  // ---------------------------------------------------------------- Electricidad, nivel 0
  ohm: {
    ejemplo: [
      'Una bomba de riego que es una resistencia de 8 Ω, enchufada a 24 V.',
      'I = V / R = 24 / 8 = 3 A.',
      'Si fuera de 4 Ω pasarían 6 A: al bajar la resistencia a la mitad, la corriente se dobla.',
      'Y al revés: un cable que se ensucia y sube su resistencia deja pasar menos.',
    ],
    monta: [
      'Para medir corriente, el aparato va en serie: hay que abrir el circuito y meterlo en medio.',
      'Para medir tensión va en paralelo, una punta a cada lado de lo que quieres medir.',
      'Nunca midas corriente con las puntas puestas a los dos lados de la batería: eso es un corto a través del aparato.',
    ],
    busca: 'ley de Ohm explicada con multímetro',
  },
  potencia: {
    ejemplo: [
      'La misma línea de 12 V con una resistencia de 4 Ω.',
      'Primero la corriente: I = 12 / 4 = 3 A.',
      'P = V · I = 12 · 3 = 36 W.',
      'Sale lo mismo por el otro camino: P = V² / R = 144 / 4 = 36 W.',
      'Esos 36 W son calor. Una resistencia de 1/4 W ahí dura un segundo.',
    ],
    monta: ['Toda resistencia trae dos números: cuántos ohmios y cuántos vatios aguanta. El segundo es el que se olvida y el que la quema.'],
    busca: 'potencia disipada resistencia calcular vatios',
  },
  energia: {
    ejemplo: [
      'Una luz de 15 W encendida 8 horas.',
      'E = P · t = 15 · 8 = 120 Wh.',
      'Son 0,12 kWh, que de una batería de 12 V salen como 10 Ah.',
      'Un vatio no dice nada de la noche: lo que vacía una batería son los vatios hora.',
    ],
    busca: 'diferencia entre vatios y vatios hora',
  },
  serie: {
    ejemplo: [
      'Dos resistencias seguidas, de 10 Ω y 20 Ω, con 12 V.',
      'R total = 10 + 20 = 30 Ω.',
      'I = 12 / 30 = 0,4 A, y por las dos pasa lo mismo.',
      'Cada una se queda con su parte: 0,4 · 10 = 4 V y 0,4 · 20 = 8 V. Suman los 12.',
    ],
    busca: 'circuito en serie corriente y caída de tensión',
  },
  paralelo: {
    ejemplo: [
      'Dos lámparas de 12 Ω colgadas de la misma línea de 12 V.',
      'Cada una tira de 12 / 12 = 1 A, así que la línea da 2 A.',
      'Vistas juntas son 6 Ω: la mitad, porque hay el doble de caminos.',
      'Por eso al enchufar más cosas a una línea, la que sufre es la línea, no las cosas.',
    ],
    monta: ['En paralelo todo va al mismo par de cables: positivo con positivo. Si una se funde, las demás siguen; por eso se cablea así una casa.'],
    busca: 'circuito en paralelo resistencia equivalente',
  },
  divisor: {
    ejemplo: [
      'Línea de 12 V, resistencia de 8 kΩ arriba y 4 kΩ abajo.',
      'V abajo = 12 · 4 / (8 + 4) = 4 V.',
      'La de abajo es un tercio del total, así que se queda con un tercio de la tensión.',
      'Para que a un aparato de 3,3 V no le llegue más, la de abajo tiene que ser pequeña al lado de la de arriba.',
    ],
    monta: ['Cuidado con lo que cuelgues de la salida: si lo que lee tiene poca resistencia de entrada, cambia el reparto y el divisor miente.'],
    busca: 'divisor de tensión para sensor 3.3V',
  },
  cable: {
    ejemplo: [
      'Un tramo de 25 metros con cable de 4 mm².',
      'R = 0,0175 · (2 · 25) / 4 = 0,219 Ω, contando ida y vuelta.',
      'Con 8 A pasando, la caída es 0,219 · 8 = 1,75 V.',
      'De 12 V le llegan 10,25 al aparato. Con cable de 10 mm² la caída baja a 0,7 V.',
    ],
    monta: [
      'La sección es la del cobre, no la del plástico de fuera.',
      'En baja tensión, el cable casi nunca se elige por lo que aguanta sin quemarse, sino por lo que se come de tensión en el camino.',
      'Y se cuenta ida y vuelta: el negativo también es cable.',
    ],
    busca: 'caída de tensión cable 12V calcular sección',
  },
  fusible: {
    ejemplo: [
      'Una carga de 120 W a 12 V: I = 120 / 12 = 10 A de normal.',
      'El cable es de 2,5 mm² y aguanta unos 20 A.',
      'El fusible va entre los dos: por encima de 10 A con margen, y por debajo de 20.',
      'Uno de 16 A cumple. Uno de 10 saltaría cada vez que arranque algo; uno de 25 dejaría arder el cable.',
    ],
    monta: [
      'El fusible va lo más cerca posible del positivo de la batería: protege el cable que viene después, no al aparato del final.',
      'Si uno salta dos veces, no se pone uno más gordo: se busca por qué salta.',
    ],
    busca: 'cómo elegir el fusible correcto 12V',
  },
  bateria: {
    ejemplo: [
      'Un banco de 12,8 V y 100 Ah.',
      'Lo que guarda: 12,8 · 100 = 1.280 Wh.',
      'De litio se usa hasta el 80 %: 1.024 Wh de verdad.',
      'Con un gasto de 70 W aguanta 1.024 / 70 ≈ 14,6 horas.',
      'De plomo solo se usa la mitad, y entonces el mismo banco da la mitad de noches.',
    ],
    monta: ['Los amperios hora de la etiqueta se miden descargando despacio. Si tiras fuerte, salen menos: una batería no da lo mismo a 5 A que a 50.'],
    busca: 'amperios hora vatios hora batería profundidad descarga',
  },
  panel: {
    ejemplo: [
      'Dos placas de 150 Wp donde hay 3,5 horas de sol pleno al día.',
      'E = 2 · 150 · 3,5 = 1.050 Wh al día.',
      'Esas «horas de sol pleno» no son las horas de luz: son todas las horas del día juntadas como si fueran de mediodía.',
      'En diciembre pueden ser la mitad que en junio, y el día que peor va es el que hay que cubrir.',
    ],
    monta: ['Una sombra pequeña sobre una placa no quita un trozo: puede tumbar casi toda la fila, porque las células van en serie.'],
    busca: 'horas de sol pico cálculo instalación solar',
  },

  union: {
    ejemplo: [
      'Un empalme retorcido y con cinta tiene unos 500 mΩ, es decir 0,5 Ω.',
      'Con 10 A pasando: P = I² · R = 100 · 0,5 = 50 W.',
      'Cincuenta vatios en un punto del tamaño de una uña: eso es un soldador encendido dentro de la pared.',
      'Bien engarzado son 10 mΩ: P = 100 · 0,01 = 1 W, que se nota tibio y nada más.',
      'Y como va con el cuadrado, con 20 A ese mismo empalme malo daría 200 W.',
    ],
    monta: [
      'Retorcer y tapar con cinta no es una unión: es una unión que empeora cada día, porque el cobre se afloja al calentarse y enfriarse.',
      'Engarzar pide la tenaza que corresponde al terminal; con unos alicates queda flojo y se ve bien por fuera.',
      'Soldar es para unir el cobre, no para rellenar un hueco: si la unión se mueve, el estaño se agrieta.',
      'Toda unión va cubierta -funda termorretráctil o regleta- y, si puede, donde se pueda mirar dentro de un año.',
    ],
    busca: 'cómo engarzar terminales y empalmar cables correctamente',
  },
  medir: {
    ejemplo: [
      'Una resistencia de 3 Ω a 12 V: deberían pasar 12 / 3 = 4 A.',
      'Al meter un multímetro con 0,5 Ω en el camino, el circuito pasa a tener 3,5 Ω.',
      'Lo que marca: 12 / 3,5 = 3,43 A. Se ha quedado un 14 % por debajo de lo que había.',
      'Con uno de 0,01 Ω: 12 / 3,01 = 3,99 A, que ya es la verdad.',
      'Cuanto más pequeña sea la resistencia del circuito, más mete la pata el aparato.',
    ],
    monta: [
      'Para medir corriente, el cable rojo cambia de agujero y el aparato se mete en serie. Es el error que más fusibles de multímetro se lleva.',
      'Para medir tensión va en paralelo y no hace falta cortar nada.',
      'Una pinza amperimétrica no toca el circuito: no añade resistencia, pero tampoco afina igual en corriente continua.',
    ],
    busca: 'medir corriente con multímetro en serie burden voltage',
  },

  // ---------------------------------------------------------------- Electricidad, nivel 1
  diodo: {
    ejemplo: [
      'Un diodo de silicio en una línea de 12 V.',
      'Conduciendo se queda con 0,7 V, así que al otro lado llegan 11,3.',
      'Con 2 A pasando, el diodo disipa 0,7 · 2 = 1,4 W: se calienta de verdad.',
      'Un Schottky se queda con 0,35 y disipa la mitad; por eso se usan para esto.',
      'Al revés no pasa nada, y eso es lo que impide que la batería se vacíe hacia la placa de noche.',
    ],
    monta: ['La raya del diodo es por donde sale la corriente. Puesto al revés, el circuito no funciona y no se entiende por qué.'],
    busca: 'diodo de bloqueo panel solar para qué sirve',
  },
  led: {
    ejemplo: [
      'Un LED de 2,1 V que quiere 15 mA, en una línea de 9 V.',
      'La resistencia se queda con 9 − 2,1 = 6,9 V.',
      'R = 6,9 / 0,015 = 460 Ω. De las que se venden, 470.',
      'Lo que disipa: P = I² · R = 0,015² · 470 = 0,106 W, así que una de 1/4 W sobra.',
    ],
    monta: ['La pata larga del LED es el positivo. Sin resistencia en serie, el LED se come toda la corriente que pueda dar la fuente y dura un destello.'],
    busca: 'calcular resistencia para LED',
  },
  mosfet: {
    ejemplo: [
      'Un MOSFET de 5 mΩ conmutando 20 A.',
      'P = I² · Rds(on) = 400 · 0,005 = 2 W.',
      'Con uno de 50 mΩ serían 20 W: diez veces más, por la misma corriente.',
      'El cuadrado es lo que engaña: al doblar la corriente, el calor se multiplica por cuatro.',
    ],
    monta: [
      'Un MOSFET de los normales necesita 10 V en la puerta para abrirse del todo; con 3,3 V de un micro se queda a medias y se calienta. Para eso están los de nivel lógico.',
      'La puerta nunca se deja al aire: una resistencia a masa la mantiene cerrada cuando nadie manda.',
    ],
    busca: 'MOSFET como interruptor Rds on nivel lógico',
  },
  termica: {
    ejemplo: [
      'Una pieza que disipa 2 W, con 62 °C/W hasta el aire, en un día de 30 °C.',
      'Tj = 30 + 2 · 62 = 154 °C. Si aguanta 125, está muerta.',
      'Con un disipador que deje el conjunto en 10 °C/W: Tj = 30 + 20 = 50 °C.',
      'La temperatura de fuera suma siempre: la misma pieza aguanta en enero y se va en agosto.',
    ],
    monta: ['Entre la pieza y el disipador va pasta o una lámina: el aire que queda entre dos superficies planas aísla más de lo que parece.'],
    busca: 'resistencia térmica disipador calcular temperatura unión',
  },
  condensador: {
    ejemplo: [
      'Una resistencia de 4,7 kΩ cargando un condensador de 10 µF.',
      'τ = R · C = 4.700 · 0,00001 = 0,047 s, o sea 47 ms.',
      'A los 47 ms el condensador tiene el 63 % de la tensión; a los 235 ms (cinco τ) está cargado.',
      'Para que un rebote de 20 ms no llegue a disparar una entrada, basta con que τ sea bastante mayor que esos 20 ms.',
    ],
    monta: ['Los electrolíticos tienen polaridad: la raya es el negativo. Al revés se hinchan y revientan. Y guardan carga un rato después de apagar.'],
    busca: 'constante de tiempo RC carga condensador',
  },
  bobina: {
    ejemplo: [
      'Un relé de 0,2 H al que pasan 30 mA, y se corta en una millonésima de segundo.',
      'V = L · ΔI / Δt = 0,2 · 0,03 / 0,000001 = 6.000 V en teoría.',
      'En la práctica se para donde algo se rompa: casi siempre el transistor que conmuta.',
      'Con un diodo en paralelo con la bobina, la corriente sigue dando vueltas por ahí y la tensión se queda en la de la fuente más 0,7.',
    ],
    monta: [
      'El diodo va al revés de la corriente normal: con la raya hacia el positivo. Puesto al derecho, es un cortocircuito.',
      'Esto vale para todo lo que tenga bobinas: relés, motores, electroválvulas y bombas.',
    ],
    busca: 'diodo rueda libre flyback relé bobina',
  },
  regulador: {
    ejemplo: [
      'Bajar de 12 V a 5 V para un aparato que pide 1,5 A.',
      'Un regulador lineal se queda con los 7 V que sobran: 7 · 1,5 = 10,5 W en calor.',
      'Da 7,5 W útiles gastando 18: rinde un 42 %, y hay que sacar ese calor de algún sitio.',
      'Uno conmutado al 90 % hace lo mismo gastando 8,3 W, y se queda templado.',
    ],
    monta: ['El lineal es más barato, no mete ruido y vale para poca corriente. En cuanto hay que bajar mucho o mover amperios, conmutado.'],
    busca: 'regulador lineal vs convertidor buck eficiencia',
  },

  // ---------------------------------------------------------------- Electricidad, nivel 2
  adc: {
    ejemplo: [
      'Un conversor de 10 bits midiendo hasta 5 V.',
      '2¹⁰ = 1.024 pasos, así que cada paso son 5 / 1.024 = 4,88 mV.',
      'Si la señal solo llega a 100 mV, estás usando 20 pasos de los 1.024: el resto del margen se desperdicia.',
      'Amplificando esa señal 40 veces llena los 4 V y pasas a tener 800 pasos para lo mismo.',
    ],
    monta: [
      'Los bits no dan precisión por sí solos: con ruido de 20 mV, los tres últimos bits de un conversor de 12 no significan nada.',
      'Promediar varias lecturas quita ruido al azar, pero no arregla una señal que no llena el margen.',
    ],
    busca: 'resolución ADC bits acondicionamiento de señal',
  },
  calibracion: {
    ejemplo: [
      'Una sonda metida en los dos patrones: en el de pH 7,00 marca −5 mV y en el de 4,00 marca 160 mV.',
      'Pendiente = (160 − (−5)) / (4 − 7) = 165 / −3 = −55 mV por punto de pH.',
      'Una sonda nueva daría −59, así que a esta le queda poco, pero todavía mide.',
      'En el depósito marca 60 mV: pH = 7 + (60 − (−5)) / (−55) = 7 − 1,18 = 5,82.',
    ],
    monta: [
      'Se calibra con dos patrones que dejen dentro el valor que vas a medir, y con el líquido a la misma temperatura.',
      'Entre medida y medida, enjuagar con agua destilada y secar a toques, nunca frotando el bulbo.',
      'Una sonda de pH no se guarda nunca en seco ni en agua destilada: se guarda en su solución.',
    ],
    busca: 'calibración de dos puntos sonda de pH',
  },
  pid: {
    ejemplo: [
      'Un depósito que hay que mantener a 22 °C, con el mando de 0 a 1.',
      'Solo con Kp = 0,5: sube rápido y se queda clavado un grado por debajo, para siempre. Es lo normal: si el error llegara a cero, el mando se apagaría.',
      'Subiendo Kp a 5 el error baja a 0,1 grados, pero empieza a pasarse y a bailar.',
      'Dejando Kp = 0,5 y añadiendo Ki = 0,002, el error se va solo en unos minutos, sin bailar.',
      'Kd frena justo antes de llegar; con un sensor lento, mejor dejarlo en cero.',
    ],
    monta: [
      'Primero a mano: pon el mando fijo al 60 % y mira cuánto tarda y hasta dónde sube. Eso ya te dice cómo de lento es lo que estás controlando.',
      'Después sube Kp hasta que oscile, y quédate con la mitad de eso. La integral, siempre pequeña y al final.',
      'Si el mando se pasa el día pegado al tope, el problema no es el PID: es que la estufa o la bomba se quedan cortas.',
    ],
    busca: 'sintonizar PID método Ziegler Nichols explicado',
  },
  retardo: {
    ejemplo: [
      'Una bomba de corrector que baja 0,13 pH por minuto, y un sensor que tarda 90 segundos en enterarse.',
      'Mientras no se entera, ya has echado 0,13 · 1,5 = 0,2 puntos de pH.',
      'Si además la integral sigue sumando durante esa espera, el doble.',
      'Por eso con retardo se dosifica a golpes: echar, parar, esperar a que se mezcle y volver a mirar.',
    ],
    monta: [
      'El retardo se mide: echa un chorro contado y cronometra cuánto tarda el sensor en moverse.',
      'Se baja moviendo el agua -una bomba de recirculación- y poniendo el sensor donde ya esté mezclada, no al lado del punto donde se echa.',
    ],
    busca: 'tiempo muerto control de procesos dosificación',
  },

  // ---------------------------------------------------------------- Electricidad, nivel 3
  mppt: {
    ejemplo: [
      'Una placa de 300 Wp: su hoja dice 33 V y 9,1 A en el punto de máxima potencia, y 9,5 A en corto.',
      'Enganchada directa a un banco de 24 V trabaja a 24 V, no a 33: 24 · 9,5 = 228 W.',
      'Siguiendo su punto: 33 · 9,1 = 300 W, menos un 4 % del convertidor, 288.',
      'Son 60 W de diferencia con el mismo sol y la misma placa, casi una cuarta parte.',
      'Cuanto más lejos esté la batería del punto de la placa, más se pierde: con frío, la placa sube su tensión y la diferencia crece.',
    ],
    monta: ['Un regulador de seguimiento permite poner placas en serie a más tensión, y así el cable de bajada puede ser más fino para la misma potencia.'],
    busca: 'MPPT vs PWM regulador solar diferencia real',
  },
  bms: {
    ejemplo: [
      'Un banco de 100 Ah que esta mañana tenía 30 Ah dentro.',
      'Entran 15 A durante 3 horas: 45 Ah. Salen 20. Quedan 30 + 45 − 20 = 55 Ah.',
      'La tensión del conjunto marca 13,2 V, igual que marcaría con 40 Ah o con 70: entre el 20 y el 90 % casi no se mueve.',
      'Lo que sí dice algo es la celda más alta: si una llega a 3,65 V, se para la carga aunque el conjunto parezca bajo.',
    ],
    monta: [
      'Antes de montar un banco, las celdas se dejan todas a la misma tensión y se cargan juntas la primera vez.',
      'Un equilibrador pasivo mueve muy poca corriente: corrige una celda que se desvía un poco, no una celda estropeada.',
      'El litio-hierro-fosfato no se carga por debajo de cero grados: ahí se estropea sin avisar.',
    ],
    busca: 'BMS LiFePO4 balanceo celdas cargar correctamente',
  },

  // ---------------------------------------------------------------- Huerta
  agua: {
    ejemplo: [
      'Un suelo arenoso: se queda con el 12 % de agua y la planta ya no puede sacar por debajo del 5 %.',
      'Útil = (12 − 5) / 100 · 400 mm = 28 mm, o sea 28 litros por metro cuadrado.',
      'Si no se deja bajar de la mitad, hay 14 mm para gastar.',
      'Con un cultivo que bebe 5 mm al día, toca regar cada 2,8 días.',
      'Esa misma cuenta en suelo franco da casi el doble de días: por eso en arena se riega poco y a menudo.',
    ],
    monta: [
      'Para saber si hay que regar no hace falta aparato: se coge tierra de la profundidad de las raíces y se aprieta. Si se hace bola y mancha la mano, hay agua.',
      'Y se mira dónde están de verdad las raíces, no dónde crees: casi siempre más arriba de lo que parece.',
    ],
    busca: 'capacidad de campo punto de marchitez agua útil del suelo',
  },
  sed: {
    ejemplo: [
      'Un día de referencia 4 mm con 60 m² de lechuga, que bebe 0,9 veces esa referencia.',
      'ETc = 4 · 0,9 = 3,6 mm, y en 60 m² son 3,6 · 60 = 216 litros.',
      'Eso es lo que necesita la planta. Lo que hay que sacar del pozo depende del riego: por aspersión, con un 75 % aprovechado, 216 / 0,75 = 288 litros.',
      'Con goteo, 240. La diferencia, todos los días del verano, es un pozo.',
    ],
    monta: ['El coeficiente del cultivo cambia con lo crecido que esté: recién plantado bebe la mitad que en plena carga, y al final vuelve a bajar.'],
    busca: 'evapotranspiración ETo Kc cálculo riego huerto',
  },
  abono: {
    ejemplo: [
      'Tres toneladas de lechuga que se llevan 2 kg de nitrógeno por tonelada: 6 kg en total.',
      'El compost tiene un 1,5 % de nitrógeno, y el primer año se libera un 35 %.',
      'De cada kilo de compost quedan disponibles 0,015 · 0,35 = 0,00525 kg.',
      'Hacen falta 6 / 0,00525 = 1.143 kg. Más de una tonelada para reponer seis kilos.',
      'El resto no se pierde: se queda en el suelo y se irá soltando en los años siguientes.',
    ],
    monta: [
      'Lo que se echa en otoño tiene todo el invierno para mineralizarse; lo que se echa en primavera llega tarde a la planta.',
      'Un análisis de suelo cada dos o tres años cuesta poco y evita echar lo que ya sobra.',
    ],
    busca: 'extracción de nutrientes por cosecha cálculo abonado',
  },
  compost: {
    ejemplo: [
      'Cien kilos de restos verdes con 2,5 % de nitrógeno y 40 % de carbono: 2,5 kg de N y 40 de C.',
      'La paja lleva 0,5 % de N y 45 % de C.',
      'Para quedarse en 30 de carbono por cada uno de nitrógeno: (40 + 0,45x) / (2,5 + 0,005x) = 30.',
      '40 + 0,45x = 75 + 0,15x → 0,3x = 35 → x = 117 kg de paja.',
      'Casi el doble de peso en paja que en verde, y eso que la paja tiene menos agua.',
    ],
    monta: [
      'Se cuentan kilos de carbono y de nitrógeno, no kilos de material: la hierba fresca es casi toda agua.',
      'Si huele a amoníaco, le falta carbono y le sobra humedad. Si no se calienta en una semana, le sobra carbono o le falta agua.',
      'Volteando cada pocos días entra aire, y con aire no huele.',
    ],
    busca: 'relación carbono nitrógeno compost cómo equilibrar',
  },
  dli: {
    ejemplo: [
      'Unas luces que dan 300 µmol por metro cuadrado y segundo, encendidas 12 horas.',
      'DLI = 300 · 12 · 3.600 / 1.000.000 = 12,96 mol por metro cuadrado y día.',
      'A una lechuga, que pide entre 12 y 17, le vale. A un tomate, que pide más de 20, no.',
      'Y cuesta lo suyo: esas luces sobre 20 m² son unos 2,4 kW, que en 12 horas son 29 kWh.',
    ],
    monta: [
      'El mismo foco a 30 cm o a 60 cm no da lo mismo: la luz cae con el cuadrado de la distancia.',
      'Antes de poner luces se mira si lo que falta es luz o es temperatura: una planta fría tampoco crece aunque la ilumines.',
    ],
    busca: 'DLI PPFD cuánta luz necesita un cultivo',
  },
  ec: {
    ejemplo: [
      'Un depósito de 200 litros de agua con 0,5 dS/m, y la solución tiene que quedar en 2,0.',
      'Hay que subir 1,5 dS/m, que son 1,5 · 640 = 960 mg por litro.',
      'En 200 litros: 960 · 200 = 192.000 mg = 192 gramos de sales.',
      'La conductividad no distingue de qué sal es: puedes tener la EC perfecta y faltarte calcio.',
    ],
    monta: [
      'La conductividad se lee compensada a 25 grados; si el aparato no compensa, el mismo agua marca distinto por la mañana y por la tarde.',
      'El agua de lluvia viene casi a cero, y la de pozo puede traer la mitad del trabajo hecho, pero con las sales que a ti no te sirven.',
    ],
    busca: 'EC conductividad solución nutritiva hidroponía',
  },
  alcalinidad: {
    ejemplo: [
      'Dos mil litros de agua con 100 mg/L de alcalinidad.',
      'Cada 50 mg son un miliequivalente: 100 / 50 = 2 meq por litro.',
      'Neutralizando el 75 %: 2 · 2.000 · 0,75 = 3.000 miliequivalentes.',
      'El ácido fosfórico del 75 % da unos 12.100 meq por litro: 3.000 / 12.100 = 0,248 L, o sea 248 mL.',
      'Dos aguas con el mismo pH 7,8 pueden pedir el doble la una que la otra, según los bicarbonatos que lleven.',
    ],
    monta: [
      'El ácido se echa al agua, nunca el agua al ácido, y diluido: concentrado quema y salpica.',
      'Se echa poco a poco, moviendo, y se espera unos minutos antes de volver a medir.',
      'No se neutraliza todo: un poco de alcalinidad sujeta el pH y evita que cualquier cosa lo dispare.',
    ],
    busca: 'alcalinidad del agua de riego cálculo de ácido',
  },
  clorosis: {
    ejemplo: [
      'Un suelo con 20 mg/kg de hierro y pH 7,2.',
      'A ese pH solo queda disponible un 12,6 % de lo que hay: 20 · 0,126 = 2,5 mg/kg.',
      'El cultivo pide 4,5, así que amarillea con hierro de sobra alrededor.',
      'Echar más hierro casi no cambia nada: a 30 mg/kg seguirían siendo 3,8 disponibles. Lo que hay que mover es el pH.',
    ],
    monta: [
      'Se mira qué hojas amarillean: las nuevas con los nervios verdes es hierro; las viejas enteras amarillas es nitrógeno, que sí se mueve dentro de la planta.',
      'En suelo con cal, bajar el pH cuesta años. Lo que funciona es un quelato que aguante el pH alto, o plantar lo que vive bien en esa tierra.',
    ],
    busca: 'clorosis férrica suelo calizo por qué el hierro se bloquea',
  },
};
Object.assign(NOTE, NOTE_E);
