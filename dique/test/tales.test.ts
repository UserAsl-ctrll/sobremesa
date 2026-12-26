import test from 'node:test';
import assert from 'node:assert/strict';
import { tips } from '../src/sim/advisor.ts';
import { load, save, staff, step } from '../src/sim/sim.ts';
import { D, X, Y, type Citizen, type State } from '../src/sim/state.ts';
import { GRIT, PLATE, cannotCarve, carve, downed, fallen, fought, grit, hero, inShort, pride, shattered, tell, unanswered, up, veterans, wounded } from '../src/sim/tales.ts';
import { launch } from '../src/sim/threat.ts';
import { GAPS, newWorld } from '../src/sim/world.ts';
import { served, tale, telling, written } from '../src/ui/tales.ts';

const city = (seed = 1): State => {
  const s = newWorld(seed); s.nextWave = 1e9; s.wild.n = 3; for (const i of GAPS) { s.wall[i] = 2; s.wallHp[i] = 220; } D(s).version++;
  for (const b of s.buildings) if (b.kind === 'command') { b.stock.concrete = 90; b.stock.parts = 30; b.stock.ammo = 28; }
  return s;
};
const guards = (s: State, n: number): Citizen[] => { s.crew.guard = n; staff(s); return s.citizens.filter((c) => c.job === 'guard').slice(0, n); };
const stretch = (s: State) => [...s.wall].findIndex((w, i) => w > 0 && !s.gate[i]);
/** An attack told by hand: who stopped how many, and who fell. */
function attack(s: State, stops: [Citizen, number][], dead: Citizen[] = [], more: Partial<NonNullable<State['wave']>> = {}) {
  const i = stretch(s); s.wave = { killed: 0, breaches: 0, total: 6, ev: 0, at: i, from: i, side: 1, came: { scav: 4, ram: 2 }, ...more };
  for (const [c, n] of stops) for (let k = 0; k < Math.max(1, n); k++) { fought(s, c, { id: 0, x: c.x, y: c.y, hp: n ? 0 : 5 } as never); if (n) s.wave.killed++; }
  for (const c of dead) { downed(s, c); s.citizens.splice(s.citizens.indexOf(c), 1); }
  const w = s.wave; s.wave = null; return tell(s, w, 0);
}

