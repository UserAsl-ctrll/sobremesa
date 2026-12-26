import test from 'node:test';
import assert from 'node:assert/strict';
import { tips } from '../src/sim/advisor.ts';
import { CAMP, WAYS, camping, cannotGo, clears, force, found, keepers, luckOf, party, set, spoils, toll, wounds, type Way3 } from '../src/sim/camp.ts';
import { hunt } from '../src/sim/cunning.ts';
import { DAY, type Bag, type Res } from '../src/sim/data.ts';
import { load, save, staff, step } from '../src/sim/sim.ts';
import { D, X, Y, total, type State } from '../src/sim/state.ts';
import { LEAD } from '../src/sim/wild.ts';
import { GAPS, newWorld } from '../src/sim/world.ts';
import { camp, nearby } from '../src/ui/camp.ts';

const city = (seed = 1): State => {
  const s = newWorld(seed); s.nextWave = 1e9; s.autoWaves = false; for (const i of GAPS) { s.wall[i] = 2; s.wallHp[i] = 220; } D(s).version++; s.crew.guard = 4; staff(s);
  for (const b of s.buildings) if (b.kind === 'command') { b.stock.meals = 200; b.stock.water = 60; s.made.meals = (s.made.meals ?? 0) + 200; s.made.water = (s.made.water ?? 0) + 60; } s.tick += 400; return s;
};
const known = (seed = 1, side = 0) => { const s = city(seed); found(s, side, 0); assert.ok(s.camp, 'no hay sitio'); return s; };
const until = (s: State, f: () => boolean, n = 1500) => { let k = 0; for (; k < n && !f(); k++) step(s); return k < n; };
const strong = (s: State) => { for (const c of s.citizens) c.stood = 3; };

