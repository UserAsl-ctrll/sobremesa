/** What the story says (src/data/world.json), and what the living land and the company change in the rest of the simulation. */
import WORLD from '../data/world.json' with { type: 'json' };
import { ABROAD, N } from './data.ts';
import { hash } from './rng.ts';
import { CANAL, FERTILE, X, Y, type State } from './state.ts';

export interface Chapter { id: string; at: number; name: string; text: string }
export interface Faction { id: string; name: string; trade: string; color: string; text: string }
export const CHAPTERS = WORLD.chapters as Chapter[], GOAL = WORLD.goal, PROLOGUE = WORLD.prologue, FACTIONS = WORLD.factions as Faction[];

export const LIFE = ['Ceniza', 'Tierra seca', 'Brotes', 'Hierba', 'Vergel'] as const;
/** Added to a tile that grew from rented seed. */
export const RENTED = 8;
export const SEED = 2, GREEN = 3;
export const NEAR = [1, -1, N, -N], AROUND = [0, 1, -1, N, -N, N + 1, N - 1, -N + 1, -N - 1];
/** How far from the canal the ground is still damp. */
export const DAMP = 9;
export const life = (s: State, i: number) => s.life[i] & 7;
export const grows = (s: State, i: number) => (s.ground[i] === 0 || s.ground[i] === FERTILE) && X(i) < ABROAD;
export const inn = (i: number) => X(i) > 43 && X(i) < 88 && Y(i) > 39 && Y(i) < 75;

/** What there was on the first day: grass behind the wall, a green thread by the water, and ash. Also for old games. */
export function firstLife(s: State) {
  s.life = new Uint8Array(N * N); const d = damp(s);
  for (let i = 0; i < N * N; i++) { const x = X(i), y = Y(i), h = hash(x, y, 51), far = Math.max(44 - x, x - 87, 40 - y, y - 74, 0); s.life[i] = !grows(s, i) ? (x < ABROAD ? 0 : 3) : inn(i) ? (h < 0.12 ? 2 : h > 0.8 ? 4 : 3) : d[i] < 3 && h < 0.5 ? 2 : far < 4 && h < 0.7 - far * 0.15 ? 2 : far < 12 && h < 0.5 ? 1 : 0; }
  s.green = share(s);
}
/** Steps from each tile to the canal. The canal never moves, so it is worked out once. */
const wells = new WeakMap<Uint8Array, Uint8Array>();
export function damp(s: State): Uint8Array {
  let d = wells.get(s.elev); if (d) return d;
  d = new Uint8Array(N * N).fill(99); let l: number[] = []; for (let i = 0; i < N * N; i++) if (s.ground[i] === CANAL) { d[i] = 0; l.push(i); }
  for (let n = 1; n <= DAMP && l.length; n++) { const m: number[] = []; for (const i of l) for (const k of NEAR) { const j = i + k; if (j >= 0 && j < N * N && d[j] > n) { d[j] = n; m.push(j); } } l = m; }
  wells.set(s.elev, d); return d;
}
/** How much of what could be green is, and is yours. What grew from rented seed does not count. */
export function share(s: State, rented = false): number {
  let n = 0, all = 0; for (let i = 0; i < N * N; i++) if (grows(s, i)) { all++; if (life(s, i) >= GREEN && s.life[i] >= RENTED === rented) n++; }
  return n / Math.max(1, all);
}

/** How much living land there is beyond what you began with, 0 to 1. Everything it gives hangs from here. */
export const lush = (s: State) => Math.max(0, Math.min(1, (s.green - 0.1) / (GOAL - 0.1)));
/** Biomass gathered each morning. */
export const yieldOf = (s: State) => lush(s) * 40;
/** Roots hold the rain: floods get smaller and summers keep some of the river. */
export const roots = (s: State) => 1 - 0.4 * lush(s);
export const shade = (s: State) => 0.5 * lush(s);
/** Whatever lives outside smells it too: the greener, the more that come. */
export const scent = (s: State) => 1 + 0.3 * lush(s);

export type Service = 'seed' | 'grid' | 'watch';
export const rents = (s: State, id: Service) => !!s.corp?.deals.some((d) => d.id === id);
/** The company's link gives this many kW, and its sentinels thin out what comes. */
export const POWER = 14;
export const watched = (s: State) => (rents(s, 'watch') ? 0.65 : 1);
