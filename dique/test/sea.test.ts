/** The open sea: storms seen coming, raiders and the two answers to them. */
import test from 'node:test';
import assert from 'node:assert/strict';
import { DAY, RES } from '../src/sim/data.ts';
import { tips } from '../src/sim/advisor.ts';
import { ferry } from '../src/sim/boats.ts';
import { aboard, comes, crewFor, defend, exposed, goesOut, harbor, late, odds, offshore, raid } from '../src/sim/sea.ts';
import { load, save, step } from '../src/sim/sim.ts';
import { serves, trade } from '../src/sim/towns.ts';
import { get, has, total, type State } from '../src/sim/state.ts';
import { newWorld } from '../src/sim/world.ts';

const at = (k: number, seed = 7): State => { const s = newWorld(seed); s.autoWaves = false; s.news = 1e9; if (k >= 0) trade(s, s.barges[0], s.towns[k]); return s; };
const run = (s: State, n: number, see: () => void = () => {}) => { for (let i = 0; i < n; i++) { step(s); see(); } return s; };
const books = (s: State) => { for (const r of RES) assert.ok(Math.abs(total(s, r) - (has(s.made, r) - has(s.used, r))) < 1e-3, `${r} no cuadra`); };
const said = (s: State, t: RegExp) => s.log.some((l) => t.test(l.text));

