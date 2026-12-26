/** The city as it is: plain data, how to read it and how to change it. Nothing here decides anything. */
import { hash, next, noise } from '../sim/rng.ts';
import { DAY, MONTH, N, PLANS, RANKS, ROADS, SERVICE, START, TAX, YEAR, ZONE, ZONES, type Care, type Dept, type LawId, type Plan, type ServiceId, type Zone } from './data.ts';

export const at = (x: number, y: number) => y * N + x, X = (i: number) => i % N, Y = (i: number) => (i / N) | 0;
export const inside = (x: number, y: number) => x >= 0 && y >= 0 && x < N && y < N;
/** The same codes as the painter of the ground. */
export const ROCK = 2, FERTILE = 3, RUINS = 4, PAVE = 5, SEA = 7;

export type Book = Record<string, number>;
export interface Lot {
  id: number; kind: Zone | ServiceId; x: number; y: number; w: number; h: number; lv: number;
  /** Which of its looks it has, days of work left and how many they were, and the level it is being built for. */
  look: number; left: number; days: number; next: number;
  /** The street it opens onto, or -1. */
  door: number;
  cash: number; now: Book; was: Book;
  // ---- Homes
  n: number; skill: number; happy: number; why: [string, number][]; jobs: { to: number; n: number; far: number }[]; fed: number; had: number; off: number;
  // ---- Whoever gives work
  staff: number; food: number; goods: number; scrap: number; served: number; load: number; bonus: number; bad: number; shut: number;
  fire: number;
}
export type Tone = 'info' | 'good' | 'bad';
export interface News { t: number; text: string; tone: Tone; x: number; y: number }
export interface Ask { id: string; t: number; n: number; who: string }
export interface Deal { who: string; good: 'food' | 'goods'; n: number; price: number; left: number; sent: number; miss: number }
export interface Month { in: Book; out: Book; cash: number; people: number; happy: number }
export interface City {
  v: 1; seed: number; rng: number; tick: number; id: number;
  elev: Uint8Array; ground: Uint8Array; tree: Uint8Array; road: Uint8Array; zone: Uint8Array; life: Uint8Array;
  /** What is left to salvage under each ruin, how good the land is, who walks by and how much smoke there is. */
  ore: Uint8Array; rich: Uint8Array; traffic: Float32Array; smoke: Float32Array;
  lots: Lot[];
  cash: number; outside: number; tax: Record<Zone, number>; budget: Record<Dept, number>; laws: LawId[]; loans: { sum: number; owed: number; left: number }[];
  now: Month; past: Month[];
  /** Units sold outside last month and this one, scrap at the recycler and rubbish in the streets. */
  sold: { was: Record<'food' | 'goods', number>; now: Record<'food' | 'goods', number> }; scrap: number; waste: number;
  want: Record<Zone, number>; power: { made: number; used: number }; water: { made: number; used: number; clean: number };
  rank: number; green: number; auto: boolean; plan: Plan;
  deals: Deal[]; ask: Ask | null; news: News[]; storm: number; dry: number; red: number; over: boolean; helped: boolean; done: string[];
}
/** What can be worked out from the rest, and is when something is built or knocked down. */
export interface Net { version: number; occ: Int32Array; byId: Map<number, Lot>; doors: Map<number, Lot[]>; on: Uint8Array; exit: number; free: Record<Zone, number[]>; dirty: Set<number>; value: Float32Array; care: Record<Care, Float32Array>; high: Float32Array }
const nets = new WeakMap<City, Net>();
export function net(c: City): Net {
  let q = nets.get(c); if (q) return q;
  const f = () => new Float32Array(N * N);
  q = { version: 1, occ: new Int32Array(N * N), byId: new Map(), doors: new Map(), on: new Uint8Array(N * N), exit: at(0, GATE), free: { home: [], shop: [], work: [], farm: [] }, dirty: new Set(), value: f().fill(30), care: { health: f(), school: f(), safe: f(), fire: f(), fun: f() }, high: f() };
  nets.set(c, q); for (const l of c.lots) for (const i of tiles(l)) q.occ[i] = l.id; wire(c); return q;
}
export const get = (c: City, id: number) => net(c).byId.get(id);
export function* tiles(l: { x: number; y: number; w: number; h: number }) { for (let y = l.y; y < l.y + l.h; y++) for (let x = l.x; x < l.x + l.w; x++) yield at(x, y); }
export const isZone = (k: Lot['kind']): k is Zone => k === 'home' || k === 'shop' || k === 'work' || k === 'farm';
export const open = (l: Lot) => l.lv > 0 && !l.shut;
export const size = (l: Lot) => l.w * l.h;
export const people = (c: City) => c.lots.reduce((n, l) => n + l.n, 0);

