import test from 'node:test';
import assert from 'node:assert/strict';
import { tips } from '../src/sim/advisor.ts';
import { LEARN, NET, PLANS, SEES, chance, guess, learn, look, reasons, went } from '../src/sim/brain.ts';
import { found } from '../src/sim/camp.ts';
import { HAND, HEAD, MUSTER, TEMPER, answer, brood, cannotAnswer, chief, feel, furious, losses, muster } from '../src/sim/chief.ts';
import { spy } from '../src/sim/cunning.ts';
import { DAY } from '../src/sim/data.ts';
import { load, save, staff, step } from '../src/sim/sim.ts';
import { D, total, type State, type Tale } from '../src/sim/state.ts';
import { EARLY, LEAD } from '../src/sim/wild.ts';
import { GAPS, newWorld } from '../src/sim/world.ts';
import { chiefly, rules, voice } from '../src/ui/chief.ts';

const city = (seed = 1): State => { const s = newWorld(seed); s.nextWave = 1e9; for (const i of GAPS) { s.wall[i] = 2; s.wallHp[i] = 220; } D(s).version++; s.crew.guard = 4; staff(s); for (const b of s.buildings) if (b.kind === 'command') { b.stock.meals = 200; s.made.meals = (s.made.meals ?? 0) + 200; } return s; };
const past = (s: State, more: Partial<Tale> = {}) => { s.tales.push({ id: s.id++, name: `Ataque ${s.id}`, t: s.tick, side: 0, i: 74 * 128 + 60, came: { scav: 9 }, stop: 9, towers: 5, breaches: 0, left: 1, fell: 0, took: 0, who: [], more: 0, ev: 0, ...more }); };
const nine = (s: State) => look(s, () => 9), hand = (k: number, f: () => void) => { HAND.plan = () => k; try { f(); } finally { delete HAND.plan; } };
/** Up to the signs, with somebody who has already come three times. */
const signs = (s: State, k = 0, sure?: number) => { hand(k, () => { s.waveSize = 9; s.autoWaves = true; s.nextWave = s.tick + LEAD + 3; muster(s, () => 9); if (sure !== undefined) s.chief!.plan!.sure = sure; for (let n = 0; n < 9 && !s.omen; n++) step(s); }); return s.omen!; };
const old = (seed = 1, more: Partial<Tale> = {}) => { const s = city(seed); for (let k = 0; k < 3; k++) past(s, more); return s; };

