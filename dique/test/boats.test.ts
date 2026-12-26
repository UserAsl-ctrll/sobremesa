import test from 'node:test';
import assert from 'node:assert/strict';
import { fleet, load, save, step } from '../src/sim/sim.ts';
import { cannotPlace, newWorld, place } from '../src/sim/world.ts';
import { get, has, total, unregister, type Building, type State } from '../src/sim/state.ts';
import { DAY } from '../src/sim/data.ts';
import { HOLD, addStop, boats, dockName, docks, doing, dropStop, ferry, laden, share, toggleGood, waiting } from '../src/sim/boats.ts';
import { feeds, pile, spare } from '../src/sim/economy.ts';
import { tips } from '../src/sim/advisor.ts';

const calm = (seed = 7) => { const s = newWorld(seed); s.autoWaves = false; return s; };
const run = (s: State, n: number) => { for (let k = 0; k < n; k++) step(s); };
/** Only the barges move: nobody touches the docks. */
const sail = (s: State, n: number, see: () => void = () => {}) => { for (let k = 0; k < n; k++) { s.tick++; boats(s); see(); } };
const canalDock = (s: State): Building => { for (let y = 48; y < 58; y++) for (let x = 68; x < 78; x++) if (!cannotPlace(s, 'dock', x, y)) return place(s, 'dock', x, y, 2); throw new Error('sin sitio'); };

