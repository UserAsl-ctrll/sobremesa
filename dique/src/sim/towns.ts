/**
 * The villages across the sea. They swap what they have for what they lack, ask for help against the clock, and
 * remember who came. What they swap travels in your barges; people who flee and gifts come in their own boats.
 */
import { fall as ill } from './fever.ts';
import { DAY, KIND, RES_INFO, TOWNS, type Res } from './data.ts';
import { near, walk } from './agents.ts';
import { berth, docks } from './boats.ts';
import { feeds, foodDays, port } from './economy.ts';
import { cost, route } from './path.ts';
import { int, next } from './rng.ts';
import { remember } from './society.ts';
import { X, Y, float, get, has, make, say, at, inside, type Barge, type Building, type Skiff, type State, type Town } from './state.ts';
import { ROOM, friend, gives, goods, most, nameOf, plea, townOf, wants } from './trade.ts';
import { hours } from './time.ts';
import { person } from './world.ts';

/** How many live in each, the few who never leave, how often it is all worked out and what help in time is worth. */
const FOLK = 14, LEAST = 5, STEP = 60, HELP = 24;
// ---------------------------------------------------------------- Their days

export function towns(s: State) {
  for (const g of [...s.skiffs]) sail(s, g);
  if (s.tick % STEP) return;
  const k = STEP / DAY;
  for (const t of s.towns) {
    const q = TOWNS[t.kind], m = (t.folk / FOLK) * k;
    for (const r of gives(t)) t.stock[r] = Math.min(q.gives[r]! * ROOM, has(t.stock, r) + q.gives[r]! * m);
    for (const r of wants(t)) t.want[r] = Math.min(most(t, r), has(t.want, r) + q.wants[r]! * m);
    // Nobody stays a friend, or an enemy, without seeing each other.
    t.trust += Math.sign(40 - t.trust) * Math.min(Math.abs(40 - t.trust), 0.8 * k); t.folk = Math.min(FOLK + 4, t.folk + 0.25 * k);
    if (t.ask && t.ask.got >= plea(t)!.n) helped(s, t);
    if (t.ask && s.tick >= t.ask.until) fall(s, t, t.ask.yes ? 25 : 10);
    if (q.aid && friend(t) && s.tick - t.helped > DAY * 4 && dire(s, t)) { t.helped = s.tick; if (send(s, t, { bag: { ...q.aid } })) say(s, `${nameOf(t)} manda una barca con ayuda`, 'good', ...spot(s, t)); }
  }
  if (s.tick >= s.news && !s.guide && s.towns.length && docks(s).length && !s.foes.length) stir(s);
}
const spot = (s: State, t: Town): [number, number] => { const b = get(s, t.id)!; return [b.x, b.y]; };
/** What moves a friend to send something. */
const dire = (s: State, t: Town) => (t.kind === 'fishery' ? foodDays(s) < 0.6 : !s.wave && s.tick - s.alarm < DAY && s.buildings.some((b) => !KIND[b.kind].away && b.hp < b.maxHp * 0.6));

/** Something happens at one of them: mostly a plea, now and then people who have already left. */
function stir(s: State) {
  s.news = s.tick + DAY * (2.4 + next(s) * 1.8);
  if (s.towns.some((t) => t.ask) || s.skiffs.some((g) => g.people)) return;
  const l = s.towns.filter((t) => t.folk > LEAST), t = l[int(s, l.length)]; if (!t) return;
  const k = int(s, TOWNS[t.kind].pleas.length), p = TOWNS[t.kind].pleas[k];
  if (next(s) < 0.25) { flee(s, t, p.from, 2 + int(s, 3), !!p.sick); return; }
  t.ask = { k, got: 0, until: s.tick + DAY * 2.2, yes: false };
  say(s, `${nameOf(t)} pide ${p.n} de ${RES_INFO[p.res].name.toLowerCase()}`, 'info', ...spot(s, t));
}
/** A barge that only went for a promise goes back to its own round. */
export function recall(s: State, t: Town) { const g = s.barges.find((q) => q.id === t.ask!.sent); if (g && serves(g, t)) trade(s, g, t); }
function helped(s: State, t: Town) {
  recall(s, t); t.ask = null; t.trust = Math.min(100, t.trust + HELP); t.folk = Math.min(FOLK + 4, t.folk + 1); s.news = Math.max(s.news, s.tick + DAY * 1.5);
  if (!s.done.includes('sea')) s.done.push('sea');
  say(s, friend(t) ? `Llegó a tiempo. ${nameOf(t)} no lo olvidará` : `Llegó a tiempo a ${nameOf(t)}`, 'good', ...spot(s, t));
}
/** Help did not come. Some do not make it, and some of the rest set off for your dock. */
function fall(s: State, t: Town, price: number, told = false) {
  const p = plea(t)!; recall(s, t); t.ask = null; t.trust = Math.max(0, t.trust - price); const gone = Math.min(2, Math.max(0, t.folk - LEAST)); t.folk -= gone;
  say(s, told ? `${nameOf(t)} se queda sin ayuda` : `Nadie llegó a tiempo a ${nameOf(t)}`, told ? 'info' : 'bad', ...spot(s, t)); flee(s, t, p.from, 2 + int(s, 3), !!p.sick);
}
export function flee(s: State, t: Town, from: string, n: number, sick: boolean) {
  n = Math.min(n, Math.floor(t.folk - LEAST)); if (n < 1) return;
  if (!send(s, t, { people: n, sick, from })) return;
  t.folk -= n; say(s, `${n} personas de ${nameOf(t)} vienen huyendo ${from}`, 'info', ...spot(s, t));
}

