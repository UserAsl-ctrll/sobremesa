/** El circuito hecho a trozos iguales: por dónde va, hacia dónde mira, qué suelo tiene y por dónde conviene pasar. */
import type { Circuito, Suelo } from './datos.ts';
export const PASO = 8, ANCHO = 58, MURO = 94;
export type Pista = { c: Circuito; n: number; x: Float32Array; y: Float32Array; a: Float32Array; curva: Float32Array; suelo: Suelo[]; linea: Float32Array; W: number; H: number; rampas: number[]; charcos: { i: number; lado: number }[]; latas: { i: number; lado: number }[]; conos: { i: number; lado: number }[] };
export const giro = (a: number): number => Math.atan2(Math.sin(a), Math.cos(a));
/** Un azar que con la misma semilla da siempre lo mismo. */
export const azar = (s: number) => () => { s = (s + 0x6d2b79f5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };

export function hazPista(c: Circuito, alReves = false): Pista {
  const p = c.puntos, m = p.length, fino: [number, number, Suelo][] = []; let s: Suelo = [...p].reverse().find((q) => q[2])?.[2] ?? 'tierra';
  for (let k = 0; k < m; k++) {
    const [a, b, d, e] = [p[(k + m - 1) % m], p[k], p[(k + 1) % m], p[(k + 2) % m]]; s = b[2] ?? s;
    for (let q = 0; q < 60; q++) { const t = q / 60, f = (j: 0 | 1) => 0.5 * (2 * b[j] + (d[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * d[j] - e[j]) * t * t + (3 * b[j] - a[j] - 3 * d[j] + e[j]) * t * t * t); fino.push([f(0), f(1), s]); }
  }
  let largo = 0; const suma = fino.map((q, i) => { const z = fino[(i + 1) % fino.length], l = largo; largo += Math.hypot(z[0] - q[0], z[1] - q[1]); return l; });
  const n = Math.round(largo / PASO), xy: [number, number, Suelo][] = []; let k = 0;
  for (let i = 0; i < n; i++) { const l = (i * largo) / n; while (k < fino.length - 1 && suma[k + 1] <= l) k++; const z = fino[(k + 1) % fino.length], f = (l - suma[k]) / ((suma[k + 1] ?? largo) - suma[k] || 1); xy.push([fino[k][0] + (z[0] - fino[k][0]) * f, fino[k][1] + (z[1] - fino[k][1]) * f, fino[k][2]]); }
  if (alReves) xy.reverse(); const x = new Float32Array(n), y = new Float32Array(n), a = new Float32Array(n), curva = new Float32Array(n), linea = new Float32Array(n), en = (i: number) => (i + n * 4) % n;
  xy.forEach((q, i) => { x[i] = q[0]; y[i] = q[1]; });
  for (let i = 0; i < n; i++) a[i] = Math.atan2(y[en(i + 1)] - y[en(i - 1)], x[en(i + 1)] - x[en(i - 1)]);
  for (let i = 0; i < n; i++) curva[i] = giro(a[en(i + 4)] - a[en(i - 4)]) / (8 * PASO);
  // La trazada: una goma que se tensa dentro de la pista.
  const tope = ANCHO - 20, px = (i: number, o: number) => x[i] - Math.sin(a[i]) * o, py = (i: number, o: number) => y[i] + Math.cos(a[i]) * o;
  for (let v = 0; v < 260; v++) for (let i = 0; i < n; i++) { const g = v < 130 ? 9 : 4, u = en(i - g), w = en(i + g), mx = (px(u, linea[u]) + px(w, linea[w])) / 2, my = (py(u, linea[u]) + py(w, linea[w])) / 2, o = -(mx - x[i]) * Math.sin(a[i]) + (my - y[i]) * Math.cos(a[i]); linea[i] = Math.max(-tope, Math.min(tope, linea[i] * 0.4 + o * 0.6)); }
  const r = azar(c.id.length * 977 + c.puntos[0][0]), f = (t: number) => Math.floor((alReves ? 1 - t : t) * n) % n, recta = (i: number) => Math.abs(curva[en(i)]) + Math.abs(curva[en(i + 14)]) < 0.004;
  const cerca = (t: number) => { let i = f(t); for (let q = 0; q < n && !recta(i); q++) i = en(i + 1); return i; }, latas: Pista['latas'] = [], conos: Pista['conos'] = [];
  for (let q = 0; q < 5; q++) { const i = en(Math.floor(((q + 0.6) / 5) * n)); for (let j = 0; j < 3; j++) latas.push({ i: en(i + j * 5), lado: (q % 2 ? 1 : -1) * (12 + r() * 26) }); }
  // Los conos, donde se corta la curva.
  for (let i = 0; i < n; i++) if (Math.abs(curva[i]) > 0.0062 && i % 7 === 0) conos.push({ i, lado: Math.sign(curva[i]) * (ANCHO + 5) });
  return { c, n, x, y, a, curva, suelo: xy.map((q) => q[2]), linea, W: 1960, H: 1580, rampas: c.rampas.map(cerca), charcos: c.charcos.map((t) => ({ i: cerca(t), lado: r() * 50 - 25 })), latas, conos };
}
/** El trozo más cercano, buscando alrededor del último: así no se salta a otra parte del circuito. */
export function trozo(p: Pista, x: number, y: number, i: number, lejos = 10): number {
  let mejor = i, d = Infinity; for (let k = -lejos; k <= lejos; k++) { const j = (i + k + p.n) % p.n, q = (p.x[j] - x) ** 2 + (p.y[j] - y) ** 2; if (q < d) { d = q; mejor = j; } } return mejor;
}
export const lado = (p: Pista, x: number, y: number, i: number): number => -(x - p.x[i]) * Math.sin(p.a[i]) + (y - p.y[i]) * Math.cos(p.a[i]);
export const punto = (p: Pista, i: number, o: number): [number, number] => [p.x[i] - Math.sin(p.a[i]) * o, p.y[i] + Math.cos(p.a[i]) * o];
