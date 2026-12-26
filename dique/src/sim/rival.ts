/**
 * The city upriver. It is another whole game: its own people, stores, laws and attacks, run by the same step() and led by bot.ts.
 * Nothing here pretends. What reaches you down the river is what they let through, and what a convoy brings has left their stores.
 */
import WHO from '../data/rival.json' with { type: 'json' };
import { DAY, RES_INFO, SEASON_DAYS, WALLS, type Bag, type Res } from './data.ts';
import { near, walk } from './agents.ts';
import { lead } from './bot.ts';
import { chainOf, lately, mark } from './chronicle.ts';
import { foodDays, waterDays } from './economy.ts';
import { surge } from './flood.ts';
import { nextSize } from './hydro.ts';
import { route } from './path.ts';
import { int, next } from './rng.ts';
import { step } from './sim.ts';
import { beds, remember } from './society.ts';
import { D, get, has, make, say, total, unregister, use, type Building, type Citizen, type Convoy, type Deal, type Pact, type State } from './state.ts';
import { impacts, shots } from './threat.ts';
import { dayOf, nightOf, seasonOf } from './time.ts';
import { settles } from './third.ts';
import { recall } from './lend.ts';
import { GAPS, cannotPlace, newWorld, person, place } from './world.ts';

export const RIVAL = WHO as { name: string; text: string; charter: string; need: Partial<Record<Res, number>> };
/** Where the road north leaves the map, how often they think, how much of the river gets past when they hold it, and the trust that changes things. */
export const ROAD = [62, 30] as const;
const THINK = 60, SHARED = 0.55;
export const HELD = 0.12;
export const WARY = 30, CLOSE = 60;

/** Founds it. In an old game it starts now, with the clock of yours. */
export function found(s: State) {
  const r = newWorld((s.seed * 7 + 13) % 99991), late = Math.floor(s.tick / DAY) * DAY;
  r.towns = []; r.skiffs = []; r.prowl = r.news = 1e9; r.charter = RIVAL.charter; r.tick += late; r.nextWave += late + DAY; r.side = (s.side + 1) % 3; r.autoWaves = s.autoWaves;
  // They come from soldiers: the wall is whole and well watched, and there is less soil to live off.
  for (let i = 0; i < r.wall.length; i++) if (r.wall[i] || GAPS.includes(i)) { r.wall[i] = 3; r.wallHp[i] = WALLS[3].hp; D(r).dirty.add(i); }
  for (const [x, y] of [[50, 41], [70, 41], [50, 72], [78, 72]]) if (!cannotPlace(r, 'tower', x, y)) make(r, place(r, 'tower', x, y, 2).stock, 'ammo', 10);
  const soil = r.buildings.filter((b) => b.kind === 'greenhouse')[1]; if (soil) { for (const q of Object.keys(soil.stock) as Res[]) use(r, soil.stock, q, 99); unregister(r, soil); r.buildings.splice(r.buildings.indexOf(soil), 1); }
  r.settle = r.tick;
  const g = r.buildings.filter((b) => b.kind === 'pump')[0]; if (g) make(r, g.stock, 'rawWater', 10); const m = r.buildings.find((b) => b.kind === 'warehouse'); if (m) { make(r, m.stock, 'parts', 14); make(r, m.stock, 'concrete', 20); }
  s.rival = r; s.pact = { met: 0, trust: 45, deals: [], ask: null, held: false, gone: false, rest: {} }; s.convoys = []; s.pass = 1;
}
export const dry = (s: State) => seasonOf(s) === 1;
/** The day before the river runs low, while there is still time to talk. */
export const drying = (s: State) => known(s) && !s.pact!.gone && s.pact!.trust < CLOSE && !s.pact!.deals.some((d) => d.give === 'river') && seasonOf(s) === 0 && dayOf(s) % SEASON_DAYS === 0;
/** Friends upriver stop some of what comes down the north road. */
export const shield = (s: State, side: number) => (side === 1 && known(s) && !s.pact!.gone && s.pact!.trust >= CLOSE ? 0.6 : 1);
export const known = (s: State) => !!s.rival && !!s.pact?.met;

