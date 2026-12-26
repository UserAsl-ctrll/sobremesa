/** La radio: qué se oye, con cuánto ruido y qué dice. Avisa del tiempo, da faena y, de noche, algo más. */
import { entre01, uno, type Azar } from './azar.ts';
import { cogidos, clima, esNoche, nivel, reloj, type Partida } from './partida.ts';
import { SITIOS, type ClaveSitio } from './mundo.ts';
import { TEXTOS } from './textos.ts';

export type Emisora = { f: number; clave: 'valle' | 'verbena' | 'coop' | 'nadie'; nombre: string; x: number; z: number; alcance: number };
export const EMISORAS: Emisora[] = [
  { f: 89.4, clave: 'valle', nombre: 'Radio Valle', x: 58, z: -456, alcance: 1150 },
  { f: 94.1, clave: 'verbena', nombre: 'La Verbena', x: 118, z: 34, alcance: 900 },
  { f: 98.6, clave: 'coop', nombre: 'Onda Cooperativa', x: 0, z: 0, alcance: 850 },
  { f: 103.7, clave: 'nadie', nombre: '—', x: 0, z: 0, alcance: 0 },
];
/** Los tres sitios donde se oye limpia la 103,7, en el orden de las cifras. */
export const CIFRAS: ClaveSitio[] = ['molino', 'ermita', 'antena'];
const cerca = (p: Partida, k: ClaveSitio) => Math.hypot(p.coche.x - SITIOS[k].x, p.coche.z - SITIOS[k].z);

/** La emisora de esa frecuencia y su calidad, de 0 (solo ruido) a 1 (limpia). */
export function capta(p: Partida, f: number): { e: Emisora | null; calidad: number } {
  const e = EMISORAS.find((x) => Math.abs(x.f - f) < 0.35) ?? null;
  if (!e) return { e: null, calidad: 0 };
  const fino = 1 - Math.abs(e.f - f) / 0.35 * 0.6;
  if (e.clave === 'nadie') return { e, calidad: esNoche(p) ? fino * Math.max(0.22, ...CIFRAS.map((k) => entre01(1.7 - cerca(p, k) / 110))) : 0 };
  const c = clima(p, p.hora), d = Math.hypot(p.coche.x - e.x, p.coche.z - e.z);
  return { e, calidad: fino * entre01(1.25 - d / e.alcance - c.nieve * 0.2 - (esNoche(p) ? 0.06 * nivel(p) : 0)) };
}

const tiempo = (p: Partida, h: number) => { const c = clima(p, h); return c.niebla > 0.62 ? 'niebla cerrada' : c.nieve > 0.45 ? 'nieve' : c.niebla > 0.35 ? 'niebla a ratos' : 'despejado, para lo que es esto'; };
/** La siguiente frase de una emisora. Lo de la 103,7 con la señal limpia cuenta como oído. */
export function habla(p: Partida, a: Azar): string | null {
  const { e, calidad } = capta(p, p.emisora);
  if (!e || calidad < 0.12) return null;
  if (e.clave === 'verbena') return uno(a, TEXTOS.verbena);
  if (e.clave === 'coop') { const q = cogidos(p).filter((x) => x.limite > p.hora).sort((x, y) => x.limite - y.limite)[0]; return q && a.s & 1 ? `Aviso a reparto: ${SITIOS[q.destino].nombre} espera antes de las ${reloj(q.limite)}.` : uno(a, TEXTOS.coop); }
  if (e.clave === 'nadie') {
    const i = CIFRAS.findIndex((k) => cerca(p, k) < 110);
    if (i >= 0) { p.oidas[i] = true; return `${TEXTOS.ordinales[i]} cifra: ${TEXTOS.cifras[p.codigo[i]]}. Repito: ${TEXTOS.cifras[p.codigo[i]]}.`; }
    const q = uno(a, p.carga.length ? p.carga : [null]);
    return q ? `…${q.kg} kilos… para… ${SITIOS[p.pedidos.find((x) => x.id === q.pedido)?.destino ?? 'bunker'].nombre}… ya va de camino…` : '…caja vacía… sigue conduciendo…';
  }
  if (a.s % 5 < 2) { const t = p.hora < 840 ? [840, 'Esta tarde'] as const : [1210, 'Esta noche'] as const; return esNoche(p) ? `El tiempo, ahora mismo: ${tiempo(p, p.hora)}.` : `El tiempo. ${t[1]}: ${tiempo(p, t[0])}.`; }
  return uno(a, esNoche(p) && nivel(p) > 0 ? TEXTOS.valleNoche : TEXTOS.valle);
}
/** Rompe una frase según el ruido. */
export function rota(s: string, calidad: number, a: Azar): string {
  if (calidad > 0.7) return s;
  return s.split(' ').map((w) => ((a.s = Math.imul(a.s, 1103515245) + 12345) >>> 16) % 100 / 100 > calidad + 0.28 ? '···' : w).join(' ').replace(/(··· ?){2,}/g, '··· ');
}