test('hugging the coast a barge runs no risk; going to a village it does', () => {
  const a = at(-1); let risk = 0; run(a, DAY * 2, () => { risk += +exposed(a, a.barges[0]); }); assert.equal(risk, 0);
  const b = at(2); run(b, DAY * 2, () => { risk += +exposed(b, b.barges[0]); }); assert.ok(risk > 100, `solo ${risk}`);
});
test('nobody comes for those who do not go out', () => { const s = at(-1); s.autoWaves = true; s.nextWave = 1e9; s.prowl = 0; run(s, 60); assert.equal(s.raiders.length, 0); assert.equal(raid(s), null); });
test('they are seen in time, and the tip asks for an answer until it gets one', () => {
  const s = at(1), r = raid(s, true)!; assert.ok(comes(s, r) > DAY * 0.3); const t = tips(s).find((q) => q.raid === r.id)!; assert.match(t.text, /Saqueadores a por/); harbor(s); assert.ok(!tips(s).some((q) => q.raid));
});
test('with nobody on board they take part of the load, and the books add up', () => {
  const s = at(0), r = raid(s, true)!; r.prey = s.barges[0].id; let hold = 0; run(s, DAY * 2, () => { hold = Math.max(hold, Object.values(r.hold).reduce((a, b) => a + b, 0)); });
  assert.ok(hold > 8 && hold <= r.crew * 10 + 3, `${hold}`); assert.ok(said(s, /se llevan/)); assert.equal(s.raiders.length, 0); assert.notEqual(s.barges[0].stuck, 'raid'); books(s);
});
test('in port nothing is lost, the coast is still served and they go out again on their own', () => {
  const s = at(0), g = s.barges[0], r = raid(s, true)!; r.prey = g.id; harbor(s); let out = 0, home = new Set<number>(); run(s, DAY * 1.5, () => { out += +exposed(s, g); if (g.phase === 'dock') home.add(g.stops[g.at].dock); });
  assert.ok(out < 60); assert.ok(home.size >= 2, 'la ronda de la costa se para'); assert.ok(!said(s, /se llevan/)); s.raiders = []; run(s, 2); assert.equal(s.harbor, false); assert.ok(goesOut(s, g));
});
test('a village left alone loses trust and people; one defended does not forget it', () => {
  const no = at(1), a = no.towns[1], r = raid(no, true)!; r.prey = a.id; const before = a.trust, folk = a.folk; run(no, DAY * 1.6); assert.ok(a.trust < before - 8 && a.folk < folk); assert.ok(said(no, /huyendo de los saqueadores/)); books(no);
  const yes = run(at(-1), 60), b = yes.towns[1], q = raid(yes, true)!; q.prey = b.id; assert.equal(defend(yes, q), ''); const g = yes.barges[0]; let most = 0; run(yes, DAY * 1.6, () => { most = Math.max(most, aboard(yes, g).length); });
  assert.ok(most >= 2, `${most} a bordo`); assert.ok(said(yes, /pone en fuga/)); assert.ok(b.trust > 55, `${b.trust}`); assert.ok(!serves(g, b), 'la barcaza no vuelve a lo suyo'); run(yes, DAY); assert.equal(aboard(yes, g).length, 0); books(yes);
});
test('guards on board are real people: they leave the wall and come back to land', () => {
  const s = at(0), g = s.barges[0]; g.escort = 2; let on = 0; run(s, DAY * 2, () => { const l = aboard(s, g); on = Math.max(on, l.length); for (const c of l) assert.ok(Math.hypot(c.x - g.x, c.y - g.y) < 1.5, 'se cae del barco'); }); assert.ok(on === 2, `${on}`);
  g.escort = 0; run(s, DAY * 1.8); assert.equal(aboard(s, g).length, 0); for (const c of s.citizens) assert.ok(s.ground[Math.round(c.y) * 128 + Math.round(c.x)] < 6 || s.road[Math.round(c.y) * 128 + Math.round(c.x)] > 0, `${c.name} en el agua`);
});
test('those called to a fight come with whatever they were carrying, and it ends up in the hold', () => {
  const s = run(at(0), 60), g = s.barges[0], c = s.citizens.find((q) => q.job === 'guard')!, r = raid(s, true)!; r.prey = g.id; c.task = null; c.carry = { res: 'stone', n: 2 }; s.made.stone = has(s.made, 'stone') + 2; books(s);
  assert.equal(defend(s, r), ''); let came = false; run(s, DAY, () => { came ||= c.aboard === g.id; }); assert.ok(came, 'se queda en tierra'); books(s);
});
test('a wounded guard is not counted, and nobody is promised who cannot go', () => {
  const s = run(at(0), 60), r = raid(s, true)!; assert.equal(crewFor(s), Math.min(3, s.crew.guard)); for (const c of s.citizens) if (c.job === 'guard') c.health = 30; assert.equal(crewFor(s), 0); assert.match(defend(s, r), /herida/); assert.equal(s.barges[0].escort, 0);
});
test('the panel knows whether the guards will be back before the next attack by land', () => {
  const s = run(at(0), 60), r = raid(s, true)!; assert.equal(late(s, r), false); s.autoWaves = true; s.nextWave = s.tick + 300; assert.equal(late(s, r), true); s.nextWave = s.tick + DAY * 5; assert.equal(late(s, r), false);
});
test('what is said beforehand is what happens: few against many lose', () => {
  const s = at(1), r = raid(s, true)!; r.crew = 6; r.hp = r.maxHp = 270; assert.ok(odds(r, 1) < 0 && odds(r, 2) < odds(r, 3)); r.crew = 2; r.hp = r.maxHp = 90; assert.ok(odds(r, 3) > 70); assert.ok(odds(r, 0) < 0);
});
test('a storm is seen coming, and whoever is out there loses part of the load', () => {
  const s = at(2), g = s.barges[0]; s.front = s.tick + 300; const t = tips(s).find((q) => q.order === 'harbor')!; assert.match(t.text, /temporal en/); run(s, 301); assert.ok(s.storm > 0 && !s.front);
  const t2 = get(s, s.towns[2].id)!; Object.assign(g, { x: 104, y: 84, phase: 'sail', path: [], cargo: { scrap: 40 }, at: g.stops.findIndex((q) => q.dock === t2.id) }); assert.ok(offshore(s, g)); const n = 40; run(s, 100); assert.ok(has(g.cargo, 'scrap') < n, 'no pierde nada');
});
test('feeding a far district from a barge that stays in port still works', () => { const s = at(0); ferry(s, s.barges[0]); harbor(s); s.raiders.push({ ...raid(at(0), true)!, id: s.id++ }); run(s, 200); assert.ok(s.harbor); });
test('a game from before opens with a quiet sea, and two equal games stay equal', () => {
  const s = at(0); run(s, 200); const o = JSON.parse(save(s)); for (const k of ['raiders', 'prowl', 'front', 'harbor']) delete o[k]; for (const g of o.barges) delete g.escort; const l = load(JSON.stringify(o)); assert.equal(l.raiders.length, 0); assert.equal(l.barges[0].escort, 0); assert.ok(l.prowl > l.tick); run(l, 400);
  const make = () => { const q = run(at(0, 9), 60), r = raid(q, true)!; defend(q, r); run(q, 1500); return save(q); }; assert.equal(make(), make()); const m = load(make()); run(m, 50);
});
