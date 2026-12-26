/** Light, production, prices and who carries what to where. */
import { DAY, KEEP, KIND, RES, RES_INFO, SEASONS, TIERS, VITAL, type Kind, type Recipe, type Res } from './data.ts';
import { add, at, float, get, has, make, move, note, say, total, use, type Building, type Cart, type Citizen, type State, type Task, type Town } from './state.ts';
import { seasonOf, sunOf } from './time.ts';
import { EARLY, dim, quiet, siphons } from './wild.ts';
import { POWER, rents } from './valley.ts';
import { noise } from './rng.ts';
import { mark } from './chronicle.ts';
import { gives, twist } from './drift.ts';
import { rule } from './rules.ts';
import { REACH, WET, basin, depthAt, millOf, waterOf } from './hydro.ts';
import { harvest, spoil, tainted } from './soil.ts';
import { LEND, holds, larder } from './thirst.ts';
import { aim, haste } from './supply.ts';
import { plea, townOf, wanted } from './trade.ts';
import { breachAt, rushed, towersAt } from './breach.ts';

export const runs = (b: Building) => b.tier > 0 && b.mode === 'on';
export const produces = (b: Building, r: Res) => !!KIND[b.kind].recipes?.some((q) => q.out[r]);
const OUT_CAP = 40, BATTERY = 3500;

// ---------------------------------------------------------------- Light

