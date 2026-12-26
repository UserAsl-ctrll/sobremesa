/** The villages across the sea: swaps, pleas, people who flee and what a friend does. */
import test from 'node:test';
import assert from 'node:assert/strict';
import { DAY, KIND, RES, TOWNS, type TownKind } from '../src/sim/data.ts';
import { goals, tips } from '../src/sim/advisor.ts';
import { build, load, salvage, save, step } from '../src/sim/sim.ts';
import { boats } from '../src/sim/boats.ts';
import { owes, short } from '../src/sim/economy.ts';
import { admit, reply, serves, towns, trade, warned } from '../src/sim/towns.ts';
import { buy, charges, friend, gives, pays, sell, townOf, wanted } from '../src/sim/trade.ts';
import { get, has, total, type State } from '../src/sim/state.ts';
import { route } from '../src/sim/path.ts';
import { newWorld } from '../src/sim/world.ts';

const calm = (seed = 7) => { const s = newWorld(seed); s.autoWaves = false; s.news = 1e9; return s; };
const run = (s: State, n: number) => { for (let i = 0; i < n; i++) step(s); return s; };
const sea = (s: State, n: number) => { for (let i = 0; i < n; i++) { s.tick++; boats(s); towns(s); } return s; };
const books = (s: State) => { for (const r of RES) assert.ok(Math.abs(total(s, r) - (has(s.made, r) - has(s.used, r))) < 1e-3, `${r} no cuadra`); };
const plead = (s: State, k: number, q = 0) => { const t = s.towns[k]; t.ask = { k: q, got: 0, until: s.tick + DAY * 2.2, yes: false }; return t; };

