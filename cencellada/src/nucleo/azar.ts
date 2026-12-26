/** Azar con semilla: con el mismo número sale siempre lo mismo, así que una partida guardada sigue igual. */
export type Azar = { s: number };

export function tira(a: Azar): number {
  a.s = (a.s + 0x6d2b79f5) | 0;
  let t = Math.imul(a.s ^ (a.s >>> 15), 1 | a.s);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}
export const entre = (a: Azar, min: number, max: number) => min + tira(a) * (max - min);
export const entero = (a: Azar, min: number, max: number) => Math.floor(entre(a, min, max + 1));
export const uno = <T>(a: Azar, de: readonly T[]): T => de[Math.floor(tira(a) * de.length)];

/** Un número fijo entre 0 y 1 para una casilla: sirve para el relieve y para plantar árboles siempre en el mismo sitio. */
export function fijo(x: number, z: number, n = 0): number {
  let h = Math.imul(x | 0, 374761393) ^ Math.imul(z | 0, 668265263) ^ Math.imul(n | 0, 1274126177);
  h = Math.imul(h ^ (h >>> 13), 1103515245);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}
export const entre01 = (v: number) => (v < 0 ? 0 : v > 1 ? 1 : v);
export const tope = (v: number, min: number, max: number) => (v < min ? min : v > max ? max : v);
export const suave = (a: number, b: number, v: number) => { const t = entre01((v - a) / (b - a)); return t * t * (3 - 2 * t); };
export const mezcla = (a: number, b: number, t: number) => a + (b - a) * t;
