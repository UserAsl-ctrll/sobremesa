import test from 'node:test';
import assert from 'node:assert/strict';
import { ALLY, allying, crew, faith, feign, inform, meeting, pledge, proposes, quit, tempted, those, weigh } from '../src/sim/ally.ts';
import { tips } from '../src/sim/advisor.ts';
import { HAND, TEMPER, answer, chief, demand, feel, furious, muster } from '../src/sim/chief.ts';
import { cannotGo, found as trail } from '../src/sim/camp.ts';
import { hunt, spied, spy } from '../src/sim/cunning.ts';
import { DAY, RES } from '../src/sim/data.ts';
import { found } from '../src/sim/rival.ts';
import { load, save, staff, step } from '../src/sim/sim.ts';
import { D, has, total, type State, type Tale } from '../src/sim/state.ts';
import { LEAD } from '../src/sim/wild.ts';
import { GAPS, newWorld } from '../src/sim/world.ts';
import { chiefly, voice } from '../src/ui/chief.ts';

const past = (s: State, more: Partial<Tale> = {}) => { s.tales.push({ id: s.id++, name: `Ataque ${s.id}`, t: s.tick, side: 0, i: 74 * 128 + 60, came: { scav: 9 }, stop: 9, towers: 5, breaches: 0, left: 1, fell: 0, took: 0, who: [], more: 0, ev: 0, ...more }); };
/** A walled city that knows the other one, has been attacked three times and has kept one deal. */
const city = (seed = 1, tier = 2): State => {
  const s = newWorld(seed); found(s); s.pact!.met = 1; s.autoWaves = false; s.nextWave = 1e9; s.news = 1e9; for (const i of GAPS) { s.wall[i] = tier; s.wallHp[i] = 220; } D(s).version++; s.crew.guard = 6; staff(s);
  for (const b of s.buildings) if (b.kind === 'command') { b.stock.meals = 200; s.made.meals = (s.made.meals ?? 0) + 200; } for (let k = 0; k < 3; k++) past(s); const c = chief(s); c.paid = 1; c.mood = 1; s.waveSize = 14; return s;
};
const books = (s: State) => { for (const r of RES) assert.ok(Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)) < 1e-3, `${r}: no cuadra`); };
/** Allied, with what they have decided put by hand, and up to the day. */
const day = (s: State, trap: boolean) => { pledge(s, 0); const a = s.chief!.ally!; a.set = true; if (trap) { const w = weigh(s); a.plan = { side: 1, sure: 0.6, x: w.x[3], why: 'wall' }; } s.tick = a.at - (a.at % 10); s.tick += 10; return a; };
const go = (s: State, until: () => boolean, most = DAY * 2) => { let k = 0; while (!until() && k++ < most) step(s); return until(); };

