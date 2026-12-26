import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DAY, KIND, SEASON_DAYS } from '../src/sim/data.ts';
import { tips } from '../src/sim/advisor.ts';
import { waterDays } from '../src/sim/economy.ts';
import { draw } from '../src/sim/hydro.ts';
import { build, load, save, shutAll, step } from '../src/sim/sim.ts';
import { at, get, has, type Building, type State } from '../src/sim/state.ts';
import { AHEAD, ahead, cutOff, dryside, forecast, holds, larder, rains, sluices, turnTo } from '../src/sim/thirst.ts';
import { wallMax } from '../src/sim/scars.ts';
import { GAPS, cannotPlace, newWorld, place } from '../src/sim/world.ts';

const run = (s: State, n: number) => { for (let k = 0; k < n; k++) step(s); return s; };
/** Peace, and the two gaps of the wall already closed. */
const calm = (seed = 7) => { const s = newWorld(seed); s.autoWaves = false; s.prowl = 1e9; for (const i of GAPS) { s.wall[i] = 2; s.wallHp[i] = wallMax(s, i); } return s; };
const beach = (s: State) => get(s, cutOff(s)[0])!;
/** Four people who live on the beach. */
const settle = (s: State) => { const b = beach(s); s.citizens.slice(0, 4).forEach((c) => { c.home = b.id; }); return b; };
/** A finished cistern as near as possible to a building. */
function tank(s: State, b: Building, water = 0): Building {
  for (let r = 2; r < 16; r++) for (let y = b.y - r; y <= b.y + r; y++) for (let x = b.x - r; x <= b.x + r; x++) if (!cannotPlace(s, 'cistern', x, y)) { const q = place(s, 'cistern', x, y, 1); q.stock.water = water; return q; }
  throw new Error('no cabe');
}
const levels = (s: State, l: number[], g = '1111') => { s.surge = null; s.canal.level = [...l]; turnTo(s, `set${g}`); };

