/**
 * How each of them behaves. The numbers and the words are in src/data/monsters.json; the fight itself, in threat.ts.
 * To add one: its entry there, what draws it in `attraction`, what it does on arrival in `reach` and its look in render/beasts.ts.
 */
import { lately, mark } from './chronicle.ts';
import { DAY, KIND, N, RES_INFO, type Bag, type Res } from './data.ts';
import { heap } from './agents.ts';
import { REACH } from './hydro.ts';
import { next } from './rng.ts';
import { CANAL, D, SEA, X, Y, add, afford, at, float, get, has, pay, say, use, type Building, type Foe, type State } from './state.ts';
import { hurtBuilding, launch, type Spot, type ThreatAdapter } from './threat.ts';
import { CURRENTS, lean, trust } from './rules.ts';
import { stain } from './scars.ts';
import { wary } from './cunning.ts';
import { RENTED, grows } from './valley.ts';
import { BEASTS, beast, bio, coming, den, jammed, mouldy, net, quiet, soft, surf, trail, type BeastId } from './wild.ts';

const EDIBLE: Res[] = ['rations', 'meals', 'biomass'], GRAB = 5, FILTERS = 2, BAIT = 6;
const food = (b: Building) => EDIBLE.reduce((n, r) => n + has(b.stock, r), 0);

/** How much of each kind comes, given what draws them. Each new one shows up on its own raid, so there is time to learn it. */
function weights(s: State, side: number): [BeastId, number, number][] {
  const n = s.wild.n, open = s.holes.length ? 14 : 0;
  const w: Record<BeastId, number> = { scav: 30 + open + trail(s) * 30, ram: 8 + bio(s) * 22, weaver: 4 + bio(s) * 34 + trail(s) * 24, siphon: net(s) * 38, tide: side === 2 && s.wild.met.includes('tide') ? 14 : 0 };
  return BEASTS.map((b) => [b.id, n >= b.from ? w[b.id] : 0, b.id === 'ram' || b.id === 'siphon' ? 2 : 1]);
}
function compose(size: number, s?: State, side = 0): string[] {
  if (!s) return Array(size).fill('scav');
  const l: string[] = [], w = weights(s, side), all = w.reduce((n, q) => n + q[1], 0); let left = size;
  const fresh = BEASTS.find((b) => b.id !== 'tide' && b.from === s.wild.n); if (fresh && size > 2) { l.push(fresh.id); left -= 2; }
  while (left > 0) { let r = next(s) * all, k = w[0]; for (const q of w) { if ((r -= q[1]) < 0) { k = q; break; } } l.push(k[0]); left -= k[2]; }
  return l;
}

/** The sluices, as something that can be walked up to and hit. */
const gates = new WeakMap<Uint8Array, Spot[]>();
export function sluices(s: State): Spot[] {
  let l = gates.get(s.ground);
  if (!l) { l = REACH.map((q, r) => { let a = 99, b = 0; for (let y = 40; y < 66; y++) if (s.ground[at(q.edge - 1, y)] === CANAL) { a = Math.min(a, y); b = Math.max(b, y); } return { id: -1 - r, x: q.edge - 1, y: a, w: 2, h: b - a + 1 }; }); gates.set(s.ground, l); }
  return l;
}
const leave = (f: Foe) => { f.away = true; f.latched = false; f.path = []; f.repath = 0; };

