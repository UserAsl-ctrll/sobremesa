/** Laws, who decides, currents, rumours and the chronicle. */
import test from 'node:test';
import assert from 'node:assert/strict';
import { DAY, RES } from '../src/sim/data.ts';
import { NOTES, chainOf, lately, mark, stories } from '../src/sim/chronicle.ts';
import { answer, met, wants } from '../src/sim/groups.ts';
import { charterTo, propose, repeal, toll, vote } from '../src/sim/politics.ts';
import { rumors, talk } from '../src/sim/rumor.ts';
import { CHARTERS, CURRENTS, KNOBS, LAWS, comply, faults, knobs, lawOf, leans, rule, shares, stale } from '../src/sim/rules.ts';
import { load, save, step } from '../src/sim/sim.ts';
import { remember } from '../src/sim/society.ts';
import { hurtBuilding, launch } from '../src/sim/threat.ts';
import { has, total, type State } from '../src/sim/state.ts';
import { newWorld } from '../src/sim/world.ts';

const quiet = (seed = 7): State => { const s = newWorld(seed); s.autoWaves = false; s.prowl = s.news = 1e9; return s; };
const run = (s: State, n: number) => { for (let i = 0; i < n; i++) step(s); return s; };
const now = (s: State, id: string) => { const was = s.charter; s.charter = 'experts'; s.settle = 0; stale(s); assert.equal(propose(s, id), ''); s.charter = was; stale(s); };

