import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DAY, RES } from '../src/sim/data.ts';
import { tips } from '../src/sim/advisor.ts';
import { FEVER, abed, aware, bedsFor, fall, fever, health, hot, leaking, reek, remedy, scrub, scrubbed, scrubbing, wardOf, wards } from '../src/sim/fever.ts';
import { load, save, step } from '../src/sim/sim.ts';
import { at, has, total, type State } from '../src/sim/state.ts';
import { newWorld } from '../src/sim/world.ts';

const run = (s: State, n: number) => { for (let k = 0; k < n; k++) step(s); return s; };
const calm = (seed = 7) => { const s = newWorld(seed); s.autoWaves = false; s.prowl = 1e9; return s; };
const of = (s: State, k: string) => s.buildings.find((b) => b.kind === k && b.tier > 0)!;
const spill = (s: State) => { const b = of(s, 'purifier'); s.spill = s.tick; s.leak = { x: b.x, y: b.y }; return b; };
/** Everyone stands still at a place, with nothing else on their minds. */
const stand = (s: State, l: State['citizens'], b: { id: number; x: number; y: number }) => { for (const c of l) Object.assign(c, { x: b.x - 1, y: b.y, path: [], act: 'work', target: b.id, thirst: 0, hunger: 0, exposure: 0, immune: 0, memory: [] }); };

test('spilled sludge makes ill whoever is beside it, and nobody across town', () => {
  const s = calm(), b = spill(s); assert.equal(reek(s, b.x, b.y), 1); assert.equal(reek(s, b.x + FEVER.reach + 1, b.y), 0);
  const near = s.citizens.slice(0, 14), far = s.citizens.slice(14); let a = 0, z = 0;
  for (let k = 0; k < 60; k++) { stand(s, near, b); stand(s, far, { id: 0, x: b.x + 40, y: b.y + 40 }); for (const c of s.citizens) c.sick = 0; health(s); a += near.filter((c) => c.caught?.why === 'sludge').length; z += far.filter((c) => c.caught?.why === 'sludge').length; for (const c of s.citizens) delete c.caught; }
  assert.ok(a > 4 && z === 0, `${a} ${z}`);
});
test('the ill leave it in the place they stop at, others catch it there, and time clears it', () => {
  const s = calm(), b = of(s, 'bakery'), c = s.citizens[0]; stand(s, [c], b); c.sick = 100; for (let k = 0; k < 20; k++) { c.sick = 100; stand(s, [c], b); health(s); } const g = b.germ!; assert.ok(g > 0.4 && g <= 1);
  c.sick = 0; c.immune = 1e9; let n = 0; const l = s.citizens.slice(1); for (let k = 0; k < 40; k++) { b.germ = 1; stand(s, l, b); for (const q of l) q.sick = 0; health(s); n += l.filter((q) => q.caught?.why === 'place' && q.caught.b === b.id).length; for (const q of l) delete q.caught; } assert.ok(n > 3, String(n));
  for (const q of s.citizens) { q.sick = 0; q.immune = 1e9; } b.germ = 1; for (let k = 0; k < 340; k++) health(s); assert.equal(b.germ, undefined);
});
test('washing takes water and someone to do it, ends the spill and keeps the place clean', () => {
  const s = calm(); run(s, 200); const b = spill(s); b.germ = 0.8; assert.equal(leaking(s), b); assert.equal(scrub(s, b), ''); assert.ok(scrubbing(s, b)); assert.match(scrub(s, b), /Ya van/);
  for (let k = 0; k < DAY && scrubbing(s, b); k++) step(s); assert.ok(!scrubbing(s, b), 'nadie ha ido'); assert.equal(leaking(s), undefined); assert.ok(!b.germ && b.clean! > s.tick + DAY);
  const c = s.citizens[0]; stand(s, [c], b); c.sick = 100; health(s); assert.ok(!b.germ);
  for (const r of RES) assert.ok(Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)) < 1e-3, r);
});
test('the ill take a bed at the clinic while there are any, pass it to nobody and come out cured', () => {
  const s = calm(); run(s, 60); const b = of(s, 'clinic'); b.stock.medkits = 12; assert.equal(wards(b), 2 + 2 * b.tier); const l = s.citizens.slice(0, wards(b) + 3);
  for (const c of l) { fall(s, c, 'chance'); c.caught!.t -= DAY / 2; Object.assign(c, { act: 'idle', path: [], thirst: 10, hunger: 10, wait: 0, carry: null, task: null, job: 'work' }); }
  let top = 0, clean = true; for (let k = 0; k < DAY; k++) { step(s); top = Math.max(top, wardOf(s).in); if (l.some((c) => abed(s, c)) && (b.germ ?? 0) > 0.3) clean = false; }
  assert.ok(top > 2 && top <= wards(b), `${top}`); assert.ok(clean); assert.ok(l.filter((c) => c.sick <= 0).length > l.length * 0.6); assert.ok(b.stock.medkits! < 12);
  b.mode = 'pause'; assert.equal(bedsFor(s, l[0]).length, 0); assert.equal(wardOf(s).beds, 0);
});
test('the first hours nobody notices, and they go on working', () => {
  const s = calm(), c = s.citizens[0]; fall(s, c, 'chance'); assert.ok(!aware(s, c)); s.tick += DAY / 2; assert.ok(aware(s, c)); delete c.caught; assert.ok(aware(s, c)); c.sick = 0; assert.ok(!aware(s, c));
});
test('every case is written down with its place, and the advice points at the worst one', () => {
  const s = calm(), b = of(s, 'bakery'); for (const c of s.citizens.slice(0, 4)) { c.x = b.x - 1; c.y = b.y; fall(s, c, 'place', b); } b.germ = 0.6;
  assert.deepEqual(hot(s).map((q) => [q.b.id, q.n]), [[b.id, 4]]); assert.deepEqual(fever(s), [{ why: 'place', n: 4 }]); assert.equal(s.cases![0].i, at(b.x - 1, b.y)); assert.equal(remedy(s).see, b.id);
  const t = tips(s).find((q) => q.order === 'scrub')!; assert.equal(t.see, b.id); assert.match(t.text, /4 personas/); scrub(s, b); assert.ok(!tips(s).some((q) => q.order === 'scrub'));
  s.tick += 3 * DAY; assert.equal(hot(s).length, 0); fall(s, s.citizens[5], 'near', undefined, 'Ana'); assert.equal(s.cases!.length, 1); assert.equal(s.citizens[5].caught!.by, 'Ana');
});
test('washing something that has just fallen leaves nothing behind', () => { const s = calm(); scrubbed(s, at(1, 1)); const b = of(s, 'bakery'); scrub(s, b); s.buildings.splice(s.buildings.indexOf(b), 1); run(s, 400); });
test('it goes on the same after saving, and old games open', () => {
  const s = calm(5); run(s, 300); spill(s); for (const c of s.citizens.slice(0, 5)) fall(s, c, 'sludge'); scrub(s, of(s, 'bakery')); run(s, 200); const t = load(save(s)); run(s, 400); run(t, 400); assert.equal(save(t), save(s));
  const o = JSON.parse(save(calm())); delete o.cases; delete o.leak; o.spill = 0; run(load(JSON.stringify(o)), 200);
});
