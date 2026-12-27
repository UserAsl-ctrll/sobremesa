/** El camino de la electrónica, de cero a lo que se estudia en la carrera: en qué orden se aprende cada cosa, con sus piezas y sus prácticas. */
import { CARDS } from './book.ts';
import { master, type Lab } from './lab.ts';

export interface Etapa {
  name: string;
  text: string;
  cards: string[];
  piezas: string[];
  practicas: string[];
}
export const ETAPA: Record<string, Etapa> = {
  bases: { name: 'Las bases', text: 'Qué es la electricidad, qué te puede hacer y las cuentas que sirven para todo', cards: ['carga', 'ohm', 'cuerpo', 'potencia', 'energia', 'serie', 'paralelo', 'kirchhoff', 'divisor', 'medir'], piezas: ['resistencia', 'potenciometro', 'multimetro', 'protoboard'], practicas: ['medir', 'led', 'mando'] },
  linea: { name: 'Cables y baterías', text: 'Llevar la corriente lejos, protegerla y guardarla', cards: ['cable', 'union', 'fusible', 'interna', 'bateria', 'panel'], piezas: ['union', 'fusible', 'celda', 'celula', 'soldador'], practicas: ['soldar'] },
  tiempo: { name: 'Condensadores, bobinas y sensores', text: 'Las piezas que guardan energía, y las que notan el mundo', cards: ['condensador', 'filtro', 'sensor', 'pullup'], piezas: ['electrolitico', 'ceramico', 'bobina', 'termistor', 'ldr', 'pulsador'], practicas: ['carga'] },
  semis: { name: 'Diodos y transistores', text: 'El silicio: dejar pasar, cortar y mandar', cards: ['diodo', 'led', 'zener', 'transistor', 'mosfet', 'termica', 'bobina', 'opto', 'amplificador'], piezas: ['diodo', 'led', 'zener', 'transistor', 'mosfet', 'disipador', 'rele', 'optoacoplador'], practicas: ['transistor', 'noche'] },
  fuentes: { name: 'Alterna y fuentes', text: 'De la pared o del sol a los 5 voltios limpios de un chip', cards: ['alterna', 'trafo', 'rectificador', 'regulador', 'pwm', 'buck', 'motor', 'mppt', 'bms'], piezas: ['transformador', 'puente', 'regulador', 'motor', 'osciloscopio'], practicas: ['fuente', 'motor'] },
  senal: { name: 'Señales', text: 'Hacer grande lo pequeño, comparar, medir y contar tiempo', cards: ['reactancia', 'resonancia', 'opamp', 'comparador', 'temporizador', 'adc', 'calibracion'], piezas: ['operacional', 'temporizador', 'cristal', 'sonda'], practicas: ['baliza'] },
  digital: { name: 'Chips que deciden', text: 'Ceros y unos, micros y mandos que se corrigen solos', cards: ['binario', 'logica', 'micro', 'datos', 'pid', 'retardo'], piezas: ['integrado', 'micro', 'placa'], practicas: ['micro'] },
};
export const ETAPAS = Object.keys(ETAPA);
/** Todas las fichas de electricidad, en el orden en que se aprenden. */
export const CAMINO = ETAPAS.flatMap((k) => ETAPA[k].cards);
export const etapaDe = (card: string) => ETAPAS.find((k) => ETAPA[k].cards.includes(card));
/** La primera ficha del camino que aún no sabes. */
export const siguiente = (l: Lab) => CAMINO.find((k) => !master(l, k));
/** La que va después de esta. */
export const despues = (card: string): string | undefined => { const i = CAMINO.indexOf(card); return i < 0 ? undefined : CAMINO[i + 1]; };
export const sabidas = (l: Lab, k: string) => ETAPA[k].cards.filter((q) => CARDS.includes(q) && master(l, q)).length;
