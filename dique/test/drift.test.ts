import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DAY, KIND, RES, RES_INFO, type Kind } from '../src/sim/data.ts';
import { tips } from '../src/sim/advisor.ts';
import { DRIFTS, SENSES, cure, driftFaults, driftOf, drifts, embrace, fits, signs, turned, turning, twist, unsettled, type Drift } from '../src/sim/drift.ts';
import { powerNeed, prices, spare } from '../src/sim/economy.ts';
import { trust } from '../src/sim/rules.ts';
import { load, save, step } from '../src/sim/sim.ts';
import { D, has, make, total, type Building, type State } from '../src/sim/state.ts';
import { newWorld } from '../src/sim/world.ts';

const calm = (seed = 7): State => { const s = newWorld(seed); s.autoWaves = false; s.prowl = s.news = 1e9; return s; };
const one = (s: State, k: Kind) => s.buildings.find((b) => b.kind === k && b.tier > 0)!;
const run = (s: State, n: number) => { for (let k = 0; k < n; k++) step(s); };
/** Only the clock of the changes: `n` days of nothing else happening. */
const days = (s: State, n: number) => { for (let k = 0; k < n * 8; k++) { s.tick += DAY / 8; drifts(s); } };
const cash = (s: State) => s.treasury + s.citizens.reduce((n, c) => n + c.cash, 0) + s.buildings.reduce((n, b) => n + b.cash, 0);
const books = (s: State) => { for (const r of RES) assert.ok(Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)) < 1e-4, `${r} no cuadra`); assert.ok(Math.abs(cash(s) - s.cashIn + s.cashOut) < 1e-4, 'el dinero no cuadra'); };
const become = (s: State, b: Building, id: string) => { b.drift = { id, k: 1, t: s.tick }; D(s).version++; };
/** A damp workshop with no light. */
const cellar = (s: State) => { const b = one(s, 'foundry'); b.tier = 1; b.power = 0; for (const v of [0, 1, 2, 3]) s.canal.level[v] = 100; return b; };

