/** People and test dummies: small enough to be drawn by hand, row by row. */
import type { View } from './camera.ts';
import { INK, canvas, rgb, shade, type RGB } from './paint.ts';

class Pix {
  d: Uint8ClampedArray; w: number; h: number; ox: number; oy: number;
  constructor(w: number, h: number, ox: number, oy: number) { this.w = w; this.h = h; this.ox = ox; this.oy = oy; this.d = new Uint8ClampedArray(w * h * 4); }
  set(x: number, y: number, c: RGB, a = 255) { x += this.ox; y += this.oy; if (x < 0 || y < 0 || x >= this.w || y >= this.h) return; const i = (y * this.w + x) * 4; this.d[i] = c[0]; this.d[i + 1] = c[1]; this.d[i + 2] = c[2]; this.d[i + 3] = a; }
  rect(x: number, y: number, w: number, h: number, c: RGB) { for (let v = y; v < y + h; v++) for (let u = x; u < x + w; u++) this.set(u, v, c); }
  outline() { const { w, h, d } = this, s = d.slice(), on = (x: number, y: number) => x >= 0 && y >= 0 && x < w && y < h && s[(y * w + x) * 4 + 3] > 0; for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (!on(x, y) && (on(x - 1, y) || on(x + 1, y) || on(x, y - 1) || on(x, y + 1))) { const i = (y * w + x) * 4; d[i] = INK[0]; d[i + 1] = INK[1]; d[i + 2] = INK[2]; d[i + 3] = 255; } }
  done() { const c = canvas(this.w, this.h), g = c.getContext('2d')!, i = g.createImageData(this.w, this.h); i.data.set(this.d); g.putImageData(i, 0, 0); return c; }
}
const cache = new Map<string, HTMLCanvasElement>();
const keep = (k: string, make: () => HTMLCanvasElement) => { let c = cache.get(k); if (!c) { c = make(); cache.set(k, c); } return c; };

export const SUIT: Record<string, string> = { haul: '#F2A900', build: '#F2A900', guard: '#E85D1A', work: '#EAEAE6', angry: '#4A525C' };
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
/** Seen from above: the helmet, the visor pointing where they go and the pack behind. */
export const crown = (suit: string, face: 1 | -1, load: string | null) => keep(`t|${suit}|${face}|${load}`, () => {
  const p = new Pix(18, 12, 4, 2), c = rgb(SUIT[suit]), f = (x: number, w: number) => (face > 0 ? x : 9 - x - w);
  p.rect(f(2, 6), 0, 6, 8, c); p.rect(f(1, 8), 1, 8, 6, c); p.rect(f(0, 2), 2, 2, 4, shade(c, 0.6)); p.rect(f(3, 3), 1, 3, 3, shade(c, 1.4)); p.rect(f(7, 2), 2, 2, 4, rgb('#2A2F35'));
  if (load) p.rect(f(9, 4), 2, 4, 4, rgb(load));
  p.outline(); return p.done();
});
/** Test dummies: bare wire shapes, on purpose. Whoever writes the real threat brings its own look. */
export const wire = (kind: string, frame: number, view: View) => keep(`w|${kind}|${frame}|${view}`, () => {
  const p = new Pix(28, 30, 14, 24), c = rgb(kind === 'Siege' ? '#FFF3D0' : '#FF4B3E'), r = kind === 'Swarm' ? 5 : 8, h = kind === 'Swarm' ? 9 : kind === 'Siege' ? 20 : 13, n = kind === 'Swarm' ? 3 : 4, tip = kind !== 'WallBreaker';
  const line = (x0: number, y0: number, x1: number, y1: number) => { const m = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0), 1); for (let i = 0; i <= m; i++) p.set(Math.round(x0 + ((x1 - x0) * i) / m), Math.round(y0 + ((y1 - y0) * i) / m), c); };
  const pt = (i: number, up: number): [number, number] => { const a = ((i + frame / 6) / n) * Math.PI * 2, k = up && tip ? 0.15 : 1; return [Math.cos(a) * r * k, Math.sin(a) * r * k * (view === 'iso' ? 0.5 : 1) - (view === 'iso' ? up : 0)]; };
  for (let i = 0; i < n; i++) { line(...pt(i, 0), ...pt(i + 1, 0)); line(...pt(i, 0), ...pt(i, h)); line(...pt(i, h), ...pt(i + 1, h)); }
  p.outline(); return p.done();
});
export function diamond(view: View, color: string, line: boolean) {
  return keep(`d|${view}|${color}|${line}`, () => { const c = rgb(color), p = new Pix(34, 18, 17, 9); if (view === 'iso') for (let r = 0; r < 16; r++) { const n = (Math.min(r, 15 - r) + 1) * 2; if (line) { p.rect(-n, r - 8, 2, 1, c); p.rect(n - 2, r - 8, 2, 1, c); } else p.rect(-n, r - 8, n * 2, 1, c); } else if (line) { p.rect(-8, -8, 16, 1, c); p.rect(-8, 7, 16, 1, c); p.rect(-8, -8, 1, 16, c); p.rect(7, -8, 1, 16, c); } else p.rect(-8, -8, 16, 16, c); return p.done(); });
}
