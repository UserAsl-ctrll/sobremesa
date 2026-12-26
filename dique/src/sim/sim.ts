/** The heart: one step of time, and everything the player can order. No screen in sight. */
import { rains } from './thirst.ts';
import { BASIC, CAUSES, DAY, KIND, N, RES_INFO, SEASONS, TIERS, UPGRADE, VITAL, WALLS, type Bag, type Cause, type Kind, type Res } from './data.ts';
import { cannotUpgrade, heap, people, upgrade } from './agents.ts';
import { batteryMax, foodDays, waterDays, grid, pipes, press, prices, produce } from './economy.ts';
import { HELP, hurried, opening } from './breach.ts';
import { lost, river, surge } from './flood.ts';
import { health } from './fever.ts';
import { angry, beds, blockade, remember, society, zoneOf } from './society.ts';
import { boats } from './boats.ts';
import { atSea } from './sea.ts';
import { friend, townOf } from './trade.ts';
import { towns } from './towns.ts';
import { groups } from './groups.ts';
import { nextSize } from './hydro.ts';
import { D, SEA, X, Y, add, at, float, get, has, isWater, newBarge, note, say, spend, unregister, use, type Barge, type Building, type Citizen, type State } from './state.ts';
import './monsters.ts';
import { ruin, threats } from './threat.ts';
import { fresh } from './wild.ts';
import { dayOf, hourOf, seasonOf } from './time.ts';
import { ABROAD, cannotPlace, isles, person, rig, place, newWorld } from './world.ts';
import { int, next } from './rng.ts';
import { died, mark, watch } from './chronicle.ts';
import { politics, toll } from './politics.ts';
import { CHARTERS, LAWS, rule } from './rules.ts';
import { found, upstream } from './rival.ts';
import { company } from './corp.ts';
import { cannotPlant, gather, grow, tend } from './green.ts';
import { supplies } from './supply.ts';
import { firstSoil, soils } from './soil.ts';
import { firstLife } from './valley.ts';
import { route } from './path.ts';
import { rumors } from './rumor.ts';
import { drifts } from './drift.ts';
import { dwell, fame, mourn, recall } from './scars.ts';
import { downed } from './tales.ts';
import { eager, ties, willing } from './ties.ts';
import { guide } from './guide.ts';

export function step(s: State) {
  if (s.lost) return;
  s.tick++;
  const t = s.tick;
  grid(s);
  river(s); press(s);
  produce(s, () => 1);
  people(s); boats(s); towns(s); atSea(s);
  threats(s); if (s.guide && t % 10 === 0) guide(s);
  if (s.shut && !s.foes.length && t % 20 === 0) reopen(s);
  if (t % 20 === 0) { pipes(s); prices(s); blockade(s); society(s); politics(s); groups(s); watch(s); }
  if (t % 30 === 15) rumors(s);
  if (t % 150 === 75) drifts(s);
  if (t % 150 === 0) soils(s);
  if (t % 120 === 90) supplies(s);
  // The city upriver has land of its own, and nobody looks at it closely enough.
  if (s.towns.length) { if (t % 60 === 0) grow(s); if (t % 120 === 60) tend(s); }
  if (t % 30 === 0) { rains(s); staff(s); health(s); wear(s); passAway(s); ties(s); }
  if (t % 60 === 0) for (let i = 0; i < N * N; i++) if (s.traffic[i]) s.traffic[i] = s.traffic[i] < 0.05 ? 0 : s.traffic[i] * 0.965;
  if (t % 10 === 0) { for (const f of [s.flowIn, s.flowOut]) for (const r of Object.keys(f) as Res[]) f[r]! *= 1 - 10 / DAY; s.floats = s.floats.filter((f) => t - f.t < 40); }
  if (t % DAY === Math.floor(DAY / 3)) payday(s);
  if (t % DAY === Math.floor(DAY / 4)) dawn(s);
  if (t % DAY === Math.floor(DAY / 2)) toll(s);
  if (s.front && t >= s.front) { s.front = 0; storm(s); }
  if (s.blackout > 0 && --s.blackout === 0) say(s, 'Vuelve la luz', 'good');
  if (s.storm > 0 && --s.storm === 0) say(s, 'Pasa el temporal', 'good');
  if (s.rival) upstream(s);
}

