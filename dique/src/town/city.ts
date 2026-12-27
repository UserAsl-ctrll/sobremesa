/** The city as it is: plain data, how to read it and how to change it. Nothing here decides anything. */
import { hash, next, noise } from './rng.ts';
import { freshLab, type Lab } from './lab.ts';
import { DAY, GOODS, HOUR, N, PLOT, RAISE, RANKS, ROADS, ROOM, SEASON, SHELF, SERVICE, START, TAX, YEAR, ZONES, pile, type Fac, type Good, type LawId, type Pile, type Sector, type ServiceId, type Zone } from './data.ts';

export const at = (x: number, y: number) => y * N + x, X = (i: number) => i % N, Y = (i: number) => (i / N) | 0;
export const inside = (x: number, y: number) => x >= 0 && y >= 0 && x < N && y < N;
/** The same codes as the painter of the ground. */
export const ROCK = 2, FERTILE = 3, RUINS = 4, PAVE = 5, SEA = 7;

export type Book = Record<string, number>;
export interface Lot {
  id: number; kind: Zone | ServiceId; x: number; y: number; w: number; h: number; lv: number;
  /** Which of its looks it has, and the level it is being built for. `need` is what has not been brought to the site yet; `left`, the hours of work still to do, of `total`. */
  look: number; next: number; need: Pile | null; left: number; total: number; first: boolean;
  /** The street it opens onto, or -1. */
  door: number;
  /** Who started it. A business has a till and what it holds; a home, a pantry. */
  own: number; cash: number; food: number; scrap: number; parts: number; made: number; was: number; empty: number;
  /** Which faction put it up on its own, or -1. */
  by: number;
  /** Parado por una avería: sigue en pie pero no da nada hasta que se arregla. Lo lleva `lab.ts`. */
  off?: boolean;
}
export type Tone = 'info' | 'good' | 'bad';
export interface News { t: number; text: string; tone: Tone; x: number; y: number }
/** Somebody. `mem` is what they remember lately and `core` what they will never forget: see memory.ts. */
export interface Person {
  id: number; name: string; fam: string; age: number; trait: number; fac: Fac; aff: number[]; likes: Sector; skill: number;
  home: number; work: number; crew: Sector | ''; hours: number; cash: number; hungry: number; sick: number; mate: number; pals: number[]; foe: number;
  mem: Memory[]; core: Memory[]; mood: number; why: [string, number][]; opin: number;
  /** Where they are, the way ahead, what they are about and until when. `inn` is the building they are inside of, `job` the tile or site they work on, and `ride` what they drive. */
  x: number; y: number; path: number[]; k: number; act: Act; until: number; to: number; inn: number; job: number; load: Good | ''; n: number; ride: '' | 'bike' | 'barrow'; face: 1 | -1;
  /** What shows over their head, and until when. */
  sign: string; till: number;
}
export type Act = 'sleep' | 'idle' | 'work' | 'fetch' | 'haul' | 'gather' | 'build' | 'land' | 'shop' | 'rest' | 'learn' | 'talk' | 'strike' | 'come' | 'leave' | 'plant';
/** Kind, day, who or what, and how much it weighed. */
export type Memory = [string, number, number, number];
export interface Van { k: number; path: number[]; x: number; y: number; stay: number; back: boolean; load: Good | '' }
export interface Ask { id: string; t: number; n: number; fac: number; kind: string; x: number; y: number }
export interface Vow { fac: Fac; kind: 'build' | 'law'; id: string; due: number }
export interface Day { in: Book; out: Book; cash: number; people: number; mood: number; pile: Pile; got: Book; used: Book }
export type Sky = 'sun' | 'cloud' | 'rain' | 'storm' | 'heat';
export interface City {
  v: 2; seed: number; rng: number; tick: number; id: number;
  elev: Uint8Array; ground: Uint8Array; tree: Uint8Array; road: Uint8Array; zone: Uint8Array; life: Uint8Array;
  /** What is left to salvage under each ruin, how good the land is and how much smoke there is. */
  ore: Uint8Array; rich: Uint8Array; smoke: Float32Array;
  lots: Lot[]; folk: Person[];
  /** `cash` is the common purse and `outside` everybody who is not from here: money is never made. `aim` is how much of each thing to keep before selling. */
  cash: number; outside: number; tax: number; pile: Pile; aim: Pile; loan: number;
  /** How many hands the player wants in each sector, or -1 for all that fit. */
  want: Record<Sector, number>; first: { light: 'home' | 'care' | 'work'; water: 'home' | 'farm' }; rush: number;
  light: { made: number; used: number; home: number; care: number; work: number; bank: number; room: number }; water: { made: number; used: number; home: number; farm: number; bank: number; room: number; clean: number };
  laws: LawId[]; vote: number; vows: Vow[]; trust: number[]; strike: { fac: number; until: number }; lead: number[];
  now: Day; past: Day[]; sky: Sky; dry: number; rank: number; green: number; healed: number; auto: boolean; plan: Plan;
  van: Van | null; ask: Ask | null; news: News[]; red: number; over: boolean; done: string[];
  /** Names of those who are no longer here, for whoever still remembers them. Trees that were alive and were cut today. */
  lost: Record<number, string>; cut: number;
  /** El cuaderno: lo que se ha roto, lo que sabes y lo que fallas. Ver `lab.ts`. */
  lab: Lab;
}
/** What can be worked out from the rest, and is when something is built or knocked down. */
export interface Net { version: number; occ: Int32Array; byId: Map<number, Lot>; who: Map<number, Person>; living: Map<number, Person[]>; staff: Map<number, Person[]>; moved: boolean; on: Uint8Array; exit: number; free: Record<Zone, number[]>; dirty: Set<number>; value: Float32Array }
const nets = new WeakMap<City, Net>();
export function net(c: City): Net {
  let q = nets.get(c); if (q) return q;
  const f = () => new Float32Array(N * N);
  q = { version: 1, occ: new Int32Array(N * N), byId: new Map(), who: new Map(), living: new Map(), staff: new Map(), moved: true, on: new Uint8Array(N * N), exit: at(0, GATE), free: { home: [], shop: [], work: [], farm: [] }, dirty: new Set(), value: f().fill(30) };
  nets.set(c, q); for (const l of c.lots) for (const i of tiles(l)) q.occ[i] = l.id; wire(c); return q;
}
export const get = (c: City, id: number) => net(c).byId.get(id);
/** People by number, by home and by place of work. Put together again only after somebody has changed. */
export function index(c: City): Net { const q = net(c); if (!q.moved) return q; q.moved = false; q.who.clear(); q.living.clear(); q.staff.clear(); const put = (m: Map<number, Person[]>, k: number, p: Person) => { const l = m.get(k); if (l) l.push(p); else m.set(k, [p]); }; for (const p of c.folk) { q.who.set(p.id, p); if (p.home) put(q.living, p.home, p); if (p.work) put(q.staff, p.work, p); } return q; }
const NONE: Person[] = [];
export const who = (c: City, id: number) => index(c).who.get(id);
export const living = (c: City, l: Lot) => index(c).living.get(l.id) ?? NONE;
export const staff = (c: City, l: Lot) => index(c).staff.get(l.id) ?? NONE;
export function* tiles(l: { x: number; y: number; w: number; h: number }) { for (let y = l.y; y < l.y + l.h; y++) for (let x = l.x; x < l.x + l.w; x++) yield at(x, y); }
export const isZone = (k: Lot['kind']): k is Zone => k === 'home' || k === 'shop' || k === 'work' || k === 'farm';
export const open = (l: Lot) => l.lv > 0 && !l.off;
export type Plan = 'grow' | 'live' | 'clean';
export const size = (l: Lot) => l.w * l.h;
export const people = (c: City) => c.folk.length;
export const big = (n: number) => Math.round(n).toLocaleString('es');

