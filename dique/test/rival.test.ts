/** The city upriver: another whole game, and everything that goes from one to the other. */
import test from 'node:test';
import assert from 'node:assert/strict';
import { DAY, RES, type Res } from '../src/sim/data.ts';
import { ARCHIVE, NOTES, chainOf, lately, mark } from '../src/sim/chronicle.ts';
import { RIVAL, agree, beg, found, gift, help, known, offer, river, rob } from '../src/sim/rival.ts';
import { basin, inflow, waterOf } from '../src/sim/hydro.ts';
import { begin, load, save, step } from '../src/sim/sim.ts';
import { has, total, type State } from '../src/sim/state.ts';
import { newWorld } from '../src/sim/world.ts';

const pair = (seed = 7): State => { const s = newWorld(seed); s.autoWaves = false; s.prowl = s.news = 1e9; found(s); s.pact!.met = 1; return s; };
const run = (s: State, n: number) => { for (let i = 0; i < n; i++) step(s); return s; };
const until = (s: State, ok: () => boolean, most = DAY * 2) => { for (let i = 0; i < most && !ok(); i++) step(s); assert.ok(ok(), 'no llega a pasar'); };
/** Goods never appear or vanish: what is in a city is what it made less what it used. */
const books = (s: State) => { for (const r of RES) assert.ok(Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)) < 1e-3, r); };
const bagged = (s: State, r: Res) => s.convoys.reduce((n, c) => n + has(c.bag, r), 0);

