import test from 'node:test';
import assert from 'node:assert/strict';
import { pledge, inform, proposes, those, weigh } from '../src/sim/ally.ts';
import { tips } from '../src/sim/advisor.ts';
import { chief } from '../src/sim/chief.ts';
import { DAY, RES } from '../src/sim/data.ts';
import { recall, lend } from '../src/sim/lend.ts';
import { RIVAL, ROAD, WARY, found } from '../src/sim/rival.ts';
import { load, save, staff, step } from '../src/sim/sim.ts';
import { D, cashTotal, has, make, total, type State, type Tale } from '../src/sim/state.ts';
import { THIRD, amends, amendsCost, cannotSend, settles, stand, turn } from '../src/sim/third.ts';
import { crowd } from '../src/sim/threat.ts';
import { GAPS, newWorld } from '../src/sim/world.ts';
import { voice } from '../src/ui/chief.ts';
import { rival as page } from '../src/ui/rival.ts';

const past = (s: State, more: Partial<Tale> = {}) => { s.tales.push({ id: s.id++, name: `Ataque ${s.id}`, t: s.tick, side: 0, i: 74 * 128 + 60, came: { scav: 9 }, stop: 9, towers: 5, breaches: 0, left: 1, fell: 0, took: 0, who: [], more: 0, ev: 0, ...more }); };
/** A city whose wall is much better than the other one's, so that it is not hers they want. */
const city = (seed = 1, size = 16): State => {
  const s = newWorld(seed); found(s); s.pact!.met = 1; s.autoWaves = true; s.news = 1e9; s.prowl = 1e9; for (const i of GAPS) s.wall[i] = 3; for (let i = 0; i < s.wall.length; i++) if (s.wall[i]) { s.wall[i] = 3; s.wallHp[i] = 420; } D(s).version++; s.crew.guard = 6; staff(s);
  const b = s.buildings.find((q) => q.kind === 'command')!, r = s.rival!, h = r.buildings.find((q) => q.kind === 'command')!; for (const k of ['meals', 'water', 'parts'] as const) { make(s, b.stock, k, 150); make(r, h.stock, k, 90); }
  for (let k = 0; k < 4; k++) past(s); chief(s); s.waveSize = size; s.nextWave = s.tick + DAY; r.nextWave = 1e9; return s;
};
const books = (s: State) => { for (const r of RES) assert.ok(Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)) < 1e-3, `${r}: no cuadra`); assert.ok(Math.abs(cashTotal(s) - s.cashIn + s.cashOut) < 1e-3, 'el dinero no cuadra'); };
const go = (s: State, until: () => boolean, most = DAY * 3) => { let k = 0; while (!until() && k++ < most) step(s); return until(); };
const ok = (s: State) => { for (const h of [page(s, ''), voice(s), ...tips(s).map((t) => t.text)]) assert.ok(!/undefined|NaN|null/.test(h), h); };

