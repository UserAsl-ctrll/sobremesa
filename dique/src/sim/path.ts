/** A* over the grid, in eight directions. One call answers "how do I get next to this rectangle". */
import { N, ROADS, SEASONS } from './data.ts';
import { D, X, Y, at, inside, isWater, type State } from './state.ts';
import { reachOf } from './hydro.ts';
import { hourOf, seasonOf } from './time.ts';

// 64 bits on purpose: with 32, rounding made a long way look shorter than itself and the search never ended.
const g = new Float64Array(N * N), stamp = new Uint32Array(N * N), from = new Int32Array(N * N), heap: number[] = [], key = new Float64Array(N * N);
let run = 0;
/** What each tile costs is worked out once in each search: it is asked for up to a dozen times. */
const fee = new Float64Array(N * N), paid = new Uint32Array(N * N);
const price = (s: State, i: number, who: Walker, season: (typeof SEASONS)[number]): number => { if (paid[i] !== run) { paid[i] = run; fee[i] = cost(s, i, who, season); } return fee[i]; };
const DX = [1, -1, 0, 0, 1, 1, -1, -1], DY = [0, 0, 1, -1, 1, -1, 1, -1];

function push(i: number) {
  let k = heap.push(i) - 1;
  while (k > 0) { const p = (k - 1) >> 1; if (key[heap[p]] <= key[i]) break; heap[k] = heap[p]; k = p; }
  heap[k] = i;
}
function pop(): number {
  const top = heap[0], last = heap.pop()!;
  if (heap.length) {
    let k = 0;
    for (;;) { let c = 2 * k + 1; if (c >= heap.length) break; if (c + 1 < heap.length && key[heap[c + 1]] < key[heap[c]]) c++; if (key[heap[c]] >= key[last]) break; heap[k] = heap[c]; k = c; }
    heap[k] = last;
  }
  return top;
}

export type Walker = 'person' | 'cart' | 'foe' | 'boat' | 'climb' | 'wade';
const wild = (who: Walker) => who === 'foe' || who === 'climb' || who === 'wade';
export function gateShut(s: State, i: number): boolean {
  const v = s.gate[i];
  if (!v) return false;
  const h = hourOf(s);
  return v >= 4 || (v === 3 && (h >= 21 || h < 6));
}
/** What a tile costs, or Infinity if it cannot be stepped on. */
export function cost(s: State, i: number, who: Walker, season = SEASONS[seasonOf(s)]): number {
  const d = D(s);
  if (who === 'boat') return isWater(s, i) ? 1 : Infinity;
  const r = s.road[i];
  if (who === 'climb' && !isWater(s, i)) return (d.occ[i] ? 4 : 1) + (s.wallHp[i] > 0 ? 3 : 0);
  if (who === 'wade' && isWater(s, i)) return 1;
  if (isWater(s, i) && r !== 4) return Infinity;
  if (wild(who)) return (d.occ[i] ? 14 : 1) + s.flood[i] * 10 + (s.wallHp[i] > 0 && s.gate[i] !== 1 && s.gate[i] !== 2 ? 6 + s.wallHp[i] / 12 : 0);
  if (d.occ[i]) return Infinity;
  if (s.wallHp[i] > 0 && (!s.gate[i] || gateShut(s, i))) return Infinity;
  let c: number = ROADS[r].cost;
  if (r < 2) c *= season.mud;
  if (who === 'cart' && r === 5) return Infinity;
  if (who === 'cart' && r === 0) c *= 2.5;
  if (s.gate[i] === 2) c += 3;
  return c + s.flood[i] * 25 + d.crowd[i] * 0.35 + d.block[i] * 40;
}
export function climb(s: State, a: number, b: number): number { return Math.abs(s.elev[a] - s.elev[b]); }