test('there is room for a camp on every side, outside, on foot and in sight', () => {
  for (const seed of [1, 2, 3, 4]) for (const side of [0, 1, 2]) { const s = known(seed, side), i = s.camp!.i; assert.ok(!s.wall[i] && !D(s).occ[i]); assert.ok(Y(i) < 38 || Y(i) > 75, `${seed}/${side}: ${X(i)},${Y(i)}`); assert.ok(clears(i, i)); }
});
test('whoever is caught watching leads to it', () => {
  const s = city(2); s.autoWaves = true; for (let k = 0; k < 2; k++) s.tales.push({ id: s.id++, name: `A${k}`, t: 0, side: 0, i: 74 * 128 + 60, came: { scav: 9 }, stop: 9, towers: 9, breaches: 0, left: 1, fell: 0, took: 0, who: [], more: 0, ev: 0 }); s.waveSize = 9; s.nextWave = s.tick + LEAD + 2;
  assert.ok(until(s, () => !!s.omen, 9)); assert.equal(hunt(s), ''); assert.ok(until(s, () => !s.omen?.eye, 900)); assert.ok(s.camp, 'sin huellas'); assert.equal(s.camp!.side, s.omen!.side); assert.ok(tips(s).some((q) => q.panel === 'camp'));
});
test('left alone, it moves on', () => { const s = known(); s.tick = s.camp!.until + 1; camping(s); assert.equal(s.camp, null); assert.notEqual(set(s, 'raid'), ''); assert.ok(camp(s).includes('Ya no están')); });
test('an assault that is said to be won is won: they walk there, come back hurt and the next attack is half', () => {
  const s = known(); strong(s); const l = party(s, 'raid'), f = force(s, l); assert.equal(l.length, 5); assert.ok(f >= 1); const was = new Map(l.map((c) => [c.id, c.health])), scrap = total(s, 'scrap'), side = s.camp!.i;
  assert.equal(set(s, 'raid'), ''); assert.notEqual(cannotGo(s, 'steal'), ''); assert.ok(until(s, () => !!s.camp?.go?.at)); assert.equal(s.citizens.filter((c) => was.has(c.id) && Math.hypot(c.x - X(side), c.y - Y(side)) < 4).length, 5, 'han ido todos');
  assert.ok(until(s, () => !s.camp, 400)); assert.equal(s.wild.thin, CAMP.thin.raid); assert.ok(total(s, 'scrap') >= scrap + spoils(s, 'raid').scrap! - 12); for (const c of s.citizens) if (was.has(c.id)) assert.ok(c.health <= was.get(c.id)! - wounds(f) + 6 && c.health > 0);
  assert.ok(s.chron.some((q) => q.tag === 'raid' && q.tone === 'good')); assert.ok(until(s, () => !s.citizens.some((c) => c.act === 'camp'), 40));
});
test('and one that is said to be lost is lost', () => { const s = known(); s.waveSize = 60; assert.ok(force(s, party(s, 'raid')) < 1); assert.ok(camp(s).includes('Pierden')); assert.equal(set(s, 'raid'), ''); assert.ok(until(s, () => !s.camp)); assert.equal(s.wild.thin, undefined); assert.ok(s.chron.some((q) => q.tag === 'raid' && q.tone === 'bad')); });
test('what was counted before leaving is what they find', () => { const s = known(); const n = keepers(s); set(s, 'raid'); s.waveSize = 90; assert.equal(keepers(s), n); });
test('stealing goes well about as often as it says', () => {
  let n = 0, p = 0; for (let seed = 1; seed <= 24; seed++) { const s = known(1 + (seed % 3)); s.rng = (s.rng ?? 1) + seed * 7919; p = luckOf(s, party(s, 'steal')); s.camp!.go = { how: 'steal', by: [], t: s.tick, n: 3 }; const l = s.citizens.slice(0, 2); s.camp!.go.by = l.map((c) => c.id); for (const c of l) { c.act = 'camp'; c.path = []; c.x = X(s.camp!.i); c.y = Y(s.camp!.i) + 2; } s.camp!.go.at = s.tick - 500; camping(s); assert.equal(s.camp, null); n += +(s.wild.thin === CAMP.thin.steal); }
  assert.ok(n / 24 > p - 0.3 && n / 24 < p + 0.3, `${n} de 24 con ${p}`);
});
test('a deal turns round those who were coming, or keeps the next ones away, once', () => {
  const s = known(); assert.equal(set(s, 'deal'), ''); assert.ok(until(s, () => !s.camp)); assert.equal(s.wild.truce, 1); s.autoWaves = true; s.nextWave = s.tick + LEAD + 1; const at = s.nextWave; assert.ok(until(s, () => !s.wild.truce, 9)); assert.equal(s.omen, null); assert.equal(s.nextWave, at + CAMP.calm); s.nextWave = s.tick + LEAD - 2; assert.ok(until(s, () => !!s.omen, 9));
  const z = known(3); z.autoWaves = true; z.nextWave = z.tick + LEAD - 1; assert.ok(until(z, () => !!z.omen, 9)); assert.equal(set(z, 'deal'), ''); assert.ok(until(z, () => !z.camp, 900)); assert.equal(z.omen, null); assert.equal(z.wild.truce, undefined);
});
test('the same thing again is always dearer', () => {
  const s = known(), a = keepers(s), b = toll(s, 'deal').meals!, c = luckOf(s, party(s, 'steal')); s.wild.gone = { raid: 1, steal: 1, deal: 1 }; assert.equal(keepers(s), a + 1); assert.ok(toll(s, 'deal').meals! > b * 1.3); assert.ok(luckOf(s, party(s, 'steal')) < c);
});
test('while they are at your wall there is hardly anybody left there', () => { const s = known(); s.waveSize = 30; const n = keepers(s); s.foes = [{ profile: 'scav' } as never]; assert.ok(keepers(s) <= Math.ceil(n / 3)); });
test('what is taken and what is spent add up', () => {
  for (const k of WAYS) { const s = known(2); strong(s); const RES: Res[] = ['meals', 'water', 'scrap', 'ammo', 'parts'], gap = () => RES.map((r) => (s.made[r] ?? 0) - (s.used[r] ?? 0) - total(s, r)), was = gap(); set(s, k); until(s, () => !s.camp); const now = gap(); RES.forEach((r, i) => assert.ok(Math.abs(now[i] - was[i]) < 1e-3, `${k} ${r}: ${was[i]} → ${now[i]}`)); }
});
test('with the gates shut or nobody fit, nobody goes', () => { const s = known(); for (const c of s.citizens) c.health = 40; assert.ok(cannotGo(s, 'raid').includes('5 personas')); assert.ok(cannotGo(s, 'deal').includes('nadie')); const z = known(); for (const b of z.buildings) b.stock = {}; assert.ok(cannotGo(z, 'deal').includes('Falta')); });
test('it goes on the same after saving, halfway there', () => { const s = known(); set(s, 'raid'); for (let k = 0; k < 150; k++) step(s); const t = load(save(s)); for (let k = 0; k < 500; k++) { step(s); step(t); } assert.deepEqual(t.camp ?? null, s.camp ?? null); assert.deepEqual(t.wild, s.wild); });
test('what is said reads well', () => { const s = known(); s.wild.gone = { raid: 1 }; for (const h of [camp(s), nearby(s)]) assert.ok(!/undefined|NaN|null/.test(h), h); assert.ok(camp(s).includes('Tras el último asalto')); set(s, 'steal'); assert.ok(camp(s).includes('a robarles')); assert.equal(nearby(city()), ''); const b: Bag = toll(s, 'deal' as Way3); assert.ok(b.meals! > 10); });