test('it is only proposed after a deal, by somebody who is not angry, and about a city that is known', () => {
  const s = city(); assert.ok(proposes(s)); s.chief!.paid = 0; assert.ok(!proposes(s)); s.chief!.paid = 1; s.chief!.mood = -0.5; assert.ok(!proposes(s)); s.chief!.mood = 1; s.pact!.met = 0; assert.ok(!proposes(s)); s.pact!.met = 1; s.pact!.gone = true; assert.ok(!proposes(s)); s.pact!.gone = false;
  s.chief!.past = { broke: 9 }; assert.ok(!proposes(s), 'quien os traicionó no vuelve a pedirlo'); s.chief!.past = { sold: 1 }; assert.ok(!proposes(s)); s.chief!.past = { joint: 1 }; assert.ok(!proposes(s), 'hace falta otro trato'); s.chief!.paid = 2; assert.ok(proposes(s));
});
/** With nothing else on their mind: going for the other city alone is in third.test.ts. */
const offer = (s: State) => { s.pact!.rest.turn = 1e9; HAND.plan = () => 0; try { s.autoWaves = true; s.nextWave = s.tick + LEAD + 3; for (let k = 0; k < 9 && !s.omen; k++) step(s); } finally { delete HAND.plan; } return s.chief!.ask!; };
test('it comes instead of the attack, and saying yes stops it', () => {
  const s = city(), a = offer(s); assert.equal(a.kind, 'ally'); assert.ok(tips(s).some((t) => t.panel === 'chief' && t.text.includes('alianza'))); const h = chiefly(s); assert.ok(h.includes('Aceptar la alianza') && h.includes('puede traicionaros') && h.includes('Los') || h.includes('compara los dos muros')); assert.equal(answer(s, true), '');
  assert.equal(s.omen, null); assert.ok(s.chief!.ally); assert.equal(s.chief!.ally!.n, 3); assert.ok(s.nextWave >= s.chief!.ally!.at + ALLY.calm); trail(s, 0, 0); if (s.camp) assert.equal(cannotGo(s, 'steal'), 'Ahora vais juntos');
});
test('saying no leaves things as they were', () => { const s = city(); offer(s); assert.equal(answer(s, false), ''); assert.ok(s.omen); assert.equal(s.chief!.ally, undefined); });
test('they go for the easier wall: fewer guards at home make you easier, and a better wall harder', () => {
  let more = 0, wall = 0, n = 0; for (const seed of [1, 2, 3, 4, 5]) { const s = city(seed); pledge(s, 0); n++; more += +(weigh(s, 4).you >= weigh(s, 2).you - 1e-9); const was = weigh(s).you; for (let i = 0; i < s.wall.length; i++) if (s.wall[i]) { s.wall[i] = 3; s.wallHp[i] = 420; } D(s).version++; wall += +(weigh(s).you < was); }
  assert.ok(more >= n - 1, `gente fuera ${more} de ${n}`); assert.equal(wall, n);
});
test('what decides it is the two walls and what you owe each other, with no dice', () => {
  const s = city(); pledge(s, 0); const w = weigh(s), f = faith(s.chief!); assert.equal(tempted(s, { ...w, you: 0.5, them: 0.5 - f - 0.01 }), true); assert.equal(tempted(s, { ...w, you: 0.5, them: 0.5 - f + 0.01 }), false); s.chief!.past = { joint: 2 }; assert.ok(faith(s.chief!) > f);
  s.tick = s.chief!.ally!.at - LEAD; s.tick += (10 - (s.tick % 10)) % 10; const t = load(save(s)); allying(s); allying(t); assert.ok(s.chief!.ally!.set); assert.deepEqual(s.chief!.ally, t.chief!.ally); assert.equal(!!s.chief!.ally!.plan, tempted(s)); assert.notEqual(crew(s, 4), '', 'ya no se cambia');
});
test('their watcher tells which of the two it is', () => {
  for (const trap of [true, false]) {
    const s = city(); pledge(s, 0); const a = s.chief!.ally!; a.set = true; a.eye = { i: 60 * 128 + 62, by: [] }; if (trap) a.plan = { side: 1, how: 'smoke', sure: 0.6, x: Array(13).fill(0.5) }; s.tick = a.at - LEAD; assert.equal(spied(s), a); assert.ok(tips(s).some((t) => t.id.startsWith('eye') && t.panel === 'chief')); assert.equal(hunt(s), ''); const c = s.citizens.find((q) => a.eye!.by.includes(q.id))!; c.x = 62; c.y = 60; spy(s);
    assert.ok(a.known); assert.equal(a.eye, undefined); assert.ok(!s.citizens.some((q) => q.act === 'hunt')); const h = chiefly(s); assert.equal(h.includes('Es una trampa'), trap); assert.equal(h.includes('Va en serio'), !trap); assert.equal(h.includes('Fingir'), trap); assert.equal(tips(s).some((t) => t.id.startsWith('trap')), trap); if (trap) assert.equal(a.plan!.how, undefined);
  }
});
test('if they turn, the attack is real and comes with your guard out', () => {
  const s = city(); s.autoWaves = true; const a = day(s, true); assert.ok(go(s, () => !!a.by, 40)); assert.equal(a.by!.length, 3); assert.ok(meeting(s, s.citizens.find((c) => c.id === a.by![0])!) >= 0); assert.ok(go(s, () => !s.chief!.ally)); assert.ok(s.chief!.past!.broke); assert.ok(go(s, () => !!s.omen, 5)); assert.equal(s.omen!.side, 1); assert.ok(tips(s).some((t) => t.id.startsWith('broke')));
  assert.ok(voice(s).includes('puerta abierta')); assert.ok(go(s, () => !!s.wave, DAY / 2)); assert.equal(s.wave!.side, 1); assert.equal(s.rival!.foes.length, 0); assert.equal(s.pact!.trust > 40, true, 'Cabecera no se entera'); books(s);
});
test('whoever knows it can wait for them at home', () => {
  const s = city(); s.autoWaves = true; const a = day(s, true); assert.notEqual(feign(s), '', 'sin saberlo no se puede'); a.known = true; assert.equal(feign(s), ''); assert.ok(go(s, () => !s.chief!.ally, 40)); assert.ok(!s.citizens.some((c) => c.act === 'camp')); assert.ok(go(s, () => !!s.omen, 5)); assert.equal(s.omen!.trick, undefined); assert.ok(s.log.some((q) => q.text.includes('ha picado')));
});
test('if they keep their word, the other city is attacked in its own game', () => {
  let won = 0, lost = 0; for (const seed of [1, 2, 3, 4]) {
    const s = city(seed); if (seed % 2) s.waveSize = 40; else s.waveSize = 1; const a = day(s, false), size = s.rival!.waveSize, meals = s.citizens.length; assert.ok(go(s, () => !!a.fight), `${seed} no llegan`); assert.ok(s.rival!.foes.length > 2); assert.equal(s.pact!.trust < 15, true); assert.equal(s.rival!.chief!.name, s.chief!.name); assert.ok(chiefly(s).includes('Mirar el asalto'));
    const u = load(save(s)); for (let k = 0; k < 50; k++) { step(s); step(u); } assert.equal(save(s), save(u), 'igual tras guardar');
    assert.ok(go(s, () => !s.chief!.ally)); assert.equal(s.rival!.waveSize, size); assert.ok(!s.citizens.some((c) => c.act === 'camp')); assert.ok(s.citizens.length <= meals); books(s); books(s.rival!);
    if (s.chief!.past?.joint) { won++; assert.ok(s.pact!.rest.dam > s.tick); assert.equal(s.pass, 1); for (let k = 0; k < DAY * 2; k++) step(s); assert.equal(s.pass, 1, 'la presa sigue abierta'); } else { lost++; assert.ok(s.log.some((q) => q.text.includes('ha aguantado')) || s.pact!.gone); }
  }
  assert.ok(won > 0 && lost > 0, `ganan ${won}, pierden ${lost}`);
});
test('telling the other city makes one friend and one enemy', () => { const s = city(); pledge(s, 0); const t = s.pact!.trust, w = s.waveSize; assert.equal(inform(s), ''); assert.equal(s.pact!.trust, t + ALLY.sold); assert.ok(s.waveSize < w); assert.ok(furious(s.chief!)); assert.equal(s.chief!.ally, undefined); assert.ok(voice(s).includes('vendisteis')); assert.ok(!proposes(s)); assert.notEqual(inform(s), ''); });
test('it can be called off, and it ends by itself if nobody can go or there is nothing left up there', () => {
  const s = city(); pledge(s, 0); assert.equal(quit(s), ''); assert.ok(s.nextWave <= s.tick + ALLY.back); const t = city(); t.crew.guard = 0; staff(t); const a = day(t, false); for (const c of t.citizens) if (c.job === 'guard') c.job = 'work'; assert.equal(those(t, 3).length, 0); allying(t); assert.ok(t.chief!.ally, 'esperan un rato'); t.tick = a.at + ALLY.late + 10; allying(t); assert.equal(t.chief!.ally, undefined); assert.ok(a);
  const u = city(); pledge(u, 0); u.pact!.gone = true; allying(u); assert.equal(u.chief!.ally, undefined); feel(u, TEMPER.even); demand(u); muster(u, () => 5);
});
test('every page of it reads well', () => {
  const s = city(); offer(s); const ok = () => { for (const h of [chiefly(s), voice(s), ...tips(s).map((t) => t.text)]) assert.ok(!/undefined|NaN|null/.test(h), h); }; ok(); answer(s, true); ok(); for (const n of [0, 1, 2]) { crew(s, ALLY.folk[n]); assert.equal(s.chief!.ally!.n, ALLY.folk[n]); ok(); } const a = s.chief!.ally!; a.set = true; ok(); a.eye = { i: 60 * 128 + 62, by: [] }; ok(); a.eye.by = [s.citizens[0].id]; ok(); delete a.eye; a.known = true; ok(); a.plan = { side: 2, sure: 0.5, x: [] }; ok(); a.feign = true; ok(); delete a.plan; a.by = [s.citizens[0].id, s.citizens[1].id]; ok(); a.fight = s.tick; ok();
});