test('a real attack leaves its story, and the numbers in it add up', () => {
  let told = 0;
  for (const seed of [1, 2, 3]) {
    const s = city(seed); guards(s, 4); launch(s, 5, 0, ['scav', 'scav', 'scav', 'ram', 'scav']); for (let k = 0; k < 1400 && s.wave; k++) step(s);
    const t = s.tales.at(-1); if (!t) continue; told++;
    assert.deepEqual(t.came, { scav: 4, ram: 1 }); assert.ok(t.who.reduce((n, d) => n + d.stop, 0) + t.towers <= t.stop, 'nadie se apunta de más'); assert.ok(t.stop <= 5);
    for (const d of t.who) if (!d.dead && d.post) assert.equal(s.citizens.find((c) => c.id === d.id)?.stood, 1);
  }
  assert.ok(told >= 2);
});
test('each one is stopped by one person, and it is written down', () => {
  const s = city(), [a, b] = guards(s, 2), t = attack(s, [[a, 4], [b, 1]])!; assert.equal(t.stop, 5); assert.equal(hero(t)!.name, a.name); assert.equal(inShort(t), `${a.name} paró a cuatro`);
  assert.deepEqual([a.stood, a.stopped, b.stopped], [1, 4, 1]); assert.equal(veterans(s)[0], a);
});
test('no two attacks have the same name, whatever happens', () => {
  const s = city(), g = guards(s, 3); for (let k = 0; k < 40; k++) { s.tick += 700; attack(s, [[g[k % 3], k % 4]], [], { breaches: +(k % 5 === 0) }); }
  assert.equal(new Set(s.tales.map((t) => t.name)).size, s.tales.length); assert.ok(s.tales.length <= 24);
});
test('having stood there counts, up to a point', () => {
  const s = city(), [a] = guards(s, 1); assert.equal(grit(a), 1); for (let k = 0; k < 6; k++) attack(s, [[a, 1]]); assert.equal(a.stood, 6); assert.equal(grit(a), 1 + GRIT.each * GRIT.most);
});
test('whoever has stood there is called first and sent back last', () => {
  const s = city(), [, , c] = guards(s, 3); attack(s, [[c, 2]]); s.crew.guard = 1; staff(s); assert.equal(c.job, 'guard'); s.crew.guard = 0; staff(s); assert.notEqual(c.job, 'guard'); s.crew.guard = 1; staff(s); assert.equal(c.job, 'guard');
});
test('those who fall are named, and the advisor asks once', () => {
  const s = city(), [a, b] = guards(s, 2), t = attack(s, [[a, 1], [b, 2]], [b])!; assert.deepEqual(fallen(t).map((d) => d.name), [b.name]); assert.equal(t.name, `El adiós a ${b.name}`); assert.equal(unanswered(s), t);
  assert.ok(tips(s).some((q) => q.tale === t.id)); assert.ok(a.memory.some((m) => m.kind === 'death')); t.seen = true; assert.ok(!tips(s).some((q) => q.tale)); assert.ok(telling(t).join(' ').includes(`${b.name} no volvió`));
});
test('dying of a blow in the middle of an attack ends up in its story', () => {
  const s = city(), [a] = guards(s, 1), n = a.name; launch(s, 1, 0, ['ram']); step(s); wounded(s, a, 'ram'); a.health = -20; for (let k = 0; k < 30; k++) step(s); assert.ok(!s.citizens.includes(a)); for (const f of s.foes) f.hp = 0; step(s); assert.equal(fallen(s.tales.at(-1)!)[0]?.name, n);
});
test('the names go up on the stretch, cost what they say, and help whoever stands there', () => {
  const s = city(), [a, b] = guards(s, 2), t = attack(s, [[a, 2]], [b])!, had = s.buildings.reduce((n, q) => n + (q.stock.concrete ?? 0), 0);
  assert.equal(carve(s, t.id), ''); assert.ok(up(s, t)); assert.ok(s.wall[t.plate!]); assert.equal(had - s.buildings.reduce((n, q) => n + (q.stock.concrete ?? 0), 0), PLATE.concrete); assert.ok(a.memory.some((m) => m.kind === 'named'));
  assert.notEqual(cannotCarve(s, t), ''); assert.ok(written(s, t.plate!).includes(a.name));
  s.omen = { at: s.tick + 500, side: 1, list: ['ram'], way: { i: t.plate!, l: [t.plate!], out: t.plate! } } as never; assert.equal(pride(s), 1 + GRIT.names); s.omen = null; assert.equal(pride(s), 1);
});
test('if the wall falls there, the names are lost, and can go up again', () => {
  const s = city(), [a] = guards(s, 1), t = attack(s, [[a, 2]])!; carve(s, t.id); const i = t.plate!; shattered(s, i); assert.equal(t.plate, undefined); assert.ok(s.log.some((l) => l.text.includes('Cae la placa'))); assert.equal(cannotCarve(s, t), '');
});
test('nobody stood there and nothing happened: there is no story', () => { assert.equal(attack(city(), []), null); });
test('it is the same after saving, and old games open with nothing to tell', () => {
  const s = city(), [a, b] = guards(s, 2); attack(s, [[a, 2]], [b]); const t = load(save(s)); assert.deepEqual(t.tales, s.tales); assert.equal(t.citizens.find((c) => c.id === a.id)!.stood, 1);
  const o = JSON.parse(save(s)); if (o.tales) { delete o.tales; assert.deepEqual(load(JSON.stringify(o)).tales, []); }
});
test('everything that is told on screen escapes and reads well', () => {
  const s = city(), [a, b] = guards(s, 2), t = attack(s, [[a, 3]], [b], { breaches: 2, fell: 1, took: 12, towers: 4 })!, h = tale(s, t) + served(s, a);
  assert.ok(!/undefined|NaN|null/.test(h), h); assert.ok(h.includes('Abrieron 2 brechas')); assert.ok(h.includes('Se llevaron 12 de comida')); assert.ok(X(t.i) + Y(t.i) > 0);
});