export const windOf = (s: State) => Math.min(1.3, SEASONS[seasonOf(s)].wind * (0.45 + noise(s.tick / 260, 1, s.seed % 91) * 0.8) + (s.storm > 0 ? 0.4 : 0));
/** How hard the pumps push against everything that drinks from the pipes. */
export function press(s: State) {
  let lift = 0, thirst = 0;
  for (const b of s.buildings) if (runs(b)) { if (b.kind === 'pump') lift += b.staff ? b.power * waterOf(s, b) * TIERS[b.tier].eff : 0; else if (PIPED.has(b.kind)) thirst++; }
  s.head += (Math.min(1, lift / Math.max(1, thirst * 0.08)) - s.head) * 0.02;
}
const PIPED = new Set(['purifier', 'greenhouse', 'bakery', 'clinic', 'depot', 'habitat', 'market']);
/** Pressure left at a building: it falls with the distance to the nearest pump and with the climb. */
export function pressure(s: State, b: Building) {
  let k = 0;
  for (const p of s.buildings) if (p.kind === 'pump' && p.tier > 0) k = Math.max(k, 1 - (Math.abs(p.x - b.x) + Math.abs(p.y - b.y)) / 110 - Math.max(0, s.elev[at(b.x, b.y)] - s.elev[at(p.x, p.y)]) * 0.03);
  return Math.max(0, Math.min(1, s.head * k));
}
export const batteryMax = (s: State) => s.buildings.filter((b) => b.kind === 'battery' && b.tier > 0).length * BATTERY;
export function powerNeed(s: State, b: Building): number {
  if (!runs(b)) return 0;
  const k = KIND[b.kind], base = k.power + (b.kind === 'habitat' ? SEASONS[seasonOf(s)].cold * 1.2 : 0);
  const idle = k.recipes && b.eff === 0 && b.why !== 'Sin luz' ? 0.2 : 1;
  const law = b.kind === 'habitat' ? rule(s, 'homes') : k.group === 'Industria' ? Math.min(1, rule(s, 'industry')) : 1;
  return base * law * twist(b, 'light') * (b.tier >= 3 ? 0.6 : 1) * idle * (k.recipes ? 0.3 + 0.7 * b.throttle : 1);
}
export function grid(s: State) {
  const sun = sunOf(s) * SEASONS[seasonOf(s)].solar * (s.storm > 0 ? 0.3 : 1) * +!s.blackout, wind = windOf(s) * +!s.blackout, max = batteryMax(s);
  const gloom = siphons(s), dark = gloom.length || quiet(s) ? s.buildings.filter((b) => dim(s, b, gloom)) : [];
  let solar = 0, air = 0, demand = 0;
  for (const b of s.buildings) {
    if (b.spore && b.kind !== 'greenhouse') { /* Under the spores nothing shines. */ }
    else if (runs(b) && b.kind === 'solar') solar += KIND.solar.gen! * sun * (b.cond / 100) * TIERS[b.tier].eff;
    else if (runs(b) && b.kind === 'mill') { b.eff = millOf(s, b); air += KIND.mill.gen! * b.eff * TIERS[b.tier].eff; }
    else if (runs(b) && b.kind === 'turbine') air += KIND.turbine.gen! * wind * TIERS[b.tier].eff;
    else if (runs(b) && b.tier >= 3 && b.kind !== 'battery') solar += b.w * b.h * 0.35 * sun;
    if (!dark.includes(b)) demand += powerNeed(s, b);
  }
  let supply = solar + air + (rents(s, 'grid') && !s.blackout ? POWER : 0), burn = 0, left = supply - demand;
  s.battery = Math.min(s.battery, max);
  if (s.blackout) left = -demand;
  else if (left > 0) s.battery = Math.min(max, s.battery + left);
  else {
    const from = Math.min(s.battery, -left);
    s.battery -= from; left += from; supply += from;
    // Generators only light up when the battery is low.
    if (s.battery < max * 0.25) for (const b of s.buildings) if (b.kind === 'generator' && runs(b)) {
      if (has(b.stock, 'biofuel') > 0) { burn += 12; b.cycle += 1 / 60; b.eff = 1; b.why = ''; if (b.cycle >= 1) { b.cycle = 0; use(s, b.stock, 'biofuel', 1); } } else { b.eff = 0; b.why = 'Falta biocombustible'; }
    }
    supply += burn;
  }
  let rest = supply;
  // With something at the wall, or about to be, the towers come before anything.
  const watch = s.foes.length > 0 || (!!s.omen && s.omen.at - s.tick < EARLY), rank = (b: Building) => (watch && b.kind === 'tower' ? 6 : b.priority * 2 + +VITAL.includes(b.kind));
  for (let p = 6; p >= 0; p--) for (const b of s.buildings) if (rank(b) === p) {
    if (dark.includes(b)) { b.power = 0; continue; }
    const n = powerNeed(s, b);
    if (n === 0) { b.power = runs(b) && KIND[b.kind].power ? (rest > 0 ? 1 : 0) : 1; continue; }
    b.power = Math.max(0, Math.min(1, rest / n)); rest -= Math.min(rest, n);
  }
  s.grid = { supply: solar + air + burn, demand, solar, wind: air, burn, ratio: demand ? Math.min(1, supply / demand) : 1 };
}

// ---------------------------------------------------------------- Making things