// ---------------------------------------------------------------- What each one has too much of

const ratio = (s: State, r: Res) => total(s, r) / Math.max(1, RIVAL.need[r]! * s.citizens.length);
const GOODS = Object.keys(RIVAL.need) as Res[];
/** Nobody swaps away what they drink or eat unless there is plenty. */
const plenty = (s: State, r: Res) => ratio(s, r) >= (r === 'water' || r === 'meals' ? 1.8 : 1.1);
/** What it is best for one to give the other, or nothing. */
const extra = (from: State, to: State, ...not: (Res | undefined)[]) => GOODS.filter((r) => !not.includes(r) && plenty(from, r)).sort((a, b) => Math.min(3, ratio(from, b)) - ratio(to, b) - (Math.min(3, ratio(from, a)) - ratio(to, a)))[0];
export const amount = (from: State, r: Res, worth: number) => Math.max(1, Math.min(Math.round(worth / RES_INFO[r].price), Math.floor(total(from, r) * 0.3)));
/** A daily swap that suits both, at a price that depends on how much they trust you. */
export function offer(s: State): Deal | null {
  const r = s.rival!, p = s.pact!, give = extra(r, s), take = give && extra(s, r, give, p.deals[0]?.take); if (!give || !take || p.trust < WARY || p.deals.some((d) => d.give !== 'river')) return null;
  const n = amount(r, give, 40), m = Math.max(1, Math.round((n * RES_INFO[give].price * (1.35 - p.trust / 200)) / RES_INFO[take].price)); return { give, n, take, m, next: 0, miss: 0 };
}
/** They let the whole river through, in exchange for something every day. */
export function river(s: State): Deal | null {
  const p = s.pact!; if (p.deals.some((d) => d.give === 'river')) return null;
  const take = extra(s, s.rival!, 'water') ?? 'meals'; return { give: 'river', n: 0, take, m: Math.max(1, Math.round((34 - p.trust / 5) / RES_INFO[take].price)), next: 0, miss: 0 };
}
/** Takes from wherever there is most. */
export function pull(s: State, r: Res, n: number, to?: State): number {
  let k = 0; for (const b of s.buildings.filter((q) => has(q.stock, r) > 0).sort((a, b) => has(b.stock, r) - has(a.stock, r))) { if (k >= n) break; k += use(s, b.stock, r, n - k); } if (to && k) stow(to, { [r]: k }); return k;
}
const hall = (s: State) => s.buildings.find((b) => b.kind === 'command');
const stow = (s: State, bag: Bag, to?: Building) => { const b = to ?? hall(s) ?? s.buildings[0]; if (b) for (const r of Object.keys(bag) as Res[]) make(s, b.stock, r, bag[r]!); };
/** Water and food go to the emptiest shop, where people queue for them. */
const shelf = (s: State, bag: Bag) => { const r = (['water', 'meals'] as Res[]).find((q) => bag[q]); return r && s.buildings.filter((q) => q.kind === 'depot' && q.tier > 0).sort((a, z) => has(a.stock, r) - has(z.stock, r) || a.id - z.id)[0]; };
const list = (b: Bag) => (Object.keys(b) as Res[]).filter((r) => b[r]! >= 0.5).map((r) => `${Math.round(b[r]!)} de ${RES_INFO[r].name.toLowerCase()}`).join(' y ');

// ---------------------------------------------------------------- The road between the two

