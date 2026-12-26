import test from 'node:test';
import assert from 'node:assert/strict';
import { tips } from '../src/sim/advisor.ts';
import { load, save, staff, step } from '../src/sim/sim.ts';
import { D, get, type Citizen, type State, type Tale } from '../src/sim/state.ts';
import { GRIT, downed, fought, grit, skill, tell, up } from '../src/sim/tales.ts';
import { GRIEF, SCHOOL, cannotGrant, cannotTeach, dismiss, force, grant, grieve, masters, refusing, teach, ties, under, willing } from '../src/sim/ties.ts';
import { DAY } from '../src/sim/data.ts';
import { GAPS, newWorld } from '../src/sim/world.ts';
import { telling } from '../src/ui/tales.ts';
import { refusal, taught, watchmen } from '../src/ui/ties.ts';

const city = (seed = 1): State => {
  const s = newWorld(seed); s.nextWave = 1e9; s.autoWaves = false; for (const i of GAPS) { s.wall[i] = 2; s.wallHp[i] = 220; } D(s).version++;
  for (const b of s.buildings) if (b.kind === 'command') { b.stock.concrete = 90; b.stock.parts = 30; b.stock.scrap = 90; }
  return s;
};
const guards = (s: State, n: number): Citizen[] => { s.crew.guard = n; staff(s); return s.citizens.filter((c) => c.job === 'guard').slice(0, n); };
const tower = (s: State, i: number) => { const b = s.buildings.find((q) => q.kind === 'tower')!; b.x = i % 128; b.y = (i >> 7) + 2; b.tier = 2; };
function attack(s: State, who: Citizen[], dead: Citizen[] = [], more: Partial<NonNullable<State['wave']>> = {}): Tale {
  const i = [...s.wall].findIndex((w, k) => w > 0 && !s.gate[k]); s.wave = { killed: 0, breaches: 0, total: 6, ev: 0, at: i, from: i, side: 1, came: { ram: 2 }, ...more };
  for (const c of who) { fought(s, c, { id: 0, x: c.x, y: c.y, hp: 0 } as never); s.wave.killed++; }
  for (const c of dead) { downed(s, c); s.citizens.splice(s.citizens.indexOf(c), 1); }
  const w = s.wave; s.wave = null; const t = tell(s, w, 0)!; grieve(s, t); return t;
}
/** Two who have stood side by side, and one of them falls. */
const loss = (more = {}) => { const s = city(), [a, b] = guards(s, 2); a.home = b.home = 0; const i = [...s.wall].findIndex((w, k) => w > 0 && !s.gate[k]); tower(s, i); attack(s, [a, b]); attack(s, [a, b]); const t = attack(s, [a, b], [b], more); return { s, a, b, t }; };