/** Whether a building here would leave a corner nobody can get out of, or a house, its own or a neighbour's, with no way in. */
export function boxes(s: State, x: number, y: number, w: number, h: number): boolean {
  const inn = (i: number) => X(i) >= x && X(i) < x + w && Y(i) >= y && Y(i) < y + h, free = (i: number) => i >= 0 && i < N * N && !inn(i) && cost(s, i, 'person') < Infinity, ok = new Set<number>();
  for (let v = y - 1; v <= y + h; v++) for (let u = x - 1; u <= x + w; u++) {
    const from = at(u, v); if (!inside(u, v) || !free(from) || ok.has(from)) continue;
    const seen = new Set([from]), go = [from];
    while (go.length && seen.size < 90) { const i = go.pop()!; for (let k = 0; k < 4; k++) { const a = X(i) + DX[k], b = Y(i) + DY[k], j = at(a, b); if (!inside(a, b) || seen.has(j) || !free(j)) continue; const up = climb(s, i, j); if (up > 2 && !(up < 6 && (s.road[i] === 5 || s.road[j] === 5))) continue; seen.add(j); go.push(j); } }
    if (seen.size < 90) return true;
    for (const i of seen) ok.add(i);
  }
  if (!ok.size) return true;
  const next = new Set<number>(); for (let v = y - 1; v <= y + h; v++) for (let u = x - 1; u <= x + w; u++) if (inside(u, v)) next.add(D(s).occ[at(u, v)]);
  for (const id of next) {
    const b = D(s).byId.get(id); if (!b) continue; let door = false;
    for (let k = 0; k < b.w && !door; k++) door = free(at(b.x + k, b.y - 1)) || free(at(b.x + k, b.y + b.h)); for (let k = 0; k < b.h && !door; k++) door = free(at(b.x - 1, b.y + k)) || free(at(b.x + b.w, b.y + k));
    if (!door) return true;
  }
  return false;
}
/** From every tile to the closest of these places, on foot: how long it takes, in ticks (-1, no way), and which one it is. */
export function spread(s: State, l: { x: number; y: number; w: number; h: number }[]): { t: Float32Array; who: Int16Array } {
  const t = new Float32Array(N * N).fill(-1), who = new Int16Array(N * N).fill(-1), season = SEASONS[seasonOf(s)], mud = Math.sqrt(season.mud), step = (i: number) => (s.road[i] < 2 ? mud : 1) / ROADS[Math.min(s.road[i], 5)].speed;
  run++; heap.length = 0; const open = (i: number, v: number, q: number) => { if (stamp[i] === run && g[i] <= v + 1e-6) return; g[i] = v; stamp[i] = run; key[i] = v; who[i] = q; push(i); };
  l.forEach((b, q) => { for (let k = 0; k < b.w; k++) for (const y of [b.y - 1, b.y + b.h]) if (inside(b.x + k, y) && price(s, at(b.x + k, y), 'person', season) < Infinity) open(at(b.x + k, y), 0, q); for (let k = 0; k < b.h; k++) for (const x of [b.x - 1, b.x + b.w]) if (inside(x, b.y + k) && price(s, at(x, b.y + k), 'person', season) < Infinity) open(at(x, b.y + k), 0, q); });
  while (heap.length) {
    const i = pop(); if (t[i] >= 0) continue; t[i] = g[i]; const u = X(i), v = Y(i);
    for (let k = 0; k < 8; k++) {
      const a = u + DX[k], b = v + DY[k]; if (!inside(a, b)) continue; const j = at(a, b); if (t[j] >= 0 || price(s, j, 'person', season) === Infinity) continue;
      if (climb(s, i, j) > 2 && !(climb(s, i, j) < 6 && k < 4 && (s.road[i] === 5 || s.road[j] === 5))) continue;
      if (k > 3 && (price(s, at(a, v), 'person', season) === Infinity || price(s, at(u, b), 'person', season) === Infinity)) continue;
      open(j, g[i] + (k > 3 ? 1.414 : 1) * step(j), who[i]);
    }
  }
  return { t, who };
}
/** From (sx, sy) to any tile touching the rectangle. With `into`, to the tile itself. Null when there is no way. */
export function route(s: State, sx: number, sy: number, x: number, y: number, w: number, h: number, who: Walker = 'person', into = false): number[] | null {
  const start = at(Math.round(sx), Math.round(sy)), season = SEASONS[seasonOf(s)], min = who === 'boat' || wild(who) ? 1 : 0.55;
  const done = (i: number) => {
    const u = X(i), v = Y(i), dx = u < x ? x - u : u >= x + w ? u - x - w + 1 : 0, dy = v < y ? y - v : v >= y + h ? v - y - h + 1 : 0;
    return into ? dx + dy === 0 : dx + dy === 1 || (dx + dy === 0 && who !== 'person' && who !== 'cart');
  };
  const guess = (i: number) => {
    const u = X(i), v = Y(i), dx = Math.max(x - u, 0, u - x - w + 1), dy = Math.max(y - v, 0, v - y - h + 1);
    return (Math.max(dx, dy) + 0.4 * Math.min(dx, dy) - 1) * min;
  };
  run++; heap.length = 0;
  g[start] = 0; stamp[start] = run; from[start] = -1; key[start] = guess(start); push(start);
  while (heap.length) {
    const i = pop();
    if (done(i)) { const p: number[] = []; for (let k = i; k !== start && k >= 0; k = from[k]) p.push(k); return p.reverse(); }
    const u = X(i), v = Y(i), base = g[i];
    for (let k = 0; k < 8; k++) {
      const a = u + DX[k], b = v + DY[k];
      if (!inside(a, b)) continue;
      const j = at(a, b), c = price(s, j, who, season);
      if (c === Infinity) continue;
      const up = who === 'boat' ? 0 : climb(s, i, j);
      // A drop needs a ramp, or wooden steps that no cart can take.
      // From one basin to the next only through an open sluice.
      if (who === 'wade' && up <= 4 && (isWater(s, i) || isWater(s, j))) { const a = reachOf(s, i), b = reachOf(s, j); if (a !== b && isWater(s, i) && isWater(s, j) && !s.canal.gate[a < 0 ? b : b < 0 ? a : Math.min(a, b)]) continue; }
      else if (up > (who === 'cart' ? 1 : 2) && !(who !== 'cart' && up < 6 && k < 4 && (s.road[i] === 5 || s.road[j] === 5))) continue;
      if (k > 3 && (price(s, at(a, v), who, season) === Infinity || price(s, at(u, b), who, season) === Infinity)) continue;
      const n = base + (k > 3 ? 1.4 : 1) * c + up * 1.2;
      if (stamp[j] === run && g[j] <= n + 1e-6) continue;
      g[j] = n; stamp[j] = run; from[j] = i; key[j] = n + guess(j); push(j);
    }
  }
  return null;
}