/** Streets joined to the way out, the door of every building and the plots that are waiting. */
export function wire(c: City) {
  const q = nets.get(c)!; q.version++; q.byId.clear(); q.doors.clear(); q.on.fill(0);
  if (c.road[q.exit]) { const l = [q.exit]; q.on[q.exit] = 1; while (l.length) { const i = l.pop()!; for (const j of beside(i)) if (c.road[j] && !q.on[j]) { q.on[j] = 1; l.push(j); } } }
  for (const l of c.lots) { q.byId.set(l.id, l); l.door = door(c, l.x, l.y, l.w, l.h); if (l.door >= 0) { const d = q.doors.get(l.door); if (d) d.push(l); else q.doors.set(l.door, [l]); } }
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
/** The city pays or is paid. `outside` is everybody who is not from here. */
export const add = (b: Book, k: string, n: number) => { if (n) b[k] = (b[k] ?? 0) + n; };
export function earn(c: City, k: string, n: number) { c.cash += n; add(c.now.in, k, n); }
export function spend(c: City, k: string, n: number) { c.cash -= n; add(c.now.out, k, n); }
/** Spent on things that come from outside: bricks, fuel, tools. */
export function buy(c: City, k: string, n: number) { spend(c, k, n); c.outside += n; }
export const wealth = (c: City) => c.cash + c.outside + c.lots.reduce((n, l) => n + l.cash, 0) - c.loans.reduce((n, l) => n + l.owed, 0);

export const dayOf = (c: City) => Math.floor(c.tick / DAY), monthOf = (c: City) => Math.floor(dayOf(c) / MONTH);
/** Spring, summer, autumn and winter: the city begins in March. */
export const date = (c: City) => ({ day: (dayOf(c) % MONTH) + 1, month: (monthOf(c) + 2) % YEAR, year: Math.floor((monthOf(c) + 2) / YEAR) + 1 });
export const season = (c: City) => Math.floor((monthOf(c) % YEAR) / 3);

// ---------------------------------------------------------------- Building and knocking down
export const flat = (c: City, x: number, y: number, w: number, h: number) => { if (x < 1 || y < 1 || x + w >= N || y + h >= N) return false; const e = c.elev[at(x, y)]; for (const i of tiles({ x, y, w, h })) if (c.ground[i] === SEA || c.ground[i] === ROCK || c.elev[i] !== e) return false; return true; };
export const clear = (c: City, x: number, y: number, w: number, h: number) => { if (!flat(c, x, y, w, h)) return false; const q = net(c); for (const i of tiles({ x, y, w, h })) if (q.occ[i] || c.road[i]) return false; return true; };
export function make(c: City, kind: Lot['kind'], x: number, y: number, w: number, h: number, days: number): Lot {
  const l: Lot = { id: ++c.id, kind, x, y, w, h, lv: 0, look: Math.floor(next(c) * 12), left: days, days, next: 1, door: -1, cash: 0, now: {}, was: {}, n: 0, skill: 0, happy: 55, why: [], jobs: [], fed: 1, had: 1, off: 0, staff: 0, food: 0, goods: 0, scrap: 0, served: 0, load: 0, bonus: 0, bad: 0, shut: 0, fire: 0 };
  const q = net(c); c.lots.push(l); for (const i of tiles(l)) { q.occ[i] = l.id; q.dirty.add(i); c.tree[i] = 0; if (c.ground[i] === RUINS) { c.ground[i] = 0; c.scrap += c.ore[i]; c.ore[i] = 0; } }
  wire(c); return l;
}
/** Everybody who counted on it stops doing so, and what it had goes with its owners. */
export function raze(c: City, l: Lot) {
  const q = net(c); quit(c, l); for (const h of c.lots) if (h.jobs.length) h.jobs = h.jobs.filter((j) => j.to !== l.id);
  c.outside += l.cash; l.cash = 0; c.lots.splice(c.lots.indexOf(l), 1); for (const i of tiles(l)) { q.occ[i] = 0; q.dirty.add(i); } wire(c);
}
export function quit(c: City, h: Lot) { for (const j of h.jobs) { const l = get(c, j.to); if (l) l.staff -= j.n; } h.jobs = []; }

/** Why it cannot go there, or nothing if it can. */
export function cannot(c: City, id: ServiceId, x: number, y: number): string {
  const s = SERVICE[id]; if (c.rank < s.rank) return `Se abre al llegar a ${RANKS[s.rank].name.toLowerCase()}`;
  if (!flat(c, x, y, s.w, s.h)) return 'Hace falta suelo llano'; if (!clear(c, x, y, s.w, s.h)) return 'Está ocupado';
  if (s.shore && !shore(c, x, y, s.w, s.h)) return 'Tiene que tocar el agua'; const d = street(c, id, x, y); if (d?.note) return d.note;
  const n = s.cost + (d?.cost ?? 0); return c.cash < n ? `Faltan ${Math.ceil(n - c.cash).toLocaleString('es')}` : '';
}
/** The street a new building needs to be reached, or null when there is one at its door. */
export const street = (c: City, id: ServiceId, x: number, y: number): Draft | null => { const s = SERVICE[id]; return door(c, x, y, s.w, s.h) >= 0 ? null : draftLink(c, [...tiles({ x, y, w: s.w, h: s.h })]); };
export const shore = (c: City, x: number, y: number, w: number, h: number) => { for (let v = y - 1; v <= y + h; v++) for (let u = x - 1; u <= x + w; u++) if (inside(u, v) && c.ground[at(u, v)] === SEA && (u >= x && u < x + w || v >= y && v < y + h)) return true; return false; };
export function put(c: City, id: ServiceId, x: number, y: number): Lot | null {
  if (cannot(c, id, x, y)) return null; const s = SERVICE[id], d = street(c, id, x, y); if (d && !apply(c, d)) return null; for (const i of tiles({ x, y, w: s.w, h: s.h })) c.zone[i] = 0;
  buy(c, 'build', s.cost); return make(c, id, x, y, s.w, s.h, 12 + s.w * s.h * 6);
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
  d.cost = d.zone.length * ZONE[z].cost + d.road.reduce((n, [i, r]) => n + roadCost(c, i, r), 0); return d;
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
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) if (inside(x, y)) { const i = at(x, y), o = q.occ[i]; if (o && !seen.has(o) && get(c, o)!.kind !== 'hall') { seen.add(o); d.cost += 20 * size(get(c, o)!); } if ((o && seen.has(o)) || c.zone[i] || (c.road[i] && i !== q.exit)) d.wipe.push(i); }
  return d;
}
export function apply(c: City, d: Draft): boolean {
  if (d.cost > c.cash || d.note || !(d.zone.length + d.road.length + d.wipe.length)) return false;
  const q = net(c); buy(c, 'build', d.cost); pave(c, d.road);
  for (const [i, z] of d.zone) { c.zone[i] = z; q.dirty.add(i); }
  for (const i of d.wipe) { const l = q.occ[i] && get(c, q.occ[i]); if (l) raze(c, l); c.zone[i] = 0; if (c.road[i]) { if (c.road[i] === 4) c.elev[i] = 0; c.road[i] = 0; } q.dirty.add(i); }
  wire(c); return true;
}
export function pave(c: City, l: [number, number][]) { const q = net(c); for (const [i, r] of l) { const wet = c.ground[i] === SEA; if (wet) c.elev[i] = 1; c.road[i] = wet ? 4 : r; c.tree[i] = 0; c.zone[i] = 0; if (c.ground[i] === RUINS) { c.ground[i] = 0; c.scrap += c.ore[i]; c.ore[i] = 0; } q.dirty.add(i); } }

