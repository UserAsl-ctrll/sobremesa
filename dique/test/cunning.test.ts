import test from 'node:test';
import assert from 'node:assert/strict';
import { tips } from '../src/sim/advisor.ts';
import { lead } from '../src/sim/bot.ts';
import { CUNNING, blunt, cannotHunt, habit, hunt, lesson, luck, spy, stays, trickOf, wary, whence, type Trick } from '../src/sim/cunning.ts';
import { DAY } from '../src/sim/data.ts';
import { best, odds, verdict } from '../src/sim/defence.ts';
import { cannotReady } from '../src/sim/monsters.ts';
import { load, save, staff, step } from '../src/sim/sim.ts';
import { D, type State, type Tale } from '../src/sim/state.ts';
import { EARLY, LEAD } from '../src/sim/wild.ts';
import { GAPS, newWorld } from '../src/sim/world.ts';
import { learnt } from '../src/ui/cunning.ts';
import { telling } from '../src/ui/tales.ts';

const city = (seed = 1): State => { const s = newWorld(seed); s.nextWave = 1e9; for (const i of GAPS) { s.wall[i] = 2; s.wallHp[i] = 220; } D(s).version++; s.crew.guard = 4; staff(s); return s; };
const past = (s: State, stop: number, towers: number, more: Partial<Tale> = {}) => { s.tales.push({ id: s.id++, name: `Ataque ${s.id}`, t: s.tick, side: 0, i: 74 * 128 + 60, came: { scav: stop }, stop, towers, breaches: 0, left: 1, fell: 0, took: 0, who: [], more: 0, ev: 0, ...more }); };
/** Up to the moment the signs show. */
const signs = (s: State, n = 9) => { s.waveSize = n; s.autoWaves = true; s.nextWave = s.tick + LEAD + 2; for (let k = 0; k < 6 && !s.omen; k++) step(s); return s.omen!; };
const seen = (stop: number, towers: number, seed = 1) => { const s = city(seed); past(s, stop, towers); past(s, stop, towers); return { s, o: signs(s) }; };