test('rain fills a cistern up to the brim, never over it, and not in summer', () => {
  const s = calm(), b = tank(s, beach(s)); for (let k = 0; k < DAY / 30; k++) rains(s); assert.ok(Math.abs(has(b.stock, 'water') - 8) < 0.1, String(has(b.stock, 'water')));
  s.storm = 1e6; for (let k = 0; k < (DAY / 30) * 3; k++) rains(s); assert.equal(Math.round(has(b.stock, 'water')), holds(b));
  s.storm = 0; b.stock.water = 0; s.tick = DAY * (SEASON_DAYS + 1); rains(s); assert.equal(has(b.stock, 'water'), 0);
});
test('people carry the clean water that is left over to a cistern, and it stays there', () => {
  const s = calm(), b = tank(s, s.buildings.find((q) => q.kind === 'purifier')!); let top = 0;
  for (let k = 0; k < DAY * 1.5; k++) { if (k < DAY) for (const q of s.buildings) if (['market', 'depot', 'purifier'].includes(q.kind)) q.stock.water = 48; step(s); if (k < DAY) top = has(b.stock, 'water'); }
  assert.ok(top > 25, String(top)); assert.ok(has(b.stock, 'water') > top * 0.5, `${top} ${has(b.stock, 'water')}`);
});
test('while the wall has gaps nobody is left outside', () => { assert.equal(cutOff(newWorld(7)).length, 0); });
test('the beach is on its own when the gates shut, and a cistern there changes that', () => {
  const s = calm(), l = cutOff(s); settle(s); assert.ok(l.length && l.every((id) => !KIND[get(s, id)!.kind].away)); const d = dryside(s)!; assert.ok(d.n > 0);
  const t = tips(s).find((q) => q.id.startsWith('side'))!; assert.equal(t.build, 'cistern'); assert.equal(t.x, d.home.x);
  const b = tank(s, d.home); assert.equal(dryside(s), null); assert.ok(!tips(s).some((q) => q.id.startsWith('side'))); assert.ok(larder(s, b) >= 3 * d.n - 1);
  assert.equal(larder(s, tank(s, s.buildings.find((q) => q.kind === 'command')!)), 0, 'dentro del muro no guarda comida');
});
test('with the gates shut a whole day, those outside live off their cistern', () => {
  const worst = (kept: boolean) => {
    const s = calm(3), out = cutOff(s), home = settle(s); if (kept) { const b = tank(s, home, 60); b.stock.meals = 30; }
    // Only the people of the beach, at home, and nothing on the dock.
    const l = s.citizens.filter((c) => out.includes(c.home)); assert.ok(l.length); for (const b of s.buildings) if (b.kind === 'dock') b.stock = {}; s.barges = [];
    for (const c of l) { c.x = home.x; c.y = home.y + home.h; c.path = []; c.act = 'idle'; c.thirst = 40; c.hunger = 40; c.cash = 0; }
    for (let k = 0; k < DAY; k++) { shutAll(s); step(s); } return Math.max(...l.map((c) => Math.max(c.thirst, c.hunger)));
  };
  assert.equal(worst(false), 100); assert.ok(worst(true) < 85, String(worst(true)));
});
test('the forecast sees the drought days before it comes, and the pumps choking is why', () => {
  const s = calm(); run(s, DAY); s.flowIn.water = 90; s.flowOut.water = 80; levels(s, [90, 70, 70, 70]); const good = forecast(s); assert.ok(good.days > 3, String(good.days));
  s.pass = 0.1; levels(s, [30, 30, 30, 30]); s.tick += 60; const bad = forecast(s); assert.ok(bad.days < good.days && bad.canal, `${bad.days} y ${good.days}`);
  assert.ok(bad.line.length === AHEAD * 2 + 1 && Math.abs(bad.line[0] - waterDays(s)) < 0.01);
});
test('looking ahead touches nothing', () => {
  const s = calm(); run(s, 700); const was = save(s); forecast(s); sluices(s); ahead(s, [2, 0, 1, 0]); cutOff(s); dryside(s); assert.equal(save(s), was);
});
test('what it says for tomorrow is close to what comes', () => {
  let miss = 0, n = 0; for (const seed of [3, 5]) { const s = calm(seed); run(s, DAY * 1.5); for (let k = 0; k < 6; k++) { const say = forecast(s).line[2]; run(s, DAY); miss += Math.abs(say - waterDays(s)); n++; } } assert.ok(miss / n < 0.45, String(miss / n));
});
test('the advice on the sluices gives the pumps more water, and does not go back and forth', () => {
  const s = calm(); run(s, 60); levels(s, [90, 8, 8, 8], '0111'); s.tick += 60; const g = sluices(s)!; assert.ok(g && g[0] > 0, String(g));
  const was = ahead(s).pull, t = tips(s).find((q) => q.order?.startsWith('set'))!; assert.equal(t.order, `set${g.join('')}`); turnTo(s, t.order!); assert.ok(ahead(s).pull > was); s.tick += 60; assert.equal(sluices(s), null);
  let moves = 0; for (let k = 0; k < DAY * 6; k++) { step(s); if (k % 240 === 0) { const q = sluices(s); if (q) { moves++; turnTo(s, `set${q.join('')}`); } } } assert.ok(moves <= 7, `${moves} cambios en 6 días`);
  assert.ok(draw(60) > draw(10));
});
test('a jammed sluice is left alone', () => {
  const s = calm(); s.canal.gate = [1, 2, 1, 1]; s.wild.jam[1] = s.tick + 500; turnTo(s, 'set0000'); assert.deepEqual(s.canal.gate, [0, 2, 0, 0]);
});
test('a city saved with a cistern opens the same', () => {
  const s = calm(), b = tank(s, beach(s), 33), q = load(save(s)); assert.equal(has(get(q, b.id)!.stock, 'water'), 33); assert.equal(cutOff(q).join(), cutOff(s).join()); run(q, 100);
  assert.equal(build(q, 'cistern', 0, 0) === '', false); assert.ok(at(b.x, b.y));
});
