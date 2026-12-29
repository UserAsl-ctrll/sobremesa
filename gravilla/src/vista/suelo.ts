/** Pinta el circuito entero una vez, píxel a píxel: tierra con roderas, asfalto, hierba y arcenes. Las marcas de las ruedas se quedan luego encima. */
import type { Bioma, Suelo } from '../nucleo/datos.ts';
import { ANCHO, azar, lado, MURO, punto, type Pista } from '../nucleo/pista.ts';
import { K, lienzo, rgb } from './cubos.ts';
type Tinta = [number, number, number];
const t = (...l: string[]): Tinta[] => l.map(rgb);
const PISTA: Record<Bioma, Record<Suelo, Tinta[]>> = (() => {
  const asfalto = t('#38353a', '#423f44', '#4c484d', '#575358', '#635e62'), hierba = t('#000000');
  const base = { asfalto, hierba, tierra: t('#6e3626', '#84452e', '#985834', '#a86844', '#ba7a52'), barro: t('#40281e', '#523424', '#64422c', '#765036', '#8a6244'), arena: t('#b98a50', '#cb9c5e', '#dcb06e', '#e8c080', '#f2d094'), hielo: t('#7fb4cc', '#93c4d8', '#a8d2e2', '#bfe0ec', '#dcf0f6'), nieve: t('#a9bccb', '#bccbd8', '#cfdbe4', '#e0e9ef', '#f2f6f8') };
  return { cantera: base, bosque: { ...base, tierra: t('#5a3c28', '#6e4a30', '#825a3a', '#946a46', '#a87c54') }, costa: { ...base, asfalto: t('#4a4850', '#56545c', '#625f66', '#6e6b72', '#7c787e') }, nieve: base };
})();
const CAMPO: Record<Bioma, [Tinta[], Tinta[]]> = {
  cantera: [t('#8a4a30', '#985834', '#a4633c', '#b07048', '#bc7e54'), t('#4c4f1c', '#565a20', '#626626', '#6e722e', '#7c8038')], bosque: [t('#5e4a26', '#6e562c', '#7e6432', '#8e7238', '#a08244'), t('#3c4e24', '#46582a', '#506430', '#5c7038', '#6a7e42')],
  costa: [t('#d2a868', '#dcb476', '#e6c086', '#eecb94', '#f5d6a4'), t('#5c8238', '#688e40', '#749a48', '#80a652', '#8eb25e')], nieve: [t('#b4c6d4', '#c6d4df', '#d6e1e9', '#e6eef3', '#f8fafb'), t('#c2d0dc', '#cfdce5', '#dde7ed', '#ebf1f5', '#ffffff')],
};
const B = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map((x) => x / 16 - 0.47);
/** Ruido suave de 256 × 256 que se repite. */
function ruido(s: number): Float32Array { const r = azar(s), o = new Float32Array(65536), sv = (v: number) => v * v * (3 - 2 * v); for (const [paso, peso] of [[32, 0.5], [16, 0.27], [8, 0.15], [4, 0.08]] as const) { const m = 256 / paso, g = Array.from({ length: m * m }, r); for (let y = 0; y < 256; y++) for (let x = 0; x < 256; x++) { const X = (x / paso) | 0, Y = (y / paso) | 0, u = sv((x % paso) / paso), v = sv((y % paso) / paso), q = (i: number, j: number) => g[((Y + j) % m) * m + ((X + i) % m)]; o[y * 256 + x] += peso * ((q(0, 0) * (1 - u) + q(1, 0) * u) * (1 - v) + (q(0, 1) * (1 - u) + q(1, 1) * u) * v); } } return o; }
export type Campo = { w: number; h: number; lat: Float32Array; en: Int16Array };
/** A qué trozo de pista pertenece cada sitio y a qué distancia queda. */
export function campo(p: Pista): Campo {
  const c = 4, w = Math.ceil(p.W / c), h = Math.ceil(p.H / c), d = new Float32Array(w * h).fill(1e9), en = new Int16Array(w * h).fill(-1), R = Math.ceil(150 / c);
  for (let i = 0; i < p.n; i++) { const X = p.x[i] / c, Y = p.y[i] / c; for (let y = Math.max(0, Math.floor(Y - R)); y <= Math.min(h - 1, Y + R); y++) for (let x = Math.max(0, Math.floor(X - R)); x <= Math.min(w - 1, X + R); x++) { const q = (x - X) ** 2 + (y - Y) ** 2, k = y * w + x; if (q < R * R && q < d[k]) { d[k] = q; en[k] = i; } } }
  const lat = new Float32Array(w * h).fill(999); for (let k = 0; k < w * h; k++) if (en[k] >= 0) { const l = lado(p, (k % w) * c, Math.floor(k / w) * c, en[k]); lat[k] = Math.sign(l || 1) * Math.sqrt(d[k]) * c; } return { w, h, lat, en };
}
export function pintaSuelo(p: Pista): { im: HTMLCanvasElement; g: CanvasRenderingContext2D; campo: Campo } {
  const W = p.W, H = Math.round(p.H * K), [im, g] = lienzo(W, H), d = g.createImageData(W, H), f = campo(p), n1 = ruido(3 + p.c.id.length), n2 = ruido(91), [seco, verde] = CAMPO[p.c.bioma], b = PISTA[p.c.bioma], px = new Uint32Array(d.data.buffer), at = (l: Tinta[], v: number, D: number) => { const q = l[Math.max(0, Math.min(4, Math.floor(v * 5 + D * 0.9)))]; return 0xff000000 | (q[2] << 16) | (q[1] << 8) | q[0]; };
  for (let y = 0; y < H; y++) { const Y = y / K, fy = Y / 4, y0 = Math.min(f.h - 2, fy | 0), v = fy - y0; for (let x = 0; x < W; x++) {
    const fx = x / 4, x0 = Math.min(f.w - 2, fx | 0), u = fx - x0, k = y0 * f.w + x0, D = B[(y & 3) * 4 + (x & 3)], a = n1[((y & 255) << 8) | (x & 255)], c = n2[(((y >> 1) & 255) << 8) | ((x >> 1) & 255)], gr = n1[(((y >> 2) & 255) << 8) | ((x >> 2) & 255)]; let lat = f.lat[k];
    if (lat < 900) { const m = [f.lat[k + 1], f.lat[k + f.w], f.lat[k + f.w + 1]]; if (m.every((q) => q < 900 && Math.abs(q - lat) < 14)) lat = (lat * (1 - u) + m[0] * u) * (1 - v) + (m[1] * (1 - u) + m[2] * u) * v; }
    const l = Math.abs(lat), orilla = ANCHO + (a - 0.5) * 9, i = f.en[k]; let q: number;
    if (l < orilla && i >= 0) {
      const s = p.suelo[i], T = b[s];
      if (s === 'asfalto') { const borde = l > ANCHO - 7 && l < ANCHO - 4; q = borde ? at(t0, 0.5, D) : at(T, 0.24 + c * 0.5 + (Math.abs(l - 20) < 9 ? -0.13 : 0) + (a > 0.72 ? 0.2 : 0), D); if (gr > 0.7 && c > 0.6 && !borde) q = at(b.tierra, 0.3 + a * 0.5, D); }
      // Las roderas: franjas que siguen la curva y se ensanchan y cierran a lo largo.
      else { const z = n2[((((lat + 128) * 2.1) & 255) << 8) | ((i * 0.6) & 255)], z2 = n1[((((lat + 128) * 1.1) & 255) << 8) | ((i * 1.7) & 255)]; q = at(T, s === 'hielo' ? 0.3 + a * 0.3 + (Math.abs(((x + y * 2 + a * 40) % 90) - 45) < 2 ? 0.45 : 0) : 0.12 + z * 0.62 + z2 * 0.26 + (a - 0.5) * 0.22 + (l > ANCHO - 14 ? 0.12 : 0), D); }
    } else { const en = l > MURO + 6 || gr + (a - 0.5) * 0.3 > 0.54, V = en && (gr + (a - 0.5) * 0.3 > 0.44 || l > MURO + 40) ? verde : seco, sombra = l < orilla + 3 ? -0.3 : 0; q = at(V, 0.12 + c * 0.55 + a * 0.32 + sombra, D); if (V === verde && ((x * 7 + y * 13) & 63) === 0 && a > 0.55) q = at(V, 1, 0); if (V === seco && a > 0.77) q = at(V, 0.05, D); }
    px[y * W + x] = q;
  } }
  g.putImageData(d, 0, 0); const r = azar(17);
  // Meta, charcos y rampas.
  for (let k = 0; k < 14; k++) for (let j = 0; j < 3; j++) { const a = p.a[0], [x, y] = punto(p, 0, -ANCHO + 1 + k * 8.2); g.fillStyle = (k + j) % 2 ? '#f4efe2' : '#1f1a20'; g.save(); g.transform(1, 0, 0, K, 0, 0); g.translate(x, y); g.rotate(a); g.fillRect(j * 7 - 10, 0, 7.5, 8.6); g.restore(); }
  for (const c of p.charcos) { const [x, y] = punto(p, c.i, c.lado); for (const [e, col] of [[1.14, p.c.bioma === 'bosque' ? '#3a241a' : '#5e2e20'], [1, '#5c88a0'], [0.8, '#74a4ba']] as const) { g.fillStyle = col; for (let q = -20; q <= 20; q++) { const w = Math.sqrt(Math.max(0, 1 - (q / 20) ** 2)) * 27 * e + (r() - 0.5) * 3; g.fillRect(Math.round(x - w), Math.round(y * K + q * 0.78 * e), Math.round(w * 2), 1); } } g.fillStyle = '#c8e4ec'; g.fillRect(Math.round(x - 12), Math.round(y * K - 6), 9, 1); g.fillRect(Math.round(x - 1), Math.round(y * K - 4), 4, 1); }
  for (const i of p.rampas) { const a = p.a[i], [x, y] = punto(p, i, 0); g.save(); g.transform(1, 0, 0, K, 0, 0); g.translate(x, y); g.rotate(a); g.fillStyle = 'rgba(20,12,16,.45)'; g.fillRect(-26, -38, 38, 82); for (let k = 0; k < 7; k++) { g.fillStyle = ['#8e6238', '#a87646', '#c08a54', '#d29c62', '#e0ae74', '#ecc088', '#f6d29c'][k]; g.fillRect(-28 + k * 5, -42, 5.4, 84); } g.fillStyle = '#2a1c18'; g.fillRect(7, -42, 4, 84); g.fillStyle = '#d8452e'; for (let k = 0; k < 6; k++) { g.beginPath(); g.moveTo(-18, -34 + k * 13); g.lineTo(-6, -29 + k * 13); g.lineTo(-18, -24 + k * 13); g.fill(); } g.restore(); }
  return { im, g, campo: f };
}
const t0 = t('#b8b2a8', '#ccc6ba', '#dcd6ca', '#e8e2d6', '#f2ece0');
