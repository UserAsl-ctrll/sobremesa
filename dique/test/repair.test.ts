/** After an attack: what fell is remembered, said and put back first. */
import test from 'node:test';
import assert from 'node:assert/strict';
import { DAY, KIND, RES, VITAL } from '../src/sim/data.ts';
import { tips } from '../src/sim/advisor.ts';
import { fell, holes, lacking, mend, price, raise, share, shaky, worst } from '../src/sim/repair.ts';
import { build, load, save, step } from '../src/sim/sim.ts';
import { hurtBuilding, launch, strike } from '../src/sim/threat.ts';
import { D, add, has, total, type State } from '../src/sim/state.ts';
import { newWorld } from '../src/sim/world.ts';

const quiet = (seed = 7): State => { const s = newWorld(seed); s.autoWaves = false; s.prowl = s.news = 1e9; return s; };
const run = (s: State, n: number) => { for (let i = 0; i < n; i++) step(s); return s; };
const books = (s: State) => { for (const r of RES) assert.ok(Math.abs(total(s, r) - (has(s.made, r) - has(s.used, r))) < 1e-3, `${r} no cuadra`); };
const one = (s: State, k: string) => s.buildings.find((b) => b.kind === k && b.tier > 0)!;
const knock = (s: State, k: string) => { const b = one(s, k), was = { x: b.x, y: b.y, tier: b.tier, turned: b.turned }; hurtBuilding(s, b, 1e6); return was; };

