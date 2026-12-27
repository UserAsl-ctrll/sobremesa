/**
 * El cuaderno: qué se aprende y con qué problema se aprende. Aquí no hay pantalla ni estado de partida, solo el temario.
 * Una ficha (`CARD`) es un concepto con su ley y su fórmula. Un reto (`TRIAL`) es un problema de la ciudad que obliga a usarla.
 * Para añadir un concepto: una entrada en `CARD` y un reto en `TRIAL`. La prueba `test/book.test.ts` comprueba que la solución del reto funciona de verdad.
 */
import { cable, mppt as topOf, panel as curve, run as solveOver, solve, type Part } from './circuit.ts';
import { control, dose, warm, type Control, type Gains, type Loop } from './control.ts';
import { next } from './rng.ts';

export type Field = 'luz' | 'tierra';
export const FIELDS: Field[] = ['luz', 'tierra'];
export const FIELD: Record<Field, { name: string; text: string }> = {
  luz: { name: 'Electricidad', text: 'Lo que mueve el agua, la luz y las máquinas' },
  tierra: { name: 'Huerta', text: 'Lo que hace falta para que de esta tierra salga comida' },
};

/** Un concepto: lo que dice la ley, cómo se escribe y por qué importa aquí. `needs` son los conceptos que hay que saber antes. */
export interface Card {
  id: string;
  field: Field;
  name: string;
  lv: 0 | 1 | 2 | 3;
  needs: string[];
  law: string;
  math: string;
  why: string;
}
export const CARD: Record<string, Card> = {
  ohm: { id: 'ohm', field: 'luz', name: 'Ley de Ohm', lv: 0, needs: [], law: 'La corriente que pasa es la tensión dividida por la resistencia', math: 'I = V / R', why: 'Con esto sabes si por un cable van dos amperios o doscientos, antes de enchufarlo' },
  potencia: { id: 'potencia', field: 'luz', name: 'Potencia', lv: 0, needs: ['ohm'], law: 'La potencia es la tensión por la corriente, y lo que se disipa en una resistencia es la corriente al cuadrado por ella', math: 'P = V · I = I² · R', why: 'La potencia es lo que calienta. Casi todo lo que se quema, se quema por aquí' },
  energia: { id: 'energia', field: 'luz', name: 'Energía', lv: 0, needs: ['potencia'], law: 'La energía es la potencia por el tiempo que esté funcionando', math: 'E = P · t  (Wh)', why: 'Un vatio no dice nada de la noche. Lo que vacía una batería son los vatios hora' },
  serie: { id: 'serie', field: 'luz', name: 'En serie', lv: 0, needs: ['ohm'], law: 'Puestas una detrás de otra, las resistencias se suman y por todas pasa la misma corriente', math: 'R = R₁ + R₂', why: 'Un cable largo está en serie con lo que alimenta, lo quieras o no' },
  paralelo: { id: 'paralelo', field: 'luz', name: 'En paralelo', lv: 0, needs: ['ohm'], law: 'Puestas al mismo sitio, todas tienen la misma tensión y las corrientes se suman', math: '1/R = 1/R₁ + 1/R₂', why: 'Así se cuelgan las casas de la misma línea: cada una tira de lo suyo' },
  divisor: { id: 'divisor', field: 'luz', name: 'Divisor de tensión', lv: 0, needs: ['serie'], law: 'Dos resistencias en serie reparten la tensión en la misma proporción que sus valores', math: 'V₂ = V · R₂ / (R₁ + R₂)', why: 'Es como un sensor le cuenta a un aparato de 3,3 V lo que pasa en una línea de 12' },
  cable: { id: 'cable', field: 'luz', name: 'El cable tiene resistencia', lv: 0, needs: ['serie', 'potencia'], law: 'Un cable de cobre resiste según su largo y su grosor, ida y vuelta, y esa resistencia se come tensión', math: 'R = ρ · 2L / S,  ρ = 0,0175 Ω·mm²/m', why: 'La mitad de las averías de una instalación lejana son un cable demasiado fino' },
  fusible: { id: 'fusible', field: 'luz', name: 'Fusible', lv: 0, needs: ['potencia'], law: 'El fusible se funde antes de que la corriente estropee el cable: va por encima de lo que pasa de normal y por debajo de lo que aguanta el cable', math: 'I normal < I fusible < I cable', why: 'Un fusible de más no protege nada, y uno de menos te deja a oscuras cada tarde' },
  bateria: { id: 'bateria', field: 'luz', name: 'Baterías', lv: 0, needs: ['energia'], law: 'Lo que guarda una batería son sus amperios hora por su tensión, y de eso solo se usa una parte si quieres que dure años', math: 'E = V · Ah · profundidad', why: 'Es lo que decide si la noche se pasa con luz o a oscuras' },
  panel: { id: 'panel', field: 'luz', name: 'Paneles solares', lv: 0, needs: ['energia'], law: 'Un panel da al día sus vatios pico por las horas de sol pleno del sitio, y bastante menos en invierno', math: 'E = Wp · horas de sol pico', why: 'Los vatios pico son de día claro y a mediodía: contar con ellos todo el día es quedarse corto' },
  union: { id: 'union', field: 'luz', name: 'Unir dos cables', lv: 0, needs: ['potencia'], law: 'Toda unión es una resistencia metida en el camino, y la corriente al cuadrado por esa resistencia es calor concentrado en un punto del tamaño de una uña', math: 'P = I² · R de la unión', why: 'Casi ningún incendio eléctrico empieza en el cable: empieza en una unión floja, y antes de arder lleva meses calentándose' },
  medir: { id: 'medir', field: 'luz', name: 'Medir sin cambiar lo que mides', lv: 0, needs: ['serie'], law: 'Para medir corriente hay que meter el aparato en el camino, y el aparato trae su propia resistencia: si no es pequeña al lado de la del circuito, lo que lees ya no es lo que había', math: 'I leída = V / (R + R del aparato)', why: 'Explica por qué dos multímetros dan números distintos en el mismo sitio, y cuál de los dos miente' },
  diodo: { id: 'diodo', field: 'luz', name: 'Diodo', lv: 1, needs: ['ohm'], law: 'Deja pasar en un sentido, y en ese sentido se come unos 0,7 voltios; en el otro, no pasa nada', math: 'V = 0,7 V al conducir', why: 'Sin un diodo de bloqueo, de noche la batería se descarga hacia el panel' },
  led: { id: 'led', field: 'luz', name: 'LED con su resistencia', lv: 1, needs: ['divisor', 'potencia'], law: 'Un LED no se enchufa solo: la resistencia en serie es la que fija su corriente', math: 'R = (V − Vf) / I', why: 'Es el primer circuito que se diseña entero, y el primero que se quema si te lo saltas' },
  mosfet: { id: 'mosfet', field: 'luz', name: 'MOSFET como interruptor', lv: 1, needs: ['potencia'], law: 'Al conducir se comporta como una resistencia pequeña, y lo que disipa crece con el cuadrado de la corriente', math: 'P = I² · Rds(on)', why: 'Es lo que enciende una bomba desde un aparato que no puede con ella' },
  termica: { id: 'termica', field: 'luz', name: 'Calor', lv: 1, needs: ['mosfet'], law: 'Cada vatio disipado sube la temperatura de la unión según la resistencia térmica hasta el aire', math: 'Tj = Ta + P · Rth', why: 'Aquí se ve por qué una pieza que aguanta cuarenta amperios se quema con diez' },
  condensador: { id: 'condensador', field: 'luz', name: 'Condensador', lv: 1, needs: ['ohm'], law: 'Un condensador tarda en cargarse: en una constante de tiempo llega al 63 % de la tensión, y a las cinco ya está', math: 'τ = R · C', why: 'Es lo que aguanta un bajón, lo que quita un rebote y lo que alisa una tensión sucia' },
  bobina: { id: 'bobina', field: 'luz', name: 'Bobina y diodo de rueda libre', lv: 1, needs: ['diodo', 'mosfet'], law: 'Una bobina no deja que su corriente se corte de golpe: si le quitas el paso, la tensión sube hasta donde haga falta', math: 'V = L · ΔI / Δt', why: 'Sin un diodo que le dé camino, esa punta se lleva por delante lo que haya conmutado: relés, motores y bombas' },
  adc: { id: 'adc', field: 'luz', name: 'Lo que ve el aparato', lv: 2, needs: ['divisor'], law: 'Un conversor parte su margen en pasos iguales: con doce bits y 3,3 V son 4.096 pasos de 0,8 mV, y lo que no llene ese margen se mide a trozos más gordos', math: 'paso = fondo / 2ⁿ', why: 'Una señal pequeña metida en un margen grande se mide a saltos, y entonces el sensor no distingue un palmo de agua' },
  calibracion: { id: 'calibracion', field: 'luz', name: 'Calibrar con dos puntos', lv: 2, needs: ['adc'], law: 'Dos patrones conocidos dan la recta del sensor: su pendiente y por dónde pasa. Una sonda con poca pendiente ya no mide, por mucho que marque algo', math: 'pendiente = ΔmV / Δvalor', why: 'Sin calibrar, un número con tres decimales puede estar entero equivocado, y encima parece de fiar' },
  // ---------------------------------------------------------------- La huerta
  agua: { id: 'agua', field: 'tierra', name: 'El agua que guarda la tierra', lv: 0, needs: [], law: 'Un suelo retiene agua entre su capacidad de campo y el punto en que la planta ya no puede sacarla. Lo de en medio es lo único que sirve, y se mide en milímetros, que son litros por metro cuadrado', math: 'útil = (CC − PM) · profundidad', why: 'Es lo que dice cada cuántos días hay que regar, y por qué en arena hay que regar poco y a menudo' },
  sed: { id: 'sed', field: 'tierra', name: 'Lo que bebe un cultivo', lv: 0, needs: ['agua'], law: 'Lo que se evapora del suelo y lo que transpira la planta se calculan juntos: la referencia del día por el coeficiente del cultivo, que cambia según lo crecido que esté', math: 'ETc = ET0 · Kc', why: 'Regar «lo que parezca» es quedarse corto en julio y pudrir raíces en abril' },
  abono: { id: 'abono', field: 'tierra', name: 'Lo que se lleva la cosecha', lv: 0, needs: [], law: 'Cada tonelada que sale de la huerta se lleva unos kilos de nitrógeno, fósforo y potasio. Lo que no se repone, sale del banco del suelo, y ese banco se vacía', math: 'reponer = cosecha · extracción / (riqueza · lo que se libera)', why: 'Es la diferencia entre una huerta que aguanta veinte años y una que se agota en cuatro' },
  compost: { id: 'compost', field: 'tierra', name: 'La mezcla del montón', lv: 0, needs: ['abono'], law: 'Un montón de compost necesita unas treinta partes de carbono por cada una de nitrógeno: con más nitrógeno apesta a amoníaco y lo pierde, y con más carbono se queda frío y no se hace', math: 'C/N = carbono total / nitrógeno total', why: 'Es lo que convierte un montón de restos en abono de verdad, y gratis' },
  dli: { id: 'dli', field: 'tierra', name: 'La luz de todo el día', lv: 1, needs: ['sed'], law: 'A una planta no le importa cuánta luz hay en un instante, sino cuánta le ha caído en todo el día, sumada', math: 'DLI = PPFD · horas · 3600 / 1.000.000', why: 'Explica por qué en diciembre una lechuga se queda parada aunque el invernadero esté caliente, y lo que cuesta de verdad suplirlo con luces' },
  ec: { id: 'ec', field: 'tierra', name: 'Sal en el agua', lv: 1, needs: ['sed'], law: 'La conductividad mide cuánta sal lleva el agua, toda junta: no dice de qué, pero dice cuánto. Un dS/m son unos 640 mg por litro', math: 'mg/L ≈ 640 · EC', why: 'De menos, la planta pasa hambre; de más, no puede beber aunque el depósito esté lleno' },
  alcalinidad: { id: 'alcalinidad', field: 'tierra', name: 'Por qué el pH no se queda quieto', lv: 1, needs: ['ec'], law: 'Lo que cuesta bajar el pH de un agua no lo dice su pH, sino su alcalinidad: los bicarbonatos que lleva disueltos, que se van comiendo el ácido que echas', math: 'ácido = alcalinidad (meq/L) · litros · parte que se neutraliza', why: 'Es la cuenta que convierte «echa un chorrito» en un número, y la razón de que dos aguas con el mismo pH pidan dosis muy distintas' },
  clorosis: { id: 'clorosis', field: 'tierra', name: 'Hambre que no es falta', lv: 1, needs: ['alcalinidad'], law: 'Que un elemento esté en el suelo no quiere decir que la planta pueda cogerlo: con el pH alto el hierro se queda bloqueado, y la planta amarillea rodeada de hierro', math: 'disponible = lo que hay · lo que deja el pH', why: 'Echar más de lo que ya sobra es el error más caro y más repetido de la huerta' },
  mppt: { id: 'mppt', field: 'luz', name: 'Sacarle todo al sol', lv: 3, needs: ['panel', 'regulador'], law: 'Un panel da su máxima potencia a una tensión suya, que no es la de la batería. Un regulador sencillo lo obliga a trabajar donde mande la batería; uno de seguimiento lo deja en su punto y convierte lo que sobra en corriente', math: 'P = V · I(V), máximo en Vmp', why: 'Entre engancharlo directo y seguir su punto hay casi la quinta parte de la cosecha de sol, y en invierno más' },
  bms: { id: 'bms', field: 'luz', name: 'Cuidar las baterías', lv: 3, needs: ['bateria'], law: 'En una batería de litio la tensión casi no se mueve entre el 20 y el 90 %, así que por la tensión no se sabe lo que queda: hay que contar lo que entra y lo que sale. Y manda la celda que más suba, no la suma', math: 'carga = Ah metidos − Ah sacados', why: 'Una celda que se adelanta se carga sola hasta romperse mientras el conjunto parece estar perfecto' },
  pid: { id: 'pid', field: 'luz', name: 'Mando que se corrige solo', lv: 2, needs: ['condensador'], law: 'Tres partes: una que responde a lo que falta, otra que arregla lo que se queda corto por mucho que tarde, y otra que frena antes de llegar', math: 'u = Kp·e + Ki·∫e + Kd·de/dt', why: 'Es lo que mantiene un semillero a su temperatura, un depósito a su nivel y una solución a su pH, sin estar encima' },
  retardo: { id: 'retardo', field: 'luz', name: 'Retardo y sobredosis', lv: 2, needs: ['pid'], law: 'Cuando el sensor va tarde, sigues mandando sobre algo que ya está hecho: con retardo, más ganancia no es mejor, es pasarse', math: 'con retardo, menos Ki', why: 'Dosificar a ciegas es como se estropea una cosecha entera en veinte minutos' },
  regulador: { id: 'regulador', field: 'luz', name: 'Bajar la tensión', lv: 1, needs: ['potencia', 'termica'], law: 'Un regulador lineal tira en calor toda la tensión que sobra; uno conmutado la convierte y pierde poco', math: 'P perdida = (Vin − Vout) · I', why: 'La misma tarea, con el mismo aparato, puede gastar cinco veces más según cómo bajes la tensión' },
};
export const CARDS = Object.keys(CARD);

