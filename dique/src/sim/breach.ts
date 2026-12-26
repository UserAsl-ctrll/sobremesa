/** The stretch of wall they have chosen, and what is being done there. Leans on nothing but the state, so that anybody can ask. */
import type { Res } from './data.ts';
import { X, Y, type Building, type State, type Way } from './state.ts';

/** What a tower and a guard take away in a tick, how far each reaches and how much one round does. */
export const TOWER = { rate: 1.5, reach: 7.5, round: 15 }, GUARD = { rate: 9 / 14, reach: 4.5 };
/** The one that matters now: where they are, or where they will be. */
export const breachAt = (s: State): Way | null => (s.wave ? (s.wave.breaches ? null : s.wave.way ?? null) : s.omen?.way ?? null);
export const dist = (i: number, x: number, y: number) => Math.hypot(X(i) - x, Y(i) - y);
export const towersAt = (s: State, w: Way) => s.buildings.filter((b) => b.kind === 'tower' && dist(w.out, b.x, b.y) < TOWER.reach);
/** A tower they are putting up against what has been announced: it is worth nothing the day after. */
export const rushed = (s: State, b: Building) => { const w = b.kind === 'tower' && b.site && !b.tier ? breachAt(s) : null; return !!w && dist(w.out, b.x, b.y) < TOWER.reach; };
/** With something to finish at the wall, two more lend a hand until it is done. */
export const HELP = 2;
export const hurried = (s: State): boolean => { const w = s.omen?.way; return !!w && (s.works.some((k) => w.l.includes(k.i)) || s.buildings.some((b) => rushed(s, b))); };
/** In the first minutes the wall goes before anything else, and more hands go to it. */
export const opening = (s: State): boolean => !!s.guide && s.works.some((k) => k.what === 'wall');
/** There is something to finish before they come, with all that it takes already there. */
export const pressing = (s: State): boolean => { const w = s.omen?.way; return !!w && (s.works.some((k) => w.l.includes(k.i)) || s.buildings.some((b) => rushed(s, b) && Object.entries(b.site!.need).every(([r, n]) => (b.site!.got[r as Res] ?? 0) >= n! - 1e-6))); };
