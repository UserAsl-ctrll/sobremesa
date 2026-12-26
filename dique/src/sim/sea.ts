/**
 * The open sea: storms seen coming and people who live off what others carry. Hugging the coast nothing happens; between
 * the coast and the islands it does. There are two answers: everyone back to port, or guards on board, who are then missed on the wall.
 */
import { near, out, walk } from './agents.ts';
import { DAY, KIND, type Bag, type Res } from './data.ts';
import { bound } from './boats.ts';
import { route } from './path.ts';
import { int, next } from './rng.ts';
import { remember } from './society.ts';
import { SEA, at, float, get, has, inside, make, say, use, type Barge, type Building, type Citizen, type Raider, type State, type Town } from './state.ts';
import { shots } from './threat.ts';
import { flee, serves, trade } from './towns.ts';
import { friend, goods, nameOf, townOf } from './trade.ts';

/** Most guards a barge takes, how long they are seen before they set out, how long they rob and how long they look for a barge. */
export const ESCORT = 3, LOOK = DAY * 0.3, ROB = DAY * 0.5, HUNT = DAY * 1.7;
/** How far a guard on board can shoot, and how long a barge waits for its guards. */
const RANGE = 7, MUSTER = 500;
/** What each raider can take, how hard one hits, how hard a guard does, how often both shoot and when raiders give up. */
const GRIT = 45, BITE = 4, SHOT = 9, PACE = 20, YIELD = 0.35;
/** What a guard would be left with, from 0 to 100, if this many went. Below zero, they lose. */
export const odds = (r: Raider, n: number) => (n ? 100 - ((((r.hp - r.maxHp * YIELD) / (SHOT * n)) * r.crew * BITE) / n) : -100);

const sea = (s: State, x: number, y: number) => !inside(x, y) || s.ground[at(x, y)] === SEA;
/** Away from any coast. */
export const offshore = (s: State, m: { x: number; y: number }) => { const x = Math.round(m.x), y = Math.round(m.y); return sea(s, x, y) && sea(s, x - 4, y) && sea(s, x, y - 3) && sea(s, x, y + 3); };
/** Whether a barge is out on the open sea, going to a village or coming back. Between docks of ours it hugs the coast. */
export const exposed = (s: State, g: Barge) => g.phase === 'sail' && (!!g.out || !!townOf(s, g.stops[g.at]?.dock)) && offshore(s, g);
export const aboard = (s: State, g: Barge) => s.citizens.filter((c) => c.aboard === g.id);
export const goesOut = (s: State, g: Barge) => g.on && g.stops.some((t) => townOf(s, t.dock));
/** Who they are after, by name. */
export const preyName = (s: State, r: Raider) => { const k = s.barges.findIndex((g) => g.id === r.prey), t = townOf(s, r.prey); return t ? nameOf(t) : k >= 0 ? `la barcaza ${k + 1}` : 'lo que encuentren'; };
/** How long until they reach it, in ticks. */
export const comes = (s: State, r: Raider) => { const q = s.barges.find((g) => g.id === r.prey) ?? get(s, r.prey); return Math.max(0, r.until - s.tick) + (q ? (Math.abs(q.x - r.x) + Math.abs(q.y - r.y)) / 0.17 : 0); };

export function atSea(s: State) {
  if (s.storm > 0 && s.tick % 30 === 0) for (const g of s.barges) if (exposed(s, g)) spill(s, g);
  for (const r of [...s.raiders]) prowl(s, r);
  if (s.tick % 10 === 0) crews(s);
  if (s.tick >= s.prowl && s.autoWaves && !s.raiders.length && !s.foes.length && !s.storm && !s.front) raid(s);
  if (s.harbor && !s.raiders.length && !s.storm && !s.front) { s.harbor = false; if (s.barges.some((g) => goesOut(s, g))) say(s, 'El mar está en calma: las barcazas vuelven a las aldeas', 'good'); }
}
/** The waves take what is on deck, a little at a time. */
function spill(s: State, g: Barge) {
  const r = goods(g.cargo).sort((a, b) => has(g.cargo, b) - has(g.cargo, a))[0]; if (!r) return;
  use(s, g.cargo, r, 3); if (s.tick % 90 === 0) float(s, g.x, g.y, 'Carga al agua', 'bad');
}