// ---------------------------------------------------------------- Who does what

/** Whoever can be spared and has slept: a tired pair of hands finishes nothing in time. */
const rested = (l: Citizen[]) => l.filter((q) => q.job === 'work' && !q.aboard && q.sick <= 0).sort((p, q) => +!!p.work - +!!q.work || p.fatigue - q.fatigue || p.id - q.id)[0];
/** Whoever knows how to hold a wall is called first and sent back last. */
const known = (p: Citizen, q: Citizen) => eager(q) - eager(p);
/** Hands go where the player asked; the rest fill the workplaces, first the ones with priority. */
export function staff(s: State) {
  const l = s.citizens, wantH = Math.min(s.crew.haul, l.length), soon = hurried(s) || opening(s), wantB = s.crew.build + (soon ? HELP : 0), wantG = Math.max(0, s.crew.guard + (s.levy ?? 0) - (s.lent?.length ?? 0));
  const count = (j: Citizen['job']) => l.filter((c) => c.job === j && c.guest === undefined).length;
  for (const [j, n] of [['haul', wantH], ['build', wantB], ['guard', wantG]] as const) {
    let k = count(j);
    while (k > n) { const c = l.filter((q) => q.job === j && !q.carry && q.guest === undefined).sort(known).pop(); if (!c) break; c.job = 'work'; delete c.left; c.act = 'idle'; c.path = []; c.task = null; k--; }
    while (k < n) { const may = l.filter((q) => (j === 'guard' ? willing(s, q) : s.school?.id !== q.id)), c = (j === 'guard' ? may.filter((q) => q.job === 'work' && eager(q) > 0 && q.sick <= 0).sort(known)[0] : undefined) ?? (soon ? rested(may) : may.find((q) => q.job === 'work' && !q.work)) ?? may.find((q) => q.job === 'work'); if (!c) break; if (j === 'guard' && s.levy) { const b = get(s, c.work); if (b) c.left = b.kind; } c.job = j; c.work = 0; if (c.act === 'work' || c.act === 'idle') { c.act = 'idle'; c.path = []; } k++; }
  }
  // At the same priority, whatever puts water and food on the table, or heals, goes first.
  const rank = (b: Building) => b.priority * 2 + +VITAL.includes(b.kind), open = s.buildings.filter((b) => KIND[b.kind].slots && b.tier > 0 && b.mode === 'on').sort((a, b) => rank(b) - rank(a) || a.id - b.id);
  for (const c of l) if (c.work && (c.job !== 'work' || !open.some((b) => b.id === c.work))) c.work = 0;
  for (const b of open) {
    const have = l.filter((c) => c.work === b.id);
    for (let k = have.length; k < KIND[b.kind].slots; k++) {
      const idle = l.filter((q) => q.job === 'work' && !q.work);
      // With nobody free, an important place takes hands from a lesser one.
      const c = idle.sort((p, q) => Math.hypot(p.x - b.x, p.y - b.y) - Math.hypot(q.x - b.x, q.y - b.y))[0] ?? (b.priority > 0 ? l.find((q) => { const w = get(s, q.work); return w && rank(w) < rank(b) && (l.filter((z) => z.work === q.work).length > 1 || w.priority === 0 || (w.kind === 'market' && VITAL.includes(b.kind))); }) : undefined);
      if (!c) break;
      c.work = b.id; if (c.act === 'work') { c.act = 'idle'; c.path = []; }
    }
  }
  for (const b of s.buildings) b.staff = l.filter((c) => c.work === b.id).length;
  for (const c of l) if (!get(s, c.home)) {
    c.home = 0;
    const near = s.buildings.filter((b) => b.tier > 0 && b.mode !== 'quarantine' && (KIND[b.kind].beds ?? 0) > l.filter((q) => q.home === b.id).length).sort((a, b) => Math.hypot(a.x - c.x, a.y - c.y) - fame(s, a) * 12 - Math.hypot(b.x - c.x, b.y - c.y) + fame(s, b) * 12)[0];
    if (near) c.home = near.id;
  }
}

