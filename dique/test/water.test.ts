import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DAY, WALLS } from '../src/sim/data.ts';
import { surge } from '../src/sim/flood.ts';
import { REACH, basin, millOf, outlook, pools, reachOf } from '../src/sim/hydro.ts';
import { tips } from '../src/sim/advisor.ts';
import { build, load, rebridge, save, shutAll, step } from '../src/sim/sim.ts';
import { FERTILE, at, isWater, type State } from '../src/sim/state.ts';
import { cannotPlace, newWorld } from '../src/sim/world.ts';

const run = (s: State, n: number) => { for (let k = 0; k < n; k++) step(s); return s; };
const calm = (seed = 7) => { const s = newWorld(seed); s.autoWaves = false; return s; };
/** A surge from start to end, with the sluices in one position. Says how many tiles got wet at once. */
const flood = (s: State, g: 0 | 1 | 2, size: number) => { s.canal.gate = [g, g, g, g]; surge(s, 0.4, size); let most = 0; for (let k = 0; k < DAY * 1.2; k++) { step(s); most = Math.max(most, pools(s).length); } return most; };

test('the canal falls in four basins, in any world', () => {
  for (let seed = 1; seed <= 25; seed++) { const s = newWorld(seed), n = [0, 0, 0, 0]; for (let i = 0; i < s.ground.length; i++) if (reachOf(s, i) >= 0) n[reachOf(s, i)]++; assert.ok(n.every((v) => v >= 30), `semilla ${seed}: ${n}`); for (const [r, q] of REACH.entries()) assert.equal(reachOf(s, at(q.edge, 52)), r); }
});
test('a shut sluice fills its own basin and leaves the next one low', () => {
  const s = calm(); s.canal.gate = [1, 0, 1, 1]; run(s, DAY); assert.ok(s.canal.level[1] > 95 && s.canal.level[2] < 35, s.canal.level.join());
});
test('the same surge wets more the more the sluices are shut', () => {
  const [shut, half, open] = [0, 1, 2].map((g) => flood(calm(), g as 0, 525)); assert.ok(shut > half && half > open * 1.5, `${shut}, ${half}, ${open}`);
});
test('loose water runs downhill and dries', () => {
  const s = calm(); s.flood[at(60, 47)] = 1; run(s, 80); const l = pools(s); assert.ok(l.length > 5); assert.ok(l.every((i) => s.elev[i] <= s.elev[at(60, 47)])); run(s, DAY); assert.equal(s.flood[at(60, 47)], 0);
});
test('a wall along the bank keeps the water out', () => {
  const wet = (dike: boolean) => {
    const s = calm(); if (dike) for (let x = 20; x < 80; x++) for (let y = 40; y < 64; y++) { const i = at(x, y); if (!isWater(s, i) && [at(x, y - 1), at(x, y + 1), at(x - 1, y)].some((j) => reachOf(s, j) >= 0)) { s.wall[i] = 2; s.wallHp[i] = WALLS[2].hp; } }
    return flood(s, 1, 700);
  };
  const bare = wet(false), dike = wet(true); assert.ok(bare > 200 && dike < bare * 0.1, `${bare} sin dique, ${dike} con él`);
});
test('the outlook tells beforehand what gets wet, and changes nothing', () => {
  const s = calm(), was = save(s); outlook(s); assert.equal(save(s), was);
  surge(s, 0.4, 700); const o = outlook(s), hp = new Map(s.buildings.map((b) => [b.id, b.hp])); assert.ok(o.hit.length > 5);
  assert.equal(tips(s)[0].order, 'spill');
  run(s, DAY * 1.1); const hurt = s.buildings.filter((b) => (hp.get(b.id) ?? 0) - b.hp > 14).map((b) => b.id); assert.ok(hurt.length > 3); assert.ok(hurt.filter((id) => o.hit.includes(id)).length >= hurt.length * 0.7, `${hurt} frente a ${o.hit}`);
});
test('a flooded house is remembered, and the field it covers turns good', () => {
  const s = calm(); flood(s, 0, 900); assert.ok(s.citizens.some((c) => c.memory.some((m) => m.kind === 'flood'))); const before = newWorld(7).ground; assert.ok(s.ground.some((g, i) => g === FERTILE && before[i] === 0));
});
test('a bridge goes with a high canal and comes back when asked', () => {
  const s = calm(); s.canal.level[2] = 145; for (let k = 0; k < 900 && !s.canal.broken.length; k++) { s.canal.level[2] = 145; step(s); }
  assert.ok(s.canal.broken.length >= 3); assert.ok(tips(s).some((t) => t.order === 'bridge')); s.canal.level[2] = 60; s.canal.gate = [2, 2, 2, 2]; rebridge(s);
  for (const b of s.buildings) if (b.kind === 'command') { b.stock.concrete = (b.stock.concrete ?? 0) + 40; } run(s, DAY); assert.ok(s.canal.broken.every((i) => s.road[i] === 4));
});
test('a mill turns with what runs by, and two on a basin share it', () => {
  const s = calm(); const put = () => { for (let x = 45; x < 55; x++) if (!build(s, 'mill', x, 49)) { const b = s.buildings.at(-1)!; b.tier = 2; b.site = null; return b; } throw new Error('no cabe'); };
  assert.ok(build(s, 'mill', 60, 62)); const a = put(); run(s, 60); const one = millOf(s, a); assert.ok(basin(s, a) === 1 && one > 0.5); put(); assert.ok(millOf(s, a) < one * 0.75);
});
test('water loose on the ground is saved, and old games open', () => {
  const s = calm(); flood(s, 1, 700); surge(s); run(s, 100); const t = load(save(s)); run(s, 300); run(t, 300); assert.ok(save(s) === save(t), 'la partida cargada sigue otro camino');
  const old = JSON.parse(save(calm())); delete old.canal; delete old.flood; delete old.surge; delete old.surges; old.pond = 40; old.sluice = 0; const q = load(JSON.stringify(old)); run(q, 50); assert.equal(q.canal.gate[0], 0); assert.ok(q.canal.level[0] > 38 && q.canal.level[0] < 45);
});
test('a house never blocks a street, a corner or a neighbour\'s door', () => {
  const s = calm(), road = s.road.findIndex((r, i) => r === 1 && !isWater(s, i) && i % 128 > 46 && i % 128 < 80); assert.equal(cannotPlace(s, 'battery', road % 128, (road / 128) | 0), 'Taparía la calle');
  // Any flat empty yard will do.
  const flat = (x: number, y: number) => { for (let v = y - 3; v < y + 4; v++) for (let u = x - 3; u < x + 4; u++) if (s.elev[at(u, v)] !== s.elev[at(x, y)] || isWater(s, at(u, v)) || s.wall[at(u, v)] || s.gate[at(u, v)] || s.buildings.some((b) => u >= b.x && u < b.x + b.w && v >= b.y && v < b.y + b.h)) return false; return true; };
  let x = 0, y = 0; for (let v = 40; v < 90 && !x; v++) for (let u = 44; u < 90 && !x; u++) if (flat(u, v)) { x = u; y = v; }
  assert.ok(x); for (let v = y - 3; v < y + 4; v++) for (let u = x - 3; u < x + 4; u++) { const i = at(u, v); s.road[i] = 0; s.tree[i] = 0; }
  // Three sides shut: the fourth would leave a one-tile hole.
  for (const [u, v] of [[x - 1, y], [x + 1, y], [x, y - 1]]) assert.equal(build(s, 'battery', u, v), '');
  assert.equal(cannotPlace(s, 'battery', x, y + 1), 'No dejaría pasar a la gente');
});
test('gates shut in a hurry open again when the danger is over', () => {
  const s = calm(); const was = [...s.gate]; shutAll(s); assert.ok(s.gate.every((g, i) => !was[i] || g === 4)); run(s, 40); assert.deepEqual([...s.gate], was);
});
test('a sluice shut to save water is not forgotten: with plenty behind it, the advice is to let some down', () => {
  const s = calm(); s.surge = null; s.canal.level = [20, 10, 10, 10]; assert.equal(tips(s).find((t) => t.order?.startsWith('hold'))?.order, 'hold0');
  s.canal.gate[0] = 0; assert.ok(!tips(s).some((t) => t.order?.startsWith('free')), 'todavía no hay agua que soltar');
  s.canal.level = [90, 10, 10, 10]; const t = tips(s).find((q) => q.order?.startsWith('free'))!; assert.equal(t.order, 'free0'); assert.equal(t.do, 'Abrir a medias');
  s.canal.gate[0] = 1; assert.ok(!tips(s).some((q) => q.order?.startsWith('free')));
});