// ---------------------------------------------------------------- Raiders

/** They come where there is something to take: to whoever trades, or to those you trade with. */
export function raid(s: State, force = false): Raider | null {
  s.prowl = s.tick + DAY * (3.4 + next(s) * 2);
  const out = s.barges.filter((g) => goesOut(s, g)), known = s.towns.filter((t) => friend(t) || out.some((g) => serves(g, t))), towns = known.length || !force ? known : s.towns, t = towns[int(s, Math.max(1, towns.length))];
  if (!t) return null;
  const g = out[int(s, Math.max(1, out.length))], prey = g && next(s) < 0.6 ? g.id : t.id, x = 126, goal = get(s, t.id)!; let y = goal.y;
  for (let k = 0; k < 40; k++) { y = 20 + int(s, 90); if (sea(s, x, y) && Math.abs(y - goal.y) > 14) break; }
  const crew = Math.min(6, 2 + Math.max(0, Math.floor((s.tick / DAY - 5) / 5))), early = s.towns.some((z) => z.kind === 'lighthouse' && friend(z));
  const r: Raider = { id: s.id++, x, y, path: [], face: -1, moving: false, crew, hp: crew * GRIT, maxHp: crew * GRIT, prey, phase: 'look', until: s.tick + LOOK * (early ? 2 : 1), hold: {}, told: false, sent: 0, town: 0, from: y, hit: 0 };
  s.raiders.push(r); say(s, `${early ? 'Farallón avisa: saqueadores' : 'Saqueadores en el horizonte'}. Van a por ${preyName(s, r)}`, 'bad', x, y); return r;
}
/** What a pack can carry off. */
const room = (r: Raider) => r.crew * 10;
const load = (b: Bag) => Object.values(b).reduce((n, v) => n + v, 0);

