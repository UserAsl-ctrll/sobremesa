/** The way from one tile to another. Streets are quick, open ground is slow, between two houses there is an alley and water is in the way. */
import { HOUR, N, SERVICE } from './data.ts';
import { SEA, X, Y, get, net, isZone, type City } from './city.ts';

const cost = new Int32Array(N * N), from = new Int32Array(N * N), seen = new Int32Array(N * N), shut = new Int32Array(N * N); let turn = 0;
const kept = new WeakMap<City, { version: number; ways: Map<number, number[] | null> }>();
/** What it takes to cross a tile. */
const STEP = [9, 4, 9, 3, 4];
export function way(c: City, a: number, b: number): number[] | null {
  if (a === b) return [a]; const q = net(c); let k = kept.get(c); if (!k) kept.set(c, (k = { version: q.version, ways: new Map() })); if (k.version !== q.version || k.ways.size > 6000) { k.version = q.version; k.ways.clear(); }
  const key = a * N * N + b, old = k.ways.get(key); if (old !== undefined) return old; const l = find(c, a, b); k.ways.set(key, l); return l;
}
const open = (c: City, id: number) => { const l = get(c, id); return !!l && !isZone(l.kind) && !!SERVICE[l.kind].open && l.lv > 0; };
function find(c: City, a: number, b: number): number[] | null {
  const q = net(c), bx = X(b), by = Y(b), goal = q.occ[b], home = q.occ[a], heap: [number, number][] = []; turn++; let left = 14000;
  const far = (i: number) => (Math.abs(X(i) - bx) + Math.abs(Y(i) - by)) * 3, push = (i: number, f: number) => { let n = heap.length; heap.push([f, i]); while (n) { const p = (n - 1) >> 1; if (heap[p][0] <= f) break; heap[n] = heap[p]; n = p; } heap[n] = [f, i]; };
  const pop = () => { const top = heap[0][1], e = heap.pop()!; if (heap.length) { let n = 0; for (;;) { let m = n * 2 + 1; if (m >= heap.length) break; if (m + 1 < heap.length && heap[m + 1][0] < heap[m][0]) m++; if (heap[m][0] >= e[0]) break; heap[n] = heap[m]; n = m; } heap[n] = e; } return top; };
  cost[a] = 0; seen[a] = turn; from[a] = -1; push(a, far(a));
  while (heap.length && left--) {
    const i = pop(); if (shut[i] === turn) continue; shut[i] = turn; if (i === b) { const l: number[] = []; for (let j = b; j >= 0; j = from[j]) l.push(j); return l.reverse(); }
    const x = X(i); for (let e = 0; e < 4; e++) {
      const j = e === 0 ? i + 1 : e === 1 ? i - 1 : e === 2 ? i + N : i - N; if (j < 0 || j >= N * N || (e === 0 && x === N - 1) || (e === 1 && !x) || shut[j] === turn) continue;
      const r = c.road[j], o = q.occ[j]; if (!r && c.ground[j] === SEA) continue; const alley = !r && o && o !== goal && o !== home && !open(c, o) ? 40 : 0; const up = Math.abs(c.elev[i] - c.elev[j]); if (up > 1 && !(r && c.road[i])) continue;
      const t = cost[i] + STEP[r] + alley + (up && !r ? 8 : 0) + (c.tree[j] && !r ? 4 : 0); if (seen[j] !== turn || t < cost[j]) { seen[j] = turn; cost[j] = t; from[j] = i; push(j, t + far(j)); }
    }
  }
  return null;
}

const lands = new WeakMap<City, { hour: number; land: Uint8Array }>();
/** What can be walked to from the town hall, looked at again every hour: a bridge opens the other bank. Nobody sets off for what is across the water. */
export function reach(c: City): Uint8Array {
  const hour = Math.floor(c.tick / HOUR), k = lands.get(c); if (k?.hour === hour) return k.land; const land = new Uint8Array(N * N), l = [c.lots.find((q) => q.kind === 'hall')!.door]; land[l[0]] = 1;
  while (l.length) { const i = l.pop()!, x = X(i); for (const j of [x < N - 1 ? i + 1 : -1, x ? i - 1 : -1, i + N < N * N ? i + N : -1, i - N]) if (j >= 0 && !land[j] && (c.road[j] || c.ground[j] !== SEA) && (Math.abs(c.elev[i] - c.elev[j]) < 2 || (c.road[i] && c.road[j]))) { land[j] = 1; l.push(j); } }
  lands.set(c, { hour, land }); return land;
}
