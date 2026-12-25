/**
 * Water that really runs. The canal falls in four steps; each step is a basin with a sluice at its end.
 * What does not fit spills over the banks, spreads tile by tile downhill and stops at walls and houses.
 * Nothing here is random and nothing here hurts anyone (that is flood.ts), so the same code can look ahead.
 */
import { DAY, N, SEASONS, type Kind } from './data.ts';
import { CANAL, D, FERTILE, SEA, at, inside, isWater, type Building, type State } from './state.ts';
import { roots, shade } from './valley.ts';
import { seasonOf } from './time.ts';

/** From the dam down to the sea. `cap` is how much fits up to the brim, `edge` where its sluice stands. */
export const REACH = [
  { name: 'Presa', gate: 'Compuerta de la presa', e: 13, cap: 100, edge: 43 },
  { name: 'Tramo alto', gate: 'Compuerta alta', e: 11, cap: 60, edge: 55 },
  { name: 'Tramo medio', gate: 'Compuerta media', e: 7, cap: 55, edge: 67 },
  { name: 'Tramo bajo', gate: 'Compuerta baja', e: 3, cap: 50, edge: 78 },
] as const;
export const SLUICE = ['Cerrada', 'A medias', 'Abierta'] as const;
/** What a sluice lets through in a day: the dam almost the same at any height, the rest more the fuller they are. */
const OUT = [[6, 32, 130], [4, 64, 260]];
/** What pours over the top of a sluice for each part above the brim. */
const WEIR = 600;
/** A tile under one step of water, in the units of the basins. */
const TILE = 1.7;
/** Ticks between two steps of the water on the ground. */
const BEAT = 4;
const DRY = 0.0014, THIN = 0.004;

export const reachOf = (s: State, i: number) => (s.ground[i] === CANAL ? REACH.findIndex((r) => r.e === s.elev[i]) : -1);
/** The basin a building draws from: 0 to 3, -1 for the sea, -2 when it touches no water. */
export function basin(s: State, b: { x: number; y: number; w: number; h: number }): number {
  let r = -2; around(b, (i) => { if (isWater(s, i)) r = Math.max(r, reachOf(s, i)); }); return r;
}
export function around(b: { x: number; y: number; w: number; h: number }, f: (i: number) => void) {
  for (let x = b.x; x < b.x + b.w; x++) { f(at(x, b.y - 1)); f(at(x, b.y + b.h)); }
  for (let y = b.y; y < b.y + b.h; y++) { f(at(b.x - 1, y)); f(at(b.x + b.w, y)); }
}
/** How well a pump draws: half the basin is enough, and under a third it runs dry fast; sea water has to be filtered first. */
export const draw = (l: number) => Math.min(1, 0.35 + 0.013 * l, 0.023 * l);
export function waterOf(s: State, b: Building): number { const r = basin(s, b); return r < 0 ? 0.5 : draw(s.canal.level[r]); }
/** Part of its power that reaches a mill. Those on the same basin share what runs by. */
export function millOf(s: State, b: Building): number {
  const r = basin(s, b); if (r < 0) return 0;
  return Math.min(1, s.canal.flow[r] / 45 / Math.max(1, s.buildings.filter((q) => q.kind === 'mill' && q.tier > 0 && basin(s, q) === r).length));
}

export const surging = (s: State) => !!s.surge && s.tick >= s.surge.from && s.tick < s.surge.until;
/** What the river brings in a day. A shut dam upriver keeps the rain that falls above it too. */
export const inflow = (s: State) => (40 * (SEASONS[seasonOf(s)].water + (1 - SEASONS[seasonOf(s)].water) * shade(s)) + (s.storm > 0 ? 60 : 0)) * s.pass + (surging(s) ? s.surge!.size : 0);

/** Walls hold water back, and so do shut gates and houses. */
const dam = (s: State, i: number) => D(s).occ[i] > 0 || (s.wall[i] > 0 && s.wallHp[i] > 0 && (!s.gate[i] || s.gate[i] >= 4));
/** The places where the canal can spill: canal tile, bank tile and basin, three by three. */
const banks = new WeakMap<Uint8Array, number[]>();
function shoreline(s: State): number[] {
  let l = banks.get(s.elev); if (l) return l;
  l = []; for (let i = N; i < N * N - N; i++) { const r = reachOf(s, i); if (r >= 0) for (const j of [i - N, i + N, i - 1, i + 1]) if (!isWater(s, j)) l.push(i, j, r); }
  banks.set(s.elev, l); return l;
}
/** Tiles with water on them. */
const wet = new WeakMap<State, number[]>();
export function pools(s: State): number[] { let l = wet.get(s); if (!l) { l = []; for (let i = 0; i < N * N; i++) if (s.flood[i] > 0) l.push(i); wet.set(s, l); } return l; }
const gain = new Float32Array(N * N);