test('the network that comes with the game fits what it is given', () => {
  assert.equal(NET.a.length, NET.n * SEES.length); assert.equal(NET.b.length, NET.n); assert.equal(NET.c.length, NET.n); assert.ok([...NET.a, ...NET.b, ...NET.c, NET.d].every(Number.isFinite)); assert.ok(NET.n > 0 && NET.a.length < 400, 'tiene que ser pequeña');
  const s = city(), x = nine(s); assert.equal(x.length, 9); for (const l of x) { assert.equal(l.length, SEES.length); assert.ok(l.every((v) => v >= 0 && v <= 1.6), `${l}`); const p = chance(l); assert.ok(p > 0 && p < 1); }
});
test('it knows what is good for them: a hole and more of them, never a stronger wall', () => {
  let hole = 0, wall = 0, n = 0; for (const seed of [1, 2, 3, 4]) for (const x of nine(old(seed))) { const put = (k: string, v: number) => { const y = [...x]; y[SEES.indexOf(k as 'wall')] = v; return chance(y); }; n++; hole += +(put('many', 0.8) > put('many', 0.1)); wall += +(put('wall', 1) < put('wall', 0.05)); }
  assert.ok(hole > n * 0.8, `más gente: ${hole} de ${n}`); assert.ok(wall > n * 0.8, `más muro: ${wall} de ${n}`);
});
test('it learns from this city, and forgets little by little', () => {
  const all = nine(city()), x = all[1], p = PLANS[1], a = chance(x); assert.equal(guess(p, x, []), a); let up: number[] = [], down: number[] = []; for (let k = 0; k < 4; k++) { up = learn(up, p, x, 1); down = learn(down, p, x, 0); } assert.ok(guess(p, x, up) > a && guess(p, x, down) < a); assert.equal(up.length, 6);
  assert.ok(guess(PLANS[0], all[0], up) > chance(all[0]), 'mismo lado'); assert.ok(guess(PLANS[4], all[4], up) > chance(all[4]), 'mismo truco'); assert.equal(guess(PLANS[3], all[3], up), chance(all[3]), 'lo demás no cambia'); const n = learn(up, PLANS[3], all[3], 0); assert.ok(n[0] < up[0] && LEARN.hold < 1, 'se olvida poco a poco');
});
test('the reason it gives is the one that weighs most', () => { const x = nine(old()); for (let k = 0; k < 9; k++) { const l = reasons(x, k); assert.equal(l.length, SEES.length); for (let j = 1; j < l.length; j++) assert.ok(l[j - 1][1] >= l[j][1]); } });
test('they make up their mind before the signs show, and that is what comes', () => {
  const s = old(); s.autoWaves = true; s.nextWave = s.tick + MUSTER + 2; for (let k = 0; k < 5; k++) step(s); const p = { ...s.chief!.plan! }; assert.ok(p.x.length); assert.equal(s.omen, null); assert.equal(s.side, p.side);
  s.tick = s.nextWave - LEAD - 1; for (let k = 0; k < 4; k++) step(s); assert.equal(s.omen!.side, p.side); assert.equal(s.omen!.trick, p.how);
});
test('never three times running by the same side', () => { for (let seed = 1; seed < 7; seed++) for (const side of [0, 1, 2]) { const s = city(seed); past(s, { side, breaches: 1 }); past(s, { side, breaches: 1 }); muster(s, () => 9); assert.notEqual(s.chief!.plan!.side, side); } });
test('in the first attacks they bring nothing', () => { for (let seed = 1; seed < 9; seed++) { const s = city(seed); past(s); muster(s, () => 9); assert.equal(s.chief!.plan!.how, undefined); } assert.equal(HEAD.tricks, 2); });
test('whoever is sure asks for food, and paying keeps them away', () => {
  const s = old(1, { breaches: 1 }), o = signs(s, 6, 0.8), a = s.chief!.ask!; assert.ok(o); assert.equal(a.kind, 'toll'); assert.equal(a.bluff, undefined); assert.ok(tips(s).some((t) => t.panel === 'chief')); assert.ok(chiefly(s).includes('Pagar')); const m = total(s, 'meals'), at = s.nextWave, w = s.waveSize;
  assert.equal(answer(s, true), ''); assert.equal(s.omen, null); assert.equal(s.nextWave, at + TEMPER.calm); assert.ok(Math.abs(total(s, 'meals') - (m - a.bag.meals!)) < 1e-6); assert.ok(s.chief!.mood > 0); assert.ok(s.waveSize > w, 'pagar los alimenta'); assert.equal(s.chief!.paid, 1); assert.notEqual(answer(s, true), '');
});
test('saying no to somebody who means it brings the attack', () => { const s = old(1, { breaches: 1 }); signs(s, 6, 0.8); assert.equal(answer(s, false), ''); assert.ok(s.omen); assert.equal(s.chief!.ask, undefined); });
test('and to somebody who is bluffing, does not', () => {
  const s = old(1, { breaches: 1 }); signs(s, 0, 0.1); assert.equal(s.chief!.ask?.bluff, true); assert.ok(!chiefly(s).includes('farol: si'), 'no se dice hasta que alguien lo cuenta'); const at = s.nextWave; s.chief!.ask!.until = s.tick; s.tick += 10 - (s.tick % 10); brood(s);
  assert.equal(s.omen, null); assert.equal(s.nextWave, at + TEMPER.back); assert.equal(s.chief!.bluffs, 1);
});
test('after losing time after time they may offer peace, and leave what they promised', () => {
  let n = 0; for (let seed = 1; seed < 13; seed++) { const s = old(seed); assert.equal(losses(s), 3); signs(s, 0, 0.1); const a = s.chief!.ask!; if (a.kind !== 'peace') continue; n++; const w = s.waveSize, scrap = total(s, 'scrap'); assert.equal(answer(s, true), ''); assert.equal(s.omen, null); assert.ok(s.waveSize > w); assert.ok(total(s, 'scrap') >= scrap + a.bag.scrap! - 1e-6); }
  assert.ok(n > 1 && n < 12, `${n} de 12`);
});
test('they do not ask twice running', () => { const s = old(1, { breaches: 1 }); signs(s, 6, 0.8); assert.ok(s.chief!.ask); answer(s, false); s.omen = null; delete s.chief!.plan; past(s, { breaches: 1 }); signs(s, 6, 0.8); assert.equal(s.chief!.ask, undefined); });
test('whoever has had their camp burnt does not talk, and is even after coming', () => {
  const s = old(1, { breaches: 1 }); feel(s, TEMPER.burnt); assert.ok(furious(chief(s))); signs(s, 6, 0.8); assert.equal(s.chief!.ask, undefined); assert.ok(!voice(s).includes('Quemasteis'), 'no se dice lo que no ha pasado'); s.wild.gone = { raid: 1 }; assert.ok(voice(s).includes('Quemasteis')); delete s.omen!.eye;
  s.nextWave = s.omen!.at = s.tick; step(s); assert.ok(s.chron.some((q) => q.tag === 'revenge')); for (const f of s.foes) f.hp = 0; s.wave!.killed = 0; for (let k = 0; k < 40 && s.wave; k++) step(s); assert.equal(s.wave, null); assert.ok(!furious(s.chief!)); assert.ok(s.chief!.own.length);
});
test('their watcher tells whoever catches them what they are up to', () => {
  const s = old(1, { breaches: 1 }), o = signs(s, 0, 0.1); assert.ok(o.eye); const c = s.citizens[0]; o.eye!.by = [c.id]; c.x = o.eye!.i % 128; c.y = o.eye!.i >> 7; spy(s); assert.equal(s.chief!.plan!.known, true); const h = chiefly(s); assert.ok(h.includes('El ojeador lo ha contado')); assert.ok(h.includes('Va de farol'));
});
test('a plan is dropped when there is no longer any attack', () => { const s = old(); signs(s, 0, 0.8); found(s, 0, 0); s.chief!.ask = undefined; s.wild.truce = 1; s.omen = null; s.nextWave = s.tick + LEAD - 2; step(s); assert.equal(s.wild.truce, undefined); assert.ok(!s.chief!.plan || s.nextWave - s.tick < MUSTER); });
test('tempers cool with the days', () => { const s = city(); feel(s, -9); assert.equal(chief(s).mood, -3); s.tick = DAY * 3; brood(s); assert.ok(chief(s).mood > -3); });
test('it goes on the same after saving', () => { const s = old(2, { breaches: 1 }); signs(s, 6, 0.8); const t = load(save(s)); for (let k = 0; k < 900; k++) { step(s); step(t); } assert.deepEqual(t.chief, s.chief); assert.deepEqual(t.omen, s.omen); });
test('games from before there was anybody in charge get one', () => { const s = city(5); delete s.chief; const t = load(save(s)); for (let k = 0; k < 12; k++) step(t); assert.ok(t.chief!.name); });
test('what is said reads well whatever happens', () => {
  for (const k of PLANS.keys()) for (const sure of [0.1, 0.4, 0.9]) for (const known of [undefined, true] as const) { const s = old(3 + k, { breaches: k % 2 }); signs(s, k, sure); if (known) s.chief!.plan!.known = known; for (const h of [chiefly(s), rules(s), voice(s)]) assert.ok(!/undefined|NaN|null/.test(h), h); if (s.chief!.ask) assert.equal(cannotAnswer(s, false), ''); }
  assert.ok(voice(city()).length > 10); assert.equal(went({ breaches: 0, fell: 0, took: 0, left: 1, who: [] }), 0); assert.ok(EARLY < LEAD);
});
