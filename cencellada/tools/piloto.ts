/** Un piloto automático que sigue la carretera. Sirve para las pruebas y para medir cuánto se gana. */
import { tope } from '../src/nucleo/azar.ts';
import type { Bulto } from '../src/nucleo/carga.ts';
import { avanza, cocheEn, PASO_FIJO, type Coche, type Mejoras } from '../src/nucleo/fisica.ts';
import { lejosDeVia, type Mundo, type Punto } from '../src/nucleo/mundo.ts';

export type Viaje = { llega: boolean; t: number; caen: number; fuera: number; media: number; punta: number; esfuerzo: number };
export function conduce(m: Mundo, p: Punto[], carga: Bulto[], mej: Mejoras, prisa: number, c: Coche = cocheEn(p[0].x, p[0].z, Math.atan2(p[3].x - p[0].x, p[3].z - p[0].z))): Viaje {
  let i = 0, cerca = 0, t = 0, caen = 0, fuera = 0, punta = 0, esf = 0, dist = 0;
  const fin = p[p.length - 1];
  let quieto = 0, atras = 0;
  while (t < 400) {
    // El punto más cercano de los que vienen, y desde ahí, unos metros más allá.
    let e = Infinity;
    for (let j = cerca; j < Math.min(p.length, cerca + 14); j++) { const d = Math.hypot(p[j].x - c.x, p[j].z - c.z); if (d < e) { e = d; cerca = j; } }
    i = Math.min(p.length - 1, cerca + 1 + Math.round((2 + Math.abs(c.u) * 0.42) / 4));
    const q = p[i], dx = q.x - c.x, dz = q.z - c.z, d = Math.hypot(dx, dz) || 1, s = Math.sin(c.giro), k = Math.cos(c.giro), ang = Math.atan2(dx * k - dz * s, dx * s + dz * k);
    // Mira la curva que viene y ajusta la velocidad.
    let cur = 0;
    for (let j = i; j < Math.min(p.length - 3, i + 9); j += 2) { const a = p[Math.max(0, j - 2)], b = p[j], e = p[j + 2], g = Math.atan2(e.x - b.x, e.z - b.z) - Math.atan2(b.x - a.x, b.z - a.z); cur = Math.max(cur, Math.abs(Math.atan2(Math.sin(g), Math.cos(g))) / 8); }
    const llega = Math.hypot(fin.x - c.x, fin.z - c.z), quiere = Math.min(prisa, Math.sqrt(1.5 / Math.max(0.004, cur)) * (prisa / 14), 3 + llega * 0.28);
    // Si se clava, da marcha atrás dos segundos con el volante al revés, como haría cualquiera.
    quieto = Math.abs(c.u) < 0.5 && t > 3 ? quieto + PASO_FIJO : 0;
    if (quieto > 1.5) { atras = 2.2; quieto = 0; }
    atras -= PASO_FIJO;
    const r = avanza(m, c, atras > 0 ? { volante: -Math.sign(ang), gas: 0, freno: 1, mano: false } : { volante: tope(Math.atan(2 * 1.9 * Math.sin(ang) / d) * 2.6 - c.w * 0.12, -1, 1), gas: tope((quiere - c.u) * 0.35, 0, 0.8), freno: c.u > quiere + 1.2 ? 0.5 : 0, mano: false }, carga, mej);
    t += PASO_FIJO; caen += r.caen.length; punta = Math.max(punta, c.u); esf += r.esfuerzo * PASO_FIJO; dist += Math.abs(c.u) * PASO_FIJO;
    if (lejosDeVia(m, c.x, c.z) > 5) fuera += PASO_FIJO;
    if (llega < 9) return { llega: true, t, caen, fuera, media: dist / t, punta, esfuerzo: esf };
  }
  return { llega: false, t, caen, fuera, media: dist / t, punta, esfuerzo: esf };
}