// ---------------------------------------------------------------- Each morning

function payday(s: State) {
  let short = 0;
  for (const c of s.citizens) {
    const b = get(s, c.work), shop = b && KIND[b.kind].business ? b : null, w = s.wage, zone = s.policy[zoneOf(s, get(s, c.home))], tax = Math.min(0.6, s.tax + zone.tax);
    let got = 0;
    if (shop && shop.cash >= w) { shop.cash -= w; got = w; note(s, shop, 'Sueldos', -w); } else if (s.treasury >= w) { s.treasury -= w; got = w; }
    if (!got) { remember(s, c, 'wage'); short++; continue; }
    c.cash += got * (1 - tax); s.treasury += got * tax;
  }
  if (short) say(s, `${short} personas se quedan sin cobrar`, 'bad');
  // What a business earns beyond a cushion comes back to the common till, and so does part of large savings.
  for (const b of s.buildings) if (KIND[b.kind].business && b.cash > 120) { const k = (b.cash - 120) * 0.6; b.cash -= k; s.treasury += k; note(s, b, 'A la caja común', -k); }
  for (const c of s.citizens) if (c.cash > 70) { const k = (c.cash - 70) * 0.35; c.cash -= k; s.treasury += k; }
}

function dawn(s: State) {
  if (s.towns.length) { company(s); gather(s); }
  dwell(s);
  const d = dayOf(s), q = seasonOf(s), free = beds(s) - s.citizens.length;
  if ((d - 1) % 6 === 0 && d > 1) say(s, `Empieza ${SEASONS[q].name.toLowerCase()}`, 'info');
  // A storm is seen coming, so there is time to bring the barges in.
  if ((q === 3 && next(s) < 0.3) || (q === 2 && next(s) < 0.15)) { s.front = s.tick + Math.round(DAY * 0.35); say(s, 'Se levanta mar: llega un temporal', 'bad'); }
  // The thaw and the autumn rains bring the river down. The first one comes early and small.
  if (d === 3 && !s.guide) surge(s, 0.4, 220); else if (d > 5 && q % 2 === 0 && next(s) < 0.28) surge(s);
  if (free > 0 && s.legitimacy > 55 && foodDays(s) > 1 && waterDays(s) > 0.6 && s.unrest.stage < 3) {
    const n = Math.min(free, Math.round((1 + int(s, s.legitimacy > 75 ? 3 : 2)) * rule(s, 'growth')));
    for (let k = 0; k < n; k++) person(s, 62, 78);
    say(s, n === 1 ? 'Llega una persona nueva' : `Llegan ${n} personas nuevas`, 'good', 62, 78);
  }
  for (const [k, ok, text] of [['week', d > 7, 'Una semana en pie'], ['forty', s.citizens.length >= 40, 'Ya son cuarenta'], ['green', s.buildings.filter((b) => b.tier === 4).length >= 3, 'Tres vergeles'], ['year', d > 24, 'Un año entero'], ['friends', s.towns.filter(friend).length > 1, 'Dos aldeas amigas']] as const) if (ok && !s.done.includes(k)) { s.done.push(k); say(s, `Logro: ${text}`, 'good'); }
}
export function storm(s: State) {
  mark(s, 'storm', 'Llega un temporal', 'bad'); s.storm = DAY * 0.6; surge(s, 0.35, Math.round(nextSize(s) * 0.7));
  say(s, 'Temporal: menos sol, más viento y mar brava', 'bad');
  // The surge reaches low ground near the sea unless there is a wall in front.
  for (const b of [...s.buildings]) if (!KIND[b.kind].away) for (let d = 1; d < 9; d++) {
    const i = at(Math.min(N - 1, b.x + b.w - 1 + d), b.y);
    if (s.wall[i]) break;
    if (s.ground[i] === SEA && s.elev[at(b.x, b.y)] <= 2) { b.hp = Math.max(1, b.hp - 60); float(s, b.x, b.y, 'Oleaje', 'bad'); break; }
  }
}

