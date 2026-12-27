/**
 * El cuaderno: qué se aprende y con qué problema se aprende. Aquí no hay pantalla ni estado de partida, solo el temario.
 * Una ficha (`CARD`) es un concepto con su ley y su fórmula. Un reto (`TRIAL`) es un problema de la ciudad que obliga a usarla.
 * Para añadir un concepto: una entrada en `CARD` y un reto en `TRIAL`. La prueba `test/book.test.ts` comprueba que la solución del reto funciona de verdad.
 */
import { cable, solve, type Part } from './circuit.ts';
import { next } from './rng.ts';

export type Field = 'luz';
export const FIELD: Record<Field, { name: string; text: string }> = { luz: { name: 'Electricidad', text: 'Lo que mueve el agua, la luz y las máquinas' } };

/** Un concepto: lo que dice la ley, cómo se escribe y por qué importa aquí. `needs` son los conceptos que hay que saber antes. */
export interface Card {
  id: string;
  field: Field;
  name: string;
  lv: 0 | 1;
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
  diodo: { id: 'diodo', field: 'luz', name: 'Diodo', lv: 1, needs: ['ohm'], law: 'Deja pasar en un sentido, y en ese sentido se come unos 0,7 voltios; en el otro, no pasa nada', math: 'V = 0,7 V al conducir', why: 'Sin un diodo de bloqueo, de noche la batería se descarga hacia el panel' },
  led: { id: 'led', field: 'luz', name: 'LED con su resistencia', lv: 1, needs: ['divisor', 'potencia'], law: 'Un LED no se enchufa solo: la resistencia en serie es la que fija su corriente', math: 'R = (V − Vf) / I', why: 'Es el primer circuito que se diseña entero, y el primero que se quema si te lo saltas' },
  mosfet: { id: 'mosfet', field: 'luz', name: 'MOSFET como interruptor', lv: 1, needs: ['potencia'], law: 'Al conducir se comporta como una resistencia pequeña, y lo que disipa crece con el cuadrado de la corriente', math: 'P = I² · Rds(on)', why: 'Es lo que enciende una bomba desde un aparato que no puede con ella' },
  termica: { id: 'termica', field: 'luz', name: 'Calor', lv: 1, needs: ['mosfet'], law: 'Cada vatio disipado sube la temperatura de la unión según la resistencia térmica hasta el aire', math: 'Tj = Ta + P · Rth', why: 'Aquí se ve por qué una pieza que aguanta cuarenta amperios se quema con diez' },
  regulador: { id: 'regulador', field: 'luz', name: 'Bajar la tensión', lv: 1, needs: ['potencia', 'energia'], law: 'Un regulador lineal tira en calor toda la tensión que sobra; uno conmutado la convierte y pierde poco', math: 'P perdida = (Vin − Vout) · I', why: 'La misma tarea, con el mismo aparato, puede gastar cinco veces más según cómo bajes la tensión' },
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
  /** Predecir una medida: se compara con lo que sale de resolver el circuito. */
  of?: { part: string; read: 'i' | 'v' | 'p' | 't'; h?: number };
  /** Cuánto se admite de error al predecir, en tanto por uno. */
  tol?: number;
}
/** Lo que tiene que cumplir el montaje para darlo por bueno. */
export type Goal =
  | { k: 'i' | 'v' | 'p'; part: string; min?: number; max?: number; name: string }
  | { k: 'e'; part: string; h: number; max?: number; room?: { slot: string; k: number }; name: string }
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
  /** La respuesta buena, para generar las opciones y para que las pruebas comprueben el reto. */
  key: Record<string, number>;
  tip: string;
  /** Lo que se arregla en la ciudad al resolverlo, si el reto salió de una avería. */
  fixes?: string;
}
export interface Trial {
  id: string;
  card: string;
  lv: 0 | 1;
  /** Qué avería de la ciudad lo levanta, si alguna. */
  breaks?: string[];
  make: (seed: number) => Case;
}

