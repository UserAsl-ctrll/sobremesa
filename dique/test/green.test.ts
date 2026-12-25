/** The dead land, how it comes back, and the company that would rather own it. */
import test from 'node:test';
import assert from 'node:assert/strict';
import { ABROAD, DAY, N } from '../src/sim/data.ts';
import { cannotCopy, company, copy, hire, priceOf, sell } from '../src/sim/corp.ts';
import { grow } from '../src/sim/green.ts';
import { nextSize } from '../src/sim/hydro.ts';
import { begin, lay, load, save, step } from '../src/sim/sim.ts';
import { total, type State } from '../src/sim/state.ts';
import { CHAPTERS, FACTIONS, GOAL, RENTED, grows, life, share } from '../src/sim/valley.ts';
import { newWorld } from '../src/sim/world.ts';

const calm = (seed = 7): State => { const s = newWorld(seed); s.autoWaves = false; s.prowl = s.news = 1e9; return s; };
const beats = (s: State, n: number) => { for (let k = 0; k < n; k++) { s.tick += 60; grow(s); } return s; };
const partner = (s: State) => { s.corp = { met: 0, deals: [], sour: 0, miss: 0, offer: 0, asked: false }; s.treasury = 5000; return s; };

test('the world starts green inside the wall and dead outside', () => {
  for (const k of [1, 7, 21]) { const s = newWorld(k); assert.ok(s.green > 0.08 && s.green < 0.2, String(s.green)); let ash = 0, all = 0; for (let y = 90; y < 110; y++) for (let x = 20; x < 60; x++) if (grows(s, y * N + x)) { all++; if (life(s, y * N + x) < 2) ash++; } assert.ok(ash > all * 0.9); }
});
test('green spreads to its neighbours, faster in spring than in winter', () => {
  const a = calm(), b = calm(); b.tick += DAY * 18; const was = a.green; beats(a, 40); beats(b, 40); assert.ok(a.green > was + 0.01); assert.ok(a.green - was > (b.green - was) * 2);
});
test('spilled sludge and generator smoke slow it down', () => { const a = calm(), b = calm(); b.spill = b.tick + DAY; b.grid.burn = 1; beats(a, 20); beats(b, 20); assert.ok(b.green < a.green); });
test('someone walks out, uses biomass and leaves a patch of life', () => {
  const s = begin(7); s.autoWaves = false; s.prowl = s.news = 1e9; s.tend = false; let i = -1; for (let k = 78 * N + 50; k < 90 * N && i < 0; k++) if (life(s, k) < 2 && !lay(s, 'plant', k, 1)) i = k;
  assert.ok(i > 0); const was = total(s, 'biomass'), made = s.made.biomass ?? 0; for (let k = 0; k < DAY && s.works.length; k++) step(s); assert.equal(s.works.length, 0); assert.ok(life(s, i) >= 3); assert.ok(s.used.biomass! >= 2 && was + (s.made.biomass ?? 0) - made > total(s, 'biomass'));
});
test('nothing is planted on roads, water or land that belongs to others', () => { const s = calm(); assert.notEqual(lay(s, 'plant', s.road.findIndex((v) => v > 0), 1), ''); assert.notEqual(lay(s, 'plant', 64 * N + ABROAD + 5, 1), ''); });
test('a green valley gets smaller floods', () => { const s = calm(), was = nextSize(s); s.green = GOAL; assert.ok(nextSize(s) < was * 0.65); });
test('chapters turn once, in order, and the last one is the goal', () => {
  const s = calm(); assert.equal(CHAPTERS.at(-1)!.at, GOAL); for (let i = 0; i < N * N; i++) if (grows(s, i)) s.life[i] = 4; for (let k = 0; k < 8; k++) beats(s, 1); assert.equal(s.chapter, CHAPTERS.length - 1); assert.equal(s.chron.filter((q) => q.tag.startsWith('chapter:')).length, CHAPTERS.length - 1);
});
test('Meridiano appears when there is something to buy, and its bill grows', () => { const s = calm(); company(s); assert.equal(s.corp, null); s.chapter = 1; company(s); assert.ok(s.corp); s.treasury = 1000; assert.equal(hire(s, 'grid'), ''); const p = priceOf(s, 'grid'); s.tick += DAY * 10; assert.ok(priceOf(s, 'grid') > p); });
test('rented green does not count, and dies the day it is not paid', () => {
  const s = partner(calm()); hire(s, 'seed'); const was = share(s); company(s); assert.ok(share(s, true) > 0); assert.equal(share(s), was);
  s.treasury = 0; company(s); assert.ok(s.corp!.deals.length); company(s); assert.equal(s.corp!.deals.length, 0); assert.equal(share(s, true), 0); assert.ok(s.chron.some((q) => q.tag === 'corp:wither' && q.why));
});
test('copying the seed needs a friend, and then all of it is yours', () => {
  const s = partner(calm()); assert.notEqual(cannotCopy(s), ''); hire(s, 'seed'); hire(s, 'grid'); company(s); assert.match(copy(s), /Hace falta alguien/); s.towns[0].trust = 100; const b = s.buildings.find((q) => q.kind === 'warehouse')!; b.stock.parts = 20; b.stock.medkits = 5;
  const hired = share(s, true), mine = share(s), parts = total(s, 'parts'); assert.equal(copy(s), ''); assert.ok(s.free); assert.ok(Math.abs(parts - 8 - total(s, 'parts')) < 1e-6); assert.equal(share(s, true), 0); assert.ok(Math.abs(share(s) - hired - mine) < 1e-9); assert.equal(s.corp!.deals.length, 0); assert.match(hire(s, 'grid'), /No te venden/);
});
test('selling the valley pays, and takes the outside away', () => { const s = partner(calm()); s.corp!.offer = s.tick + 10; const was = share(s), cash = s.treasury; beats(s, 30); sell(s, true); assert.ok(s.treasury > cash); assert.ok(share(s) <= was + 0.02 && share(s, true) > 0); assert.ok(s.life.some((v) => v >= RENTED)); });
test('it all survives being saved, and an old game wakes up with its land', () => {
  const s = partner(calm()); hire(s, 'seed'); beats(s, 5); company(s); const t = load(save(s)); assert.deepEqual(t.life, s.life); assert.deepEqual(t.corp, s.corp); beats(s, 5); beats(t, 5); assert.deepEqual(t.life, s.life);
  const o = JSON.parse(save(calm())); for (const k of ['life', 'green', 'chapter', 'tend', 'free', 'corp']) delete o[k]; o.buildings = o.buildings.filter((q: { kind: string }) => q.kind !== 'platform'); const w = load(JSON.stringify(o)); assert.ok(w.green > 0.08); assert.equal(w.corp, null); assert.ok(w.buildings.some((q) => q.kind === 'platform')); for (let k = 0; k < 200; k++) step(w);
});
test('everyone in the story exists in the game', () => { const s = calm(); for (const f of FACTIONS) if (!['dique', 'rival', 'corp'].includes(f.id)) assert.ok(s.towns.some((t) => t.kind === f.id), f.id); });