/** Streets joined to the way out, the door of every building and the plots that are waiting. */
export function wire(c: City) {
  const q = nets.get(c)!; q.version++; q.byId.clear(); q.on.fill(0);
  if (c.road[q.exit]) { const l = [q.exit]; q.on[q.exit] = 1; while (l.length) { const i = l.pop()!; for (const j of beside(i)) if (c.road[j] && !q.on[j]) { q.on[j] = 1; l.push(j); } } }
  for (const l of c.lots) { q.byId.set(l.id, l); l.door = door(c, l.x, l.y, l.w, l.h); }
  for (const z of ZONES) q.free[z] = [];
  for (let i = 0; i < N * N; i++) if (c.zone[i] && !q.occ[i] && !c.road[i]) q.free[ZONES[c.zone[i] - 1]].push(i);
}
export function* beside(i: number) { const x = X(i), y = Y(i); if (x < N - 1) yield i + 1; if (x) yield i - 1; if (y < N - 1) yield i + N; if (y) yield i - N; }
/** The nearest street that leads outside, two tiles away at most: whoever lives behind has an alley. */
export function door(c: City, x: number, y: number, w: number, h: number): number {
  const q = nets.get(c)!; let best = -1, far = 9;
  for (let v = y - 2; v < y + h + 2; v++) for (let u = x - 2; u < x + w + 2; u++) {
    if (!inside(u, v)) continue; const i = at(u, v); if (!q.on[i]) continue;
    const d = Math.max(x - u, u - x - w + 1, 0) + Math.max(y - v, v - y - h + 1, 0); if (d < far && d <= 2) { far = d; best = i; }
  }
  return best;
}
export const say = (c: City, text: string, tone: Tone = 'info', l?: { x: number; y: number }) => { c.news.push({ t: c.tick, text, tone, x: l?.x ?? -1, y: l?.y ?? -1 }); if (c.news.length > 60) c.news.shift(); };

