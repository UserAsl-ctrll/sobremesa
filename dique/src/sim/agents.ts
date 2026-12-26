/** People and carts: what each one decides, and every step they take. */
import { DAY, KIND, RES_INFO, ROADS, SEASONS, TIERS, UPGRADE, WALLS, type Bag, type Res, the } from './data.ts';
import { drop, nearest, plan, runs, spare, take, vends } from './economy.ts';
import { PLANT, planted } from './green.ts';
import { gathered } from './groups.ts';
import { bound } from './camp.ts';
import { sent } from './cunning.ts';
import { called } from './ties.ts';
import { boxes, cost, route, type Walker } from './path.ts';
import { lately, mark, short } from './chronicle.ts';
import { rule } from './rules.ts';
import { POCKET, lonely, roams, sip } from './supply.ts';
import { FARTHER, isCistern, serve } from './thirst.ts';
import { covers } from './repair.ts';
import { sails } from './sea.ts';
import { breachAt, hurried, pressing, rushed } from './breach.ts';
import { post } from './defence.ts';
import { abed, aware, bedsFor, fall, scrubbed, tend, wards } from './fever.ts';
import { angry, policyOf, remember, zoneOf } from './society.ts';
import { D, X, Y, add, at, float, get, has, inside, isWater, move, note, say, spend, use, type Barge, type Building, type Cart, type Citizen, type Mover, type Raider, type Skiff, type State, type Work } from './state.ts';
import { hourOf, nightOf, seasonOf } from './time.ts';
import { next } from './rng.ts';
import { place } from './world.ts';
import { townOf } from './trade.ts';
import { EARLY, slagged } from './wild.ts';
import { twist } from './drift.ts';
import { wallMax } from './scars.ts';

export const near = (m: { x: number; y: number }, b: { x: number; y: number; w?: number; h?: number }, r = 1.6) => m.x > b.x - r && m.y > b.y - r && m.x < b.x + (b.w ?? 1) - 1 + r && m.y < b.y + (b.h ?? 1) - 1 + r;

/** One step along the path. Returns false when the way has been cut. */
export function walk(s: State, m: Mover | Barge | Skiff | Raider, who: Walker, pace = 1): boolean {
  m.moving = m.path.length > 0;
  if (!m.moving) return true;
  const i = m.path[0], tx = X(i), ty = Y(i), c = cost(s, i, who);
  if (c === Infinity) { m.path = []; m.moving = false; return false; }
  const here = at(Math.round(m.x), Math.round(m.y)), r = who === 'boat' ? 1 : Math.min(s.road[here], 5), d = D(s);
  let v = (who === 'boat' ? 0.14 : ROADS[r].speed) * pace;
  if (who !== 'boat') { if (r < 2) v /= Math.sqrt(SEASONS[seasonOf(s)].mud); if (d.crowd[i] > 3) v *= 0.6; if (d.block[i]) v *= 0.25; if (s.flood[here] > 0.05) v /= 1 + s.flood[here] * 5; }
  const dx = tx - m.x, dy = ty - m.y, l = Math.hypot(dx, dy);
  // Which way they face on screen: right is east or south-east.
  if (Math.abs(dx - dy) > 0.2) m.face = dx - dy > 0 ? 1 : -1;
  if (l <= v) { m.x = tx; m.y = ty; m.path.shift(); if (who !== 'boat') s.traffic[i] += who === 'cart' ? 2 : 1; } else { m.x += (dx / l) * v; m.y += (dy / l) * v; }
  return true;
}
/** Whoever is standing where a house has just gone up steps out of it. */
export function out(s: State, m: Mover, who: Walker) {
  const x = Math.round(m.x), y = Math.round(m.y); if (!D(s).occ[at(x, y)]) return;
  for (let r = 1; r < 7; r++) for (let v = -r; v <= r; v++) for (let u = -r; u <= r; u++) if (Math.max(Math.abs(u), Math.abs(v)) === r && inside(x + u, y + v) && cost(s, at(x + u, y + v), who) < Infinity) { m.x = x + u; m.y = y + v; return; }
}
function goTo(s: State, m: Mover, b: { x: number; y: number; w?: number; h?: number }, who: Walker = 'person'): boolean {
  if (who !== 'boat') out(s, m, who);
  const p = route(s, m.x, m.y, b.x, b.y, b.w ?? 1, b.h ?? 1, who);
  m.path = p ?? []; m.moving = !!p?.length;
  return !!p;
}
let now = 0;
/** Back to having nothing to do, for at least `wait` ticks. */
function stop(c: Citizen, wait = 0) { c.act = 'idle'; c.target = 0; c.path = []; c.task = null; c.wait = now + wait; }

// ---------------------------------------------------------------- Buying

