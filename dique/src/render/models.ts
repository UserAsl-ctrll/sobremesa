/** What everything looks like. A building is a few rounded modules plus what hangs from them. 16 units per tile. */
import { GREENS, rgb, shade, type Mark, type Painter as P, type RGB } from './paint.ts';

export const C = { white: rgb('#ECE8DC'), amber: rgb('#EFA522'), orange: rgb('#E4602A'), conc: rgb('#B9B3A6'), raw: rgb('#C6BFB0'), slate: rgb('#565C62'), dark: rgb('#2D3238'), wood: rgb('#9C6B41'), wood2: rgb('#7E5433'), sun: rgb('#27406B'), sun2: rgb('#3C5F96'), line: rgb('#B8C6D6'), water: rgb('#4FB4BE'), rust: rgb('#9A5A38'), soil: rgb('#6B4A33'), red: rgb('#C8413A'), glow: rgb('#FFDF94'), metal: rgb('#9AA2A6'), hull: rgb('#DDD8CC') };
export const visor = (f: 'L' | 'R', a: number, z: number, w = 13): Mark => ({ f, a, z, w, h: 6, c: C.dark, rim: rgb('#8F8B82'), lit: C.glow, round: true, kind: 'visor' });
export const door = (f: 'L' | 'R', a: number, z = 0): Mark => ({ f, a, z, w: 8, h: 12, c: rgb('#4E5F70'), rim: rgb('#7D7A74'), round: true });
export const port = (f: 'L' | 'R', a: number, z: number): Mark => ({ f, a, z, w: 4, h: 5, c: C.dark, rim: rgb('#8F8B82'), lit: C.glow });
export const vent = (f: 'L' | 'R', a: number, z: number, w = 6): Mark => ({ f, a, z, w, h: 5, c: C.slate, kind: 'slats' });
export const hazard = (f: 'L' | 'R', a: number, z: number, w: number, h = 3): Mark => ({ f, a, z, w, h, c: C.amber, kind: 'hazard' });
export const bay = (f: 'L' | 'R', a: number, w: number, h = 13): Mark => ({ f, a, z: 0, w, h, c: rgb('#3B332E'), rim: rgb('#6E6962'), lit: rgb('#D9A860'), round: true });