function pick(b: Building): Recipe | null {
  const l = KIND[b.kind].recipes;
  if (!l) return null;
  // With no light or water, the kitchen falls back to rations.
  if (b.kind === 'bakery') b.recipe = (b.power < 0.3 || has(b.stock, 'water') < 2) && has(b.stock, 'biomass') >= 5 && has(b.stock, 'meals') < 4 ? 1 : 0;
  if (b.kind === 'digester') b.recipe = +(has(b.stock, 'tainted') >= 3);
  return l[b.recipe] ?? l[0];
}
export function produce(s: State, slow: (id: number) => number) {
  const season = SEASONS[seasonOf(s)];
  for (const b of s.buildings) {
    const k = KIND[b.kind], q = pick(b);
    if (!q || b.kind === 'generator') continue;
    if (!runs(b)) { b.eff = 0; b.why = b.tier === 0 ? '' : b.mode === 'pause' ? 'En pausa' : 'En cuarentena'; continue; }
    const foul = tainted(s, b);
    const lack = (Object.keys(q.in) as Res[]).find((r) => has(b.stock, r) < q.in[r]!), full = (Object.keys(q.out) as Res[]).find((r) => r !== 'sludge' && has(b.stock, r) >= OUT_CAP || (foul && has(b.stock, 'tainted') >= OUT_CAP));
    // Machines keep turning slowly while whoever runs them is out for lunch.
    const labor = !k.slots ? 1 : b.staff ? 0.35 + 0.65 * Math.min(1, b.present / k.slots) : 0, light = (b.recipe === 1 && b.kind === 'bakery') || !k.power ? 1 : b.power;
    b.why = depthAt(s, b) > WET ? 'Inundado' : b.spore ? 'Esporas' : lack ? `Falta ${RES_INFO[lack].name.toLowerCase()}` : full ? `Lleno de ${RES_INFO[full].name.toLowerCase()}` : light < 0.15 ? 'Sin luz' : labor === 0 ? 'Sin nadie' : '';
    if (b.why) { b.eff = 0; continue; }
    let e = labor * light * TIERS[b.tier].eff * b.throttle * slow(b.id);
    if (PIPED.has(b.kind)) e *= 0.45 + 0.55 * pressure(s, b);
    if (b.kind === 'greenhouse') e *= season.growth * harvest(s, b);
    if (b.kind === 'pump') e *= waterOf(s, b);
    e *= b.kind === 'greenhouse' ? rule(s, 'farm') : b.kind === 'pump' || b.kind === 'purifier' ? rule(s, 'water') : k.group === 'Industria' || b.kind === 'armory' ? rule(s, 'industry') : 1;
    e *= twist(b, 'make'); b.eff = e; b.cycle += e / q.ticks;
    if (b.cycle < 1) continue;
    b.cycle -= 1;
    for (const r of Object.keys(q.in) as Res[]) use(s, b.stock, r, q.in[r]!);
    for (const r of Object.keys(q.out) as Res[]) make(s, b.stock, foul && r === 'biomass' ? 'tainted' : r, q.out[r]!);
    const top = (Object.keys(q.out) as Res[])[0];
    if (top && ['concrete', 'meals', 'parts', 'cells', 'medkits', 'ammo'].includes(top)) float(s, b.x + b.w / 2, b.y, `+${q.out[top]} ${RES_INFO[top].name}`, 'good');
    if (has(b.stock, 'sludge') > 30) { use(s, b.stock, 'sludge', 10); spoil(s, b, 3, 8); float(s, b.x, b.y, 'Vierte lodo', 'bad'); say(s, 'La depuradora vierte lodo: enferma a la gente. Falta un digestor', 'bad', b.x, b.y); s.unrest.calm = 0; if (!spilled(s)) mark(s, 'spill', 'El lodo llega a la calle', 'bad', 0, b.x, b.y); s.spill = s.tick; s.leak = { x: b.x, y: b.y }; }
  }
}
export const spilled = (s: State) => s.tick - s.spill < DAY;

/** Raw water travels by pipe, as far as the pressure takes it. Everything else goes on someone's back. */
export function pipes(s: State) {
  const from = s.buildings.filter((b) => b.kind === 'pump' && b.tier > 0 && b.mode !== 'quarantine');
  for (const b of s.buildings) if (runs(b) && KIND[b.kind].recipes?.[0].in.rawWater && has(b.stock, 'rawWater') < 14) {
    const p = pressure(s, b), a = from.sort((x, y) => has(y.stock, 'rawWater') - has(x.stock, 'rawWater'))[0], n = Math.min(4 * p, has(a?.stock ?? {}, 'rawWater') - (a?.floor ?? 0));
    if (p > 0.25 && n > 0.1) move(a.stock, b.stock, 'rawWater', n);
  }
}

// ---------------------------------------------------------------- Prices and payments