export const lore: ThreatAdapter = {
  id: 'verdant',
  profiles: Object.fromEntries(BEASTS.map((b) => [b.id, b.profile])),
  spawnVectors: (s, p) => (p === 'tide' ? sea(s) : [{ x: 62, y: 92 }, { x: 62, y: 22 }, { x: 82, y: 92 }]),
  attraction(s, b, p) {
    if (p === 'scav') { const n = food(b); return n >= 2 ? 5 + Math.min(n, 60) / 15 : 0; }
    if (p === 'ram') return b.kind === 'pump' || b.kind === 'mill' ? 6 : b.kind === 'tower' ? 3 : 1;
    if (p === 'weaver') return soft(b) && !b.spore ? (b.kind === 'solar' ? 7 : 6) + (b.tier === 4 ? 2 : 0) - s.foes.filter((f) => f.profile === 'weaver' && f.goal === b.id).length : 0;
    if (p === 'siphon') return b.kind === 'battery' ? 9 : b.kind === 'generator' ? 7 : b.kind === 'solar' || b.kind === 'turbine' ? 5 : KIND[b.kind].power / 2;
    if (p === 'tide') return b.kind === 'dock' ? 9 : b.kind === 'pump' || b.kind === 'mill' ? 7 : 0;
    return KIND[b.kind].signal * (0.5 + b.eff) + (b.tier >= 3 ? b.bio / 60 : 0);
  },
  compose,
  aim(s, f) {
    // Half of them stay in the port; the others go for whatever drinks from the canal.
    if (f.profile === 'tide' && !f.away && f.id % 2) { const l = s.buildings.filter((b) => (b.kind === 'pump' || b.kind === 'mill') && b.tier > 0).sort((a, b) => Math.hypot(a.x - f.x, a.y - f.y) - Math.hypot(b.x - f.x, b.y - f.y)); if (l[0]) return l[0]; }
    if (f.away || (f.profile === 'siphon' && quiet(s))) { f.away = true; f.latched = false; return { id: 0, x: X(f.home), y: Y(f.home), w: 1, h: 1 }; }
    if (f.profile !== 'ram') return undefined;
    // The dam is out of the wall and too big for them. The nearest of the others that still works.
    return sluices(s).filter((q, r) => r > 0 && !jammed(s, r)).sort((a, b) => Math.hypot(a.x - f.x, a.y - f.y) - Math.hypot(b.x - f.x, b.y - f.y))[0];
  },
  reach(s, f, id) {
    if (id < 0) { jam(s, f, -1 - id); return true; }
    const b = get(s, id); if (!b) return true;
    if (f.profile === 'scav') return steal(s, f, b);
    if (f.profile === 'weaver') { infect(s, b); f.gone = true; return true; }
    if (f.profile === 'siphon') { f.latched = true; drain(s, f, b); return true; }
    if (f.profile === 'tide' && b.kind === 'dock') harm(s, 'tide', 1);
    return false;
  },
  force: (s, f, d) => (f.profile === 'ram' && s.wild.ready.ram ? d / 2 : d),
  onArrival(s, list) {
    if (!list.every((p) => p === 'tide')) s.wild.n++;
    for (const b of BEASTS) if (list.includes(b.id) && !s.wild.met.includes(b.id)) { s.wild.met.push(b.id); mark(s, `beast:${b.id}`, `Primera vez: ${b.many.toLowerCase()}`, 'bad'); }
  },
  onDeath(s, f) {
    const b = beast(f.profile); if (!b) return; const bag: Bag = { ...b.loot }; for (const r of Object.keys(f.bag ?? {}) as Res[]) bag[r] = has(bag, r) + f.bag![r]!;
    const near = s.wild.loot.find((q) => Math.hypot(q.x - f.x, q.y - f.y) < 9); if (near) for (const r of Object.keys(bag) as Res[]) add(near.bag, r, bag[r]!); else s.wild.loot.push({ x: Math.round(f.x), y: Math.round(f.y), bag });
    if (f.profile === 'ram') slag(s, at(Math.round(f.x), Math.round(f.y)));
  },
  onEnd(s) {
    // Nobody goes out for what they dropped until it is over.
    for (const q of s.wild.loot) { for (const r of Object.keys(q.bag) as Res[]) { add(s.made, r, q.bag[r]!); add(s.flowIn, r, q.bag[r]!); } heap(s, q.x, q.y, q.bag); }
    const n = s.wild.loot.reduce((m, q) => m + (q.bag.cores ?? 0), 0); if (n) say(s, n === 1 ? 'Queda un núcleo de sifón entre los restos' : `Quedan ${n} núcleos de sifón entre los restos`, 'good', s.wild.loot[0].x, s.wild.loot[0].y);
    s.wild.loot = []; s.wild.ready = {}; s.wild.harm = {};
  },
  tick,
};
den.is ??= lore;

/** Water by the port, as far out as it takes. */
function sea(s: State): { x: number; y: number }[] {
  const l = [{ x: 96, y: 58 }, { x: 96, y: 66 }, { x: 96, y: 72 }].filter((q) => s.ground[at(q.x, q.y)] === SEA); return l.length ? l : [{ x: 97, y: 64 }];
}

// ---------------------------------------------------------------- What each one does

/** Whoever is hurt by it blames you, up to a point for each raid. */
function harm(s: State, id: BeastId, n: number) {
  const b = beast(id)!, k = Math.min(n, 14 - (s.wild.harm[id] ?? 0)); if (k <= 0) return;
  s.wild.harm[id] = (s.wild.harm[id] ?? 0) + k; lean(s, b.faction, -k);
}