// ---------------------------------------------------------------- The valley, before anybody came back
const GATE = 62;
export function found(seed: number): City {
  const f = () => new Uint8Array(N * N), money = (): Month => ({ in: {}, out: {}, cash: START, people: 0, happy: 55 });
  const c: City = { v: 1, seed, rng: seed * 7919 + 11, tick: 0, id: 0, elev: f(), ground: f(), tree: f(), road: f(), zone: f(), life: f(), ore: f(), rich: f(), traffic: new Float32Array(N * N), smoke: new Float32Array(N * N), lots: [], cash: START, outside: 0, tax: { home: TAX, shop: TAX, work: TAX, farm: TAX }, budget: { light: 1, health: 1, school: 1, safe: 1, fun: 1, roads: 1 }, laws: [], loans: [], now: money(), past: [], sold: { was: { food: 0, goods: 0 }, now: { food: 0, goods: 0 } }, scrap: 0, waste: 0, want: { home: 0.8, shop: 0.2, work: 0.5, farm: 0.3 }, power: { made: 0, used: 0 }, water: { made: 0, used: 0, clean: 0 }, rank: 0, green: 0, auto: false, plan: 'grow', deals: [], ask: null, news: [], storm: 0, dry: 0, red: 0, over: false, helped: false, done: [] };
  const k = seed % 97, bed = (y: number) => 78 + Math.sin(y / 17 + k) * 7 + (noise(y / 9, 3, k) - 0.5) * 7, coast = (y: number) => 111 + Math.sin(y / 13 + k * 2) * 4 + (noise(y / 6, 9, k) - 0.5) * 6;
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
    const i = at(x, y), river = Math.abs(x - bed(y)), wide = 2.6 + noise(y / 7, 5, k) * 1.6, sea = x > coast(y), town = Math.hypot(x - 48, y - GATE) < 13, wet = river < wide || sea, near = Math.min(river - wide, coast(y) - x);
    const hill = noise(x / 19, y / 19, k + 1) * 0.7 + noise(x / 7, y / 7, k + 2) * 0.3, edge = Math.max(0, 1 - Math.min(y, N - 1 - y) / 16);
    c.elev[i] = wet ? 0 : 1 + (town || near < 5 ? 0 : hill + edge * 0.42 > 0.78 ? 2 : hill + edge * 0.42 > 0.68 ? 1 : 0);
    if (wet) { c.ground[i] = SEA; continue; }
    const old = noise(x / 11, y / 11, k + 5) * 0.75 + noise(x / 3, y / 3, k + 6) * 0.25, soil = noise(x / 14, y / 14, k + 7);
    c.rich[i] = Math.max(10, Math.min(100, 35 + (near < 12 ? (12 - near) * 4 : 0) + (soil - 0.5) * 70));
    if (c.elev[i] === 1 && old > 0.635 && !town && near > 2) { c.ground[i] = RUINS; c.ore[i] = 60 + Math.floor(hash(x, y, k) * 90); } else if (c.elev[i] > 1 && hill > 0.74) c.ground[i] = ROCK;
    const alive = near < 3 ? 4 : near < 6 ? 3 : near < 11 ? 2 : soil > 0.66 ? 2 : soil > 0.42 ? 1 : 0; c.life[i] = alive;
    const t = hash(x, y, k + 9), wood = noise(x / 8, y / 8, k + 10); if (!town && c.ground[i] !== RUINS) c.tree[i] = t < (alive > 2 ? (wood > 0.55 ? 0.4 : 0.1) : alive ? 0.07 : 0.045) ? 1 + Math.floor(hash(x, y, k + 11) * (alive > 1 ? 8 : 9)) : 0;
  }
  // The road they came along, the first square and where the council meets.
  for (let x = 0; x <= 53; x++) { const i = at(x, GATE); if (c.ground[i] !== SEA) { c.ground[i] = 0; c.ore[i] = 0; c.elev[i] = 1; } for (const j of [i - N, i + N]) if (c.ground[j] === ROCK) c.ground[j] = 0; c.road[i] = 1; c.tree[i] = 0; }
  for (let y = GATE - 5; y <= GATE + 5; y++) { c.road[at(49, y)] = 1; c.tree[at(49, y)] = 0; }
  net(c); const h = make(c, 'hall', 50, GATE - 3, 3, 3, 0); h.lv = 1; h.left = 0; return c;
}

