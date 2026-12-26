/** How the past looks: the stone with the names, stained ground and the names over the map. */
import { X, Y, isWater, type Scar, type State } from '../sim/state.ts';
import { fame } from '../sim/scars.ts';
import { hash, noise } from '../sim/rng.ts';
import { mix, rgb, shade, type Painter, type RGB } from './paint.ts';

export const TINT: Record<Scar['kind'], string> = { breach: '#F2A05A', dead: '#F3B7C3', held: '#B9E58A' };
/** The names on the wall. */
export const BRASS = '#F0C36A';
const ROCK = rgb('#A9A79E'), MOSS = rgb('#6B8A4E'), SLAG = rgb('#2F2A2D'), STONE = rgb('#BDB8AA'), DUST = rgb('#B9A27C'), FLOWER = [rgb('#F3EBD0'), rgb('#EDC35A'), rgb('#DE8AA0')];

/** A stone with their names, a candle that never goes out and what people leave at its foot. */
export function stele(p: Painter) {
  p.add({ u: 2, v: 3, z: 0, w: 12, d: 10, h: 2, c: shade(ROCK, 0.8), r: 2, worn: 2 });
  p.add({ u: 6, v: 5, z: 2, w: 3, d: 7, h: 17, c: ROCK, r: 1, worn: 2, rise: (_a, b) => -Math.max(0, Math.abs(b - 3) - 1), side: (a, z, right) => (right && z > 4 && z < 14 && z % 3 === 0 && a > 0 && a < 6 ? shade(ROCK, 0.5) : z < 3 ? MOSS : null) });
  p.add({ u: 11, v: 6, z: 2, w: 1, d: 1, h: 2, c: rgb('#F6F3EA'), lit: rgb('#FFD98A') });
  for (const [u, v, k] of [[10, 10, 2], [12, 9, 1], [9, 12, 0], [4, 12, 2]]) p.put(u, v, 3, FLOWER[k], 2);
}
/** Where those outside live: two patched tents round a fire, what they have carried off and a pole with their mark. */
export function camp(p: Painter) {
  const patch = [rgb('#A94F33'), rgb('#6E7B62'), rgb('#C2A36C')], wood = rgb('#5C4030'), ash = rgb('#3A3230');
  p.add({ u: 2, v: 2, z: 0, w: 44, d: 44, h: 1, c: rgb('#7A6248'), r: 9, worn: 2 });
  // A ridge from front to back: each course of cloth is narrower than the one below.
  const tent = (u: number, v: number, w: number, d: number, k: number) => {
    const n = w / 2 - 1; for (let q = 0; q < n; q++) p.add({ u: u + q, v, z: 1 + q * 2, w: w - q * 2, d, h: 2, c: shade(patch[k], 0.8 + (q / n) * 0.35), side: (a, _z, right) => (right ? (a > 3 && a < 8 && q > 1 && q < 5 ? patch[(k + 1) % 3] : q % 4 === 3 ? shade(patch[k], 0.7) : null) : Math.abs(a - (w / 2 - q) + 0.5) < 4 - q * 0.6 ? ash : null) });
    p.line(u + w / 2, v + d, 1, u + w / 2, v + d, w + 3, wood, 2); p.line(u + w / 2, v, w - 2, u + w / 2, v - 1, w + 3, wood, 2);
  };
  tent(3, 5, 18, 17, 0); tent(27, 4, 16, 16, 2);
  p.add({ u: 20, v: 27, z: 1, w: 8, d: 8, h: 2, c: rgb('#8E8A82'), r: 3 }); p.add({ u: 22, v: 29, z: 2, w: 4, d: 4, h: 3, c: rgb('#E8622A'), lit: rgb('#FFB45A') }); p.add({ u: 23, v: 30, z: 5, w: 2, d: 2, h: 3, c: rgb('#FFD070'), lit: rgb('#FFE2A0') });
  for (const [u, v, h, c] of [[34, 30, 6, '#B98A4C'], [39, 32, 5, '#7C8A93'], [35, 36, 4, '#C2572F'], [6, 28, 5, '#B98A4C']] as const) p.add({ u, v, z: 1, w: 5, d: 5, h, c: rgb(c), r: 1 });
  p.add({ u: 10, v: 36, z: 1, w: 2, d: 2, h: 24, c: wood }); p.add({ u: 6, v: 36, z: 19, w: 10, d: 1, h: 6, c: patch[0], worn: 2 });
}
/** What they learn to hit: a sack on a post, with a ring painted on it and more patches than cloth. */
export function dummy(p: Painter) {
  const wood = rgb('#8A5A34'), sack = rgb('#D9BE86'), ring = rgb('#D9482B');
  p.add({ u: 4, v: 4, z: 0, w: 8, d: 8, h: 2, c: shade(wood, 0.7), r: 1 }); p.add({ u: 7, v: 7, z: 2, w: 2, d: 2, h: 7, c: wood });
  p.add({ u: 5, v: 1, z: 14, w: 2, d: 14, h: 2, c: wood });
  p.add({ u: 5, v: 4, z: 8, w: 6, d: 8, h: 12, c: sack, r: 2, side: (a, z) => { const e = Math.hypot(a - 3.5, z - 6); return e < 1.2 ? ring : e > 2.4 && e < 3.6 ? ring : null; } });
  p.add({ u: 6, v: 6, z: 20, w: 4, d: 4, h: 5, c: shade(sack, 0.92), r: 1 });
}
/** The ground of a tile that is stained: slag stays dark and flowers love it; a lost building leaves its outline. */
export function stained(s: State, i: number, q: RGB, u: number, v: number, season: number): RGB {
  const k = s.stain[i], U = X(i) * 16 + u, V = Y(i) * 16 + v, open = (j: number) => s.stain[j] !== k, n = [open(i - 128), open(i + 1), open(i + 128), open(i - 1)];
  const rim = Math.min(n[0] ? v : 16, n[1] ? 15 - u : 16, n[2] ? 15 - v : 16, n[3] ? u : 16);
  if (k === 2) return rim < 2 ? (hash(U >> 2, V >> 2, 29) > 0.3 ? shade(STONE, 0.8 + hash(U >> 2, V >> 2, 30) * 0.25) : q) : rim < 3 ? shade(q, 0.8) : noise(U / 5, V / 5, 31) > 0.45 ? mix(q, DUST, 0.55) : q;
  const f = noise(U / 6, V / 6, 27) * Math.min(1, 0.35 + rim / 8); if (f < 0.24) return q;
  if ((s.life[i] & 7) > 2 && season < 3 && hash(U >> 1, V >> 1, 28) > 0.93) return FLOWER[(hash(U >> 1, V >> 1, 32) * 3) | 0];
  return mix(q, SLAG, f > 0.45 ? 0.85 : 0.55);
}
/** How a street is spoken of, over its tiles. */
export function shadeOf(s: State, i: number): [string, number] | null { if (isWater(s, i)) return null; const f = fame(s, { x: X(i), y: Y(i) }); return Math.abs(f) < 0.06 ? null : [f < 0 ? TINT.dead : TINT.held, Math.min(0.6, Math.abs(f) * 0.8)]; }
/** The names, newest first. Those that would cover another one are left out. */
export interface Plate { name: string; color: string; at: [number, number]; type: 'scar' | 'building' | 'tale'; id: number }
export function plates(g: CanvasRenderingContext2D, l: Plate[], d: number) {
  const used: [number, number, number, Plate][] = [];
  for (const q of l) {
    const [at, y] = q.at, w = g.measureText(q.name).width + 20 * d, W = g.canvas.width, x = Math.max(w / 2 + 6 * d, Math.min(W - w / 2 - 6 * d, at)); if (at < 0 || at > W || used.some((z) => Math.abs(z[0] - x) < (z[2] + w) / 2 + 4 * d && Math.abs(z[1] - y) < 30 * d)) continue;
    used.push([x, y, w, q]); g.fillStyle = '#F7ECD3'; g.strokeStyle = '#2A2523'; g.lineWidth = 2.5 * d; g.beginPath(); g.roundRect(x - w / 2, y - 13 * d, w, 26 * d, 6 * d); g.fill(); g.stroke(); g.fillStyle = '#2A2523'; g.fillText(q.name, x, y + d);
  }
  return used;
}