export const box = (p: P, u: number, v: number, z: number, w: number, d: number, h: number, c: RGB, marks: Mark[] = [], r = 5, worn = 1) => { p.add({ u, v, z, w, d, h, c, r, marks, worn }); return { u, v, z, w, d, h }; };
/** Tilted panels on a frame, facing the viewer's left. */
export function solar(p: P, u: number, v: number, z: number, w: number, d: number, tilt = 5) {
  for (const [a, b] of [[1, 1], [w - 2, 1], [1, d - 2], [w - 2, d - 2]]) p.add({ u: u + a, v: v + b, z, w: 1, d: 1, h: Math.max(1, 2 + tilt * (1 - b / d)), c: C.slate });
  p.add({ u, v, z: z + 2, w, d, h: 0, c: C.sun, thin: 2, rise: (_a, b) => tilt * (1 - b / d), side: () => rgb('#B9BDC0'), top: (a, b) => (a === 0 || b === 0 || a === w - 1 || b === d - 1 ? C.line : a % 8 === 0 ? C.line : b % 6 === 0 ? rgb('#7E93AE') : (a % 8 === 4 || b % 3 === 0) ? shade(C.sun, 1.12) : (a + b) % 16 < 4 ? C.sun2 : C.sun) });
}
export function garden(p: P, u: number, v: number, z: number, w: number, d: number) {
  p.add({ u, v, z, w, d, h: 3, c: C.metal, r: 1, top: (a, b) => (a < 1 || b < 1 || a > w - 2 || b > d - 2 ? shade(C.metal, 1.3) : b % 5 < 2 ? shade(C.soil, 0.8) : C.soil) });
  for (let b = 3; b < d - 2; b += 5) for (let a = 3; a < w - 1; a += 4) p.leaves(u + a, v + b, z + 4, 2.4 + p.rnd() * 0.8);
}
/** What a building shows of its state: how strong its soil is and what grows in it. */
export interface Look { full?: number; crop?: string }
const LEAF: Record<string, RGB[]> = { potato: ['#3F6B34', '#557F3C', '#6B9447', '#86A85A'].map(rgb), beans: ['#5B9A4B', '#74B45C', '#92CB74', '#B4E08F'].map(rgb), sunflower: ['#4C7A35', '#5F8F3E', '#76A64A', '#8DB85A'].map(rgb) };
/** The beds of a field: dark soil when it is strong, pale and half empty when it is worn out. */
export function beds(p: P, u: number, v: number, z: number, w: number, d: number, { full = 0.7, crop = '' }: Look) {
  const base = full > 0.8 ? shade(C.soil, 0.75) : full > 0.5 ? C.soil : full > 0.2 ? rgb('#A9865A') : rgb('#CDB083');
  p.add({ u, v, z, w, d, h: 3, c: C.metal, r: 1, top: (a, b) => (a < 1 || b < 1 || a > w - 2 || b > d - 2 ? shade(C.metal, 1.3) : full < 0.5 && (a * 3 + b * 7) % 17 === 0 ? shade(base, 0.7) : b % 5 < 2 ? shade(base, 0.8) : base) });
  for (let b = 3; b < d - 2; b += 5) for (let a = 3; a < w - 1; a += 4) {
    const r = p.rnd(); if (r > 0.45 + full * 0.75) continue;
    const x = u + a, y = v + b, size = (1.5 + full + p.rnd() * 0.8) * (crop === 'sunflower' ? 0.75 : 1); p.leaves(x, y, z + 4, size, LEAF[crop]);
    if (crop === 'potato' && r < 0.4) p.put(x, y, z + 7, rgb('#F4EEF8')); if (crop === 'beans') for (let k = 0; k < 7; k++) p.put(x, y, z + 4 + k, k % 3 ? rgb('#8E6B3E') : rgb('#E8F2C0'));
    if (crop === 'sunflower') { for (let k = 0; k < 6; k++) p.put(x, y, z + 4 + k, rgb('#5F8F3E')); for (const [i, k] of [[-1, 0], [1, 0], [0, 1], [0, -1], [-1, 1], [1, 1], [-1, -1], [1, -1]]) p.put(x + i * 0.5, y - i * 0.5, z + 11 + k, rgb('#F7C62E')); p.put(x, y, z + 11, rgb('#6A3F1E')); }
  }
}
export const crate = (p: P, u: number, v: number, z: number, s = 6) => p.add({ u, v, z, w: s, d: s, h: s, c: C.wood, side: (a, y, r) => shade(a === 0 || a === s - 1 || y === 0 || y === s - 1 || a === y ? C.wood2 : C.wood, r ? 0.75 : 1), top: (a, b) => (a === 0 || b === 0 || a === s - 1 || b === s - 1 || a === b ? C.wood2 : shade(C.wood, 1.2)) });
export const barrel = (p: P, u: number, v: number, c: RGB, z = 0) => p.add({ u, v, z, w: 5, d: 5, h: 7, c, r: 2.5, side: (_a, y, r) => (y === 2 || y === 5 ? shade(c, r ? 0.5 : 0.7) : null) });
export const unit = (p: P, u: number, v: number, z = 0, c = C.metal) => { p.add({ u, v, z, w: 7, d: 6, h: 7, c, r: 1, marks: [vent('L', 1, 1, 5)] }); };
export const mast = (p: P, u: number, v: number, z: number, h: number) => p.add({ u, v, z, w: 1, d: 1, h, c: C.metal });
const pipe = (p: P, pts: number[][], c: RGB) => { for (let i = 1; i < pts.length; i++) p.line(pts[i - 1][0], pts[i - 1][1], pts[i - 1][2], pts[i][0], pts[i][1], pts[i][2], c, 3); };
export const awning = (p: P, u: number, v: number, w: number, c: RGB) => { p.add({ u, v, z: 12, w, d: 7, h: 0, c, thin: 2, rise: (_a, b) => -b * 0.5, top: (a) => (a % 6 < 3 ? c : C.white), side: (a) => (a % 6 < 3 ? c : C.white) }); for (const a of [0, w - 1]) p.add({ u: u + a, v: v + 6, z: 0, w: 1, d: 1, h: 10, c: C.wood2 }); };
type Part = { u: number; v: number; z: number; w: number; d: number; h: number };