// ---------------------------------------------------------------- Wear, growth and loss

function wear(s: State) {
  const growth = SEASONS[seasonOf(s)].growth, k = 30 / DAY;
  for (const b of [...s.buildings]) {
    if (b.kind === 'pile') { if (Object.values(b.stock).every((n) => n < 0.01)) { s.buildings.splice(s.buildings.indexOf(b), 1); unregister(s, b); } continue; }
    if (b.tier === 0) continue;
    if (b.kind === 'solar') b.cond = Math.max(0, b.cond - 3.2 * k * (s.storm > 0 ? 3 : 1));
    if (b.tier >= 3 && !b.site) { const z = b.bio; b.bio = Math.min(100, b.bio + 11 * growth * rule(s, 'bio') * k); if (z < 60 && b.bio >= 60 && b.tier === 3) say(s, `${KIND[b.kind].name}: ya puede ser vergel`, 'good', b.x, b.y); }
    // Left alone, the green breaks the concrete.
    if (b.tier === 4 && b.bio >= 100) b.hp = Math.max(1, b.hp - 12 * k);
    else if (b.tier === 1) b.hp = Math.max(b.maxHp * 0.4, b.hp - 5 * k);
  }
}
function passAway(s: State) {
  for (const c of s.citizens.filter((q) => q.health <= 0)) {
    if (c.carry) heap(s, Math.round(c.x), Math.round(c.y), { [c.carry.res]: c.carry.n });
    // Whoever came from the other city is counted, and missed, there.
    if (c.guest !== undefined) { s.treasury += c.cash; s.citizens.splice(s.citizens.indexOf(c), 1); say(s, `Cae ${c.name}, que había venido a ayudar`, 'bad', Math.round(c.x), Math.round(c.y)); continue; }
    const cause: Cause = c.thirst >= 100 ? 'thirst' : c.hunger >= 100 ? 'hunger' : c.sick > 0 ? 'fever' : c.exposure > 80 ? 'cold' : 'blow';
    s.treasury += c.cash; s.dead++; s.died[cause] = (s.died[cause] ?? 0) + 1;
    s.citizens.splice(s.citizens.indexOf(c), 1);
    say(s, `Muere ${c.name}, ${CAUSES[cause]}`, 'bad', Math.round(c.x), Math.round(c.y));
    const ev = died(s, cause, CAUSES[cause], Math.round(c.x), Math.round(c.y));
    mourn(s, c, cause, ev); if (cause === 'blow') downed(s, c);
    for (const q of s.citizens) if (q.home === c.home || q.work === c.work && c.work) remember(s, q, 'death', ev);
  }
  if (!s.citizens.length) { s.lost = true; say(s, 'No queda nadie', 'bad'); }
}

// ---------------------------------------------------------------- Orders. Each one returns why it cannot be done, or nothing.