function prowl(s: State, r: Raider) {
  r.moving = false; if (r.hit > 0) r.hit--;
  if (r.phase !== 'away') {
    if (fight(s, r)) return;
    if (s.storm > 0) return leave(s, r, 'El temporal echa a los saqueadores', 'info');
  }
  if (r.phase === 'look') { if (s.tick >= r.until) { r.phase = 'come'; r.until = s.tick + HUNT; } return; }
  if (r.phase === 'away') { if (!head(s, r, { x: 126, y: r.from }, 1.2)) s.raiders.splice(s.raiders.indexOf(r), 1); return; }
  const g = s.barges.find((q) => q.id === r.prey), t = townOf(s, r.prey);
  if (g) {
    // Nobody to be found: they settle for a village.
    if (s.tick >= r.until) { const l = s.towns.filter((z) => serves(g, z) || friend(z)), z = l[int(s, Math.max(1, l.length))]; if (!z) return leave(s, r, 'Los saqueadores se van sin nada', 'good'); r.prey = z.id; r.path = []; r.told = false; r.until = s.tick + ROB; say(s, `No encuentran la barcaza y van a por ${nameOf(z)}`, 'bad', Math.round(r.x), Math.round(r.y)); return; }
    if (Math.hypot(g.x - r.x, g.y - r.y) < 2 && exposed(s, g)) return board(s, r, g);
    if (exposed(s, g)) { if (s.tick % 20 === 0) r.path = []; head(s, r, g, 1.25); } else { const q = get(s, g.stops.find((z) => townOf(s, z.dock))?.dock ?? 0); if (q && Math.hypot(q.x - r.x, q.y - r.y) > 9) head(s, r, q, 0.8); }
    return;
  }
  const b = t && get(s, t.id); if (!t || !b) return leave(s, r, 'Los saqueadores se van sin nada', 'good');
  if (!near(r, b, 3)) { r.until = s.tick + ROB; head(s, r, b, 1); return; }
  sack(s, r, t, b);
}
/** Towards something, by water. False when there is nowhere left to go. */
function head(s: State, r: Raider, b: { x: number; y: number; w?: number; h?: number }, pace: number): boolean {
  if (!r.path.length) { r.path = route(s, r.x, r.y, Math.round(b.x), Math.round(b.y), b.w ?? 1, b.h ?? 1, 'boat') ?? []; if (!r.path.length) return false; }
  walk(s, r, 'boat', pace); return true;
}
/** Alongside a barge. With nobody to defend it they help themselves and it cannot move. */
function board(s: State, r: Raider, g: Barge) {
  if (aboard(s, g).length) return;
  if (!load(r.hold)) { float(s, g.x, g.y, 'Abordaje', 'bad'); if (!load(g.cargo)) return leave(s, r, 'Abordan la barcaza y no llevaba nada', 'info'); }
  g.stuck = 'raid'; if (s.tick % 6) return;
  const l = goods(g.cargo).sort((p, q) => has(g.cargo, q) - has(g.cargo, p))[0];
  if (l) r.hold[l] = has(r.hold, l) + use(s, g.cargo, l, 3);
  if (!l || load(r.hold) >= room(r)) { g.stuck = ''; for (const c of s.citizens) if (c.id % 4 === 0) remember(s, c, 'robbed'); leave(s, r, `Los saqueadores se llevan ${Math.round(load(r.hold))} de carga`, 'bad'); }
}
/** On a village: its stores first and then its people, until somebody comes or there is nothing left to do. */
function sack(s: State, r: Raider, t: Town, b: Building) {
  if (s.tick % 40 === 0) { const l = goods(t.stock).sort((p, q) => has(t.stock, q) - has(t.stock, p))[0]; if (l && load(r.hold) < room(r)) { const n = Math.min(3, has(t.stock, l)); t.stock[l]! -= n; r.hold[l] = has(r.hold, l) + n; } if (s.tick % 80 === 0) float(s, b.x, b.y, 'Saqueo', 'bad'); }
  if (s.tick < r.until) return;
  const mine = s.barges.some((g) => serves(g, t)) || friend(t); t.folk = Math.max(5, t.folk - 2); if (mine) t.trust = Math.max(0, t.trust - 12);
  leave(s, r, mine ? `Han saqueado ${nameOf(t)}. Nadie fue a ayudar` : `Han saqueado ${nameOf(t)}`, 'bad'); flee(s, t, 'de los saqueadores', 2 + int(s, 2), false);
}
/** Guards on board shoot at whoever comes near, and get shot at. */
function fight(s: State, r: Raider): boolean {
  for (const g of s.barges) {
    if (Math.hypot(g.x - r.x, g.y - r.y) > RANGE) continue;
    const l = aboard(s, g); if (!l.length) continue;
    if (s.tick % PACE === 0) { r.hp -= SHOT * l.length; bang(s, g, r); }
    if (!r.hit) { r.hit = PACE; l[int(s, l.length)].health -= r.crew * BITE; bang(s, r, g); }
    if (r.hp < r.maxHp * YIELD) { beaten(s, r, g); return true; }
  }
  return false;
}
/** They have had enough. What they had taken goes back to whoever it belonged to. */
function beaten(s: State, r: Raider, g: Barge) {
  const t = townOf(s, r.prey);
  for (const q of goods(r.hold)) if (t) t.stock[q] = has(t.stock, q) + r.hold[q]!; else make(s, g.cargo, q, r.hold[q]!);
  r.hold = {}; for (const c of s.citizens) if (c.aboard || c.id % 4 === 0) remember(s, c, 'escort');
  // Word gets around: they take longer to come back, and whoever that barge trades with breathes easier.
  s.prowl = Math.max(s.prowl, s.tick + DAY * 6); for (const q of s.towns) if (q !== t && serves(g, q)) q.trust = Math.min(100, q.trust + 10);
  leave(s, r, 'La escolta pone en fuga a los saqueadores', 'good'); if (t) { t.trust = Math.min(100, t.trust + 22); say(s, `${nameOf(t)} no olvidará quién vino`, 'good', get(s, t.id)!.x, get(s, t.id)!.y); }
}
function leave(s: State, r: Raider, text: string, tone: 'good' | 'bad' | 'info') {
  r.phase = 'away'; r.path = []; for (const g of s.barges) if (g.stuck === 'raid') g.stuck = '';
  // A barge that only went to help goes back to its own round.
  const g = s.barges.find((q) => q.id === r.sent), t = townOf(s, r.town); if (g && t && serves(g, t)) { if (t.ask?.yes) t.ask.sent = g.id; else trade(s, g, t); } if (g) g.escort = 0;
  say(s, text, tone, Math.round(r.x), Math.round(r.y));
}
type Spot = { x: number; y: number };
const bang = (s: State, a: Spot, b: Spot) => { shots.push({ x: a.x, y: a.y, u: b.x, v: b.y, t: s.tick, low: true }); if (shots.length > 40) shots.shift(); };

