/** Contrarreloj: puertas en orden, y el derrape controlado quita segundos. */
import { type Coche } from './fisica.ts';
import { camino, LAGO, type Mundo } from './mundo.ts';

export type ClavePrueba = 'lago' | 'puerto' | 'valle';
export type Puerta = { x: number; z: number; giro: number; ancho: number };
export type Prueba = { nombre: string; lema: string; oro: number; plata: number; bronce: number };
export const PRUEBAS: Record<ClavePrueba, Prueba> = {
  lago: { nombre: 'Vuelta al lago', lema: 'Todo hielo. Se gira antes de girar.', oro: 52, plata: 66, bronce: 95 },
  puerto: { nombre: 'Bajada del Puerto', lema: 'Cuesta abajo y con curvas.', oro: 84, plata: 98, bronce: 130 },
  valle: { nombre: 'Del Molino a la Ermita', lema: 'Larga, con todo lo que hay.', oro: 120, plata: 138, bronce: 180 },
};
export const LISTA = Object.keys(PRUEBAS) as ClavePrueba[];
export function puertas(m: Mundo, k: ClavePrueba): Puerta[] {
  if (k === 'lago') return Array.from({ length: 13 }, (_, i) => { const a = (i / 12) * Math.PI * 2, r = i % 3 === 1 ? 48 : 74; return { x: LAGO.x + Math.sin(a) * r, z: LAGO.z + Math.cos(a) * r, giro: a + Math.PI / 2, ancho: 7 }; });
  const p = camino(m, k === 'puerto' ? 'puerto' : 'molino', k === 'puerto' ? 'norte' : 'ermita').p, r: Puerta[] = [];
  for (let i = 6; i < p.length - 2; i += 24) r.push({ x: p[i].x, z: p[i].z, giro: Math.atan2(p[i + 1].x - p[i - 1].x, p[i + 1].z - p[i - 1].z), ancho: 4.6 });
  return r;
}
export type Carrera = { clave: ClavePrueba; puertas: Puerta[]; va: number; t: number; derrape: number; racha: number; fallos: number; fin: boolean };
export const corre = (m: Mundo, clave: ClavePrueba): Carrera => ({ clave, puertas: puertas(m, clave), va: 0, t: 0, derrape: 0, racha: 0, fallos: 0, fin: false });
/** Avanza el cronómetro. Una puerta cuenta al cruzar su línea: por dentro, bien; por fuera, dos segundos más. */
export function cronometra(k: Carrera, c: Coche, deriva: number, dt: number): 'puerta' | 'fuera' | 'fin' | null {
  if (k.fin) return null;
  if (k.va > 0) k.t += dt;
  const g = Math.abs(deriva), v = Math.hypot(c.u, c.v);
  if (g > 0.18 && g < 0.95 && v > 6) { k.racha += dt; if (k.va > 0 && k.racha > 0.35) k.derrape += dt * 0.45; } else k.racha = 0;
  const p = k.puertas[k.va], dx = c.x - p.x, dz = c.z - p.z, pasa = dx * Math.sin(p.giro) + dz * Math.cos(p.giro), lado = Math.abs(dx * Math.cos(p.giro) - dz * Math.sin(p.giro));
  if (pasa < 0 || pasa > 9 || lado > p.ancho + 11) return null;
  const mal = lado > p.ancho;
  if (mal) k.fallos++;
  k.va++;
  if (k.va >= k.puertas.length) { k.fin = true; return 'fin'; }
  return mal ? 'fuera' : 'puerta';
}
export const marca = (k: Carrera) => Math.max(0, k.t - k.derrape + k.fallos * 2);
export const medalla = (k: ClavePrueba, t: number): 'oro' | 'plata' | 'bronce' | null => { const p = PRUEBAS[k]; return t <= p.oro ? 'oro' : t <= p.plata ? 'plata' : t <= p.bronce ? 'bronce' : null; };
