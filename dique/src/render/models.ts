/** What everything looks like. A building is a few rounded modules plus what hangs from them. 16 units per tile. */
import type { Kind } from '../sim/data.ts';
import { hash } from '../sim/rng.ts';
import { grown } from './drift.ts';
import { GREENS, Painter, mix, rgb, shade, type Mark, type RGB } from './paint.ts';

export const C = { white: rgb('#ECE8DC'), amber: rgb('#EFA522'), orange: rgb('#E4602A'), conc: rgb('#B9B3A6'), raw: rgb('#C6BFB0'), slate: rgb('#565C62'), dark: rgb('#2D3238'), wood: rgb('#9C6B41'), wood2: rgb('#7E5433'), sun: rgb('#27406B'), sun2: rgb('#3C5F96'), line: rgb('#B8C6D6'), water: rgb('#4FB4BE'), rust: rgb('#9A5A38'), soil: rgb('#6B4A33'), red: rgb('#C8413A'), glow: rgb('#FFDF94'), metal: rgb('#9AA2A6'), hull: rgb('#DDD8CC') };
type P = Painter;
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
/** What a building shows of its state: how full it is, or how strong its soil; what grows in it and whether it is dirty. */
export interface Look { full?: number; crop?: string; foul?: boolean }
const LEAF: Record<string, RGB[]> = { potato: ['#3F6B34', '#557F3C', '#6B9447', '#86A85A'].map(rgb), beans: ['#5B9A4B', '#74B45C', '#92CB74', '#B4E08F'].map(rgb), sunflower: ['#4C7A35', '#5F8F3E', '#76A64A', '#8DB85A'].map(rgb) };
/** The beds of a field: dark soil when it is strong, pale and half empty when it is worn out, purple stains when it is dirty. */
export function beds(p: P, u: number, v: number, z: number, w: number, d: number, { full = 0.7, crop = '', foul = false }: Look) {
  const base = full > 0.8 ? shade(C.soil, 0.75) : full > 0.5 ? C.soil : full > 0.2 ? rgb('#A9865A') : rgb('#CDB083'), bad = rgb('#8A4D9C');
  p.add({ u, v, z, w, d, h: 3, c: C.metal, r: 1, top: (a, b) => (a < 1 || b < 1 || a > w - 2 || b > d - 2 ? shade(C.metal, 1.3) : foul && (a * 7 + b * 5) % 11 < 4 ? bad : full < 0.5 && (a * 3 + b * 7) % 17 === 0 ? shade(base, 0.7) : b % 5 < 2 ? shade(base, 0.8) : base) });
  for (let b = 3; b < d - 2; b += 5) for (let a = 3; a < w - 1; a += 4) {
    const r = p.rnd(); if (r > 0.45 + full * 0.75) continue;
    const x = u + a, y = v + b, size = (1.5 + full + p.rnd() * 0.8) * (crop === 'sunflower' ? 0.75 : 1); p.leaves(x, y, z + 4, size, foul ? ['#6B5A4A', '#84705A', '#9C8A66', '#B0A070'].map(rgb) : LEAF[crop]);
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

/** Where blades turn and smoke comes out, for the renderer to animate. */
export interface Live { spin: number[][]; smoke: number[][]; drip: number[][] }
export const LIVE: Partial<Record<Kind, Live>> = {
  turbine: { spin: [[8, 8, 40]], smoke: [], drip: [] }, habitat: { spin: [], smoke: [], drip: [] }, generator: { spin: [], smoke: [[26, 7, 30]], drip: [] }, foundry: { spin: [], smoke: [[8, 6, 34]], drip: [] },
  bakery: { spin: [], smoke: [[8, 7, 27]], drip: [] }, mixer: { spin: [], smoke: [[10, 9, 32]], drip: [] }, pump: { spin: [], smoke: [], drip: [[16, 3, 8]] }, digester: { spin: [], smoke: [[26, 6, 24]], drip: [] },
};
/** Small turbine on the roof of what has been retrofitted. */
export const ROOF_MILL: Partial<Record<Kind, number[]>> = { habitat: [6, 5, 44], command: [8, 7, 56], clinic: [6, 5, 40], foundry: [26, 6, 34], warehouse: [44, 5, 32] };

const make: Record<Kind, (p: P, t: number, w: number, d: number, look: Look) => Part[]> = {
  command: (p, t) => { const a = box(p, 3, 3, 0, 32, 40, 22, C.white, [visor('L', 5, 12, 18), door('L', 20), port('R', 8, 12), vent('R', 28, 4)], 7), b = box(p, 6, 6, 22, 24, 26, 16, C.white, [visor('L', 4, 6, 16), visor('R', 6, 6, 14)], 6), c = box(p, 34, 14, 0, 12, 28, 16, C.orange, [door('L', 2), visor('R', 5, 7, 14)], 4); solar(p, 35, 17, 16, 10, 20, 4); if (t < 3) crate(p, 12, 12, 38); else garden(p, 14, 12, 38, 14, 16); unit(p, 40, 6); mast(p, 8, 26, 38, 14); p.add({ u: 9, v: 26, z: 47, w: 7, d: 1, h: 5, c: C.amber }); return [a, b, c]; },
  habitat: (p, t) => { const a = box(p, 2, 2, 0, 21, 27, t > 1 ? 34 : 22, C.white, t > 1 ? [visor('L', 3, 24, 14), visor('R', 5, 24, 15), door('L', 9), port('R', 6, 9), port('R', 16, 9), port('L', 3, 11)] : [door('L', 9), port('R', 7, 10)], 6), l = [a]; if (t > 1) l.push(box(p, 20, 9, 0, 10, 19, 17, C.orange, [visor('R', 4, 8, 11), vent('L', 2, 3)], 4)); if (t > 2) solar(p, 6, 6, 34, 15, 19, 6); else if (t > 1) { crate(p, 6, 8, 34); crate(p, 13, 10, 34, 5); unit(p, 7, 18, 34); } return l; },
  pump: (p, t) => { p.add({ u: 1, v: 3, z: 0, w: 30, d: 27, h: 3, c: C.conc, r: 2, worn: 2 }); const a = box(p, 4, 9, 3, 12, 17, 16, C.white, [door('L', 2), port('R', 6, 8)], 4); if (t > 2) solar(p, 4, 10, 19, 12, 14, 4); p.add({ u: 20, v: 10, z: 3, w: 9, d: 9, h: 13, c: C.water, r: 4.5, side: (_a, z) => (z % 5 === 0 ? shade(C.water, 0.6) : null) }); pipe(p, [[24, 20, 6], [24, 27, 6], [10, 27, 6]], C.water); pipe(p, [[24, 10, 8], [24, -3, 8], [24, -3, -4]], C.water); return [a]; },
  purifier: (p) => { p.add({ u: 1, v: 1, z: 0, w: 30, d: 30, h: 2, c: C.conc, r: 2, worn: 2 }); const tank = (u: number, v: number) => p.add({ u, v, z: 2, w: 13, d: 13, h: 11, c: C.white, r: 6.5, worn: 1, top: (a, b) => ((a - 6) ** 2 + (b - 6) ** 2 < 25 ? (a + b * 2) % 9 < 2 ? shade(C.water, 1.5) : C.water : null) }); tank(3, 2); tank(17, 2); const a = box(p, 4, 17, 2, 24, 12, 15, C.amber, [door('L', 8), visor('R', 1, 7, 9), port('L', 18, 6)], 4); pipe(p, [[9, 15, 5], [9, 19, 5]], C.water); return [a]; },
  greenhouse: (p, _t, _w, _d, look) => { const W = 44, D = 26; p.add({ u: 2, v: 3, z: 0, w: W, d: D, h: 5, c: C.white, r: 3, worn: 1, marks: [hazard('L', 4, 0, 10, 2)] }); beds(p, 5, 6, 5, W - 6, D - 6, look); const g = rgb('#CFE6DF'); for (const a of [2, 16, 30, W + 1]) { for (const v of [3, D + 2]) p.add({ u: a, v, z: 5, w: 1, d: 1, h: 11, c: g }); p.line(a, 3, 16, a, 16, 21, g); p.line(a, 16, 21, a, D + 2, 16, g); } for (const v of [3, D + 2]) p.line(2, v, 16, W + 1, v, 16, g); p.line(2, 16, 21, W + 1, 16, 21, g); return [{ u: 2, v: 3, z: 0, w: W, d: D, h: 5 }]; },
  bakery: (p, t) => { const a = box(p, 2, 2, 0, 28, 20, 19, C.amber, [bay('L', 9, 14), visor('R', 3, 10, 12), port('L', 2, 9)], 5); p.add({ u: 6, v: 5, z: 19, w: 4, d: 4, h: 8, c: C.slate, r: 2 }); if (t > 1) garden(p, 12, 4, 19, 15, 15); awning(p, 8, 22, 18, C.orange); crate(p, 3, 25, 0, 5); return [a]; },
  cistern: (p, t, _w, _d, { full = 0 }) => { p.add({ u: 1, v: 1, z: 0, w: 30, d: 30, h: 3, c: C.conc, r: 8, worn: 2 }); const h = 14 + t * 3, top = 3 + (h - 4) * full;
    p.add({ u: 4, v: 3, z: 3, w: 23, d: 23, h, c: C.white, r: 11.5, worn: 1, side: (_a, z, r) => (z === 1 || z === h - 2 ? shade(C.slate, r ? 0.8 : 1.1) : null) });
    p.add({ u: 7, v: 6, z: 3 + h, w: 17, d: 17, h: 1, c: C.slate, r: 8.5, top: (a, b) => ((a - 8) ** 2 + (b - 8) ** 2 < 46 ? (full > 0.1 ? ((a + b * 2) % 9 < 2 ? shade(C.water, 1.5) : C.water) : C.dark) : null) });
    p.add({ u: 13, v: 26, z: 3, w: 5, d: 1, h: h - 3, c: C.dark, thin: 1, side: (a, z) => (a === 0 || a === 4 ? C.slate : z < top - 3 ? shade(C.water, 1.25) : C.dark) });
    pipe(p, [[27, 14, h], [30, 14, h], [30, 14, 3]], C.metal); p.add({ u: 24, v: 25, z: 3, w: 6, d: 4, h: 4, c: C.conc, r: 1, top: (a, b) => (a > 0 && b > 0 && a < 5 && b < 3 ? C.water : null) }); return [{ u: 4, v: 3, z: 3, w: 23, d: 23, h }]; },
  depot: (p) => { p.add({ u: 1, v: 1, z: 0, w: 30, d: 30, h: 2, c: C.conc, r: 6, worn: 2 }); p.add({ u: 6, v: 4, z: 2, w: 19, d: 19, h: 20, c: C.water, r: 9.5, side: (_a, z, r) => (z % 7 === 0 ? shade(C.water, r ? 0.5 : 0.7) : null), worn: 1 }); p.add({ u: 9, v: 7, z: 22, w: 13, d: 13, h: 3, c: C.white, r: 6.5 }); p.add({ u: 6, v: 25, z: 2, w: 18, d: 4, h: 4, c: C.conc, r: 1, top: (a, b) => (a > 0 && b > 0 && a < 17 && b < 3 ? C.water : null) }); barrel(p, 26, 22, C.amber, 2); return [{ u: 6, v: 4, z: 2, w: 19, d: 19, h: 20 }]; },
  market: (p) => { p.add({ u: 1, v: 1, z: 0, w: 46, d: 30, h: 1, c: C.raw, r: 3, worn: 2 }); const a = box(p, 3, 3, 1, 18, 16, 18, C.amber, [door('L', 5), visor('R', 2, 9, 11)], 4); solar(p, 4, 4, 19, 16, 13, 4); for (const [u, c] of [[23, C.orange], [35, C.water]] as [number, RGB][]) { p.add({ u, v: 8, z: 1, w: 11, d: 6, h: 6, c: C.wood }); awning(p, u, 11, 11, c); p.leaves(u + 3, 12, 9, 2.2); p.leaves(u + 7, 12, 9, 2, [rgb('#A8432C'), rgb('#D3602F'), rgb('#EB8A3E'), rgb('#F5B25C')]); } crate(p, 4, 22, 1); crate(p, 11, 23, 1, 5); barrel(p, 40, 22, C.water, 1); return [a]; },
  clinic: (p, t) => { const a = box(p, 2, 2, 0, 27, 27, 24, C.white, [visor('L', 4, 15, 18), door('L', 9), visor('R', 5, 15, 15), port('R', 9, 5)], 7), cr = (z: number) => p.add({ u: 9, v: 9, z, w: 13, d: 13, h: 1, c: C.white, top: (x, y) => ((x > 4 && x < 8 && y > 0 && y < 12) || (y > 4 && y < 8 && x > 0 && x < 12) ? C.red : null) }); if (t > 2) solar(p, 14, 5, 24, 13, 20, 4); else cr(24); p.add({ u: 13, v: 29, z: 13, w: 7, d: 0.6, h: 7, c: C.red, r: 0 }); unit(p, 5, 6, 24); return [a]; },
  solar: (p) => { for (const v of [1, 16]) solar(p, 1, v, 0, 30, 13, 7); p.leaves(3, 29, 1, 2.4); p.leaves(29, 15, 1, 2); return []; },
  mill: (p) => { p.add({ u: 1, v: 2, z: 0, w: 14, d: 28, h: 3, c: C.conc, r: 2, worn: 2 }); for (const v of [5, 25]) { p.line(3, v, 3, 8, v, 19, C.wood2, 2); p.line(13, v, 3, 8, v, 19, C.wood2, 2); } p.add({ u: 7, v: 4, z: 19, w: 3, d: 24, h: 2, c: C.wood }); box(p, 3, 22, 3, 10, 8, 9, C.white, [vent('L', 2, 2)], 2); return []; },
  turbine: (p) => { p.add({ u: 4, v: 4, z: 0, w: 8, d: 8, h: 4, c: C.conc, r: 2, worn: 2 }); p.add({ u: 7, v: 7, z: 4, w: 2, d: 2, h: 34, c: C.white }); p.add({ u: 6, v: 7, z: 38, w: 4, d: 3, h: 3, c: C.white, r: 1 }); return []; },
  battery: (p) => { box(p, 2, 2, 0, 12, 12, 15, C.slate, [{ f: 'L', a: 3, z: 4, w: 2, h: 8, c: rgb('#9FD66E'), lit: rgb('#B9F08A') }, { f: 'L', a: 7, z: 4, w: 2, h: 8, c: rgb('#9FD66E'), lit: rgb('#B9F08A') }, hazard('R', 2, 0, 8)], 3); return []; },
  generator: (p) => { p.add({ u: 1, v: 1, z: 0, w: 30, d: 30, h: 2, c: C.conc, r: 2, worn: 2 }); const a = box(p, 3, 6, 2, 19, 19, 15, C.orange, [vent('L', 3, 4, 12), hazard('R', 2, 0, 15)], 4); p.add({ u: 24, v: 5, z: 2, w: 4, d: 4, h: 27, c: C.slate, r: 2 }); barrel(p, 24, 14, C.amber, 2); barrel(p, 24, 21, C.slate, 2); return [a]; },
  quarry: (p) => { const s = [rgb('#8C8780'), rgb('#A39D94'), rgb('#76716B')]; p.add({ u: 2, v: 2, z: 0, w: 13, d: 12, h: 15, c: s[1], r: 4, worn: 2, rise: (a, b) => -((a * 3 + b * 5) % 7) }); p.add({ u: 14, v: 3, z: 0, w: 9, d: 9, h: 9, c: s[0], r: 3, rise: (a, b) => -((a + b) % 5) }); p.add({ u: 24, v: 5, z: 0, w: 2, d: 2, h: 32, c: C.amber }); p.add({ u: 8, v: 5, z: 31, w: 22, d: 2, h: 2, c: C.amber }); p.line(11, 6, 31, 11, 6, 18, C.dark); p.add({ u: 21, v: 20, z: 0, w: 8, d: 8, h: 6, c: s[1], r: 3, rise: (a, b) => -Math.abs(a - 4) - Math.abs(b - 4) * 0.6 }); p.add({ u: 4, v: 20, z: 1, w: 12, d: 8, h: 6, c: C.rust, r: 1, marks: [hazard('L', 0, 0, 12)] }); return []; },
  scrapyard: (p) => { const a = box(p, 2, 2, 0, 14, 14, 15, C.orange, [bay('L', 2, 9, 11)], 4); p.add({ u: 18, v: 3, z: 0, w: 11, d: 8, h: 6, c: C.rust, r: 1, worn: 3 }); p.add({ u: 19, v: 4, z: 6, w: 8, d: 6, h: 5, c: C.slate, r: 1, worn: 3 }); p.add({ u: 19, v: 15, z: 0, w: 10, d: 13, h: 5, c: C.metal, r: 2, worn: 3 }); p.add({ u: 21, v: 18, z: 5, w: 6, d: 7, h: 4, c: rgb('#6D8FA6'), r: 2 }); barrel(p, 4, 20, C.slate); barrel(p, 10, 22, C.rust); return [a]; },
  mixer: (p) => { p.add({ u: 1, v: 1, z: 0, w: 30, d: 30, h: 2, c: C.conc, r: 2, worn: 2 }); p.add({ u: 4, v: 3, z: 2, w: 14, d: 14, h: 26, c: C.white, r: 7, worn: 2, side: (_a, z) => (z === 9 || z === 18 ? shade(C.white, 0.6) : null) }); p.add({ u: 7, v: 6, z: 28, w: 8, d: 8, h: 3, c: C.conc, r: 4 }); const a = box(p, 17, 7, 2, 13, 20, 16, C.amber, [visor('R', 4, 8, 12), door('L', 3)], 4); p.add({ u: 3, v: 20, z: 2, w: 12, d: 8, h: 4, c: C.raw, r: 3 }); return [a]; },
  foundry: (p, t) => { const a = box(p, 2, 3, 0, 28, 26, 19, C.orange, [bay('L', 4, 13), port('L', 21, 8), visor('R', 4, 10, 14), hazard('R', 3, 0, 12)], 5); p.add({ u: 6, v: 4, z: 19, w: 5, d: 5, h: 14, c: C.slate, r: 2.5 }); if (t > 2) solar(p, 13, 6, 19, 15, 20, 4); else { unit(p, 16, 7, 19); crate(p, 18, 16, 19); } return [a]; },
  cellfab: (p) => { const a = box(p, 2, 2, 0, 28, 28, 20, C.white, [visor('L', 5, 11, 18), door('L', 10), visor('R', 5, 11, 16), vent('R', 8, 3)], 6); solar(p, 5, 4, 20, 22, 11, 4); solar(p, 5, 16, 20, 22, 11, 4); return [a]; },
  digester: (p) => { p.add({ u: 1, v: 1, z: 0, w: 30, d: 30, h: 2, c: C.conc, r: 2, worn: 2 }); const g = rgb('#6E9A56'); p.add({ u: 3, v: 5, z: 2, w: 19, d: 19, h: 9, c: g, r: 9.5, worn: 1, rise: (a, b) => Math.sqrt(Math.max(0, 90 - (a - 9) ** 2 - (b - 9) ** 2)) * 0.8 }); p.add({ u: 24, v: 4, z: 2, w: 4, d: 4, h: 22, c: C.slate, r: 2 }); pipe(p, [[14, 24, 5], [27, 24, 5], [27, 10, 5]], C.amber); barrel(p, 4, 25, C.amber, 2); return [{ u: 3, v: 5, z: 2, w: 19, d: 19, h: 9 }]; },
  armory: (p) => { const a = box(p, 2, 2, 0, 28, 27, 17, rgb('#5E666D'), [bay('L', 9, 11), hazard('L', 1, 0, 7), visor('R', 5, 9, 14), hazard('R', 2, 0, 21)], 4); p.add({ u: 6, v: 6, z: 17, w: 14, d: 14, h: 6, c: C.orange, r: 3, marks: [vent('L', 3, 1, 8)] }); crate(p, 22, 8, 17, 5); return [a]; },
  warehouse: (p, t) => { const a = box(p, 2, 3, 0, 44, 25, 20, C.white, [bay('L', 5, 16, 15), bay('L', 24, 12, 13), visor('R', 5, 11, 13), hazard('L', 38, 0, 5)], 5); solar(p, 4, 5, 20, t > 1 ? 27 : 14, 20, 6); unit(p, 36, 8, 20, C.amber); crate(p, 9, 27, 0, 5); crate(p, 26, 27, 0, 4); return [a]; },
  dock: (p) => { p.add({ u: 0, v: 0, z: 0, w: 32, d: 32, h: 1, c: C.raw, worn: 2, top: (a, b) => (a % 16 === 0 || b % 11 === 0 ? shade(C.raw, 0.75) : null) }); const a = box(p, 2, 3, 1, 15, 18, 14, C.orange, [bay('L', 3, 9, 11), port('R', 6, 6)], 4); solar(p, 3, 4, 15, 13, 15, 3); p.add({ u: 24, v: 5, z: 1, w: 3, d: 3, h: 26, c: C.amber }); p.add({ u: 20, v: 6, z: 26, w: 22, d: 1.5, h: 2, c: C.amber }); p.line(39, 6, 26, 39, 6, 14, C.dark); crate(p, 36, 4, 8, 6); crate(p, 5, 24, 1); crate(p, 12, 25, 1, 5); barrel(p, 24, 23, C.slate, 1); return [a]; },
  tower: (p) => { box(p, 3, 3, 0, 10, 10, 34, C.conc, [port('L', 3, 14), port('R', 3, 22), hazard('L', 0, 0, 10)], 1, 2); p.add({ u: 0, v: 0, z: 34, w: 16, d: 16, h: 2, c: C.conc, r: 2 }); box(p, 1, 1, 36, 14, 14, 9, C.white, [{ f: 'L', a: 1, z: 2, w: 12, h: 5, c: rgb('#4A6674'), lit: C.glow }, { f: 'R', a: 1, z: 2, w: 12, h: 5, c: rgb('#4A6674'), lit: C.glow }], 2); p.add({ u: 0, v: 0, z: 45, w: 16, d: 16, h: 2, c: C.white, r: 3 }); mast(p, 8, 8, 47, 6); return []; },
  // A freighter that ran aground and broke in two: homes in the bridge, and the bow already half sold.
  wreck: (p) => {
    const W = 78, D = 26, red = rgb('#7E3B2C'), hull = rgb('#4A5A63'), deck = rgb('#8A5A41'), plate = (a: number, z: number, r: boolean): RGB | null => (z < 5 ? shade(red, r ? 0.75 : 1) : a % 11 === 0 || z === 11 ? shade(hull, 0.72) : hash(a >> 1, z >> 1, 6) < 0.13 ? shade(C.rust, r ? 0.75 : 1) : null);
    const bow = (a: number, b: number) => a >= 0 && b >= 0 && b < D && a < 34 - Math.max(0, Math.abs(b - 12) - 3) * 1.5;
    p.add({ u: 0, v: 3, z: 0, w: 38, d: D, h: 17, c: hull, r: 5, worn: 3, side: plate, top: (a, b) => (b < 2 || b > D - 3 || a < 2 ? null : a % 6 === 0 ? shade(deck, 0.7) : deck) });
    p.add({ u: 44, v: 2, z: 0, w: 34, d: D, h: 15, c: hull, ins: bow, worn: 3, rise: (a) => a * 0.16 - 2, side: plate, top: (a, b) => (b < 2 || b > D - 3 ? null : a < 9 ? (a % 3 === 0 ? C.metal : C.dark) : a % 6 === 0 ? shade(deck, 0.7) : deck) });
    for (const v of [8, 15, 22]) p.line(38, v, 8 + (v % 5), 43, v, 6, C.rust, 2);
    const a = box(p, 3, 6, 17, 15, 19, 20, C.white, [visor('L', 2, 13, 12), door('L', 4), visor('R', 3, 13, 14), port('R', 5, 5), port('R', 12, 5)], 3, 2); solar(p, 4, 8, 37, 13, 14, 4); p.add({ u: 19, v: 8, z: 17, w: 6, d: 6, h: 17, c: C.orange, r: 3, side: (_a, z) => (z > 11 && z < 14 ? C.white : null) });
    p.add({ u: 27, v: 7, z: 17, w: 9, d: 8, h: 7, c: C.amber, r: 1, worn: 2, marks: [door('L', 0)] }); p.add({ u: 26, v: 18, z: 17, w: 10, d: 8, h: 6, c: rgb('#3E7F8C'), r: 1, worn: 2 }); garden(p, 58, 9, 21, 14, 12);
    p.add({ u: 49, v: 12, z: 15, w: 2, d: 2, h: 32, c: C.amber }); p.line(50, 13, 46, 72, 13, 40, C.amber, 2); p.line(50, 13, 47, 40, 13, 42, C.amber, 2); p.line(70, 13, 40, 70, 13, 28, C.dark); p.add({ u: 67, v: 11, z: 24, w: 6, d: 5, h: 4, c: C.rust, worn: 3 });
    crate(p, 40, 28, 0, 5); crate(p, 46, 29, 0, 4); barrel(p, 34, 30, C.orange); barrel(p, 28, 31, C.slate); return [a];
  },
  // The last lamp still burning, with its people around it.
  lighthouse: (p) => {
    p.add({ u: 1, v: 1, z: 0, w: 46, d: 45, h: 3, c: C.conc, r: 9, worn: 2 }); const band = (_a: number, z: number, r: boolean): RGB | null => (Math.floor(z / 11) % 2 ? shade(C.red, r ? 0.72 : 1) : null);
    p.add({ u: 7, v: 6, z: 3, w: 18, d: 18, h: 6, c: C.conc, r: 8, worn: 2 }); p.add({ u: 9, v: 8, z: 9, w: 14, d: 14, h: 22, c: C.white, r: 7, side: band, worn: 1, marks: [door('L', 3)] }); p.add({ u: 10, v: 9, z: 31, w: 12, d: 12, h: 23, c: C.white, r: 6, side: (a, z, r) => band(a, z + 22, r), worn: 1 });
    p.add({ u: 7, v: 6, z: 54, w: 18, d: 18, h: 2, c: C.slate, r: 9 }); p.add({ u: 12, v: 11, z: 56, w: 8, d: 8, h: 9, c: C.glow, r: 4, side: (a) => (a % 4 === 0 ? C.dark : C.glow), marks: [{ f: 'L', a: 1, z: 1, w: 6, h: 7, c: C.glow, lit: C.glow }, { f: 'R', a: 1, z: 1, w: 6, h: 7, c: C.glow, lit: C.glow }] }); p.add({ u: 10, v: 9, z: 65, w: 12, d: 12, h: 4, c: C.red, r: 6, rise: (a, b) => Math.max(0, 5 - Math.hypot(a - 5.5, b - 5.5)) });
    const a = box(p, 27, 5, 3, 18, 16, 15, C.white, [door('L', 5), visor('R', 2, 7, 12), port('L', 13, 6)], 4), b = box(p, 5, 28, 3, 20, 15, 13, C.amber, [visor('L', 3, 6, 14), port('R', 5, 5)], 4); solar(p, 28, 6, 18, 16, 14, 5); solar(p, 6, 29, 16, 18, 13, 4); solar(p, 28, 27, 3, 17, 15, 7); crate(p, 26, 42, 3, 4); return [a, b];
  },
  // Houses on stilts around a smokehouse, with the nets out to dry.
  fishery: (p) => {
    p.add({ u: 1, v: 2, z: 0, w: 62, d: 44, h: 5, c: C.wood2, r: 2, thin: 2, top: (a, b) => (b % 4 === 0 ? shade(C.wood, 0.65) : shade(C.wood, 0.9 + hash(a >> 3, b >> 2, 4) * 0.25)) }); for (let u = 3; u < 62; u += 9) p.add({ u, v: 44, z: 0, w: 2, d: 2, h: 5, c: C.wood2 }); for (let v = 4; v < 44; v += 9) p.add({ u: 61, v, z: 0, w: 2, d: 2, h: 5, c: C.wood2 });
    const hut = (u: number, v: number, w: number, d: number, h: number, c: RGB, roof: RGB, m: Mark[]) => { p.add({ u, v, z: 5, w, d, h, c, r: 1, worn: 2, marks: m, side: (a) => (a % 4 === 0 ? shade(c, 0.78) : null) }); p.add({ u: u - 1, v: v - 1, z: 5 + h, w: w + 2, d: d + 2, h: 0, c: roof, thin: 2, rise: (_a, b) => (Math.min(b, d + 1 - b) * 0.75), top: (a, b) => (b % 3 === 0 ? shade(roof, 0.75) : a % 7 === 0 ? shade(roof, 0.86) : roof) }); return { u, v, z: 5, w, d, h }; };
    const a = hut(4, 5, 17, 14, 13, rgb('#5FA0A8'), rgb('#A5402F'), [door('L', 5), port('R', 5, 5)]), b = hut(25, 4, 15, 14, 12, C.white, rgb('#C7772E'), [door('L', 4), port('R', 5, 5)]), c = hut(45, 6, 15, 15, 15, C.orange, rgb('#6E6962'), [bay('L', 2, 10, 11), port('R', 5, 6)]);
    p.add({ u: 55, v: 9, z: 24, w: 3, d: 3, h: 10, c: C.slate, r: 1 });
    for (const u of [6, 18, 30]) p.add({ u, v: 34, z: 5, w: 1, d: 1, h: 14, c: C.wood2 }); for (let z = 8; z < 18; z++) for (let u = 7; u < 30; u++) if ((u + z) % 3 === 0 || (u - z + 60) % 4 === 0) p.put(u, 34, z + Math.round(Math.abs(((u - 6) % 12) - 6) * 0.4) - 2, rgb('#3E6F78'), 1);
    p.line(6, 34, 18, 30, 34, 18, C.wood2); for (let k = 0; k < 6; k++) p.add({ u: 38 + (k % 3) * 5, v: 30 + (k > 2 ? 6 : 0), z: 5, w: 4, d: 4, h: 4, c: k % 2 ? rgb('#8FB7C4') : C.wood, r: 1 }); barrel(p, 55, 28, C.water, 5); barrel(p, 55, 35, C.orange, 5); solar(p, 26, 5, 20, 13, 10, 3); return [a, b, c];
  },
  // The company's platform: no windows anyone can look out of, and a light that never goes off.
  platform: (p) => {
    const ice = rgb('#8FE3FF'), steel = rgb('#D9DEE6'), dark = rgb('#2E3442'), violet = rgb('#B9A6FF');
    p.add({ u: 0, v: 0, z: 0, w: 64, d: 64, h: 7, c: rgb('#8B93A1'), r: 10, worn: 1, side: (a, z) => (z === 5 ? ice : a % 9 === 0 ? dark : null), top: (a, b) => (a % 12 === 0 || b % 12 === 0 ? rgb('#7B8391') : null) });
    const slit = (f: 'L' | 'R', a: number, z: number, w: number): Mark => ({ f, a, z, w, h: 2, c: ice, lit: ice });
    p.add({ u: 6, v: 8, z: 7, w: 26, d: 26, h: 44, c: steel, r: 9, marks: [slit('L', 3, 8, 19), slit('L', 3, 18, 19), slit('L', 3, 28, 19), slit('R', 3, 8, 19), slit('R', 3, 18, 19), slit('R', 3, 28, 19)] });
    p.add({ u: 9, v: 11, z: 51, w: 20, d: 20, h: 26, c: C.white, r: 8, marks: [slit('L', 3, 6, 13), slit('L', 3, 15, 13), slit('R', 3, 6, 13), slit('R', 3, 15, 13)] });
    p.add({ u: 13, v: 15, z: 77, w: 12, d: 12, h: 3, c: dark, r: 6 }); p.add({ u: 15, v: 17, z: 80, w: 8, d: 8, h: 6, c: violet, r: 4, side: () => violet, marks: [{ f: 'L', a: 0, z: 0, w: 8, h: 6, c: violet, lit: violet }, { f: 'R', a: 0, z: 0, w: 8, h: 6, c: violet, lit: violet }] }); mast(p, 19, 21, 86, 8);
    const a = box(p, 38, 6, 7, 21, 24, 16, steel, [bay('L', 4, 12), slit('R', 3, 10, 17)], 6);
    p.add({ u: 36, v: 38, z: 7, w: 23, d: 21, h: 3, c: dark, r: 8, top: (x, y) => (Math.abs(Math.hypot(x - 11, y - 10) - 7) < 1 ? violet : null) });
    for (const [u, v] of [[43, 45], [51, 48]]) { p.add({ u, v, z: 14, w: 4, d: 4, h: 3, c: C.white, r: 2 }); p.line(u - 3, v + 2, 16, u + 6, v + 2, 16, dark); p.line(u + 2, v - 3, 16, u + 2, v + 6, 16, dark); }
    for (let k = 0; k < 4; k++) p.add({ u: 6 + (k % 2) * 13, v: 42 + (k > 1 ? 9 : 0), z: 7, w: 10, d: 6, h: 6, c: k % 3 ? violet : C.white, r: 1 }); return [a];
  },
  pile: (p) => { crate(p, 2, 2, 0, 7); crate(p, 9, 6, 0, 5); p.add({ u: 3, v: 10, z: 0, w: 6, d: 4, h: 3, c: C.rust, r: 1 }); return []; },
};
/** The building with what its tier adds: raw concrete first, sun on the roof at three, green all over at four. */
export function building(p: P, k: Kind, tier: number, bio: number, w: number, d: number, mill: boolean, drift = '', stage = 0, look: Look = { full: 0.7 }) {
  const parts = make[k](p, tier, w, d, look), W = w * 16, D = d * 16;
  if (tier === 1) for (let i = 0; i < p.px.length; i += 4) if (p.px[i + 3]) { const m = (p.px[i] * 0.3 + p.px[i + 1] * 0.55 + p.px[i + 2] * 0.15); const c = mix([p.px[i], p.px[i + 1], p.px[i + 2]], [m, m * 0.97, m * 0.9], 0.6); p.px[i] = c[0]; p.px[i + 1] = c[1]; p.px[i + 2] = c[2]; }
  const g = bio / 100;
  for (const q of parts) p.ivy(q, tier >= 3 ? 0.25 + g * 0.6 : tier === 2 ? 0.12 : 0);
  if (tier === 4) for (const q of parts) for (let i = 0; i < 4; i++) p.leaves(q.u + p.rnd() * q.w * 0.6, q.v + q.d - 2 - p.rnd() * 5, q.z + q.h + 2, 3.2);
  const m = ROOF_MILL[k]; if (m && tier >= 3 && mill) mast(p, m[0], m[1], m[2] - 14, 14);
  if (stage) grown(p, drift, stage, parts, W, D);
  // Grass and stones at the foot, so nothing looks dropped from the sky.
  if (k !== 'dock' && k !== 'pile' && k !== 'solar') for (let i = 0; i < W / 9; i++) { const f = p.rnd(); if (p.rnd() > 0.5) p.leaves(f * W, D - 3, 1, 2.6 + p.rnd() * (tier === 4 ? 2.4 : 1.4)); else p.leaves(W - 3, f * D, 1, 2.6 + p.rnd() * (tier === 4 ? 2.4 : 1.4)); }
}
/** What is left of a building: broken walls, slabs and bent iron. */
export function rubble(p: P, w: number, d: number) {
  const W = w * 16, H = d * 16, burnt = rgb('#57504A');
  p.add({ u: 1, v: 1, z: 0, w: W - 2, d: H - 2, h: 1, c: burnt, r: 3, top: (a, b) => shade(burnt, 0.8 + hash(a >> 1, b >> 1, 5) * 0.45) });
  const jag = (a: number) => -Math.floor(hash(a >> 1, w, 6) * 7);
  p.add({ u: 1, v: 1, z: 1, w: 2, d: H - 5, h: 10, c: C.raw, thin: 2, rise: (_a, b) => jag(b), worn: 2 }); p.add({ u: 3, v: 1, z: 1, w: W - 8, d: 2, h: 9, c: C.raw, rise: (a) => jag(a + 9), worn: 2 });
  for (let i = 0; i < w * d * 5; i++) { const s = 2 + Math.floor(p.rnd() * 4); p.add({ u: 3 + Math.floor(p.rnd() * (W - 10)), v: 3 + Math.floor(p.rnd() * (H - 10)), z: 1, w: s + 1, d: s, h: 1 + Math.floor(p.rnd() * 4), c: shade(p.rnd() > 0.3 ? C.conc : p.rnd() > 0.5 ? C.orange : C.slate, 0.7 + p.rnd() * 0.3), r: 1 }); }
  for (let i = 0; i < w + d; i++) { const u = 4 + p.rnd() * (W - 10), v = 4 + p.rnd() * (H - 10); p.line(u, v, 2, u + p.rnd() * 6 - 3, v + 1, 8 + p.rnd() * 5, C.dark); }
}
/** Poles and planks around a work in progress, rising with it. */
export function scaffold(p: P, w: number, d: number, q: number, body = true) {
  const W = w * 16, H = d * 16, h = 14 + Math.round(q * 16);
  if (body) box(p, 3, 3, 0, W - 6, H - 6, Math.max(2, Math.round(q * 20)), C.raw, [], 5, 2);
  for (const [x, y] of [[0, 0], [W - 2, 0], [0, H - 2], [W - 2, H - 2], [W >> 1, H - 2], [W - 2, H >> 1]]) p.add({ u: x, v: y, z: 0, w: 1, d: 1, h: h + 4, c: C.wood });
  for (const z of [9, h]) { p.add({ u: 0, v: H - 3, z, w: W, d: 3, h: 1, c: C.wood }); p.add({ u: W - 3, v: 0, z, w: 3, d: H, h: 1, c: C.wood }); }
  p.line(1, H - 1, 0, W >> 1, H - 1, h, C.amber); crate(p, W - 9, H - 9, h + 1, 4);
}
/** A sluice across the canal: two piers, a beam and a plate that goes up as it opens. The bed is at 0 and the brim at 9. */
export function sluice(p: P, open: number) {
  const plate = rgb('#EFA522'), z = open * 8;
  for (const v of [-5, 47]) p.add({ u: 8, v, z: 0, w: 8, d: 6, h: 35, c: C.conc, r: 1, worn: 2, marks: [hazard('R', 0, 28, 6, 4), hazard('L', 0, 28, 8, 4)] });
  p.add({ u: 11, v: 1, z, w: 2, d: 46, h: 14, c: plate, side: (a, y) => (y < 4 ? ((a + y) % 8 < 4 ? rgb('#E8B023') : rgb('#33302E')) : a % 9 === 0 || y === 13 ? shade(plate, 0.62) : null) });
  for (const v of [12, 34]) p.add({ u: 11, v, z: z + 14, w: 1, d: 2, h: 22 - z, c: C.dark });
  p.add({ u: 9, v: -5, z: 35, w: 6, d: 58, h: 3, c: C.orange, r: 1 }); p.add({ u: 10, v: 20, z: 38, w: 4, d: 8, h: 5, c: C.slate, r: 1 });
}
/** A stretch of wall joined to its neighbours: bits are north, east, south, west. `past`: 1 mended with what there was, 2 braced with steel, 3 where it held. */
export function wall(p: P, t: number, join: number, gate: number, hurt: number, past = 0, plate = false) {
  const c = [C.conc, rgb('#A07C60'), C.conc, rgb('#B5BBA8')][t], h = [0, 17, 25, 29][t], ns = !!(join & 5) && !(join & 10), chip = (a: number, b: number) => (hurt ? -Math.floor(((a * 7 + b * 5) % 9) * hurt * 1.2) - hurt * 3 : 0);
  if (gate) {
    const shut = gate >= 3, dz = gate === 2 ? 7 : 20, dc = gate === 5 ? C.wood : rgb('#5E6469');
    const slab = (a: number, z: number): RGB | null => (z < 5 ? ((a + z) % 8 < 4 ? rgb('#E8B023') : rgb('#33302E')) : a % 5 === 0 ? shade(dc, 0.7) : z % 9 === 0 ? shade(dc, 1.3) : null);
    for (const e of [0, 13]) p.add(ns ? { u: 4, v: e, z: 0, w: 8, d: 3, h: 29, c: C.conc, worn: 2, r: 1, marks: [hazard('R', 0, 0, 3, 4)] } : { u: e, v: 4, z: 0, w: 3, d: 8, h: 29, c: C.conc, worn: 2, r: 1, marks: [hazard('L', 0, 0, 3, 4)] });
    if (shut || gate === 2) p.add(ns ? { u: 7, v: 3, z: 0, w: 2, d: 10, h: dz, c: dc, side: (a, z) => slab(a, z) } : { u: 3, v: 7, z: 0, w: 10, d: 2, h: dz, c: dc, side: (a, z) => slab(a, z) });
    p.add(ns ? { u: 5, v: 0, z: 29, w: 6, d: 16, h: 3, c: C.orange, r: 1 } : { u: 0, v: 5, z: 29, w: 16, d: 6, h: 3, c: C.orange, r: 1 });
    return;
  }
  const old = (a: number, z: number): RGB | null => {
    if (past === 2 && (z % 11 === 4 || z % 11 === 5 || a % 8 === 3)) return (z % 11 === 4 && a % 8 === 3) ? rgb('#E9E4D6') : rgb('#4E575E');
    if (past === 1 && z < h - 1 && hash(a >> 2, (z + (a >> 2) * 2) >> 2, 41) > 0.42) return z % 4 === 0 ? rgb('#6A3F2A') : [rgb('#A8623C'), rgb('#8F7A5C'), rgb('#B98A58')][Math.floor(hash(a >> 2, (z + (a >> 2) * 2) >> 2, 42) * 3)];
    return null;
  };
  const seam = (a: number, z: number): RGB | null => old(a, z) ?? (a === 0 && !hurt ? shade(c, 0.55) : t === 1 && z % 6 === 0 ? shade(c, 0.6) : null);
  if (!join || (join & 10)) { const l = join & 8 ? 0 : 5, r = join & 2 ? 16 : 11; p.add({ u: l, v: 5, z: 0, w: r - l, d: 6, h, c, worn: 3, side: (a, z) => seam(a, z), rise: chip }); p.add({ u: l, v: 3, z: 0, w: r - l, d: 10, h: 6, c, worn: 2, rise: (_a, b) => -Math.max(0, Math.abs(b - 4.5) - 3) * 2 }); }
  if (join & 5) { const l = join & 1 ? 0 : 5, r = join & 4 ? 16 : 11; p.add({ u: 5, v: l, z: 0, w: 6, d: r - l, h, c, worn: 3, side: (a, z) => seam(a, z), rise: chip }); p.add({ u: 3, v: l, z: 0, w: 10, d: r - l, h: 6, c, worn: 2, rise: (a) => -Math.max(0, Math.abs(a - 4.5) - 3) * 2 }); }
  if (t > 1 && !hurt) { const w: RGB = [120, 116, 112]; if (join & 10) for (let a = 0; a < 16; a++) p.put(a, 8, h + 2 + (a % 4 < 2 ? a % 2 : 1), w); if (join & 5) for (let a = 0; a < 16; a++) p.put(8, a, h + 2 + (a % 4 < 2 ? a % 2 : 1), w); }
  // From above only the top shows, so each one leaves something there.
  if (past === 1) for (const [u, v] of join & 5 ? [[5, 2], [7, 9]] : [[2, 5], [9, 7]]) p.add({ u, v, z: h - 1, w: 4, d: 4, h: 2, c: rgb('#A8623C') });
  if (past === 2) for (const ns of [true, false]) if (ns ? join & 5 : join & 10 || !join) p.add({ u: ns ? 4 : 0, v: ns ? 0 : 4, z: h, w: ns ? 8 : 16, d: ns ? 16 : 8, h: 2, c: rgb('#5B656D'), top: (a, b) => ((ns ? b : a) % 8 === 3 && Math.abs((ns ? a : b) - 3.5) > 2 ? rgb('#E9E4D6') : null) });
  if (past === 3) { p.add({ u: 7, v: 7, z: h, w: 1, d: 1, h: 20, c: C.wood }); p.add({ u: 8, v: 7, z: h + 10, w: 9, d: 1, h: 8, c: rgb('#9BCB62') }); }
  // The names of those who held it, and a light that somebody keeps lit.
  if (plate) { const g = rgb('#E8B84A'), lines = (a: number, z: number) => (z % 3 === 1 && a > 0 && a < 8 ? rgb('#6E4A1E') : null); if (ns) p.add({ u: 11, v: 3, z: 6, w: 1, d: 9, h: 9, c: g, side: lines }); else p.add({ u: 3, v: 11, z: 6, w: 9, d: 1, h: 9, c: g, side: lines }); p.add({ u: 6, v: 6, z: h, w: 4, d: 4, h: 6, c: C.dark, r: 1, marks: [{ f: 'L', a: 1, z: 1, w: 2, h: 4, c: g, lit: C.glow }, { f: 'R', a: 1, z: 1, w: 2, h: 4, c: g, lit: C.glow }] }); p.add({ u: 7, v: 7, z: h + 6, w: 2, d: 2, h: 1, c: g }); }
  if (t === 3) { for (let i = 0; i < 4; i++) p.leaves(3 + i * 3, 12, h - 1, 3); p.ivy({ u: 3, v: 3, z: 0, w: 9, d: 9, h }, 0.9); }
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
/** A fence along the edge of a drop. */
export const fence = (p: P, east: boolean) => { const c = rgb('#A47747'); for (const a of [1, 9]) p.add(east ? { u: 13, v: a, z: 0, w: 2, d: 2, h: 9, c } : { u: a, v: 13, z: 0, w: 2, d: 2, h: 9, c }); for (const z of [4, 7]) p.add(east ? { u: 13, v: 0, z, w: 1, d: 16, h: 1.5, c } : { u: 0, v: 13, z, w: 16, d: 1, h: 1.5, c }); };
/** Wooden steps up a drop of so many pixels: towards the west, or towards the north. */
export function stairs(p: P, west: boolean, up: number) {
  const n = 8, c = rgb('#A47747');
  for (let i = 0; i < n; i++) { const z = Math.round((up * (n - i)) / n); p.add(west ? { u: i * 2, v: 2, z: 0, w: 2, d: 12, h: z, c, side: (_a, y, r) => (r ? (y > z - 2 ? c : rgb('#6A4629')) : y > z - 2 ? c : rgb('#4F3826')) } : { u: 2, v: i * 2, z: 0, w: 12, d: 2, h: z, c, side: (_a, y, r) => (!r ? (y > z - 2 ? c : rgb('#6A4629')) : y > z - 2 ? shade(c, 0.8) : rgb('#4F3826')) }); }
  for (const e of [2, 14]) for (const z of [0, 5]) p.line(west ? 0 : e, west ? e : 0, up + 4 + z, west ? 15 : e, west ? e : 15, 4 + z, C.wood2, 1);
  for (const e of [2, 14]) for (const a of [0, 7]) p.add({ u: west ? a : e, v: west ? e : a, z: Math.round(up * (1 - a / 16)), w: 1, d: 1, h: 10, c: C.wood2 });
}
/** Mirrors along the diagonal, to travel or stand on the other axis. */
export function turned(p: P): P { const add = p.add.bind(p), leaves = p.leaves.bind(p); p.add = (s) => add({ ...s, u: s.v, v: s.u, w: s.d, d: s.w, rise: s.rise && ((a, b) => s.rise!(b, a)), top: s.top && ((a, b) => s.top!(b, a)), ins: s.ins && ((a, b) => s.ins!(b, a)), marks: s.marks?.map((m) => ({ ...m, f: m.f === 'L' ? 'R' as const : 'L' as const })), side: s.side && ((a, z, r) => s.side!(a, z, !r)) }); p.leaves = (u, v, z, r, pal, q) => leaves(v, u, z, r, pal, q); const line = p.line.bind(p); p.line = (a, b, c, d, e, f, g, h) => line(b, a, c, e, d, f, g, h); const ivy = p.ivy.bind(p); p.ivy = (s, n) => ivy({ ...s, u: s.v, v: s.u, w: s.d, d: s.w }, n); return p; }
export function cart(p: P, load: RGB | null) {
  for (const [a, b] of [[2, 3], [11, 3], [2, 11], [11, 11]]) p.add({ u: a, v: b, z: 0, w: 3, d: 2, h: 4, c: C.dark, r: 1 });
  p.add({ u: 0, v: 4, z: 3, w: 16, d: 8, h: 4, c: C.amber, r: 1, marks: [hazard('R', 0, 0, 8, 2)] }); p.add({ u: 11, v: 4, z: 7, w: 5, d: 8, h: 6, c: C.white, r: 1, marks: [{ f: 'R', a: 1, z: 2, w: 6, h: 3, c: C.dark, lit: C.glow }] });
  if (load) p.add({ u: 1, v: 5, z: 7, w: 9, d: 6, h: 5, c: load, r: 1 });
}
/** What people from the villages sail in: a small boat with a patched sail. */
export function skiff(p: P, load: RGB | null) {
  const L = 26, W = 11, hull = (a: number, b: number) => a >= 0 && b >= 0 && b < W && a < L - Math.max(0, Math.abs(b - 5)) * 1.5 && a > Math.max(0, Math.abs(b - 5) - 3) * 2;
  p.add({ u: 0, v: 0, z: 0, w: L, d: W, h: 5, c: rgb('#3E7F8C'), ins: hull, top: (a, b) => (b < 2 || b > W - 3 ? null : a % 5 === 0 ? C.wood2 : C.wood) }); p.add({ u: 11, v: 5, z: 5, w: 1, d: 1, h: 26, c: C.wood2 });
  p.add({ u: 4, v: 5, z: 9, w: 7, d: 1, h: 19, c: C.white, side: (a, z) => (z > 5 && z < 11 && a > 1 && a < 5 ? C.orange : z % 7 === 0 ? shade(C.white, 0.8) : z > 2.6 * a + 2 ? null : null) });
  if (load) p.add({ u: 14, v: 2, z: 5, w: 6, d: 6, h: 5, c: load, r: 1 }); else for (const [u, v, c] of [[14, 3, C.orange], [18, 6, C.amber], [6, 7, C.slate]] as [number, number, RGB][]) { p.add({ u, v, z: 5, w: 3, d: 3, h: 5, c, r: 1 }); p.add({ u, v, z: 10, w: 3, d: 3, h: 3, c: rgb('#C98F63'), r: 1 }); }
}
/** Raiders: low, dark and with a black sail. */
export function raider(p: P, load: RGB | null) {
  const L = 32, W = 13, hull = (a: number, b: number) => a >= 0 && b >= 0 && b < W && a < L - Math.max(0, Math.abs(b - 6)) * 1.9 && a > Math.max(0, Math.abs(b - 6) - 3) * 2;
  p.add({ u: 0, v: 0, z: 0, w: L, d: W, h: 6, c: rgb('#3A3236'), ins: hull, worn: 2, top: (a, b) => (b < 2 || b > W - 3 ? null : a % 5 === 0 ? C.wood2 : rgb('#6B4A35')) }); p.add({ u: 14, v: 6, z: 6, w: 1, d: 1, h: 32, c: C.wood2 });
  p.add({ u: 3, v: 6, z: 11, w: 11, d: 1, h: 24, c: rgb('#26262C'), side: (a, z) => (Math.abs(z - 12 - (a - 5)) < 1.6 || Math.abs(z - 12 + (a - 5)) < 1.6 ? C.orange : z % 8 === 0 ? rgb('#16161A') : null) });
  p.add({ u: 28, v: 5, z: 6, w: 4, d: 3, h: 3, c: C.dark, r: 1 });
  if (load) p.add({ u: 17, v: 3, z: 6, w: 7, d: 7, h: 5, c: load, r: 1 }); else for (const [u, v] of [[17, 3], [21, 7], [17, 8]] as [number, number][]) { p.add({ u, v, z: 6, w: 3, d: 3, h: 5, c: rgb('#8E2F2A'), r: 1 }); p.add({ u, v, z: 11, w: 3, d: 3, h: 3, c: rgb('#C98F63'), r: 1 }); }
}
export function barge(p: P, load: RGB | null, crew = 0) {
  const L = 44, W = 15, bow = (a: number, b: number) => a >= 0 && b >= 0 && b < W && a < L - Math.max(0, Math.abs(b - 7) - 1) * 1.7;
  p.add({ u: 0, v: 0, z: 0, w: L, d: W, h: 3, c: rgb('#A5402F'), ins: bow }); p.add({ u: 0, v: 0, z: 3, w: L, d: W, h: 4, c: C.hull, ins: bow, worn: 2, top: (a, b) => (b < 1 || b > W - 2 || a < 1 ? null : a % 5 === 0 ? C.wood2 : C.wood) });
  p.add({ u: 2, v: 2, z: 7, w: 11, d: 11, h: 10, c: C.white, r: 2, marks: [{ f: 'L', a: 1, z: 4, w: 9, h: 4, c: C.dark, lit: C.glow }, { f: 'R', a: 1, z: 4, w: 9, h: 4, c: C.dark, lit: C.glow }] }); solar(p, 2, 2, 17, 11, 11, 2);
  if (load) { p.add({ u: 16, v: 3, z: 7, w: 9, d: 9, h: 7, c: load, r: 1 }); p.add({ u: 26, v: 4, z: 7, w: 8, d: 8, h: 5, c: load, r: 1 }); }
  // Guards along the near side, in white with an amber band.
  for (let k = 0; k < crew; k++) { const u = 15 + k * 7, v = 11; p.add({ u, v, z: 7, w: 3, d: 3, h: 5, c: C.white, r: 1 }); p.add({ u, v, z: 9, w: 3, d: 3, h: 1, c: C.amber }); p.add({ u, v, z: 12, w: 3, d: 3, h: 3, c: C.slate, r: 1 }); }
}