const dec = (n: number, d = 2) => Math.round(n * 10 ** d) / 10 ** d;
/** Tres cifras, que es lo que se lee de un aparato. */
export const tidy = (n: number) => (n === 0 ? 0 : dec(n, Math.max(0, 3 - Math.ceil(Math.log10(Math.abs(n))))));
/** Un número distinto en cada partida, de una lista. */
const vary = <T>(seed: number, l: T[]): T => l[Math.floor(Math.abs(Math.sin(seed * 12.9898) * 43758.5453) % l.length)];
const opt = (l: number[], unit: (v: number) => string) => l.map((v) => ({ v, name: unit(v) }));
const ohms = (v: number) => (v >= 1000 ? `${dec(v / 1000, 1)} kΩ` : `${v} Ω`);
const amps = (v: number) => (v < 1 ? `${Math.round(v * 1000)} mA` : `${dec(v, 1)} A`);
const mm2 = (v: number) => `${v} mm²`;
/** Las secciones de cable que hay en el almacén, en milímetros cuadrados. */
export const SECTION = [1.5, 2.5, 4, 6, 10, 16, 25];

export const TRIAL: Record<string, Trial> = {
  // ---------------------------------------------------------------- Nivel 0
  ohm: {
    id: 'ohm', card: 'ohm', lv: 0,
    make: (seed) => {
      const r = vary(seed, [6, 8, 12, 15, 20]), v = vary(seed + 1, [12, 24]);
      return {
        trial: 'ohm', card: 'ohm', title: 'El calentador del vivero',
        text: `En el vivero hay un calentador de semillas: una resistencia de ${r} Ω enchufada a la línea de ${v} V.`,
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
        text: `La misma línea de ${v} V con una resistencia de ${r} Ω. La caja de la máquina dice que no aguanta más de 30 W seguidos.`,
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
        text: `De la casa común salen dos tramos de línea, uno detrás del otro: el primero resiste ${a} Ω y el segundo ${b} Ω. La fuente da 24 V.`,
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
        text: `En el comedor común hay ${n} lámparas de ${w} W, todas colgadas de la misma línea de 12 V.`,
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
        text: `El flotador del aljibe manda su señal por una línea de 12 V, pero el aparato que la lee se quema por encima de ${max} V. Ya hay puesta una resistencia de ${ohms(top)} arriba.`,
        ask: 'Elige la resistencia de abajo para que al aparato no le lleguen más de 3,3 V, y di qué tensión le llegará.',
        slots: [
          { id: 'r', name: 'Resistencia de abajo', unit: 'Ω', opts: opt([1000, 2200, 3300, 4700, 10000], ohms), help: 'V₂ = 12 · R₂ / (R₁ + R₂)' },
          { id: 'v', name: 'Tensión que le llegará', unit: 'V', of: { part: 'baja', read: 'v' }, tol: 0.08 },
        ],
        goals: [{ k: 'v', part: 'baja', max, name: `La señal no puede pasar de ${max} V` }, { k: 'safe' }],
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
        { id: 'linea', kind: 'wire', a: 1, b: 2, r: cable(m, s), imax: s * 8 },
        { id: 'bomba', kind: 'load', a: 2, b: 0, vn: 12.6, w },
      ];
      return {
        trial: 'cable', card: 'cable', title: 'La bomba del río se queda corta',
        text: `La bomba está a ${m} metros de las baterías y pide ${w} W a 12 V. Con el cable que hay puesto le llegan menos de 11 voltios y no arranca bien.`,
        ask: 'Elige la sección del cable para que a la bomba le lleguen al menos 11,4 V, sin gastar cobre de más.',
        slots: [
          { id: 's', name: 'Sección del cable', unit: 'mm²', opts: opt(SECTION, mm2), help: 'R = 0,0175 · 2L / S, y esa resistencia está en serie con la bomba' },
          { id: 'v', name: 'Tensión que le llegará', unit: 'V', of: { part: 'bomba', read: 'v' }, tol: 0.03 },
        ],
        goals: [{ k: 'v', part: 'bomba', min: 11.4, name: 'A la bomba le tienen que llegar 11,4 V o más' }, { k: 'safe' }],
        key: { s: SECTION.find((s) => solve(line(s)).flow.bomba.v >= 11.4) ?? 25 },
        wire: (p) => line(p.s || 1.5),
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
      return {
        trial: 'fusible', card: 'fusible', title: 'Otra vez a oscuras el taller',
        text: `La línea del taller lleva ${w} W a 12 V por un cable de ${s} mm², que aguanta ${s * 8} A. El fusible que hay salta cada tarde.`,
        ask: 'Elige el fusible: tiene que aguantar lo que pasa de normal y fundirse antes que el cable.',
        slots: [{ id: 'f', name: 'Fusible', unit: 'A', opts: opt([5, 10, 16, 20, 25, 40, 63], amps), help: `De normal pasan ${dec(i, 1)} A y el cable aguanta ${s * 8} A` }],
        goals: [{ k: 'safe' }],
        key: { f: [10, 16, 20, 25, 40].find((f) => f > i * 1.25 && f < s * 8)! },
        wire: (p) => [
          { id: 'bat', kind: 'battery', a: 1, b: 0, v: 12.6, r: 0.02 },
          { id: 'f', kind: 'fuse', a: 1, b: 2, imax: p.f || 0.1 },
          { id: 'linea', kind: 'wire', a: 2, b: 3, r: cable(10, s), imax: s * 8 },
          { id: 'taller', kind: 'load', a: 3, b: 0, vn: 12, w },
        ],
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
        text: `El consultorio deja encendidos ${w} W durante las ${h} horas de noche, y las baterías guardan 600 Wh de los que se pueden usar 480.`,
        ask: 'Di cuántos vatios hora se van a gastar esta noche.',
        slots: [{ id: 'e', name: 'Energía de la noche', unit: 'Wh', of: { part: 'luces', read: 'p', h }, tol: 0.06, help: 'E = P · t' }],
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
        text: `De noche la casa común gasta ${w} W durante ${h} horas. Las baterías son de 12,8 V y solo se descargan hasta el ${dod * 100} % para que duren años.`,
        ask: 'Elige los amperios hora del banco que aguanten la noche entera.',
        slots: [
          { id: 'ah', name: 'Capacidad del banco', unit: 'Ah', opts: opt([20, 50, 100, 150, 200, 300], (v) => `${v} Ah`), help: `Lo que guarda es 12,8 · Ah, y de eso solo se usa el ${dod * 100} %` },
          { id: 'e', name: 'Energía que hace falta', unit: 'Wh', of: { part: 'casa', read: 'p', h }, tol: 0.06 },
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
        text: `El barrio nuevo gasta ${String(kwh).replace('.', ',')} kWh al día. Aquí el invierno deja unas ${String(hsp).replace('.', ',')} horas de sol pleno, y cada placa es de 100 Wp.`,
        ask: 'Elige cuántas placas poner para cubrir el gasto del día más flojo.',
        slots: [{ id: 'n', name: 'Placas de 100 Wp', unit: 'placas', opts: opt([2, 4, 6, 8, 10, 12], (v) => `${v}`), help: `Cada placa da 100 · ${String(hsp).replace('.', ',')} Wh al día` }],
        goals: [{ k: 'safe' }],
        key: { n: [2, 4, 6, 8, 10, 12].find((n) => n * 100 * hsp >= kwh * 1000)! },
        wire: (p) => [{ id: 'sol', kind: 'panel', a: 1, b: 0, isc: 5.9 * (p.n || 1), voc: 22.5 }, { id: 'carga', kind: 'res', a: 1, b: 0, r: 4 }],
        tip: `Mira cuántos vatios hora da una placa en un día de ${String(hsp).replace('.', ',')} horas de sol, y cuántas veces cabe eso en ${String(kwh).replace('.', ',')} kWh.`,
        fixes: 'El barrio deja de quedarse sin luz',
      };
    },
  },
  // ---------------------------------------------------------------- Nivel 1
  diodo: {
    id: 'diodo', card: 'diodo', lv: 1, breaks: ['solar'],
    make: (seed) => {
      const i = vary(seed, [3, 5, 8]);
      return {
        trial: 'diodo', card: 'diodo', title: 'De noche se vacía la batería',
        text: `La placa está conectada directa a la batería y de noche la corriente se va al revés: la batería se descarga por la placa. Por la línea pasan ${i} A de día.`,
        ask: 'Pon un diodo de bloqueo que aguante esa corriente, y di cuánta tensión se come al conducir.',
        slots: [
          { id: 'd', name: 'Diodo', unit: 'A', opts: opt([1, 3, 10], (v) => `${v} A${v === 1 ? ' (1N4007)' : v === 3 ? ' (1N5401)' : ' (Schottky 10 A)'}`), help: `Por el diodo pasan los mismos ${i} A de la línea` },
          { id: 'v', name: 'Lo que se come el diodo', unit: 'V', of: { part: 'd', read: 'v' }, tol: 0.2 },
        ],
        goals: [{ k: 'safe' }],
        key: { d: [1, 3, 10].find((a) => a > i)! },
        wire: (p) => [
          { id: 'sol', kind: 'panel', a: 1, b: 0, isc: i, voc: 22.5 },
          { id: 'd', kind: 'diode', a: 1, b: 2, vf: 0.7, r: 0.05, imax: p.d || 0.01 },
          { id: 'bat', kind: 'res', a: 2, b: 0, r: 2.4 },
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
        text: `Quieres un piloto rojo que avise de que la línea de ${v} V está viva. El LED es de ${vf} V y quiere ${ma} mA; con más de 30 mA se quema.`,
        ask: 'Elige la resistencia que lo deja en su corriente, y di qué corriente pasará.',
        slots: [
          { id: 'r', name: 'Resistencia en serie', unit: 'Ω', opts: opt([100, 220, 470, 1000, 2200, 4700], ohms), help: `R = (${v} − ${vf}) / corriente` },
          { id: 'i', name: 'Corriente por el LED', unit: 'A', of: { part: 'led', read: 'i' }, tol: 0.15 },
        ],
        goals: [{ k: 'i', part: 'led', min: ma / 1000 * 0.6, max: ma / 1000 * 1.4, name: `Por el LED tienen que pasar unos ${ma} mA` }, { k: 'safe' }],
        key: { r: [100, 220, 470, 1000, 2200, 4700].reduce((a, b) => (Math.abs(b - (v - vf) / (ma / 1000)) < Math.abs(a - (v - vf) / (ma / 1000)) ? b : a)) },
        wire: (p) => [
          { id: 'linea', kind: 'src', a: 1, b: 0, v, r: 0.01 },
          { id: 'r', kind: 'res', a: 1, b: 2, r: p.r || 1, pmax: 1 },
          { id: 'led', kind: 'led', a: 2, b: 0, vf, r: 8, imax: 0.03 },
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
        text: `El sensor del aljibe tiene que encender la bomba, que tira ${i} A. Un sensor no puede con eso, así que lo hace un MOSFET. El que está puesto se calienta demasiado.`,
        ask: 'Elige el MOSFET y di qué potencia va a disipar al conducir.',
        slots: [
          { id: 'rds', name: 'MOSFET por su Rds(on)', unit: 'Ω', opts: opt([0.1, 0.05, 0.022, 0.006], (v) => `${dec(v * 1000, 1)} mΩ`), help: 'P = I² · Rds(on), y aquí solo se enfría con el aire' },
          { id: 'p', name: 'Potencia que disipará', unit: 'W', of: { part: 'm', read: 'p' }, tol: 0.15 },
        ],
        goals: [{ k: 'safe' }],
        key: { rds: i * i * 0.022 * 62 + 25 < 125 ? 0.022 : 0.006 },
        wire: (p) => [
          { id: 'bat', kind: 'battery', a: 1, b: 0, v: 12.6, r: 0.01 },
          { id: 'm', kind: 'mosfet', a: 1, b: 2, r: p.rds || 1, on: true, imax: 40, rth: 62, tjmax: 125 },
          { id: 'bomba', kind: 'res', a: 2, b: 0, r: 12.6 / i },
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
        text: `El mismo MOSFET de 22 mΩ, pero ahora moviendo ${i} A en pleno verano, con el aire a 40 °C. Solo, se va de los 125 °C que aguanta.`,
        ask: 'Elige el disipador. La resistencia térmica del conjunto baja a lo que diga el que pongas.',
        slots: [
          { id: 'rth', name: 'Resistencia térmica con disipador', unit: '°C/W', opts: opt([62, 20, 8, 3], (v) => `${v} °C/W${v === 62 ? ' (sin disipador)' : ''}`), help: 'Tj = 40 + P · Rth' },
          { id: 't', name: 'Temperatura de la unión', unit: '°C', of: { part: 'm', read: 't' }, tol: 0.12 },
        ],
        goals: [{ k: 'safe' }],
        key: { rth: [20, 8, 3].find((r) => 40 + i * i * 0.022 * r < 125)! },
        wire: (p) => [
          { id: 'bat', kind: 'battery', a: 1, b: 0, v: 12.6, r: 0.005 },
          { id: 'm', kind: 'mosfet', a: 1, b: 2, r: 0.022, on: true, imax: 40, rth: p.rth || 1000, tjmax: 125 },
          { id: 'carga', kind: 'res', a: 2, b: 0, r: 12.6 / i },
        ],
        tip: `Saca primero los vatios (I² · 0,022) y después multiplícalos por cada disipador, empezando por 40 grados de aire.`,
      };
    },
  },
  regulador: {
    id: 'regulador', card: 'regulador', lv: 1,
    make: (seed) => {
      const i = vary(seed, [0.5, 1, 2]);
      return {
        trial: 'regulador', card: 'regulador', title: 'Bajar de 12 a 5 voltios',
        text: `La radio del valle funciona a 5 V y pide ${String(i).replace('.', ',')} A, pero la línea es de 12 V. Hay dos maneras de bajarla: un regulador lineal, que tira en calor lo que sobra, o uno conmutado, que pierde poco.`,
        ask: 'Di cuánta potencia tiraría en calor el lineal, y elige con cuál te quedas.',
        slots: [
          { id: 'p', name: 'Calor del regulador lineal', unit: 'W', of: { part: 'lineal', read: 'p' }, tol: 0.1, help: 'P = (12 − 5) · I' },
          { id: 'cual', name: 'Cuál pones', unit: '', opts: [{ v: 1, name: 'El lineal, más sencillo' }, { v: 2, name: 'El conmutado, que pierde poco' }] },
        ],
        goals: [{ k: 'safe' }],
        key: { cual: 2 },
        wire: () => [
          { id: 'linea', kind: 'src', a: 1, b: 0, v: 12, r: 0.001 },
          { id: 'lineal', kind: 'res', a: 1, b: 2, r: 7 / i },
          { id: 'radio', kind: 'res', a: 2, b: 0, r: 5 / i },
        ],
        tip: `El lineal se queda con los 12 − 5 = 7 voltios que sobran, y por él pasan los mismos ${String(i).replace('.', ',')} amperios.`,
      };
    },
  },
};
export const TRIALS = Object.keys(TRIAL);

/** Un reto del nivel que toca, que no sea de los últimos vistos. */
export function pickTrial(seed: number, lv: number, recent: string[]): string {
  const l = TRIALS.filter((t) => TRIAL[t].lv <= lv && !recent.includes(t));
  const q = l.length ? l : TRIALS.filter((t) => TRIAL[t].lv <= lv);
  return q[Math.floor(Math.abs(Math.sin(seed * 78.233) * 43758.5453) % q.length)];
}
/** Lo que mide el solucionador para una predicción. */
export function reading(run: ReturnType<typeof solve>, s: Slot): number {
  const f = run.flow[s.of!.part];
  if (!f) return 0;
  const v = s.of!.read === 'i' ? Math.abs(f.i) : s.of!.read === 'v' ? Math.abs(f.v) : s.of!.read === 'p' ? Math.abs(f.p) : f.t ?? 0;
  return s.of!.h ? v * s.of!.h : v;
}
/** Las opciones de una predicción: la buena, y los fallos que de verdad comete la gente. */
export function guesses(truth: number, seed: number): { v: number; name: string }[] {
  const l = [truth, truth * 2, truth / 2, truth * 10, truth / 10];
  const seen = new Set<number>(), out: number[] = [];
  for (const v of l) { const t = tidy(v); if (!seen.has(t) && t > 0) { seen.add(t); out.push(t); } }
  const q = out.slice(0, 4);
  for (let i = q.length - 1; i > 0; i--) { const j = Math.floor(Math.abs(Math.sin((seed + i) * 45.1) * 43758.5453) % (i + 1)); [q[i], q[j]] = [q[j], q[i]]; }
  return q.map((v) => ({ v, name: String(v).replace('.', ',') }));
}
export { next };