/** Lo que el jugador tiene que decidir. O eliges una pieza, o dices qué va a marcar el aparato; las dos cosas las comprueba el solucionador. */
export interface Slot {
  id: string;
  name: string;
  unit: string;
  help?: string;
  /** Las piezas o valores entre los que se elige. */
  opts?: { v: number; name: string }[];
  /** Un número que se decide y se escribe, sin lista: las ganancias de un mando, por ejemplo. */
  free?: boolean;
  /** Predecir una medida: se teclea y se compara con lo que sale de resolver el circuito. `vp` e `ip` son los picos de una simulación en el tiempo, y `settle`, `over`, `err` y `swing` lo que hace un lazo de control. */
  of?: { part: string; read: Read; h?: number };
  /** Lo que vale una unidad de las que se teclean: 0,001 si se pide en mA y por dentro se trabaja en amperios. */
  scale?: number;
  /** Cuánto se admite de error al predecir, en tanto por uno. */
  tol?: number;
}
/** Qué se lee: de una pieza (`i`, `v`, `p`, `t`, y los picos `vp` e `ip`), de un lazo (`settle`, `over`, `err`, `swing`) o, en un reto de cuentas, el nombre que le ponga el propio reto. */
export type Read = 'i' | 'v' | 'p' | 't' | 'vp' | 'ip' | 'settle' | 'over' | 'err' | 'swing' | (string & {});
/** Lo que tiene que cumplir el montaje para darlo por bueno. */
export type Goal =
  | { k: 'i' | 'v' | 'p' | 'vp' | 'ip'; part: string; min?: number; max?: number; name: string }
  | { k: 'e'; part: string; h: number; max?: number; room?: { slot: string; k: number }; name: string }
  | { k: string; min?: number; max?: number; unit: string; name: string }
  | { k: 'safe' };

export interface Case {
  trial: string;
  card: string;
  title: string;
  /** Lo que pasa en la ciudad. */
  text: string;
  /** Lo que se pide. */
  ask: string;
  slots: Slot[];
  goals: Goal[];
  /** Monta el circuito con lo que ha elegido el jugador. */
  wire: (pick: Record<string, number>) => Part[];
  /** Si está, el circuito no se mira en reposo sino paso a paso en el tiempo: cuánto dura cada paso, cuántos, y qué cambia por el camino. */
  sim?: { dt: number; steps: number; change?: (t: number, l: Part[]) => Part[] | void };
  /** Si está, esto no es un circuito sino un lazo de control: el mando que pone el jugador contra algo que tarda en responder. */
  ctrl?: { loop: (pick: Record<string, number>) => Loop; gains: (pick: Record<string, number>) => Gains; unit: string };
  /** Si está, no hay circuito que resolver sino cuentas que salen: devuelve cada cosa medida con su nombre, y las metas y las predicciones leen de ahí. */
  calc?: (pick: Record<string, number>) => Record<string, number>;
  /** La temperatura del aire, si no son 25 grados. */
  amb?: number;
  /** Lo que se puede medir antes de tocar nada: el circuito tal como está ahora, y dónde se pone el aparato. Con `val`, lo da otro aparato, como un termómetro. */
  mide?: { antes?: () => Part[]; puntos: { id: string; name: string; unit: string; part?: string; read?: Read; val?: number }[] };
  /** Las hojas de datos de lo que hay en el almacén. */
  hoja?: string[];
  /** Cuentas que el circuito no da y que también tiene que cumplir: las leen las metas con nombre. */
  mas?: (pick: Record<string, number>) => Record<string, number>;
  /** Pasos previos de la cuenta, que se enseñan al corregir. */
  pasos?: (pick: Record<string, number>) => string[];
  /** Las piezas del taller que salen en el problema. Si no se dicen, las de su ficha. */
  piezas?: string[];
  /** La respuesta buena, para generar las opciones y para que las pruebas comprueben el reto. */
  key: Record<string, number>;
  tip: string;
  /** Lo que se arregla en la ciudad al resolverlo, si el reto salió de una avería. */
  fixes?: string;
}
export interface Trial {
  id: string;
  card: string;
  lv: 0 | 1 | 2 | 3;
  /** Qué avería de la ciudad lo levanta, si alguna. */
  breaks?: string[];
  make: (seed: number) => Case;
}

const dec = (n: number, d = 2) => Math.round(n * 10 ** d) / 10 ** d;
/** Tres cifras, que es lo que se lee de un aparato. */
export const tidy = (n: number) => (n === 0 ? 0 : dec(n, Math.max(0, 3 - Math.ceil(Math.log10(Math.abs(n))))));
/** Un número distinto en cada partida, de una lista. */
const es = (n: number) => String(tidy(n)).replace('.', ',');
const neg = (n: number) => (n < 0 ? `(−${es(-n)})` : es(n));
/** Un dato que da un aparato, sin circuito que resolver. */
const dato = (id: string, name: string, val: number, unit: string) => ({ id, name, val, unit });
const vary = <T>(seed: number, l: T[]): T => l[Math.floor(Math.abs(Math.sin(seed * 12.9898) * 43758.5453) % l.length)];
const opt = (l: number[], unit: (v: number) => string) => l.map((v) => ({ v, name: unit(v) }));
const ohms = (v: number) => (v >= 1000 ? `${dec(v / 1000, 1)} kΩ` : `${v} Ω`);
const amps = (v: number) => (v < 1 ? `${Math.round(v * 1000)} mA` : `${dec(v, 1)} A`);
const mm2 = (v: number) => `${v} mm²`;
/** Un número como se escribe aquí: con punto en los miles. */
const big = (n: number) => Math.round(n).toLocaleString('es');
/** Las secciones de cable que hay en el almacén, en milímetros cuadrados. */
export const SECTION = [1.5, 2.5, 4, 6, 10, 16, 25];
/** Mandos que se prueban al montar un reto de control, para asegurar que el problema tiene solución con números redondos. */
const GAINS: [number, number][] = [[0.5, 0.002], [1, 0.004], [2, 0.01], [3, 0.01], [1, 0.002], [0.5, 0.005], [5, 0.02], [1, 0], [2, 0.004], [3, 0.004], [5, 0.01], [2, 0.002], [4, 0.02], [1.5, 0.006], [8, 0.03], [0.8, 0.003]];