function send(s: State, o: Partial<Convoy>, out = false): Convoy {
  const b = hall(s), c: Convoy = { id: s.id++, x: out && b ? b.x - 1 : ROAD[0], y: out && b ? b.y + 1 : ROAD[1], path: [], face: 1, moving: false, carry: null, task: null, kind: 'goods', back: out, bag: {}, want: null, folk: [], until: s.tick + DAY * 0.8, ...o };
  if (!out) c.goal ??= shelf(s, c.bag)?.id;
  s.convoys.push(c); return c;
}
function travel(s: State, c: Convoy) {
  const end = () => { s.convoys.splice(s.convoys.indexOf(c), 1); }, b = c.back ? null : get(s, c.goal ?? 0) ?? hall(s), t = b ?? { x: ROAD[0], y: ROAD[1], w: 1, h: 1 };
  if (!c.back && !b) return end();
  if (near(c, t, 2)) { if (c.back) { end(); arrive(s, c); } else { c.path = []; reach(s, c); } return; }
  if (!c.path.length) {
    if (s.tick % 20) { c.moving = false; return; }
    const p = route(s, c.x, c.y, t.x, t.y, t.w, t.h, 'person');
    if (p?.length) c.path = p; else if (s.tick > c.until) { if (c.back) { end(); arrive(s, c); } else c.back = true; }
  }
  walk(s, c, 'person', 0.9);
}
/** At your door. */
function reach(s: State, c: Convoy) {
  const p = s.pact!, r = s.rival!, b = get(s, c.goal ?? 0) ?? hall(s); c.back = true; c.until = s.tick + DAY * 0.8;
  if (c.kind === 'thief') {
    const at = get(s, c.goal ?? 0), res = c.want!.res; if (!at) return;
    if (s.citizens.some((q) => q.job === 'guard' && Math.hypot(q.x - c.x, q.y - c.y) < 7)) { mark(s, 'riv:caught', `La guardia pilla a gente de ${RIVAL.name} robando`, 'good', c.ev, at.x, at.y); say(s, `La guardia pilla a gente de ${RIVAL.name} robando`, 'good', at.x, at.y); return; }
    const k = use(s, at.stock, res, c.want!.n); if (k < 1) return;
    c.bag = { [res]: k }; mark(s, 'riv:theft', `${RIVAL.name} se lleva de noche ${list(c.bag)}`, 'bad', c.ev, at.x, at.y); say(s, `${RIVAL.name} se lleva de noche ${list(c.bag)}`, 'bad', at.x, at.y); return;
  }
  if (c.kind === 'envoy') { stow(s, c.bag, b); c.bag = {}; p.met = s.tick; mark(s, 'riv:met', `Llega alguien por el camino del norte: hay otra ciudad río arriba`, 'info', 0, ...ROAD); say(s, `Hay otra ciudad río arriba: ${RIVAL.name}`, 'info', b!.x, b!.y); return; }
  if (c.kind === 'loot' && c.folk.length) { settle(s, c, 0, false); c.folk = []; }
  if (c.folk.length) {
    const ev = mark(s, 'riv:folk', `${c.folk.length === 1 ? 'Una persona deja' : `${c.folk.length} personas dejan`} ${RIVAL.name} para vivir aquí`, 'good', c.ev, b!.x, b!.y); settle(s, c, ev);
    say(s, `${c.folk.length === 1 ? 'Alguien' : `${c.folk.length} personas`} de ${RIVAL.name} se ${c.folk.length === 1 ? 'queda' : 'quedan'} a vivir`, 'good', b!.x, b!.y); c.folk = []; return;
  }
  if (Object.keys(c.bag).length) { say(s, `${c.kind === 'loot' ? 'Vuelve la cuadrilla con' : `Llega de ${RIVAL.name}:`} ${list(c.bag)}`, 'good', b!.x, b!.y); stow(s, c.bag, b); c.bag = {}; }
  if (c.want) {
    const k = pull(s, c.want.res, c.want.n), d = p.deals.find((q) => q.give === c.deal); if (k) c.bag = { [c.want.res]: k };
    if (k < c.want.n * 0.7) {
      p.trust = Math.max(0, p.trust - 7); if (d) d.miss++;
      if (d && d.miss > 1) { p.deals = p.deals.filter((q) => q !== d); mark(s, 'riv:missed', `No pagas a ${RIVAL.name} y se rompe el trato`, 'bad', lately(s, [`short:${c.want.res}`, 'fell'], 2)); say(s, `${RIVAL.name} rompe el trato: dos días sin cobrar`, 'bad'); } else say(s, `No había ${RES_INFO[c.want.res].name.toLowerCase()} para pagar a ${RIVAL.name}`, 'bad', b!.x, b!.y);
    } else { p.trust = Math.min(100, p.trust + 2.5); if (d) d.miss = 0; if (!lately(s, ['riv:kept'], 6)) mark(s, 'riv:kept', `Tú y ${RIVAL.name} cumplís lo hablado`, 'good', lately(s, ['riv:deal'], 30)); }
  }
}
/** At theirs. */
function arrive(s: State, c: Convoy) {
  const r = s.rival, p = s.pact!; if (!r) return;
  if (p.gone) { if (c.kind === 'raid') send(s, { kind: 'loot', folk: c.folk }); return; }
  if (c.kind !== 'raid' && c.folk.length) settle(r, c, 0);
  if (c.kind === 'raid') {
    const res = c.want!.res, got = next(s) < 3 / (3 + r.crew.guard) ? pull(r, res, c.want!.n) : 0; p.trust = Math.max(0, p.trust - (got ? 28 : 18));
    mark(s, 'riv:raid', got ? `Tu gente roba en ${RIVAL.name}` : `Pillan a tu gente robando en ${RIVAL.name}`, 'bad'); mark(r, 'riv:theft', 'Vienen a robar de río abajo', 'bad');
    if (got) { send(s, { kind: 'loot', bag: { [res]: got }, folk: c.folk }); return; }
    // One of them does not come back.
    const lost = c.folk.splice(0, 1); if (c.folk.length) send(s, { kind: 'loot', folk: c.folk }); if (!lost.length) return;
    settle(r, { ...c, folk: lost }, 0, false); s.legitimacy = Math.max(0, s.legitimacy - 6); mark(s, 'riv:taken', `${lost[0].name} se queda en ${RIVAL.name}, sin poder volver`, 'bad', lately(s, ['riv:raid'], 1)); say(s, `Pillan a tu cuadrilla en ${RIVAL.name}. ${lost[0].name} no vuelve`, 'bad'); return;
  }
  stow(r, c.bag, shelf(r, c.bag));
}
/** They keep their name and what they went through, and they will tell it. */
function settle(s: State, c: Convoy, ev: number, glad = true) {
  const b = hall(s); if (!b) return;
  for (const q of c.folk) { const n = person(s, Math.round(c.x), Math.round(c.y)); n.name = s.citizens.some((z) => z !== n && z.name === q.name) ? `${q.name} de ${RIVAL.name}` : q.name; if (q.stood) { n.stood = q.stood; n.stopped = q.stopped; } n.hunger = q.hunger; n.thirst = q.thirst; n.sick = q.sick; n.memory = q.memory.map((m) => { const { by, ...z } = m; return ev ? { ...z, by: ev } : z; }); if (glad) remember(s, n, 'welcome'); }
}

