/** People: small enough to be drawn by hand, row by row. */
import { INK, canvas, rgb, shade, type RGB } from './paint.ts';

export class Pix {
  d: Uint8ClampedArray; w: number; h: number; ox: number; oy: number;
  constructor(w: number, h: number, ox: number, oy: number) { this.w = w; this.h = h; this.ox = ox; this.oy = oy; this.d = new Uint8ClampedArray(w * h * 4); }
  set(x: number, y: number, c: RGB, a = 255) { x += this.ox; y += this.oy; if (x < 0 || y < 0 || x >= this.w || y >= this.h) return; const i = (y * this.w + x) * 4; this.d[i] = c[0]; this.d[i + 1] = c[1]; this.d[i + 2] = c[2]; this.d[i + 3] = a; }
  rect(x: number, y: number, w: number, h: number, c: RGB) { for (let v = y; v < y + h; v++) for (let u = x; u < x + w; u++) this.set(u, v, c); }
  outline() { const { w, h, d } = this, s = d.slice(), on = (x: number, y: number) => x >= 0 && y >= 0 && x < w && y < h && s[(y * w + x) * 4 + 3] > 0; for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (!on(x, y) && (on(x - 1, y) || on(x + 1, y) || on(x, y - 1) || on(x, y + 1))) { const i = (y * w + x) * 4; d[i] = INK[0]; d[i + 1] = INK[1]; d[i + 2] = INK[2]; d[i + 3] = 255; } }
  done() { const c = canvas(this.w, this.h), g = c.getContext('2d')!, i = g.createImageData(this.w, this.h); i.data.set(this.d); g.putImageData(i, 0, 0); return c; }
}
const cache = new Map<string, HTMLCanvasElement>();
export const keep = (k: string, make: () => HTMLCanvasElement) => { let c = cache.get(k); if (!c) { c = make(); cache.set(k, c); } return c; };

export const SUIT: Record<string, string> = { haul: '#F2A900', build: '#F2A900', guard: '#E85D1A', guest: '#2F6BD8', work: '#EAEAE6', angry: '#4A525C', science: '#35B3A4', mayor: '#9A4FD6', farmer: '#7FB03C' };
/** A capsule with a sunken visor and a pack: b body, a its shade, l its light, p pack, v visor, g glint. */
const BODY = ['....bbb...', '...lbbbb..', '..lbbbbbb.', '..lbvvvvv.', '.pbbvgvvv.', 'pplbvvvvv.', 'pplbbbbba.', 'pplbbbbba.', 'pplbbbbba.', '.pbbbbbaa.', '..bbbbaaa.'];
const LEGS: Record<string, string[]> = { a: ['..bb..aa..', '..dd..dd..'], b: ['.bb....aa.', '.dd....dd.'], c: ['...bbaa...', '...dddd...'], sit: ['.bbbbbaaa.', '.ddd..ddd.'] };
export type Pose = 'a' | 'b' | 'c' | 'sit' | 'work1' | 'work2';
export const figure = (suit: string, pose: Pose, face: 1 | -1, load: string | null, sick: boolean) => keep(`p|${suit}|${pose}|${face}|${load}|${sick}`, () => {
  const c = rgb(SUIT[suit]), map: Record<string, RGB> = { b: c, a: shade(c, 0.74), l: shade(c, 1.35), p: shade(c, 0.62), v: rgb('#2A2F35'), g: rgb(sick ? '#B5E36A' : '#8FD3E0'), d: rgb('#4B4A4C') }, p = new Pix(20, 19, 4, 4);
  [...BODY, ...LEGS[pose === 'work1' ? 'a' : pose === 'work2' ? 'c' : pose]].forEach((r, y) => [...r].forEach((q, x) => { if (map[q]) p.set(face > 0 ? x : 9 - x, y, map[q]); }));
  const f = (x: number, w: number) => (face > 0 ? x : 10 - x - w);
  p.outline();
  const thing = (x: number, y: number, w: number, h: number, q: RGB) => { p.rect(f(x - 1, w + 2), y - 1, w + 2, h + 2, INK); p.rect(f(x, w), y, w, h, q); p.rect(f(x, w), y, w, 1, shade(q, 1.35)); };
  if (load) thing(7, 6, 5, 4, rgb(load));
  if (pose === 'work1') { p.rect(f(9, 1), 0, 1, 6, INK); p.rect(f(8, 3), 0, 3, 2, rgb('#9AA2A6')); }
  if (pose === 'work2') { p.rect(f(8, 4), 9, 4, 1, INK); p.rect(f(11, 2), 8, 2, 3, rgb('#9AA2A6')); }
  return p.done();
});
export const FIG = { ox: 9, oy: 17 };
export function diamond(color: string, line: boolean) {
  return keep(`d|${color}|${line}`, () => { const c = rgb(color), p = new Pix(34, 18, 17, 9); for (let r = 0; r < 16; r++) { const n = (Math.min(r, 15 - r) + 1) * 2; if (line) { p.rect(-n, r - 8, 2, 1, c); p.rect(n - 2, r - 8, 2, 1, c); } else p.rect(-n, r - 8, n * 2, 1, c); } return p.done(); });
}