export const TRIAL: Record<string, Trial> = {
  // ---------------------------------------------------------------- Nivel 0
  ohm: {
    id: 'ohm', card: 'ohm', lv: 0,
    make: (seed) => {
      const r = vary(seed, [6, 8, 12, 15, 20]), v = vary(seed + 1, [12, 24]);
      return {
        trial: 'ohm', card: 'ohm', title: 'El calentador del vivero',
        text: `En el vivero van a enchufar a la línea un calentador de semillas, que por dentro es solo una resistencia. Nadie ha mirado cuánto va a tirar.`,
        mide: { puntos: [dato('v', 'Tensión de la línea', v, 'V'), dato('r', 'Resistencia del calentador, desenchufado', r, 'Ω')] },
        pasos: () => [`Corriente: ${v} V / ${r} Ω = ${es(v / r)} A`],
        ask: 'Antes de enchufarlo, di cuánta corriente va a pasar por él.',
        slots: [{ id: 'i', name: 'Corriente que pasará', unit: 'A', of: { part: 'calentador', read: 'i' }, help: 'I = V / R' }],
        goals: [{ k: 'safe' }],
        key: {},
        wire: () => [{ id: 'linea', kind: 'src', a: 1, b: 0, v, r: 0.01 }, { id: 'calentador', kind: 'res', a: 1, b: 0, r }],
        tip: `Divide los ${v} voltios entre los ${r} ohmios.`,
      };
    },
  },
  potencia: {
    id: 'potencia', card: 'potencia', lv: 0,
    make: (seed) => {
      const r = vary(seed, [3, 4, 6]), v = 12;
      return {
        trial: 'potencia', card: 'potencia', title: 'Cuánto calienta',
        text: 'Una máquina vieja lleva dentro una resistencia que se pone muy caliente. En la caja dice que no aguanta más de 30 W seguidos.',
        mide: { puntos: [dato('v', 'Tensión de la línea', v, 'V'), dato('r', 'Resistencia, desenchufada', r, 'Ω')] },
        pasos: () => [`Corriente: ${v} V / ${r} Ω = ${es(v / r)} A`, `Potencia: ${v} V × ${es(v / r)} A = ${es((v * v) / r)} W`, (v * v) / r > 30 ? 'La caja dice 30 W como mucho: hay que cambiarla antes de que arda' : 'La caja dice 30 W como mucho: cabe'],
        ask: 'Di qué potencia va a disipar esa resistencia.',
        slots: [{ id: 'p', name: 'Potencia disipada', unit: 'W', of: { part: 'carga', read: 'p' }, help: 'P = V · I, y la corriente sale de Ohm' }],
        goals: [{ k: 'safe' }],
        key: {},
        wire: () => [{ id: 'linea', kind: 'src', a: 1, b: 0, v, r: 0.01 }, { id: 'carga', kind: 'res', a: 1, b: 0, r }],
        tip: 'Saca primero la corriente con Ohm y después multiplícala por la tensión.',
      };
    },
  },
  serie: {
    id: 'serie', card: 'serie', lv: 0,
    make: (seed) => {
      const a = vary(seed, [4, 6, 10]), b = vary(seed + 3, [2, 8, 14]);
      return {
        trial: 'serie', card: 'serie', title: 'Dos tramos, un solo camino',
        text: `De la casa común salen dos tramos de línea, uno detrás del otro, hasta el almacén.`,
        mide: { puntos: [dato('v', 'Tensión de la fuente', 24, 'V'), dato('a', 'Resistencia del primer tramo', a, 'Ω'), dato('b', 'Resistencia del segundo', b, 'Ω')] },
        pasos: () => [`En serie se suman: ${a} + ${b} = ${a + b} Ω`, `Corriente: 24 V / ${a + b} Ω = ${es(24 / (a + b))} A, la misma por los dos tramos`],
        ask: 'Di cuánta corriente pasa por el segundo tramo.',
        slots: [{ id: 'i', name: 'Corriente en el segundo tramo', unit: 'A', of: { part: 'b', read: 'i' }, help: 'En serie se suman las resistencias' }],
        goals: [{ k: 'safe' }],
        key: {},
        wire: () => [{ id: 'linea', kind: 'src', a: 1, b: 0, v: 24, r: 0.01 }, { id: 'a', kind: 'res', a: 1, b: 2, r: a }, { id: 'b', kind: 'res', a: 2, b: 0, r: b }],
        tip: `Suma ${a} y ${b}, y después divide los 24 voltios entre eso. Por los dos pasa lo mismo.`,
      };
    },
  },
  paralelo: {
    id: 'paralelo', card: 'paralelo', lv: 0,
    make: (seed) => {
      const n = vary(seed, [2, 3, 4]), w = vary(seed + 5, [40, 60]);
      return {
        trial: 'paralelo', card: 'paralelo', title: 'Las luces del comedor',
        text: `En el comedor común hay ${n} lámparas de ${w} W, todas colgadas de la misma línea.`,
        mide: { puntos: [dato('v', 'Tensión de la línea', 12, 'V'), dato('i', 'Corriente con una sola encendida', w / 12, 'A')] },
        pasos: () => [`Cada lámpara: ${w} W / 12 V = ${es(w / 12)} A`, `Las ${n} a la vez: ${n} × ${es(w / 12)} = ${es((n * w) / 12)} A`],
        ask: 'Di cuánta corriente sale de la línea con todas encendidas.',
        slots: [{ id: 'i', name: 'Corriente total', unit: 'A', of: { part: 'linea', read: 'i' }, help: 'Todas tienen los mismos 12 V y las corrientes se suman' }],
        goals: [{ k: 'safe' }],
        key: {},
        wire: () => [{ id: 'linea', kind: 'src', a: 1, b: 0, v: 12, r: 0.001 }, ...Array.from({ length: n }, (_, i) => ({ id: `luz${i}`, kind: 'load' as const, a: 1, b: 0, vn: 12, w }))],
        tip: `Cada lámpara tira de ${w} / 12 amperios. Son ${n}.`,
      };
    },
  },
  divisor: {
    id: 'divisor', card: 'divisor', lv: 0,
    make: (seed) => {
      const top = vary(seed, [10000, 15000, 22000]), max = 3.3;
      return {
        trial: 'divisor', card: 'divisor', title: 'El sensor del aljibe',
        text: `El flotador del aljibe manda su señal por una línea larga, pero el aparato que la lee se quema por encima de ${String(max).replace('.', ',')} V. Arriba ya hay puesta una resistencia.`,
        mide: { puntos: [dato('v', 'Tensión de la señal', 12, 'V'), dato('r', 'Resistencia de arriba', top / 1000, 'kΩ')] },
        pasos: (p) => [`Las dos juntas: ${es(top / 1000)} + ${es(p.r / 1000)} = ${es((top + p.r) / 1000)} kΩ`, `Abajo queda: 12 V × ${es(p.r / 1000)} / ${es((top + p.r) / 1000)} = ${es((12 * p.r) / (top + p.r))} V`],
        ask: 'Elige la resistencia de abajo para que al aparato no le lleguen más de 3,3 V, y di qué tensión le llegará.',
        slots: [
          { id: 'r', name: 'Resistencia de abajo', unit: 'Ω', opts: opt([1000, 2200, 3300, 4700, 10000], ohms), help: 'V₂ = 12 · R₂ / (R₁ + R₂)' },
          { id: 'v', name: 'Tensión que le llegará', unit: 'V', of: { part: 'baja', read: 'v' }, tol: 0.05 },
        ],
        goals: [{ k: 'v', part: 'baja', max, name: `La señal no puede pasar de ${String(max).replace('.', ',')} V` }, { k: 'safe' }],
        key: { r: top <= 15000 ? 3300 : 4700 },
        wire: (p) => [{ id: 'linea', kind: 'src', a: 1, b: 0, v: 12, r: 0.01 }, { id: 'alta', kind: 'res', a: 1, b: 2, r: top }, { id: 'baja', kind: 'res', a: 2, b: 0, r: p.r ?? 0, vmax: 50 }],
        tip: 'Cuanto más pequeña sea la de abajo, menos tensión se queda ella.',
      };
    },
  },
  cable: {
    id: 'cable', card: 'cable', lv: 0, breaks: ['pump'],
    make: (seed) => {
      const m = vary(seed, [20, 30, 40, 60]), w = vary(seed + 2, [100, 150]);
      const line = (s: number): Part[] => [
        { id: 'bat', kind: 'battery', a: 1, b: 0, v: 12.6, r: 0.02 },
        { id: 'linea', kind: 'wire', a: 1, b: 2, r: s ? cable(m, s) : 0, imax: s * 8 },
        { id: 'bomba', kind: 'load', a: 2, b: 0, vn: 12.6, w },
      ];
      return {
        trial: 'cable', card: 'cable', title: 'La bomba del río se queda corta',
        text: `La bomba está a ${m} metros de las baterías y pide ${w} W a 12 V. Zumba, pero no arranca bien. El cable que hay puesto es de 1,5 mm².`,
        mide: { antes: () => line(1.5), puntos: [{ id: 'bat', name: 'Tensión en las baterías', unit: 'V', part: 'bat', read: 'v' }, { id: 'bomba', name: 'Tensión en la bomba', unit: 'V', part: 'bomba', read: 'v' }, { id: 'i', name: 'Corriente por el cable', unit: 'A', part: 'linea', read: 'i' }] },
        pasos: (p) => {
          const rc = cable(m, p.s), rb = (12.6 * 12.6) / w, i = 12.6 / (rc + rb);
          return [`El cable: 0,0175 × ${2 * m} m / ${es(p.s)} mm² = ${es(rc)} Ω`, `La bomba: 12,6² / ${w} W = ${es(rb)} Ω`, `Corriente: 12,6 V / (${es(rc)} + ${es(rb)}) Ω = ${es(i)} A, y ese cable aguanta ${es(p.s * 8)} A`, `A la bomba le llegan: ${es(i)} A × ${es(rb)} Ω = ${es(i * rb)} V`];
        },
        ask: 'Elige la sección del cable para que a la bomba le lleguen al menos 11,4 V, sin gastar cobre de más.',
        slots: [
          { id: 's', name: 'Sección del cable', unit: 'mm²', opts: opt(SECTION, mm2), help: 'R = 0,0175 · 2L / S, y esa resistencia está en serie con la bomba' },
          { id: 'v', name: 'Tensión que le llegará', unit: 'V', of: { part: 'bomba', read: 'v' }, tol: 0.03 },
        ],
        goals: [{ k: 'v', part: 'bomba', min: 11.4, name: 'A la bomba le tienen que llegar 11,4 V o más' }, { k: 'safe' }],
        key: { s: SECTION.find((s) => solve(line(s)).flow.bomba.v >= 11.4) ?? 25 },
        wire: (p) => line(p.s || 0),
        tip: `Prueba qué resistencia tiene el cable con cada sección: ${m} metros de ida y vuelta son ${dec(2 * m)} metros de cobre.`,
        fixes: 'La bomba vuelve a dar su caudal',
      };
    },
  },
  fusible: {
    id: 'fusible', card: 'fusible', lv: 0, breaks: ['pump', 'repair'],
    make: (seed) => {
      const w = vary(seed, [100, 150, 200]), s = vary(seed + 7, [4, 6]);
      const i = w / 12;
      const monta = (f: number): Part[] => [
        { id: 'bat', kind: 'battery', a: 1, b: 0, v: 12.6, r: 0.02 },
        { id: 'f', kind: 'fuse', a: 1, b: 2, imax: f },
        { id: 'linea', kind: 'wire', a: 2, b: 3, r: cable(10, s), imax: s * 8 },
        { id: 'taller', kind: 'load', a: 3, b: 0, vn: 12, w },
      ];
      return {
        trial: 'fusible', card: 'fusible', title: 'Otra vez a oscuras el taller',
        text: `La línea del taller lleva ${w} W a 12 V por un cable de ${s} mm², que aguanta ${s * 8} A. El fusible que hay salta cada tarde.`,
        mide: { antes: () => monta(1000), puntos: [{ id: 'i', name: 'Corriente con todo el taller en marcha', unit: 'A', part: 'taller', read: 'i' }, { id: 'v', name: 'Tensión en el taller', unit: 'V', part: 'taller', read: 'v' }] },
        pasos: (p) => {
          const pasa = solve(monta(1000)).flow.taller.i;
          return [`Con todo en marcha pasan ${es(pasa)} A: el fusible tiene que ser mayor`, `El cable aguanta ${s} mm² × 8 = ${s * 8} A: el fusible no puede pasar de ahí`, `El tuyo es de ${p.f} A: ${p.f <= pasa ? 'salta sin que pase nada malo' : p.f > s * 8 ? 'antes que él se quema el cable' : 'queda en medio, que es donde va'}`];
        },
        ask: 'Elige el fusible: tiene que aguantar lo que pasa de normal y fundirse antes que el cable.',
        slots: [{ id: 'f', name: 'Fusible', unit: 'A', opts: opt([5, 10, 16, 20, 25, 40, 63], amps), help: 'Por encima de lo que pasa de normal y por debajo de lo que aguanta el cable' }],
        goals: [{ k: 'calibre', max: s * 8, unit: 'A', name: `El cable aguanta ${s * 8} A y se quemaría antes que un fusible de` }, { k: 'safe' }],
        mas: (p) => ({ calibre: p.f }),
        key: { f: [10, 16, 20, 25, 40].find((f) => f > i * 1.25 && f < s * 8)! },
        wire: (p) => monta(p.f || 0),
        tip: `Si el fusible es menor que ${dec(i, 1)} A se funde solo; si pasa de ${s * 8} A, el que se calienta es el cable.`,
        fixes: 'El taller deja de quedarse a oscuras',
      };
    },
  },
  energia: {
    id: 'energia', card: 'energia', lv: 0, breaks: ['battery'],
    make: (seed) => {
      const w = vary(seed, [40, 60, 90]), h = vary(seed + 1, [10, 12, 14]);
      return {
        trial: 'energia', card: 'energia', title: 'La noche del consultorio',
        text: 'El consultorio deja las luces encendidas toda la noche, y a veces amanece a oscuras. Las baterías guardan 600 Wh, de los que se pueden usar 480.',
        mide: { puntos: [dato('w', 'Lo que consumen las luces', w, 'W'), dato('h', 'Horas que pasan encendidas', h, 'h')] },
        pasos: () => [`Energía: ${w} W × ${h} h = ${w * h} Wh`, w * h > 480 ? `De las baterías salen 480: faltan ${w * h - 480} Wh, y por eso amanece a oscuras` : `De las baterías salen 480: sobran ${480 - w * h} Wh`],
        ask: 'Di cuántos vatios hora se van a gastar esta noche.',
        slots: [{ id: 'e', name: 'Energía de la noche', unit: 'Wh', of: { part: 'luces', read: 'p', h }, tol: 0.05, help: 'E = P · t' }],
        goals: [{ k: 'safe' }],
        key: {},
        wire: () => [{ id: 'bat', kind: 'battery', a: 1, b: 0, v: 12.6, r: 0.02 }, { id: 'luces', kind: 'load', a: 1, b: 0, vn: 12.6, w }],
        tip: `Multiplica los vatios por las ${h} horas. Si pasa de 480 Wh, esa noche no llega.`,
        fixes: 'El consultorio aguanta la noche',
      };
    },
  },
  bateria: {
    id: 'bateria', card: 'bateria', lv: 0, breaks: ['battery'],
    make: (seed) => {
      const w = vary(seed, [80, 120, 160]), h = 13, dod = 0.8;
      return {
        trial: 'bateria', card: 'bateria', title: 'Comprar el banco de baterías',
        text: `La casa común quiere pasar la noche entera con luz, sin sol. Las baterías son de 12,8 V y solo se descargan hasta el ${dod * 100} % para que duren años.`,
        mide: { puntos: [dato('w', 'Lo que gasta la casa de noche', w, 'W'), dato('h', 'Lo que dura la noche', h, 'h')] },
        pasos: (p) => [`Hace falta: ${w} W × ${h} h = ${big(w * h)} Wh`, `El banco guarda: 12,8 V × ${p.ah} Ah = ${big(12.8 * p.ah)} Wh`, `Y de eso se usa el ${dod * 100} %: ${big(12.8 * p.ah * dod)} Wh`],
        ask: 'Elige los amperios hora del banco que aguanten la noche entera.',
        slots: [
          { id: 'ah', name: 'Capacidad del banco', unit: 'Ah', opts: opt([20, 50, 100, 150, 200, 300], (v) => `${v} Ah`), help: `Lo que guarda es 12,8 · Ah, y de eso solo se usa el ${dod * 100} %` },
          { id: 'e', name: 'Energía que hace falta', unit: 'Wh', of: { part: 'casa', read: 'p', h }, tol: 0.05 },
        ],
        goals: [{ k: 'e', part: 'casa', h, room: { slot: 'ah', k: 12.8 * dod }, name: 'La energía de la noche tiene que caber en el banco' }, { k: 'safe' }],
        key: { ah: [20, 50, 100, 150, 200, 300].find((a) => 12.8 * a * dod >= w * h)! },
        wire: () => [{ id: 'bat', kind: 'battery', a: 1, b: 0, v: 12.8, r: 0.02 }, { id: 'casa', kind: 'load', a: 1, b: 0, vn: 12.8, w }],
        tip: `Hacen falta ${w} · ${h} vatios hora, y de cada batería solo cuenta el ${dod * 100} %.`,
        fixes: 'La casa común pasa la noche con luz',
      };
    },
  },
  panel: {
    id: 'panel', card: 'panel', lv: 0, breaks: ['solar'],
    make: (seed) => {
      const kwh = vary(seed, [1.2, 1.8, 2.4]), hsp = vary(seed + 4, [3, 3.5, 4]);
      return {
        trial: 'panel', card: 'panel', title: 'Cuántas placas hacen falta',
        text: `El barrio nuevo se queda sin luz en cuanto llega el invierno. Cada placa del almacén es de 100 Wp.`,
        mide: { puntos: [dato('kwh', 'Gasto de un día, en el contador', kwh, 'kWh'), dato('hsp', 'Sol pleno del día más flojo', hsp, 'h')] },
        ask: 'Elige cuántas placas poner para cubrir el gasto del día más flojo.',
        slots: [{ id: 'n', name: 'Placas de 100 Wp', unit: 'placas', opts: opt([2, 4, 6, 8, 10, 12], (v) => `${v}`), help: 'Una placa de 100 Wp da 100 Wh por cada hora de sol pleno' }],
        goals: [{ k: 'dia', min: kwh * 1000, unit: 'Wh', name: `Hacen falta ${big(kwh * 1000)} Wh al día, y con esas placas salen` }, { k: 'safe' }],
        mas: (p) => ({ dia: p.n * 100 * hsp }),
        pasos: (p) => [`Al día: ${p.n} placas × 100 Wp × ${es(hsp)} h = ${big(p.n * 100 * hsp)} Wh`],
        key: { n: [2, 4, 6, 8, 10, 12].find((n) => n * 100 * hsp >= kwh * 1000)! },
        wire: (p) => [{ id: 'sol', kind: 'panel', a: 1, b: 0, isc: 5.9 * (p.n || 1), voc: 22.5 }, { id: 'carga', kind: 'res', a: 1, b: 0, r: 4 }],
        tip: `Mira cuántos vatios hora da una placa en un día de ${String(hsp).replace('.', ',')} horas de sol, y cuántas veces cabe eso en ${String(kwh).replace('.', ',')} kWh.`,
        fixes: 'El barrio deja de quedarse sin luz',
      };
    },
  },
  // ---------------------------------------------------------------- Nivel 1
  union: {
    id: 'union', card: 'union', lv: 0, breaks: ['pump', 'repair'],
    make: (seed) => {
      const w = vary(seed, [120, 180, 240]), amp = w / 12.6;
      // Lo que se admite ahí depende de la corriente que pase: con 19 A, ninguna unión se queda en medio vatio.
      const tope = Math.round(Math.max(1, amp * amp * 0.008) * 10) / 10;
      const uniones = [
        { v: 500, name: 'Retorcido y con cinta' },
        { v: 50, name: 'Regleta bien apretada' },
        { v: 10, name: 'Terminal engarzado' },
        { v: 2, name: 'Soldado y con funda' },
      ];
      const arma = (mohm: number): Part[] => [
        { id: 'bat', kind: 'battery', a: 1, b: 0, v: 12.6, r: 0.01 },
        { id: 'empalme', kind: 'res', a: 1, b: 2, r: mohm / 1000 },
        { id: 'bomba', kind: 'load', a: 2, b: 0, vn: 12.6, w },
      ];
      return {
        trial: 'union', card: 'union', title: 'El empalme se pone al rojo',
        text: `Donde el cable de la bomba se empalmó a toda prisa, el plástico está negro y huele. Por ahí pasan los ${String(tidy(w / 12.6)).replace('.', ',')} A que pide la bomba, y ese punto no es más grande que una uña.`,
        pasos: (p) => {
          const rb = (12.6 * 12.6) / w, i = 12.6 / (p.u / 1000 + rb);
          return [`La unión: ${es(p.u)} mΩ = ${es(p.u / 1000)} Ω`, `Corriente: ${es(i)} A`, `Calor en el empalme: ${es(i)}² × ${es(p.u / 1000)} = ${es(i * i * (p.u / 1000))} W`];
        },
        mide: { antes: () => arma(500), puntos: [{ id: 'v', name: 'Tensión que se pierde en el empalme', unit: 'V', part: 'empalme', read: 'v' }, { id: 'i', name: 'Corriente que pasa ahora, con el empalme así', unit: 'A', part: 'empalme', read: 'i' }] },
        ask: `Elige cómo se rehace el empalme para que ahí no se vaya más de ${String(tope).replace('.', ',')} W, y di cuánto calor queda.`,
        slots: [
          { id: 'u', name: 'Cómo se une', unit: 'mΩ', opts: uniones, help: 'Lo que calienta no es la tensión: es la corriente al cuadrado por la resistencia de la unión' },
          { id: 'p', name: 'Calor en el empalme', unit: 'W', of: { part: 'empalme', read: 'p' }, tol: 0.08 },
        ],
        goals: [{ k: 'p', part: 'empalme', max: tope, name: `En el empalme no pueden quedarse más de ${String(tope).replace('.', ',')} W` }, { k: 'safe' }],
        key: { u: uniones.map((q) => q.v).find((m) => amp * amp * (m / 1000) <= tope)! },
        wire: (p) => arma(p.u || 0),
        tip: `Son unos ${String(tidy(w / 12.6)).replace('.', ',')} A. Elévalos al cuadrado y multiplica por la resistencia de cada unión, pasándola de miliohmios a ohmios.`,
        fixes: 'El empalme deja de calentarse',
      };
    },
  },
  medir: {
    id: 'medir', card: 'medir', lv: 0,
    make: (seed) => {
      const r = vary(seed, [2, 3, 6]), v = 12;
      const aparatos = [
        { v: 500, name: 'El viejo de la caja (0,5 Ω)' },
        { v: 100, name: 'Uno corriente (0,1 Ω)' },
        { v: 10, name: 'Uno bueno (0,01 Ω)' },
      ];
      const real = v / r;
      return {
        trial: 'medir', card: 'medir', title: 'Dos multímetros, dos números',
        text: `Hay que medir la corriente que pasa por una resistencia. El aparato hay que meterlo en el camino, y cada uno trae su propia resistencia: dos multímetros dan dos números distintos.`,
        mide: { puntos: [dato('v', 'Tensión', v, 'V'), dato('r', 'Resistencia, desenchufada', r, 'Ω')] },
        pasos: (p) => { const i = v / (r + p.a / 1000); return [`Sin aparato: ${v} V / ${r} Ω = ${es(real)} A`, `Con él en medio: ${v} V / (${r} + ${es(p.a / 1000)}) Ω = ${es(i)} A`, `Se equivoca en un ${es((1 - i / real) * 100)} %`]; },
        ask: 'Elige con cuál mides para no equivocarte en más de un 2 %, y di qué marcará.',
        slots: [
          { id: 'a', name: 'Con qué mides', unit: 'mΩ', opts: aparatos, help: 'El aparato queda en serie: su resistencia se suma a la del circuito' },
          { id: 'i', name: 'Lo que va a marcar', unit: 'A', of: { part: 'medidor', read: 'i' }, tol: 0.03 },
        ],
        goals: [{ k: 'i', part: 'medidor', min: real * 0.98, name: `Ese aparato se come parte de la corriente: tendría que marcar más de ${String(tidy(real * 0.98)).replace('.', ',')} A` }, { k: 'safe' }],
        key: { a: aparatos.map((q) => q.v).find((m) => v / (r + m / 1000) >= real * 0.98)! },
        wire: (p) => [
          { id: 'linea', kind: 'src', a: 1, b: 0, v, r: 0.001 },
          { id: 'medidor', kind: 'res', a: 1, b: 2, r: (p.a || 0) / 1000 },
          { id: 'carga', kind: 'res', a: 2, b: 0, r },
        ],
        tip: `Suma la resistencia del aparato a los ${r} Ω y vuelve a dividir los ${v} V entre el total. Compara con los ${String(tidy(real)).replace('.', ',')} A de antes.`,
      };
    },
  },
  diodo: {
    id: 'diodo', card: 'diodo', lv: 1, breaks: ['solar'],
    make: (seed) => {
      const i = vary(seed, [3, 5, 8]);
      return {
        trial: 'diodo', card: 'diodo', title: 'De noche se vacía la batería',
        text: `La placa está conectada directa a la batería y de noche la corriente se va al revés: la batería se descarga por la placa.`,
        mide: { puntos: [dato('i', 'Corriente de la placa, de día', i, 'A'), dato('voc', 'Tensión de la placa sin conectar', 22.5, 'V')] },
        pasos: (p) => [`Por el diodo pasan ${i} A, y ese aguanta ${p.d} A`, `Un diodo de silicio conduciendo se come unos 0,7 V`, `Calor: 0,7 V × ${i} A = ${es(0.7 * i)} W`],
        ask: 'Pon un diodo de bloqueo que aguante esa corriente, y di cuánta tensión se come al conducir.',
        slots: [
          { id: 'd', name: 'Diodo', unit: 'A', opts: opt([1, 3, 10], (v) => `${v} A${v === 1 ? ' (1N4007)' : v === 3 ? ' (1N5401)' : ' (10A10)'}`), help: 'Por el diodo pasa la misma corriente que por la línea' },
          { id: 'v', name: 'Lo que se come el diodo', unit: 'V', of: { part: 'd', read: 'v' }, tol: 0.2 },
        ],
        goals: [{ k: 'safe' }],
        key: { d: [1, 3, 10].find((a) => a > i)! },
        wire: (p) => [
          { id: 'sol', kind: 'panel', a: 1, b: 0, isc: i, voc: 22.5 },
          { id: 'd', kind: 'diode', a: 1, b: 2, vf: 0.7, r: 0.01, imax: p.d || 0.01 },
          { id: 'bat', kind: 'res', a: 2, b: 0, r: 12.6 / i },
        ],
        tip: 'Un diodo de silicio conduciendo se queda con unos 0,7 voltios, pase la corriente que pase.',
        fixes: 'La batería deja de vaciarse de noche',
      };
    },
  },
  led: {
    id: 'led', card: 'led', lv: 1,
    make: (seed) => {
      const v = vary(seed, [12, 24]), ma = vary(seed + 2, [10, 20]);
      const vf = 2;
      return {
        trial: 'led', card: 'led', title: 'El piloto del almacén',
        text: `Quieres un piloto rojo que avise de que la línea está viva. El LED es de ${vf} V y quiere ${ma} mA; con más de 30 mA se quema.`,
        mide: { puntos: [dato('v', 'Tensión de la línea', v, 'V')] },
        pasos: (p) => [`A la resistencia le quedan: ${v} − ${vf} = ${v - vf} V`, `Corriente: ${v - vf} V / ${ohms(p.r).replace('.', ',')} = ${es(((v - vf) / p.r) * 1000)} mA`, `Calor en la resistencia: ${v - vf} V × ${es(((v - vf) / p.r) * 1000)} mA = ${es((v - vf) ** 2 / p.r)} W`],
        ask: 'Elige la resistencia que lo deja en su corriente, y di qué corriente pasará.',
        slots: [
          { id: 'r', name: 'Resistencia en serie', unit: 'Ω', opts: opt([100, 220, 470, 1000, 2200, 4700], ohms), help: 'R = (tensión de la línea − la del LED) / corriente' },
          { id: 'i', name: 'Corriente por el LED', unit: 'mA', scale: 0.001, of: { part: 'led', read: 'i' }, tol: 0.06 },
        ],
        goals: [{ k: 'i', part: 'led', min: ma / 1000 * 0.6, max: ma / 1000 * 1.4, name: `Por el LED tienen que pasar unos ${ma} mA` }, { k: 'safe' }],
        key: { r: [100, 220, 470, 1000, 2200, 4700].reduce((a, b) => (Math.abs(b - (v - vf) / (ma / 1000)) < Math.abs(a - (v - vf) / (ma / 1000)) ? b : a)) },
        wire: (p) => [
          { id: 'linea', kind: 'src', a: 1, b: 0, v, r: 0.01 },
          { id: 'r', kind: 'res', a: 1, b: 2, r: p.r || 0, pmax: 1 },
          { id: 'led', kind: 'led', a: 2, b: 0, vf, r: 2, imax: 0.03 },
        ],
        tip: `La resistencia se queda con ${v} − ${vf} voltios. Divide eso entre los amperios que quieres.`,
      };
    },
  },
  mosfet: {
    id: 'mosfet', card: 'mosfet', lv: 1, breaks: ['pump'],
    make: (seed) => {
      const i = vary(seed, [8, 10, 14]);
      return {
        trial: 'mosfet', card: 'mosfet', title: 'Encender la bomba desde el sensor',
        text: `El sensor del aljibe tiene que encender la bomba. Un sensor no puede con eso, así que lo hace un MOSFET. El que está puesto se calienta demasiado.`,
        mide: { puntos: [dato('i', 'Corriente de la bomba', i, 'A'), dato('amb', 'Temperatura del aire', 25, '°C')] },
        ask: 'Elige el MOSFET y di qué potencia va a disipar al conducir.',
        slots: [
          { id: 'rds', name: 'MOSFET por su Rds(on)', unit: 'Ω', opts: opt([0.1, 0.05, 0.022, 0.006], (v) => `${dec(v * 1000, 1)} mΩ`), help: 'P = I² · Rds(on), y aquí solo se enfría con el aire' },
          { id: 'p', name: 'Potencia que disipará', unit: 'W', of: { part: 'm', read: 'p' }, tol: 0.08 },
        ],
        goals: [{ k: 'safe' }],
        key: { rds: i * i * 0.022 * 62 + 25 < 125 ? 0.022 : 0.006 },
        wire: (p) => [
          { id: 'bat', kind: 'battery', a: 1, b: 0, v: 12.6, r: 0.01 },
          { id: 'm', kind: 'mosfet', a: 1, b: 2, r: p.rds || 0, on: true, imax: 40, rth: 62, tjmax: 125 },
          { id: 'bomba', kind: 'res', a: 2, b: 0, r: 12.6 / i - 0.01 - (p.rds || 0) },
        ],
        tip: `Eleva los ${i} amperios al cuadrado y multiplica por la resistencia del MOSFET. Después mira a cuánto lo pone eso: cada vatio sube 62 grados.`,
        fixes: 'La bomba se enciende sola otra vez',
      };
    },
  },
  termica: {
    id: 'termica', card: 'termica', lv: 1,
    make: (seed) => {
      const i = vary(seed, [14, 18, 22]);
      return {
        trial: 'termica', card: 'termica', title: 'Un disipador para el verano',
        text: `El mismo MOSFET de 22 mΩ, pero ahora en pleno verano. Sin disipador, se va de los 125 °C que aguanta.`,
        mide: { puntos: [dato('i', 'Corriente que mueve', i, 'A'), dato('amb', 'Temperatura del aire', 40, '°C')] },
        ask: 'Elige el disipador. La resistencia térmica del conjunto baja a lo que diga el que pongas.',
        slots: [
          { id: 'rth', name: 'Resistencia térmica con disipador', unit: '°C/W', opts: opt([62, 20, 8, 3], (v) => `${v} °C/W${v === 62 ? ' (sin disipador)' : ''}`), help: 'Tj = aire + P · Rth, y P = I² · 0,022' },
          { id: 't', name: 'Temperatura de la unión', unit: '°C', of: { part: 'm', read: 't' }, tol: 0.06 },
        ],
        goals: [{ k: 'safe' }],
        amb: 40,
        key: { rth: [20, 8, 3].find((r) => 40 + i * i * 0.022 * r < 125)! },
        wire: (p) => [
          { id: 'bat', kind: 'battery', a: 1, b: 0, v: 12.6, r: 0.005 },
          { id: 'm', kind: 'mosfet', a: 1, b: 2, r: 0.022, on: true, imax: 40, rth: p.rth || 1000, tjmax: 125 },
          { id: 'carga', kind: 'res', a: 2, b: 0, r: 12.6 / i - 0.005 - 0.022 },
        ],
        tip: `Saca primero los vatios (I² · 0,022) y después multiplícalos por cada disipador, empezando por 40 grados de aire.`,
      };
    },
  },
  condensador: {
    id: 'condensador', card: 'condensador', lv: 1,
    make: (seed) => {
      const ms = vary(seed, [15, 20, 30]), top = 1.65;
      const wire = (uf: number): Part[] => [
        { id: 'pulso', kind: 'src', a: 1, b: 0, v: 3.3, r: 0.01 },
        { id: 's', kind: 'switch', a: 1, b: 2, on: true },
        { id: 'r', kind: 'res', a: 2, b: 3, r: 10000 },
        { id: 'fuga', kind: 'res', a: 3, b: 0, r: 100000 },
        { id: 'c', kind: 'cap', a: 3, b: 0, cap: uf * 1e-6 },
      ];
      const sim = { dt: 2e-4, steps: 1000, change: (t: number, l: Part[]) => (t > ms / 1000 ? l.map((q) => (q.id === 's' ? { ...q, on: false } : q)) : l) };
      const peak = (uf: number) => { const r = solveOver(wire(uf), sim.dt, sim.steps, 25, sim.change); return r.flow.c.vp ?? 0; };
      return {
        trial: 'condensador', card: 'condensador', title: 'El contador de agua cuenta de más',
        text: `El contador del aljibe marca dos veces cada vez que pasa alguien: el sensor rebota y manda chispazos. La entrada del aparato dispara a partir de ${String(top).replace('.', ',')} V, y delante hay una resistencia de 10 kΩ.`,
        mide: { puntos: [dato('ms', 'Lo que dura el rebote más largo', ms, 'ms'), dato('v', 'Tensión del sensor al rebotar', 3.3, 'V')] },
        pasos: (p) => [`τ = 10 kΩ × ${es(p.c)} µF = ${es(10 * p.c)} ms`, `En ${ms} ms sube un ${es(100 * (1 - Math.exp(-ms / (10 * p.c))))} % de los 3,3 V: ${es(3.3 * (1 - Math.exp(-ms / (10 * p.c))))} V`, `El aparato dispara a ${es(top)} V`],
        ask: 'Elige el condensador que se traga el rebote, y di a cuánto llega a subir la tensión con él puesto.',
        slots: [
          { id: 'c', name: 'Condensador', unit: 'µF', opts: opt([0.47, 1, 2.2, 4.7, 10], (v) => `${String(v).replace('.', ',')} µF`), help: 'τ = R · C, y en τ el condensador va por el 63 %' },
          { id: 'v', name: 'A cuánto llega a subir', unit: 'V', of: { part: 'c', read: 'vp' }, tol: 0.08 },
        ],
        goals: [{ k: 'vp', part: 'c', max: top, name: `Con el rebote no puede pasar de ${String(top).replace('.', ',')} V` }, { k: 'safe' }],
        key: { c: [0.47, 1, 2.2, 4.7, 10].find((uf) => peak(uf) < top) ?? 10 },
        wire: (p) => wire(p.c || 0),
        sim,
        tip: `En ${ms} milisegundos el condensador tiene que haber subido menos de la mitad, así que su constante de tiempo tiene que ser bastante mayor que eso.`,
      };
    },
  },
  bobina: {
    id: 'bobina', card: 'bobina', lv: 1, breaks: ['pump'],
    make: (seed) => {
      const ohm = vary(seed, [120, 180, 240]);
      const wire = (d: number): Part[] => [
        { id: 'bat', kind: 'src', a: 1, b: 0, v: 12, r: 0.01 },
        { id: 'bob', kind: 'ind', a: 1, b: 2, ind: 0.1 },
        { id: 'rb', kind: 'res', a: 2, b: 3, r: ohm },
        { id: 'm', kind: 'mosfet', a: 3, b: 0, r: 0.022, on: true, imax: 40, vmax: 55 },
        ...(d > 0 ? [{ id: 'd', kind: 'diode' as const, a: 3, b: 1, vf: 0.7, r: 0.1, imax: d }] : []),
      ];
      return {
        trial: 'bobina', card: 'bobina', title: 'El MOSFET de la bomba se muere cada semana',
        text: `La bomba se enciende con un relé: una bobina de 0,1 H que conmuta un MOSFET de 55 V. Cada pocos días hay que cambiar el MOSFET, y siempre se va al apagar, nunca al encender.`,
        mide: { puntos: [dato('v', 'Tensión de la línea', 12, 'V'), dato('r', 'Resistencia de la bobina', ohm, 'Ω')] },
        pasos: (p) => [
          `Por la bobina pasan 12 V / ${ohm} Ω = ${es(12000 / ohm)} mA`,
          ...(p.d ? [`Al cortar, siguen dando vueltas por el diodo: el de ${p.d} A va sobrado`, 'El MOSFET ve la línea más el diodo: 12 + 0,7 = 12,7 V'] : ['Al cortar no tienen por dónde seguir: V = L · ΔI / Δt, y con Δt casi cero la tensión sube sin freno', 'Se para donde rompe el MOSFET: 55 V']),
        ],
        ask: 'Pon lo que haga falta para que al cortar no se dispare la tensión, y di a cuánto llega a subir en el MOSFET.',
        slots: [
          { id: 'd', name: 'Qué pones en paralelo con la bobina', unit: '', opts: [{ v: 0, name: 'Nada, así está bien' }, { v: 1, name: 'Diodo de 1 A' }, { v: 3, name: 'Diodo de 3 A' }], help: 'Tiene que aguantar la corriente que lleva la bobina encendida: tensión / resistencia' },
          { id: 'v', name: 'Pico de tensión en el MOSFET', unit: 'V', of: { part: 'm', read: 'vp' }, tol: 0.08 },
        ],
        goals: [{ k: 'safe' }],
        key: { d: 1 },
        wire: (p) => wire(p.d ?? 0),
        sim: { dt: 1e-5, steps: 200, change: (t: number, l: Part[]) => (t > 1e-3 ? l.map((q) => (q.id === 'm' ? { ...q, on: false } : q)) : l) },
        tip: 'La corriente de una bobina no se puede cortar de golpe: si no le das otro camino, se abre el que sea, y el que hay es el MOSFET. Con el diodo, la tensión se queda en la de la fuente más lo que se come el diodo.',
        fixes: 'El relé de la bomba deja de llevarse el MOSFET',
      };
    },
  },
  regulador: {
    id: 'regulador', card: 'regulador', lv: 1, breaks: ['solar'],
    make: (seed) => {
      const i = vary(seed, [0.8, 0.6, 1]), amb = 40;
      // Lo que hay en el almacén, con los números típicos de su hoja: del chip al aire sin nada (`ja`) y del chip a la chapa (`jc`).
      const REG = [
        { name: 'L7805CV', caja: 'TO-220', eff: 0, drop: 2, imax: 1.5, ja: 50, jc: 5 },
        { name: 'L78L05', caja: 'TO-92', eff: 0, drop: 2, imax: 0.1, ja: 200, jc: 0 },
        { name: 'LM2596-5.0', caja: 'TO-220', eff: 0.8, drop: 1.5, imax: 3, ja: 50, jc: 2 },
      ];
      const PASTA = 0.5;
      const rth = (m: number, sa: number) => { const q = REG[m]; return sa && q.jc ? q.jc + PASTA + sa : q.ja; };
      const wire = (p: Record<string, number>): Part[] => {
        const m = REG[p.mod] ? p.mod : 0, q = REG[m];
        return [
          { id: 'linea', kind: 'src', a: 1, b: 0, v: 12, r: 0.001 },
          { id: 'reg', kind: 'reg', a: 1, b: 2, v: 5, name: REG[p.mod] ? q.name : '—', drop: q.drop, imax: q.imax, rth: rth(m, p.sa || 0), tjmax: 125, ...(q.eff ? { eff: q.eff } : {}) },
          { id: 'bomba', kind: 'res', a: 2, b: 0, r: 5 / i },
        ];
      };
      return {
        trial: 'regulador', card: 'regulador', title: 'El regulador huele a quemado',
        text: 'La línea de las placas va a 12 V, y las bombas del cultivo hidropónico, a 5. Entre medias hay un L7805CV sin disipador, dentro de una caja cerrada. Huele a quemado y la placa está marrón: da 5 V un rato, se corta y vuelve. Sin caudal, las raíces se secan.',
        ask: 'Mide, elige regulador y disipador, y di cuánto calor va a soltar y a qué temperatura se queda el chip.',
        piezas: ['regulador', 'disipador'],
        mide: {
          antes: () => wire({}),
          puntos: [
            { id: 'vin', name: 'Tensión a la entrada', unit: 'V', part: 'linea', read: 'v' },
            { id: 'vout', name: 'Tensión a la salida, recién encendido', unit: 'V', part: 'bomba', read: 'v' },
            { id: 'i', name: 'Corriente que piden las bombas', unit: 'A', part: 'bomba', read: 'i' },
            { id: 'amb', name: 'Aire dentro de la caja', unit: '°C', val: amb },
          ],
        },
        hoja: [
          ...REG.map((q) => `${q.name}, cápsula ${q.caja}: ${q.eff ? `conmutado, rinde un ${q.eff * 100} %` : 'lineal'}, hasta ${es(q.imax)} A, 125 °C en el chip. Del chip al aire, ${q.ja} °C/W sin disipador${q.jc ? `; del chip a la chapa, ${q.jc} °C/W` : ', y no admite disipador'}.`),
          `Pasta entre la chapa y el disipador: ${es(PASTA)} °C/W.`,
        ],
        slots: [
          { id: 'mod', name: 'Modelo de regulador', unit: '', opts: REG.map((q, v) => ({ v, name: `${q.name} (${q.caja})` })), help: 'Lineal: calor = (entrada − salida) · corriente. Conmutado: calor = lo que entra − lo que sale' },
          { id: 'sa', name: 'Resistencia térmica del disipador', unit: '°C/W', opts: [{ v: 0, name: 'Sin disipador' }, { v: 21, name: 'De clip, 21 °C/W' }, { v: 10, name: 'De aletas, 10 °C/W' }, { v: 4, name: 'Grande, 4 °C/W' }], help: 'Se suman: chip a chapa + pasta + disipador' },
          { id: 'i', name: 'Corriente de carga', unit: 'A', of: { part: 'reg', read: 'i' }, tol: 0.03 },
          { id: 'p', name: 'Calor que suelta', unit: 'W', of: { part: 'reg', read: 'p' }, tol: 0.05 },
          { id: 't', name: 'Temperatura del chip', unit: '°C', of: { part: 'reg', read: 't' }, tol: 0.05, help: 'Aire + calor · resistencia térmica total' },
        ],
        goals: [{ k: 'v', part: 'bomba', min: 4.75, name: 'A las bombas les tienen que llegar 4,75 V o más' }, { k: 'safe' }],
        amb,
        pasos: (p) => {
          const q = REG[p.mod];
          return [p.sa && q.jc ? `Del chip al aire: ${q.jc} + ${es(PASTA)} + ${p.sa} = ${es(rth(p.mod, p.sa))} °C/W` : `Del chip al aire, ${p.sa ? 'porque esa cápsula no admite disipador' : 'sin disipador'}: ${q.ja} °C/W`];
        },
        key: { mod: 0, sa: [21, 10, 4].find((sa) => amb + 7 * i * rth(0, sa) < 125)! },
        wire,
        tip: 'Con el lineal, multiplica los 7 V que sobran por la corriente que has medido: eso es calor. Los grados que quedan hasta 125, divididos por ese calor, son la resistencia térmica que te puedes permitir. O elige uno que no tire lo que sobra.',
        fixes: 'Las bombas del cultivo vuelven a dar caudal',
      };
    },
  },
  adc: {
    id: 'adc', card: 'adc', lv: 2,
    make: (seed) => {
      const mv = vary(seed, [80, 100, 150]), metros = vary(seed + 1, [2, 2.5]), bits = 12, fondo = 3.3, paso = 5;
      const cuenta = (g: number) => {
        const salida = (mv / 1000) * g, pasos = fondo / 2 ** bits;
        return { fondo: salida, paso: (metros * 1000 * pasos) / Math.max(1e-9, salida) };
      };
      return {
        trial: 'adc', card: 'adc', title: 'El aljibe mide a saltos',
        text: `El nivel del aljibe va a saltos: la sonda del fondo da muy poca señal, y nada cuando está vacío. El aparato que la lee tiene ${bits} bits sobre ${String(fondo).replace('.', ',')} V.`,
        mide: { puntos: [dato('mv', 'Señal con el aljibe lleno', mv, 'mV'), dato('m', 'Altura del agua con el aljibe lleno', metros, 'm')] },
        pasos: (p) => { const q = cuenta(p.g); return [`Señal amplificada: ${mv} mV × ${p.g} = ${es(q.fondo)} V, y caben ${es(fondo)}`, `Un paso: ${es(fondo)} V / ${big(2 ** bits)} = ${es((fondo / 2 ** bits) * 1000)} mV`, `La señal ocupa ${big(q.fondo / (fondo / 2 ** bits))} pasos`, `Cada salto: ${big(metros * 1000)} mm / ${big(q.fondo / (fondo / 2 ** bits))} = ${es(q.paso)} mm`]; },
        ask: `Elige cuánto hay que amplificar la señal para que el nivel se lea con menos de ${paso} mm de salto, sin pasarse de los ${String(fondo).replace('.', ',')} V.`,
        slots: [
          { id: 'g', name: 'Amplificación', unit: '×', opts: opt([1, 10, 30, 100], (v) => `× ${v}`), help: `Un paso del conversor son ${String(tidy((fondo / 2 ** bits) * 1000)).replace('.', ',')} mV` },
          { id: 'paso', name: 'Cuánto mide un salto', unit: 'mm', of: { part: '', read: 'paso' }, tol: 0.06 },
        ],
        goals: [
          { k: 'paso', max: paso, unit: 'mm', name: 'Sigue midiendo a saltos demasiado gordos' },
          { k: 'fondo', max: fondo, unit: 'V', name: 'Con tanta amplificación se sale del margen y por arriba no mide nada' },
        ],
        key: { g: [1, 10, 30, 100].find((g) => cuenta(g).paso <= paso && cuenta(g).fondo <= fondo) ?? 30 },
        wire: () => [],
        calc: (p) => cuenta(p.g || 1),
        tip: `Mira cuántos pasos del conversor entran en la señal amplificada, y reparte entre ellos los ${String(metros).replace('.', ',')} metros.`,
      };
    },
  },
  calibracion: {
    id: 'calibracion', card: 'calibracion', lv: 2,
    make: (seed) => {
      const off = vary(seed, [-8, 0, 12]), pend = vary(seed + 1, [-58.5, -55, -47]), real = vary(seed + 3, [5.6, 6.1, 6.5]);
      const mv7 = off, mv4 = off + pend * (4 - 7), mvs = off + pend * (real - 7);
      const pendiente = (mv4 - mv7) / (4 - 7);
      const ph = 7 + (mvs - mv7) / pendiente;
      const sirve = Math.abs(pendiente) >= 50 ? 1 : 0;
      return {
        trial: 'calibracion', card: 'calibracion', title: 'La sonda de pH no se pone de acuerdo',
        text: `La sonda del depósito marca una cosa y las plantas dicen otra. Hay dos patrones para comprobarla, de pH 7 y de pH 4. Una sonda nueva da unos 59 mV por cada punto de pH; por debajo de 50 ya está para tirar.`,
        ask: 'Mide en los dos patrones y en el depósito. Di qué pH hay de verdad, y si la sonda vale o hay que cambiarla.',
        mide: { puntos: [dato('p7', 'En el patrón de pH 7', mv7, 'mV'), dato('p4', 'En el patrón de pH 4', mv4, 'mV'), dato('dep', 'En el depósito', mvs, 'mV')] },
        pasos: () => [`Pendiente: (${es(mv4)} − ${neg(mv7)}) mV / 3 puntos = ${es(-pendiente)} mV por punto`, `Del patrón de 7 al depósito: ${es(mvs)} − ${neg(mv7)} = ${es(mvs - mv7)} mV, que son ${es((mvs - mv7) / -pendiente)} puntos más ácido`, `pH = 7 − ${es((mvs - mv7) / -pendiente)} = ${es(ph)}`, `Con ${es(-pendiente)} mV por punto, la sonda ${sirve ? 'sirve: pasa de 50' : 'está gastada: no llega a 50'}`],
        slots: [
          { id: 'ph', name: 'pH del depósito', unit: 'pH', of: { part: '', read: 'ph' }, tol: 0.02, help: 'Saca primero cuántos mV se mueve por cada punto de pH, entre los dos patrones' },
          { id: 'vale', name: 'La sonda', unit: '', opts: [{ v: 1, name: 'Sirve, sigue midiendo' }, { v: 0, name: 'Está gastada: cambiarla' }] },
        ],
        goals: [{ k: 'bien', min: 1, unit: '', name: 'Con esa pendiente, esa no es la decisión' }],
        key: { vale: sirve },
        wire: () => [],
        calc: (p) => ({ ph, pendiente, bien: p.vale === sirve ? 1 : 0 }),
        tip: `Entre los dos patrones hay tres puntos de pH y ${String(tidy(mv4 - mv7)).replace('.', ',')} mV de diferencia. Esa es la pendiente de esta sonda, no la del catálogo.`,
      };
    },
  },
  // ---------------------------------------------------------------- La huerta
  agua: {
    id: 'agua', card: 'agua', lv: 0, breaks: ['farm'],
    make: (seed) => {
      const tipo = vary(seed, [0, 1, 2]), prof = vary(seed + 1, [20, 30, 40]), etc = vary(seed + 2, [3, 4, 5]);
      const suelos = [{ name: 'arenoso', cc: 12, pm: 5 }, { name: 'franco', cc: 28, pm: 12 }, { name: 'arcilloso', cc: 40, pm: 25 }];
      const su = suelos[tipo], util = ((su.cc - su.pm) / 100) * prof * 10, dias = (util * 0.5) / etc;
      return {
        trial: 'agua', card: 'agua', title: 'La huerta se seca entre riego y riego',
        text: `La huerta de arriba es de suelo ${su.name}. Unos días se riega de más y otros la planta amanece caída, porque nadie sabe cuánta agua guarda esa tierra.`,
        mide: { puntos: [dato('cc', 'Agua de la tierra regada y escurrida', su.cc, '%'), dato('pm', 'Agua cuando la planta ya no puede sacarla', su.pm, '%'), dato('prof', 'Hasta dónde llegan las raíces', prof, 'cm'), dato('etc', 'Lo que bebe el cultivo al día', etc, 'mm')] },
        pasos: () => [`Lo que puede sacar la planta: ${su.cc} − ${su.pm} = ${su.cc - su.pm} % de la tierra`, `En ${prof} cm, que son ${prof * 10} mm: ${su.cc - su.pm} % × ${prof * 10} = ${es(util)} mm, o sea ${es(util)} L/m²`, `Sin bajar de la mitad se gastan ${es(util / 2)} mm`, `A ${etc} mm al día: ${es(util / 2)} / ${etc} = ${es(dias)} días`],
        ask: 'Di cuánta agua útil guarda esa tierra, en litros por metro cuadrado, y cada cuántos días hay que regar si no se deja bajar de la mitad.',
        slots: [
          { id: 'util', name: 'Agua útil', unit: 'L/m²', of: { part: '', read: 'util' }, tol: 0.05, help: 'Un milímetro de agua es un litro por metro cuadrado. La diferencia entre los dos porcentajes, por la profundidad' },
          { id: 'dias', name: 'Cada cuántos días regar', unit: 'días', of: { part: '', read: 'dias' }, tol: 0.08 },
        ],
        goals: [],
        key: {},
        wire: () => [],
        calc: () => ({ util, dias }),
        tip: `De cada ${prof} cm de tierra, solo cuenta la diferencia entre ${su.cc} y ${su.pm}. Eso en milímetros, la mitad, y repartido entre los ${etc} mm que bebe al día.`,
        fixes: 'La huerta vuelve a aguantar entre riegos',
      };
    },
  },
  sed: {
    id: 'sed', card: 'sed', lv: 0, breaks: ['farm'],
    make: (seed) => {
      const et0 = vary(seed, [4.5, 5.5, 6.5]), m2 = vary(seed + 1, [80, 120, 200]), cultivo = vary(seed + 2, [0, 1, 2]);
      const cul = [{ name: 'lechuga', kc: 0.95 }, { name: 'tomate en plena carga', kc: 1.15 }, { name: 'maíz crecido', kc: 1.2 }][cultivo];
      const riego = [{ v: 90, name: 'Goteo (90 % aprovechado)' }, { v: 75, name: 'Aspersión (75 %)' }, { v: 55, name: 'A manta (55 %)' }];
      const necesita = et0 * cul.kc * m2, tope = Math.ceil(necesita / vary(seed + 3, [0.5, 0.7, 0.85]) / 10) * 10;
      // El más barato que cabe: de peor a mejor aprovechado.
      const justo = [...riego].reverse().find((q) => necesita / (q.v / 100) <= tope)?.v ?? 90;
      return {
        trial: 'sed', card: 'sed', title: 'No llega el agua a la huerta',
        text: `La huerta de ${cul.name} se está quedando seca aunque la bomba no para. Ese cultivo bebe ${String(cul.kc).replace('.', ',')} veces la referencia del valle. Regar a manta no cuesta nada, la aspersión cuesta algo y el goteo es lo más caro.`,
        mide: { puntos: [dato('et0', 'Referencia del valle, hoy', et0, 'mm'), dato('m2', 'Tierra plantada', m2, 'm²'), dato('tope', 'Lo que puede dar la bomba al día', tope, 'L')] },
        pasos: (p) => [`La planta bebe: ${es(et0)} mm × ${es(cul.kc)} = ${es(et0 * cul.kc)} mm`, `En ${m2} m²: ${es(et0 * cul.kc)} × ${m2} = ${es(necesita)} L al día`, `Con un ${p.riego} % aprovechado hay que sacar ${es(necesita)} / ${es(p.riego / 100)} = ${es(necesita / (p.riego / 100))} L, y la bomba da ${big(tope)}`],
        ask: 'Di cuántos litros al día pide la huerta y elige el riego más barato que quepa en lo que da la bomba.',
        slots: [
          { id: 'litros', name: 'Lo que pide la huerta', unit: 'L/día', of: { part: '', read: 'necesita' }, tol: 0.04, help: 'Un milímetro por metro cuadrado es un litro. Multiplica la referencia por el coeficiente y por los metros' },
          { id: 'riego', name: 'Cómo se riega', unit: '', opts: riego.map((q) => ({ v: q.v, name: q.name })) },
        ],
        goals: [{ k: 'gasto', max: tope, unit: 'L/día', name: 'Así hay que sacar más agua de la que da la bomba' }, { k: 'barato', min: 1, unit: '', name: 'Cabe, pero hay un riego más barato que también cabe' }],
        key: { riego: justo },
        wire: () => [],
        calc: (p) => ({ necesita, gasto: necesita / ((p.riego || 90) / 100), barato: p.riego > justo ? 0 : 1 }),
        tip: 'Lo que pide la planta es una cosa, y lo que hay que sacar del pozo es esa cantidad dividida por lo que aprovecha el sistema de riego.',
        fixes: 'La huerta vuelve a beber lo suyo',
      };
    },
  },
  abono: {
    id: 'abono', card: 'abono', lv: 0,
    make: (seed) => {
      const t = vary(seed, [1.5, 2, 3]), cultivo = vary(seed + 1, [0, 1]), cual = vary(seed + 2, [0, 1, 2]);
      const cul = [{ name: 'tomate', n: 2.5 }, { name: 'patata', n: 3.5 }][cultivo];
      const enmiendas = [{ v: 0, name: 'Compost (1,5 % N)', n: 1.5, libre: 35 }, { v: 1, name: 'Estiércol curado (0,6 % N)', n: 0.6, libre: 50 }, { v: 2, name: 'Gallinaza (3 % N)', n: 3, libre: 60 }];
      const en = enmiendas[cual], saca = t * cul.n, kg = saca / ((en.n / 100) * (en.libre / 100));
      return {
        trial: 'abono', card: 'abono', title: 'La huerta da menos cada año',
        text: `La parcela de ${cul.name} lleva años dando sin que nadie le devuelva nada. Cada tonelada de cosecha se lleva ${String(cul.n).replace('.', ',')} kg de nitrógeno. Lo único que hay para reponer es ${en.name[0].toLowerCase() + en.name.slice(1)}, del que el primer año se libera un ${en.libre} %.`,
        mide: { puntos: [dato('t', 'Cosecha de este año, en la báscula', t, 't')] },
        pasos: () => [`Se va con la cosecha: ${es(t)} t × ${es(cul.n)} kg = ${es(saca)} kg de nitrógeno`, `De cada kilo que echas sirven este año: 1000 g × ${es(en.n)} % × ${en.libre} % = ${es((en.n * en.libre) / 10)} g`, `Hay que echar: ${es(saca * 1000)} g / ${es((en.n * en.libre) / 10)} g = ${es(kg)} kg`],
        ask: 'Di cuántos kilos hay que echar para reponer lo que se lleva la cosecha.',
        slots: [{ id: 'kg', name: 'Lo que hay que echar', unit: 'kg', of: { part: '', read: 'kg' }, tol: 0.05, help: 'Primero, cuánto nitrógeno se va. Después, cuánto de lo que echas llega a estar disponible este año' }],
        goals: [],
        key: {},
        wire: () => [],
        calc: () => ({ kg, saca }),
        tip: `Se van ${String(tidy(saca)).replace('.', ',')} kg de nitrógeno. De cada kilo que eches, solo cuenta el ${en.n} % que es nitrógeno, y de eso, el ${en.libre} % que se suelta el primer año.`,
      };
    },
  },
  compost: {
    id: 'compost', card: 'compost', lv: 0,
    make: (seed) => {
      const verde = vary(seed, [200, 300, 450]), meta = vary(seed + 1, [25, 30]);
      // Materia seca: restos verdes con mucho nitrógeno, paja con mucho carbono.
      const V = { c: 40, n: 2.5 }, P = { c: 45, n: 0.5 };
      // (C_v·v + C_p·p) / (N_v·v + N_p·p) = meta  →  despejando los kilos de paja.
      const paja = (verde * (meta * V.n - V.c)) / (P.c - meta * P.n);
      return {
        trial: 'compost', card: 'compost', title: 'El montón apesta',
        text: `En el montón solo hay restos verdes, con un ${String(V.n).replace('.', ',')} % de nitrógeno y un ${V.c} % de carbono. Huele a amoníaco, que es el nitrógeno yéndose por el aire. La paja que hay al lado lleva un ${String(P.n).replace('.', ',')} % de nitrógeno y un ${P.c} % de carbono.`,
        mide: { puntos: [dato('verde', 'Lo que pesa el montón', verde, 'kg')] },
        pasos: () => [
          `Los verdes traen ${es((verde * V.c) / 100)} kg de carbono y ${es((verde * V.n) / 100)} de nitrógeno: ${es(V.c / V.n)} a 1`,
          `Para ${meta} a 1, ese nitrógeno pide ${es((verde * V.n) / 100)} × ${meta} = ${es((verde * V.n * meta) / 100)} kg de carbono: faltan ${es((verde * (V.n * meta - V.c)) / 100)}`,
          `Cada kilo de paja trae ${es(P.c / 100)} de carbono, pero ${es((P.n * meta) / 100)} se van en su propio nitrógeno: ayuda con ${es((P.c - P.n * meta) / 100)}`,
          `Paja: ${es((verde * (V.n * meta - V.c)) / 100)} / ${es((P.c - P.n * meta) / 100)} = ${es(paja)} kg`,
        ],
        ask: `Di cuánta paja hay que echarle para dejar el montón en ${meta} de carbono por cada uno de nitrógeno.`,
        slots: [{ id: 'kg', name: 'Paja que hay que echar', unit: 'kg', of: { part: '', read: 'paja' }, tol: 0.08, help: 'Cuenta los kilos de carbono y los de nitrógeno de cada montón, no los kilos de material' }],
        goals: [],
        key: {},
        wire: () => [],
        calc: () => ({ paja, carbono: (verde * V.c) / 100, nitro: (verde * V.n) / 100 }),
        tip: `Los ${verde} kg verdes traen ${String(tidy((verde * V.c) / 100)).replace('.', ',')} kg de carbono y ${String(tidy((verde * V.n) / 100)).replace('.', ',')} de nitrógeno. Cada kilo de paja suma ${String(P.c / 100).replace('.', ',')} de carbono y ${String(P.n / 100).replace('.', ',')} de nitrógeno: busca cuántos hacen falta para que la división dé ${meta}.`,
      };
    },
  },
  dli: {
    id: 'dli', card: 'dli', lv: 1,
    make: (seed) => {
      const fuera = vary(seed, [5, 6, 8]), quiere = vary(seed + 1, [14, 17]), ppfd = vary(seed + 2, [200, 250]), m2 = vary(seed + 3, [20, 30]);
      const falta = quiere - fuera, horas = (falta * 1e6) / (ppfd * 3600);
      // Un LED de huerta bueno da unos 2,5 µmol por julio.
      const watios = (ppfd * m2) / 2.5, kwh = (watios * horas) / 1000, sobra = vary(seed + 4, [10, 22, 45]);
      const opciones = [{ v: 0, name: 'Encender las luces' }, { v: 1, name: 'Plantar lo que sí sale con esa luz' }];
      return {
        trial: 'dli', card: 'dli', title: 'En diciembre la lechuga no crece',
        text: `La lechuga del invernadero se queda pálida y larga. Pide ${quiere} mol de luz por metro cuadrado y día. En el almacén hay luces que gastan un vatio por cada 2,5 µmol que sueltan cada segundo.`,
        mide: { puntos: [dato('dia', 'Luz que entra en un día, por m²', fuera, 'mol'), dato('ppfd', 'Lo que dan las luces, por m² y segundo', ppfd, 'µmol'), dato('m2', 'Superficie plantada', m2, 'm²'), dato('sobra', 'Lo que sobra en la ciudad al día', sobra, 'kWh')] },
        pasos: () => [`Faltan: ${quiere} − ${fuera} = ${falta} mol`, `En una hora las luces dan ${ppfd} µmol × 3600 s = ${es((ppfd * 3600) / 1e6)} mol`, `Horas: ${falta} / ${es((ppfd * 3600) / 1e6)} = ${es(horas)} h`, `Potencia: ${ppfd} × ${m2} m² / 2,5 = ${big(watios)} W`, `Gasto: ${big(watios)} W × ${es(horas)} h = ${es(kwh)} kWh, y sobran ${sobra}: ${kwh > sobra ? 'no llega' : 'llega'}`],
        ask: 'Di cuántas horas tendrían que estar encendidas y cuánta electricidad se iría en eso, y decide qué se hace.',
        slots: [
          { id: 'horas', name: 'Horas de luces al día', unit: 'h', of: { part: '', read: 'horas' }, tol: 0.06, help: 'DLI = µmol · segundos / un millón. Mira cuántos mol faltan y cuántos segundos hacen falta para juntarlos' },
          { id: 'kwh', name: 'Lo que gastarían al día', unit: 'kWh', of: { part: '', read: 'kwh' }, tol: 0.06 },
          { id: 'que', name: 'Qué se hace', unit: '', opts: opciones },
        ],
        goals: [{ k: 'bien', min: 1, unit: '', name: 'Con lo que gastarían, esa no es la decisión' }],
        key: { que: kwh > sobra ? 1 : 0 },
        wire: () => [],
        calc: (p) => ({ horas, kwh, bien: p.que === (kwh > sobra ? 1 : 0) ? 1 : 0 }),
        tip: `Faltan ${falta} mol al día. Cada segundo de luces aporta ${ppfd} µmol, que son ${ppfd} millonésimas de mol.`,
      };
    },
  },
  ec: {
    id: 'ec', card: 'ec', lv: 1, breaks: ['farm'],
    make: (seed) => {
      const pozo = vary(seed, [0.4, 0.8, 1.2]), quiere = vary(seed + 1, [1.6, 2.4]), litros = vary(seed + 2, [500, 1000]);
      const sube = Math.max(0, quiere - pozo), gramos = sube * 640 * (litros / 1000);
      return {
        trial: 'ec', card: 'ec', title: 'La solución del semillero está floja',
        text: `Las hojas del semillero salen pequeñas y claras. El depósito se ha llenado con agua del pozo, y esta hoja quiere una conductividad de ${String(quiere).replace('.', ',')} dS/m. Un dS/m son unos 640 mg de sales por litro.`,
        mide: { puntos: [dato('pozo', 'Conductividad del agua', pozo, 'dS/m'), dato('litros', 'Agua del depósito', litros, 'L')] },
        pasos: () => [`Hay que subir: ${es(quiere)} − ${es(pozo)} = ${es(sube)} dS/m`, `En sales: ${es(sube)} × 640 = ${es(sube * 640)} mg por litro`, `En todo el depósito: ${es(sube * 640)} mg × ${big(litros)} L / 1000 = ${es(gramos)} g`],
        ask: 'Di cuántos gramos de sales hay que echar al depósito.',
        slots: [{ id: 'g', name: 'Sales que hay que echar', unit: 'g', of: { part: '', read: 'gramos' }, tol: 0.05, help: 'Primero cuánto hay que subir la conductividad, y de ahí a miligramos por litro' }],
        goals: [],
        key: {},
        wire: () => [],
        calc: () => ({ gramos, sube }),
        tip: `Hay que subir ${String(tidy(sube)).replace('.', ',')} dS/m. Eso son ${String(tidy(sube * 640)).replace('.', ',')} mg en cada litro, y hay ${big(litros)}.`,
        fixes: 'El semillero vuelve a comer',
      };
    },
  },
  alcalinidad: {
    id: 'alcalinidad', card: 'alcalinidad', lv: 1,
    make: (seed) => {
      const alc = vary(seed, [120, 180, 240]), litros = vary(seed + 1, [500, 1000]), parte = vary(seed + 2, [70, 80]);
      // Alcalinidad en mg/L de carbonato cálcico: cada 50 mg son un miliequivalente.
      const meq = (alc / 50) * litros * (parte / 100);
      // Ácido fosfórico del 75 %, que pesa 1,58 kg el litro: cada litro da unos 12,1 equivalentes en este tramo de pH.
      const ml = (meq / 12100) * 1000;
      return {
        trial: 'alcalinidad', card: 'alcalinidad', title: 'Al agua del pozo no hay quien le baje el pH',
        text: `El depósito se llenó del pozo y marca pH 7,8. Echas un chorro de ácido, baja un rato y al día siguiente vuelve a estar arriba. Cada 50 mg de alcalinidad son un miliequivalente, y el ácido fosfórico del 75 % da unos 12.100 miliequivalentes por litro.`,
        mide: { puntos: [dato('alc', 'Alcalinidad del agua', alc, 'mg/L'), dato('litros', 'Agua del depósito', litros, 'L')] },
        pasos: () => [`Alcalinidad: ${alc} / 50 = ${es(alc / 50)} miliequivalentes por litro`, `En el depósito: ${es(alc / 50)} × ${big(litros)} L = ${es((alc / 50) * litros)}, y el ${parte} % son ${es(meq)}`, `Ácido: ${es(meq)} / 12,1 por mililitro = ${es(ml)} mL`, 'Se echa poco a poco el ácido sobre el agua, nunca al revés, con guantes y gafas'],
        ask: `Di cuántos mililitros de ácido hacen falta para neutralizar el ${parte} % de esa alcalinidad.`,
        slots: [{ id: 'ml', name: 'Ácido', unit: 'mL', of: { part: '', read: 'ml' }, tol: 0.05, help: 'Pasa la alcalinidad a miliequivalentes por litro, multiplica por los litros y por la parte que quieres quitar' }],
        goals: [],
        key: {},
        wire: () => [],
        calc: () => ({ ml, meq }),
        tip: `${alc} mg/L son ${String(tidy(alc / 50)).replace('.', ',')} miliequivalentes en cada litro. Lo que se come el ácido es eso, no el pH.`,
      };
    },
  },
  clorosis: {
    id: 'clorosis', card: 'clorosis', lv: 1, breaks: ['farm'],
    make: (seed) => {
      // En una de cada cuatro huertas el hierro falta de verdad: las hojas se ven igual, y solo el análisis lo distingue.
      const [ph, hierro] = vary(seed, [[7.4, 25], [7.8, 18], [8.1, 25], [6.4, 4]]);
      // Lo que queda disponible cae a plomo con el pH: a 6,5 casi todo, a 8 casi nada.
      const libre = Math.max(0.5, 100 * Math.exp(-2.3 * Math.max(0, ph - 6.3)));
      const dispo = (hierro * libre) / 100, pide = 4.5, causa = hierro < pide ? 0 : 1;
      const causas = [{ v: 0, name: 'Falta hierro en el suelo' }, { v: 1, name: 'El pH lo tiene bloqueado' }, { v: 2, name: 'Falta nitrógeno' }, { v: 3, name: 'Le sobra agua' }];
      return {
        trial: 'clorosis', card: 'clorosis', title: 'Las hojas nuevas salen amarillas',
        text: `Las hojas nuevas de la huerta de abajo salen amarillas con los nervios verdes; las viejas están bien. El cultivo necesita ${String(pide).replace('.', ',')} mg/kg de hierro que pueda coger.`,
        mide: { puntos: [dato('fe', 'Hierro que hay en el suelo', hierro, 'mg/kg'), dato('ph', 'pH del suelo', ph, ''), dato('libre', 'Parte del hierro libre a ese pH', libre, '%')] },
        pasos: () => [`Puede coger: ${hierro} mg/kg × ${es(libre)} % = ${es(dispo)} mg/kg, y necesita ${es(pide)}`, causa ? `Hierro hay de sobra: con todo libre serían ${hierro}. Es el pH el que lo encierra` : `Aunque estuviera todo libre serían ${hierro}, y no llega: falta hierro de verdad`],
        ask: 'Di cuánto hierro puede coger de verdad la planta y de qué viene esto.',
        slots: [
          { id: 'd', name: 'Hierro que puede coger', unit: 'mg/kg', of: { part: '', read: 'dispo' }, tol: 0.06, help: 'De lo que hay, solo cuenta la parte que el pH deja libre' },
          { id: 'causa', name: 'De qué viene', unit: '', opts: causas },
        ],
        goals: [{ k: 'bien', min: 1, unit: '', name: 'Con esos números, esa no es la razón' }],
        key: { causa },
        wire: () => [],
        calc: (p) => ({ dispo, libre, bien: p.causa === causa ? 1 : 0 }),
        tip: 'Que las hojas amarillas sean las nuevas y no las viejas ya dice cuál es el elemento: el hierro no se mueve dentro de la planta, y el nitrógeno sí. Luego mira si con todo el hierro del suelo libre habría bastante.',
        fixes: 'La huerta vuelve a sacar hojas verdes',
      };
    },
  },
  mppt: {
    id: 'mppt', card: 'mppt', lv: 3, breaks: ['solar'],
    make: (seed) => {
      const n = vary(seed, [3, 4, 6]), bat = vary(seed + 1, [13.8, 27.6]), voc = bat > 20 ? 45 : 22.5, isc = 5.9, horas = 4.5;
      const top = topOf(voc, isc), directa = bat * curve(voc, isc, bat), eff = 0.96;
      return {
        trial: 'mppt', card: 'mppt', title: 'Pega el sol y las baterías no se llenan',
        text: `Hay ${n} placas al sol. La hoja de cada placa dice: ${String(voc).replace('.', ',')} V en vacío, ${String(isc).replace('.', ',')} A en corto, y su máxima potencia a ${String(tidy(top.v)).replace('.', ',')} V con ${String(tidy(top.i)).replace('.', ',')} A. El regulador que hay puesto las engancha directas a la batería.`,
        mide: { puntos: [dato('v', 'Tensión del banco', bat, 'V'), dato('i', 'Corriente que da cada placa ahora', curve(voc, isc, bat), 'A')] },
        pasos: () => [`Ahora, a la tensión del banco: ${es(bat)} V × ${es(curve(voc, isc, bat))} A = ${es(directa)} W cada una, y las ${n}, ${es(directa * n)} W`, `En su punto: ${es(top.v)} V × ${es(top.i)} A = ${es(top.w)} W cada una`, `Las ${n}, quitando el 4 % del convertidor: ${es(top.w * eff * n)} W`],
        ask: 'Di cuántos vatios está sacando ahora el conjunto, elige qué regulador poner, y di cuántos sacaría con él.',
        slots: [
          { id: 'ahora', name: 'Lo que sacan ahora, enganchadas directas', unit: 'W', of: { part: '', read: 'directa' }, tol: 0.05, help: 'A la batería no le importa el punto del panel: le impone su tensión, y el panel da la corriente que le toque ahí' },
          { id: 'tipo', name: 'Qué regulador pones', unit: '', opts: [{ v: 0, name: 'El de ahora, más barato' }, { v: 1, name: 'Uno que siga el punto (MPPT)' }] },
          { id: 'luego', name: 'Lo que sacarían con él', unit: 'W', of: { part: '', read: 'siguiendo' }, tol: 0.05 },
        ],
        goals: [{ k: 'bien', min: 1, unit: '', name: 'Con esa diferencia, ese no es el regulador' }],
        key: { tipo: 1 },
        wire: () => [],
        calc: (p) => ({ directa: directa * n, siguiendo: top.w * eff * n, dia: (top.w * eff - directa) * n * horas, bien: p.tipo === 1 ? 1 : 0 }),
        tip: `Enganchadas directas trabajan a ${String(bat).replace('.', ',')} V, no a su punto: multiplica esa tensión por la corriente que dan ahí, que es casi la de corto. Siguiendo el punto, multiplica los dos números de su hoja y quítale un 4 % del convertidor.`,
        fixes: 'Las placas vuelven a dar lo suyo',
      };
    },
  },
  bms: {
    id: 'bms', card: 'bms', lv: 3, breaks: ['battery'],
    make: (seed) => {
      const desde = vary(seed, [40, 55, 70]), amp = vary(seed + 1, [10, 12, 18]), horas = vary(seed + 2, [3, 4, 5]), gasto = vary(seed + 3, [20, 35, 50]);
      const alta = vary(seed + 5, [3.44, 3.62, 3.64]), otras = [3.38, 3.41, 3.39];
      const ah = desde + amp * horas - gasto, pack = alta + otras.reduce((a, b) => a + b, 0), parar = alta >= 3.6 ? 1 : 0;
      return {
        trial: 'bms', card: 'bms', title: 'La celda que se adelanta',
        text: `El banco es de cuatro celdas en serie y 100 Ah, y esta mañana tenía ${desde} Ah dentro. Hoy ha entrado ${amp} A durante ${horas} horas y la casa ha sacado ${gasto} Ah. La tensión del conjunto parece de libro.`,
        mide: { puntos: [dato('pack', 'El conjunto', pack, 'V'), ...[otras[0], otras[1], alta, otras[2]].map((v, k) => dato(`c${k}`, `Celda ${k + 1}`, v, 'V'))] },
        pasos: () => [`Carga: ${desde} + ${amp} A × ${horas} h − ${gasto} = ${ah} Ah`, `La celda más alta está a ${es(alta)} V: le quedan ${es((3.65 - alta) * 1000)} mV hasta 3,65`, parar ? 'Con menos de 50 mV de margen se para y se equilibra' : 'Con ese margen se puede seguir cargando'],
        ask: 'Di cuánta carga queda dentro y decide qué se hace con el cargador. Una celda de estas no puede pasar de 3,65 V.',
        slots: [
          { id: 'ah', name: 'Carga que queda', unit: 'Ah', of: { part: '', read: 'ah' }, tol: 0.03, help: 'Lo que entró menos lo que salió, desde lo que había' },
          { id: 'que', name: 'Con el cargador', unit: '', opts: [{ v: 0, name: 'Seguir cargando: el conjunto va bien' }, { v: 1, name: 'Parar y equilibrar celdas' }] },
        ],
        goals: [{ k: 'bien', min: 1, unit: '', name: 'Mira la celda más alta otra vez, no la suma' }],
        key: { que: parar },
        wire: () => [],
        calc: (p) => ({ ah, alta, bien: p.que === parar ? 1 : 0 }),
        tip: `La tensión del conjunto es una media y esconde a la que se adelanta. Con ${String(alta).replace('.', ',')} V en una celda, mira cuánto le queda para los 3,65.`,
        fixes: 'El banco deja de maltratar su celda floja',
      };
    },
  },
  pid: {
    id: 'pid', card: 'pid', lv: 2,
    make: (seed) => {
      const out = vary(seed, [4, 6, 8]), set = vary(seed + 1, [20, 22, 24]), w = vary(seed + 3, [1500, 2000]);
      const heat = warm(50000, 50, w, out);
      // Lo que tardaría con la estufa a tope todo el rato: más rápido que eso no hay mando que lo haga, así que el plazo sale de ahí.
      let floor = 0; for (let y = out; y < set - 0.5 && floor < 20000; floor++) y += heat(y, 1);
      const mark = { settle: Math.round(Math.max(1200, floor * 1.45)), over: 0.6, err: 0.2, swing: 0.8 };
      const loop = (g: Gains): Loop => ({ set, band: 0.5, dt: 1, secs: Math.round(mark.settle * 2.2), min: 0, max: 1, lag: 30, start: out, rate: heat });
      const fits = (g: Gains) => { const r = control(loop(g), g); return r.settle <= mark.settle && r.over <= mark.over && r.err <= mark.err && r.swing <= mark.swing; };
      const good = GAINS.map(([kp, ki]) => ({ kp, ki, kd: 0 })).find(fits) ?? { kp: 0.5, ki: 0.002, kd: 0 };
      return {
        trial: 'pid', card: 'pid', title: 'Las plántulas se hielan de noche',
        text: `La noche viene fría, y el semillero del vivero tiene que estar a ${set} grados. La estufa da ${w} W como mucho, el recinto pierde 50 W por cada grado de diferencia y el sensor tarda medio minuto en enterarse de lo que pasa.`,
        mide: { puntos: [dato('out', 'Temperatura fuera, y dentro al empezar', out, '°C')] },
        pasos: (p) => {
          const e = set - out, hace = (50 * e) / w;
          return [`Al empezar faltan ${set} − ${out} = ${e} °C: Kp pide ${es(p.kp)} × ${e} = ${es(p.kp * e)}, y la estufa da como mucho 1`, `Mantener ${set} grados cuesta 50 W × ${e} = ${50 * e} W: la estufa al ${es(100 * hace)} %`, p.ki > 0 ? 'Kp solo no puede sostener eso sin que falte algo: lo pone Ki, sumando poco a poco' : p.kp > 0 ? `Sin Ki, para sostenerlo tienen que faltar ${es(hace)} / ${es(p.kp)} = ${es(hace / p.kp)} °C para siempre` : 'Con Kp y Ki a cero, la estufa ni se enciende'];
        },
        ask: `Ajusta el mando. Tiene que llegar a ${set} ± 0,5 en menos de ${Math.round(mark.settle / 60)} minutos, sin pasarse más de ${String(mark.over).replace('.', ',')} grados y sin acabar bailando.`,
        slots: [
          { id: 'kp', name: 'Kp, cuánto responde a lo que falta', unit: '', free: true, help: 'Con el mando de 0 a 1: con Kp = 1, un grado de menos enciende la estufa al tope' },
          { id: 'ki', name: 'Ki, cuánto insiste mientras falte', unit: '', free: true, help: 'Lo que corrige el error que Kp solo no quita. Va multiplicado por los segundos que lleve faltando' },
          { id: 'kd', name: 'Kd, cuánto frena al acercarse', unit: '', free: true, help: 'Empieza por cero: con un sensor lento, frenar de más marea el mando' },
        ],
        goals: [
          { k: 'settle', max: mark.settle, unit: 's', name: 'Tarda demasiado en ponerse a temperatura' },
          { k: 'over', max: mark.over, unit: '°C', name: 'Se pasa de largo' },
          { k: 'err', max: mark.err, unit: '°C', name: 'Se queda corto para siempre' },
          { k: 'swing', max: mark.swing, unit: '°C', name: 'Acaba subiendo y bajando sin parar' },
        ],
        key: good,
        wire: () => [],
        ctrl: { loop: (p) => loop({ kp: p.kp, ki: p.ki, kd: p.kd }), gains: (p) => ({ kp: p.kp, ki: p.ki, kd: p.kd }), unit: '°C' },
        tip: 'Prueba primero solo con Kp y mira qué pasa: con poco se queda por debajo para siempre, y con mucho se pasa y baila. Ese error que no se va es lo que quita Ki, y basta con un número pequeñísimo, de milésimas.',
      };
    },
  },
  retardo: {
    id: 'retardo', card: 'retardo', lv: 2,
    make: (seed) => {
      const from = vary(seed, [7.2, 7.4, 7.6]), set = vary(seed + 2, [5.8, 6]), lag = vary(seed + 5, [60, 90, 120]);
      const loop = (): Loop => ({ set, band: 0.1, dt: 2, secs: 5400, min: 0, max: 1, lag, start: from, reverse: true, rate: dose(1000, 2.2, 0.00005) });
      const mark = { settle: 2100, over: 0.15, err: 0.05, swing: 0.1 };
      const fits = (g: Gains) => { const r = control(loop(), g); return r.settle <= mark.settle && r.over <= mark.over && r.err <= mark.err && r.swing <= mark.swing; };
      const good = GAINS.map(([kp, ki]) => ({ kp, ki, kd: 0 })).find(fits) ?? { kp: 3, ki: 0.01, kd: 0 };
      return {
        trial: 'retardo', card: 'retardo', title: 'El pH del depósito se pasa de largo',
        text: `Mil litros de solución demasiado alcalina, y la huerta la quiere a pH ${String(set).replace('.', ',')}. La bomba de corrector tarda en notarse en el sensor, y bajado no hay quien lo suba: solo sube solo, muy despacio.`,
        mide: { puntos: [dato('ph', 'pH del depósito', from, ''), dato('lag', 'Lo que tarda el sensor en enterarse', lag, 's')] },
        pasos: (p) => {
          const e = from - set, ciego = Math.abs(dose(1000, 2.2, 0.00005)(set, 1)) * lag;
          return [`Al empezar sobran ${es(from)} − ${es(set)} = ${es(e)}: Kp abre la bomba ${es(p.kp)} × ${es(e)} = ${es(p.kp * e)}, y del todo es 1`, `Con la bomba a tope, en los ${lag} s que el sensor no ve bajan otros ${es(ciego)} puntos de pH`, `Por eso hay que ir cerrando antes: con Kp = ${es(p.kp)}, empieza a cerrar cuando sobran ${p.kp > 0 ? es(1 / p.kp) : 'cero'} puntos`];
        },
        ask: `Ajusta el mando para llegar a ${String(set).replace('.', ',')} ± 0,1 sin pasarte más de ${String(mark.over).replace('.', ',')}.`,
        slots: [
          { id: 'kp', name: 'Kp, cuánto responde a lo que sobra', unit: '', free: true, help: 'Con Kp = 1, un punto de pH de más abre la bomba del todo' },
          { id: 'ki', name: 'Ki, cuánto insiste mientras sobre', unit: '', free: true, help: 'Cuidado: lo que eche de más mientras el sensor no se entera, ya no se recoge' },
          { id: 'kd', name: 'Kd, cuánto frena al acercarse', unit: '', free: true, help: 'Empieza por cero' },
        ],
        goals: [
          { k: 'over', max: mark.over, unit: 'pH', name: 'Se ha pasado de ácido, y eso no tiene vuelta' },
          { k: 'settle', max: mark.settle, unit: 's', name: 'Tarda demasiado en dejarlo donde va' },
          { k: 'err', max: mark.err, unit: 'pH', name: 'No llega a dejarlo donde va' },
          { k: 'swing', max: mark.swing, unit: 'pH', name: 'No se queda quieto' },
        ],
        key: good,
        wire: () => [],
        ctrl: { loop: () => loop(), gains: (p) => ({ kp: p.kp, ki: p.ki, kd: p.kd }), unit: 'pH' },
        tip: `Lo que eches durante esos ${lag} segundos no lo vas a ver hasta después, y para entonces ya está en el depósito. Con la integral, poquísimo: lo que no se nota aún, se sigue echando.`,
      };
    },
  },
};
export const TRIALS = Object.keys(TRIAL);