// ---------------------------------------------------------------- Every tick

export function upstream(s: State) {
  const r = s.rival, p = s.pact; if (!r || !p) return;
  for (const c of [...s.convoys]) travel(s, c);
  if (p.gone) return;
  // Shots and blows up there are not heard down here.
  const i = impacts.length, h = shots.length; r.autoWaves = s.autoWaves; r.pass = 1 + (1 - s.pass) * 0.7; step(r); lead(r); if (impacts.length > i) impacts.length = i; if (shots.length > h) shots.length = h;
  if (r.lost || r.citizens.length < 5) return silent(s, r, p);
  if (s.tick % THINK !== 37) return;
  if (!p.met) { if (s.tick > (p.rest.met ??= s.tick < DAY * 2 ? DAY * 2.4 : s.tick + DAY * 0.2) && !s.foes.length && !s.convoys.length) send(s, { kind: 'envoy', bag: { water: pull(r, 'water', 8) } }); return; }
  think(s, r, p);
}
const rested = (s: State, p: Pact, k: string, days: number) => { if (s.tick < (p.rest[k] ?? 0)) return false; p.rest[k] = s.tick + Math.round(DAY * days); return true; };
/** Their reason, taken from their own chronicle and written in yours. */
function because(s: State, r: State, tags: string[], days = 2): number {
  const id = lately(r, tags, days), e = r.chron.find((q) => q.id === id); if (!e) return 0;
  const root = chainOf(r, id)[0], say_ = (t: string) => `En ${RIVAL.name}: ${t[0].toLowerCase()}${t.slice(1)}`, old = s.chron.find((q) => q.tag === 'riv:why' && q.text === say_(e.text) && s.tick - q.t < DAY * 2); if (old) return old.id;
  return mark(s, 'riv:why', say_(e.text), 'bad', root.id !== e.id ? mark(s, 'riv:why', say_(root.text), 'bad') : 0);
}
function think(s: State, r: State, p: Pact) {
  const wet = waterDays(r), fed = foodDays(r), pact = p.deals.some((d) => d.give === 'river'), calm = !s.foes.length;
  p.trust += ((settles(p) + (pact ? 15 : 0) - p.trust) * THINK * 0.05) / DAY;

  // The river. With a deal they only break it when they are dying of thirst.
  // In summer there is little of it, and whoever is upstream drinks first unless there is a deal or they are friends.
  let pass = s.tick < (p.rest.dam ?? 0) ? 1 : pact ? (wet < 0.12 ? HELD : 1) : p.trust < WARY || wet < 0.3 ? HELD : dry(s) && p.trust < CLOSE ? SHARED : 1;
  if (s.pass === HELD && pass > HELD && s.tick >= (p.rest.dam ?? 0) && !(wet > (pact ? 0.4 : 0.8) && (pact || p.trust >= WARY + 4))) pass = HELD;
  if (pass > s.pass || (pass < s.pass && rested(s, p, pass === HELD ? 'hold' : 'share', 1.5))) {
    const less = pass < s.pass; s.pass = pass; p.held = pass < 1;
    if (less) {
      const why = (wet < 0.3 ? because(s, r, ['short:water', 'denied:water', 'fell:pump', 'dead:thirst', 'dark']) : 0) || (pass === HELD ? lately(s, ['riv:raid', 'riv:sack', 'riv:refused', 'riv:missed', 'riv:broken'], 9) : 0);
      if (pact) p.deals = p.deals.filter((d) => d.give !== 'river');
      const text = pact ? `${RIVAL.name} rompe el pacto y cierra la presa` : pass === HELD ? `${RIVAL.name} cierra la presa y se queda el río` : `Verano: ${RIVAL.name} se queda medio río`; mark(s, 'riv:hold', text, 'bad', why, 44, 52); say(s, text, 'bad', 44, 52);
    } else if (!p.held) { mark(s, 'riv:open', `${RIVAL.name} suelta el río`, 'good', lately(s, ['riv:deal', 'riv:hold'], 20), 44, 52); say(s, `${RIVAL.name} suelta el río`, 'good', 44, 52); }
  }
  // A flood goes through their hands first.
  if (s.surge && s.tick < s.surge.from && p.rest.eased !== s.surge.from) { p.rest.eased = s.surge.from; if (p.trust >= CLOSE) { s.surge.size = Math.round(s.surge.size * 0.7); say(s, `${RIVAL.name} aguanta parte de la riada`, 'good', 44, 52); } }
  if (p.trust < 12 && !s.surge && calm && rested(s, p, 'flood', 12)) { const why = lately(s, ['riv:raid', 'riv:sack', 'riv:refused', 'riv:missed', 'riv:broken'], 12); mark(s, 'riv:flood', `${RIVAL.name} abre la presa de golpe`, 'bad', why, 44, 52); say(s, `${RIVAL.name} abre la presa de golpe`, 'bad', 44, 52); surge(s, 0.25, Math.round(nextSize(s) * 0.8)); }

  // What was agreed, every day.
  if (calm) for (const d of [...p.deals]) if (s.tick >= d.next) {
    if (d.give !== 'river' && (total(r, d.give) < d.n * 1.3 || ratio(r, d.give) < 0.5)) { p.deals = p.deals.filter((q) => q !== d); const why = because(s, r, [`short:${d.give}`, 'fell', 'strike', 'dead']); mark(s, 'riv:ended', `${RIVAL.name} deja el trato: ya no le sobra ${RES_INFO[d.give as Res].name.toLowerCase()}`, 'info', why); say(s, `${RIVAL.name} deja el trato: ya no le sobra ${RES_INFO[d.give as Res].name.toLowerCase()}`, 'info'); continue; }
    d.next = s.tick + DAY; send(s, { bag: d.give === 'river' ? {} : { [d.give]: pull(r, d.give, d.n) }, want: { res: d.take, n: d.m }, deal: d.give });
  }
  // Friends do not wait to be asked.
  if (p.trust >= CLOSE && calm && s.tick >= (p.rest.beg ?? 0)) {
    const r1: Res | null = waterDays(s) < 0.6 && wet > 1 ? 'water' : foodDays(s) < 0.6 && fed > 1 ? 'meals' : null;
    if (r1) { p.rest.beg = s.tick + DAY * 1.5; const ev = mark(s, 'riv:aid', `${RIVAL.name} manda ${r1 === 'water' ? 'agua' : 'comida'} sin que la pidas`, 'good', lately(s, [`short:${r1}`, `denied:${r1}`], 2)); send(s, { kind: 'aid', bag: { [r1]: pull(r, r1, 18) }, ev }); }
  }
  // Asking, before taking.
  if (p.ask && s.tick >= p.ask.until) refuse(s, `Nadie contesta a ${RIVAL.name}`);
  const lack: Res | null = wet < 0.7 ? 'water' : fed < 0.7 ? 'meals' : total(r, 'medkits') < 1 && r.citizens.filter((c) => c.sick > 0).length > 5 ? 'medkits' : null;
  if (lack && !p.ask && p.trust >= 20 && rested(s, p, 'ask', 2.5)) { const why = because(s, r, lack === 'water' ? ['short:water', 'denied:water', 'fell:pump', 'dark'] : lack === 'meals' ? ['short:meals', 'denied:meals', 'fell:greenhouse', 'fell:bakery'] : ['dead:fever', 'spill']); p.ask = { res: lack, n: lack === 'medkits' ? 3 : 14, until: s.tick + DAY * 0.9, ev: mark(s, 'riv:ask', `${RIVAL.name} pide ${lack === 'medkits' ? 3 : 14} de ${RES_INFO[lack].name.toLowerCase()}`, 'info', why) }; say(s, `${RIVAL.name} pide ayuda`, 'info'); }
  if (lack && lack !== 'medkits' && p.trust < 40 && !p.ask && calm && nightOf(s) && total(s, lack) > 15 && rested(s, p, 'thief', 3)) {
    const b = s.buildings.filter((q) => q.tier > 0 && has(q.stock, lack) > 4).sort((a, z) => has(z.stock, lack) - has(a.stock, lack))[0];
    if (b) send(s, { kind: 'thief', goal: b.id, want: { res: lack, n: 16 }, ev: because(s, r, [`short:${lack}`, `denied:${lack}`, 'dead']) || lately(s, ['riv:refused'], 5) });
  }
  if (calm && rested(s, p, 'folk', 1)) wander(s, r);
}
/** Whoever has least to hold them here leaves the city, with their name and what they remember. */
function pick(s: State, n: number): Convoy['folk'] {
  const go: Citizen[] = s.citizens.filter((c) => !c.carry && !c.aboard && c.health > 40 && c.guest === undefined && !s.pact?.call?.by?.includes(c.id)).sort((a, b) => b.grief - a.grief || a.id - b.id).slice(0, n); if (go.length < n) return [];
  for (const c of go) { s.citizens.splice(s.citizens.indexOf(c), 1); s.treasury += c.cash; }
  return go.map((c) => ({ name: c.name, hunger: c.hunger, thirst: c.thirst, sick: c.sick, memory: c.memory.slice(0, 4), ...(c.stood && { stood: c.stood, stopped: c.stopped }) }));
}
/** How good a place is to live, in the eyes of whoever lives in the other. */
export const appeal = (s: State) => s.legitimacy + 25 * Math.min(1.2, foodDays(s)) + 25 * Math.min(1.2, waterDays(s)) - (s.unrest.stage > 2 ? 20 : 0) - (beds(s) <= s.citizens.length ? 25 : 0);
function wander(s: State, r: State) {
  const d = appeal(s) - appeal(r); if (Math.abs(d) < 32) return;
  const from = d > 0 ? r : s, to = d > 0 ? s : r, n = Math.min(1 + int(s, 2), beds(to) - to.citizens.length, from.citizens.length - 14); if (n < 1) return;
  const folk = pick(from, n); if (!folk.length) return;
  if (d > 0) send(s, { kind: 'folk', folk, ev: because(s, r, ['dead', 'riot', 'strike', 'short', 'denied', 'charter'], 3) });
  else { const why = lately(s, ['dead', 'riot', 'strike', 'short', 'denied'], 3), t = `${n === 1 ? 'Una persona se va' : `${n} personas se van`} a vivir a ${RIVAL.name}`; send(s, { kind: 'folk', folk }, true); mark(s, 'riv:left', t, 'bad', why, ...ROAD); say(s, t, 'bad', ...ROAD); }

}
/** Nobody answers from up there any more. */
function silent(s: State, r: State, p: Pact) {
  if (s.lent) recall(s, r, ...ROAD); p.gone = true; p.deals = []; p.ask = null; p.held = false; s.pass = 1; const why = because(s, r, ['dead', 'fell', 'short', 'wave', 'riot'], 6);
  const ev = mark(s, 'riv:gone', `${RIVAL.name} se queda en silencio`, 'bad', why, ...ROAD); say(s, `${RIVAL.name} se queda en silencio`, 'bad', ...ROAD);
  if (r.citizens.length) { send(s, { kind: 'folk', folk: r.citizens.map((c) => ({ name: c.name, hunger: c.hunger, thirst: c.thirst, sick: c.sick, memory: c.memory.slice(0, 4) })), ev }); r.citizens = []; }
}

