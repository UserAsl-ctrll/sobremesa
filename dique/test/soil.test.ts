import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DAY, RES } from '../src/sim/data.ts';
import { tips } from '../src/sim/advisor.ts';
import { load, save, step } from '../src/sim/sim.ts';
import { spare } from '../src/sim/economy.ts';
import { surge } from '../src/sim/flood.ts';
import { grow } from '../src/sim/green.ts';
import { FERTILE, at, has, total, type Building, type State } from '../src/sim/state.ts';
import { CROPS, PLAIN, around, asking, badCrops, cropOf, drift, foulOf, harvest, isField, richOf, silt, soils, sow, sowAll, suits, tainted } from '../src/sim/soil.ts';
import { newWorld, place } from '../src/sim/world.ts';

const run = (s: State, n: number) => { for (let k = 0; k < n; k++) step(s); return s; };
const calm = (seed = 7) => { const s = newWorld(seed); s.autoWaves = false; s.prowl = 1e9; return s; };
const field = (s: State) => s.buildings.find(isField)!;
const fill = (s: State, b: Building, rich: number, foul = 0) => { for (let y = b.y; y < b.y + b.h; y++) for (let x = b.x; x < b.x + b.w; x++) { s.rich[at(x, y)] = rich; s.foul[at(x, y)] = foul; } };
/** Days of ground alone, with the field at work. */
const days = (s: State, b: Building, n: number, crop: string) => { b.crop = crop; for (let k = 0; k < n * 8; k++) { s.tick += 150; b.eff = 1; soils(s); } };

test('potatoes give the most and wear the most, beans give it back', () => {
  const left = (c: string) => { const s = calm(), b = field(s); fill(s, b, 60); days(s, b, 2, c); return richOf(s, b); };
  const [g, p, l] = [left('greens'), left('potato'), left('beans')]; assert.ok(p < g && g < 60 && l > 60, `${p} ${g} ${l}`);
  const s = calm(), b = field(s); fill(s, b, PLAIN); const give = (c: string) => { b.crop = c; return harvest(s, b); }; assert.ok(Math.abs(give('greens') - 1) < 0.01); assert.ok(give('potato') > give('greens') && give('greens') > give('beans') && give('beans') > give('sunflower'));
});
test('a chimney next door dirties a field, and sunflowers clean it', () => {
  const s = calm(), b = field(s); fill(s, b, 60); const q = place(s, 'foundry', b.x + 5, b.y, 1); q.eff = 1; assert.ok(around(s, b).some((f) => f.see === q.id && f.foul > 1));
  for (let k = 0; k < 40; k++) { s.tick += 150; q.eff = 1; soils(s); } const dirty = foulOf(s, b); assert.ok(dirty > 5, String(dirty)); fill(s, b, 60, 60); q.eff = 0; days(s, b, 3, 'sunflower'); assert.ok(foulOf(s, b) < 25, String(foulOf(s, b)));
});
test('what the card says is what happens', () => {
  const s = calm(), b = field(s); fill(s, b, 50, 40); b.eff = 1; const d = drift(around(s, b)); days(s, b, 1, 'greens'); assert.ok(Math.abs(richOf(s, b) - 50 - d.rich) < 3, `${richOf(s, b) - 50} y ${d.rich}`); assert.ok(Math.abs(foulOf(s, b) - 40 - d.foul) < 3);
});
test('what grows on dirty ground cannot be eaten, and someone takes it away', () => {
  const s = calm(), b = field(s); fill(s, b, 60, 90); assert.ok(tainted(s, b)); const was = has(s.made, 'tainted'); for (let k = 0; k < DAY / 2; k++) { step(s); fill(s, b, 60, 90); } assert.ok(has(s.made, 'tainted') > was); b.stock.tainted = 10; assert.ok(spare(s, b, 'tainted') > 0);
  for (const r of RES) if (r !== 'tainted') assert.ok(Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)) < 1e-3, `${r} no cuadra`);
});
test('one button sows what each field asks for, and it does not change its mind the next day', () => {
  const s = calm(), l = s.buildings.filter(isField); fill(s, l[0], 20); fill(s, l[1], 60, 60); assert.equal(asking(s).length, 2); const t = tips(s).find((q) => q.order === 'sow')!; assert.equal(t.do, 'Sembrar girasoles');
  assert.equal(sowAll(s), 2); assert.equal(l[0].crop, 'beans'); assert.equal(l[1].crop, 'sunflower'); assert.equal(asking(s).length, 0); assert.ok(!tips(s).some((q) => q.order === 'sow')); fill(s, l[0], 90); s.tick += DAY; assert.equal(suits(s, l[0]).id, 'beans');
  s.tick += DAY * 1.5; assert.equal(suits(s, l[0]).id, 'potato'); assert.ok(s.notes.includes('sunflower') && s.notes.includes('norfolk'));
});
test('the law of rest sows on its own', () => {
  const s = calm(), b = field(s); fill(s, b, 20); s.laws.push({ id: 'fallow', since: 0, ev: 0 }); s.tick = 300 * 40; soils(s); assert.equal(cropOf(b).id, 'beans');
});
test('a flood leaves good mud, unless it found sludge on its way', () => {
  const s = calm(), i = at(50, 78); s.ground[i] = 0; s.rich[i] = 40; s.foul[i] = 0; silt(s, i); assert.ok(s.rich[i] >= 90 && s.foul[i] === 0 && s.ground[i] === FERTILE); s.spill = s.tick; silt(s, i); assert.ok(s.foul[i] > 20);
  const t = calm(); t.canal.gate = [0, 0, 0, 0]; const was = t.rich.reduce((n, v) => n + +(v >= 90), 0); surge(t, 0.2, 900); run(t, DAY); assert.ok(t.rich.reduce((n, v) => n + +(v >= 90), 0) > was);
});
test('the valley hardly takes where the ground is dirty', () => {
  const green = (foul: number) => { const s = calm(); s.foul.fill(foul); for (let k = 0; k < 60; k++) { s.tick += 60; grow(s); } return s.green; }; assert.ok(green(0) > green(80) + 0.01);
});
test('a field is worth what stands around it: the forces are never empty and never endless', () => {
  for (const seed of [1, 2, 3]) { const s = calm(seed); run(s, 400); for (const b of s.buildings.filter(isField)) for (const c of CROPS) { const d = drift(around(s, b, c)); assert.ok(Math.abs(d.rich) < 40 && Math.abs(d.foul) < 60); } }
});
test('it is saved small, and a game from before opens with ordinary ground', () => {
  const s = calm(), b = field(s); fill(s, b, 33, 44); sow(s, b, 'potato'); const q = load(save(s)), c = q.buildings.find((x) => x.id === b.id)!; assert.equal(richOf(q, c), 33); assert.equal(foulOf(q, c), 44); assert.equal(c.crop, 'potato');
  const o = JSON.parse(save(calm())); delete o.rich; delete o.foul; const w = load(JSON.stringify(o)); assert.ok(w.rich.some((v) => v === PLAIN) && w.rich.some((v) => v === 90)); run(w, 200);
});
test('bad data is caught', () => { assert.deepEqual(badCrops(), []); assert.ok(badCrops([{ ...CROPS[0], gives: 9 }]).length > 3); });
