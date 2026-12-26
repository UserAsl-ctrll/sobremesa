/**
 * The first ten minutes: one thing at a time, in the order in which the city needs them, and the first attack at the end.
 * Nothing here is staged. The boat, the kitchen and the attack follow the same rules as always; this only decides when, and keeps the rest quiet meanwhile.
 */
import { DAY } from './data.ts';
import { cannotLevy, levy } from './defence.ts';
import { cannotReady, ready } from './monsters.ts';
import { lay } from './sim.ts';
import { cannotPlant } from './green.ts';
import { X, Y, at, type State } from './state.ts';
import { admit, flee } from './towns.ts';
import { LEAD } from './wild.ts';
import { GAPS, cannotPlace } from './world.ts';

export type Beat = 'wall' | 'boat' | 'cook' | 'folk' | 'plant' | 'watch' | 'signs' | 'fight' | 'told';
export const BEATS: Beat[] = ['wall', 'boat', 'cook', 'folk', 'plant', 'watch', 'signs', 'fight', 'told'];
/** What can be done about the first attack: call neighbours to the wall, who learn from it if they live, or leave food outside, which costs what it costs and teaches nobody anything. A better wall is not offered: whoever builds has just put this one up and would not finish in time. */
export type How = 'levy' | 'bait';
/** How many come in the boat, how big the attack is, how long they wait for the wall to be up, how long the whole of it may take before the attack comes anyway, and how long the city is left alone afterwards, by the rest and by those outside. */
export const GUIDE = { folk: 4, wave: 12.5, wall: DAY, most: DAY * 3.4, calm: DAY * 1.5, next: DAY * 4 };
/** `boat` is the one that is coming, `yes` what was answered, `who` got off it, `how` what was done about the attack, `size` how strong those outside were before it, and `tale` how it went. */
export interface Guide { at: Beat; t: number; since: number; boat?: number; yes?: boolean; who?: number[]; how?: How; size?: number; tale?: number }

/** The two gaps left in the wall: the one by the beach is yours to close, and the builders see to the other. */
export const BEACH = GAPS.filter((i) => Y(i) > 60), NORTH = GAPS.filter((i) => Y(i) < 60);
export function begins(s: State) {
  s.guide = { at: 'wall', t: s.tick, since: s.tick }; s.autoWaves = false; for (const i of NORTH) lay(s, 'wall', i, 1);
  const t = s.towns.find((q) => q.kind === 'lighthouse'); if (t) { flee(s, t, 'del hambre', GUIDE.folk, false); s.guide.boat = s.skiffs.at(-1)?.id; }
}
/** Over, or not wanted. What was being kept away may come again, but not all at once. */
export function ends(s: State) {
  if (!s.guide) return; const early = !s.autoWaves; if (s.guide.size) s.waveSize = Math.max(s.guide.size, s.waveSize * (s.guide.size / GUIDE.wave)); delete s.guide; s.news = Math.max(s.news, s.tick + GUIDE.calm);
  s.autoWaves = true; s.nextWave = Math.max(s.nextWave, s.tick + (early ? DAY * 2 : GUIDE.next));
}
const to = (s: State, b: Beat) => {
  s.guide!.at = b; s.guide!.t = s.tick;
  if (b === 'signs') { s.autoWaves = true; s.nextWave = s.tick + LEAD - 1; s.guide!.size = s.waveSize; s.waveSize = GUIDE.wave; }
};
const boat = (s: State) => s.skiffs.find((q) => q.id === s.guide?.boat && q.people > 0);
/** Whoever got off that boat and is still here. */
export const landed = (s: State) => s.citizens.filter((c) => s.guide?.who?.includes(c.id));