test('one attack teaches nothing, two alike do, and sharing the work gives them nothing to go on', () => {
  const s = city(); past(s, 9, 9); assert.equal(lesson(s), undefined); past(s, 9, 8); assert.equal(lesson(s), 'plates');
  past(s, 9, 1); assert.equal(lesson(s), undefined); past(s, 9, 0); assert.equal(lesson(s), 'smoke'); assert.equal(habit(s).people, 17);
  const z = city(); past(z, 2, 2); past(z, 2, 2); assert.equal(lesson(z), undefined, 'con tan pocos no se aprende');
});
test('what comes by sea does not count', () => { const s = city(); past(s, 9, 9); past(s, 9, 9); past(s, 9, 0, { side: 3, came: { tide: 9 } }); assert.equal(lesson(s), 'plates'); });
test('what is seen before is what comes, and only one side of the defence loses by it', () => {
  const { s, o } = seen(9, 9); assert.equal(o.trick, 'plates'); assert.equal(trickOf(s), 'plates'); assert.equal(blunt('plates', 'tower'), CUNNING.blunt); assert.equal(blunt('plates', 'guard'), 1); assert.equal(blunt('smoke', 'guard'), CUNNING.blunt); assert.equal(blunt(undefined, 'tower'), 1);
  delete o.eye; s.nextWave = o.at = s.tick; step(s); assert.equal(s.wave?.trick, 'plates');
});
test('the odds that are shown take it into account', () => {
  for (const t of ['plates', 'smoke'] as Trick[]) {
    const { s, o } = seen(9, t === 'plates' ? 9 : 0); assert.equal(o.trick, t); o.list = Array(16).fill('ram'); const c = s.buildings.find((b) => b.kind === 'tower')!; c.x = (o.way!.in % 128); c.y = o.way!.in >> 7; c.power = 1; c.stock.ammo = 90;
    assert.ok(odds(s, o.way!, o.list).share > odds(s, o.way!, o.list, 'blind').share, t); assert.equal(verdict(s)!.now.state, odds(s, o.way!, o.list).state);
    const k = best(s, o.way!, o.list); if (k && t === 'plates') assert.equal(k, 'levy');
  }
});
test('somebody watches from outside, and it is said', () => {
  const { s, o } = seen(9, 9); assert.ok(o.eye); assert.ok(!s.wall[o.eye!.i]); assert.ok(o.way!.path.includes(o.eye!.i)); assert.ok(tips(s).some((q) => q.id.startsWith('eye') && q.text.includes('chapas')));
  const z = city(); assert.equal(signs(z).eye, undefined, 'sin nada que contar no viene nadie');
});
test('two go out for them, and without them they come blind', () => {
  let n = 0; for (const seed of [1, 2, 3]) { const { s, o } = seen(9, 9, seed); assert.equal(hunt(s), ''); const l = o.eye!.by; assert.equal(l.length, CUNNING.hunters); assert.notEqual(cannotHunt(s), '');
    for (let k = 0; k < 760 && s.omen?.eye; k++) step(s); if (s.omen && !s.omen.trick) { n++; assert.equal(s.wild.shy, 1); assert.ok(s.log.some((q) => q.text.includes('Vendrán a ciegas'))); assert.ok(!s.citizens.some((c) => c.act === 'hunt' && c.path.length > 40)); } }
  assert.ok(n >= 2, `solo ${n} de 3`);
});
test('each one that is caught makes the next leave sooner, until one gets away', () => {
  const { s } = seen(9, 9), a = stays(s); s.wild.shy = 2; assert.equal(Math.round(a - stays(s)), Math.round(DAY * CUNNING.shy * 2)); s.wild.shy = 9; assert.ok(stays(s) > 0, 'siempre queda algo de tiempo');
  s.tick = Math.ceil(s.omen!.at - EARLY - DAY * CUNNING.shy * CUNNING.most) + 1; spy(s); assert.equal(s.omen!.eye, undefined); assert.equal(s.omen!.trick, 'plates'); assert.equal(s.wild.shy, 0); assert.notEqual(hunt(s), '');
});
test('they go back to where it went well, and tire of where it does not', () => {
  const s = city(); past(s, 5, 2, { side: 1, breaches: 1 }); for (let k = 0; k < 3; k++) past(s, 5, 2, { side: 0 }); assert.ok(luck(s, 1)); assert.equal(luck(s, 0), undefined);
  const n = [0, 0, 0]; for (let k = 0; k < 900; k++) n[whence(s)]++; assert.ok(n[1] > n[2] * 2 && n[2] > n[0] * 2, `${n}`); past(s, 5, 2, { side: 1 }); assert.equal(luck(s, 1), undefined, 'si allí ya no pueden, se olvida');
});
test('the same bait does not work three times running', () => {
  const s = city(); for (const b of s.buildings) if (b.kind === 'command') b.stock.biomass = 90; past(s, 9, 5, { fed: 3 }); signs(s); s.omen!.list = ['scav']; assert.equal(cannotReady(s, 'scav'), ''); past(s, 9, 5, { fed: 2 }); assert.ok(wary(s)); assert.ok(cannotReady(s, 'scav').includes('no pican')); past(s, 9, 5); assert.ok(!wary(s));
});
test('what is said reads well, and the story keeps it', () => {
  const { s, o } = seen(9, 9); past(s, 9, 9, { side: o.side, took: 5 }); const h = learnt(s); assert.ok(!/undefined|NaN|null/.test(h), h); assert.ok(h.includes('Traen chapas')); assert.ok(h.includes('Ir a por él')); assert.ok(h.includes('allí les fue bien')); hunt(s); assert.ok(learnt(s).includes('Van a por el ojeador'));
  assert.ok(telling({ ...s.tales[0], trick: 'smoke' }).join(' ').includes('con humo contra la guardia')); assert.equal(learnt(city()), '');
});
test('it goes on the same after saving, watcher and all', () => {
  const { s } = seen(9, 9), t = load(save(s)); hunt(s); hunt(t); for (let k = 0; k < 900; k++) { step(s); step(t); } assert.deepEqual(t.omen, s.omen); assert.deepEqual(t.wild, s.wild); assert.deepEqual(t.citizens.map((c) => [c.x, c.y, c.health]), s.citizens.map((c) => [c.x, c.y, c.health]));
});
test('a whole city that always defends itself the same way ends up seeing it', () => {
  const s = newWorld(3); let k = 0; for (; k < DAY * 14 && !s.omen?.trick; k++) { step(s); lead(s); } assert.ok(s.omen?.trick, 'en catorce días no han aprendido nada');
});