// ---------------------------------------------------------------- Their boats

const home = (s: State) => s.buildings.find((b) => b.kind === 'command');
function send(s: State, t: Town, o: Partial<Skiff>): boolean {
  const b = get(s, t.id)!, d = port(s), i = berth(s, b); if (!d || i < 0) return false;
  s.skiffs.push({ id: s.id++, x: X(i), y: Y(i), path: [], face: -1, moving: false, town: t.id, dock: d.id, people: 0, sick: false, from: '', bag: {}, phase: 'come', until: 0, yes: false, ...o }); return true;
}
function sail(s: State, g: Skiff) {
  const b = get(s, g.phase === 'back' ? g.town : g.dock), drop = () => { s.skiffs.splice(s.skiffs.indexOf(g), 1); };
  if (!b) { const d = port(s); if (g.phase === 'back' || !d) drop(); else { g.dock = d.id; g.phase = 'come'; g.path = []; } return; }
  if (g.phase === 'wait') { g.moving = false; if (g.yes) land(s, g, b); else if (s.tick >= g.until) refuse(s, g); return; }
  if (g.path.length || !near(g, b, 2.5)) {
    if (!g.path.length) { const p = route(s, g.x, g.y, b.x, b.y, b.w, b.h, 'boat'); if (!p?.length) return drop(); g.path = p; }
    walk(s, g, 'boat', s.storm > 0 ? 0.6 : 1); return;
  }
  if (g.phase === 'back') return drop();
  if (!g.people) { for (const r of goods(g.bag)) make(s, b.stock, r, g.bag[r]!); float(s, b.x, b.y, 'Llega ayuda', 'good'); say(s, `Llega la ayuda de ${nameOf(townOf(s, g.town)!)}`, 'good', b.x, b.y); g.bag = {}; g.phase = 'back'; return; }
  g.phase = 'wait'; g.until = s.tick + DAY * 0.6;
}
function land(s: State, g: Skiff, b: Building) {
  let x = b.x, y = b.y; for (let r = 1, ok = false; r < 9 && !ok; r++) for (let v = -r; v <= r && !ok; v++) for (let u = -r; u <= r && !ok; u++) if (inside(b.x + u, b.y + v) && cost(s, at(b.x + u, b.y + v), 'person') < Infinity) { x = b.x + u; y = b.y + v; ok = true; }
  for (let k = 0; k < g.people; k++) { const c = person(s, x, y); c.hunger = 45 + int(s, 25); c.thirst = 45 + int(s, 25); if (g.sick && k % 2 === 0) ill(s, c, 'boat', undefined, undefined, 60); remember(s, c, 'welcome'); }
  for (const c of s.citizens) if (c.id % 3 === 0) remember(s, c, 'welcome');
  const t = townOf(s, g.town); if (t) t.trust = Math.min(100, t.trust + 8);
  say(s, `Desembarcan ${g.people} personas${g.sick ? '. Alguna trae fiebre' : ''}`, 'good', b.x, b.y); g.people = 0; g.phase = 'back';
}
function refuse(s: State, g: Skiff) {
  for (const c of s.citizens) if (c.id % 3 === 0) remember(s, c, 'turned');
  const t = townOf(s, g.town); if (t) t.trust = Math.max(0, t.trust - 8);
  say(s, `La barca de ${t ? nameOf(t) : 'los que huían'} se marcha con todos dentro`, 'bad', Math.round(g.x), Math.round(g.y)); g.people = 0; g.phase = 'back'; g.path = [];
}

// ---------------------------------------------------------------- Orders