const SELL: Record<'eat' | 'drink', Res[]> = { eat: ['meals', 'rations'], drink: ['water'] };
const unit = (s: State, c: Citizen) => (policyOf(s, c).ration === 1 ? 0.5 : 1);
export function finalPrice(s: State, b: Building, r: Res, c: Citizen) {
  const p = b.prices[r] ?? RES_INFO[r].price, q = policyOf(s, c);
  return q.ration === 2 ? 0 : p * (1 + s.tax + q.tax) * (1 - (s.treasury > 20 ? s.subsidy : 0));
}
/** Where they could go for it, best first. The closest in a straight line may be on the other side of the wall: the way itself decides. */
function shops(s: State, c: Citizen, what: 'eat' | 'drink'): Building[] {
  const l: { b: Building; e: number }[] = [];
  const boycott = s.unrest.stage >= 3 && angry(c) && (what === 'eat' ? c.hunger : c.thirst) < 75;
  if (boycott) return [];
  // Whoever has no shop at hand drinks, and eats if there is anything put by, from the cistern next door.
  const kept = what === 'drink' ? 'water' : 'meals'; for (const b of s.buildings) if (isCistern(b) && b.mode !== 'quarantine' && has(b.stock, kept) >= 1) l.push({ b, e: FARTHER });
  for (const r of SELL[what]) for (const b of s.buildings) {
    if (!runs(b) || has(b.stock, r) < unit(s, c)) continue;
    const free = b.kind === 'command' && r === 'rations';
    if (!free && !vends(s, b, r)) continue;
    const p = free ? 0 : finalPrice(s, b, r, c);
    if (p > c.cash) continue;
    l.push({ b, e: p * 3 + (r === 'rations' ? (free ? 30 : 16) : 0) });
  }
  const line = (q: { b: Building; e: number }) => q.e + Math.max(Math.abs(q.b.x - c.x), Math.abs(q.b.y - c.y)) * 1.2; l.sort((a, b) => line(a) - line(b));
  // Only while the next one could still be closer.
  let best = -1, v = 1e9; for (let k = 0; k < l.length && k < 4 && line(l[k]) < v; k++) { const b = l[k].b, p = route(s, c.x, c.y, b.x, b.y, b.w, b.h), e = p ? p.length + l[k].e : 1e9; if (e < v) { v = e; best = k; } }
  if (best > 0) l.unshift(...l.splice(best, 1)); return l.map((q) => q.b);
}
function buy(s: State, c: Citizen, what: 'eat' | 'drink', b: Building): boolean {
  const n = unit(s, c), r = SELL[what].find((q) => has(b.stock, q) >= n && (b.kind === 'command' || finalPrice(s, b, q, c) <= c.cash));
  if (!r) return false;
  if (b.kind !== 'command') {
    const q = policyOf(s, c), p = (b.prices[r] ?? RES_INFO[r].price) * n, till = (v: number) => { if (KIND[b.kind].business) b.cash += v; else s.treasury += v; };
    if (q.ration === 2) { const g = Math.min(p, Math.max(0, s.treasury)); s.treasury -= g; till(g); }
    else {
      const sub = s.treasury > 20 ? s.subsidy : 0, tax = s.tax + q.tax, own = p * (1 + tax) * (1 - sub);
      // The shop always gets its price; the till covers the subsidy and keeps the tax.
      c.cash -= own; till(p); s.treasury += own - p;
      if (p / n > RES_INFO[r].price * 1.7) remember(s, c, 'priceShock');
    }
    note(s, b, `Despacha ${RES_INFO[r].name.toLowerCase()}`, p);
  }
  use(s, b.stock, r, n);
  if (r === 'water') c.thirst = Math.max(0, c.thirst - 62 * (n < 1 ? 0.65 : 1));
  else { c.hunger = Math.max(0, c.hunger - (r === 'meals' ? 62 : 45) * (n < 1 ? 0.65 : 1)); remember(s, c, r === 'meals' ? 'meal' : 'ration'); }
  return true;
}

// ---------------------------------------------------------------- Building and mending