// ---------------------------------------------------------------- Money: it is never made, it only changes hands
export const add = (b: Book, k: string, n: number) => { if (n) b[k] = (b[k] ?? 0) + n; };
/** The common purse is paid, or pays. The other hand is whoever called. */
export function earn(c: City, k: string, n: number) { c.cash += n; add(c.now.in, k, n); }
export function spend(c: City, k: string, n: number) { c.cash -= n; add(c.now.out, k, n); }
/** Paid to somebody from outside. */
export function buy(c: City, k: string, n: number) { spend(c, k, n); c.outside += n; }
export const wealth = (c: City) => c.cash + c.outside + c.lots.reduce((n, l) => n + l.cash, 0) + c.folk.reduce((n, p) => n + p.cash, 0) - c.loan;
/** Into the store, or out of it. Gives back how much there was room or stock for. */
export function stock(c: City, g: Good, n: number, why: string): number { const k = n > 0 ? Math.min(n, Math.max(0, room(c) - c.pile[g])) : -Math.min(-n, c.pile[g]); c.pile[g] += k; add(k > 0 ? c.now.got : c.now.used, `${g}|${why}`, Math.abs(k)); return Math.abs(k); }
/** How many days everybody could eat, with what is in the store, the shops and the pantries. */
export const meals = (c: City) => (c.pile.food + c.lots.reduce((n, l) => n + l.food, 0)) / Math.max(1, c.folk.length);
/** Trees leave room for one another, and never grow in front of a house. */
export const crowded = (c: City, i: number) => { let n = 0; const x = X(i), y = Y(i); for (let v = -1; v < 2; v++) for (let u = -1; u < 2; u++) if ((u || v) && inside(x + u, y + v) && c.tree[at(x + u, y + v)]) n++; if (n > 1) return true; const o = net(c).occ; for (const [u, v] of [[1, 0], [0, 1], [1, 1], [2, 1], [1, 2], [2, 2]]) if (inside(x - u, y - v) && o[at(x - u, y - v)]) return true; return false; };
export const room = (c: City) => ROOM + c.lots.reduce((n, l) => n + (l.kind === 'store' && l.lv ? SHELF : 0), 0);
export const newDay = (c: { cash: number; pile: Pile }): Day => ({ in: {}, out: {}, cash: c.cash, people: 0, mood: 55, pile: { ...c.pile }, got: {}, used: {} });

export const dayOf = (c: City) => Math.floor(c.tick / DAY), hourOf = (c: City) => (c.tick % DAY) / HOUR;
export const season = (c: City) => Math.floor((dayOf(c) % YEAR) / SEASON);
export const date = (c: City) => ({ day: (dayOf(c) % SEASON) + 1, season: season(c), year: Math.floor(dayOf(c) / YEAR) + 1, hour: Math.floor(hourOf(c)), min: Math.floor((hourOf(c) % 1) * 6) * 10 });

