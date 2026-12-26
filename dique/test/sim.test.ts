import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DAY, KIND, RES, WALLS, type Kind } from '../src/sim/data.ts';
import { GAPS, newWorld, cannotPlace } from '../src/sim/world.ts';
import { build, downgrade, lay, load, requisition, salvage, save, setGate, step, upgrade } from '../src/sim/sim.ts';
import { at, cashTotal, has, isWater, total, D, type State } from '../src/sim/state.ts';
import { route } from '../src/sim/path.ts';
import { launch, threat, useThreat } from '../src/sim/threat.ts';
import { synthetic } from './dummies.ts';
import { disperse, listen, remember } from '../src/sim/society.ts';

const run = (s: State, n: number) => { for (let k = 0; k < n; k++) step(s); return s; };
/** Closes the gaps and every gate, so whoever comes has to break in. */
const seal = (s: State, t: number) => { for (const i of GAPS) { s.wall[i] = t; s.wallHp[i] = WALLS[t].hp; } for (let i = 0; i < s.gate.length; i++) if (s.gate[i]) setGate(s, i, 4); };
const books = (s: State) => { for (const r of RES) assert.ok(Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)) < 1e-4, `${r}: hay ${total(s, r)}, hecho ${has(s.made, r)}, usado ${has(s.used, r)}`); assert.ok(Math.abs(cashTotal(s) - s.cashIn) < 1e-4, 'el dinero no cuadra'); };

test('the outpost starts alive and whole, with any seed', () => {
  for (let seed = 1; seed <= 25; seed++) {
    const s = newWorld(seed);
    assert.equal(s.citizens.length, 28); assert.ok(s.carts.length === 2 && s.barges.length === 1);
    const camp = s.buildings.find((b) => b.kind === 'quarry')!;
    assert.ok(route(s, 62, 58, camp.x, camp.y, 2, 2), `semilla ${seed}: no se llega a la cantera`);
    const d = s.buildings.filter((b) => b.kind === 'dock'); assert.ok(route(s, s.barges[0].x, s.barges[0].y, d[0].x, d[0].y, 2, 2, 'boat'), `semilla ${seed}: el canal está cortado`);
    for (const v of synthetic.spawnVectors(s, '')) assert.ok(route(s, v.x, v.y, 58, 54, 3, 3, 'foe'), `semilla ${seed}: nadie puede llegar desde ${v.x},${v.y}`);
    books(s);
  }
});
test('nothing appears or vanishes: goods and money add up, whatever the player does', () => {
  const s = newWorld(3), kinds = Object.keys(KIND) as Kind[];
  for (let k = 0; k < 60; k++) {
    run(s, 100);
    const b = s.buildings[(k * 7) % s.buildings.length];
    if (k % 5 === 0) upgrade(s, b);
    if (k % 9 === 4) downgrade(s, b);
    if (k % 11 === 6) salvage(s, b);
    if (k % 13 === 5) requisition(s, b);
    if (k % 6 === 2) for (let x = 48; x < 90; x++) if (!build(s, kinds[k % kinds.length], x, 66 + (k % 8))) break;
    if (k % 7 === 1) for (let x = 50; x < 60; x++) lay(s, (['wall', 'road', 'gate', 'raze'] as const)[k % 4], at(x, 72), 2);
    if (k === 20 || k === 45) launch(s, 12);
    if (k % 17 === 3) { listen(s); disperse(s); }
    books(s);
  }
});
test('left alone it holds its first days; by day 25 it is in trouble', () => {
  let alive = 0, hurt = 0;
  for (const seed of [2, 7, 9, 21]) { const s = run(newWorld(seed), DAY * 5); alive += +(s.citizens.length >= 26 && s.legitimacy > 60); run(s, DAY * 20); hurt += +(s.dead > 0 || s.unrest.stage > 0); }
  assert.ok(alive >= 4, `solo ${alive} de 4 llegan bien al día 6`); assert.ok(hurt >= 3, `${hurt} de 4 sufren si nadie manda`);
});
test('a closed gate stops people and an open one does not; a bridge crosses the canal', () => {
  const s = newWorld(6); for (const i of GAPS) { s.wall[i] = 2; s.wallHp[i] = WALLS[2].hp; }
  const out = () => route(s, 62, 70, 62, 80, 1, 1); assert.ok(out()); setGate(s, at(62, 74), 4); assert.equal(out(), null);
  assert.ok(isWater(s, at(62, 52)) && route(s, 62, 56, 62, 47, 1, 1)!.some((i) => s.road[i] === 4));
});
test('the sluice decides the summer: shut keeps water, open runs dry', () => {
  const at6 = (v: 0 | 2) => { const s = newWorld(3); s.autoWaves = false; s.seasonShift = 1; s.canal.gate[0] = v; return run(s, DAY * 1.6); };
  const shut = at6(0), open = at6(2); assert.ok(shut.canal.level[0] > 60 && open.canal.level[0] < 10, `${shut.canal.level[0]} y ${open.canal.level[0]}`);
});
test('a stronger wall holds longer, and any adapter can attack', () => {
  const holds = (t: number) => {
    const s = newWorld(2); s.autoWaves = false; s.buildings.filter((b) => b.kind === 'tower').forEach((b) => { b.mode = 'pause'; b.stock = {}; }); s.crew.guard = 0;
    for (let i = 0; i < s.wall.length; i++) if (s.wall[i]) { s.wall[i] = t; s.wallHp[i] = WALLS[t].hp; }
    seal(s, t); launch(s, 14, 0); let k = 0; while (k < 1100 && !(s.wave?.breaches)) { step(s); k++; } return k;
  };
  const old = threat(); useThreat(synthetic); const weak = holds(1), strong = holds(3); assert.ok(strong > weak + 60, `${weak} y ${strong}`);
  let hits = 0;
  useThreat({ ...synthetic, id: 'propio', compose: (n) => Array(n).fill('WallBreaker'), onImpact: () => { hits++; } });
  const s = newWorld(2); seal(s, 2); launch(s, 6, 0); run(s, 900); useThreat(old); assert.ok(hits > 0);
});
test('one second at 5x costs well under a frame budget', () => {
  const s = run(newWorld(1), 600), t = performance.now(); run(s, 1000); const ms = (performance.now() - t) / 1000; assert.ok(ms < 3, `${ms.toFixed(2)} ms por paso`); void D;
});
