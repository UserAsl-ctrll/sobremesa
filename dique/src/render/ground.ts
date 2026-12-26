/** The ground, painted once per 16 x 16 piece and kept until a road or the season changes it. */
import { CHUNK, N } from '../sim/data.ts';
import { hash, noise } from '../sim/rng.ts';
import { ABROAD } from '../sim/data.ts';
import { CANAL, FERTILE, PAVE, ROCK, RUINS, SEA, at, type State } from '../sim/state.ts';
import { LIFT, type View } from './camera.ts';
import { stained } from './scars.ts';
import { canvas, mix, rgb, shade, type RGB } from './paint.ts';

/** Grass from dark to light for each season. */
const GRASS = [['#66833B', '#7D9A46', '#93AE52', '#ABC364'], ['#7F8A3C', '#98A048', '#AFB356', '#C6C66C'], ['#8A7434', '#A48A3F', '#BC9F4C', '#D0B662'], ['#AFC0BE', '#CBD8D8', '#E0E9E9', '#F3F8F8']].map((l) => l.map(rgb));
/** Land with nothing alive on it, and land that is only thirsty. Under snow both go pale. */
const ASH = ['#575350', '#6A645D', '#7D756B', '#91887B'].map(rgb), DRY = ['#8F7447', '#A58A57', '#B99E69', '#CBB380'].map(rgb), SNOW = rgb('#DDE5E6');
const BARE = [ASH, DRY].map((l) => [l, l.map((c) => mix(c, SNOW, 0.55))]);
const DIRT = [rgb('#B58F5A'), rgb('#CCA76C'), rgb('#DDBC82'), rgb('#E8CC97')], SAND = [rgb('#DDBF85'), rgb('#EBD29C'), rgb('#F4E0B2')], CLIFF = [rgb('#4F4C49'), rgb('#6C6862'), rgb('#88837B'), rgb('#A39D92')], STONE = rgb('#BDB8AA'), PLANK = rgb('#A47747'), SOIL = rgb('#8A6442');
const SHOAL = rgb('#62CBC8'), MID = rgb('#33A3B2'), DEEP = rgb('#20809A'), ABYSS = rgb('#1B6D8A'), FOAM = rgb('#E6F6F2'), FALL = [rgb('#5CC6D2'), rgb('#A8E4E8'), rgb('#E9FAF9'), rgb('#3FAFC0')], RUN = [rgb('#3DAFBD'), rgb('#55C2CB'), rgb('#7FD8DA')];
const FLOWER = [rgb('#F3EBD0'), rgb('#EDC35A'), rgb('#DE8AA0')];
export const PIECE_W = 512, PIECE_H = 30 * 8 + 16 + 15 * LIFT + 150;
export const pieceAt = (v: View, cx: number, cy: number): [number, number] => (v === 'iso' ? [(cx - cy) * 16 * CHUNK - 256, (cx + cy) * CHUNK * 8 - 15 * LIFT - 8] : [cx * 256 - 8, cy * 256 - 8]);

/** How far each tile of water is from the shore. */
const shores = new WeakMap<Uint8Array, Uint8Array>();
export function shore(s: State): Uint8Array {
  let d = shores.get(s.ground); if (d) return d;
  d = new Uint8Array(N * N).fill(20); let l: number[] = [];
  for (let i = 0; i < N * N; i++) if (s.ground[i] < CANAL) { d[i] = 0; l.push(i); }
  for (let n = 1; n < 20 && l.length; n++) { const m: number[] = []; for (const i of l) for (const j of [i + 1, i - 1, i + N, i - N]) if (j >= 0 && j < N * N && Math.abs((j % N) - (i % N)) < 2 && d[j] > n) { d[j] = n; m.push(j); } l = m; }
  shores.set(s.ground, d); return d;
}
/** Height of a street between two steps, in tiles, so that ramps are slopes. */
export function slope(s: State, x: number, y: number, a: number, b: number): number {
  const i = at(x, y), e = s.elev[i], r = s.road[i]; if (!r || r === 5) return e;
  let z = e;
  for (const [d, t] of [[a < 0 ? -1 : 1, Math.abs(a)], [b < 0 ? -N : N, Math.abs(b)]]) { const j = i + d; if (s.road[j] && s.road[j] !== 5 && Math.abs(s.elev[j] - e) === 1) z += (s.elev[j] - e) * t; }
  return z;
}