test('a round of three docks leaves something at each and loses nothing', () => {
  const s = calm(), g = s.barges[0], [home, far] = docks(s), up = canalDock(s); addStop(g, up.id);
  for (const b of [home, far, up]) b.stock = {}; far.stock.stone = 50;
  let up1 = 0, home1 = 0; sail(s, DAY * 3, () => { assert.equal(has(home.stock, 'stone') + has(far.stock, 'stone') + has(up.stock, 'stone') + has(g.cargo, 'stone'), 50); assert.ok(laden(g) <= HOLD); up1 = has(up.stock, 'stone'); home1 = has(home.stock, 'stone'); });
  assert.equal(up1, 25); assert.equal(home1, 25);
});
test('what a stop picks up is what goes on board', () => {
  const s = calm(), g = s.barges[0], far = get(s, g.stops[0].dock)!; far.stock = { stone: 30, ore: 30 };
  toggleGood(g, 0, 'ore'); assert.ok(!g.stops[0].take.includes('ore')); sail(s, DAY / 2); assert.equal(has(far.stock, 'ore'), 30); assert.ok(has(far.stock, 'stone') < 30);
  assert.equal(toggleGood(g, 0, 'ore'), ''); assert.notEqual(toggleGood(g, 1, 'stone'), '', 'nadie se quedaría la piedra');
});
test('the share is even for the stops ahead', () => {
  const g = { ...calm().barges[0], stops: [{ dock: 1, take: ['water' as const] }, { dock: 2, take: [] }, { dock: 3, take: [] }], at: 1, cargo: { water: 21 } };
  assert.deepEqual(share(calm(), g), { water: 11 }); assert.deepEqual(share(calm(), { ...g, at: 2 }), { water: 21 }); assert.deepEqual(share(calm(), { ...g, at: 0 }), {});
});
test('one berth, a queue, and first come first served', () => {
  const s = calm(), home = s.buildings.find((b) => b.kind === 'command')!; Object.assign(home.stock, { parts: 60, scrap: 80 });
  assert.equal(fleet(s, 'barge'), ''); assert.equal(fleet(s, 'barge'), ''); const d = docks(s); d[0].tier = d[1].tier = 1; let most = 0; const served: number[] = [];
  sail(s, DAY * 2, () => { for (const b of d) { const tied = s.barges.filter((g) => g.phase === 'dock' && g.stops[g.at].dock === b.id); assert.ok(tied.length <= 1); most = Math.max(most, waiting(s, b)); for (const g of tied) if (b === d[0] && served[served.length - 1] !== g.id) served.push(g.id); } });
  assert.ok(most >= 1, 'nadie espera'); assert.equal(new Set(served.slice(0, 3)).size, 3, 'alguna se cuela');
  d[1].tier = 3; d[1].stock = {}; let two = false; sail(s, DAY * 2, () => { two ||= s.barges.filter((g) => g.phase === 'dock' && g.stops[g.at].dock === d[1].id).length === 2; }); assert.ok(two, 'el muelle reforzado admite dos');
});
test('a sluice is a lock: it costs water, and wide open it lets nobody through', () => {
  const s = calm(), g = s.barges[0], up = canalDock(s); assert.ok(tips(s).some((t) => t.order === 'stop' && t.see === up.id)); addStop(g, up.id); assert.ok(!tips(s).some((t) => t.order === 'stop')); assert.notEqual(addStop(g, up.id), ''); dropStop(g, 1);
  s.canal.gate = [1, 1, 1, 2]; sail(s, DAY); assert.equal(g.stuck, 'open'); assert.ok(tips(s).some((t) => t.id.startsWith('held') && t.panel === 'canal'));
  s.canal.gate[3] = 0; const low = s.canal.level[3]; let locked = false, there = false; sail(s, DAY / 2, () => { locked ||= g.phase === 'lock'; there ||= g.phase === 'dock' && g.stops[g.at].dock === up.id; });
  assert.ok(locked && s.canal.level[3] < low); assert.ok(there, doing(s, g));
  assert.match(dockName(s, up), /tramo/);
});
test('water and meals go to the beach by barge, and people buy them at the dock', () => {
  const s = calm(), g = s.barges[0], [home, far] = docks(s); assert.equal(ferry(s, g), ''); assert.ok(feeds(s, far, 'water') && !feeds(s, home, 'water')); assert.equal(spare(s, home, 'water'), 0); const few = pile(s, far, 'water'), hut = s.buildings.find((b) => b.kind === 'habitat' && b.y > 90)!; for (const c of s.citizens.slice(0, 9)) c.home = hut.id; assert.ok(pile(s, far, 'water') > few, 'no lleva más donde vive más gente');
  for (let k = 0; k < DAY * 4 && has(far.stock, 'water') < 5; k++) step(s); assert.ok(has(far.stock, 'water') >= 5, 'no llega agua');
  far.stock.meals = 10; const c = s.citizens[0]; Object.assign(c, { x: far.x, y: far.y - 1, path: [], act: 'drink', target: far.id, thirst: 95, hunger: 90, cash: 99 }); const cash = s.treasury; step(s); assert.ok(c.thirst <= 38, `sed ${c.thirst}`); assert.ok(s.treasury > cash, 'lo cobra la caja');
  ferry(s, g); assert.ok(!feeds(s, far, 'water'));
});
test('a barge out of service empties its hold, frees the berth and comes back when told', () => {
  const s = calm(), g = s.barges[0], [home, far] = docks(s); addStop(g, canalDock(s).id); g.cargo = { stone: 40 }; g.at = 1; g.on = false; home.stock = {};
  sail(s, DAY); assert.equal(laden(g), 0); assert.equal(has(home.stock, 'stone'), 40); assert.match(doing(s, g), /Parada/);
  g.on = true; far.stock.stone = 20; let back = false; sail(s, DAY, () => { back ||= g.phase === 'dock' && g.stops[g.at].dock === far.id; }); assert.ok(back);
});
test('a dock that goes takes its stop with it, and no goods vanish', () => {
  const s = calm(), g = s.barges[0], up = canalDock(s); addStop(g, up.id); run(s, 200); g.cargo = { stone: 9 }; const n = total(s, 'stone'); s.buildings = s.buildings.filter((b) => b !== up); unregister(s, up);
  sail(s, 60); assert.equal(g.stops.length, 2); assert.equal(total(s, 'stone'), n);
  for (const b of docks(s)) { s.buildings = s.buildings.filter((q) => q !== b); unregister(s, b); } sail(s, 60); assert.equal(g.stuck, 'route'); assert.equal(has(g.cargo, 'stone') > 0, true);
});
test('a barge saved with one dock at each end goes on with its cargo', () => {
  const s = calm(), o = JSON.parse(save(s)), d = docks(s); o.barges = [{ id: 900, x: 97, y: 80, path: [], face: 1, moving: false, cargo: { stone: 12 }, from: d[1].id, to: d[0].id, phase: 'go', wait: 0, on: true }];
  const t = load(JSON.stringify(o)); assert.equal(t.barges[0].stops.length, 2); assert.equal(t.barges[0].at, 1); d[0].stock = {}; t.buildings.find((b) => b.id === d[0].id)!.stock = {};
  sail(t, DAY / 2); assert.equal(has(get(t, d[0].id)!.stock, 'stone'), 12);
});
test('a game with a long round saves and goes on the same', () => {
  const s = calm(); addStop(s.barges[0], canalDock(s).id); ferry(s, s.barges[0]); run(s, 700); const t = load(save(s)); run(s, 500); run(t, 500); assert.equal(save(t), save(s));
});
test('nobody carries to the quarry dock what is already in town', () => {
  const s = calm(), far = docks(s)[1]; let own = 0; for (const b of s.buildings) if (b.y < 74) for (const r of ['scrap', 'biomass'] as const) if (b.kind === 'scrapyard' || b.kind === 'greenhouse') b.stock[r] = 60;
  for (let k = 0; k < DAY; k++) { step(s); for (const c of [...s.citizens, ...s.carts]) if (c.task?.to === far.id) { own++; assert.ok(get(s, c.task.from)!.y > 74, `sale de ${get(s, c.task.from)!.kind}`); } }
  assert.ok(own > 0, 'la cantera ya no usa el muelle');
});