interface Craft { x: number; y: number; w: number; h: number; res: Res | null; n: number; time: number; done: () => void }
export const workCost = (w: Work): [Res | null, number] => {
  if (w.what === 'raze') return [null, 0];
  if (w.what === 'road') return ROADS[w.tier].res ? ['concrete', ROADS[w.tier].res] : [null, 0];
  if (w.what === 'scrub') return ['water', 2];
  if (w.what === 'gate') return ['concrete', 2]; if (w.what === 'plant') return ['biomass', PLANT];
  const [r, n] = Object.entries(WALLS[w.tier].cost)[0] as [Res, number];
  return [r, n];
};
function craft(s: State, id: number): Craft | null {
  const w = s.works.find((q) => q.id === id);
  if (w) {
    const x = X(w.i), y = Y(w.i), [res, n] = workCost(w);
    if (w.what === 'scrub') { const b = get(s, D(s).occ[w.i]); return { x, y, w: b?.w ?? 1, h: b?.h ?? 1, res, n, time: 30, done: () => { scrubbed(s, w.i); s.works.splice(s.works.indexOf(w), 1); } }; }
    return { x, y, w: 1, h: 1, res, n, time: w.what === 'road' ? 14 : 26, done: () => {
      if (w.what === 'plant') { planted(s, w.i, !w.tier); s.works.splice(s.works.indexOf(w), 1); return; }
      if (w.what === 'raze') {
        const back: Bag = {};
        if (s.wall[w.i]) { const [r, k] = Object.entries(WALLS[s.wall[w.i]].cost)[0] as [Res, number]; back[r] = k / 2; }
        s.wall[w.i] = 0; s.wallHp[w.i] = 0; s.gate[w.i] = 0; s.road[w.i] = 0;
        for (const r of Object.keys(back) as Res[]) spend(s, r, -back[r]!);
        if (Object.keys(back).length) heap(s, x, y, back);
      } else if (w.what === 'road') s.road[w.i] = w.tier;
      else { s.wall[w.i] = w.tier; s.wallHp[w.i] = wallMax(s, w.i); s.gate[w.i] = w.what === 'gate' ? 1 : 0; if (w.what === 'gate') s.road[w.i] = Math.max(s.road[w.i], 1); }
      s.tree[w.i] = 0; D(s).dirty.add(w.i); s.works.splice(s.works.indexOf(w), 1);
    } };
  }
  const b = get(s, id);
  if (!b) {
    // A damaged stretch of wall, numbered below zero.
    if (id < 0) { const i = -id - 1, t = s.wall[i]; if (!t || s.wallHp[i] >= wallMax(s, i) * 0.95) return null; const r = Object.keys(WALLS[t].cost)[0] as Res; return { x: X(i), y: Y(i), w: 1, h: 1, res: r, n: 1, time: 20, done: () => { s.wallHp[i] = Math.min(wallMax(s, i), s.wallHp[i] + wallMax(s, i) * 0.5); } }; }
    return null;
  }
  if (b.site) return { ...b, res: null, n: 0, time: 1e9, done: () => {} };
  if (b.kind === 'solar' && b.cond < 65) return { ...b, res: 'cells', n: 1, time: 40, done: () => { b.cond = Math.min(100, b.cond + 60); float(s, b.x, b.y, 'Placas a punto', 'good'); } };
  if (b.hp < b.maxHp * 0.85) return { ...b, res: 'parts', n: 1, time: 40, done: () => { b.hp = Math.min(b.maxHp, b.hp + 60); } };
  if (b.tier === 4 && b.bio > 96) return { ...b, res: null, n: 0, time: 70, done: () => { b.bio = 62; float(s, b.x, b.y, 'Podado', 'good'); } };
  return null;
}
/** Nobody walks across town for one sip: they buy until they have had enough. */
const ENOUGH = 38;
function fill(s: State, c: Citizen, what: 'eat' | 'drink', b: Building) {
  for (let k = 0; k < 3 && (what === 'eat' ? c.hunger : c.thirst) > ENOUGH; k++) if (!buy(s, c, what, b)) return;
}
/** Whoever goes far takes something along, as long as the shop is not down to its last. */
function pack(s: State, c: Citizen, b: Building) {
  const old = { thirst: c.thirst, hunger: c.hunger };
  for (; c.cash > 12 && vends(s, b, 'water') && (c.flask ?? 0) < POCKET && has(b.stock, 'water') > 6; c.flask = (c.flask ?? 0) + 1) if (!buy(s, c, 'drink', b)) break;
  for (; c.cash > 12 && vends(s, b, 'meals') && (c.snack ?? 0) < POCKET && has(b.stock, 'meals') > 6; c.snack = (c.snack ?? 0) + 1) if (!buy(s, c, 'eat', b)) break;
  Object.assign(c, old);
}
/** Before a job far from any shop they drop by one first. */
function ready(s: State, c: Citizen, id: number): boolean {
  const q = craft(s, id); if (!q || c.flask || s.foes.length || (c.trip !== undefined && s.tick - c.trip < DAY / 2 && c.thirst < 45) || !lonely(s, q.x, q.y)) return false;
  c.trip = s.tick; for (const b of shops(s, c, 'drink')) if (goTo(s, c, b)) { c.act = 'drink'; c.target = b.id; return true; } return false;
}
export function heap(s: State, x: number, y: number, bag: Bag) {
  // The nearest free tile takes it.
  for (let r = 0; r < 6; r++) for (let v = -r; v <= r; v++) for (let u = -r; u <= r; u++) {
    const a = x + u, b = y + v, i = at(a, b);
    if (Math.max(Math.abs(u), Math.abs(v)) !== r || D(s).occ[i] || s.fallen.some((f) => covers(f, a, b)) || s.wall[i] || isWater(s, i) || s.road[i]) continue;
    // Never in the only way into somewhere.
    if (r < 5 && boxes(s, a, b, 1, 1)) continue;
    const p = place(s, 'pile', a, b, 2);
    for (const k of Object.keys(bag) as Res[]) add(p.stock, k, bag[k]!);
    return;
  }
  for (const k of Object.keys(bag) as Res[]) spend(s, k, bag[k]!);
}
/** What a builder or a guard does next. Guards mend first; builders build first. */
function chore(s: State, c: Citizen): number {
  const busy = new Map<number, number>();
  for (const q of s.citizens) if (q !== c && (q.act === 'build' || q.act === 'fix')) busy.set(q.target, (busy.get(q.target) ?? 0) + 1);
  let best = 0, top = -1e9;
  const see = (id: number, x: number, y: number, v: number, room = 1) => { if ((busy.get(id) ?? 0) >= room) return; const e = v - (Math.abs(x - c.x) + Math.abs(y - c.y)) * 0.7; if (e > top) { top = e; best = id; } };
  const g = c.job === 'guard' ? 40 : 0, way = breachAt(s), only = c.job === 'build' && hurried(s);
  for (const b of s.buildings) {
    // Until the wall is ready nothing else is started: whoever has nothing to do there yet, rests.
    if (only && !rushed(s, b)) continue;
    if (b.site) { if ((Object.keys(b.site.need) as Res[]).every((r) => has(b.site!.got, r) >= b.site!.need[r]! - 1e-6)) see(b.id, b.x, b.y, (rushed(s, b) ? 125 : 80 + b.priority * 15) - g, 3); continue; }
    const q = b.tier > 0 && craft(s, b.id);
    if (q && (!q.res || c.carry?.res === q.res || nearest(s, c.x, c.y, q.res, q.n))) see(b.id, b.x, b.y, 30 + g + (b.pin ? 60 : 0) + s.policy[zoneOf(s, b)].repair * 15);
  }
  const can = new Map<Res, boolean>(), ok = (r: Res | null, n: number) => { if (!r || (c.carry?.res === r && c.carry.n >= n)) return true; if (!can.has(r)) can.set(r, !!nearest(s, c.x, c.y, r, n)); return can.get(r)!; };
  // Planting can wait: what is broken goes first, and what they plant on their own goes last.
  for (const w of s.works) { if (only && !way?.l.includes(w.i)) continue; const [r, n] = workCost(w); if (!slagged(s, w.i) && ok(r, n)) see(w.id, X(w.i), Y(w.i), (way?.l.includes(w.i) ? 110 : w.what === 'scrub' ? (s.foes.length ? 45 : 90) : w.what === 'wall' && s.guide ? 110 : w.what !== 'plant' ? 62 : w.tier ? 22 : 44) - g); }
  for (const i of hurt(s)) if (!(only && !way?.l.includes(i)) && !slagged(s, i) && ok(Object.keys(WALLS[s.wall[i]].cost)[0] as Res, 1)) see(-i - 1, X(i), Y(i), (way?.l.includes(i) ? 100 : 34 + g) + s.policy[s.zone[i]].repair * 15);
  return best;
}
const hurtAt = new WeakMap<State, { t: number; at?: number; l: number[] }>();
function hurt(s: State): number[] {
  // Looked up again as soon as they choose another stretch.
  const h = hurtAt.get(s), way = breachAt(s);
  if (h && s.tick - h.t < 50 && h.at === way?.i) return h.l;
  const l: number[] = [];
  for (let i = 0; i < s.wall.length; i++) if (s.wall[i] && s.wallHp[i] > 0 && s.wallHp[i] < wallMax(s, i) * (way?.l.includes(i) ? 0.95 : 0.5)) l.push(i);
  hurtAt.set(s, { t: s.tick, at: way?.i, l });
  return l;
}
function ply(s: State, c: Citizen) {
  const q = craft(s, c.target), b = get(s, c.target);
  if (!q) return stop(c);
  if (q.res && !(c.carry?.res === q.res && c.carry.n >= q.n)) {
    if (c.carry) { c.act = 'store'; c.target = 0; return; }
    if (c.task) {
      const f = get(s, c.task.from);
      if (f && near(c, f) && take(s, c, c.task)) { c.task = null; return void (goTo(s, c, q) || stop(c, 80)); }
      c.task = null; return stop(c, 20);
    }
    const f = nearest(s, c.x, c.y, q.res, q.n);
    if (!f || !goTo(s, c, f)) return stop(c, 60);
    c.task = { kind: 'haul', from: f.id, to: 0, res: q.res, n: Math.min(10, Math.max(q.n, Math.floor(spare(s, f, q.res)))), got: false };
    return;
  }
  if (!near(c, q)) { if (!goTo(s, c, q)) stop(c, 80); return; }
  if (b?.site) {
    const t = b.site;
    t.progress += (angry(c) && s.unrest.stage >= 2 ? 0.5 : 1) * rule(s, 'build');
    if (t.progress >= t.work) finish(s, b);
    return;
  }
  if (c.until === 0) c.until = s.tick + q.time;
  if (s.tick < c.until) return;
  if (q.res) { c.carry!.n -= q.n; spend(s, q.res, q.n); add(s.flowOut, q.res, q.n); if (c.carry!.n < 1e-6) c.carry = null; }
  q.done(); c.until = 0; stop(c);
}
export function finish(s: State, b: Building) {
  const t = b.site!;
  // Rounds brought to the site of a tower are for shooting, not for building.
  if (t.got.ammo) move(t.got, b.stock, 'ammo', t.got.ammo);
  for (const r of Object.keys(t.got) as Res[]) { spend(s, r, t.got[r]!); add(s.flowOut, r, t.got[r]!); }
  if (b.raised) { mark(s, `up:${b.kind}`, `Vuelve a funcionar: ${the(b.kind)}`, 'good', lately(s, [`fell:${b.kind}`], 8), b.x, b.y); delete b.raised; b.priority = Math.min(1, b.priority); }
  b.tier = t.to; b.site = null; b.maxHp = (80 + b.w * b.h * 30) * (1 + (b.tier - 1) * 0.2); b.hp = b.maxHp;
  if (b.tier === 3) b.bio = Math.max(b.bio, 15);
  D(s).dirty.add(at(b.x, b.y)); D(s).version++;
  float(s, b.x + b.w / 2, b.y, `${KIND[b.kind].name}: ${TIERS[b.tier].name}`, 'good');
  say(s, `${KIND[b.kind].name}: ${TIERS[b.tier].name.toLowerCase()}`, 'good', b.x, b.y);
}
/** Why it cannot be improved, or nothing if it can. */
export function cannotUpgrade(b: Building): string {
  if (b.site) return 'Ya está en obras';
  if (b.kind === 'pile') return 'Es material suelto';
  if (KIND[b.kind].away) return 'No es nuestra';
  if (b.tier >= 4) return 'No puede mejorar más';
  if (b.tier === 3 && b.bio < 60) return `Tiene que crecer el verde: ${Math.round(b.bio)} de 60`;
  return '';
}
export function upgrade(s: State, b: Building): boolean {
  if (cannotUpgrade(b)) return false;
  b.site = { to: b.tier + 1, need: { ...UPGRADE[b.tier + 1] }, got: {}, progress: 0, work: 80 + b.w * b.h * 20 };
  return true;
}