export function build(s: State, kind: Kind, x: number, y: number, turned = false): string {
  const why = cannotPlace(s, kind, x, y, turned);
  if (why) return why;
  const b = place(s, kind, x, y, 0, turned);
  s.works = s.works.filter((w) => D(s).occ[w.i] !== b.id);
  return '';
}
export function lay(s: State, what: 'road' | 'wall' | 'gate' | 'raze' | 'plant', i: number, tier: number): string {
  if (X(i) >= ABROAD) return 'Esa isla es de otros';
  if (D(s).occ[i]) return 'Ya hay un edificio';
  if (what === 'plant') {
    const why = cannotPlant(s, i); if (why) return why;
    // One trip covers the tiles around, so there is no need to stand on each one.
    if (s.works.some((w) => w.what === 'plant' && Math.abs(X(w.i) - X(i)) < 4 && Math.abs(Y(w.i) - Y(i)) < 4)) return '';
    if (!route(s, 62, 60, X(i), Y(i), 1, 1)) return 'Nadie llega hasta ahí';
    s.works.push({ id: s.id++, what, i, tier: 0, by: 0 }); return '';
  }
  const wet = isWater(s, i);
  if (wet && what !== 'road' && what !== 'raze') return 'Aquí hay agua';
  if (s.ground[i] === SEA) return 'Demasiado hondo';
  if (what === 'raze') { const had = s.works.length; s.works = s.works.filter((w) => w.i !== i); if (had !== s.works.length) return ''; if (!s.wall[i] && !s.road[i]) return 'Nada que quitar'; }
  if (what === 'road') { if (tier === 5) { const e = s.elev[i]; if (wet || ![1, -1, N, -N].some((d) => s.elev[i + d] - e > 1 && s.elev[i + d] - e < 6)) return 'Va al pie de un desnivel'; } else tier = wet ? 4 : Math.min(tier, 3); if (s.wall[i] && !s.gate[i]) return 'Hay un muro'; if (s.road[i] === tier || (!wet && tier !== 5 && s.road[i] > tier)) return 'Ya está hecho'; }
  if (what === 'wall' && s.wall[i] >= tier && !s.gate[i]) return 'Ya está hecho';
  if (what === 'gate') { tier = Math.max(2, s.wall[i]); if (s.gate[i]) return 'Ya hay una puerta'; }
  s.works = s.works.filter((w) => w.i !== i);
  s.works.push({ id: s.id++, what, i, tier, by: 0 });
  return '';
}
/** Shuts every gate while the danger lasts, and opens them again as they were. */
export function shutAll(s: State) {
  s.shut ??= []; for (let i = 0; i < N * N; i++) if (s.gate[i] && s.gate[i] < 4) { s.shut.push([i, s.gate[i]]); s.gate[i] = 4; D(s).dirty.add(i); }
}
export function reopen(s: State) {
  for (const [i, v] of s.shut ?? []) if (s.gate[i] === 4) { s.gate[i] = v; D(s).dirty.add(i); }
  if (s.shut?.length) say(s, 'Pasó el peligro: se abren las puertas', 'good'); s.shut = null;
}
/** Puts back the bridges the water took. */
export function rebridge(s: State) { for (const i of lost(s)) lay(s, 'road', i, 2); }
/** Gate tiles next to each other are one gate. */
export function setGate(s: State, i: number, v: number) {
  const seen = new Set<number>(), go = [i];
  while (go.length) { const k = go.pop()!; if (seen.has(k) || !s.gate[k]) continue; seen.add(k); s.gate[k] = v; D(s).dirty.add(k); go.push(k + 1, k - 1, k + N, k - N); }
}
/** Pulls it down and leaves half of what it cost, plus what it held, on the ground. */
export function salvage(s: State, b: Building): string {
  if (b.kind === 'command' || KIND[b.kind].away) return b.kind === 'command' ? 'La casa común no se toca' : 'No es nuestra';
  const back: Bag = {};
  if (b.tier > 0) for (const c of [KIND[b.kind].cost, ...UPGRADE.slice(2, b.tier + 1)]) for (const r of Object.keys(c) as Res[]) back[r] = has(back, r) + c[r]! / 2;
  for (const r of Object.keys(back) as Res[]) { const n = Math.floor(back[r]!); if (n) { add(b.stock, r, n); spend(s, r, -n); } }
  ruin(s, b);
  return '';
}
/** Steps back one tier: half of what the last one cost comes out. */
export function downgrade(s: State, b: Building): string {
  if (b.site && b.tier > 0) { for (const r of Object.keys(b.site.got) as Res[]) add(b.stock, r, b.site.got[r]!); b.site = null; return ''; }
  if (b.tier < 2 || KIND[b.kind].away) return 'No puede bajar más';
  for (const r of Object.keys(UPGRADE[b.tier]) as Res[]) { const n = Math.floor(UPGRADE[b.tier][r]! / 2); if (n) { add(b.stock, r, n); spend(s, r, -n); } }
  b.tier--; if (b.tier < 3) b.bio = 0; D(s).version++;
  return '';
}
/** Takes what a shop has for the common store. It is quick, and those who see it remember. */
export function requisition(s: State, b: Building): string {
  const k = KIND[b.kind];
  if (!k.business || !k.sells) return 'Solo se requisa a los negocios';
  const h = s.buildings.find((q) => q.kind === 'command')!, r = k.sells.find((q) => has(b.stock, q) >= 1);
  if (!r) return 'No le queda nada';
  const c = s.citizens.find((q) => q.job === 'haul' && !q.carry && !q.task);
  if (!c) return 'No hay nadie libre para llevarlo';
  c.task = { kind: 'haul', from: b.id, to: h.id, res: r, n: Math.min(10, Math.floor(has(b.stock, r))), got: false }; c.act = 'haul'; c.path = [];
  for (const q of s.citizens) if (q.work === b.id) remember(s, q, 'wage');
  note(s, b, 'Requisado');
  return '';
}
export { cannotUpgrade, upgrade, angry, TIERS, WALLS, batteryMax, hourOf, X, Y };