/** Yes, and a barge is sent with it; or no, and they know where they stand. */
export function reply(s: State, t: Town, yes: boolean) {
  if (!t.ask) return;
  if (!yes) return fall(s, t, 6, true);
  t.ask.yes = true; const g = s.barges.find((q) => serves(q, t)) ?? spareBarge(s); if (!g) return;
  if (!serves(g, t)) { if (!trade(s, g, t, true)) t.ask.sent = g.id; } else load(s, g, plea(t)!.res);
}
export function admit(s: State, g: Skiff, yes: boolean) { if (yes) g.yes = true; else refuse(s, g); }
export const serves = (g: Barge, t: Town) => g.stops.some((q) => q.dock === t.id);
/** Whether people live off what this barge brings them. */
export const feeder = (s: State, g: Barge) => g.stops.some((q) => { const b = get(s, q.dock); return !!b && feeds(s, b, 'water') && g.stops.some((z) => z.take.includes('water')) && s.citizens.some((c) => { const h = get(s, c.home); return !!h && Math.abs(h.x - b.x) + Math.abs(h.y - b.y) < 20; }); });
/** The barge that is missed least: one that feeds nobody, with the shortest round. */
const spareBarge = (s: State) => s.barges.filter((g) => g.stops.length < 6).sort((a, b) => +feeder(s, a) - +feeder(s, b) || a.stops.length - b.stops.length)[0];
const own = (s: State, g: Barge) => g.stops.filter((t) => !townOf(s, t.dock));
/** The stop of a barge where it picks up what others want: the one nearest home. */
function base(s: State, g: Barge) { const h = home(s); return own(s, g).sort((a, b) => { const far = (id: number) => { const q = get(s, id); return q && h ? Math.abs(q.x - h.x) + Math.abs(q.y - h.y) : 999; }; return far(a.dock) - far(b.dock); })[0]; }
function load(s: State, g: Barge, r: Res) { const b = base(s, g); if (b && !b.take.includes(r)) b.take.push(r); }
/**
 * Puts a village on the round of a barge, right after home, with everything they swap. Asked again, it takes it off.
 * A barge swaps with one village, or its round would never end. Going for a promise is only for a while and adds to that.
 */
export function trade(s: State, g: Barge, t: Town, vow = false): string {
  if (!vow && !serves(g, t)) for (const z of s.towns) if (z !== t && serves(g, z) && !z.ask?.yes) trade(s, g, z);
  const h = base(s, g); if (!h) return 'Necesita un muelle tuyo en la ruta';
  const now = g.stops[g.at], away = (r: Res) => g.stops.some((q) => { const z = townOf(s, q.dock); return z && (wants(z).includes(r) || plea(z)?.res === r); });
  if (serves(g, t)) {
    if (t.ask && t.ask.sent === g.id) delete t.ask.sent;
    const l = g.stops.filter((q) => q.dock !== t.id); if (l.length < 2) return 'Se quedaría con una sola parada'; g.stops = l;
    const fed = h.take.includes('water') && h.take.includes('meals');
    h.take = h.take.filter((r) => !wants(t).includes(r) || away(r) || (fed && (r === 'water' || r === 'meals')));
  } else {
    if (g.stops.length >= 6) return 'Seis paradas como mucho';
    g.stops.splice(g.stops.indexOf(h) + 1, 0, { dock: t.id, take: [...gives(t)] });
    for (const r of wants(t)) load(s, g, r); if (t.ask?.yes) load(s, g, plea(t)!.res);
    // What comes from there goes home; it is not left at the other docks on the way.
    for (const q of own(s, g)) if (q !== h) for (const r of gives(t)) if (r !== 'meals' && !q.take.includes(r)) q.take.push(r);
  }
  g.at = Math.max(0, g.stops.indexOf(now)); if (g.stops[g.at] !== now) { g.phase = g.phase === 'lock' ? 'lock' : 'sail'; g.path = g.phase === 'lock' ? g.path : []; g.leave = {}; }
  return '';
}

// ---------------------------------------------------------------- Words

export const left = (s: State, until: number) => hours(Math.max(0.04, (until - s.tick) / DAY));
export const mood = (t: Town) => (friend(t) ? 'Sois amigos' : t.trust < 25 ? 'No se fían de ti' : t.trust < 50 ? 'Os vais conociendo' : 'Se fían de ti');
/** Which side the next raid will come from, if someone up there tells you. */
export const warned = (s: State) => (s.autoWaves && !s.foes.length && s.nextWave - s.tick < DAY * 1.2 && s.towns.some((t) => t.kind === 'lighthouse' && friend(t)) ? s.chief?.plan?.side ?? -1 : -1);