// ---------------------------------------------------------------- Building and knocking down
export const flat = (c: City, x: number, y: number, w: number, h: number) => { if (x < 1 || y < 1 || x + w >= N || y + h >= N) return false; const e = c.elev[at(x, y)]; for (const i of tiles({ x, y, w, h })) if (c.ground[i] === SEA || c.ground[i] === ROCK || c.elev[i] !== e) return false; return true; };
export const clear = (c: City, x: number, y: number, w: number, h: number) => { if (!flat(c, x, y, w, h)) return false; const q = net(c); for (const i of tiles({ x, y, w, h })) if (q.occ[i] || c.road[i]) return false; return true; };
/** A site. `need` has to be brought from the store and `hours` worked before there is anything there. */
export function make(c: City, kind: Lot['kind'], x: number, y: number, w: number, h: number, need: Pile | null, hours: number): Lot {
  const l: Lot = { id: ++c.id, kind, x, y, w, h, lv: 0, look: Math.floor(next(c) * 12), next: 1, need, left: hours, total: hours, first: true, door: -1, own: 0, cash: 0, food: 0, scrap: 0, parts: 0, made: 0, was: 0, empty: 0, by: -1 };
  const q = net(c); c.lots.push(l); for (const i of tiles(l)) { q.occ[i] = l.id; q.dirty.add(i); if (c.tree[i]) stock(c, 'wood', 4, 'clear'); c.tree[i] = 0; salvage(c, i, 1e9); }
  wire(c); return l;
}
/** Takes what it can from a ruin. When nothing is left the ground is bare and can live again. */
export function salvage(c: City, i: number, n: number): number { if (c.ground[i] !== RUINS) return 0; const k = Math.min(n, c.ore[i]); c.ore[i] -= k; if (!c.ore[i]) { c.ground[i] = 0; net(c).dirty.add(i); net(c).version++; } return k; }
export function raze(c: City, l: Lot) {
  const q = net(c); for (const p of c.folk) { if (p.work === l.id) { p.work = 0; p.crew = ''; } if (p.home === l.id) p.home = 0; if (p.inn === l.id || p.to === l.id || p.job === l.id) { p.inn = 0; p.path = []; p.until = 0; p.act = 'idle'; p.job = -1; } } q.moved = true;
  c.outside += l.cash; l.cash = 0; if (c.rush === l.id) c.rush = 0; c.lots.splice(c.lots.indexOf(l), 1); for (const i of tiles(l)) { q.occ[i] = 0; q.dirty.add(i); } wire(c);
}
export const want = (id: ServiceId, c: City): Pile => { const s = SERVICE[id].need, k = c.lots.some((l) => l.kind === 'repair' && l.lv) ? 0.85 : 1; return pile(s.food, Math.ceil(s.wood * k), Math.ceil(s.scrap * k), Math.ceil(s.parts * k)); };
export const sites = (c: City) => c.lots.filter((l) => l.left > 0);
/** What every site is still waiting for. */
export const owed = (c: City): Pile => sites(c).reduce((t, l) => { if (l.need) for (const g of GOODS) t[g] += l.need[g]; return t; }, pile());