// ---------------------------------------------------------------- Orders

function refuse(s: State, text: string) { const p = s.pact!; mark(s, 'riv:refused', text, 'bad', p.ask?.ev ?? 0); p.ask = null; p.trust = Math.max(0, p.trust - 9); }
export function agree(s: State, d: Deal): string {
  const p = s.pact!; if (p.gone) return 'Ya no contesta nadie'; if (p.deals.some((q) => (q.give === 'river') === (d.give === 'river'))) return 'Ya tenéis un trato así';
  if (d.give !== 'river' && p.trust < WARY) return 'No se fían de ti lo bastante'; if (p.held && d.give === 'river' && p.trust < 15) return 'Con lo que ha pasado, no quieren hablar del río';
  p.deals.push({ ...d, next: s.tick + 60, miss: 0 }); mark(s, 'riv:deal', d.give === 'river' ? `Pacto del río con ${RIVAL.name}` : `Trato con ${RIVAL.name}: ${RES_INFO[d.give].name.toLowerCase()} por ${RES_INFO[d.take].name.toLowerCase()}`, 'good', lately(s, ['riv:hold'], 6)); return '';
}
export function leave(s: State, give: string) { const p = s.pact!; if (!p.deals.some((d) => d.give === give)) return; p.deals = p.deals.filter((d) => d.give !== give); p.trust = Math.max(0, p.trust - 6); mark(s, 'riv:broken', `Dejas ${give === 'river' ? 'el pacto del río' : 'el trato'} con ${RIVAL.name}`, 'info'); }
/** Answers what they have asked for. */
export function help(s: State, yes: boolean): string {
  const p = s.pact!, a = p.ask; if (!a) return '';
  if (!yes) { refuse(s, `Dices que no a ${RIVAL.name}`); return ''; }
  if (total(s, a.res) < a.n) return `No tienes ${a.n} de ${RES_INFO[a.res].name.toLowerCase()}`;
  const k = pull(s, a.res, a.n); send(s, { kind: 'aid', bag: { [a.res]: k } }, true); p.trust = Math.min(100, p.trust + 14); mark(s, 'riv:helped', `Ayudas a ${RIVAL.name}`, 'good', a.ev); p.ask = null; return '';
}
/** Asks for water or food. They give if they have enough and trust you, and it uses up some of that trust. */
export function beg(s: State, r: Res): string {
  const p = s.pact!, u = s.rival!; if (p.gone) return 'Ya no contesta nadie'; if (p.trust < 35) return 'No se fían de ti'; if (s.tick < (p.rest.beg ?? 0)) return 'Ya te ayudaron hace poco';
  if ((r === 'water' ? waterDays(u) : foodDays(u)) < 1) return `En ${RIVAL.name} tampoco les sobra`;
  p.rest.beg = s.tick + DAY * 2; p.trust -= 10; send(s, { kind: 'aid', bag: { [r]: pull(u, r, 18) } }); mark(s, 'riv:begged', `Pides ayuda a ${RIVAL.name} y la mandan`, 'good', lately(s, [`short:${r}`], 2)); return '';
}
/** What would help them most of what you have to spare. */
export const present = (s: State): Res | undefined => extra(s, s.rival!);
export function gift(s: State): string {
  const p = s.pact!, r = present(s); if (p.gone) return 'Ya no contesta nadie'; if (!r) return 'No te sobra nada que les sirva'; if (s.tick < (p.rest.gift ?? 0)) return 'Acabas de mandarles algo';
  p.rest.gift = s.tick + DAY; const n = amount(s, r, 30); send(s, { kind: 'aid', bag: { [r]: pull(s, r, n) } }, true); p.trust = Math.min(100, p.trust + 9); mark(s, 'riv:gift', `Mandas ${list({ [r]: n })} a ${RIVAL.name}`, 'good'); return '';
}
/** What is carried off after getting in: of what you lack most, and half of it is for whoever came with you. */
export function sack(s: State): Bag {
  const r = s.rival!, out: Bag = {}; for (const k of GOODS.filter((q) => total(r, q) >= 4).sort((a, b) => ratio(s, a) - ratio(s, b)).slice(0, 2)) { const n = Math.floor(pull(r, k, Math.min(total(r, k) * 0.5, 120 / RES_INFO[k].price)) / 2); if (n) out[k] = n; } return out;
}
/** What there is to steal, and whether it is likely to go well. */
export const prize = (s: State): Res | undefined => extra(s.rival!, s);
export const odds = (s: State) => 3 / (3 + s.rival!.crew.guard);
export function rob(s: State): string {
  const p = s.pact!, r = prize(s); if (p.gone) return 'Ya no contesta nadie'; if (!r) return 'No tienen nada que te falte'; if (s.convoys.some((c) => c.kind === 'raid')) return 'La cuadrilla ya va de camino';
  const folk = s.citizens.length < 14 ? [] : pick(s, 2); if (folk.length < 2) return 'No hay dos personas en condiciones de ir';
  if (p.deals.length) { p.deals = []; mark(s, 'riv:broken', `Traicionas el trato con ${RIVAL.name}`, 'bad'); }
  send(s, { kind: 'raid', folk, want: { res: r, n: amount(s.rival!, r, 60) } }, true); return '';
}
