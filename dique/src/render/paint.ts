/**
 * A tiny pixel sculptor. Shapes are given in units (16 per tile, 1 unit of height = 1 pixel) and land on a
 * z-buffer, so they can be listed in any order. The same shapes serve the isometric camera and the one from above.
 */
import { hash, noise } from '../sim/rng.ts';
import type { View } from './camera.ts';

export type RGB = readonly [number, number, number];
export const INK: RGB = [38, 36, 38];
export const rgb = (h: string): RGB => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)];
export const shade = (c: RGB, k: number): RGB => (k >= 1 ? [c[0] + (255 - c[0]) * (k - 1), c[1] + (255 - c[1]) * (k - 1), c[2] + (255 - c[2]) * (k - 1)] : [c[0] * k, c[1] * k, c[2] * k]);
export const mix = (a: RGB, b: RGB, t: number): RGB => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t];
export function canvas(w: number, h: number) { const c = document.createElement('canvas'); c.width = Math.max(1, w); c.height = Math.max(1, h); return c; }

/** Something drawn flat on a wall: L is the face looking left on screen, R the one looking right. */
export interface Mark { f: 'L' | 'R'; a: number; z: number; w: number; h: number; c: RGB; rim?: RGB; lit?: RGB; round?: boolean; kind?: 'hazard' | 'slats' | 'visor' }
export interface Shape {
  u: number; v: number; z: number; w: number; d: number; h: number; c: RGB; r?: number; marks?: Mark[];
  /** Extra height at a point, for slopes. */ rise?: (u: number, v: number) => number;
  /** Only this thick, hanging in the air. */ thin?: number;
  top?: (u: number, v: number) => RGB | null; side?: (a: number, z: number, right: boolean) => RGB | null;
  /** Wear: rust, seams and stains. */ worn?: number; ins?: (u: number, v: number) => boolean; lit?: RGB;
}
export interface Sprite { img: HTMLCanvasElement; lit: HTMLCanvasElement | null; ox: number; oy: number; mask: Uint8Array }
const LEAF = [rgb('#4C7038'), rgb('#6B9246'), rgb('#8DB257'), rgb('#A9C968')];
export const GREENS = LEAF;

