import { test } from 'node:test';
import assert from 'node:assert/strict';
import { RES } from '../src/sim/data.ts';
import { tips } from '../src/sim/advisor.ts';
import { needs } from '../src/sim/economy.ts';
import { launch } from '../src/sim/threat.ts';
import { load, save, step } from '../src/sim/sim.ts';
import { spread } from '../src/sim/path.ts';
import { FAR, aim, districts, left, roams, serveFirst, sip, starved, supplies } from '../src/sim/supply.ts';
import { at, has, total, type State } from '../src/sim/state.ts';
import { newWorld } from '../src/sim/world.ts';

const run = (s: State, n: number) => { for (let k = 0; k < n; k++) step(s); return s; };
const calm = (seed = 7) => { const s = newWorld(seed); s.autoWaves = false; s.prowl = 1e9; return s; };
const shop = (s: State, k = 'market') => s.buildings.find((b) => b.kind === k && b.tier > 0)!;

test('everyone belongs to the shop with the shortest walk, not the closest in a straight line', () => {
  const s = calm(), r = districts(s); assert.equal(r.list.reduce((n, d) => n + d.n, 0) + r.lone.reduce((n, d) => n + d.n, 0), s.citizens.length); assert.ok(r.list.length >= 2);
  const m = shop(s), j = at(m.x - 6, m.y), was = spread(s, [m]).t[j]; assert.equal(spread(s, [m]).t[at(m.x - 1, m.y)], 0); assert.ok(was > 10);
  // A wall in between makes the way longer.
  for (let y = m.y - 8; y < m.y + 10; y++) { const k = at(m.x - 3, y); if (!s.gate[k]) { s.wall[k] = 1; s.wallHp[k] = 200; } }
  const now = spread(s, [m]).t[j]; assert.ok(now < 0 || now > was * 1.5, `${was} ${now}`);
});
test('a shop with more people asks for more, and the one you choose goes before any other', () => {
  const s = calm(), m = shop(s), d = shop(s, 'depot'); m.folk = 2; d.folk = 22; assert.ok(aim(s, d) > aim(s, m)); m.stock.water = d.stock.water = 1;
  const urg = (id: number) => needs(s).find((q) => q.b.id === id && q.res === 'water')!.urg;
  assert.ok(urg(d.id) > urg(m.id)); serveFirst(s, m.id); assert.ok(urg(m.id) > urg(d.id) + 0.5); serveFirst(s, m.id); assert.equal(s.first, 0);
});
test('once it is full, haulers go back to their usual round', () => {
  const s = calm(), m = shop(s); serveFirst(s, m.id); m.stock.water = 1; supplies(s); assert.equal(s.first, m.id); m.stock.water = 48; m.stock.meals = 48; supplies(s); assert.equal(s.first, 0);
});
test('serving it first really gets it filled sooner', () => {
  // Everyone is short at once, and the one that is chosen is the one with the fewest people.
  const water = (first: boolean) => [3, 4, 5].reduce((n, seed) => { const s = calm(seed); run(s, 300); for (const b of s.buildings) if (b.kind !== 'pump') b.stock.water = b.kind === 'purifier' ? 40 : 0; const m = shop(s); m.folk = 1; if (first) serveFirst(s, m.id); for (let k = 0; k < 160; k++) { step(s); n += has(m.stock, 'water'); } return n; }, 0);
  const [yes, no] = [water(true), water(false)]; assert.ok(yes > no * 1.1, `${yes} ${no}`);
});
test('the advice names the shop that is running out, and one touch solves it', () => {
  const s = calm(); run(s, 700); const d = districts(s).list.find((q) => q.n >= 3)!; d.b.stock.water = 0; for (const c of [...s.citizens, ...s.carts]) c.task = null; s.tick += 60; shop(s, 'purifier').stock.water = 80;
  assert.equal(starved(s)?.b.id, d.b.id); assert.ok(left(starved(s)!) < 0.1); const t = tips(s).find((q) => q.order === 'first')!; assert.equal(t.see, d.b.id); s.first = d.b.id; assert.ok(!tips(s).some((q) => q.order === 'first'));
});
test('whoever lives far takes water and food along, and uses it on the way', () => {
  const s = calm(), c = s.citizens[0], m = shop(s); m.stock.water = m.stock.meals = 30; c.away = FAR + 50; assert.ok(roams(s, c)); c.cash = 90; c.x = m.x - 1; c.y = m.y; c.path = []; c.act = 'drink'; c.target = m.id; c.thirst = 80; c.hunger = 60; step(s);
  assert.equal(c.flask, 2); assert.equal(c.snack, 2); assert.ok(c.thirst < 40 && c.thirst > 5); c.thirst = 80; sip(c); assert.equal(c.flask, 1); assert.ok(c.thirst < 20);
});
test('nobody empties a shop to fill their pockets', () => {
  const s = calm(), c = s.citizens[0], m = shop(s); m.stock.water = 6; m.stock.meals = 0; c.away = 900; c.cash = 90; c.x = m.x - 1; c.y = m.y; c.path = []; c.act = 'drink'; c.target = m.id; c.thirst = 60; step(s); assert.ok(!c.flask);
});
test('hiding from an attack does not mean dying of thirst', () => {
  const act = (thirst: number) => {
    const s = calm(); run(s, 5); launch(s, 2, 0); const c = s.citizens.find((q) => q.job !== 'guard')!, seen = new Set<string>();
    for (let k = 0; k < 24; k++) { Object.assign(c, { path: [], act: 'idle', carry: null, wait: 0, cash: 50, sick: 0, thirst, hunger: 0, fatigue: 0 }); s.foes[0].x = c.x + 4; s.foes[0].y = c.y; s.foes[0].hp = 500; step(s); seen.add(c.act); } return seen;
  };
  assert.ok(act(50).has('flee')); assert.ok(act(92).has('drink') && !act(92).has('flee'));
});
test('the books still balance, and it goes on the same after saving', () => {
  const s = calm(5); run(s, 700); s.first = shop(s).id; const t = load(save(s)); run(s, 500); run(t, 500); assert.equal(save(t), save(s));
  for (const r of RES) assert.ok(Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)) < 1e-3, r);
});
test('old games open', () => { const o = JSON.parse(save(calm())); delete o.first; run(load(JSON.stringify(o)), 200); });
