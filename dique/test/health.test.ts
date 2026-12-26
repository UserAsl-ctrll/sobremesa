import test from 'node:test';
import assert from 'node:assert/strict';
import { step } from '../src/sim/sim.ts';
import { cannotPlace, newWorld, place } from '../src/sim/world.ts';
import { D, get, type State } from '../src/sim/state.ts';
import { DAY } from '../src/sim/data.ts';
import { fall, fever, remedy } from '../src/sim/fever.ts';
import { light, narrow } from '../src/sim/economy.ts';
import { tips } from '../src/sim/advisor.ts';

const calm = (seed = 7) => { const s = newWorld(seed); s.autoWaves = false; return s; };
const run = (s: State, n: number) => { for (let k = 0; k < n; k++) step(s); };

test('whoever stands where a house goes up gets out and drinks', () => {
  const s = calm(), c = s.citizens[0]; let done = false;
  for (let y = 45; y < 70 && !done; y++) for (let x = 46; x < 80 && !done; x++) if (!cannotPlace(s, 'market', x, y)) { place(s, 'market', x, y); c.x = x + 1; c.y = y + 1; done = true; }
  assert.ok(done); Object.assign(c, { path: [], act: 'idle', task: null, carry: null, thirst: 90, hunger: 0, fatigue: 0, cash: 99 });
  run(s, DAY / 3); assert.equal(D(s).occ[Math.round(c.y) * 128 + Math.round(c.x)], 0); assert.ok(c.thirst < 70, `sed ${c.thirst}`);
});
test('one trip to the shop is enough', () => {
  const s = calm(), shop = s.buildings.find((b) => b.kind === 'market')!, c = s.citizens[0]; shop.stock.water = 20; shop.stock.meals = 20;
  Object.assign(c, { x: shop.x, y: shop.y + shop.h, path: [], act: 'drink', target: shop.id, thirst: 95, hunger: 90, cash: 99 });
  step(s); assert.ok(c.thirst <= 38 && c.hunger <= 38, `${c.thirst} ${c.hunger}`);
});
test('fever passes sooner in bed, and does not come back at once', () => {
  const s = calm(); run(s, 30); const [a, b] = s.citizens; for (const c of s.citizens) c.immune = 1e9;
  for (const c of [a, b]) { c.sick = 100; c.immune = 0; }
  for (let k = 0; k < DAY && a.sick > 0; k++) { step(s); const h = get(s, a.home)!; Object.assign(a, { act: 'rest', path: [], x: h.x, y: h.y + h.h, thirst: 0, hunger: 0, fatigue: 50 }); Object.assign(b, { act: 'idle', path: [], wait: 1e9, thirst: 0, hunger: 0, fatigue: 0 }); }
  assert.ok(a.sick < b.sick, `${a.sick} ${b.sick}`); while (a.sick > 0) step(s); assert.ok(a.immune > s.tick + DAY * 5);
});
test('it says where the fever comes from and what to do', () => {
  const s = calm(); s.spill = s.tick; for (const c of s.citizens.slice(0, 2)) fall(s, c, 'sludge'); assert.equal(fever(s)[0].why, 'sludge'); assert.equal(remedy(s).build, 'digester');
  s.spill = -9999; for (const c of s.citizens.slice(2, 8)) fall(s, c, 'near'); assert.equal(fever(s)[0].why, 'near'); assert.ok(tips(s).some((t) => t.id === 'fever' && t.order === 'ward'));
});
test('dark kitchens need light, not more kitchens; empty ones need hands', () => {
  const s = calm(); for (const b of s.buildings) { b.power = 1; b.staff = 1; if (b.kind === 'depot') b.stock.water = 99; if (b.kind === 'greenhouse') b.stock.biomass = 60; }
  const l = s.buildings.filter((b) => b.kind === 'bakery'); assert.equal(narrow(s, 'meals'), 'bakery');
  for (const b of l) b.power = 0.2; assert.equal(narrow(s, 'meals'), light(s));
  for (const b of l) { b.power = 1; b.staff = 0; } assert.equal(narrow(s, 'meals'), null);
});
test('a broken chain is told before it bites, and every death has a cause', () => {
  const s = calm(); s.buildings = s.buildings.filter((b) => b.kind !== 'quarry'); assert.ok(tips(s).some((t) => t.id === 'lostquarry' && t.build === 'quarry'));
  const c = s.citizens[0]; c.x = 62; c.y = 82; c.path = []; c.health = 0.1; c.thirst = 100; run(s, 60); assert.equal(s.died.thirst, 1); assert.equal(s.dead, 1);
});
test('nobody dies of thirst next to a full tank: with none for sale they drink where it is', () => {
  const s = calm(), p = s.buildings.find((b) => b.kind === 'purifier')!; let w = 0; for (const b of s.buildings) { w += b.stock.water ?? 0; if (b !== p) b.stock.water = 0; if (b.kind === 'pump') b.stock.rawWater = 0; } p.stock.water = w;
  for (const c of s.citizens) c.thirst = 97; run(s, 420); const dry = s.citizens.filter((c) => c.thirst > 85).length; assert.ok(dry < s.citizens.length / 3, `${dry} de ${s.citizens.length} siguen con sed`); assert.equal(s.dead, 0);
});
