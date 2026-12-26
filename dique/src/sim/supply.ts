/**
 * Who buys where, how long the walk is, and which shop is served first. Each shop with water has a district: the people whose
 * homes are closest to it on foot, going round walls and over bridges. Haulers bring more, and sooner, to a shop with more people.
 * Whoever lives or works far from any of them takes water and a meal along. `districts` is what the panel shows;
 * `supplies` is what the simulation uses, and it leaves it written in the state.
 */
import { DAY, KIND, type Res } from './data.ts';
import { vends } from './economy.ts';
import { spread } from './path.ts';
import { SIP, isCistern } from './thirst.ts';
import { D, at, get, has, float, type Building, type Citizen, type State } from './state.ts';
import { hours } from './time.ts';
import { townOf } from './trade.ts';

/** Meals a day, what someone can take along, and how far (in ticks on foot) is far. */
export const BITE = 1.7, POCKET = 2, FAR = 260;
/** A district is short of something when there is less than this left, in days. */
export const LOW = 0.35;
const GOAL = 24, MOST = 48;

/** A cistern with a shop next to it only keeps what is left over. Where there is none, it is the shop. */
const sole = (s: State, b: Building) => isCistern(b) && !s.buildings.some((q) => q.tier > 0 && vends(s, q, 'water') && Math.abs(q.x - b.x) + Math.abs(q.y - b.y) < 17);
export const isOutlet = (s: State, b: Building) => b.tier > 0 && b.mode !== 'quarantine' && !townOf(s, b.id) && !KIND[b.kind].away && (vends(s, b, 'water') || sole(s, b));
const outlets = (s: State) => s.buildings.filter((b) => isOutlet(s, b));
/** The best of the tiles around a building, or nobody can get in. */
function door(t: Float32Array, b: Building): number { let k = -1; for (let y = b.y - 1; y <= b.y + b.h; y++) for (let x = b.x - 1; x <= b.x + b.w; x++) { const i = at(x, y); if (t[i] >= 0 && (k < 0 || t[i] < t[k])) k = i; } return k; }

export interface District { b: Building; n: number; /** Ticks on foot for whoever lives farthest. */ walk: number; /** Days left of each thing, or -1 if it is not sold there. */ water: number; food: number; /** On its way right now. */ coming: number }
export interface Reach { t: Float32Array; list: District[]; /** Homes with no way to any shop. */ lone: { home: Building; n: number }[]; /** The home with the longest walk. */ worst: { home: Building; n: number; walk: number } | null }
/** Reads the city as it is now. `away` receives how far each person is from a shop. */
export function survey(s: State, away?: (c: Citizen, t: number) => void): Reach {
  const l = outlets(s), { t, who } = spread(s, l), n = new Map<number, number>(), walk = new Map<number, number>(), homes = new Map<number, Citizen[]>(), lone: Reach['lone'] = []; let worst: Reach['worst'] = null;
  const count = (k: number, q: number) => { const b = l[who[k]]; n.set(b.id, (n.get(b.id) ?? 0) + q); walk.set(b.id, Math.max(walk.get(b.id) ?? 0, t[k])); };
  for (const c of s.citizens) { const h = get(s, c.home); if (h) homes.set(h.id, [...(homes.get(h.id) ?? []), c]); else { const k = at(Math.round(c.x), Math.round(c.y)); if (t[k] >= 0) count(k, 1); away?.(c, t[k] >= 0 ? t[k] : DAY); } }
  for (const [id, who_] of homes) {
    const h = get(s, id)!, k = door(t, h); if (k < 0) lone.push({ home: h, n: who_.length }); else { count(k, who_.length); if (!worst || t[k] > worst.walk) worst = { home: h, n: who_.length, walk: t[k] }; }
    if (away) for (const c of who_) { const w = get(s, c.work), j = w ? door(t, w) : -1; away(c, Math.max(k < 0 ? DAY : t[k], j < 0 ? 0 : t[j])); }
  }
  const coming = new Map<number, number>(); for (const c of [...s.citizens, ...s.carts]) if (c.task && (c.task.res === 'water' || c.task.res === 'meals')) coming.set(c.task.to, (coming.get(c.task.to) ?? 0) + c.task.n);
  const list = l.map((b) => { const q = n.get(b.id) ?? 0, days = (r: Res, each: number) => (!isCistern(b) && !vends(s, b, r) ? -1 : q ? has(b.stock, r) / (q * each) : 99); return { b, n: q, walk: walk.get(b.id) ?? 0, water: days('water', SIP), food: isCistern(b) ? -1 : days('meals', BITE), coming: coming.get(b.id) ?? 0 }; });
  return { t, list: list.sort((a, b) => left(a) - left(b) || b.n - a.n), lone, worst };
}
/** What runs out first there, in days. */
export const left = (d: District) => (d.n ? Math.min(d.water, d.food < 0 ? 99 : d.food) : 99);
/** The same, in as few words as fit a row, and the label it wears on the map. */
export const brief = (d: District) => (!d.n ? 'Nadie cerca' : left(d) > 9 ? 'De sobra' : left(d) < 0.04 ? 'Vacío' : hours(left(d)));
export const plate = (d: District) => `${KIND[d.b.kind].name}: ${d.n ? (left(d) < 9 && left(d) >= 0.04 ? brief(d) : brief(d).toLowerCase()) : 'nadie cerca'}`;