/** Why it cannot go there, or nothing if it can. */
export function cannot(c: City, id: ServiceId, x: number, y: number): string {
  const s = SERVICE[id]; if (c.rank < s.rank) return `Se abre al llegar a ${RANKS[s.rank].name.toLowerCase()}`;
  if (!flat(c, x, y, s.w, s.h)) return 'Hace falta suelo llano'; if (!clear(c, x, y, s.w, s.h)) return 'Está ocupado';
  if (s.shore && !shore(c, x, y, s.w, s.h)) return 'Tiene que tocar el agua'; if (!s.open && wild(c, tiles({ x, y, w: s.w, h: s.h }))) return 'Aquí manda la mitad salvaje'; const d = street(c, id, x, y); if (d?.note) return d.note;
  return d && c.cash < d.cost ? `Faltan ${big(d.cost - c.cash)} para la calle` : '';
}
/** With the law of the wild half, nothing goes up where life has come back. */
export const wild = (c: City, l: Iterable<number>) => { if (!c.laws.includes('half')) return false; for (const i of l) if (c.life[i] > 3) return true; return false; };
/** The street a new building needs to be reached, or null when there is one at its door. */
export const street = (c: City, id: ServiceId, x: number, y: number): Draft | null => { const s = SERVICE[id]; return door(c, x, y, s.w, s.h) >= 0 ? null : draftLink(c, [...tiles({ x, y, w: s.w, h: s.h })]); };
export const shore = (c: City, x: number, y: number, w: number, h: number) => { for (let v = y - 1; v <= y + h; v++) for (let u = x - 1; u <= x + w; u++) if (inside(u, v) && c.ground[at(u, v)] === SEA && (u >= x && u < x + w || v >= y && v < y + h)) return true; return false; };
export function put(c: City, id: ServiceId, x: number, y: number): Lot | null {
  if (cannot(c, id, x, y)) return null; const s = SERVICE[id], d = street(c, id, x, y); if (d && !apply(c, d)) return null; for (const i of tiles({ x, y, w: s.w, h: s.h })) c.zone[i] = 0;
  const l = make(c, id, x, y, s.w, s.h, want(id, c), s.hours); say(c, `En obras: ${s.name.toLowerCase()}`, 'info', l); return l;
}
/** Streets of a neighbourhood fall on one grid for the whole valley, so that all of them meet. */
export const GX = 9, GY = 5, onGrid = (x: number, y: number) => x % GX === 4 || y % GY === 2;
export const canRoad = (c: City, i: number) => !net(c).occ[i] && !c.road[i] && c.ground[i] !== ROCK && X(i) < N - 1;
export const roadCost = (c: City, i: number, kind = 1) => (c.ground[i] === SEA ? ROADS[4].cost : ROADS[kind].cost - (c.road[i] === 1 ? ROADS[1].cost : 0));
/** What an order over the map would do and cost: painting plots, a street, an avenue or wiping. */
export interface Draft { zone: [number, number][]; road: [number, number][]; wipe: number[]; cost: number; note: string }
export function draftZone(c: City, z: Zone, x0: number, y0: number, x1: number, y1: number, streets = true): Draft {
  const q = net(c), d: Draft = { zone: [], road: [], wipe: [], cost: 0, note: '' }, k = ZONES.indexOf(z) + 1; if (x1 < x0) [x0, x1] = [x1, x0]; if (y1 < y0) [y0, y1] = [y1, y0];
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
    if (!inside(x, y)) continue; const i = at(x, y); if (c.road[i] || q.occ[i] || c.ground[i] === SEA || c.ground[i] === ROCK) continue;
    if (streets && onGrid(x, y)) d.road.push([i, 1]); else if (c.zone[i] !== k) d.zone.push([i, k]);
  }
  if (d.road.length || d.zone.length) link(c, d);
  d.cost = d.zone.length * PLOT + d.road.reduce((n, [i, r]) => n + roadCost(c, i, r), 0); return d;
}
/** If the new neighbourhood does not touch a street that leads outside, the shortest way to one. */
function link(c: City, d: Draft) {
  const q = net(c), mine = new Set(d.road.map((r) => r[0])), from = mine.size ? [...mine] : d.zone.map((z) => z[0]);
  for (const i of from) for (const j of beside(i)) if (q.on[j]) return;
  const seen = new Map<number, number>(from.map((i) => [i, -1])); let l = from;
  for (let n = 0; n < 45 && l.length; n++) { const m: number[] = []; for (const i of l) for (const j of beside(i)) {
    if (seen.has(j)) continue; if (q.on[j]) { for (let k = i; k >= 0; k = seen.get(k)!) if (!mine.has(k) && !d.zone.some((z) => z[0] === k)) d.road.push([k, 1]); return; }
    if (canRoad(c, j) && Math.abs(c.elev[i] - c.elev[j]) < 2) { seen.set(j, i); m.push(j); }
  } l = m; }
  d.note = 'No hay por dónde llevar una calle hasta aquí';
}
/** Only the street that would join a place with the rest. */
export function draftLink(c: City, tiles: number[]): Draft { const d: Draft = { zone: tiles.map((i) => [i, 0]), road: [], wipe: [], cost: 0, note: '' }; link(c, d); d.zone = []; d.cost = d.road.reduce((n, [i, r]) => n + roadCost(c, i, r), 0); return d; }
/** A street from one place to another, along one side and then the other. */
export function draftRoad(c: City, x0: number, y0: number, x1: number, y1: number, kind = 1): Draft {
  const d: Draft = { zone: [], road: [], wipe: [], cost: 0, note: '' }, go = (x: number, y: number) => { const i = at(x, y); if (inside(x, y) && (canRoad(c, i) || (kind === 3 && c.road[i] === 1)) && !d.road.some((r) => r[0] === i)) d.road.push([i, kind]); }, wide = Math.abs(x1 - x0) >= Math.abs(y1 - y0);
  for (let x = Math.min(x0, x1); x <= Math.max(x0, x1); x++) go(x, wide ? y0 : y1); for (let y = Math.min(y0, y1); y <= Math.max(y0, y1); y++) go(wide ? x1 : x0, y);
  d.cost = d.road.reduce((n, [i, r]) => n + roadCost(c, i, r), 0); return d;
}
export function draftWipe(c: City, x0: number, y0: number, x1: number, y1: number): Draft {
  const q = net(c), d: Draft = { zone: [], road: [], wipe: [], cost: 0, note: '' }, seen = new Set<number>(); if (x1 < x0) [x0, x1] = [x1, x0]; if (y1 < y0) [y0, y1] = [y1, y0];
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) if (inside(x, y)) { const i = at(x, y), o = q.occ[i]; if (o && !seen.has(o) && get(c, o)!.kind !== 'hall') seen.add(o); if ((o && seen.has(o)) || c.zone[i] || (c.road[i] && i !== q.exit)) d.wipe.push(i); }
  return d;
}
export function apply(c: City, d: Draft): boolean {
  if (d.cost > c.cash || d.note || !(d.zone.length + d.road.length + d.wipe.length)) return false;
  const q = net(c); buy(c, 'build', d.cost); pave(c, d.road);
  for (const [i, z] of d.zone) { c.zone[i] = z; q.dirty.add(i); }
  for (const i of d.wipe) { const l = q.occ[i] && get(c, q.occ[i]); if (l) undo(c, l); c.zone[i] = 0; if (c.road[i]) { if (c.road[i] === 4) c.elev[i] = 0; c.road[i] = 0; } q.dirty.add(i); }
  wire(c); return true;
}
/** Knocked down with care: half of what it is made of goes back to the store, and whoever lived there remembers it. */
export function undo(c: City, l: Lot) { const n = isZone(l.kind) ? Array.from({ length: l.lv + 1 }, (_, i) => RAISE[l.kind as Zone][i].need).reduce((t, q) => { for (const g of GOODS) t[g] += q[g] * (size(l) > 1 ? 3 : 1); return t; }, pile()) : { ...SERVICE[l.kind].need }; if (l.lv) for (const g of GOODS) stock(c, g, Math.floor(n[g] / 2), 'undo'); for (const f of gone) f(c, l); raze(c, l); }
/** Whoever wants to know that something is about to be knocked down. */
export const gone: ((c: City, l: Lot) => void)[] = [];
export function pave(c: City, l: [number, number][]) { const q = net(c); for (const [i, r] of l) { const wet = c.ground[i] === SEA; if (wet) c.elev[i] = 1; c.road[i] = wet ? 4 : r; c.tree[i] = 0; c.zone[i] = 0; if (c.ground[i] === RUINS) stock(c, 'scrap', salvage(c, i, 1e9) * 0.5, 'clear'); q.dirty.add(i); } }