test('it is a city like yours, and it lives on its own', () => { const s = pair(), r = s.rival!; assert.equal(r.rival, null); const t = r.tick; run(s, DAY); assert.equal(r.tick, t + DAY); assert.ok(r.citizens.length > 20); assert.ok(has(r.made, 'water') > 20); assert.ok(r.wall.every((w) => !w || w === 3)); books(s); books(r); });
test('nobody knows of it until someone comes down the road', () => { const s = begin(5); assert.ok(!known(s)); s.pact!.rest.met = s.tick; until(s, () => known(s)); assert.ok(s.chron.some((q) => q.tag === 'riv:met')); });
test('a deal moves real goods both ways', () => {
  const s = pair(), r = s.rival!; run(s, 40); for (const b of s.buildings) if (b.kind === 'warehouse') { b.stock.parts = 80; s.made.parts = (s.made.parts ?? 0) + 80 - 0; }
  s.made.parts = total(s, 'parts') + has(s.used, 'parts');
  assert.equal(agree(s, { give: 'concrete', n: 6, take: 'parts', m: 5, next: 0, miss: 0 }), ''); const used = has(r.used, 'concrete'), mine = has(s.used, 'parts');
  until(s, () => bagged(s, 'concrete') > 5); assert.ok(has(r.used, 'concrete') >= used + 6); until(s, () => bagged(s, 'parts') > 4); assert.ok(has(s.used, 'parts') >= mine + 5); const got = has(r.made, 'parts'); until(s, () => has(r.made, 'parts') >= got + 5); books(s); books(r); assert.ok(s.pact!.trust > 45);
});
test('an offer is always something one has and the other lacks', () => { for (let k = 1; k < 9; k++) { const s = pair(k); run(s, 300); const o = offer(s); if (!o) continue; assert.notEqual(o.give, o.take); assert.ok(o.n > 0 && o.m > 0); assert.ok(total(s.rival!, o.give as Res) > o.n); assert.ok(total(s, o.take) > o.m); } });
test('they hold the river when they do not trust you, and it shows in your canal', () => {
  const s = pair(), t = pair(); s.pact!.trust = 22; run(s, 80); run(t, 80); assert.ok(s.pact!.held); assert.ok(inflow(s) < inflow(t) * 0.4); assert.ok(inflow(s.rival!) > inflow(t.rival!)); run(s, DAY); run(t, DAY); s.pact!.trust = 14; assert.ok(s.canal.level[0] < t.canal.level[0] - 10, `${s.canal.level[0]} ${t.canal.level[0]}`);
  assert.equal(agree(s, { give: 'river', n: 0, take: 'scrap', m: 1, next: 0, miss: 0 }), 'Con lo que ha pasado, no quieren hablar del río'); s.pact!.trust = 40; assert.equal(agree(s, river(s)!), ''); run(s, 80); assert.ok(!s.pact!.held); assert.equal(s.pass, 1);
});
test('a dry canal leaves the pumps with almost nothing', () => { const s = pair(), b = s.buildings.find((q) => q.kind === 'pump')!; s.canal.level.fill(50); assert.equal(waterOf(s, b), 1); s.canal.level.fill(3); assert.ok(waterOf(s, b) < 0.1); assert.ok(basin(s, b) >= 0); });
test('pushed too far, they open the dam all at once', () => { const s = pair(); s.pact!.trust = 5; run(s, 80); assert.ok(s.chron.some((q) => q.tag === 'riv:flood')); assert.ok(s.surge); });
test('even with a deal, thirst comes first, and the chronicle says why', () => {
  const s = pair(), r = s.rival!; agree(s, river(s)!); mark(r, 'short:water', 'Se acaba el agua en las tiendas', 'bad'); for (const b of r.buildings) for (const q of ['water', 'rawWater'] as Res[]) if (has(b.stock, q)) { r.used[q] = has(r.used, q) + has(b.stock, q); delete b.stock[q]; }
  until(s, () => s.pact!.held, 200); assert.equal(s.pact!.deals.length, 0); const c = chainOf(s, lately(s, ['riv:hold'], 1)); assert.match(c[0].text, /^En Cabecera: se acaba el agua/); assert.match(c.at(-1)!.text, /rompe el pacto/);
});
test('help goes by road; saying no is remembered', () => {
  const s = pair(), p = s.pact!; s.buildings.find((b) => b.kind === 'command')!.stock.water = 40; s.made.water = total(s, 'water') + has(s.used, 'water');
  p.ask = { res: 'water', n: 14, until: s.tick + DAY, ev: 0 }; const was = has(s.rival!.made, 'water'); assert.equal(help(s, true), ''); assert.ok(p.trust > 55); until(s, () => !s.convoys.length); assert.ok(has(s.rival!.made, 'water') >= was + 14); books(s);
  p.ask = { res: 'water', n: 14, until: s.tick + DAY, ev: 0 }; const v = p.trust; help(s, false); assert.ok(p.trust < v - 5); assert.ok(s.chron.some((q) => q.tag === 'riv:refused'));
});
test('you can ask too, if they trust you and have some', () => { const s = pair(), p = s.pact!; p.trust = 20; assert.equal(beg(s, 'water'), 'No se fían de ti'); p.trust = 70; const b = s.rival!.buildings.find((q) => q.kind === 'command')!; b.stock.water = 90; s.rival!.made.water = total(s.rival!, 'water') + has(s.rival!.used, 'water'); assert.equal(beg(s, 'water'), ''); assert.equal(p.trust, 60); assert.equal(beg(s, 'water'), 'Ya te ayudaron hace poco'); until(s, () => !bagged(s, 'water')); books(s); books(s.rival!); });
test('friends send water before being asked', () => { const s = pair(), p = s.pact!, r = s.rival!; p.trust = 80; r.buildings.find((q) => q.kind === 'command')!.stock.water = 90; r.made.water = total(r, 'water') + has(r.used, 'water'); for (const b of s.buildings) for (const q of ['water', 'rawWater'] as Res[]) if (has(b.stock, q)) { s.used[q] = has(s.used, q) + has(b.stock, q); delete b.stock[q]; } until(s, () => bagged(s, 'water') > 10, 200); const shop = s.convoys.find((c) => has(c.bag, 'water'))!.goal; assert.equal(s.buildings.find((b) => b.id === shop)!.kind, 'depot'); assert.ok(p.trust > 79); until(s, () => !bagged(s, 'water')); books(s); books(r); });
test('robbing breaks what was agreed and costs trust whatever happens', () => { const s = pair(), p = s.pact!; run(s, 200); agree(s, river(s)!); assert.equal(rob(s), ''); assert.equal(p.deals.length, 0); const v = p.trust; until(s, () => s.chron.some((q) => q.tag === 'riv:raid')); assert.ok(p.trust < v - 10); run(s, DAY); books(s); books(s.rival!); });
test('a robbery is made by two of yours: both come back with the loot, or one stays up there', () => {
  const seen = new Set<number>(); for (let k = 1; k < 9; k++) { const s = pair(k); run(s, 200); const names = s.citizens.map((c) => c.name); assert.equal(rob(s), ''); assert.equal(s.citizens.length, names.length - 2); const gone = s.convoys.find((c) => c.kind === 'raid')!.folk.map((q) => q.name);
    until(s, () => s.chron.some((q) => q.tag === 'riv:raid')); until(s, () => !s.convoys.some((c) => c.kind === 'loot')); const home = gone.filter((q) => s.citizens.some((c) => c.name === q)).length, up = gone.filter((q) => s.rival!.citizens.some((c) => c.name === q)).length, taken = s.chron.some((q) => q.tag === 'riv:taken'); assert.ok(home >= (taken ? 1 : 2) && up >= (taken ? 1 : 0), `${k}: ${home} ${up} ${taken}`); seen.add(+taken); }
  assert.equal(seen.size, 2);
});
test('hungry and distrustful, they come at night; a guard on the spot stops them', () => {
  const go = (guard: boolean) => { const s = pair(); const w = s.buildings.find((b) => b.kind === 'depot')!; run(s, 20); const c = { id: s.id++, x: 62, y: 30, path: [], face: 1 as const, moving: false, carry: null, task: null, kind: 'thief' as const, back: false, bag: {}, want: { res: 'water' as const, n: 10 }, folk: [], until: s.tick + DAY, goal: w.id }; w.stock.water = 60; s.made.water = total(s, 'water') + has(s.used, 'water'); s.convoys.push(c as never);
    for (let i = 0; i < DAY && !c.back; i++) { step(s); s.crew.guard = guard ? 3 : 0; for (const q of s.citizens) if (guard && q.id % 9 === 0) { q.job = 'guard'; q.x = w.x; q.y = w.y - 1; q.path = []; } else if (!guard && q.job === 'guard') q.job = 'work'; } return s; };
  assert.ok(go(false).chron.some((q) => q.tag === 'riv:theft')); assert.ok(go(true).chron.some((q) => q.tag === 'riv:caught'));
});
test('people leave the worse place for the better one, with their name and what they saw', () => {
  const s = pair(), r = s.rival!; for (const b of s.buildings) if (b.kind === 'command') { b.stock.meals = 90; b.stock.water = 90; } for (const q of ['meals', 'water'] as Res[]) s.made[q] = total(s, q) + has(s.used, q);
  s.legitimacy = 95; r.legitimacy = 5; s.citizens.splice(20); r.citizens.forEach((c) => { c.memory = [{ kind: 'death', t: r.tick, n: 2 }]; }); const n = r.citizens.length; s.pact!.rest.folk = 0;
  until(s, () => s.convoys.some((c) => c.kind === 'folk'), 200); const who = s.convoys.find((c) => c.kind === 'folk')!.folk; assert.ok(r.citizens.length < n); const names = who.map((q) => q.name); until(s, () => s.chron.some((q) => q.tag === 'riv:folk')); const c = s.citizens.at(-1)!; assert.ok(names.includes(c.name)); assert.ok(c.memory.some((m) => m.kind === 'death'));
});
test('if it falls, it falls for good, and its last people come down', () => { const s = pair(), r = s.rival!; r.citizens.splice(4); run(s, 2); assert.ok(s.pact!.gone); assert.equal(s.pass, 1); const t = r.tick; until(s, () => s.chron.some((q) => q.tag === 'riv:folk')); assert.equal(r.tick, t); assert.match(gift(s), /Ya no contesta/); const q = load(save(s)); assert.ok(q.pact!.gone); run(q, 60); });
test('both are saved whole; an older game gets a neighbour; the same orders give the same two cities', () => {
  const s = pair(); run(s, 500); agree(s, river(s)!); const t = load(save(s)); run(s, 700); run(t, 700); assert.equal(save(s), save(t));
  const o = JSON.parse(save(newWorld(3))); for (const k of ['rival', 'pact', 'convoys', 'pass', 'archive']) delete o[k]; o.tick = DAY * 9 + 300; const q = load(JSON.stringify(o)); assert.equal(Math.floor(q.rival!.tick / DAY), 9); assert.ok(!known(q)); run(q, 60);
});
test('every page of the archive and every note can turn up', () => { for (const n of [...ARCHIVE, ...NOTES]) { const s = newWorld(1); for (const q of [...ARCHIVE, ...NOTES]) if (q.on === n.on) mark(s, n.on.endsWith(':') ? `${n.on}quota` : n.on, 'x'); assert.ok(s.archive.includes(n.id) || s.notes.includes(n.id), n.id); } assert.equal(RIVAL.name, 'Cabecera'); });