// ---------------------------------------------------------------- Deciding

/** Clean water or meals that are nobody's to sell: where they are made, in a store or left on the ground. */
const loose = (s: State, b: Building, r: Res) => b.kind !== 'pump' && !townOf(s, b.id) && !vends(s, b, r) && has(b.stock, r) >= 1;

/** There is a shop open with some of it, and they cannot pay for it. */
const dear = (s: State, c: Citizen, l: Res[]) => l.some((r) => sellers(s, r).some((b) => runs(b) && has(b.stock, r) >= 1 && finalPrice(s, b, r, c) > c.cash));
const sellers = (s: State, r: Res) => s.buildings.filter((b) => b.tier > 0 && !townOf(s, b.id) && vends(s, b, r));

/** Behind the nearest door that is not on the other side of it. With none, as far as they can. */
function hide(s: State, c: Citizen) {
  const near = (x: number, y: number) => s.foes.reduce((n, f) => Math.min(n, Math.hypot(f.x - x, f.y - y)), 99), home = get(s, c.home);
  c.act = 'flee'; c.until = s.tick + 120; c.path = []; c.task = null; c.target = 0;
  const l = s.buildings.filter((b) => b.tier > 0 && b.kind !== 'pile' && !KIND[b.kind].away && Math.hypot(b.x - c.x, b.y - c.y) < 26 && near(b.x, b.y) > 6).sort((p, q) => Math.hypot(p.x - c.x, p.y - c.y) - near(p.x, p.y) - Math.hypot(q.x - c.x, q.y - c.y) + near(q.x, q.y));
  for (const b of [...l.slice(0, 3), ...(home ? [home] : [])]) if (goTo(s, c, b)) { c.target = b.id; return; }
}
/** How many tiles someone with a fever will walk to a clinic. */
const TREK = 32;
function decide(s: State, c: Citizen) {
  c.path = []; c.task = null; c.until = 0; c.target = 0;
  const night = nightOf(s), h = hourOf(s), q = policyOf(s, c), home = get(s, c.home), shut = q.curfew && (h >= 21 || h < 6);
  const foe = s.foes.find((f) => Math.abs(f.x - c.x) + Math.abs(f.y - c.y) < 13);
  // Hiding ends where thirst begins: past the limit they run to the shop, whatever is outside.
  if (foe && c.job !== 'guard' && c.thirst < 86 && c.hunger < 93) { hide(s, c); return; }
  // Those on their way to the camp.
  const camp = bound(s, c); if (camp >= 0) { if (Math.hypot(c.x - X(camp), c.y - Y(camp)) < 1.2) { c.act = 'camp'; return; } const p = route(s, c.x, c.y, X(camp), Y(camp), 1, 1, 'person', true); if (p) { c.act = 'camp'; c.path = p; return; } }
  // Two go out after whoever is watching.
  const spy = sent(s, c); if (spy >= 0) { const p = route(s, c.x, c.y, X(spy), Y(spy), 1, 1); if (p) { c.act = 'hunt'; c.path = p; return; } }
  // Whoever holds the wall also has to drink: past the limit they leave it for a moment.
  const up = c.job === 'guard' && c.sick <= 0 && (c.fatigue < 95 || s.foes.length > 0) && c.thirst < 78 && c.hunger < 88, stand = up ? post(s) : -1;
  // Behind the stretch they are coming for, unless something is already on top of them.
  if (stand >= 0 && !(foe && foe.via === undefined && !foe.away)) { if (Math.hypot(c.x - X(stand), c.y - Y(stand)) > 1.6) goTo(s, c, { x: X(stand), y: Y(stand) }); c.act = 'idle'; c.wait = s.tick + 15; return; }
  // With time to spare, whoever will hold the wall drinks, eats and sleeps first.
  if (s.omen && c.job === 'guard' && c.sick <= 0 && s.omen.at - s.tick > EARLY) {
    for (const [w, v] of [['drink', c.thirst], ['eat', c.hunger]] as const) if (v > 40 && !shut) for (const b of shops(s, c, w)) if (goTo(s, c, b)) { c.act = w; c.target = b.id; return; }
    if (home && c.fatigue > 25 && goTo(s, c, home)) { c.act = 'rest'; c.target = home.id; return; }
  }
  if (s.foes.length && up) { const f = foe ?? s.foes[c.id % s.foes.length], g = get(s, f.goal); const p = route(s, c.x, c.y, Math.round(f.x), Math.round(f.y), 1, 1); c.path = p ? p.slice(0, Math.max(0, p.length - 3)) : []; if (!p && g) goTo(s, c, g); c.act = 'idle'; c.wait = s.tick + 15; return; }
  // What has to be ready before they come is not left half done to go to bed.
  if (c.job === 'build' && !shut && c.sick <= 0 && c.thirst < 70 && c.hunger < 75 && c.fatigue < 90 && pressing(s)) { const id = chore(s, c); if (id && (!c.carry || get(s, id)?.site)) { c.act = get(s, id)?.site ? 'build' : 'fix'; c.target = id; return; } }
  // The ill go to the clinic while there is a bed. If not, or if the walk would do them more harm than the fever, home.
  if (aware(s, c) && c.thirst < 76 && c.hunger < 84) for (const b of bedsFor(s, c)) if (goTo(s, c, b)) { if (home && c.path.length > TREK) continue; c.act = 'heal'; c.target = b.id; return; }
  const want: [Citizen['act'], number][] = [
    ['drink', (c.thirst / 100) ** 2 * 1.5], ['eat', (c.hunger / 100) ** 2 * 1.4],
    ['rest', (c.fatigue / 100) ** 2 * (night ? 2.6 : 0.95) + (shut ? 3 : 0) + (aware(s, c) ? 0.6 : 0)], ['work', c.sick > 40 && aware(s, c) ? 0.12 : night && c.fatigue > 45 ? 0.2 : 0.42],
  ];
  if (s.unrest.stage >= 4 && angry(c)) want.push([s.unrest.stage >= 5 ? 'riot' : 'protest', Math.min(0.8, 0.38 + c.grief / 110)]);
  const g = c.group ? gathered(s, c) : null;
  if (g) want.push(['meet', g.phase === 'strike' ? 0.75 : 0.46]);
  const yard = called(s, c); if (yard) want.push(['drill', 0.7]);
  want.sort((a, b) => b[1] - a[1]);
  // Nobody goes to bed thirsty with a shop open.
  if (want[0][0] === 'rest' && !shut) { if (c.hunger > 55) want.unshift(['eat', 9]); if (c.thirst > 45) want.unshift(['drink', 9]); }
  for (const [w] of want) {
    if (w === 'drink' || w === 'eat') {
      if (shut) { remember(s, c, 'curfew'); continue; }
      // A shop with no way in is as good as no shop: they try the next one.
      for (const b of shops(s, c, w)) if (goTo(s, c, b)) { c.act = w; c.target = b.id; if (c.path.length > 25) c.trip = s.tick; return; }
      const v = w === 'drink' ? c.thirst : c.hunger;
      if (v > 60 && s.tick - (c.memory.find((m) => m.kind === 'stockout')?.t ?? -DAY) > DAY / 4) { remember(s, c, 'stockout', w === 'drink' ? short(s, 'water', 'el agua', sellers(s, 'water'), dear(s, c, ['water'])) : short(s, 'meals', 'la comida', [...sellers(s, 'meals'), ...sellers(s, 'rations').map((q) => ({ stock: { meals: has(q.stock, 'rations') } }))], dear(s, c, ['meals', 'rations']))); if (next(s) < 0.4) float(s, c.x, c.y, w === 'drink' ? 'Sin agua' : 'Sin comida', 'bad'); }
      // Past the limit nobody waits for a counter: they take it wherever there is some. Failing that, they drink from the pump, and take their chances.
      if (v > 85) {
        const l = s.buildings.filter((b) => loose(s, b, w === 'drink' ? 'water' : 'meals')).sort((p, q) => Math.hypot(p.x - c.x, p.y - c.y) - Math.hypot(q.x - c.x, q.y - c.y)).slice(0, 4).find((b) => goTo(s, c, b)); if (l) { c.act = w; c.target = l.id; return; }
        const p = w === 'drink' && s.buildings.find((b) => b.kind === 'pump' && has(b.stock, 'rawWater') >= 1); if (p && goTo(s, c, p)) { c.act = 'drink'; c.target = p.id; return; } }
      continue;
    }
    if (w === 'rest') { c.act = 'rest'; if (home) { if (!goTo(s, c, home)) continue; c.target = home.id; } else if (next(s) < 0.5) remember(s, c, 'homeless'); return; }
    if (w === 'drill') { const p = route(s, c.x, c.y, yard![0], yard![1], 1, 1); if (!p) continue; c.act = w; c.path = p; return; }
    if (w === 'meet') {
      const x = X(g!.site), y = Y(g!.site);
      c.act = w; c.until = s.tick + 160; c.path = route(s, c.x, c.y, x + ((c.id * 7) % 5) - 2, y + ((c.id * 3) % 3), 1, 1) ?? route(s, c.x, c.y, x, y, 1, 1) ?? []; return;
    }
    if (w === 'protest' || w === 'riot') {
      const i = s.unrest.site; if (i < 0) continue;
      c.act = w; c.until = s.tick + 200; c.path = route(s, c.x, c.y, X(i) + ((c.id * 7) % 5) - 2, Y(i) + ((c.id * 3) % 5) - 2, 1, 1) ?? []; return;
    }
    if (c.carry) { c.act = 'store'; return; }
    if (c.job === 'work') { const b = get(s, c.work); if (b && runs(b) && goTo(s, c, b)) { c.act = 'work'; c.target = b.id; c.until = s.tick + 190 + (c.id % 60); return; } }
    if (c.job === 'build' || c.job === 'guard') { const id = chore(s, c); if (id) { const b = get(s, id); if (ready(s, c, id)) return; c.act = b?.site ? 'build' : 'fix'; c.target = id; return; } }
    c.act = 'idle';
    if (c.job !== 'haul' && next(s) < 0.25) c.path = route(s, c.x, c.y, 60 + Math.floor(next(s) * 5), 59 + Math.floor(next(s) * 3), 1, 1) ?? [];
    return;
  }
  c.act = 'idle';
}