const GOAL = 24;
export function prices(s: State) {
  for (const b of s.buildings) for (const r of KIND[b.kind].sells ?? []) {
    const base = RES_INFO[r].price, want = base * Math.min(s.cap, rule(s, 'price') * Math.max(0.8, 1 + ((GOAL / 2 - has(b.stock, r)) / GOAL) * 2.4)) * twist(b, 'price');
    b.prices[r] = (b.prices[r] ?? base) * 0.7 + want * 0.3;
  }
}
/** Between buildings. Whoever cannot pay it all pays what they have. */
function pay(s: State, from: Building, to: Building, r: Res, n: number) {
  const a = KIND[from.kind].business, b = KIND[to.kind].business, due = RES_INFO[r].price * n;
  if (!a && !b) return;
  const p = Math.min(due, b ? to.cash : Math.max(0, s.treasury));
  if (b) { to.cash -= p; note(s, to, `Compra ${RES_INFO[r].name.toLowerCase()}`, -p); } else s.treasury -= p;
  if (a) { from.cash += p; note(s, from, `Vende ${RES_INFO[r].name.toLowerCase()}`, p); } else s.treasury += p;
}

// ---------------------------------------------------------------- Carrying

export interface Need { b: Building; res: Res; n: number; urg: number; only?: 'makers' }
interface Books { inc: Map<string, number>; out: Map<string, number> }
const key = (id: number, r: Res) => `${id}|${r}`;
function books(s: State): Books {
  const inc = new Map<string, number>(), out = new Map<string, number>(), sum = (m: Map<string, number>, k: string, n: number) => m.set(k, (m.get(k) ?? 0) + n);
  for (const c of [...s.citizens, ...s.carts]) if (c.task) { if (c.task.to) sum(inc, key(c.task.to, c.task.res), c.task.n); if (!c.task.got) sum(out, key(c.task.from, c.task.res), c.task.n); }
  return { inc, out };
}
/** Whether some barge picks this up here. What waits for it on the dock is not for anyone else, while somebody further on still wants it. */
export const ships = (s: State, b: Building, r: Res) => s.barges.some((g) => g.on && g.stops.some((t) => t.dock === b.id && t.take.includes(r)));
/** What there is of something at home. What waits on a dock is already half gone. */
export const homely = (s: State, r: Res) => s.buildings.reduce((n, b) => n + (b.kind === 'dock' ? 0 : has(b.stock, r)), 0);
/** Whether home is too short of something to send it away. For a promise you go further. */
export function short(s: State, r: Res, promised = false): boolean {
  const k = (KEEP[r] ?? 8) * (promised ? 0.6 : 1); return homely(s, r) < k * (r === 'water' ? s.citizens.length * 1.9 : r === 'meals' ? s.citizens.length * 1.7 : 1);
}
/** What can still be sent to them without leaving home short. */
export const owes = (s: State, t: Town, r: Res) => (short(s, r, !!t.ask?.yes && plea(t)!.res === r) ? 0 : wanted(t, r));
export const FED: Res[] = ['water', 'meals'];
/** The dock closest to the common house. What lands there is carried into town like anything else. */
export function port(s: State): Building | undefined {
  const h = s.buildings.find((b) => b.kind === 'command'); let best: Building | undefined, d = 1e9;
  for (const b of s.buildings) if (b.kind === 'dock' && b.tier > 0) { const e = h ? far(b, h) : 0; if (e < d) { d = e; best = b; } }
  return best;
}
/** Whether some barge leaves this here to be eaten or drunk. People buy it at the dock itself, with nobody to carry it. */
export const feeds = (s: State, b: Building, r: Res) => b.kind === 'dock' && FED.includes(r) && !ships(s, b, r) && s.barges.some((g) => g.on && g.stops.some((t) => t.dock === b.id) && g.stops.some((t) => t.take.includes(r))) && port(s) !== b;
/** The villages that what waits here is for. */
const abroad = (s: State, b: Building, r: Res) => s.towns.filter((z) => wanted(z, r) >= 1 && s.barges.some((g) => g.on && g.stops.some((t) => t.dock === b.id && t.take.includes(r)) && g.stops.some((t) => t.dock === z.id && !t.take.includes(r))));
/** How much of one thing is kept at a dock. Food and water, only for those who live around it: the rest would be missed in town. */
export function pile(s: State, b: Building, r: Res): number {
  const t = KIND[b.kind].away && townOf(s, b.id); if (t) return owes(s, t, r);
  if (!FED.includes(r) || b === port(s)) return 60;
  return Math.min(60, 8 + 2 * s.citizens.reduce((n, c) => { const h = get(s, c.home); return n + +(!!h && far(h, b) < 20); }, 0));
}
/** What the barges that call here are going to leave further on. */
const asked = (s: State, b: Building, r: Res) => { const ids = new Set<number>(); for (const g of s.barges) if (g.on && g.stops.some((t) => t.dock === b.id && t.take.includes(r))) for (const t of g.stops) if (!t.take.includes(r)) ids.add(t.dock); let n = 0; for (const id of ids) { const z = get(s, id); if (z) n += Math.max(0, pile(s, z, r) - has(z.stock, r)); } return Math.min(40, n); };
export const vends = (s: State, b: Building, r: Res) => !!KIND[b.kind].sells?.includes(r) || feeds(s, b, r);
export const stored = (b: Building) => Object.values(b.stock).reduce((n, v) => n + v, 0);