// ---------------------------------------------------------------- The valley, before anybody came back
const GATE = 62;
export function found(seed: number): City {
  const f = () => new Uint8Array(N * N), all = { food: -1, make: -1, shop: -1, care: -1, build: 3, gather: 4, land: 0 };
  const c: City = { v: 2, seed, rng: seed * 7919 + 11, tick: 7 * HOUR, id: 0, elev: f(), ground: f(), tree: f(), road: f(), zone: f(), life: f(), ore: f(), rich: f(), smoke: new Float32Array(N * N), lots: [], folk: [], cash: START.cash, outside: 0, tax: TAX, pile: { ...START.pile }, aim: pile(160, 160, 120, 60), loan: 0, want: all, first: { light: 'home', water: 'home' }, rush: 0, light: { made: 0, used: 0, home: 1, care: 1, work: 1, bank: 0, room: 0 }, water: { made: 0, used: 0, home: 1, farm: 1, bank: 0, room: 0, clean: 0 }, laws: [], vote: 0, vows: [], trust: [50, 50, 50, 50], strike: { fac: -1, until: 0 }, lead: [0, 0, 0, 0], now: newDay({ cash: START.cash, pile: START.pile }), past: [], sky: 'sun', dry: 0, rank: 0, green: 0, healed: 0, auto: false, plan: 'grow', van: null, ask: null, news: [], red: 0, over: false, done: [], lost: {}, cut: 0, lab: freshLab() };
  const k = seed % 97, bed = (y: number) => 78 + Math.sin(y / 17 + k) * 7 + (noise(y / 9, 3, k) - 0.5) * 7, coast = (y: number) => 111 + Math.sin(y / 13 + k * 2) * 4 + (noise(y / 6, 9, k) - 0.5) * 6;
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
    const i = at(x, y), river = Math.abs(x - bed(y)), wide = 2.6 + noise(y / 7, 5, k) * 1.6, sea = x > coast(y), town = Math.hypot(x - 48, y - GATE) < 13, wet = river < wide || sea, near = Math.min(river - wide, coast(y) - x);
    const hill = noise(x / 19, y / 19, k + 1) * 0.7 + noise(x / 7, y / 7, k + 2) * 0.3, edge = Math.max(0, 1 - Math.min(y, N - 1 - y) / 16);
    c.elev[i] = wet ? 0 : 1 + (town || near < 5 ? 0 : hill + edge * 0.42 > 0.78 ? 2 : hill + edge * 0.42 > 0.68 ? 1 : 0);
    if (wet) { c.ground[i] = SEA; continue; }
    const old = noise(x / 11, y / 11, k + 5) * 0.75 + noise(x / 3, y / 3, k + 6) * 0.25, soil = noise(x / 14, y / 14, k + 7);
    c.rich[i] = Math.max(10, Math.min(100, 35 + (near < 12 ? (12 - near) * 4 : 0) + (soil - 0.5) * 70));
    if (c.elev[i] === 1 && old > 0.635 && !town && near > 2) { c.ground[i] = RUINS; c.ore[i] = 12 + Math.floor(hash(x, y, k) * 20); } else if (c.elev[i] > 1 && hill > 0.74) c.ground[i] = ROCK;
    const alive = near < 2 ? 4 : near < 4 ? 3 : near < 8 ? 2 : soil > 0.7 ? 2 : soil > 0.45 ? 1 : 0; c.life[i] = alive;
    const t = hash(x, y, k + 9), wood = noise(x / 8, y / 8, k + 10); if (!town && c.ground[i] !== RUINS) c.tree[i] = t < (alive > 2 ? (wood > 0.55 ? 0.4 : 0.1) : alive ? 0.07 : 0.045) ? 1 + Math.floor(hash(x, y, k + 11) * (alive > 1 ? 8 : 9)) : 0;
  }
  // The road they came along, the first square and where the council meets.
  for (let x = 0; x <= 53; x++) { const i = at(x, GATE); if (c.ground[i] !== SEA) { c.ground[i] = 0; c.ore[i] = 0; c.elev[i] = 1; } for (const j of [i - N, i + N]) if (c.ground[j] === ROCK) c.ground[j] = 0; c.road[i] = 1; c.tree[i] = 0; }
  for (let y = GATE - 5; y <= GATE + 5; y++) { c.road[at(49, y)] = 1; c.tree[at(49, y)] = 0; }
  net(c); const h = make(c, 'hall', 50, GATE - 3, 3, 3, null, 0); h.lv = 1; c.pile = { ...START.pile }; c.now = newDay(c); return c;
}

