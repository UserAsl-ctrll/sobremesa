import { test } from 'node:test';
import assert from 'node:assert/strict';
import { isDeepStrictEqual } from 'node:util';
import { DAY, KIND, TOPICS, type MemoryKind, type Topic } from '../src/sim/data.ts';
import { newWorld } from '../src/sim/world.ts';
import { begin, build, load, save, step } from '../src/sim/sim.ts';
import { X, Y, cashTotal, get, type Group, type State } from '../src/sim/state.ts';
import { ASKS, answer, gathered, members, met, trustNeeded, wants } from '../src/sim/groups.ts';
import { disperse, remember } from '../src/sim/society.ts';
import { tips } from '../src/sim/advisor.ts';
import { narrow } from '../src/sim/economy.ts';
import { ruin } from '../src/sim/threat.ts';

const run = (s: State, n: number) => { for (let k = 0; k < n; k++) step(s); return s; };
/** A world where some people remember the same thing. */
function upset(kind: MemoryKind, n = 10, set: (s: State) => void = () => {}) {
  const s = newWorld(5); s.autoWaves = false; set(s);
  for (const c of s.citizens.slice(0, n)) for (let k = 0; k < 4; k++) remember(s, c, kind);
  run(s, 20); return { s, g: s.groups[0] as Group | undefined };
}
const kinds = (s: State, g: Group) => new Set(members(s, g).flatMap((c) => c.memory.map((m) => m.kind)));

