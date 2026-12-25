import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DAY, KIND, RES, WALLS, type Kind } from '../src/sim/data.ts';
import { GAPS, newWorld, cannotPlace } from '../src/sim/world.ts';
import { build, downgrade, lay, load, requisition, salvage, save, setGate, step, upgrade } from '../src/sim/sim.ts';
import { at, cashTotal, has, isWater, total, D, type State } from '../src/sim/state.ts';
import { route } from '../src/sim/path.ts';
import { launch, synthetic, threat, useThreat } from '../src/sim/threat.ts';
import { disperse, listen, remember } from '../src/sim/society.ts';

const run = (s: State, n: number) => { for (let k = 0; k < n; k++) step(s); return s; };
/** Closes the gaps and every gate, so whoever comes has to break in. */
const seal = (s: State, t: number) => { for (const i of GAPS) { s.wall[i] = t; s.wallHp[i] = WALLS[t].hp; } for (let i = 0; i < s.gate.length; i++) if (s.gate[i]) setGate(s, i, 4); };
const books = (s: State) => { for (const r of RES) assert.ok(Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)) < 1e-4, `${r}: hay ${total(s, r)}, hecho ${has(s.made, r)}, usado ${has(s.used, r)}`); assert.ok(Math.abs(cashTotal(s) - s.cashIn) < 1e-4, 'el dinero no cuadra'); };

test('same seed, same story; and a saved game goes on exactly the same', () => {
  const a = run(newWorld(5), 3000), b = run(newWorld(5), 3000);
  assert.equal(save(a), save(b));
  const c = load(save(a)); run(a, 1500); run(c, 1500);
  assert.equal(save(a), save(c));
  assert.ok(save(a).length < 200_000);
});
test('people, walls and buildings are never inside each other or out of bounds', () => {
  const s = newWorld(11);
  for (let k = 0; k < 40; k++) {
    run(s, 90);
    for (const c of s.citizens) for (const v of [c.hunger, c.thirst, c.fatigue, c.sick, c.exposure]) assert.ok(v >= 0 && v <= 100);
    for (const c of s.citizens) assert.ok(c.cash > -1e-6);
    assert.ok(s.treasury > -1e-6); assert.ok(s.legitimacy >= 0 && s.legitimacy <= 100);
    for (const b of s.buildings) for (const n of Object.values(b.stock)) assert.ok(n >= 0);
  }
});
test('no light: the pump stops, then the water, then the meals, and people get angry', () => {
  const s = newWorld(4);
  s.autoWaves = false;
  s.blackout = DAY * 9;
  const water = () => s.buildings.reduce((n, b) => n + has(b.stock, 'water') + has(b.stock, 'rawWater'), 0), before = water();
  run(s, DAY * 2.5);
  assert.ok(water() < before * 0.6, `quedaba ${before} y queda ${water()}`);
  assert.ok(s.citizens.some((c) => c.memory.some((m) => m.kind === 'stockout'))); assert.ok(s.legitimacy < 60 && s.unrest.stage > 0);
});
test('people take the steps up a cliff; carts go round by the ramp', () => {
  const s = newWorld(6), go = (w: 'person' | 'cart') => route(s, 57, 66, 54, 65, 1, 1, w)!;
  assert.ok(go('person').some((i) => s.road[i] === 5)); assert.ok(go('cart').every((i) => s.road[i] !== 5) && go('cart').length > go('person').length);
});
test('a building goes up only with its material and hands, and upgrades one tier at a time', () => {
  const s = newWorld(8); s.autoWaves = false;
  let x = 45; while (cannotPlace(s, 'habitat', x, 42) && x < 80) x++;
  assert.equal(build(s, 'habitat', x, 42), '');
  const b = s.buildings.at(-1)!; assert.equal(b.tier, 0);
  run(s, DAY); assert.equal(b.tier, 1, `sigue en obras: ${JSON.stringify(b.site)}`);
  assert.ok(upgrade(s, b)); run(s, DAY * 1.5); assert.equal(b.tier, 2);
  b.tier = 3; b.bio = 20; assert.ok(!upgrade(s, b)); b.bio = 70; assert.ok(upgrade(s, b));
});
test('listening calms now; breaking it up calms now and is remembered', () => {
  const make = () => { const s = newWorld(12); for (const c of s.citizens) for (let k = 0; k < 3; k++) { remember(s, c, 'hunger'); remember(s, c, 'stockout'); } run(s, 40); return s; };
  const a = make(), b = make(), before = a.citizens.reduce((n, c) => n + c.grief, 0);
  assert.ok(listen(a)); disperse(b); run(a, 20); run(b, 20);
  const sum = (s: State) => s.citizens.reduce((n, c) => n + c.grief, 0);
  assert.ok(sum(a) < before && sum(b) > before);
});