test('whoever leads those outside goes for the easier wall, and it is not always yours', () => {
  const s = city(), when = s.nextWave; assert.ok(turn(s)); const a = s.pact!.call!; assert.equal(a.at, when); assert.equal(s.nextWave, when + THIRD.calm, 'el vuestro se aplaza'); assert.ok(a.list.length > s.waveSize, 'van con todos'); assert.equal(s.rival!.omen, null, 'allí aún no lo ven'); assert.equal(s.rival!.chief!.name, s.chief!.name); assert.ok(!turn(s), 'no dos a la vez'); ok(s); assert.ok(page(s, '').includes('Os piden ayuda')); assert.ok(tips(s).some((t) => t.id.startsWith('call') && t.panel === 'rival'));
  const u = city(1, 10); for (const i of GAPS) { u.wall[i] = 0; u.wallHp[i] = 0; } D(u).version++; past(u, { breaches: 2, fell: 2 }); assert.ok(weigh(u, 0).you > weigh(u, 0).them); assert.ok(!turn(u), 'el vuestro es más fácil');
});
test('it does not happen in the first attacks, nor to somebody unknown, nor while allied', () => {
  const a = city(); a.tales.length = 2; assert.ok(!turn(a)); const b = city(); b.pact!.met = 0; assert.ok(!turn(b)); const c = city(); pledge(c, 0); assert.ok(!turn(c)); const d = city(); d.chief!.mood = -3; assert.ok(!turn(d), 'quien quiere vengarse viene aquí'); const e = city(); e.pact!.gone = true; assert.ok(!turn(e));
});
test('yours go up as they are, fight there and come back as the same people', () => {
  const s = city(), n = s.citizens.length; turn(s); const who = those(s, 2).map((c) => [c.id, c.name, c.cash]); assert.equal(stand(s, true), ''); assert.notEqual(stand(s, true), ''); ok(s); assert.ok(go(s, () => s.pact!.call!.up === 2), 'no llegan'); assert.equal(s.citizens.length, n - 2); assert.equal(s.lent!.length, 2); assert.equal(s.rival!.citizens.filter((c) => c.guest !== undefined).length, 2); ok(s);
  assert.equal(s.citizens.filter((c) => c.job === 'guard').length, 4, 'nadie ocupa su sitio'); const t = load(save(s)); for (let k = 0; k < 60; k++) { step(s); step(t); } assert.equal(save(s), save(t), 'igual tras guardar');
  const trust = s.pact!.trust; assert.ok(go(s, () => !s.pact!.call), 'no acaba'); assert.ok(s.pact!.trust > trust + THIRD.tried - 2); assert.equal(s.pact!.past!.aided, 1); assert.equal(s.lent, undefined); assert.ok(!s.rival!.citizens.some((c) => c.guest !== undefined));
  for (const [id, , cash] of who) { const c = s.citizens.find((q) => q.id === id); if (c) assert.ok(c.cash >= Number(cash) - 1, 'vuelven con lo suyo'); }
  for (const [id, name] of who) { const c = s.citizens.find((q) => q.id === id); assert.ok(c ? c.name === name : s.chron.some((e) => e.text.includes(String(name)))); } assert.ok(s.chief!.mood < 0, 'el jefe lo ha visto'); books(s); books(s.rival!); ok(s);
});
test('whoever falls up there is buried here', () => {
  const s = city(), l = those(s, 2), n = s.citizens.length, dead = s.dead; lend(s, s.rival!, l, 60, 57); const g = s.rival!.citizens.find((c) => c.guest === l[0].id)!; g.health = 0; const up = s.rival!.dead; step(s); assert.equal(s.rival!.dead, up, 'allí no se cuenta'); const r = recall(s, s.rival!, ...ROAD); assert.equal(r.dead.length, 1); assert.equal(r.back.length, 1); for (let k = 0; k < 30; k++) step(s); assert.equal(s.dead, dead + 1); assert.equal(s.citizens.length, n - 1); assert.ok(s.log.some((q) => q.text.includes(`Muere ${l[0].name}`))); books(s); books(s.rival!);
});
test('leaving them alone, or not answering, has a price', () => {
  const s = city(); turn(s); const t = s.pact!.trust; assert.equal(stand(s, false), ''); assert.equal(s.pact!.trust, t - THIRD.left); assert.equal(s.pact!.past!.left, 1); assert.ok(settles(s.pact!) < 45); ok(s); const u = city(2); turn(u); assert.ok(go(u, () => !!u.pact!.call!.no, DAY)); assert.ok(go(u, () => !u.pact!.call)); assert.ok(u.chron.some((e) => e.tag === 'riv:alone')); books(u); books(u.rival!); ok(u);
});
test('if they do not trust you, they pay for it to be you', () => {
  const s = city(1, 20); s.pact!.trust = WARY - 5; const meals = total(s.rival!, 'meals'), was = crowd(s, 0); assert.ok(!turn(s)); const n = s.pact!.plot!; assert.equal(n, 5); assert.equal(total(s.rival!, 'meals'), meals - n * THIRD.paid.meals); assert.ok(Math.abs(crowd(s, 0) - was - n) < 1e-6); ok(s); assert.ok(page(s, '').includes('Han pagado a')); assert.ok(voice(s).includes('despensa')); assert.ok(tips(s).some((t) => t.id.startsWith('plot')));
  assert.ok(go(s, () => !!s.omen, DAY)); const l = s.omen!.list.length, k = amendsCost(s)!, had = total(s, k.res); assert.equal(amends(s), ''); assert.ok(total(s, k.res) < had); assert.equal(s.omen!.list.length, l - n); assert.equal(s.pact!.plot, undefined); assert.ok(s.pact!.trust >= WARY); assert.notEqual(amends(s), ''); books(s); books(s.rival!); ok(s);
});
test('whoever was helped comes down when it looks bad here', () => {
  const s = city(1, 40); s.pact!.past = { aided: 1 }; for (let i = 0; i < s.wall.length; i++) if (s.wall[i]) { s.wall[i] = 1; s.wallHp[i] = 60; } D(s).version++; s.pact!.rest.turn = 1e9; s.chief!.asked = 99; const n = s.rival!.citizens.length;
  assert.ok(go(s, () => s.pact!.guests !== undefined, DAY * 1.2), 'no vienen'); const g = s.citizens.filter((c) => c.guest !== undefined); assert.ok(g.length > 0); assert.equal(s.rival!.citizens.length, n - g.length); assert.ok(!those(s, 9).some((c) => c.guest !== undefined)); ok(s); assert.ok(page(s, '').includes('Han venido a ayudaros'));
  assert.ok(go(s, () => s.pact!.guests === undefined), 'no se van'); assert.ok(!s.citizens.some((c) => c.guest !== undefined)); assert.equal(s.pact!.past!.repaid, 1); assert.equal(s.rival!.lent, undefined); books(s); books(s.rival!); ok(s);
});
test('they remember it all', () => {
  const s = city(); assert.equal(settles(s.pact!), 45); pledge(s, 0); inform(s); assert.equal(s.pact!.past!.warned, 1); assert.ok(settles(s.pact!) > 45); s.pact!.past = { sacked: 3, left: 2 }; assert.equal(settles(s.pact!), 18); assert.ok(page(s, '').includes('Veces que los asaltasteis')); const u = city(); turn(u); u.chief!.paid = 3; u.chief!.mood = 2; assert.ok(!proposes(u), 'uno a la vez');
});
test('if the other city falls with yours up there, they come home', () => {
  const s = city(); turn(s); stand(s, true); assert.ok(go(s, () => !!s.pact!.call!.up)); const n = s.lent!.length; s.rival!.lost = true; step(s); assert.ok(s.pact!.gone); assert.equal(s.lent, undefined); for (let k = 0; k < 20; k++) step(s); assert.equal(s.pact!.call, undefined); assert.ok(n >= 1); books(s); assert.equal(cannotSend(s), 'Ya no da tiempo'); assert.ok(RIVAL.name);
});