export function needs(s: State, bk = books(s)): Need[] {
  const l: Need[] = [], want = (b: Building, res: Res, goal: number, urg: number, only?: 'makers', site = false, rush = 0) => {
    // A shop half full can wait; the last sack of a site cannot, or it would never be finished.
    const have = site ? has(b.site!.got, res) : has(b.stock, res), n = Math.floor(goal - have - (bk.inc.get(key(b.id, res)) ?? 0));
    if (n >= 1) l.push({ b, res, n, urg: site ? urg : urg * (0.35 + 0.65 * (n / goal)) + rush * (n / goal), only });
  };
  const way = breachAt(s);
  for (const b of s.buildings) {
    if (b.mode === 'quarantine') continue;
    if (b.site) for (const r of Object.keys(b.site.need) as Res[]) want(b, r, b.site.need[r]!, rushed(s, b) ? 3 : b.tier ? 0.9 : 1, undefined, true);
    if (!runs(b)) continue;
    const k = KIND[b.kind];
    for (const q of k.recipes ?? []) for (const r of Object.keys(q.in) as Res[]) if ((q === k.recipes![0] || b.kind === 'digester') && !(r === 'rawWater' && s.head > 0.3)) want(b, r, Math.max(8, q.in[r]! * (b.kind === 'bakery' ? 10 : 5)), b.kind === 'bakery' || b.kind === 'purifier' || b.kind === 'clinic' ? 1.35 : 1);
    // Nobody crosses the city for three litres: a cistern waits for a full load.
    if (b.kind === 'cistern') { if ((b.folk ?? 0) > 1 && has(b.stock, 'water') < aim(s, b)) want(b, 'water', aim(s, b), 1.3, undefined, false, haste(s, b)); else if (holds(b) - has(b.stock, 'water') >= 10) want(b, 'water', holds(b), 0.8, 'makers'); want(b, 'meals', larder(s, b), 1.3); }
    // A clinic with people in its beds also gives them something to drink and eat.
    if (b.kind === 'clinic' && s.citizens.some((c) => c.act === 'heal' && c.target === b.id)) { want(b, 'water', 14, 1.35); want(b, 'meals', 6, 1.2); }
    for (const r of k.sells ?? []) if (!produces(b, r)) want(b, r, r === 'rations' ? GOAL : aim(s, b), r === 'rations' ? 0.3 : 1.3, undefined, false, r === 'rations' ? 0 : haste(s, b));
    if (b.kind === 'tower') want(b, 'ammo', 14, way && towersAt(s, way).includes(b) ? 2.5 : 0.9);
    if (b.kind === 'command') { want(b, 'rations', 20, 0.4); want(b, 'parts', 12, 0.35); }
    // A dock only asks for what a barge is going to take away.
    if (b.kind === 'dock') { if (stored(b) < k.store!) for (const r of RES) if (ships(s, b, r)) { const t = abroad(s, b, r), vow = t.some((z) => z.ask?.yes && plea(z)!.res === r); want(b, r, asked(s, b, r), vow ? 1 : FED.includes(r) && !t.length ? 0.9 : 0.5, t.length ? undefined : 'makers'); } }
    else if (k.store && stored(b) < k.store) for (const r of RES) if (r !== 'rawWater') want(b, r, r === 'sludge' ? 30 : 60, 0.22, 'makers');
  }
  return l;
}
export function spare(s: State, b: Building, r: Res, bk = books(s)): number {
  const k = KIND[b.kind], store = b.kind === 'pile' || b.kind === 'command' || b.kind === 'warehouse' || b.kind === 'cistern' || (b.kind === 'dock' && !feeds(s, b, r));
  // The meals put by in a cistern are for its neighbours.
  if (b.kind === 'cistern' && r !== 'water') return 0;
  if (b.tier === 0 || b.mode === 'quarantine' || (!store && !produces(b, r) && !gives(b, r) && !(r === 'tainted' && b.kind === 'greenhouse'))) return 0;
  return has(b.stock, r) - (bk.out.get(key(b.id, r)) ?? 0) - b.floor - (k.sells?.includes(r) ? 8 : 0) - (b.kind === 'dock' && ships(s, b, r) ? Math.min(has(b.stock, r), asked(s, b, r)) : 0);
}
const far = (a: { x: number; y: number }, b: { x: number; y: number }) => Math.abs(a.x - b.x) + Math.abs(a.y - b.y);

