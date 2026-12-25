/** A* over the grid, in eight directions. One call answers "how do I get next to this rectangle". */
import { N, ROADS, SEASONS } from './data.ts';
import { D, X, Y, at, inside, isWater, type State } from './state.ts';
import { hourOf, seasonOf } from './time.ts';

const g = new Float32Array(N * N), stamp = new Uint32Array(N * N), from = new Int32Array(N * N), heap: number[] = [], key = new Float32Array(N * N);
let run = 0;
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

export type Walker = 'person' | 'cart' | 'foe' | 'boat';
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
  if (isWater(s, i) && r !== 4) return Infinity;
  if (who === 'foe') return (d.occ[i] ? 14 : 1) + (s.wallHp[i] > 0 && s.gate[i] !== 1 && s.gate[i] !== 2 ? 6 + s.wallHp[i] / 12 : 0);
  if (d.occ[i]) return Infinity;
  if (s.wallHp[i] > 0 && (!s.gate[i] || gateShut(s, i))) return Infinity;
  let c: number = ROADS[r].cost;
  if (r < 2) c *= season.mud;
  if (who === 'cart' && r === 5) return Infinity;
  if (who === 'cart' && r === 0) c *= 2.5;
  if (s.gate[i] === 2) c += 3;
  return c + d.crowd[i] * 0.35 + d.block[i] * 40;
}
export function climb(s: State, a: number, b: number): number { return Math.abs(s.elev[a] - s.elev[b]); }

/** From (sx, sy) to any tile touching the rectangle. With `into`, to the tile itself. Null when there is no way. */
export function route(s: State, sx: number, sy: number, x: number, y: number, w: number, h: number, who: Walker = 'person', into = false): number[] | null {
  const start = at(Math.round(sx), Math.round(sy)), season = SEASONS[seasonOf(s)], min = who === 'boat' || who === 'foe' ? 1 : 0.55;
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
      const j = at(a, b), c = cost(s, j, who, season);
      if (c === Infinity) continue;
      const up = who === 'boat' ? 0 : climb(s, i, j);
      // A drop needs a ramp, or wooden steps that no cart can take.
      if (up > (who === 'cart' ? 1 : 2) && !(who !== 'cart' && up < 6 && k < 4 && (s.road[i] === 5 || s.road[j] === 5))) continue;
      if (k > 3 && (cost(s, at(a, v), who, season) === Infinity || cost(s, at(u, b), who, season) === Infinity)) continue;
      const n = base + (k > 3 ? 1.4 : 1) * c + up * 1.2;
      if (stamp[j] === run && g[j] <= n + 1e-6) continue;
      g[j] = n; stamp[j] = run; from[j] = i; key[j] = n + guess(j); push(j);
    }
  }
  return null;
}
