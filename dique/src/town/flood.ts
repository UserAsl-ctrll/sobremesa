/** Walking the streets from a door outwards, the quickest way first. Everything that has to be near something is found like this. */
import { N, ROADS } from './data.ts';
import { net, type City, type Lot } from './city.ts';

const dist = new Int32Array(N * N), from = new Int32Array(N * N), seen = new Int32Array(N * N); let turn = 0;
const rows: number[][] = Array.from({ length: 64 }, () => []);
/** What a tile of street costs to cross: more when it is packed, up to four times. */
export const slow = (c: City, i: number) => { const r = ROADS[c.road[i]], q = c.traffic[i] / r.room; return Math.round(r.step * (1 + Math.min(3, q * q))); };
/** Visits every building it reaches, nearest first, until told to stop. `far` is about four for each tile of street. */
export function walk(c: City, start: number, far: number, visit: ((l: Lot, d: number) => boolean | void) | null, tile?: (i: number, d: number) => void) {
  if (start < 0) return; const q = net(c); turn++; for (const r of rows) r.length = 0;
  dist[start] = 0; from[start] = -1; seen[start] = turn; rows[0].push(start);
  for (let d = 0, left = 1; left && d <= far; d++) {
    const r = rows[d & 63];
    for (let k = 0; k < r.length; k++) {
      const i = r[k]; left--; if (dist[i] !== d) continue;
      if (tile) tile(i, d); if (visit) { const l = q.doors.get(i); if (l) for (const b of l) if (visit(b, d)) return; }
      const x = i % N; for (let e = 0; e < 4; e++) { const j = e === 0 ? i + 1 : e === 1 ? i - 1 : e === 2 ? i + N : i - N; if (j < 0 || j >= N * N || (e === 0 && x === N - 1) || (e === 1 && !x) || !c.road[j]) continue; const t = d + slow(c, j); if (seen[j] !== turn || dist[j] > t) { seen[j] = turn; dist[j] = t; from[j] = i; rows[t & 63].push(j); left++; } }
    }
    r.length = 0;
  }
}
/** The way back from a place the last walk reached. */
export function trail(to: number): number[] { const l: number[] = []; if (seen[to] !== turn) return l; for (let i = to; i >= 0; i = from[i]) l.push(i); return l.reverse(); }
export const tread = (c: City, to: number, n: number) => { if (seen[to] === turn) for (let i = to; i >= 0; i = from[i]) c.traffic[i] += n; };