function live(s: State, c: Citizen) {
  c.hunger = Math.min(100, c.hunger + 78 / DAY); c.thirst = Math.min(100, c.thirst + 88 / DAY);
  if (c.act !== 'rest' || c.path.length) c.fatigue = Math.min(100, c.fatigue + ((c.act === 'idle' ? 60 : 100) * rule(s, 'tired')) / DAY);
  sip(c);
  if (sails(s, c)) return;
  // Word gets around: nobody walks half a day to a shop that has just run out.
  if (c.path.length > 8 && (c.act === 'drink' || c.act === 'eat') && s.tick % 60 === c.id % 60) { const b = get(s, c.target), r = c.act === 'drink' ? 'water' : 'meals'; if (b && vends(s, b, r) && has(b.stock, r) < 1 && (r === 'water' || has(b.stock, 'rations') < 1)) return decide(s, c); }
  if (c.path.length) {
    // Nobody walks past one of them on the way to lunch.
    if (s.foes.length && c.job !== 'guard' && c.act !== 'flee' && s.tick % 6 === c.id % 6 && c.thirst < 86 && c.hunger < 93 && s.foes.some((f) => !f.away && Math.abs(f.x - c.x) + Math.abs(f.y - c.y) < 7)) return hide(s, c);
    const slow = (c.fatigue > 92 ? 0.7 : 1) * (c.sick > 0 ? 0.75 : 1) * (c.act === 'flee' ? 1.4 : 1) * (c.job === 'haul' ? rule(s, 'haul') : 1);
    if (!walk(s, c, 'person', slow)) { if (c.task?.got) c.act = 'store'; else decide(s, c); }
    return;
  }
  c.moving = false;
  const b = get(s, c.target);
  switch (c.act) {
    case 'heal': if (b && near(c, b) && tend(s, c, b)) return; return stop(c);
    case 'eat': case 'drink':
      if (b && near(c, b)) {
        if (b.kind === 'pump') { use(s, b.stock, 'rawWater', 1); c.thirst = Math.max(0, c.thirst - 55); if (next(s) < 0.3 && c.immune < s.tick) fall(s, c, 'pump', b); }
        else if ((c.act === 'drink' || c.act === 'eat') && isCistern(b)) serve(s, c, b);
        else if (c.act === 'eat' && loose(s, b, 'meals')) { use(s, b.stock, 'meals', 1); c.hunger = Math.max(0, c.hunger - 62); }
        else if (c.act === 'drink' && loose(s, b, 'water')) { use(s, b.stock, 'water', 1); c.thirst = Math.max(0, c.thirst - 62); }
        else if (!buy(s, c, c.act, b)) remember(s, c, 'stockout');
        // One trip for both, if the same place has them.
        else { if (vends(s, b, 'water')) fill(s, c, 'drink', b); if (vends(s, b, 'meals')) fill(s, c, 'eat', b); }
        if (roams(s, c)) pack(s, c, b);
      }
      return stop(c);
    case 'rest':
      c.fatigue = Math.max(0, c.fatigue - (b ? 300 * twist(b, 'rest') : 190) / DAY);
      if (s.foes.length && !b) return stop(c);
      if (c.thirst > 88 || c.hunger > 92 || (c.sick <= 0 && (c.fatigue < 3 || (!nightOf(s) && c.fatigue < 22) || (c.job === 'guard' && post(s) >= 0) || (c.job === 'build' && c.fatigue < 60 && pressing(s)))) || (c.sick > 0 && c.thirst > 60)) { const p = policyOf(s, c), h = hourOf(s); if (!(p.curfew && (h >= 21 || h < 6)) || c.thirst > 95) stop(c); }
      return;
    case 'work': if (!b || !runs(b) || s.tick > c.until || c.thirst > 80 || c.hunger > 85) stop(c); return;
    case 'haul': {
      const t = c.task;
      if (!t) return stop(c);
      const from = get(s, t.from), to = get(s, t.to);
      if (!t.got) { if (!from || !near(c, from) || !to || !take(s, c, t)) return stop(c); if (!goTo(s, c, to)) c.act = 'store'; return; }
      if (to && near(c, to)) { drop(s, c, to, from); return stop(c); }
      c.act = 'store'; return;
    }
    case 'store': {
      // Whatever is left in hand goes to the nearest place that keeps things.
      if (!c.carry) return stop(c);
      if (b && near(c, b)) { drop(s, c, b); return stop(c); }
      const l = s.buildings.filter((q) => q.tier > 0 && KIND[q.kind].store).sort((p, q) => Math.hypot(p.x - c.x, p.y - c.y) - Math.hypot(q.x - c.x, q.y - c.y)).find((q) => goTo(s, c, q));
      if (l) { c.target = l.id; c.task = null; } else { heap(s, Math.round(c.x), Math.round(c.y), { [c.carry.res]: c.carry.n }); c.carry = null; stop(c); }
      return;
    }
    case 'build': case 'fix': return ply(s, c);
    case 'protest': if (s.unrest.stage < 4 || s.tick > c.until || c.thirst > 85) stop(c); return;
    // Nobody gives them anything else to do on the way.
    case 'camp': case 'hunt': { const i = c.act === 'camp' ? bound(s, c) : sent(s, c); if (i < 0) stop(c); else if (s.tick % 10 === c.id % 10 && Math.hypot(c.x - X(i), c.y - Y(i)) > 1.6) decide(s, c); return; }
    case 'drill': if (!called(s, c)) stop(c); return;
    case 'meet': if (!gathered(s, c) || s.tick > c.until || c.thirst > 78 || c.hunger > 82 || s.foes.length) stop(c); return;
    case 'riot': {
      if (s.unrest.stage < 5 || s.tick > c.until || c.thirst > 85 || c.hunger > 90) return stop(c);
      const near_ = s.buildings.filter((q) => q.tier > 0 && Math.hypot(q.x - c.x, q.y - c.y) < 7)[c.id % 3];
      if (near_ && s.tick % 20 === 0) { near_.hp = Math.max(1, near_.hp - 3); float(s, near_.x, near_.y, 'Destrozos', 'bad'); }
      if (s.tick % 200 === 0) for (let i = 0; i < s.gate.length; i++) if (s.gate[i] > 1) s.gate[i] = 1;
      return;
    }
    case 'flee': if (!s.foes.length || s.tick > c.until) stop(c); return;
    default: if (s.tick % 10 === c.id % 10 && s.tick >= c.wait) decide(s, c);
  }
}

