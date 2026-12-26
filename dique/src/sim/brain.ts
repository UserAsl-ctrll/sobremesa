/**
 * What the one in charge of them thinks with: a very small neural network that runs inside the game, with no connection. It looks at what can be seen
 * of the city from outside, at how the last attacks went, and gives each plan a chance of going well. `tools/brain` plays the attacks, trains it and
 * writes src/data/brain.json, which never changes while playing. What it learns from each city goes apart, in six notes that are saved with the game.
 */
import BRAIN from '../data/brain.json' with { type: 'json' };
import { towersAt } from './breach.ts';
import { habit, raids, type Trick } from './cunning.ts';
import { wayIn } from './defence.ts';
import type { State, Tale, Way } from './state.ts';

/** One way of coming: from where, and with what. Without a trick, more of them come. */
export interface Plan { side: number; how?: Trick }
export const PLANS: Plan[] = [0, 1, 2].flatMap((side) => [{ side }, { side, how: 'plates' as const }, { side, how: 'smoke' as const }]);
/** What it knows of each plan, all between nought and about one. The order is the one of the weights: to add one, at the end, and train again. */
export const SEES = ['wall', 'hole', 'towers', 'guards', 'far', 'many', 'luck', 'tired', 'share', 'plates', 'smoke', 'age', 'same'] as const;
export type Sense = (typeof SEES)[number];

/** How it went for them, from nought to one: they got in, what fell, what they took and how many did not get up. */
export const went = (t: Pick<Tale, 'breaches' | 'fell' | 'took' | 'left' | 'who'>): number => (t.breaches || t.fell || t.took ? 1 : 0);
/** What can be seen from outside of each side, and what is remembered of it. `size` is how many would come by each, and `away` how many of the guard will not be there. */
export function look(s: State, size: (side: number) => number, away = 0): number[][] {
  const h = habit(s), all = raids(s), out: number[][] = [];
  for (let side = 0; side < 3; side++) {
    const w: Way | null = wayIn(s, side, ['ram', 'scav']), l = w?.l ?? [], here = all.filter((t) => t.side === side), last = here.at(-1); let tired = 0; for (const t of [...here].reverse()) { if (went(t)) break; tired++; }
    const base = { wall: l.length ? Math.min(...l.map((i) => (s.wall[i] ? s.wallHp[i] : 0))) / 420 : 0, hole: w && !l.some((i) => !s.wall[i]) ? 0 : 1, towers: w ? towersAt(s, w).filter((b) => b.tier > 0).length / 4 : 0, guards: Math.max(0, s.citizens.filter((c) => c.job === 'guard').length - away) / 12, far: w ? w.path.length / 60 : 1,
      luck: last ? went(last) : 0.5, tired: Math.min(4, tired) / 4, share: h.share, age: Math.min(10, all.length) / 10, same: all.at(-1)?.side === side ? 1 : 0 };
    for (const p of PLANS) if (p.side === side) { const x = { ...base, many: (size(side) * (p.how ? LESS : 1)) / 40, plates: p.how === 'plates' ? 1 : 0, smoke: p.how === 'smoke' ? 1 : 0 }; out.push(SEES.map((k) => Math.round(x[k] * 1000) / 1000)); }
  }
  return out;
}
/** What is left of the group when they have to carry something. */
export const LESS = 0.92;

// ---------------------------------------------------------------- The network

/** From a sum to a share. No powers or tangents: the same numbers come out on every phone. */
const squash = (v: number) => 0.5 + v / (2 * (1 + Math.abs(v)));
const bend = (v: number) => v / (1 + Math.abs(v));
export interface Net { n: number; a: number[]; b: number[]; c: number[]; d: number }
export const NET: Net = BRAIN;
/** The middle layer. */
export function middle(x: number[], q: Net = NET): number[] { const h: number[] = []; for (let j = 0; j < q.n; j++) { let v = q.b[j]; for (let i = 0; i < x.length; i++) v += q.a[j * x.length + i] * x[i]; h.push(bend(v)); } return h; }
/** The chance of it going well, for all it knows from before. */
export function chance(x: number[], q: Net = NET): number { const h = middle(x, q); let v = q.d; for (let j = 0; j < q.n; j++) v += q.c[j] * h[j]; return squash(v); }

// ---------------------------------------------------------------- What it learns here

/** How far each attack moves what it thinks of that side and of that way of coming, and how much of it is left by the next one. */
export const LEARN = { rate: 0.2, hold: 0.95 };
const HOW = [undefined, 'plates', 'smoke'], notes = (p: Plan) => [p.side, 3 + HOW.indexOf(p.how)];
/** The same, with what this city has taught it: a note for each side and one for each way of coming. */
export const guess = (p: Plan, x: number[], own: number[]): number => Math.max(0.02, Math.min(0.98, notes(p).reduce((v, k) => v + (own[k] ?? 0), chance(x))));
/** After an attack, a step from what it expected towards what really happened. */
export function learn(own: number[], p: Plan, x: number[], y: number): number[] {
  const miss = y - guess(p, x, own), l = Array.from({ length: 6 }, (_, k) => (own[k] ?? 0) * LEARN.hold); for (const k of notes(p)) l[k] += LEARN.rate * miss; return l.map((v) => Math.round(v * 1e4) / 1e4);
}
/** What weighs most in favour of a plan: how much worse it would look if that were as in the other two sides, and by how much it differs. */
export function reasons(all: number[][], k: number): [Sense, number, number][] {
  const x = all[k], v = chance(x); return SEES.map((name, i): [Sense, number, number] => { const o = [0, 1, 2].filter((side) => side !== PLANS[k].side).map((side) => all[side * 3 + (k % 3)][i]), y = [...x]; y[i] = name === 'plates' || name === 'smoke' ? 0 : (o[0] + o[1]) / 2; return [name, v - chance(y), x[i] - y[i]]; }).sort((a, b) => b[1] - a[1]);
}