/** What is asked for is done when the world says so, however it was done. */
const DONE: Record<Beat, (s: State, g: Guide) => boolean> = {
  wall: (s) => BEACH.every((i) => s.wall[i] || s.works.some((w) => w.i === i)),
  boat: (s, g) => g.yes !== undefined || !boat(s),
  cook: (s) => s.buildings.filter((b) => b.kind === 'bakery').length > 1,
  folk: () => false,
  plant: (s) => s.works.some((w) => w.what === 'plant' && !w.tier),
  watch: (s, g) => !s.works.some((w) => BEACH.includes(w.i)) || s.tick - g.t > GUIDE.wall,
  // When all of them take the food outside, there is no fight to be seen.
  signs: (s, g) => !!s.wave || (!s.omen && s.tick - g.t > LEAD),
  fight: (s) => !s.wave && !s.foes.length,
  told: () => false,
};
export function guide(s: State) {
  const g = s.guide; if (!g) return;
  if (g.yes && !g.who && !boat(s)) g.who = s.citizens.map((c) => c.id).sort((a, b) => a - b).slice(-GUIDE.folk);
  if (g.yes === undefined && g.at !== 'wall' && !boat(s)) g.yes = false;
  if (!s.autoWaves && s.tick - g.since > GUIDE.most) return to(s, 'signs');
  if (!DONE[g.at](s, g)) return;
  if (g.at === 'fight') g.tale = s.tales.at(-1)?.id;
  to(s, BEATS[BEATS.indexOf(g.at) + 1]);
}

// ---------------------------------------------------------------- What is asked for

/** The tiles to be touched, or none. */
export function spots(s: State): number[] {
  const g = s.guide; if (!g) return [];
  if (g.at === 'wall') return BEACH.filter((i) => !s.wall[i] && !s.works.some((w) => w.i === i));
  if (g.at !== 'plant') return [];
  const l: number[] = []; for (let y = 76; y < 80; y++) for (let x = 56; x < 60; x++) if (!cannotPlant(s, at(x, y))) l.push(at(x, y)); return l;
}
/** Touching any of them does it all. */
export function touch(s: State): string {
  const g = s.guide!, l = spots(s); let why = l.length ? '' : 'Ahí no se puede';
  for (const i of l) why = lay(s, g.at === 'plant' ? 'plant' : 'wall', i, g.at === 'plant' ? 0 : 1) || why; guide(s); return s.guide?.at === g.at && g.t !== s.tick ? why : '';
}
export function answerBoat(s: State, yes: boolean) { const b = boat(s), g = s.guide; if (!b || !g || g.yes !== undefined) return; g.yes = yes; admit(s, b, yes); guide(s); }
/** Where a second kitchen fits, close to the people. */
export function plot(s: State): number {
  let best = -1, d = 99; for (let y = 44; y < 72; y++) for (let x = 48; x < 78; x++) { const e = Math.hypot(x - 60, y - 60); if (e < d && !cannotPlace(s, 'bakery', x, y)) { best = at(x, y); d = e; } } return best;
}
/** Somebody to get to know: one of the boat if they are already here, and if not whoever is closing the wall. */
export const somebody = (s: State) => landed(s)[0] ?? s.citizens.find((c) => c.act === 'build') ?? s.citizens.find((c) => c.job === 'build') ?? s.citizens[0];
export function met(s: State) { if (s.guide?.at === 'folk') to(s, 'plant'); }
export function cannotChoose(s: State, k: How): string { return !s.omen ? 'Ya no vienen' : k === 'levy' ? cannotLevy(s) : cannotReady(s, 'scav'); }
export function choose(s: State, k: How): string { const g = s.guide, no = cannotChoose(s, k); if (no || !g) return no; g.how = k; return k === 'levy' ? levy(s) : ready(s, 'scav'); }
export const where = (s: State): [number, number] | null => {
  const g = s.guide, w = s.wave?.way ?? s.omen?.way; if (!g) return null;
  if (g.at === 'boat') { const b = boat(s); return b ? [b.x, b.y] : null; }
  if (g.at === 'signs' || g.at === 'fight') return w ? [X(w.i), Y(w.i)] : null;
  if (g.at === 'folk') { const c = somebody(s); return [c.x, c.y]; }
  const l = g.at === 'watch' ? BEACH : spots(s); return l.length ? [l.reduce((n, i) => n + X(i), 0) / l.length, l.reduce((n, i) => n + Y(i), 0) / l.length] : null;
};