test('whoever stood beside the one who fell comes down from the wall and says why', () => {
  const { s, a, b, t } = loss(); assert.equal(a.wont?.who, b.name); assert.equal(a.wont!.how, 'side'); assert.equal(a.wont!.k, 3); assert.equal(a.wont!.tale, t.id); assert.notEqual(a.job, 'guard');
  s.crew.guard = 6; staff(s); assert.notEqual(a.job, 'guard'); assert.equal(s.citizens.filter((c) => c.job === 'guard').length, 6); assert.ok(tips(s).some((q) => q.who === a.id)); assert.ok(!t.who.some((d) => d.kin), 'no se guarda de más');
});
test('someone they lived with or had taught counts too, and nobody else is touched', () => {
  const s = city(), [a, b] = guards(s, 2), h = s.citizens.find((c) => c.job === 'work')!; for (const c of s.citizens) c.home = 0; h.home = b.home = s.buildings.find((q) => q.kind === 'habitat')!.id; attack(s, [a, b], [b]); assert.equal(h.wont?.how, 'home'); assert.equal(refusing(s).length, 1);
  const z = city(), [c, d] = guards(z, 2); for (const q of z.citizens) q.home = 0; c.by = d.name; attack(z, [c, d], [d]); assert.equal(c.wont?.how, 'pupil');
});
test('what they ask comes from how it happened', () => {
  assert.equal(loss().a.wont!.ask, 'names'); assert.equal(loss({ breaches: 1 }).a.wont!.ask, 'wall');
  const s = city(), [a, b] = guards(s, 2); for (const q of s.buildings) if (q.kind === 'tower') q.x = 5; s.citizens.forEach((c) => (c.home = 0)); attack(s, [a, b]); attack(s, [a, b]); attack(s, [a, b], [b]); assert.equal(a.wont!.ask, 'tower');
});
test('names on the wall bring them back the same day, stronger', () => {
  const { s, a, b, t } = loss(), was = grit(a); assert.equal(grant(s, a.id), ''); assert.ok(up(s, t)); assert.equal(a.wont, undefined); assert.equal(a.vow, b.name); assert.ok(grit(a) > was); assert.ok(a.memory.some((m) => m.kind === 'kept'));
  s.crew.guard = 1; staff(s); s.crew.guard = 0; staff(s); s.crew.guard = 1; staff(s); assert.equal(a.job, 'guard'); const n = attack(s, [a]); assert.ok(telling(n).join(' ').includes(`subió por ${b.name}`));
});
test('a promise is not enough: the wall has to be finished', () => {
  const { s, a, t } = loss({ breaches: 1 }), n = s.wall[t.i]; assert.equal(grant(s, a.id), ''); assert.ok(a.wont); assert.ok(under(s, a.wont!)); assert.notEqual(cannotGrant(s, a.wont!), ''); assert.ok(refusal(s, a).includes('Está en obra'));
  s.wall[t.i] = n + 1; ties(s); assert.equal(a.wont, undefined); assert.ok(a.vow);
});
test('made to go, they go, but not with all they have, and only once', () => {
  const { s, a } = loss(), was = grit(a), l = s.legitimacy; assert.equal(force(s, a.id), ''); assert.ok(s.legitimacy < l); assert.equal(grit(a).toFixed(3), (was * GRIT.sour).toFixed(3)); assert.ok(a.memory.some((m) => m.kind === 'made')); attack(s, [a]); assert.equal(a.sour, undefined);
});
test('left alone, it passes, and nothing is owed', () => { const { s, a } = loss(); s.tick += DAY * GRIEF.days + 30; ties(s); assert.equal(a.wont, undefined); assert.equal(a.vow, undefined); assert.ok(willing(s, a)); });
test('teaching takes someone who knows, and takes them off the wall', () => {
  const s = city(), [a, b] = guards(s, 2); assert.notEqual(cannotTeach(s, a), ''); a.stood = 5; b.stood = 1; assert.deepEqual(masters(s), [a]); assert.ok(tips(s).some((q) => q.id === `teach${a.id}`)); assert.equal(teach(s, a.id), ''); assert.ok(!willing(s, a)); assert.notEqual(a.job, 'guard'); assert.equal(s.citizens.filter((c) => c.job === 'guard').length, 2);
  assert.ok(!tips(s).some((q) => q.id.startsWith('teach'))); dismiss(s); assert.ok(willing(s, a));
});
test('lessons are given for real: they walk there, and only who comes learns', () => {
  let n = 0; for (const seed of [1, 2]) { const s = city(seed), [a] = guards(s, 3); a.stood = 5; assert.equal(teach(s, a.id), ''); for (let k = 0; k < 2.5 * DAY; k++) { step(s); if (s.school!.done) assert.ok(s.citizens.some((c) => c.act === 'drill')); }
    const l = s.citizens.filter((c) => c.drill); n += s.school!.n; assert.equal(l.reduce((k, c) => k + c.drill!, 0), s.school!.n); assert.ok(l.every((c) => c.by === a.name && skill(c) <= GRIT.most)); }
  assert.ok(n >= SCHOOL.pupils * 2, `solo ${n} lecciones`);
});
test('when the teacher is gone, so is the school', () => { const s = city(), [a] = guards(s, 2); a.stood = 4; teach(s, a.id); s.citizens.splice(s.citizens.indexOf(a), 1); ties(s); assert.equal(s.school, null); assert.ok(s.log.some((l) => l.text.includes('Nadie más enseña'))); });
test('the yard gives way to what is built on it', () => { const s = city(), [a] = guards(s, 2); a.stood = 4; teach(s, a.id); const i = s.school!.i; D(s).occ[i] = 1; ties(s); assert.ok(s.school!.i !== i && s.school!.i > 0); });
test('it all comes back after saving, and goes on the same', () => {
  const s = city(), [m, a, b] = guards(s, 3); attack(s, [a, b]); attack(s, [a, b]); attack(s, [a, b], [b]); assert.ok(a.wont || refusing(s).length); m.stood = 4; assert.equal(teach(s, m.id), ''); const t = load(save(s)); for (let k = 0; k < 900; k++) { step(s); step(t); } assert.deepEqual(t.school, s.school); assert.deepEqual(t.citizens.map((c) => [c.x, c.y, c.drill, c.wont]), s.citizens.map((c) => [c.x, c.y, c.drill, c.wont]));
});
test('what is said about them reads well', () => {
  const { s, a } = loss(), m = s.citizens.find((c) => c !== a)!; m.stood = 4; const h = refusal(s, a) + watchmen(s) + taught(s, m); assert.ok(!/undefined|NaN|null/.test(h), h); assert.ok(h.includes('Había aguantado 3 ataques junto a')); teach(s, m.id); assert.ok(taught(s, m).includes('Que vuelva al muro')); assert.ok(get(s, s.buildings[0].id));
});