test('every village can be reached by water from both docks, on any map', () => {
  for (let seed = 1; seed <= 25; seed++) { const s = calm(seed), g = s.barges[0]; assert.equal(s.towns.length, 3); for (const t of s.towns) { const b = get(s, t.id)!; assert.ok(route(s, g.x, g.y, b.x, b.y, b.w, b.h, 'boat'), `semilla ${seed}: no se llega a ${b.kind}`); } }
});
test('what they ask for is something they would take, and each one gives and lacks different things', () => {
  for (const k of Object.keys(TOWNS) as TownKind[]) { const q = TOWNS[k]; for (const p of q.pleas) assert.ok(q.wants[p.res], `${k} pide ${p.res}`); for (const r of Object.keys(q.gives)) assert.ok(!(r in q.wants), `${k} da y pide ${r}`); }
});
test('a barge takes what they lack and comes back with what they give, and the books add up', () => {
  const s = calm(), t = s.towns[0], g = s.barges[0], before = total(s, 'parts'); assert.equal(trade(s, g, t), ''); assert.ok(serves(g, t)); assert.ok(goals(s).find((q) => q.id === 'trade' && !q.done));
  run(s, DAY * 4); assert.ok(t.traded > 30, `solo ${t.traded}`); assert.ok(total(s, 'parts') > before + 8); assert.ok(goals(s).find((q) => q.id === 'trade')!.done); books(s);
});
test('they pay more for what they are short of, and trust makes for a better swap', () => {
  const s = calm(), t = s.towns[0], rate = () => charges(t, 'scrap') / pays(t, 'water'), a = pays(t, 'water'); t.want.water = 2; assert.ok(pays(t, 'water') < a);
  const far = rate(); t.trust = 90; assert.ok(rate() < far);
});
test('nothing is given on credit they do not have, and never more than there is', () => {
  const s = calm(), t = s.towns[0], bag = { water: 10 }; assert.equal(buy(s, t, bag, 'parts', 5), 0); const n = sell(s, t, bag, 'water', 10); assert.equal(n, 10); assert.ok(t.owed > 0);
  t.owed = 1e4; const have = Math.floor(has(t.stock, 'parts')); assert.equal(buy(s, t, bag, 'parts', 999), have);
});
test('home comes first: what is short here does not leave', () => {
  const s = calm(), t = s.towns[0], g = s.barges[0]; trade(s, g, t); for (const b of s.buildings) { delete b.stock.water; }
  assert.ok(short(s, 'water')); assert.ok(wanted(t, 'water') > 10); assert.equal(owes(s, t, 'water'), 0);
  // For a promise you go further, but not to the last drop.
  s.buildings.find((b) => b.kind === 'command')!.stock.water = s.citizens.length * 1.9 * 0.8; plead(s, 0); assert.equal(owes(s, t, 'water'), 0); t.ask!.yes = true; assert.ok(owes(s, t, 'water') > 0);
});
test('help in time makes a friend; a broken promise costs more than a no', () => {
  const s = calm(), t = plead(s, 0); reply(s, t, true); assert.ok(s.barges.some((g) => serves(g, t))); sell(s, t, { water: 40 }, 'water', 24); sea(s, 60); assert.equal(t.ask, null); assert.ok(!s.barges.some((g) => serves(g, t)), 'la barcaza no vuelve a lo suyo'); assert.ok(t.trust > 60); assert.ok(t.owed < 1, 'la ayuda no se cobra');
  const a = calm(), x = plead(a, 0); reply(a, x, false); const said = x.trust; const b = calm(), y = plead(b, 0); reply(b, y, true); b.barges = []; sea(b, DAY * 2.3); assert.equal(y.ask, null); assert.ok(y.trust < said && said < 40);
  assert.ok(a.skiffs[0].people > 0 && b.skiffs[0].people > 0, 'nadie huye');
});
test('people who flee wait at the dock: let in they stay, and left out they are remembered', () => {
  const yes = calm(), a = plead(yes, 2); reply(yes, a, false); const n = yes.citizens.length, m = yes.skiffs[0].people; assert.ok(tips(yes).some((t) => t.see === a.id)); admit(yes, yes.skiffs[0], true); sea(yes, DAY); assert.equal(yes.citizens.length, n + m); assert.equal(yes.skiffs.length, 0);
  assert.ok(yes.citizens.slice(-m).some((c) => c.sick > 0), 'huían de la fiebre'); assert.ok(yes.citizens.some((c) => c.memory.some((q) => q.kind === 'welcome')));
  const no = calm(); reply(no, plead(no, 2), false); sea(no, DAY * 1.5); assert.equal(no.citizens.length, n); assert.equal(no.skiffs.length, 0); assert.ok(no.citizens.some((c) => c.memory.some((q) => q.kind === 'turned')));
});
test('a friend sends food when there is none, and the lighthouse says where they will come from', () => {
  const s = calm(), t = s.towns[2]; t.trust = 80; for (const b of s.buildings) { delete b.stock.meals; delete b.stock.rations; } sea(s, DAY); assert.ok(s.buildings.some((b) => b.kind === 'dock' && has(b.stock, 'meals') > 10)); books_meals(s);
  const w = calm(); w.autoWaves = true; w.nextWave = w.tick + DAY; assert.equal(warned(w), -1); w.towns[1].trust = 80; assert.ok(friend(w.towns[1])); assert.equal(warned(w), -1, 'aún no lo han decidido'); run(w, 2); const by = warned(w); assert.ok(by >= 0 && by === w.chief!.plan!.side); assert.ok(tips(w).some((q) => /Farallón avisa/.test(q.text) && q.text.includes(['el sur', 'el norte', 'la playa'][by])));
  run(w, Math.round(w.nextWave - w.tick) - 40); assert.equal(warned(w), by); assert.equal(w.omen!.side, by, 'no vienen por donde dijo');
});
const books_meals = (s: State) => assert.ok(has(s.made, 'meals') >= TOWNS.fishery.aid!.meals!);
test('taking a village off the round leaves it as it was', () => {
  const s = calm(), g = s.barges[0], before = JSON.stringify(g.stops); trade(s, g, s.towns[0]); trade(s, g, s.towns[0]); assert.equal(g.stops.length, 2); assert.equal(JSON.stringify(g.stops.map((t) => t.dock)), JSON.stringify(JSON.parse(before).map((t: { dock: number }) => t.dock)));
  assert.ok(!g.stops[1].take.length);
});
test('a barge swaps with one village at a time, but a promise does not cost you the other', () => {
  const s = calm(), g = s.barges[0], [a, b] = s.towns; trade(s, g, a); trade(s, g, b); assert.ok(serves(g, b) && !serves(g, a));
  plead(s, 0); reply(s, a, true); assert.ok(serves(g, a) && serves(g, b)); a.ask!.got = 99; sea(s, 60); assert.ok(!serves(g, a) && serves(g, b));
});
test('their land is theirs', () => {
  const s = calm(), b = get(s, s.towns[0].id)!; assert.notEqual(salvage(s, b), ''); assert.notEqual(build(s, 'dock', b.x + 1, b.y - 3), ''); assert.ok(KIND[b.kind].away);
});
test('a game from before opens with its villages, and two equal games stay equal', () => {
  const s = calm(); run(s, 300); const old = JSON.parse(save(s)); s.buildings = s.buildings.filter((b) => !KIND[b.kind].away); old.buildings = s.buildings; for (const k of ['towns', 'skiffs', 'side', 'news']) delete old[k];
  const o = load(JSON.stringify(old)); assert.equal(o.towns.length, 3); assert.ok(o.towns.every((t) => townOf(o, t.id) && get(o, t.id))); run(o, 600);
  const make = () => { const q = newWorld(9); q.news = q.tick + 200; trade(q, q.barges[0], q.towns[2]); run(q, 2500); return save(q); }; assert.equal(make(), make());
  assert.ok(wanted(o.towns[0], 'water') > 0 && gives(o.towns[0]).length);
});