const memo = new WeakMap<Float32Array, { key: string; r: Reach }>();
/** For the panels, the map and the advice. */
export function districts(s: State): Reach {
  const key = `${Math.floor(s.tick / 60)},${D(s).version},${s.buildings.length}`, old = memo.get(s.traffic); if (old?.key === key) return old.r;
  const r = survey(s); memo.set(s.traffic, { key, r }); return r;
}
/** Called every 120 ticks. */
export function supplies(s: State) {
  const r = survey(s, (c, t) => { c.away = Math.round(t); });
  for (const b of s.buildings) if (b.folk) b.folk = 0; for (const d of r.list) d.b.folk = d.n;
  const b = s.first ? get(s, s.first) : undefined;
  if (s.first && (!b || !isOutlet(s, b))) s.first = 0; else if (b && full(s, b)) { s.first = 0; float(s, b.x + b.w / 2, b.y, 'Servido', 'good'); }
}
/** How much a shop wants of water or meals: a day for those who buy there. A cistern does the same when it is all they have. */
export const aim = (s: State, b: Building) => Math.max(s.first === b.id ? 40 : GOAL, Math.min(MOST, Math.round((b.folk ?? 0) * SIP)));
export const full = (s: State, b: Building) => (['water', 'meals'] as const).every((r) => !(vends(s, b, r) || (r === 'water' && isCistern(b))) || has(b.stock, r) >= aim(s, b) * 0.85);
/** How much sooner it is served: by how many depend on it, and whether the player has said so. */
export const haste = (s: State, b: Building) => (s.first === b.id ? 1.4 : 0) + Math.min(0.35, (b.folk ?? 0) / 40);
export function serveFirst(s: State, id: number) { s.first = s.first === id ? 0 : id; }

/** The shop that is about to leave its people with nothing, while there is some in town. */
export function starved(s: State): District | null { return districts(s).list.find((d) => d.n >= 3 && left(d) < LOW && d.coming < 10) ?? null; }
/** Whether it is worth taking something along: they live or work far, or it has been a long walk to get here. */
export const roams = (s: State, c: Citizen) => (c.away ?? 0) > FAR || (c.trip !== undefined && s.tick - c.trip < DAY);
/** A place of work far from any shop, as the crow flies. */
export const lonely = (s: State, x: number, y: number) => !outlets(s).some((b) => Math.abs(b.x - x) + Math.abs(b.y - y) < 17);
/** They drink or eat what they brought. */
export function sip(c: Citizen) {
  if (c.thirst > 74 && c.flask) { c.flask--; c.thirst = Math.max(0, c.thirst - 62); }
  if (c.hunger > 78 && c.snack) { c.snack--; c.hunger = Math.max(0, c.hunger - 62); }
}