test('the data is whole, and a mistake in it is told in plain words', () => {
  assert.deepEqual(driftFaults(), []);
  const bad = driftFaults([{ ...DRIFTS[0], id: 'x', needs: { nada: [0, 1] } as never, kinds: ['casa' as never] }, { ...DRIFTS[0], id: 'x', needs: { damp: [0.8, 0.2] } }]);
  for (const t of [/no existe el sentido «nada»/, /no existe el edificio «casa»/, /repetido/, /de menos a más/]) assert.ok(bad.some((q) => t.test(q)), String(t));
});
test('every sense stays between 0 and 1, whatever happens in the city', () => {
  const s = calm(); for (let k = 0; k < 6; k++) { run(s, 400); for (const b of s.buildings) for (const [n, q] of Object.entries(SENSES)) { const v = q.of(s, b); assert.ok(v >= 0 && v <= 1, `${n} en ${b.kind}: ${v}`); } }
});
test('a workshop by the canal with no light grows mushrooms: first a sign, then all of it', () => {
  const s = calm(), b = cellar(s), d = driftOf('fungus'); assert.ok(fits(s, b, d), JSON.stringify(signs(s, b, d)));
  days(s, 1); assert.equal(turning(b), undefined); days(s, 1.6); assert.equal(turning(b), d); assert.equal(turned(b), undefined);
  days(s, 2); assert.equal(turned(b), d); assert.ok(s.chron.some((e) => e.tag === 'drift:fungus' && e.text === 'Nace un criadero de setas en el taller de piezas')); assert.ok(s.notes.includes('mould'));
  assert.ok(twist(b, 'make') < 1 && twist(b, 'light') < 1); assert.equal(twist(b, 'price'), 1); assert.equal(twist(undefined, 'make'), 1);
});
test('give it light and it stops, goes back and in the end is gone', () => {
  const s = calm(), b = cellar(s); days(s, 3); const k = b.drift!.k; b.tier = 3; b.power = 1; days(s, 1); assert.ok(b.drift!.k < k); days(s, 8); assert.equal(b.drift, undefined);
  b.tier = 1; b.power = 0; days(s, 5); assert.ok(turned(b)); b.tier = 3; b.power = 1; days(s, 6); assert.equal(turned(b), undefined);
});
test('what you let stay, stays whatever happens; some like it and some do not', () => {
  const s = calm(), b = cellar(s); assert.equal(embrace(s, b), 'Todavía no ha cambiado'); days(s, 5); const g = trust(s, 'green'), c = trust(s, 'cable'); assert.deepEqual(unsettled(s), [b]);
  assert.equal(embrace(s, b), ''); assert.equal(embrace(s, b), 'Ya está decidido'); assert.ok(trust(s, 'green') > g && trust(s, 'cable') < c); b.tier = 3; b.power = 1; days(s, 12); assert.ok(turned(b)); assert.ok(!unsettled(s).includes(b));
});
test('putting it back costs, holds for six days and then depends on the place again', () => {
  const s = calm(), b = cellar(s); days(s, 5); const h = one(s, 'command'); h.stock.concrete = 0; for (const q of s.buildings) q.stock.concrete = 0; assert.notEqual(cure(s, b), ''); assert.ok(turned(b));
  s.made = {}; s.used = {}; for (const r of RES) s.made[r] = total(s, r); make(s, h.stock, 'concrete', 20); make(s, h.stock, 'scrap', 20); const n = total(s, 'concrete'); assert.equal(cure(s, b), ''); assert.equal(total(s, 'concrete'), n - 3); assert.equal(b.drift, undefined);
  days(s, 5); assert.equal(b.drift, undefined); days(s, 7); assert.ok(turned(b));
});
test('the back room sells what is missing above the cap, and its money goes somewhere else', () => {
  const s = calm(), b = one(s, 'market'); run(s, 100); for (const r of ['water', 'meals'] as const) { s.used[r] = has(s.used, r) + has(b.stock, r); b.stock[r] = 0; } b.cash += 200; s.cashIn += 200; become(s, b, 'bazaar');
  days(s, 0.5); assert.ok(has(b.stock, 'water') > 3 && has(b.stock, 'meals') > 2); assert.ok(b.cash < 200); books(s); for (let k = 0; k < 20; k++) prices(s); b.stock.water = 0; for (let k = 0; k < 20; k++) prices(s); assert.ok(b.prices.water! > RES_INFO.water.price * s.cap * 1.3);
});
test('what it makes on the side can be carried away, and it only uses the light it should', () => {
  const s = calm(), b = one(s, 'foundry'), w = powerNeed(s, b); assert.equal(spare(s, b, 'biomass'), 0); become(s, b, 'fungus'); s.made.biomass = has(s.made, 'biomass') + 0; days(s, 1); assert.ok(spare(s, b, 'biomass') > 3); assert.ok(Math.abs(powerNeed(s, b) - w * 0.8) < 1e-9); books(s);
});
test('a city has room for only so many of some of them', () => {
  const s = calm(), all = DRIFTS.filter((d) => d.most) as Required<Pick<Drift, 'most'>>[] & Drift[]; assert.ok(all.length > 2);
  const d = driftOf('square'), l = s.buildings.filter((b) => d.kinds.includes(b.kind)); s.unrest.share = 0; const feed = () => { for (const b of l) { for (const r of KIND[b.kind].sells ?? []) b.stock[r] = 20; } s.traffic.fill(9); }; feed(); days(s, 14); assert.equal(s.buildings.filter((b) => turned(b)?.id === 'square').length, 1);
});
test('the advice says it once and leads to the building; good news waits its turn', () => {
  const s = calm(), b = cellar(s); days(s, 5); const t = tips(s).find((q) => q.id.startsWith('turn'))!; assert.equal(t.see, b.id); assert.equal(t.text, 'Hay un criadero de setas en el taller de piezas'); embrace(s, b); assert.ok(!tips(s).some((q) => q.see === b.id && q.id.startsWith('turn')));
  const h = one(s, 'habitat'); become(s, h, 'garden'); assert.ok(tips(s).find((q) => q.id === `turn${h.id}garden`)!.urg < t.urg);
});
test('it is saved, older games open, and the books still add up after ten days', () => {
  const s = calm(3); become(s, one(s, 'market'), 'bazaar'); become(s, one(s, 'foundry'), 'fungus'); become(s, one(s, 'habitat'), 'garden'); run(s, 600); const t = load(save(s)); run(s, 600); run(t, 600); assert.equal(save(s), save(t)); run(s, DAY * 4); books(s);
  const o = JSON.parse(save(calm())); for (const b of o.buildings) { delete b.drift; delete b.scrubbed; } run(load(JSON.stringify(o)), 300);
});