/** Qué campo trata un reto. */
export const fieldOf = (t: string) => CARD[TRIAL[t].card].field;
/** Un reto del nivel que toca en cada campo, que no sea de los últimos vistos. */
export function pickTrial(seed: number, lv: (f: Field) => number, recent: string[]): string {
  const can = (t: string) => TRIAL[t].lv <= lv(fieldOf(t));
  const l = TRIALS.filter((t) => can(t) && !recent.includes(t));
  const q = l.length ? l : TRIALS.filter(can);
  return q.length ? q[Math.floor(Math.abs(Math.sin(seed * 78.233) * 43758.5453) % q.length)] : TRIALS[0];
}
/** Lo que marca el aparato en una pieza: la corriente, la tensión, la potencia, la temperatura de la unión o los picos de una simulación. */
export function measure(run: ReturnType<typeof solve>, part: string, read: string, h = 0): number {
  const f = run.flow[part];
  if (!f) return 0;
  const v = read === 'i' ? Math.abs(f.i) : read === 'v' ? Math.abs(f.v) : read === 'p' ? Math.abs(f.p) : read === 'vp' ? f.vp ?? 0 : read === 'ip' ? f.ip ?? 0 : f.t ?? 0;
  return h ? v * h : v;
}
/** Lo que sale de un lazo de control. */
export const measureCtrl = (c: Control, read: string): number => (read === 'settle' ? c.settle : read === 'over' ? c.over : read === 'err' ? c.err : read === 'swing' ? c.swing : 0);
/** Lo que mide el solucionador para una predicción. */
export const reading = (run: ReturnType<typeof solve>, s: Slot) => measure(run, s.of!.part, s.of!.read, s.of!.h ?? 0);
export { next };