// ---------------------------------------------------------------- Guards on board

/** The dock of ours where a barge calls next. */
export function callsAt(s: State, g: Barge): Building | undefined { for (let k = 0; k < g.stops.length; k++) { const b = get(s, g.stops[(g.at + k) % g.stops.length].dock); if (b && !KIND[b.kind].away) return b; } return undefined; }
export const moored = (s: State, g: Barge) => { const b = get(s, g.stops[g.at]?.dock); return g.phase === 'dock' && b && !KIND[b.kind].away ? b : undefined; };
const boarding = (s: State, g: Barge) => s.citizens.filter((c) => c.act === 'board' && c.target === g.id && !c.aboard);
/** Whether a barge should wait for guards who are on their way. */
export function waits(s: State, g: Barge): boolean { const n = aboard(s, g).length, t = g.muster ?? 0; return g.escort > 0 && n < g.escort && (t < MUSTER ? boarding(s, g).length > 0 || (called(s, g) && (!n || t < 60)) : called(s, g) && !n); }
/** Whether it is on its way to a fight. */
export const called = (s: State, g: Barge) => s.raiders.some((r) => r.sent === g.id && r.phase !== 'away');
const fit = (c: Citizen) => c.job === 'guard' && c.guest === undefined && c.sick <= 0 && c.health > 45 && c.thirst < 60 && c.hunger < 65 && c.fatigue < 80;
const spent = (c: Citizen) => c.job !== 'guard' || c.sick > 0 || c.health < 40 || c.thirst > 85 || c.hunger > 88 || c.fatigue > 92;
/** The only thing that stops someone already on the way to a fight. */
const hurt = (c: Citizen) => c.job !== 'guard' || c.sick > 0 || c.health < 40;
/** Who answers when called to a fight: hungry or tired will do, wounded will not. They eat on board. */
const willing = (c: Citizen) => !spent(c) && c.health > 45;
/** How many would go right now, which may be fewer than there are on guard. */
export const crewFor = (s: State) => Math.min(ESCORT, s.citizens.filter(willing).length);
function crews(s: State) {
  for (const g of s.barges) {
    const on = aboard(s, g), b = moored(s, g); g.muster = b ? (g.muster ?? 0) + 10 : 0;
    if (b && !on.length && g.muster > MUSTER && g.escort) { g.escort = 0; for (const r of s.raiders) if (r.sent === g.id) { r.sent = 0; r.told = false; } say(s, 'Nadie de la guardia está para embarcar', 'bad', b.x, b.y); }
    for (const c of on) {
      feed(s, g, c, b);
      // Ashore when tired, hurt or no longer needed.
      if (b && (on.length > g.escort || (called(s, g) ? hurt(c) : spent(c)))) { land(s, c, b); on.splice(on.indexOf(c), 1); }
    }
    const d = callsAt(s, g); let n = g.escort - on.length - boarding(s, g).length; if (!d) continue;
    for (const c of s.citizens.filter((q) => (called(s, g) ? willing(q) : fit(q)) && !q.aboard && q.act !== 'board' && (!q.carry || called(s, g))).sort((p, q) => Math.hypot(p.x - d.x, p.y - d.y) - Math.hypot(q.x - d.x, q.y - d.y))) { if (n <= 0) break; const p = route(s, c.x, c.y, d.x, d.y, d.w, d.h, 'person'); if (!p) continue; c.act = 'board'; c.target = g.id; c.path = p; c.task = null; n--; }
  }
}
/** They eat and drink from the hold or from the dock where they are tied up. In a village they are asked to the table. */
function feed(s: State, g: Barge, c: Citizen, b?: Building) {
  const away = g.phase === 'dock' && !!townOf(s, g.stops[g.at]?.dock);
  for (const [need, r] of [['thirst', 'water'], ['hunger', 'meals']] as ['thirst' | 'hunger', Res][]) if (c[need] > 50) { if (away) c[need] = 15; else for (const q of [b?.stock, g.cargo]) if (q && has(q, r) >= 1) { use(s, q, r, 1); c[need] = Math.max(0, c[need] - 60); break; } }
}
function land(s: State, c: Citizen, b: Building) {
  delete c.aboard; c.act = 'idle'; c.target = 0; const p = s.buildings.find((q) => q.kind === 'command'); c.x = b.x; c.y = b.y; out(s, c, 'person'); c.path = p ? route(s, c.x, c.y, p.x, p.y, p.w, p.h, 'person') ?? [] : [];
}
/** What someone on board, or on the way to it, does each tick. True if that is all they do. */
export function sails(s: State, c: Citizen): boolean {
  if (c.aboard) { const g = s.barges.find((q) => q.id === c.aboard); if (!g) { delete c.aboard; return false; } c.x = g.x; c.y = g.y; c.path = []; c.moving = false; c.act = 'board'; c.target = g.id; return true; }
  if (c.act !== 'board' || c.path.length) return false;
  const g = s.barges.find((q) => q.id === c.target), b = g && callsAt(s, g);
  if (!g || !b || (called(s, g) ? hurt(c) : spent(c)) || g.escort < 1 || !near(c, b)) { c.act = 'idle'; c.target = 0; return true; }
  if (moored(s, g) === b && aboard(s, g).length < g.escort) {
    c.aboard = g.id; c.x = g.x; c.y = g.y;
    // Whatever they had in their hands goes in the hold.
    if (c.carry) { g.cargo[c.carry.res] = has(g.cargo, c.carry.res) + c.carry.n; c.carry = null; }
  }
  c.moving = false; return true;
}

