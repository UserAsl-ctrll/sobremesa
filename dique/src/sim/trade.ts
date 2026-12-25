/** What a village swaps and at what price. Only the rules: how they live is in towns.ts, and who carries it in boats.ts. */
import { FRIEND, KIND, RES_INFO, TOWNS, type Bag, type Res } from './data.ts';
import { has, make, use, type State, type Town } from './state.ts';

/** How many days of what they use fit in their stores, and the trust that one worth of trade brings. */
export const ROOM = 2.5, GOODWILL = 0.05;
export const townOf = (s: State, id: number) => s.towns.find((t) => t.id === id);
export const nameOf = (t: Town) => KIND[t.kind].name;
export const plea = (t: Town) => (t.ask ? TOWNS[t.kind].pleas[t.ask.k] : null);
export const friend = (t: Town) => t.trust >= FRIEND;
export const goods = (b: Bag) => Object.keys(b) as Res[];
export const gives = (t: Town) => goods(TOWNS[t.kind].gives), wants = (t: Town) => goods(TOWNS[t.kind].wants);
export const most = (t: Town, r: Res) => (TOWNS[t.kind].wants[r] ?? 0) * ROOM;

/** How much more of something they would take now. What they have asked for goes first. */
export const wanted = (t: Town, r: Res) => Math.max(0, Math.floor(has(t.want, r)), t.ask && plea(t)!.res === r ? Math.ceil(plea(t)!.n - t.ask.got) : 0);
/** What they pay for one, in worth: more when they are short of it and when they trust you. */
export const pays = (t: Town, r: Res) => RES_INFO[r].price * (0.7 + 0.5 * Math.min(1, has(t.want, r) / (most(t, r) || 1))) * (0.85 + t.trust / 250);
export const charges = (t: Town, r: Res) => RES_INFO[r].price * (1.3 - t.trust / 250);
/** Hands over up to `n`. What they had asked for is a gift. */
export function sell(s: State, t: Town, from: Bag, r: Res, n: number): number {
  const p = plea(t), k = use(s, from, r, Math.min(n, wanted(t, r), has(from, r))); if (!k) return 0;
  t.want[r] = Math.max(0, has(t.want, r) - k); t.traded += k;
  if (p?.res === r) { t.ask!.got += k; return k; }
  const v = pays(t, r) * k; t.owed += v; t.trust = Math.max(t.trust, Math.min(FRIEND - 5, t.trust + v * GOODWILL)); return k;
}
/** How many they would give now for what they owe. */
export const buys = (t: Town, r: Res) => Math.floor(Math.min(has(t.stock, r), t.owed / charges(t, r)) + 1e-9);
export function buy(s: State, t: Town, to: Bag, r: Res, n: number): number {
  const k = Math.min(n, buys(t, r)); if (k < 1) return 0;
  t.owed -= k * charges(t, r); t.stock[r] = has(t.stock, r) - k; make(s, to, r, k); return k;
}