test('what falls is remembered as it was, and the notice says what is gone', () => {
  const s = quiet(), was = knock(s, 'pump'), f = s.fallen[0];
  assert.deepEqual({ x: f.x, y: f.y, tier: f.tier, turned: f.turned }, was); assert.ok(f.share > 0); assert.match(s.log[0].text, /^Cae la bomba\. /);
  const t = tips(s).find((q) => q.order === 'raise')!; assert.equal(t.fell, f.id); assert.match(t.do!, /^Levantarla primero$/);
});
test('it goes up again in the same place, as it was, before any other work', () => {
  const s = quiet(), b = one(s, 'pump'); b.tier = 3; const was = knock(s, 'pump'), f = s.fallen[0];
  build(s, 'habitat', 49, 60); assert.equal(raise(s, f.id), ''); assert.equal(s.fallen.length, 0);
  const n = s.buildings.at(-1)!; assert.equal(n.priority, 2); assert.equal(n.raised, true); let t = 0; while (n.site && t < DAY * 2) { step(s); t++; }
  assert.ok(!n.site, 'no se ha levantado en dos días'); assert.deepEqual({ x: n.x, y: n.y, tier: n.tier, turned: n.turned }, was); assert.equal(n.priority, 1); assert.equal(n.raised, undefined); books(s);
});
test('it costs half of all that was put into it, and never nothing', () => {
  const f = { id: 1, kind: 'pump' as const, x: 0, y: 0, w: 2, h: 2, turned: false, tier: 1, t: 0, share: 1 };
  assert.deepEqual(price(f), { concrete: 4, parts: 2 }); assert.ok(price({ ...f, tier: 3 }).parts! > 2);
  for (const k of ['turbine', 'habitat', 'solar', 'quarry'] as const) assert.ok(Object.values(price({ ...f, kind: k })).every((n) => n! >= 1) && Object.keys(price({ ...f, kind: k })).length, k);
});
test('what the city drinks and eats goes before anything else that fell', () => {
  const s = quiet(); for (const k of ['quarry', 'habitat', 'purifier']) knock(s, k);
  assert.equal(worst(s)[0].kind, 'purifier'); assert.ok(VITAL.includes(worst(s)[0].kind));
});
test('a share is a part of the whole', () => {
  const s = quiet(); for (const k of ['pump', 'purifier', 'habitat'] as const) assert.ok(Math.abs(s.buildings.filter((b) => b.kind === k && b.tier).reduce((n, b) => n + share(s, b), 0) - 1) < 1e-6, k);
});
test('nothing lands on the ruins, and building over them forgets them', () => {
  const s = quiet(), b = one(s, 'warehouse') ?? one(s, 'foundry'); add(b.stock, 'stone', 30); add(s.made, 'stone', 30); hurtBuilding(s, b, 1e6); const f = s.fallen[0];
  for (let y = f.y; y < f.y + f.h; y++) for (let x = f.x; x < f.x + f.w; x++) assert.equal(D(s).occ[y * 128 + x] ?? 0, 0); books(s);
  assert.equal(build(s, 'turbine', f.x, f.y), ''); assert.equal(s.fallen.length, 0);
});
test('not under attack; and if what it needs is nowhere, the notice says so', () => {
  const s = quiet(); knock(s, 'pump'); launch(s, 2); assert.match(raise(s, s.fallen[0].id), /ataque/); s.foes = [];
  assert.equal(raise(s, s.fallen[0].id), ''); const b = s.buildings.at(-1)!; for (const q of s.buildings) { const n = has(q.stock, 'parts'); if (n) { add(q.stock, 'parts', -n); add(s.used, 'parts', n); } } for (const c of [...s.citizens, ...s.carts]) if (c.carry?.res === 'parts') { add(s.used, 'parts', c.carry.n); c.carry = null; }
  assert.equal(lacking(s, b)?.r, 'parts'); assert.ok(tips(s).some((t) => /No se puede levantar la bomba: no quedan piezas/.test(t.text))); books(s);
});
test('broken stretches are closed again with one order, gates included', () => {
  const s = quiet(), i = [...s.wall].findIndex((w, k) => w > 0 && !s.gate[k]), g = [...s.gate].findIndex((w) => w > 0), was = s.wall[i];
  strike(s, i, 1e6); strike(s, g, 1e6); assert.equal(holes(s).length, 2); assert.ok(tips(s).some((t) => t.order === 'mend' && /Quedan 2 huecos/.test(t.text)));
  mend(s); assert.equal(holes(s).length, 0); assert.deepEqual(s.works.filter((w) => w.i === i || w.i === g).map((w) => [w.what, w.what === 'wall' ? w.tier : 0]).sort(), [['gate', 0], ['wall', was]]);
  strike(s, i + 1, 0); assert.ok(!tips(s).some((t) => t.order === 'mend')); run(s, DAY); books(s);
});
test('a machine about to fall is pointed at until someone puts it first', () => {
  const s = quiet(), b = one(s, 'purifier'); b.hp = b.maxHp * 0.3; assert.equal(shaky(s), b); assert.ok(tips(s).some((t) => t.order === 'pin' && t.see === b.id)); b.pin = true; assert.equal(shaky(s), undefined);
});
test('a raid that brought something down is not followed by a bigger one; the rest are', () => {
  const end = (hit: boolean) => { const s = quiet(); s.autoWaves = true; s.nextWave = 1e9; const was = s.waveSize; launch(s, 3); if (hit) knock(s, 'pump'); s.foes.forEach((f) => { f.hp = 0; }); step(s); assert.equal(s.wave, null); return s.waveSize - was; };
  assert.equal(end(true), 0); assert.ok(end(false) > 0);
});
test('unfinished works and loose material leave no ruins', () => { const s = quiet(); build(s, 'habitat', 49, 60); fell(s, s.buildings.at(-1)!); assert.equal(s.fallen.length, 0); });
test('it is saved, older games open, and the same orders give the same city', () => {
  const s = quiet(); knock(s, 'pump'); const t = load(save(s)); assert.deepEqual(t.fallen, s.fallen); raise(s, s.fallen[0].id); raise(t, t.fallen[0].id); run(s, 600); run(t, 600); assert.equal(save(s), save(t));
  const o = JSON.parse(save(quiet())); delete o.fallen; delete o.holes; const q = load(JSON.stringify(o)); assert.deepEqual([q.fallen, q.holes], [[], []]); run(q, 60);
  const far = JSON.parse(save(quiet())); for (const k of ['fallen', 'holes', 'towns', 'skiffs', 'raiders', 'prowl', 'front', 'harbor']) delete far[k];
  far.buildings = far.buildings.filter((b: { kind: string }) => !['wreck', 'lighthouse', 'fishery'].includes(b.kind)); const z = load(JSON.stringify(far)); assert.equal(z.towns.length, 3); run(z, 60);
});
test('everything that can fall has a name that reads well', () => { for (const k of ['pump', 'greenhouse', 'habitat', 'solar', 'foundry', 'warehouse', 'dock'] as const) { const s = quiet(); if (!one(s, k)) continue; knock(s, k); assert.doesNotMatch(s.log[0].text, /undefined|NaN/); assert.ok(KIND[k]); } });