function steal(s: State, f: Foe, b: Building): boolean {
  const bag: Bag = {}; let n = GRAB;
  for (const r of EDIBLE) if (n > 0.01 && has(b.stock, r) > 0) { const k = use(s, b.stock, r, n); if (k) { bag[r] = k; n -= k; } }
  if (n > GRAB - 0.5) return false;
  f.bag = bag; const got = GRAB - n; if (s.wave) s.wave.took = (s.wave.took ?? 0) + got;
  float(s, b.x + b.w / 2, b.y, `−${Math.round(got)} de comida`, 'bad'); harm(s, 'scav', 2); leave(f); return true;
}
function jam(s: State, f: Foe, r: number) {
  if (jammed(s, r)) { f.repath = 0; return; }
  s.wild.jam[r] = s.tick + DAY * (s.wild.ready.ram ? 0.25 : 0.75); s.canal.gate[r] = 2; f.repath = 0;
  mark(s, 'jam', `${REACH[r].gate} atrancada`, 'bad', s.wave?.ev ?? 0, Math.round(f.x), Math.round(f.y)); say(s, `Un ariete atranca la ${REACH[r].gate.toLowerCase()}: se queda abierta`, 'bad', REACH[r].edge, 52); harm(s, 'ram', 7);
}
export function infect(s: State, b: Building) {
  if (b.spore) return;
  if (b.filter) { b.filter--; float(s, b.x + b.w / 2, b.y, 'El biofiltro aguanta', 'good'); return; }
  b.spore = s.tick; D(s).version++; float(s, b.x + b.w / 2, b.y, 'Esporas', 'bad'); harm(s, 'weaver', 3);
  if (!lately(s, ['spore'], 0.5)) { mark(s, 'spore', `Las esporas apagan ${b.kind === 'solar' ? 'unas placas' : b.kind === 'greenhouse' ? 'un invernadero' : 'un edificio'}`, 'bad', s.wave?.ev ?? 0, b.x, b.y); say(s, `Esporas en: ${KIND[b.kind].name.toLowerCase()}`, 'bad', b.x, b.y); }
}
function drain(s: State, f: Foe, b: Building) {
  const k = Math.min(s.battery, 300); s.battery -= k; harm(s, 'siphon', 0.6); float(s, f.x, f.y, k ? 'Bebe luz' : 'Busca luz', 'bad');
  if (!k) hurtBuilding(s, b, 6);
  if (!lately(s, ['drain'], 1)) { mark(s, 'drain', 'Un sifón deja un barrio a oscuras', 'bad', s.wave?.ev ?? 0, b.x, b.y); say(s, 'Un sifón se agarra a la red: a oscuras todo lo de alrededor', 'bad', b.x, b.y); }
}
function slag(s: State, i: number) {
  s.wild.slag.push({ i, until: s.tick + DAY / 2 });
  for (let v = -1; v <= 1; v++) for (let u = -1; u <= 1; u++) { const j = i + v * N + u; if (grows(s, j)) { s.life[j] = s.life[j] >= RENTED ? RENTED : 0; D(s).dirty.add(j); } }
}

function tick(s: State) {
  const w = s.wild, t = s.tick;
  // A storm brings its own, on top of whatever else is going on.
  if (s.storm > 0 && !w.sea) { w.sea = true; if (s.autoWaves && w.n >= beast('tide')!.from) launch(s, 0, 3, Array(surf(s)).fill('tide')); } else if (s.storm <= 0) w.sea = false;
  if (t % 10) return;
  // The sea takes its own back: they do not stay for a siege.
  for (const f of s.foes) if (f.profile === 'tide' && !f.away && t - f.born > DAY * 0.4) leave(f);
  for (let r = 1; r < 4; r++) if (w.jam[r]) { if (jammed(s, r)) s.canal.gate[r] = 2; else { w.jam[r] = 0; s.canal.gate[r] = 1; say(s, `${REACH[r].gate}: arreglada`, 'good', REACH[r].edge, 52); } }
  // What it leaves when it dries never quite goes away.
  for (const q of w.slag) if (q.until <= t) for (const d of [0, 1, -1, N, -N]) stain(s, q.i + d, 1);
  if (w.slag.length) w.slag = w.slag.filter((q) => q.until > t);
  if (w.ready.scav && s.foes.length) { let n = 0; for (const f of s.foes) if (f.profile === 'scav' && !f.away && n < BAIT) { leave(f); n++; } if (n) { w.ready.scav = 0; s.wave && (s.wave.fed = n); say(s, n === 1 ? 'Un carroñero se queda con el cebo' : `${n} carroñeros se quedan con el cebo`, 'good', s.foes[0].x, s.foes[0].y); } }
  if (w.ready.tide && t % 20 === 0) for (const b of s.buildings) if (b.kind === 'dock' && b.tier > 0) { const f = s.foes.find((q) => q.profile === 'tide' && Math.hypot(q.x - b.x, q.y - b.y) < 8); if (f) { f.hp -= 16; dockers.push({ x: b.x, y: b.y, u: f.x, v: f.y, t }); if (dockers.length > 12) dockers.shift(); } }
  // Nothing left to hide from.
  if (w.ready.siphon && !s.foes.some((f) => f.profile === 'siphon') && !s.omen?.list.includes('siphon')) w.ready.siphon = 0;
  if (t % 60 === 0) for (const b of mouldy(s)) {
    // What dries on its own is left a little stronger, so they do not pass it back and forth forever.
    if (t - b.spore! > DAY * 3) { b.spore = 0; b.filter = 1; D(s).version++; continue; }
    if (Math.floor((t - b.spore!) / 60) === DAY / 120) { const q = s.buildings.filter((z) => z !== b && soft(z) && !z.spore && Math.abs(z.x - b.x) + Math.abs(z.y - b.y) < 7)[0]; if (q) infect(s, q); }
  }
}
/** Shots from the docks. Only for drawing. */
export const dockers: { x: number; y: number; u: number; v: number; t: number }[] = [];

