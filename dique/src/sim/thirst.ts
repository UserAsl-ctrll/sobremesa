/**
 * Water put by, and water to come. A cistern keeps it, catches the rain and gives it to whoever lives far from a shop.
 * One that serves people outside the wall also keeps meals: with the gates shut they have nothing else.
 * The forecast runs the real canal ahead (hydro.ts), so it knows when the pumps will start to choke; the best position
 * of the sluices is found by trying them all. Nothing here is random.
 */
import { DAY, KIND, SEASONS, TIERS } from './data.ts';
import { lately, mark } from './chronicle.ts';
import { basin, draw, fall, surging } from './hydro.ts';
import { route } from './path.ts';
import { D, get, has, make, use, type Building, type Citizen, type State } from './state.ts';
import { seasonOf } from './time.ts';

/** What one person gets through in a day, and what a cistern holds at each tier. */
export const SIP = 1.9, HOLDS = [0, 60, 100, 140, 180], AHEAD = 6;
/** A storm fills in a day this much; how far a cistern sends its water; how much farther a shop may be before people prefer the cistern. */
const STORM = 50;
export const LEND = 26, FARTHER = 20;
export const isCistern = (b: Building) => b.kind === 'cistern' && b.tier > 0;
export const holds = (b: Building) => (b.kind === 'cistern' ? HOLDS[b.tier] : 0);
/** What each cistern catches in a day. */
export const rain = (s: State) => SEASONS[seasonOf(s)].rain + (s.storm > 0 ? STORM : 0);
const PER = 30;
/** Called every 30 ticks. */
export function rains(s: State) {
  const n = (rain(s) * PER) / DAY; if (!n) return;
  for (const b of s.buildings) if (isCistern(b) && b.mode !== 'quarantine') { const k = Math.min(n, holds(b) - has(b.stock, 'water')); if (k > 0) make(s, b.stock, 'water', k); }
}
/** Someone drinks or eats straight from a cistern until they have had enough. It is free. */
export function serve(s: State, c: Citizen, b: Building) {
  for (let k = 0; k < 3 && c.thirst > 38 && has(b.stock, 'water') >= 1; k++) { use(s, b.stock, 'water', 1); c.thirst = Math.max(0, c.thirst - 62); }
  if (c.hunger > 55 && has(b.stock, 'meals') >= 1) { use(s, b.stock, 'meals', 1); c.hunger = Math.max(0, c.hunger - 62); }
  if (s.shut && cutOff(s).includes(c.home) && !lately(s, ['cistern'], 4)) mark(s, 'cistern', 'Con las puertas cerradas, fuera tiran de su depósito', 'good', lately(s, ['wave', 'omen'], 1), b.x, b.y);
}

// ---------------------------------------------------------------- Who is left outside

const cut = new WeakMap<Uint8Array, { key: string; l: number[] }>();
/** The homes that cannot get into town once every gate is shut. */
export function cutOff(s: State): number[] {
  const key = `${Math.floor(s.tick / 600)},${D(s).version}`, old = cut.get(s.wall); if (old?.key === key) return old.l;
  const h = s.buildings.find((b) => b.kind === 'command'), t: State = { ...s, gate: s.gate.map((g) => (g ? 4 : 0)) };
  const l = h ? s.buildings.filter((b) => KIND[b.kind].beds && b.tier > 0 && !KIND[b.kind].away && !route(t, b.x, b.y, h.x, h.y, h.w, h.h)).map((b) => b.id) : [];
  cut.set(s.wall, { key, l }); return l;
}
const far = (a: Building, b: Building) => Math.abs(a.x - b.x) + Math.abs(a.y - b.y);
/** The meals a cistern keeps: three for each neighbour who would be left outside. */
export function larder(s: State, b: Building): number {
  if (!isCistern(b)) return 0;
  const l = cutOff(s).filter((id) => { const h = get(s, id); return h && far(h, b) < LEND; }); return l.length ? Math.min(36, 3 * s.citizens.filter((c) => l.includes(c.home)).length) : 0;
}
/** Those who would go thirsty behind a shut gate: nobody has put water by on their side. */
export function dryside(s: State): { home: Building; n: number } | null {
  const l = cutOff(s).map((id) => get(s, id)).filter((b): b is Building => !!b && !s.buildings.some((q) => q.kind === 'cistern' && far(q, b) < LEND));
  const n = s.citizens.filter((c) => l.some((b) => b.id === c.home)).length; return n ? { home: l[0], n } : null;
}

// ---------------------------------------------------------------- What is coming

