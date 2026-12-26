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

/** One colour for each side, and one more for you. Children are the same, a head shorter. */
export const SUIT: Record<string, string> = { f0: '#7DB93A', f1: '#EE7A28', f2: '#C2456B', f3: '#4F86E0', mayor: '#9A4FD6' };
/** A capsule with a sunken visor and a pack: b body, a its shade, l its light, p pack, v visor, g glint. */
const BODY = ['....bbb...', '...lbbbb..', '..lbbbbbb.', '..lbvvvvv.', '.pbbvgvvv.', 'pplbvvvvv.', 'pplbbbbba.', 'pplbbbbba.', 'pplbbbbba.', '.pbbbbbaa.', '..bbbbaaa.'];
const LEGS: Record<string, string[]> = { a: ['..bb..aa..', '..dd..dd..'], b: ['.bb....aa.', '.dd....dd.'], c: ['...bbaa...', '...dddd...'], sit: ['.bbbbbaaa.', '.ddd..ddd.'] };
export type Pose = 'a' | 'b' | 'c' | 'sit' | 'work1' | 'work2';
export const figure = (suit: string, pose: Pose, face: 1 | -1, load: string | null, sick: boolean, kid = false) => keep(`p|${suit}|${pose}|${face}|${load}|${sick}|${kid}`, () => {
  const c = rgb(SUIT[suit]), map: Record<string, RGB> = { b: c, a: shade(c, 0.74), l: shade(c, 1.35), p: shade(c, 0.62), v: rgb('#2A2F35'), g: rgb(sick ? '#B5E36A' : '#8FD3E0'), d: rgb('#4B4A4C') }, p = new Pix(20, 19, 4, 4);
  const rows = [...(kid ? BODY.filter((_r, i) => i !== 1 && i !== 6 && i !== 7 && i !== 8) : BODY), ...LEGS[pose === 'work1' ? 'a' : pose === 'work2' ? 'c' : pose]], low = kid ? 4 : 0; rows.forEach((r, y) => [...r].forEach((q, x) => { if (map[q]) p.set(face > 0 ? x : 9 - x, y + low, map[q]); }));
  const f = (x: number, w: number) => (face > 0 ? x : 10 - x - w);
  p.outline();
  const thing = (x: number, y: number, w: number, h: number, q: RGB) => { p.rect(f(x - 1, w + 2), y - 1, w + 2, h + 2, INK); p.rect(f(x, w), y, w, h, q); p.rect(f(x, w), y, w, 1, shade(q, 1.35)); };
  if (load) thing(7, 6, 5, 4, rgb(load));
  if (pose === 'work1') { p.rect(f(9, 1), 0, 1, 6, INK); p.rect(f(8, 3), 0, 3, 2, rgb('#9AA2A6')); }
  if (pose === 'work2') { p.rect(f(8, 4), 9, 4, 1, INK); p.rect(f(11, 2), 8, 2, 3, rgb('#9AA2A6')); }
  return p.done();
});
export const FIG = { ox: 9, oy: 17 };
/** What they drive: a cargo bike, or a barrow that is pushed. The load goes in front, where it can be seen. */
export const ride = (kind: 'bike' | 'barrow', face: 1 | -1, load: string | null, turn: boolean) => keep(`r|${kind}|${face}|${load}|${turn}`, () => {
  const p = new Pix(38, 22, 14, 4), X = (x: number, w = 1) => (face > 0 ? x : 10 - x - w), at = (x: number, y: number, w: number, h: number, c: RGB) => p.rect(X(x, w), y, w, h, c), wheel = (x: number, y: number, r: number) => { for (let v = -r; v <= r; v++) for (let u = -r; u <= r; u++) { const d = Math.hypot(u, v); if (d < r + 0.4 && (d > r - 1 || u === 0 || v === 0)) p.set(X(x + u), y + v, d > r - 1 ? rgb('#3B3F45') : rgb(turn === (u === 0) ? '#C9C4B6' : '#8D8A80')); } }, box = (x: number, y: number, w: number, h: number) => { at(x, y, w, h, rgb('#B07A3A')); at(x, y, w, 1, rgb('#D09A55')); if (load) { at(x + 1, y - 3, w - 2, 3, rgb(load)); at(x + 1, y - 3, w - 2, 1, shade(rgb(load), 1.3)); } };
  if (kind === 'bike') { wheel(-3, 11, 3); wheel(17, 11, 3); at(-2, 9, 10, 1, rgb('#35B3A4')); at(6, 5, 1, 5, rgb('#35B3A4')); box(9, 5, 11, 5); } else { wheel(14, 11, 3); box(9, 5, 11, 4); at(5, 8, 5, 1, rgb('#7E5433')); } p.outline(); return p.done();
});
export const RIDE = { ox: 19, oy: 15 };
export function diamond(color: string, line: boolean) {
  return keep(`d|${color}|${line}`, () => { const c = rgb(color), p = new Pix(34, 18, 17, 9); for (let r = 0; r < 16; r++) { const n = (Math.min(r, 15 - r) + 1) * 2; if (line) { p.rect(-n, r - 8, 2, 1, c); p.rect(n - 2, r - 8, 2, 1, c); } else p.rect(-n, r - 8, n * 2, 1, c); } return p.done(); });
}