export const FLEET = { cart: { parts: 8, conductors: 2 }, barge: { parts: 14, scrap: 20 } } as const;
/** A new cart or barge, from what the common house has. */
export function fleet(s: State, what: 'cart' | 'barge'): string {
  const h = s.buildings.find((b) => b.kind === 'command')!, need = FLEET[what] as Bag, docks = s.buildings.filter((b) => b.kind === 'dock' && b.tier > 0);
  const lack = (Object.keys(need) as Res[]).find((r) => has(h.stock, r) < need[r]!);
  if (lack) return `Faltan ${RES_INFO[lack].name.toLowerCase()} en la casa común: ${Math.floor(has(h.stock, lack))} de ${need[lack]}`;
  if (what === 'barge' && docks.length < 2) return 'Hacen falta dos muelles';
  for (const r of Object.keys(need) as Res[]) use(s, h.stock, r, need[r]!);
  if (what === 'cart') s.carts.push({ id: s.id++, x: h.x + 1, y: h.y + h.h, path: [], face: 1, moving: false, carry: null, task: null, charge: 100, charging: false });
  else { const g = s.barges[0]; s.barges.push(newBarge(s.id++, g.x, g.y, g.stops.filter((t) => !townOf(s, t.dock)).map((t) => ({ dock: t.dock, take: [...t.take] })))); }
  return '';
}

// ---------------------------------------------------------------- Saving