export interface Ahead { /** Days until there is none left; AHEAD or more, none in sight. */ days: number; /** Days of water put by, every half day from now. */ line: number[]; make: number; use: number; /** The canal is what runs short. */ canal: boolean; /** How well the pumps draw, on average. */ pull: number; spill: number; mills: number }
type Gates = State['canal']['gate'];
const STEP = 20;
/** The next days with the sluices as given: what the pumps can draw, and how long what is put by will last. */
export function ahead(s: State, gate: Gates = s.canal.gate, span = AHEAD): Ahead {
  const pumps = s.buildings.filter((b) => b.kind === 'pump' && b.tier > 0).map((b) => ({ r: basin(s, b), e: TIERS[b.tier].eff })), drain = [0, 1, 2, 3].map((r) => pumps.filter((p) => p.r === r).length), wheels = s.buildings.filter((b) => b.kind === 'mill' && b.tier > 0).map((b) => basin(s, b));
  const all = pumps.reduce((n, p) => n + p.e, 0) || 1, c = { level: [...s.canal.level], gate: [...gate] as Gates, flow: [...s.canal.flow] }, t: State = { ...s, canal: { ...s.canal, ...c } };
  const pull = () => pumps.reduce((n, p) => n + p.e * (p.r < 0 ? 0.5 : draw(c.level[p.r])), 0) / all;
  // Since the start there may not have been a whole day to go by; at first, what is made is taken to be enough.
  const seen = 1 - Math.exp(-s.tick / DAY) || 1, people = Math.max(1, s.citizens.length * SIP), out = Math.max(people, has(s.flowOut, 'water') / seen), made = s.tick < DAY * 0.75 ? out : has(s.flowIn, 'water') / seen;
  // With raw water to spare the pumps can lose some of their pull and nothing happens.
  const own = s.buildings.filter((b) => b.kind === 'pump' && b.tier > 0), slack = own.reduce((n, b) => n + has(b.stock, 'rawWater'), 0) / Math.max(1, own.length) > 15, now = Math.max(0.12, pull()), tanks = s.buildings.filter(isCistern).length;
  let left = s.buildings.reduce((n, b) => n + (KIND[b.kind].away ? 0 : has(b.stock, 'water')), 0), days = AHEAD + 1, sum = 0, spill = 0, mills = 0, k = 0, low = 1; const line = [left / people];
  for (let q = STEP; q <= span * DAY; q += STEP) {
    t.tick += STEP; if (t.storm > 0) t.storm = Math.max(0, t.storm - STEP); fall(t, c, drain, STEP);
    const p = pull(); sum += p; k++; low = Math.min(low, p); if (c.level.some((v, r) => r < 3 && v > 99 && !surging(t) && gate[r] === 0)) spill++; mills += wheels.reduce((n, r) => n + (r < 0 ? 0 : Math.min(1, c.flow[r] / 45)), 0) / (wheels.length || 1);
    left += ((made * Math.min(slack ? 1 : 1.5, (slack ? 1.6 : 1) * (p / now)) + tanks * SEASONS[seasonOf(t)].rain - out) * STEP) / DAY;
    if (left <= out * 0.1 && days > AHEAD) days = q / DAY;
    if (q % (DAY / 2) === 0) line.push(Math.max(0, left) / people);
  }
  return { days, line, make: made, use: out, canal: low < now * 0.8 || now < 0.45, pull: sum / k, spill: spill / k, mills: mills / k };
}
const memo = new WeakMap<Float32Array, { key: string; a: Ahead; g: Gates | null }>();
const key = (s: State) => [Math.floor(s.tick / 60), s.canal.gate.join(''), D(s).version].join();
const both = (s: State) => {
  const k = key(s), old = memo.get(s.flood); if (old?.key === k) return old;
  const a = ahead(s), v = { key: k, a, g: s.surge || !s.buildings.some((b) => b.kind === 'pump' && b.tier > 0 && basin(s, b) >= 0) ? null : best(s) }; memo.set(s.flood, v); return v;
};
export const forecast = (s: State) => both(s).a;
/** A clearly better position for the sluices, if there is one. */
export const sluices = (s: State) => both(s).g;
const LOOK = 3;
function best(s: State): Gates | null {
  const worth = (g: Gates) => { const a = ahead(s, g, LOOK); return a.pull + a.mills * 0.15 - a.spill * 0.4; }, was = worth(s.canal.gate); let top = was * 1.12 + 0.03, out: Gates | null = null;
  for (let n = 0; n < 16; n++) {
    const g = s.canal.gate.map((v, r) => (s.wild.jam[r] > s.tick ? v : (n >> r) & 1)) as Gates, moved = g.filter((v, r) => v !== s.canal.gate[r]).length; if (!moved) continue;
    const v = worth(g) - moved * 0.01; if (v > top) { top = v; out = g; }
  }
  return out;
}
/** Puts the sluices as an order says: «set1011». One that is jammed stays as it is. */
export function turnTo(s: State, order: string) { for (let r = 0; r < 4; r++) if (s.wild.jam[r] <= s.tick || !s.wild.jam[r]) s.canal.gate[r] = +order[3 + r] as 0 | 1 | 2; }
