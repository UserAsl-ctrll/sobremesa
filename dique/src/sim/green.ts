/**
 * The land outside, dead since before anyone here was born, and how it comes back.
 * Each tile goes from ash to orchard in five steps. It climbs next to living land and near water, and slips back with drought, sludge and trampling.
 * The share of it that is green is what the whole game is about: it moves the chapters, calms the river and ends the story.
 */
import { mark } from './chronicle.ts';
import { ABROAD, DAY, N } from './data.ts';
import { foodDays, nearest } from './economy.ts';
import { route } from './path.ts';
import { hash } from './rng.ts';
import { remember } from './society.ts';
import { DIRTY } from './soil.ts';
import { D, X, Y, float, make, say, type State } from './state.ts';
import { seasonOf } from './time.ts';
import { AROUND, CHAPTERS, DAMP, GREEN, NEAR, RENTED, SEED, damp, grows, inn, life, yieldOf } from './valley.ts';

const set = (s: State, i: number, v: number, own: number) => { s.life[i] = v + own; };

/** Twenty times a day, every tile gets its chance. */
export function grow(s: State) {
  const q = seasonOf(s), d = damp(s), beat = Math.floor(s.tick / 60), sour = s.tick - s.spill < DAY ? 0.4 : 1, smoke = s.grid.burn > 0 ? 0.7 : 1;
  const pace = [0.066, 0.033, 0.057, 0.01][q] * sour * smoke * (s.free ? 1.25 : 1), low = s.canal.level[1] < 25, was = s.life.slice();
  let mine = 0, all = 0;
  for (let i = N + 1; i < N * N - N - 1; i++) {
    if (!grows(s, i)) continue; all++;
    const v = was[i] & 7, own = was[i] & RENTED, h = hash(i, beat, 61), wet = (d[i] <= DAMP && !low ? 1.7 : 1) * (0.45 + s.rich[i] / 100) * (s.foul[i] > DIRTY ? 0.15 : 1);
    if (s.flood[i] > 0.1 && v < SEED) set(s, i, SEED, own);
    else if (v < 4) {
      // It learns from what is next to it, and takes its seed.
      let n = 0, r = 0; for (const k of NEAR) { const w = was[i + k]; if ((w & 7) >= GREEN) { n++; if (w >= RENTED) r++; } }
      const p = v === SEED ? pace * wet * (1.5 + n) : v < SEED ? pace * wet * n * 0.9 : pace * wet * (n === 4 ? 0.12 : 0);
      if (h < p) set(s, i, v + 1, v >= SEED ? own : r * 2 > n ? RENTED : 0);
      // Seedlings nobody shelters burn in summer.
      else if (q === 1 && v === SEED && n < 2 && (d[i] > DAMP || low) && h > 0.975) set(s, i, 1, own);
    }
    if (v === 4 && !s.tree[i] && !s.road[i] && !D(s).occ[i] && !inn(i) && h > 0.996 && !s.zone[i]) { s.tree[i] = 1 + Math.floor(hash(i, 3, 4) * 9); D(s).version++; }
    if ((s.life[i] & 7) >= GREEN && s.life[i] < RENTED) mine++;
  }
  for (const f of s.foes) { const i = Math.round(f.y) * N + Math.round(f.x); if (grows(s, i) && life(s, i) > 1 && hash(i, beat, 62) < 0.5) s.life[i]--; }
  s.green = mine / Math.max(1, all); turnPage(s);
}
function turnPage(s: State) {
  const c = CHAPTERS[s.chapter + 1]; if (!c || s.green < c.at) return;
  s.chapter++; mark(s, `chapter:${c.id}`, `Capítulo ${s.chapter + 1}: ${c.name}`, 'good'); say(s, `Capítulo ${s.chapter + 1}: ${c.name}`, 'good');
  for (const q of s.citizens) remember(s, q, 'green');
}

// ---------------------------------------------------------------- Hands in the soil

export const PLANT = 2;
/** Why nothing can be planted there. */
export function cannotPlant(s: State, i: number): string {
  if (!grows(s, i)) return X(i) >= ABROAD ? 'Esa isla es de otros' : 'Ahí no agarra nada';
  if (s.road[i] || s.wall[i] || D(s).occ[i]) return 'Está ocupado';
  return life(s, i) >= GREEN ? 'Ya está verde' : '';
}
/** One trip plants the tile and everything around it. Where you chose the spot, it takes better. */
export function planted(s: State, i: number, chosen = true) {
  for (let v = -2; v <= 2; v++) for (let u = -2; u <= 2; u++) { const k = v * N + u; if (Math.abs(u) + Math.abs(v) < 4 && grows(s, i + k) && life(s, i + k) < SEED) set(s, i + k, SEED, 0); }
  for (const k of chosen ? [0, ...NEAR] : [0]) if (grows(s, i + k) && life(s, i + k) < GREEN) set(s, i + k, GREEN, 0);
}
/** When there is nothing more urgent, they plant on their own next to what already lives. */
export function tend(s: State) {
  if (!s.tend || s.foes.length || foodDays(s) < 0.8 || s.works.filter((w) => w.what === 'plant').length >= Math.min(8, s.crew.build * 2)) return;
  const d = damp(s); let best = -1, top = 0;
  for (let k = 0; k < 900; k++) {
    const i = Math.floor(hash(k, s.tick, 71) * N * N); if (X(i) < 2 || Y(i) < 2 || Y(i) > N - 3 || cannotPlant(s, i)) continue;
    let bare = 0, near = 0; for (const a of AROUND) if (grows(s, i + a)) { if (life(s, i + a) < SEED) bare++; } for (const a of NEAR) if (life(s, i + a * 3) >= SEED) near++;
    const v = (bare / 9) * (near ? 1.4 : 0.8) * (d[i] <= DAMP ? 1.4 : 1) - (Math.abs(X(i) - 62) + Math.abs(Y(i) - 58)) / 60; if (bare > 3 && v > top) { top = v; best = i; }
  }
  if (best >= 0 && nearest(s, 62, 60, 'biomass', PLANT) && route(s, 62, 60, X(best), Y(best), 1, 1)) s.works.push({ id: s.id++, what: 'plant', i: best, tier: 1, by: 0 });
}
/** Every morning the living land gives something back. */
export function gather(s: State) {
  const n = Math.floor(yieldOf(s)); if (n < 1) return;
  const b = s.buildings.find((q) => q.kind === 'warehouse' && q.tier > 0) ?? s.buildings.find((q) => q.kind === 'command'); if (!b) return; make(s, b.stock, 'biomass', n);
  float(s, b.x, b.y, `+${n} del campo`, 'good');
}