export class Painter {
  w: number; h: number; ox: number; oy: number; px: Uint8ClampedArray; deep: Float32Array; ids: Uint16Array; glow: Uint8ClampedArray; id = 0; any = false; iso: boolean; seed = 1;
  constructor(view: View, tw: number, th: number, up: number) {
    this.iso = view === 'iso';
    this.w = this.iso ? (tw + th) * 16 + 40 : tw * 16 + 40; this.h = this.iso ? (tw + th) * 8 + up + 32 : th * 16 + 40;
    this.ox = this.iso ? th * 16 + 20 : 20; this.oy = this.iso ? up + 16 : 20;
    const n = this.w * this.h; this.px = new Uint8ClampedArray(n * 4); this.glow = new Uint8ClampedArray(n * 4); this.deep = new Float32Array(n).fill(-1e9); this.ids = new Uint16Array(n);
  }
  rnd() { this.seed++; return hash(this.seed, 77, 13); }
  private dot(x: number, y: number, k: number, c: RGB, lit?: RGB) {
    x += this.ox; y += this.oy; if (x < 0 || y < 0 || x >= this.w || y >= this.h) return;
    const i = y * this.w + x; if (this.deep[i] > k) return;
    this.deep[i] = k; this.ids[i] = this.id; const j = i * 4;
    this.px[j] = c[0]; this.px[j + 1] = c[1]; this.px[j + 2] = c[2]; this.px[j + 3] = 255;
    if (lit) { this.glow[j] = lit[0]; this.glow[j + 1] = lit[1]; this.glow[j + 2] = lit[2]; this.glow[j + 3] = 255; this.any = true; } else this.glow[j + 3] = 0;
  }
  /** One speck at a point in space. */
  put(u: number, v: number, z: number, c: RGB, bias = 0, lit?: RGB) { if (this.iso) this.dot(Math.round(u - v), Math.floor((u + v) / 2 - z), u + v + z + bias, c, lit); else this.dot(Math.round(u), Math.round(v), z + bias, c, lit); }
  add(s: Shape) {
    this.id++;
    const { u, v, w, d, c } = s, r = Math.min(s.r ?? 0, w / 2, d / 2), worn = s.worn ?? 0, sd = this.id * 13;
    const inside = s.ins ?? ((a: number, b: number) => { if (a < 0 || b < 0 || a >= w || b >= d) return false; const x = Math.max(r - a - 0.5, a + 0.5 - (w - r), 0), y = Math.max(r - b - 0.5, b + 0.5 - (d - r), 0); return x * x + y * y <= r * r + 0.3; });
    for (let b = 0; b < d; b++) for (let a = 0; a < w; a++) {
      if (!inside(a, b)) continue;
      const top = Math.round(s.z + s.h + (s.rise?.(a, b) ?? 0)), base = s.thin !== undefined ? top - s.thin : s.z, right = !inside(a + 1, b), left = !inside(a, b + 1);
      const rim = right || left || !inside(a - 1, b) || !inside(a, b - 1);
      if (this.iso) {
        const x = u + a - v - b, y = Math.floor((u + a + v + b) / 2), k = u + a + v + b;
        if (right || left) {
          const cu = a + 0.5 > w - r ? a + 0.5 - (w - r) : 0, cv = b + 0.5 > d - r ? b + 0.5 - (d - r) : 0, turn = cu + cv > 0.1 && r > 0 && cu > 0 && cv > 0 ? cu / (cu + cv) : right && !left ? 1 : left && !right ? 0 : 0.5;
          const light = turn < 0.25 ? 0.93 : turn < 0.6 ? 0.86 : turn < 0.85 ? 0.76 : 0.68, R = turn > 0.5, al = R ? d - 1 - b : a;
          for (let z = base; z < top; z++) {
            let q: RGB | null = s.side?.(al, z - s.z, R) ?? null, lit: RGB | undefined;
            if (!q) {
              q = shade(c, light);
              if (worn) { const n = hash(al >> 1, (z + sd) >> 1, sd); if (z - base < 2) q = shade(q, 0.82); if (n < worn * 0.05) q = shade(q, 0.86); if (hash(al >> 2, sd, 5) < worn * 0.16 && z > top - 3 - hash(al, sd, 6) * 9) q = mix(q, [150, 92, 58], 0.35); }
              if (z >= top - 1) q = shade(q, 1.35);
            }
            for (const m of s.marks ?? []) if ((m.f === 'R') === R) {
              const x2 = al - m.a, y2 = z - s.z - m.z; if (x2 < 0 || y2 < 0 || x2 >= m.w || y2 >= m.h) continue;
              const ex = x2 === 0 || x2 === m.w - 1, ey = y2 === 0 || y2 === m.h - 1; if (m.round && ex && ey) continue;
              const g = R ? 0.8 : 1;
              q = m.rim && (ex || ey) ? shade(m.rim, g) : m.kind === 'hazard' ? ((x2 + y2) % 6 < 3 ? shade(rgb('#E8B023'), g) : rgb('#33302E')) : m.kind === 'slats' ? shade(m.c, (y2 % 2 ? 0.8 : 1) * g) : m.kind === 'visor' && (x2 + y2 === m.h || x2 + y2 === m.h + 1) ? rgb('#6E94A4') : shade(m.c, g);
              lit = m.lit && !(m.rim && (ex || ey)) ? m.lit : undefined;
            }
            this.dot(x, y - z, k + z, q, lit); this.dot(x + 1, y - z, k + z, q, lit);
          }
        }
        let t = s.top?.(a, b) ?? null; if (!t) t = rim ? shade(c, 1.45) : shade(c, worn && hash((u + a) >> 1, (v + b) >> 1, sd) < worn * 0.08 ? 0.95 : 1.06);
        this.dot(x, y - top, k + top, t, s.lit); this.dot(x + 1, y - top, k + top, t, s.lit);
      } else {
        const t = s.top?.(a, b) ?? (right || left ? shade(c, 0.72) : rim ? shade(c, 1.4) : shade(c, 1.04)); this.dot(u + a, v + b, top, t, s.lit);
      }
    }
    return this;
  }
  /** A clump of leaves. */
  leaves(u: number, v: number, z: number, r: number, pal: readonly RGB[] = LEAF, squash = 0.9) {
    this.id++;
    const x0 = this.iso ? u - v : u, y0 = this.iso ? (u + v) / 2 - z : v, k = this.iso ? u + v + z : z + r;
    for (let y = -Math.ceil(r); y <= r; y++) for (let x = -Math.ceil(r); x <= r; x++) {
      const q = (x * x + (y / squash) * (y / squash)) / (r * r), n = hash(Math.round(x0 + x), Math.round(y0 + y), this.id); if (q > 1 - n * 0.28) continue;
      // Light comes from the upper left; clumps two pixels wide read as leaves.
      const l = -(x * 0.5 + y) / r + hash(Math.round(x0 + x) >> 1, Math.round(y0 + y) >> 1, this.id) * 1.1 - 0.35;
      this.dot(Math.round(x0 + x), Math.round(y0 + y), k + r * (1 - q), pal[l > 0.75 ? 3 : l > 0.25 ? 2 : l > -0.35 ? 1 : 0]);
    }
  }
  /** Ivy along the edge of a roof, hanging down the two walls in sight. */
  ivy(s: { u: number; v: number; z: number; w: number; d: number; h: number }, amount: number) {
    if (amount <= 0) return;
    const t = s.z + s.h;
    for (const R of [false, true]) for (let a = 1; a < (R ? s.d : s.w) - 1; a++) {
      if (hash(a >> 2, this.id, R ? 3 : 4) > amount) continue;
      const n = Math.round(2 + hash(a, this.id, 9) * s.h * 0.85 * amount), u = R ? s.u + s.w : s.u + a, v = R ? s.v + s.d - a : s.v + s.d;
      for (let z = 0; z < n; z++) if (hash(a, z, 21) > z / n - 0.35) this.put(u, v, t - z, LEAF[hash(a, z, 8) > 0.7 ? 3 : hash(a, z, 8) > 0.35 ? 2 : R ? 0 : 1], 2);
      if (a % 5 === 0) this.leaves(u, v, t, 2.6);
    }
  }
  /** Tints what is already painted. `how` gets where each speck is, 0 to 1 across and down from the top, and says how much; it comes out in blotches. */
  stain(how: (x: number, y: number) => number, c: RGB) {
    const { w, h, px } = this; let y0 = h, y1 = 0; for (let i = 3; i < px.length; i += 4) if (px[i]) { const y = ((i >> 2) / w) | 0; if (y < y0) y0 = y; if (y > y1) y1 = y; }
    for (let i = 0; i < w * h; i++) if (px[i * 4 + 3]) { const x = i % w, y = (i / w) | 0, k = how(x / w, (y - y0) / Math.max(1, y1 - y0)) * (0.55 + 0.45 * noise(x / 7, y / 9, 41)); for (let j = 0; j < 3; j++) px[i * 4 + j] += (c[j] - px[i * 4 + j]) * k; }
  }
  line(u0: number, v0: number, z0: number, u1: number, v1: number, z1: number, c: RGB, thick = 1) {
    this.id++; const n = Math.ceil(Math.max(Math.abs(u1 - u0) + Math.abs(v1 - v0), Math.abs(z1 - z0), 1));
    for (let i = 0; i <= n; i++) { const t = i / n, u = u0 + (u1 - u0) * t, v = v0 + (v1 - v0) * t, z = z0 + (z1 - z0) * t; for (let k = 0; k < thick; k++) this.put(u, v, z + k, k ? c : shade(c, 0.8), 1); }
  }
  /** Inks the outline and the edges between parts, crops and hands it over. */
  done(ink = true): Sprite {
    const { w, h, px, deep, ids } = this, src = px.slice(), on = (i: number) => src[i * 4 + 3] > 0;
    let x0 = w, y0 = h, x1 = 0, y1 = 0;
    for (let y = 1; y < h - 1; y++) for (let x = 1; x < w - 1; x++) {
      const i = y * w + x, j = i * 4;
      if (!on(i)) { if (!ink || !(on(i - 1) || on(i + 1) || on(i - w) || on(i + w))) continue; px[j] = INK[0]; px[j + 1] = INK[1]; px[j + 2] = INK[2]; px[j + 3] = 255; }
      else if (ink) for (const n of [i - 1, i + 1, i - w, i + w]) if (on(n) && ids[n] !== ids[i] && deep[n] - deep[i] > 2.5) { px[j] = src[j] * 0.45; px[j + 1] = src[j + 1] * 0.45; px[j + 2] = src[j + 2] * 0.47; this.glow[j + 3] = 0; break; }
      if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
    }
    const W = Math.max(1, x1 - x0 + 1), H = Math.max(1, y1 - y0 + 1), out = (d: Uint8ClampedArray) => { const c = canvas(W, H), g = c.getContext('2d')!, im = g.createImageData(W, H); for (let y = 0; y < H; y++) im.data.set(d.subarray(((y + y0) * w + x0) * 4, ((y + y0) * w + x0 + W) * 4), y * W * 4); g.putImageData(im, 0, 0); return c; };
    const mask = new Uint8Array(W * H); for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) mask[y * W + x] = +(px[((y + y0) * w + x + x0) * 4 + 3] > 0);
    return { img: out(px), lit: this.any ? out(this.glow) : null, ox: this.ox - x0, oy: this.oy - y0, mask };
  }
}
const cache = new Map<string, Sprite>();
export function sprite(key: string, view: View, tw: number, th: number, up: number, make: (p: Painter) => void): Sprite {
  const k = `${view}|${key}`, old = cache.get(k); if (old) return old;
  const p = new Painter(view, tw, th, up); make(p); const s = p.done();
  if (cache.size > 1200) cache.clear();
  cache.set(k, s); return s;
}