/** Those made of rounded modules. Each gives back the parts that ivy can climb. The rest are in blocks.ts. */
export type Module = 'hall' | 'pump' | 'purifier' | 'greenhouse' | 'clinic' | 'solar' | 'turbine' | 'generator' | 'dock';
const make: Record<Module, (p: P, look: Look) => Part[]> = {
  hall: (p) => { const a = box(p, 3, 3, 0, 32, 40, 22, C.white, [visor('L', 5, 12, 18), door('L', 20), port('R', 8, 12), vent('R', 28, 4)], 7), b = box(p, 6, 6, 22, 24, 26, 16, C.white, [visor('L', 4, 6, 16), visor('R', 6, 6, 14)], 6), c = box(p, 34, 14, 0, 12, 28, 16, C.orange, [door('L', 2), visor('R', 5, 7, 14)], 4); solar(p, 35, 17, 16, 10, 20, 4); garden(p, 14, 12, 38, 14, 16); unit(p, 40, 6); mast(p, 8, 26, 38, 14); p.add({ u: 9, v: 26, z: 47, w: 7, d: 1, h: 5, c: C.amber }); return [a, b, c]; },
  pump: (p) => { p.add({ u: 1, v: 3, z: 0, w: 30, d: 27, h: 3, c: C.conc, r: 2, worn: 2 }); const a = box(p, 4, 9, 3, 12, 17, 16, C.white, [door('L', 2), port('R', 6, 8)], 4); p.add({ u: 20, v: 10, z: 3, w: 9, d: 9, h: 13, c: C.water, r: 4.5, side: (_a, z) => (z % 5 === 0 ? shade(C.water, 0.6) : null) }); pipe(p, [[24, 20, 6], [24, 27, 6], [10, 27, 6]], C.water); pipe(p, [[24, 10, 8], [24, -3, 8], [24, -3, -4]], C.water); return [a]; },
  purifier: (p) => { p.add({ u: 1, v: 1, z: 0, w: 30, d: 30, h: 2, c: C.conc, r: 2, worn: 2 }); const tank = (u: number, v: number) => p.add({ u, v, z: 2, w: 13, d: 13, h: 11, c: C.white, r: 6.5, worn: 1, top: (a, b) => ((a - 6) ** 2 + (b - 6) ** 2 < 25 ? (a + b * 2) % 9 < 2 ? shade(C.water, 1.5) : C.water : null) }); tank(3, 2); tank(17, 2); const a = box(p, 4, 17, 2, 24, 12, 15, C.amber, [door('L', 8), visor('R', 1, 7, 9), port('L', 18, 6)], 4); pipe(p, [[9, 15, 5], [9, 19, 5]], C.water); return [a]; },
  greenhouse: (p, look) => { const W = 44, D = 26; p.add({ u: 2, v: 3, z: 0, w: W, d: D, h: 5, c: C.white, r: 3, worn: 1, marks: [hazard('L', 4, 0, 10, 2)] }); beds(p, 5, 6, 5, W - 6, D - 6, look); const g = rgb('#CFE6DF'); for (const a of [2, 16, 30, W + 1]) { for (const v of [3, D + 2]) p.add({ u: a, v, z: 5, w: 1, d: 1, h: 11, c: g }); p.line(a, 3, 16, a, 16, 21, g); p.line(a, 16, 21, a, D + 2, 16, g); } for (const v of [3, D + 2]) p.line(2, v, 16, W + 1, v, 16, g); p.line(2, 16, 21, W + 1, 16, 21, g); return [{ u: 2, v: 3, z: 0, w: W, d: D, h: 5 }]; },
  clinic: (p) => { const a = box(p, 2, 2, 0, 27, 27, 24, C.white, [visor('L', 4, 15, 18), door('L', 9), visor('R', 5, 15, 15), port('R', 9, 5)], 7); p.add({ u: 9, v: 9, z: 24, w: 13, d: 13, h: 1, c: C.white, top: (x, y) => ((x > 4 && x < 8 && y > 0 && y < 12) || (y > 4 && y < 8 && x > 0 && x < 12) ? C.red : null) }); p.add({ u: 13, v: 29, z: 13, w: 7, d: 0.6, h: 7, c: C.red, r: 0 }); unit(p, 5, 6, 24); return [a]; },
  solar: (p) => { for (const v of [1, 16]) solar(p, 1, v, 0, 30, 13, 7); p.leaves(3, 29, 1, 2.4); p.leaves(29, 15, 1, 2); return []; },
  turbine: (p) => { p.add({ u: 4, v: 4, z: 0, w: 8, d: 8, h: 4, c: C.conc, r: 2, worn: 2 }); p.add({ u: 7, v: 7, z: 4, w: 2, d: 2, h: 34, c: C.white }); p.add({ u: 6, v: 7, z: 38, w: 4, d: 3, h: 3, c: C.white, r: 1 }); return []; },
  generator: (p) => { p.add({ u: 1, v: 1, z: 0, w: 30, d: 30, h: 2, c: C.conc, r: 2, worn: 2 }); const a = box(p, 3, 6, 2, 19, 19, 15, C.orange, [vent('L', 3, 4, 12), hazard('R', 2, 0, 15)], 4); p.add({ u: 24, v: 5, z: 2, w: 4, d: 4, h: 27, c: C.slate, r: 2 }); barrel(p, 24, 14, C.amber, 2); barrel(p, 24, 21, C.slate, 2); return [a]; },
  dock: (p) => { p.add({ u: 0, v: 0, z: 0, w: 32, d: 32, h: 1, c: C.raw, worn: 2, top: (a, b) => (a % 16 === 0 || b % 11 === 0 ? shade(C.raw, 0.75) : null) }); const a = box(p, 2, 3, 1, 15, 18, 14, C.orange, [bay('L', 3, 9, 11), port('R', 6, 6)], 4); solar(p, 3, 4, 15, 13, 15, 3); p.add({ u: 24, v: 5, z: 1, w: 3, d: 3, h: 26, c: C.amber }); p.add({ u: 20, v: 6, z: 26, w: 22, d: 1.5, h: 2, c: C.amber }); p.line(39, 6, 26, 39, 6, 14, C.dark); crate(p, 36, 4, 8, 6); crate(p, 5, 24, 1); crate(p, 12, 25, 1, 5); barrel(p, 24, 23, C.slate, 1); return [a]; },
};
const IVY: Partial<Record<Module, number>> = { pump: 0.12, clinic: 0.12, generator: 0.12, greenhouse: 0.25 };
export function building(p: P, k: Module, w: number, d: number, look: Look = {}) {
  const W = w * 16, D = d * 16; for (const q of make[k](p, look)) p.ivy(q, IVY[k] ?? 0.4);
  // Grass and stones at the foot, so nothing looks dropped from the sky.
  if (k !== 'dock' && k !== 'solar') for (let i = 0; i < W / 9; i++) { const f = p.rnd(); if (p.rnd() > 0.5) p.leaves(f * W, D - 3, 1, 2.6 + p.rnd() * 1.4); else p.leaves(W - 3, f * D, 1, 2.6 + p.rnd() * 1.4); }
}
/** Poles and planks around a work in progress, rising with it. */
export function scaffold(p: P, w: number, d: number, q: number, body = true) {
  const W = w * 16, H = d * 16, h = 14 + Math.round(q * 16);
  if (body) box(p, 3, 3, 0, W - 6, H - 6, Math.max(2, Math.round(q * 20)), C.raw, [], 5, 2);
  for (const [x, y] of [[0, 0], [W - 2, 0], [0, H - 2], [W - 2, H - 2], [W >> 1, H - 2], [W - 2, H >> 1]]) p.add({ u: x, v: y, z: 0, w: 1, d: 1, h: h + 4, c: C.wood });
  for (const z of [9, h]) { p.add({ u: 0, v: H - 3, z, w: W, d: 3, h: 1, c: C.wood }); p.add({ u: W - 3, v: 0, z, w: 3, d: H, h: 1, c: C.wood }); }
  p.line(1, H - 1, 0, W >> 1, H - 1, h, C.amber); crate(p, W - 9, H - 9, h + 1, 4);
}
const LEAVES = [GREENS, [rgb('#7E8A3A'), rgb('#A39C3F'), rgb('#C4B24C'), rgb('#D9C964')], [rgb('#8A4A24'), rgb('#B8672B'), rgb('#D98C36'), rgb('#EBAE4E')], [rgb('#7F948E'), rgb('#B7C6C6'), rgb('#DCE5E5'), rgb('#F6F9F8')]];
export function tree(p: P, n: number, season: number) {
  const pal = n % 4 === 3 && season !== 3 ? GREENS : LEAVES[season === 1 && n % 2 ? 0 : season];
  if (n < 5) { p.add({ u: 7, v: 7, z: 0, w: 3, d: 3, h: 14, c: C.wood2, r: 1 }); const k = 1 + (n % 3) * 0.12; for (const [a, b, z, r] of [[8, 8, 26, 12], [2, 9, 19, 9], [14, 6, 20, 9], [8, 14, 17, 9], [9, 6, 33, 8]]) p.leaves(a, b, z * k, r * k, pal); }
  else if (n < 7) { p.leaves(6, 7, 4, 6, pal); p.leaves(11, 9, 3, 5, pal); }
  else rock(p, n);
}
/** What is left of a tree when nothing has fed it for thirty years. */
export function snag(p: P, n: number) {
  const c = rgb('#6B5D50'), h = 16 + (n % 3) * 5; if (n > 4) { for (const [a, b] of [[4, 6], [9, 8], [12, 5]]) p.line(a, b, 0, a + (a % 3) - 1, b, 6, c); return; }
  p.add({ u: 7, v: 7, z: 0, w: 2, d: 2, h, c, r: 1 }); for (const [a, b, z, e] of [[2, 8, 10, 7], [14, 7, 12, 6], [8, 14, 8, 7], [9, 2, 14, 5]]) p.line(8, 8, z, a, b, z + e, c);
}
const GREY = [rgb('#5E5A55'), rgb('#7E7972'), rgb('#A09A8F'), rgb('#BDB7AA')];
export function rock(p: P, n: number) { p.leaves(8, 8, 3, 4 + (n % 3) * 1.5, GREY, 0.8); if (n % 2) p.leaves(12, 5, 2, 3.5, GREY, 0.8); p.leaves(5, 12, 0, 2); p.leaves(12, 12, 0, 1.8); }
export function cart(p: P, load: RGB | null) {
  for (const [a, b] of [[2, 3], [11, 3], [2, 11], [11, 11]]) p.add({ u: a, v: b, z: 0, w: 3, d: 2, h: 4, c: C.dark, r: 1 });
  p.add({ u: 0, v: 4, z: 3, w: 16, d: 8, h: 4, c: C.amber, r: 1, marks: [hazard('R', 0, 0, 8, 2)] }); p.add({ u: 11, v: 4, z: 7, w: 5, d: 8, h: 6, c: C.white, r: 1, marks: [{ f: 'R', a: 1, z: 2, w: 6, h: 3, c: C.dark, lit: C.glow }] });
  if (load) p.add({ u: 1, v: 5, z: 7, w: 9, d: 6, h: 5, c: load, r: 1 });
}