export function nearest(s: State, x: number, y: number, r: Res, n: number): Building | null {
  const bk = books(s);
  let best: Building | null = null, d = 1e9;
  for (const b of s.buildings) if (spare(s, b, r, bk) >= n) { const e = far(b, { x, y }); if (e < d) { d = e; best = b; } }
  return best;
}
/** Nobody carries to a dock what is already closer to where the barge would leave it. */
function onward(s: State, f: Building, b: Building, r: Res): boolean {
  const d = far(f, b);
  return s.barges.some((g) => g.on && g.stops.some((t) => t.dock === b.id && t.take.includes(r)) && g.stops.some((t) => { const z = get(s, t.dock); return !!z && !t.take.includes(r) && far(f, z) > d; }));
}
/** The best errand for each free pair of hands: what is most missed, less how far it is. */
export function plan(s: State, free: (Citizen | Cart)[], give: (m: Citizen | Cart, t: Task) => void) {
  if (!free.length) return;
  const bk = books(s), l = needs(s, bk), src = new Map<Res, Building[]>();
  for (const r of RES) src.set(r, s.buildings.filter((b) => spare(s, b, r, bk) >= 1));
  for (const m of free) {
    const cap = 'charge' in m ? 36 : 10;
    let best: { need: Need; from: Building; n: number } | null = null, top = -45;
    for (const q of l) {
      if (q.n < 1) continue;
      for (const f of src.get(q.res)!) {
        // What a cistern keeps is for those around it.
        if (f === q.b || (f.kind === 'cistern' && far(f, q.b) > LEND) || (q.b.kind === 'dock' && !q.b.site && !onward(s, f, q.b, q.res))) continue;
        const maker = f.kind === 'pile' || produces(f, q.res), have = spare(s, f, q.res, bk);
        if (have < 1 || (q.only === 'makers' && (!maker || (f.kind !== 'pile' && have < 14)))) continue;
        const n = Math.floor(Math.min(cap, q.n, have)), d = far(m, f) + far(f, q.b);
        if ('charge' in m && (n < 12 || d < 12)) continue;
        const v = q.urg * 60 + (q.b.priority - 1) * 25 + (n / cap) * 14 - d * 0.6;
        if (v > top) { top = v; best = { need: q, from: f, n }; }
      }
    }
    if (!best) continue;
    const t: Task = { kind: 'haul', from: best.from.id, to: best.need.b.id, res: best.need.res, n: best.n, got: false }, a = key(t.from, t.res), b = key(t.to, t.res);
    best.need.n -= t.n;
    bk.out.set(a, (bk.out.get(a) ?? 0) + t.n); bk.inc.set(b, (bk.inc.get(b) ?? 0) + t.n);
    give(m, t);
  }
}
export function take(s: State, m: Citizen | Cart, t: Task): boolean {
  const f = get(s, t.from);
  if (!f) return false;
  const bag = {}, n = move(f.stock, bag, t.res, Math.min(t.n, Math.floor(has(f.stock, t.res))));
  if (n < 1) { move(bag, f.stock, t.res, n); return false; }
  t.n = n; t.got = true; m.carry = { res: t.res, n };
  return true;
}
export function drop(s: State, m: Citizen | Cart, to: Building, from?: Building) {
  if (!m.carry) return;
  const { res, n } = m.carry, need = to.site ? (to.site.need[res] ?? 0) - has(to.site.got, res) : 0;
  const a = Math.min(n, Math.max(0, need));
  if (a) { add(to.site!.got, res, a); if (from) pay(s, from, to, res, a); }
  if (n - a > 0) { add(to.stock, res, n - a); if (from) pay(s, from, to, res, n - a); }
  m.carry = null;
}
/** How long the stores would last with nobody making more. */
export const foodDays = (s: State) => s.buildings.reduce((n, b) => n + has(b.stock, 'meals') + has(b.stock, 'rations') * 0.7, 0) / Math.max(1, s.citizens.length * 1.7);
export const waterDays = (s: State) => s.buildings.reduce((n, b) => n + has(b.stock, 'water'), 0) / Math.max(1, s.citizens.length * 1.9);
/** The best next source of light: water that nobody uses, then panels that need cells, then somewhere to keep it, then wind. */
export function light(s: State): Kind {
  const has2 = (k: Kind, n: number) => s.buildings.filter((b) => b.kind === k).length >= n;
  if (REACH.some((_, r) => r && s.canal.flow[r] > 20 && !s.buildings.some((b) => b.kind === 'mill' && basin(s, b) === r))) return 'mill';
  if (!has2('cellfab', 1) && s.buildings.filter((b) => b.kind === 'solar' && b.tier > 0 && b.cond < 55).length > 1) return 'cellfab';
  return has2('battery', 4) ? 'turbine' : 'battery';
}
/** Which step holds back food or water: there is no use in more of what is already piling up. Nothing, when all it lacks is hands. */
export function narrow(s: State, r: 'water' | 'meals'): Kind | null {
  const stuck = (k: Kind): Kind | null => {
    const l = s.buildings.filter((b) => b.kind === k && runs(b)), n = l.length || 1;
    if (l.filter((b) => b.power < 0.6).length / n >= 0.5) return light(s);
    return l.length && l.filter((b) => !b.staff).length / n >= 0.5 ? null : k;
  };
  const none = (k: Kind) => !s.buildings.some((b) => b.kind === k && b.tier > 0);
  if (r === 'water') { const l = s.buildings.filter((b) => b.kind === 'purifier' && runs(b)); return none('pump') || l.filter((b) => has(b.stock, 'rawWater') < 8).length / (l.length || 1) >= 0.5 && l.length ? stuck('pump') : stuck('purifier'); }
  return none('bakery') ? 'bakery' : total(s, 'biomass') < 40 ? stuck('greenhouse') : waterDays(s) < 0.4 ? narrow(s, 'water') : stuck('bakery');
}