const ARRAYS = ['elev', 'ground', 'tree', 'road', 'wall', 'gate', 'zone', 'life', 'rich', 'foul'] as const;
/** Runs of equal values: a map of 16,384 tiles fits in a few KB. */
const pack = (a: Uint8Array) => { const o: number[] = []; for (let i = 0; i < a.length;) { let k = i; while (k < a.length && a[k] === a[i]) k++; o.push(a[i], k - i); i = k; } return o; };
const unpack = (l: number[]) => { const a = new Uint8Array(N * N); let i = 0; for (let k = 0; k < l.length; k += 2) { a.fill(l[k], i, i + l[k + 1]); i += l[k + 1]; } return a; };
const sparse = (a: Float32Array) => { const o: number[] = []; a.forEach((v, i) => { if (v) o.push(i, v); }); return o; };
const dense = (l: number[]) => { const a = new Float32Array(N * N); for (let k = 0; k < l.length; k += 2) a[l[k]] = l[k + 1]; return a; };
export const save = (s: State): string => JSON.stringify(flat(s));
function flat(s: State): Record<string, unknown> {
  const o: Record<string, unknown> = { ...s, floats: [], rival: s.rival && flat(s.rival) };
  for (const k of ARRAYS) o[k] = pack(s[k]);
  o.wallHp = sparse(s.wallHp); o.flood = sparse(s.flood); o.traffic = sparse(s.traffic);
  return o;
}
export function load(text: string): State {
  const o = JSON.parse(text), was = 'rival' in o, s = wake(o);
  // Games saved before there was anyone upriver: they are founded now. One that has fallen stays as it is.
  if (!was) found(s); return s;
}
function wake(o: any): State {
  if (o?.v !== 1 || !Array.isArray(o.elev) || !Array.isArray(o.citizens)) throw new Error('Esto no es una partida de Dique');
  for (const k of ARRAYS) if (o[k]) o[k] = unpack(o[k]);
  o.wallHp = dense(o.wallHp); o.traffic = dense(o.traffic);
  // Games saved before ruins were remembered. It goes first: raising the villages below already asks for them.
  o.fallen ??= []; o.holes ??= [];
  // Games saved before there were laws. One written by hand since then may also be gone from the data.
  o.laws = (o.laws ?? []).filter((l: { id: string }) => LAWS.some((q) => q.id === l.id)); o.bill ??= null; if (o.bill && !LAWS.some((q) => q.id === o.bill.id)) o.bill = null; if (!CHARTERS.some((q) => q.id === o.charter)) o.charter = CHARTERS[0].id; o.settle ??= 0; o.trust ??= {}; o.chron ??= []; o.notes ??= []; o.archive ??= []; o.convoys ??= []; o.pact ??= null; o.pass ??= 1; o.rival = o.rival ? wake(o.rival) : null;
  // Games saved before the canal had four basins.
  o.canal ??= { level: [o.pond ?? 70, 60, 60, 60], gate: [o.sluice ?? 1, 1, 1, 1], flow: [32, 32, 32, 32], broken: [] }; o.surge ??= null; o.surges ??= 0; o.shut ??= null; delete o.pond; delete o.sluice; o.flood = dense(o.flood ?? []);
  // Games saved before groups existed.
  o.groups ??= []; o.quiet ??= {}; o.forced ??= -DAY * 9; o.spill ??= -9999; o.died ??= {}; for (const c of o.citizens) { c.group ??= 0; c.immune ??= 0; }
  // Barges that only went from one dock to another.
  o.barges = o.barges.map((g: Barge & { from?: number; to?: number }) => (g.stops ? g : { ...newBarge(g.id, g.x, g.y, [{ dock: g.from!, take: [...BASIC] }, { dock: g.to!, take: [] }]), cargo: g.cargo, on: g.on, at: +(Object.keys(g.cargo).length > 0) }));
  // Games saved before there was anyone across the sea.
  if (!o.towns) { o.towns = []; o.skiffs = []; o.side = o.seed % 3; o.news = o.tick + DAY * 2; isles(o); }
  // Games saved before the sea had dangers.
  o.raiders ??= []; o.prowl ??= o.tick + DAY * 3; o.front ??= 0; o.harbor ??= false; for (const g of o.barges) g.escort ??= 0;
  // Games saved before the land could come back, or before anyone had seen the platform.
  o.chapter ??= 0; o.tend ??= true; o.free ??= false; o.corp ??= null; if (!o.life) firstLife(o); if (!o.rich) { o.stain ??= {}; firstSoil(o); } if (!o.buildings.some((b: Building) => b.kind === 'platform')) rig(o);
  // Games saved before anyone knew what lived outside.
  if (!o.wild) { o.wild = { ...fresh(), n: Math.floor(o.tick / DAY / 3.2) }; o.omen = null; o.foes = []; o.wave = null; }
  // Games saved before the place itself remembered.
  o.tales ??= []; o.stain ??= {}; if (!o.scars) { o.scars = []; recall(o); }
  return o as State;
}

/** A new world that is already under way: everyone has a job and somewhere to go. */
export function begin(seed: number): State { const s = newWorld(seed); found(s); for (let i = 0; i < 60; i++) step(s); return s; }