export function people(s: State) {
  now = s.tick;
  const d = D(s);
  d.crowd.fill(0);
  for (const c of s.citizens) if (c.act !== 'rest' || c.path.length) d.crowd[at(Math.round(c.x), Math.round(c.y))]++;
  for (const c of s.carts) d.crowd[at(Math.round(c.x), Math.round(c.y))] += 2;
  for (const b of s.buildings) b.present = 0;
  for (const c of s.citizens) if (c.act === 'work' && !c.path.length) { const b = get(s, c.target); if (b) b.present += angry(c) && s.unrest.stage >= 2 ? 0.5 : 1; }
  for (const c of s.citizens) live(s, c);
  for (const c of s.carts) roll(s, c);
  if (s.tick % 5 === 0) {
    const calm = !s.foes.length, night = nightOf(s);
    plan(s, s.citizens.filter((c) => c.job === 'haul' && c.act === 'idle' && !c.path.length && !c.carry && calm && c.wait <= s.tick && c.thirst < 62 && c.hunger < 68 && c.fatigue < (night ? 45 : 84) && !(c.sick > 40 && aware(s, c))).slice(0, 6), (m, t) => {
      const c = m as Citizen, f = get(s, t.from)!;
      if (goTo(s, c, f)) { c.act = 'haul'; c.task = t; c.target = 0; } else c.wait = s.tick + 40;
    });
    plan(s, s.carts.filter((c) => !c.task && !c.carry && !c.charging && c.charge > 25), (m, t) => { if (goTo(s, m, get(s, t.from)!, 'cart')) m.task = t; });
  }
}
function roll(s: State, c: Cart) {
  if (c.path.length) { c.charge = Math.max(0, c.charge - 0.02); if (!walk(s, c, 'cart', c.charge > 0 ? 1.5 : 0.5) && !c.carry) c.task = null; return; }
  c.moving = false;
  const t = c.task;
  if (t) {
    const from = get(s, t.from), to = get(s, t.to);
    if (!t.got) { if (!from || !near(c, from) || !to || !take(s, c, t) || !goTo(s, c, to, 'cart')) { if (!c.carry) c.task = null; else t.got = true; } return; }
    if (to && near(c, to)) { drop(s, c, to, from); c.task = null; return; }
    if (!to || !goTo(s, c, to, 'cart')) { heap(s, Math.round(c.x), Math.round(c.y), { [c.carry!.res]: c.carry!.n }); c.carry = null; c.task = null; }
    return;
  }
  if (c.carry) { heap(s, Math.round(c.x), Math.round(c.y), { [c.carry.res]: c.carry.n }); c.carry = null; }
  const base = s.buildings.find((b) => b.kind === 'command');
  if (c.charge <= 25 || c.charging) {
    c.charging = true;
    if (base && near(c, base, 2)) { if (s.grid.ratio > 0.8) c.charge += 0.35; if (c.charge >= 100) { c.charge = 100; c.charging = false; } } else if (!base || !goTo(s, c, base, 'cart')) c.charging = false;
  }
}