// ---------------------------------------------------------------- Orders

/** When whoever goes would be back on the wall, more or less, and whether the next attack by land comes first. */
export const late = (s: State, r: Raider) => s.foes.length > 0 || (s.autoWaves && s.nextWave < s.tick + comes(s, r) + DAY * 0.4);
/** Every barge out there makes for its next dock at home, and none goes out until the sea is quiet. */
export function harbor(s: State) { s.harbor = true; for (const r of s.raiders) r.told = true; }
export function goOut(s: State) { s.harbor = false; }
export const pass = (r: Raider) => { r.told = true; };
/** The barge that would go, and why it cannot. */
export function escortFor(s: State, r: Raider): Barge | undefined { const t = townOf(s, r.prey); return s.barges.find((g) => g.id === r.prey) ?? s.barges.find((g) => t && serves(g, t)) ?? [...s.barges].filter((g) => g.on && g.stops.length < 6).sort((a, b) => a.stops.length - b.stops.length)[0]; }
export function defend(s: State, r: Raider): string {
  const g = escortFor(s, r), t = townOf(s, r.prey); if (!g) return 'No tienes ninguna barcaza';
  if (!crewFor(s)) return s.crew.guard ? 'La guardia está herida o agotada' : 'No hay nadie de guardia: repártelo en Gente';
  if (t && !serves(g, t)) { const no = trade(s, g, t, true); if (no) return no; r.town = t.id; }
  // Back to the dock before the village, where the guards get on.
  const k = g.stops.findIndex((q) => (t ? q.dock === t.id : townOf(s, q.dock))), l = g.stops.length; for (let j = 1; k >= 0 && j < l; j++) { const q = (k - j + l) % l; if (!townOf(s, g.stops[q].dock)) { if (g.at !== q || g.phase !== 'dock') bound(g, q); break; } }
  r.sent = g.id; r.told = true; s.harbor = false; g.escort = crewFor(s); return '';
}