/** A tile of moving water, `h` pixels above its bed. Where the bank in front is higher, the bank hides its edge. */
const sheets = new Map<string, HTMLCanvasElement>();
export function sheet(view: View, x: number, y: number, h: number, bank: number, mud: boolean): HTMLCanvasElement {
  const iso = view === 'iso', cut = Math.max(0, LIFT - h), key = [view, x & 3, y & 3, bank && cut, bank, mud].join(), old = sheets.get(key); if (old) return old;
  const c = canvas(iso ? 32 : 16, 16), g = c.getContext('2d')!, tone = mud ? [rgb('#4FA3AE'), rgb('#69B8BC'), rgb('#A4DAD2')] : RUN;
  for (let v = 0; v < 16; v++) for (let u = 0; u < 16; u++) {
    if (iso && ((bank & 4 && v + cut > 15) || (bank & 2 && u + cut > 15))) continue;
    const U = (x & 3) * 16 + u, V = (y & 3) * 16 + v, f = noise(U / 11, V / 2.6, 6), rim = !mud && ((bank & 1 && v < 2) || (bank & 4 && v + (iso ? cut : 0) > 13)), q = rim ? (hash(U, V, 5) > 0.4 ? FOAM : RUN[2]) : tone[f > 0.66 ? 2 : f > 0.4 ? 1 : 0];
    g.fillStyle = `rgb(${q[0]},${q[1]},${q[2]})`; if (iso) g.fillRect(15 + u - v, (u + v) >> 1, 2, 1); else g.fillRect(u, v, 1, 1);
  }
  if (sheets.size > 600) sheets.clear(); sheets.set(key, c); return c;
}