test('the data is sound, and a mistake is told in plain words', () => {
  assert.deepEqual(faults(), []);
  const bad = faults([{ ...LAWS[0], id: 'x', mods: { nada: 2 } as never, likes: { nadie: 1 } }]); assert.ok(bad.some((q) => /no existe el mando «nada»/.test(q))); assert.ok(bad.some((q) => /no existe la corriente «nadie»/.test(q)));
});
test('every knob is turned by something, and every law pleases someone and annoys someone', () => {
  const used = new Set([...LAWS, ...CHARTERS, ...CURRENTS.flatMap((c) => [c.love, c.hate])].flatMap((q) => Object.keys(q.mods))); for (const k of Object.keys(KNOBS)) assert.ok(used.has(k), k);
  for (const l of LAWS) { assert.ok(Object.values(l.likes).some((n) => n > 0), l.id); assert.ok(Object.values(l.likes).some((n) => n < 0), l.id); }
});
test('with no laws nothing changes', () => { const s = quiet(); for (const k of Object.keys(KNOBS)) assert.equal(knobs(s)[k as 'farm'], 1, k); });
test('an assembly votes and takes its time; what the numbers say goes at once', () => {
  const s = quiet(); run(s, 60); const id = LAWS.find((l) => vote(s, l).yes >= 0.6)!.id; assert.equal(propose(s, id), ''); assert.equal(s.laws.length, 0); assert.match(propose(s, LAWS.find((l) => l.id !== id)!.id), /se está votando/); run(s, DAY * 0.55); assert.equal(s.laws[0].id, id); assert.ok(s.citizens.some((c) => c.memory.some((m) => m.kind === 'lawGood')));
  const e = quiet(); charterTo(e, 'experts'); assert.match(propose(e, 'quota'), /esperar/); e.settle = 0; propose(e, 'quota'); assert.equal(e.laws.length, 1);
});
test('a law nobody wants does not pass', () => { const s = quiet(); for (const c of CURRENTS) s.trust[c.id] = 20; const l = [...LAWS].sort((a, b) => vote(s, a).yes - vote(s, b).yes)[0]; assert.ok(vote(s, l).yes < 0.5); propose(s, l.id); s.bill!.at = s.tick + 1; run(s, 20); assert.equal(s.laws.length, 0); assert.ok(s.log.some((q) => /^No sale/.test(q.text))); });
test('it is obeyed as far as there is support, guards and few against', () => {
  const s = quiet(), l = lawOf('fallow'); s.legitimacy = 80; s.crew.guard = 4; const high = comply(s, l); s.legitimacy = 20; s.crew.guard = 0; const low = comply(s, l); assert.ok(high > low + 0.3, `${high} ${low}`);
  now(s, 'fallow'); const weak = rule(s, 'farm'); s.legitimacy = 80; s.crew.guard = 4; stale(s); assert.ok(rule(s, 'farm') < weak); assert.ok(weak < 1);
});
test('laws do what they say: the harvest, the lights and the size of what comes', () => {
  const eff = (id?: string) => { const s = quiet(); if (id) now(s, id); run(s, 200); return s; }, a = eff(), b = eff('seeds'), g = (s: State) => s.buildings.find((q) => q.kind === 'greenhouse')!.eff;
  assert.ok(g(b) > g(a) || g(a) === 0); const d = eff('dark'); assert.ok(d.grid.demand < a.grid.demand); assert.ok(rule(d, 'attract') < 1);
});
test('no more laws than fit, and changing who decides drops what does not', () => { const s = quiet(); s.charter = 'command'; for (const l of LAWS.slice(0, 6)) assert.equal(propose(s, l.id), ''); assert.match(propose(s, LAWS[6].id), /no caben/); assert.equal(charterTo(s, 'assembly'), ''); assert.equal(s.laws.length, 4); });
test('a law that cannot be paid for lapses, and money only leaves through the books', () => { const s = quiet(); now(s, 'seeds'); const cash = s.treasury; toll(s); assert.equal(s.treasury, cash - lawOf('seeds').upkeep); s.treasury = 0; toll(s); assert.equal(s.laws.length, 0); });
test('command is obeyed today and remembered every day', () => {
  const s = quiet(); charterTo(s, 'command'); assert.equal(comply(s, lawOf('dark')) , 1); s.citizens.forEach((c) => assert.ok(c.memory.some((m) => m.kind === 'command'))); toll(s); toll(s); assert.ok(s.citizens[0].memory.find((m) => m.kind === 'command')!.n > 2);
  charterTo(s, 'assembly'); assert.ok(s.citizens[0].memory.some((m) => m.kind === 'heard'));
});
test('those who resent a law gather and ask for that one to go; doing it settles it', () => {
  const s = quiet(); now(s, 'long'); const ev = s.laws[0].ev; for (const c of s.citizens.slice(0, 12)) { c.memory = []; remember(s, c, 'lawBad', ev); }
  run(s, 20); const g = s.groups.find((q) => q.topic === 'law')!; assert.ok(g, 'no se juntan'); assert.equal(g.law, 'long'); assert.equal(wants(g), 'que quites «Turno largo»'); assert.equal(chainOf(s, g.ev!).map((e) => e.tag)[0], 'law:long');
  assert.equal(answer(s, g.id, 'yes'), ''); assert.ok(!met(s, g)); repeal(s, 'long'); assert.ok(met(s, g)); run(s, 20); assert.equal(g.phase, 'pact');
});
test('politics follows the work: change the job and the current changes', () => {
  const s = run(quiet(), 60), c = s.citizens.find((q) => q.job === 'work')!; c.job = 'haul'; assert.equal(leans(s, c), 'dock'); c.job = 'build'; assert.equal(leans(s, c), 'silt'); assert.ok(Math.abs(Object.values(shares(s)).reduce((a, b) => a + b, 0) - 1) < 1e-9);
});
test('a current that is fed up shows in the work', () => { const s = quiet(); s.trust.dock = 10; stale(s); assert.ok(rule(s, 'barge') < 0.7); s.trust.dock = 90; stale(s); assert.ok(rule(s, 'barge') > 1.1); });
test('what one lived through reaches others, weaker and with a name; living it yourself is another matter', () => {
  const s = quiet(); s.citizens.forEach((c) => { c.memory = []; c.x = 62; c.y = 60; c.act = 'idle'; }); const a = s.citizens[0]; remember(s, a, 'breach', 5); for (let i = 0; i < 400; i++) rumors(s);
  const l = s.citizens.filter((c) => c.memory.some((m) => m.told)); assert.ok(l.length > 1 && l.length < s.citizens.length, `${l.length}`); for (const c of l) { assert.ok(c.memory[0].n < 0.75); assert.equal(c.memory[0].by, 5); }
  assert.deepEqual(talk(s)[0], { kind: 'breach', lived: 1, told: l.length }); remember(s, l[0], 'breach'); assert.equal(l[0].memory[0].told, undefined);
});
test('a single loudspeaker slows them down', () => { const one = (seed: number, id?: string) => { const s = quiet(seed); if (id) now(s, id); s.citizens.forEach((c, i) => { c.memory = []; c.x = 62; c.y = 60; c.act = 'idle'; if (i < 6) remember(s, c, 'breach'); }); for (let i = 0; i < 12; i++) rumors(s); return s.citizens.filter((c) => c.memory.some((m) => m.told)).length; }, n = (id?: string) => [1, 2, 3, 4, 5].reduce((k, q) => k + one(q, id), 0); assert.ok(n('voice') < n() * 0.7, `${n('voice')} ${n()}`); });
test('the chronicle ties one thing to the next', () => {
  const s = quiet(); launch(s, 4); const p = s.buildings.find((b) => b.kind === 'pump')!; hurtBuilding(s, p, 1e6); const f = lately(s, ['fell:pump'], 1); assert.deepEqual(chainOf(s, f).map((e) => e.tag), ['wave', 'fell:pump']); assert.equal(stories(s)[0].length, 2); assert.ok(s.notes.includes('spare'));
});
test('entries point back in time, and a missing cause breaks nothing', () => { const s = quiet(); s.nextWave = 100; s.autoWaves = true; run(s, DAY * 4); for (const e of s.chron) { const w = s.chron.find((q) => q.id === e.why); if (w) assert.ok(w.t <= e.t && w.id < e.id, `${w.tag} > ${e.tag}`); } const id = mark(s, 'x', 'x', 'info', 999999); assert.equal(chainOf(s, id).length, 1); assert.ok(s.chron.length <= 160); });
test('every note can be earned', () => { for (const n of NOTES) { const s = quiet(); mark(s, n.on.endsWith(':') ? `${n.on}quota` : n.on, 'x'); assert.ok(s.notes.length === 1, n.id); } });
test('it is saved as it is, older games open, and the same orders give the same city', () => {
  const s = quiet(); s.autoWaves = true; now(s, 'quota'); s.citizens.slice(0, 9).forEach((c) => remember(s, c, 'breach')); run(s, 700); const t = load(save(s)); run(s, 900); run(t, 900); assert.equal(save(s), save(t));
  const o = JSON.parse(save(quiet())); for (const k of ['laws', 'bill', 'charter', 'settle', 'trust', 'chron', 'notes']) delete o[k]; const q = load(JSON.stringify(o)); assert.equal(q.charter, 'assembly'); run(q, 60);
  o.laws = [{ id: 'ya-no-existe', since: 0, ev: 0 }]; o.charter = 'nadie'; const z = load(JSON.stringify(o)); assert.equal(z.laws.length, 0); run(z, 60);
  for (const r of RES) assert.ok(Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)) < 1e-3, r);
});
test('whoever goes thirsty next to a full shop leaves it written why', () => {
  const s = quiet(); s.citizens.forEach((c) => { c.cash = 0; c.thirst = 90; c.act = 'idle'; c.memory = []; }); s.wage = 0; run(s, 90);
  const e = s.chron.find((q) => q.tag === 'denied:water'); assert.ok(e, 'nadie lo apunta'); assert.equal(e.text, 'Hay quien no puede pagar el agua');
});