// ---------------------------------------------------------------- Keeping it
const ARR = ['elev', 'ground', 'tree', 'road', 'zone', 'life', 'ore', 'rich'] as const;
const pack = (a: Uint8Array) => { let o = '', p = a[0], n = 0; for (let i = 0; i <= a.length; i++) if (i < a.length && a[i] === p) n++; else { o += `${o ? ',' : ''}${p.toString(36)}${n > 1 ? `:${n.toString(36)}` : ''}`; p = a[i]; n = 1; } return o; };
const unpack = (t: string) => { const a = new Uint8Array(N * N); let i = 0; for (const q of t.split(',')) { const [v, n] = q.split(':'), m = n ? parseInt(n, 36) : 1; a.fill(parseInt(v, 36), i, i + m); i += m; } if (i !== N * N) throw new Error('mapa roto'); return a; };
export const save = (c: City) => JSON.stringify({ ...c, smoke: undefined, folk: c.folk.map((p) => ({ ...p, path: [], k: 0 })), ...Object.fromEntries(ARR.map((k) => [k, pack(c[k])])) }, (k, v) => (typeof v === 'number' && !Number.isInteger(v) && k !== 'cash' && k !== 'outside' ? Math.round(v * 1e3) / 1e3 : v));
export function load(t: string): City { const o = JSON.parse(t); if (o.v !== 2 || !Array.isArray(o.folk)) throw new Error('otra partida'); for (const k of ARR) o[k] = unpack(o[k]); o.smoke = new Float32Array(N * N); o.lab = { ...freshLab(), ...(o.lab ?? {}) }; net(o); return o as City; }