export function piece(s: State, view: View, cx: number, cy: number, season: number): HTMLCanvasElement { const g = paints(s, view, cx, cy, season); for (;;) { const r = g.next(); if (r.done) return r.value; } }
/** The same, a few tiles at a time, for land that changes while it is being looked at. */
export function* paints(s: State, view: View, cx: number, cy: number, season: number): Generator<void, HTMLCanvasElement> {
  const iso = view === 'iso', [ox, oy] = pieceAt(view, cx, cy), W = iso ? PIECE_W : 256, H = iso ? PIECE_H : 256, c = canvas(W, H), g = c.getContext('2d')!, im = g.createImageData(W, H), px = new Uint32Array(im.data.buffer), far = shore(s);
  const pack = (q: RGB) => (255 << 24) | (Math.min(255, q[2]) << 16) | (Math.min(255, q[1]) << 8) | Math.min(255, q[0] | 0);
  const dot = (x: number, y: number, q: number) => { x -= ox; y -= oy; if (x >= 0 && y >= 0 && x < W && y < H) px[y * W + x] = q; };
  const green = GRASS[season], bare = BARE.map((l) => l[+(season === 3)]), alive = (j: number) => (s.towns && j % N >= ABROAD ? 3 : s.life[j] & 7), x0 = cx * CHUNK, y0 = cy * CHUNK, tile = (x: number, y: number) => (x < 0 || y < 0 || x >= N || y >= N ? -1 : at(x, y));
  const list: number[] = []; for (let y = y0; y < y0 + CHUNK; y++) for (let x = x0; x < x0 + CHUNK; x++) list.push(at(x, y));
  if (iso) list.sort((a, b) => (a % N) + ((a / N) | 0) - (b % N) - ((b / N) | 0));
  let done = 0;
  for (const i of list) {
    if (++done % 16 === 0) yield;
    const x = i % N, y = (i / N) | 0, k = s.ground[i], e = s.elev[i], r = s.road[i], wet = k >= CANAL && r !== 4, n = [tile(x, y - 1), tile(x + 1, y), tile(x, y + 1), tile(x - 1, y)], G = (j: number) => (j < 0 ? k : s.ground[j]), E = (j: number) => (j < 0 ? e : s.elev[j]), P = (j: number) => j >= 0 && s.road[j] > 0;
    // Rock, ruins and stone take the tone of the land they stand on.
    const own = alive(i), about = k === ROCK || k === RUINS ? Math.max(...n.map((j) => (j < 0 ? 0 : alive(j)))) : own, grass = about >= 2 ? green : bare[about];
    const join = n.map(P), sh = k === SEA ? [far[i], ...n.map((j) => (j < 0 ? far[i] : far[j]))] : null, flat = !r || r > 3;
    const plain = (u: number, v: number): RGB => {
      const U = x * 16 + u, V = y * 16 + v, h = hash(U, V, 5);
      if (wet) {
        if (k === SEA) {
          const a = u / 15 - 0.5, b = v / 15 - 0.5, d = sh![0] + (a > 0 ? (sh![2] - sh![0]) * a : (sh![0] - sh![4]) * a) + (b > 0 ? (sh![3] - sh![0]) * b : (sh![0] - sh![1]) * b) + (noise(U / 13, V / 13, 3) - 0.5) * 1.6;
          const edge = d - 0.5; if (edge < 0.16 || (edge > 0.62 && edge < 0.72 && h > 0.35)) return FOAM;
          const t = d + (noise((U - V) / 26, (U + V) / 9, 8) - 0.5) * 2.2; return t < 1.3 ? SHOAL : t < 2.3 ? mix(SHOAL, MID, 0.55) : t < 4.2 ? MID : t < 8 ? DEEP : ABYSS;
        }
        // The bed of the canal; how much water runs over it changes all the time, so draw.ts lays it on top.
        if (e > 0) { const c = Math.floor(U / 6 + (Math.floor(V / 5) % 2) * 0.5), b = shade(STONE, 0.5 + hash(c, Math.floor(V / 5), 8) * 0.14); return V % 5 === 0 || (U + (Math.floor(V / 5) % 2) * 3) % 6 === 0 ? shade(STONE, 0.4) : mix(b, rgb('#3F6B5E'), noise(U / 9, V / 9, 3) * 0.55); }
        const f = noise(U / 11, V / 2.6, 6), rim = (v < 2 && G(n[0]) < CANAL) || (v > 13 && G(n[2]) < CANAL); if (rim) return h > 0.4 ? FOAM : RUN[2];
        if (E(n[3]) > e && G(n[3]) >= CANAL && u < 5 + h * 5) return h > 0.3 ? FOAM : FALL[1];
        return RUN[f > 0.66 ? 2 : f > 0.4 ? 1 : 0];
      }
      if (r === 4) { const along = s.road[n[0]] === 4 || s.road[n[2]] === 4 || (join[0] && join[2]), p = along ? v : u, q = along ? u : v; if (q < 1 || q > 14) return shade(PLANK, 0.6); return p % 4 === 0 ? shade(PLANK, 0.62) : shade(PLANK, 0.92 + hash(U >> (along ? 9 : 2), V >> (along ? 2 : 9), 3) * 0.22); }
      if (r && r < 4) {
        // A street is a blob that reaches towards its neighbours, with a ragged edge.
        const a = u - 7.5, b = v - 7.5, half = 6.6 + (noise(U / 4, V / 4, 2) - 0.5) * 3.4, m = Math.max(Math.abs(a) - (a < 0 ? (join[3] ? 9 : 0) : join[1] ? 9 : 0), 0), q = Math.max(Math.abs(b) - (b < 0 ? (join[0] ? 9 : 0) : join[2] ? 9 : 0), 0);
        const ew = join[1] || join[3], ns = join[0] || join[2], ok = (ew && Math.abs(b) < half && m < half) || (ns && Math.abs(a) < half && q < half) || a * a + b * b < half * half;
        if (ok || k === PAVE) {
          const lim = Math.min(ew ? half - Math.abs(b) : 9, ns ? half - Math.abs(a) : 9);
          if (r === 1 && k !== PAVE) { if (lim < 1.3 && !(ew && ns)) return DIRT[0]; const rut = ew && !ns ? Math.abs(Math.abs(b) - 3) < 1 : ns && !ew ? Math.abs(Math.abs(a) - 3) < 1 : false, f = noise(U / 6, V / 6, 4); return rut && h > 0.25 ? DIRT[1] : h > 0.985 ? DIRT[0] : f > 0.62 ? DIRT[3] : f > 0.32 ? DIRT[2] : DIRT[1]; }
          const w = r === 3 ? 8 : 5, col = (U + (((V / w) | 0) % 2) * (w >> 1)) % w, base = shade(r === 3 ? rgb('#D6D2C4') : STONE, 0.93 + hash((U + (((V / w) | 0) % 2) * (w >> 1)) / w | 0, V / w | 0, 7) * 0.14);
          if (k !== PAVE) return r === 3 && ((ew && !ns && Math.abs(b) < 1) || (ns && !ew && Math.abs(a) < 1)) ? grass[1] : col === 0 || V % w === 0 ? shade(STONE, 0.74) : base;
        }
      }
      if (k === PAVE) { const a = U % 16, b = V % 16, q = 0.95 + hash((U / 16) | 0, (V / 16) | 0, 4) * 0.13; if (a === 0 || b === 0) return h > 0.93 ? grass[1] : shade(STONE, 0.8); return h > 0.985 ? shade(STONE, 0.8) : shade(r > 1 ? rgb('#CFCBBD') : STONE, q); }
      if (k === 1) { const f = noise(U / 9, V / 9, 4); return h > 0.985 ? DIRT[0] : f > 0.6 ? SAND[2] : f > 0.3 ? SAND[1] : SAND[0]; }
      // Its edges wander: each speck asks the tile a jittered step away.
      const ju = u + (noise(U / 6, V / 6, 21) - 0.5) * 15, jv = v + (noise(U / 6, V / 6, 22) - 0.5) * 15, side = n[ju < 0 ? 3 : ju > 15 ? 1 : jv < 0 ? 0 : jv > 15 ? 2 : -1] ?? i, L = k < CANAL && side >= 0 && (s.ground[side] === 0 || s.ground[side] === FERTILE) ? alive(side) : own;
      if (L < 2 && k !== ROCK && k !== RUINS && k !== 1) {
        const f = noise(U / 15, V / 15, 9) * 0.6 + noise(U / 5, V / 5, 10) * 0.4, c = bare[L], crack = Math.abs(noise(U / 7, V / 7, 23) - 0.5) < 0.022;
        return crack ? shade(c[0], 0.82) : h > 0.985 ? c[3] : L === 1 && season < 3 && hash(U >> 1, V >> 1, 12) > 0.972 ? green[1] : c[f > 0.6 ? 3 : f > 0.42 ? 2 : f > 0.27 ? 1 : 0];
      }
      if (L === 2 && k !== ROCK && k !== RUINS && k !== 1 && noise(U / 4, V / 4, 24) > 0.53) return bare[1][h > 0.5 ? 2 : 1];
      if (k === FERTILE && flat) { const q = V % 5; return q < 2 ? shade(SOIL, 0.8) : q === 3 && U % 4 < 2 && season < 3 ? grass[h > 0.5 ? 3 : 1] : SOIL; }
      if (k === ROCK) { const f = noise(U / 5, V / 5, 6); return f > 0.62 ? CLIFF[3] : f > 0.34 ? CLIFF[2] : h > 0.6 ? grass[1] : CLIFF[1]; }
      if (k === RUINS) { const f = noise(U / 6, V / 6, 6); return h > 0.95 ? rgb('#A8623C') : h > 0.91 ? CLIFF[2] : f > 0.6 ? DIRT[0] : f > 0.35 ? rgb('#A98A62') : grass[0]; }
      // Stone kerb along the canal.
      if ((G(n[2]) === CANAL && v > 11) || (G(n[0]) === CANAL && v < 4)) return (u === 0 || v === 12 || v === 3) ? shade(STONE, 0.66) : shade(STONE, 0.95 + hash(x, y, 2) * 0.12);
      const f = noise(U / 17, V / 17, 9) * 0.65 + noise(U / 5, V / 5, 10) * 0.35, t = hash(U >> 1, V >> 1, 12);
      if (t > (L > 3 ? 0.982 : 0.996) && season < 3) return FLOWER[(h * 3) | 0];
      if (L > 3 && season < 3 && noise(U / 5, V / 5, 25) > 0.66) return shade(green[0], 0.9);
      if (t > 0.93) return grass[f > 0.5 ? 1 : 0]; if (t < 0.05) return grass[3];
      return grass[f > 0.56 ? 2 : f > 0.4 ? (h > 0.12 ? 1 : 2) : h > 0.2 ? 1 : 0];
    };
    const color = !s.stain[i] || wet || r ? plain : (u: number, v: number) => stained(s, i, plain(u, v), u, v, season);
    for (let v = 0; v < 16; v++) for (let u = 0; u < 16; u++) {
      const q = pack(color(u, v));
      if (!iso) { dot(x * 16 - 8 + u, y * 16 - 8 + v, (E(n[1]) < e && u === 15) || (E(n[2]) < e && v === 15) ? pack(CLIFF[0]) : (E(n[3]) > e + 1 && u < 4) || (E(n[0]) > e + 1 && v < 4) ? pack(shade(color(u, v), 0.72)) : q); continue; }
      const z = r && r < 4 ? slope(s, x, y, (u - 7.5) / 16, (v - 7.5) / 16) : e, X = (x - y) * 16 + u - v, Y = (x + y) * 8 - 8 + ((u + v) >> 1) - Math.round(z * LIFT);
      const dark = !wet && ((E(n[3]) > e + 1 && u < 3) || (E(n[0]) > e + 1 && v < 3)) ? pack(shade(color(u, v), 0.72)) : q;
      dot(X, Y, dark); dot(X + 1, Y, dark); if (z !== e) { dot(X, Y + 1, dark); dot(X + 1, Y + 1, dark); }
    }
    if (!iso) continue;
    // The drop in front: rock with a lip of grass, blocks on the quay, or falling water.
    for (const right of [false, true]) {
      const j = n[right ? 1 : 2], ramp = j >= 0 && s.road[j] > 0 && s.road[j] < 4, both = ramp && r > 0 && r < 4, drop = (e - E(j)) * LIFT + (ramp && !both && e >= E(j) ? LIFT : 0); if (j < 0 || drop <= 0) continue;
      const fall = wet && s.ground[j] >= CANAL && e === 0, built = k === PAVE || r === 4 || ((k === CANAL || s.ground[j] === CANAL) && !fall), base = (right ? y : x) * 16;
      for (let a = 0; a < 16; a++) {
        const u = right ? 15 : a, v = right ? a : 15, zz = r && r < 4 ? Math.round((slope(s, x, y, (u - 7.5) / 16, (v - 7.5) / 16) - e) * LIFT) : 0, X = (x - y) * 16 + u - v, Y = (x + y) * 8 - 8 + ((u + v) >> 1) - e * LIFT + 1, A = base + a, lip = k === 1 ? 0 : 2 + Math.floor(hash(A >> 1, i, 3) * 5);
        
        for (let d = -zz; d < drop; d++) {
          let q: RGB;
          if (both) q = DIRT[1];
          else if (k === 1) q = d > drop - 3 ? FOAM : shade(SAND[0], 0.92);
          else if (fall) { const f = hash(A >> 1, d >> 3, 4); q = d < 2 ? FALL[2] : d > drop - 4 ? (f > 0.3 ? FALL[2] : FALL[1]) : FALL[f > 0.7 ? 2 : f > 0.42 ? 1 : f > 0.2 ? 0 : 3]; }
          else if (built) { q = d < 2 ? shade(STONE, 1.15) : (d % 7 === 2 || (A + ((d / 7) | 0) * 5) % 12 === 0) ? shade(STONE, 0.6) : shade(STONE, hash((A + ((d / 7) | 0) * 5) / 12 | 0, (d / 7) | 0, 3) * 0.16 + 0.84); if (d > drop - 3) q = mix(q, rgb('#4F6B52'), 0.5); if (right) q = shade(q, 0.8); }
          else if (d < lip && k !== PAVE) q = d === lip - 1 ? shade(grass[0], 0.72) : r && r < 4 ? DIRT[0] : grass[right ? 0 : hash(A, d, 2) > 0.5 ? 1 : 0];
          else {
            // Boulders: each point belongs to the nearest of a few jittered centres, lit from above.
            const bx = A / 8, by = (d + e * 5) / 13; let a1 = 9, a2 = 9, cid = 0, up2 = 0;
            for (let gy = Math.floor(by) - 1; gy <= by + 1; gy++) for (let gx = Math.floor(bx) - 1; gx <= bx + 1; gx++) { const jx = gx + 0.15 + hash(gx, gy, 31) * 0.7, jy = gy + 0.15 + hash(gx, gy, 32) * 0.7, w2 = Math.abs(bx - jx) + Math.abs(by - jy) * 0.8; if (w2 < a1) { a2 = a1; a1 = w2; cid = hash(gx, gy, 33); up2 = by - jy; } else if (w2 < a2) a2 = w2; }
            q = a2 - a1 < 0.13 ? CLIFF[0] : up2 < -0.22 ? CLIFF[3] : up2 < 0.12 ? CLIFF[cid > 0.45 ? 3 : 2] : CLIFF[cid > 0.7 ? 2 : 1];
            if (hash(A, d, 9) > 0.95) q = grass[0]; if (d > drop - 4 && hash(A, d, 11) > 0.55) q = shade(grass[0], 0.8); q = shade(q, right ? 0.78 : 1); if (d < lip + 3) q = shade(q, 0.72);
          }
          const w = pack(q); dot(X, Y + d, w); dot(X + 1, Y + d, w);
        }
      }
    }
  }
  g.putImageData(im, 0, 0);
  return c;
}