// ---------------------------------------------------------------- Keeping it
const ARR = ['elev', 'ground', 'tree', 'road', 'zone', 'life', 'ore', 'rich'] as const;
const pack = (a: Uint8Array) => { let o = '', p = a[0], n = 0; for (let i = 0; i <= a.length; i++) if (i < a.length && a[i] === p) n++; else { o += `${o ? ',' : ''}${p.toString(36)}${n > 1 ? `:${n.toString(36)}` : ''}`; p = a[i]; n = 1; } return o; };
const unpack = (t: string) => { const a = new Uint8Array(N * N); let i = 0; for (const q of t.split(',')) { const [v, n] = q.split(':'), m = n ? parseInt(n, 36) : 1; a.fill(parseInt(v, 36), i, i + m); i += m; } if (i !== N * N) throw new Error('mapa roto'); return a; };
export const save = (c: City) => JSON.stringify({ ...c, traffic: undefined, smoke: undefined, ...Object.fromEntries(ARR.map((k) => [k, pack(c[k])])) }, (k, v) => (typeof v === 'number' && !Number.isInteger(v) && k !== 'cash' && k !== 'outside' ? Math.round(v * 1e6) / 1e6 : v));
export function load(t: string): City { const o = JSON.parse(t); if (o.v !== 1 || !Array.isArray(o.lots)) throw new Error('otra partida'); for (const k of ARR) o[k] = unpack(o[k]); o.traffic = new Float32Array(N * N); o.smoke = new Float32Array(N * N); net(o); return o as City; }
export const plan = (c: City) => PLANS[c.plan];