// ---------------------------------------------------------------- What can be done about it

/** Whether this one is on its way or already here. */
export const near = (s: State, id: string) => s.foes.some((f) => f.profile === id && !f.away) || coming(s).some((c) => c.list.includes(id));
const bare = (s: State) => s.buildings.filter((b) => soft(b) && !b.filter);
export const costOf = (s: State, id: BeastId): Bag => (id === 'weaver' ? { parts: Math.ceil(bare(s).length / 2), biomass: bare(s).length } : beast(id)!.counter.cost);
export const isReady = (s: State, id: BeastId) => (id === 'weaver' ? !bare(s).length : !!s.wild.ready[id]);
/** Why it cannot be done, or nothing. */
export function cannotReady(s: State, id: BeastId): string {
  if (isReady(s, id)) return 'Ya está hecho';
  if (!near(s, id)) return 'No viene ninguno';
  if (id === 'scav' && wary(s)) return 'Ya no pican: lo han visto dos veces seguidas';
  if (id === 'tide' && trust(s, 'dock') < 30) return 'Los del Muelle no se fían de ti';
  return afford(s, costOf(s, id));
}
export function ready(s: State, id: BeastId): string {
  const why = cannotReady(s, id); if (why) return why;
  const b = beast(id)!; pay(s, costOf(s, id));
  if (id === 'weaver') for (const q of bare(s)) q.filter = FILTERS; else s.wild.ready[id] = 1;
  for (const k of Object.keys(b.counter.likes)) lean(s, k, b.counter.likes[k]);
  if (id === 'siphon') for (const f of s.foes) if (f.profile === 'siphon') f.repath = 0;
  return '';
}
/** Cut it all back now, and lose what was growing, or wait three days for it to dry on its own. */
export function prune(s: State, id: number) {
  const l = mouldy(s).filter((b) => !id || b.id === id); if (!l.length) return;
  for (const b of l) { b.spore = 0; b.cycle = 0; if (b.kind === 'greenhouse') use(s, b.stock, 'biomass', has(b.stock, 'biomass')); if (b.kind === 'solar') b.cond = Math.max(5, b.cond - 18); if (b.tier >= 3) b.bio = 0; }
  D(s).version++; lean(s, 'green', -3); mark(s, 'prune', l.length === 1 ? `Podan ${KIND[l[0].kind].name.toLowerCase()}` : `Podan ${l.length} edificios`, 'info', lately(s, ['spore'], 3), l[0].x, l[0].y);
}

/** What is wrong with the data, in plain words. */
export const faultsOf = (): string[] => BEASTS.flatMap((b) => [
  ...(['name', 'many', 'short', 'one', 'sign', 'text', 'stop'] as const).filter((k) => !b[k]).map((k) => `${b.id}: falta «${k}»`),
  ...[b.faction, ...Object.keys(b.counter.likes)].filter((k) => !CURRENTS.some((c) => c.id === k)).map((k) => `${b.id}: no existe la corriente «${k}»`),
  ...[...Object.keys(b.loot), ...Object.keys(b.counter.cost)].filter((r) => !(r in RES_INFO)).map((r) => `${b.id}: no existe «${r}»`),
  ...(b.profile.hp > 0 && b.profile.speed > 0 && b.profile.speed < 0.5 ? [] : [`${b.id}: cifras raras`]),
]);