/** The canal coming down its four steps for `dt` ticks, with so many pumps drinking from each. */
export function fall(s: State, c: Pick<State['canal'], 'level' | 'gate' | 'flow'>, pumps: number[], dt = 1) {
  let come = (inflow(s) * dt) / DAY;
  for (let r = 0; r < 4; r++) {
    const L = c.level[r] / 100, go = Math.min(L * REACH[r].cap, ((OUT[+(r > 0)][c.gate[r]] * (r ? Math.min(1.4, L) : Math.min(1, L / 0.2)) + Math.max(0, L - 1) * WEIR) * dt) / DAY);
    c.level[r] = Math.max(0, c.level[r] + ((come - go - (pumps[r] * 4 * dt) / DAY) / REACH[r].cap) * 100);
    c.flow[r] += ((go * DAY) / dt - c.flow[r]) * Math.min(1, 0.05 * dt); come = go;
  }
}
/** One tick of the canal and, every few, of what is loose on the ground. Returns the tiles that have just dried. */
export function water(s: State): number[] {
  fall(s, s.canal, REACH.map((_, r) => s.buildings.reduce((n, b) => n + +(b.kind === 'pump' && b.eff > 0 && basin(s, b) === r), 0)));
  return s.tick % BEAT ? [] : spread(s);
}
function spread(s: State): number[] {
  const c = s.canal, l = pools(s), f = s.flood, dried: number[] = [];
  if (!l.length && c.level.every((v) => v <= 100)) return dried;
  const touched: number[] = [], give = (i: number, n: number) => { if (gain[i] === 0) touched.push(i); gain[i] += n; };
  const e = shoreline(s);
  for (let k = 0; k < e.length; k += 3) {
    const j = e[k + 1], r = e[k + 2]; if (c.level[r] <= 100 || dam(s, j)) continue;
    const d = s.elev[e[k]] + c.level[r] / 100 - s.elev[j] - f[j]; if (d < 0.01) continue;
    const q = Math.min(d, 0.5) * 0.12; give(j, q); c.level[r] -= ((q * TILE) / REACH[r].cap) * 100;
  }
  for (const i of l) {
    const d = f[i], h = s.elev[i] + d; let left = d;
    if (d > 0.015) for (const j of [i + 1, i + N, i - 1, i - N]) {
      if (j < 0 || j >= N * N) continue;
      const r = reachOf(s, j), sea = s.ground[j] === SEA || (r < 0 && s.ground[j] === CANAL);
      if (!sea && r < 0 && dam(s, j)) continue;
      const low = h - (sea ? 0 : r >= 0 ? s.elev[j] + c.level[r] / 100 : s.elev[j] + f[j]); if (low < 0.01) continue;
      const q = Math.min(left, d * 0.24, low * 0.24); left -= q;
      if (r >= 0) c.level[r] += ((q * TILE) / REACH[r].cap) * 100; else if (!sea) give(j, q);
    }
    give(i, left - d - DRY);
  }
  let more = false;
  for (const i of touched) { const had = f[i] > 0; f[i] = Math.max(0, f[i] + gain[i]); gain[i] = 0; if (f[i] < THIN) { f[i] = 0; if (had) dried.push(i); } else if (!had) { l.push(i); more = true; } }
  // Always in the same order, so a loaded game goes on exactly the same.
  if (more) l.sort((a, b) => a - b);
  if (dried.length) wet.set(s, l.filter((i) => f[i] > 0));
  return dried;
}
/** How deep the water stands against a house, or over the bank it is built on. */
export function depthAt(s: State, b: Building): number {
  let d = 0; if (!pools(s).length && s.canal.level.every((v) => v <= 100)) return 0;
  const e = s.elev[at(b.x, b.y)];
  around(b, (i) => { const r = reachOf(s, i); d = Math.max(d, r >= 0 ? s.elev[i] + s.canal.level[r] / 100 - e : s.flood[i] > 0 ? s.elev[i] + s.flood[i] - e : 0); });
  return Math.max(0, Math.min(1, d));
}

/** What the next surge would wet, with the sluices and walls as they are now. */
export interface Outlook { depth: Float32Array; hit: number[]; real: boolean }
const seen = new WeakMap<Uint8Array, { key: string; o: Outlook }>();
export const nextSize = (s: State) => Math.min(900, 300 + 45 * s.surges) * roots(s);
export function outlook(s: State): Outlook {
  const key = [s.canal.gate.join(''), Math.floor(s.tick / 60), s.surge?.from, D(s).version, s.works.length, s.surge?.size].join(), old = seen.get(s.elev);
  if (old?.key === key) return old.o;
  const real = !!s.surge, g = s.surge ?? { from: s.tick, until: s.tick + DAY / 2, size: nextSize(s) }, depth = new Float32Array(N * N), hit = new Set<number>();
  const t: State = { ...s, flood: s.flood.slice(), canal: { ...s.canal, level: [...s.canal.level], flow: [...s.canal.flow] }, surge: g }, end = g.until + DAY * 0.15;
  while (t.tick < end) {
    t.tick++; if (t.storm > 0) t.storm--; water(t);
    if (t.tick % 20 === 0) { for (const i of pools(t)) if (t.flood[i] > depth[i]) depth[i] = t.flood[i]; for (const b of s.buildings) if (b.tier && !hit.has(b.id) && depthAt(t, b) > WET) hit.add(b.id); }
  }
  const o = { depth, hit: [...hit], real }; seen.set(s.elev, { key, o }); return o;
}
/** From this depth on, a building stops. */
export const WET = 0.1;
/** What stands by each basin, to say what a sluice decides. */
export const users = (s: State, r: number, k: Kind) => s.buildings.filter((b) => b.kind === k && b.tier > 0 && basin(s, b) === r).length;
/** Share of good soil under a greenhouse. */
export function soil(s: State, x: number, y: number, w: number, h: number) { let n = 0; for (let v = y; v < y + h; v++) for (let u = x; u < x + w; u++) if (inside(u, v) && s.ground[at(u, v)] === FERTILE) n++; return n / (w * h); }