test('people who remember the same thing gather, choose who speaks and ask for something still undone', () => {
  const { s, g } = upset('priceShock');
  assert.ok(g); assert.equal(g.topic, 'prices'); assert.equal(g.ask, 'cap'); assert.equal(members(s, g).length, 10);
  assert.ok(members(s, g).some((c) => c.id === g.lead)); assert.ok(!met(s, g));
  assert.ok(tips(s).some((t) => t.id.startsWith('group') && t.text.includes(wants(g))));
  assert.equal(upset('priceShock', 3).g, undefined, 'tres no son un grupo');
  assert.equal(upset('priceShock', 10, (q) => { q.cap = 1.3; q.subsidy = 0.5; }).g, undefined, 'piden lo que ya tienen');
});
test('a kept word is remembered for good, a broken one against you, and silence too', () => {
  const a = upset('priceShock'); assert.equal(answer(a.s, a.g!.id, 'yes'), ''); a.s.cap = 1.4; run(a.s, 40); assert.equal(a.g!.phase, 'pact');
  run(a.s, DAY * 3.1); assert.ok(!a.s.groups.includes(a.g!)); assert.ok(a.s.citizens.some((c) => c.memory.some((m) => m.kind === 'kept')));
  const b = upset('priceShock'); answer(b.s, b.g!.id, 'yes'); b.s.cap = 1.4; run(b.s, 40); b.s.cap = 2.5; run(b.s, 20);
  assert.equal(b.g!.phase, 'strike'); assert.ok(kinds(b.s, b.g!).has('broken'));
  const c = upset('priceShock'); run(c.s, DAY + 20); assert.equal(c.g!.phase, 'strike'); assert.ok(kinds(c.s, c.g!).has('passed'));
});
test('a strike empties the workplaces, except water, food and health; giving in ends it', () => {
  const { s, g } = upset('priceShock', 24); assert.equal(answer(s, g!.id, 'no'), ''); run(s, 60);
  const l = members(s, g!), key = ['pump', 'purifier', 'greenhouse', 'bakery', 'clinic'], out = l.filter((c) => gathered(s, c));
  assert.ok(out.length > 5); assert.ok(out.every((c) => c.act !== 'work')); assert.ok(l.every((c) => !key.includes(get(s, c.work)?.kind ?? '') || !gathered(s, c)));
  assert.equal(answer(s, g!.id, 'yes'), ''); assert.ok(l.every((c) => !gathered(s, c)));
});
test('settling for less takes support, and the angriest third walks out', () => {
  const { s, g } = upset('priceShock'); s.legitimacy = trustNeeded(s, g!) - 1; assert.notEqual(answer(s, g!.id, 'half'), '');
  s.legitimacy = 95; assert.equal(answer(s, g!.id, 'half'), ''); assert.equal(g!.n, 1.7); assert.equal(members(s, g!).length, 7);
});
test('those who live or work far from any shop ask for one there, and it is enough to build it', () => {
  const s = newWorld(5), q = s.buildings.find((b) => b.kind === 'quarry')!; s.autoWaves = false; run(s, 60);
  for (const c of s.citizens.slice(0, 8)) { c.work = q.id; c.job = 'work'; for (let k = 0; k < 4; k++) remember(s, c, 'hunger'); }
  while (s.tick % 20 !== 19) s.tick++; step(s); const g = s.groups[0];
  assert.equal(g?.ask, 'near'); assert.equal(g.place, 'quarry'); assert.ok(Math.abs(X(g.site) - q.x) + Math.abs(Y(g.site) - q.y) < 10); answer(s, g.id, 'yes');
  let ok = false; for (let r = 1; r < 12 && !ok; r++) for (let x = q.x - r; x <= q.x + r && !ok; x++) for (let y = q.y - r; y <= q.y + r && !ok; y++) ok = !build(s, 'market', x, y);
  assert.ok(ok); run(s, DAY * 2.6); assert.ok(!s.groups.includes(g) && s.citizens.some((c) => c.memory.some((m) => m.kind === 'kept')), `sigue en ${g.phase}`);
});
test('force breaks a strike, and whoever suffers it asks you never to do it again', () => {
  const { s, g } = upset('priceShock', 14); answer(s, g!.id, 'no'); run(s, 40); disperse(s); run(s, 20);
  assert.ok(!s.groups.includes(g!)); const f = s.groups.find((q) => q.topic === 'street'); assert.equal(f?.ask, 'force');
  answer(s, f!.id, 'yes'); run(s, 20); assert.equal(f!.phase, 'pact'); disperse(s); run(s, 20); assert.equal(f!.phase, 'strike');
});
test('every topic can be asked and answered, the money adds up, and old games still load', () => {
  for (const t of Object.keys(TOPICS) as Topic[]) for (const k of TOPICS[t].asks) { const a = ASKS[k], s = newWorld(1); assert.ok(a.text(a.full(s)).length > 5 && Number.isFinite(a.now(s)) && a.show(a.now(s)).length); const w = typeof a.do === 'function' ? a.do(s) : a.do; assert.ok(w.text && (w.panel || w.build === 'wall' || KIND[w.build!])); }
  const s = begin(9), old = JSON.parse(save(s)); delete old.groups; delete old.quiet; delete old.forced; for (const c of old.citizens) delete c.group;
  const b = load(JSON.stringify(old)); run(b, DAY * 3); run(s, DAY * 3); assert.ok(isDeepStrictEqual(JSON.parse(save(b)), JSON.parse(save(s)))); assert.ok(Math.abs(cashTotal(s) - s.cashIn) < 1e-4);
});
test('advice follows the step that fails: no more of what is already piling up', () => {
  const s = begin(7), pump = s.buildings.find((b) => b.kind === 'pump')!; assert.equal(narrow(s, 'water') === 'pump' || narrow(s, 'water') === 'purifier', true);
  const pure = s.buildings.find((b) => b.kind === 'purifier')!; Object.assign(pure, { staff: 1, power: 1 }); pure.stock.rawWater = 0; Object.assign(pump, { staff: 1, power: 1 }); assert.equal(narrow(s, 'water'), 'pump'); pure.stock.rawWater = 14; assert.equal(narrow(s, 'water'), 'purifier');
  ruin(s, pump); assert.equal(narrow(s, 'water'), 'pump'); assert.equal(tips(s)[0].build, 'pump');
});
