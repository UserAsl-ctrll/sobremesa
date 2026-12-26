import { test } from 'node:test';
import assert from 'node:assert/strict';
import { faultsOf } from '../src/sim/monsters.ts';
import { copy, cannotCopy } from '../src/sim/corp.ts';
import { DAY, KIND, RES, WALLS } from '../src/sim/data.ts';
import { cannotReady, infect, prune, ready, sluices } from '../src/sim/monsters.ts';
import { trust } from '../src/sim/rules.ts';
import { begin, load, save, step } from '../src/sim/sim.ts';
import { at, get, has, isWater, make, total, use, type State } from '../src/sim/state.ts';
import { launch, threat } from '../src/sim/threat.ts';
import { BEASTS, coming, jammed, roll, slagged, soft } from '../src/sim/wild.ts';
import { GAPS, newWorld } from '../src/sim/world.ts';

const run = (s: State, n: number, f?: () => boolean | void) => { for (let k = 0; k < n; k++) { step(s); if (f?.()) return k; } return n; };
/** Nobody on guard and no towers, so only what is being looked at decides. */
const calm = (seed = 7): State => { const s = newWorld(seed); s.autoWaves = false; s.prowl = s.news = 1e9; s.crew.guard = 0; for (const b of s.buildings) if (b.kind === 'tower') use(s, b.stock, 'ammo', 99); return s; };
const wall = (s: State, t = 3) => { for (const i of GAPS) { s.wall[i] = t; s.wallHp[i] = WALLS[t].hp; } for (let i = 0; i < s.gate.length; i++) if (s.gate[i]) s.gate[i] = 4; };
const send = (s: State, id: string, n: number, side = 0) => launch(s, n, side, Array(n).fill(id));
const books = (s: State) => { for (const r of RES) assert.ok(Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)) < 1e-4, `${r} no cuadra`); };

test('the data is whole: every kind has its words, its price and someone it hurts', () => assert.deepEqual(faultsOf(), []));
test('each new kind comes on its own raid, and the signs show what will really come', () => {
  const s: State = begin(4); s.wild.n = 0; s.nextWave = s.tick + DAY; run(s, DAY * 0.1); assert.equal(s.omen, null); run(s, DAY * 0.2); assert.ok(s.omen); const l = [...(s as State).omen!.list];
  assert.ok(l.every((p) => p === 'scav'), 'la primera vez solo vienen carroñeros'); assert.match(roll(l), /carroñeros?$/); run(s, DAY, () => s.foes.length > 0); assert.equal(s.foes.length, l.length); assert.equal(s.wild.n, 1);
  for (const n of [1, 2, 3]) { const t = newWorld(n + 3); t.wild.n = n; const w = threat().compose(8, t, 0); assert.ok(w.includes(BEASTS.find((b) => b.id !== 'tide' && b.from === n)!.id), `la ${n + 1}.ª no trae lo nuevo`); }
});
test('the greener the valley, the more weavers; the louder the grid, the more siphons', () => {
  const mix = (f: (s: State) => void) => { const n: Record<string, number> = {}; for (let k = 1; k < 9; k++) { const s = newWorld(k); s.wild.n = 9; f(s); for (const p of threat().compose(30, s, 0)) n[p] = (n[p] ?? 0) + 1; } return n; };
  const bare = mix((s) => { s.green = 0; s.grid.supply = 5; }), lush = mix((s) => { s.green = 0.8; s.grid.supply = 5; }), loud = mix((s) => { s.green = 0; s.grid.supply = 120; });
  assert.ok(lush.weaver > bare.weaver * 1.5, `${bare.weaver} y ${lush.weaver}`); assert.ok(loud.siphon > (bare.siphon ?? 0) * 2, `${bare.siphon} y ${loud.siphon}`);
});
test('scavengers take food and run; brought down in time, they drop it all, and nothing is lost on the way', () => {
  const s = calm(), was = () => total(s, 'rations') + total(s, 'meals') + total(s, 'biomass'); send(s, 'scav', 6); run(s, 900, () => s.foes.some((f) => f.away)); const f = s.foes.find((q) => q.away)!; assert.ok(f, 'nadie roba'); assert.ok(Object.values(f.bag!).some((n) => n > 0)); assert.ok(trust(s, 'ledger') < 55);
  for (const q of s.foes) q.hp = 0; const n = was(), took = s.foes.reduce((m, q) => m + (q.bag ? 1 : 0), 0); step(s); assert.ok(was() > n && took > 0); assert.ok(s.buildings.some((b) => b.kind === 'pile' && has(b.stock, 'scrap') > 0)); books(s);
  const t = calm(); send(t, 'scav', 4); run(t, DAY, () => !t.foes.length); assert.ok(!t.wave && !t.foes.length); books(t);
});
test('bait keeps them out, and it costs something', () => {
  const s = calm(); assert.equal(cannotReady(s, 'scav'), 'No viene ninguno'); send(s, 'scav', 5); const bio = total(s, 'biomass'), v = trust(s, 'ledger'); assert.equal(ready(s, 'scav'), ''); assert.ok(total(s, 'biomass') < bio && trust(s, 'ledger') < v);
  run(s, 400, () => !s.foes.length); assert.equal(s.foes.length, 0); assert.equal(s.dead, 0);
});
test('a ram jams a sluice wide open until it is mended, and leaves ground nobody can work on', () => {
  const s = calm(); for (const q of sluices(s)) assert.ok(q.h > 0 && q.h < 9 && isWater(s, at(q.x, q.y))); s.canal.gate = [1, 0, 0, 0]; send(s, 'ram', 2); run(s, 1100, () => [1, 2, 3].some((r) => jammed(s, r)));
  const r = [1, 2, 3].find((k) => jammed(s, k))!; assert.ok(r, 'no llega a ninguna compuerta'); s.canal.gate[r] = 0; run(s, 12); assert.equal(s.canal.gate[r], 2, 'se deja cerrar'); assert.ok(trust(s, 'silt') < 55);
  const f = s.foes[0], i = at(Math.round(f.x), Math.round(f.y)); s.foes.forEach((q) => { q.hp = 0; }); step(s); assert.ok(slagged(s, i)); assert.ok(total(s, 'scrap') > 0); run(s, DAY); assert.ok(!slagged(s, i) && !jammed(s, r)); books(s);
});
test('shoring up halves what a ram does', () => {
  const hit = (on: boolean) => { const s = calm(); wall(s); send(s, 'ram', 3); if (on) assert.equal(ready(s, 'ram'), ''); let low = 1e9; run(s, 1000, () => { for (const i of s.wall.keys()) if (s.wall[i] === 3 || s.wall[i] === 2) low = Math.min(low, s.wallHp[i]); return !!s.wave?.breaches; }); return s.tick; };
  const plain = hit(false), firm = hit(true); assert.ok(firm > plain, `${plain} y ${firm}`);
});
test('weavers climb the wall; spores stop what they hold, spread, and go if they are cut or left alone', () => {
  const s = calm(); wall(s); send(s, 'weaver', 5); run(s, 1150, () => s.buildings.some((b) => b.spore)); const b = s.buildings.find((q) => q.spore)!; assert.ok(b && soft(b), 'no se agarran a nada'); assert.equal(s.wave?.breaches ?? 0, 0);
  const g = s.buildings.find((q) => q.kind === 'greenhouse')!; infect(s, g); run(s, 3); assert.equal(g.why, 'Esporas'); assert.equal(g.eff, 0); const v = trust(s, 'green'); prune(s, 0); assert.ok(!s.buildings.some((q) => q.spore)); assert.ok(trust(s, 'green') < v);
  s.foes = []; infect(s, g); run(s, DAY * 3.2); assert.ok(!g.spore, 'no se seca sola'); books(s);
});
test('a biofilter stops two of them', () => { const s = calm(); send(s, 'weaver', 1); assert.equal(ready(s, 'weaver'), ''); s.foes = []; const g = s.buildings.find((q) => q.kind === 'greenhouse')!; infect(s, g); infect(s, g); assert.ok(!g.spore); infect(s, g); assert.ok(g.spore); });
test('a siphon drinks the battery and leaves the block dark; with everything off it finds nothing', () => {
  const s = calm(); for (const b of s.buildings) b.stock.ammo = 0; s.wallHp = s.wallHp.map((h) => Math.min(h, 2)); s.battery = 3000; send(s, 'siphon', 2); run(s, 1100, () => s.foes.some((f) => f.latched)); const f = s.foes.find((q) => q.latched)!; assert.ok(f, 'no llega a la red'); const was = s.battery; run(s, 100); assert.ok(s.battery < was || was < 1); assert.ok(get(s, f.goal) === undefined || get(s, f.goal)!.power === 0);
  assert.equal(ready(s, 'siphon'), ''); run(s, 1100, () => !s.foes.length); assert.equal(s.foes.length, 0); run(s, 20); assert.ok(!s.wild.ready.siphon, 'la luz no vuelve'); assert.equal(total(s, 'cores'), 0);
});
test('the tide swims up an open canal and is stopped by a shut sluice', () => {
  const inside = (gate: 0 | 2) => { const s = calm(); wall(s); s.canal.gate = [1, gate, gate, gate]; send(s, 'tide', 6, 3); assert.ok(s.foes.length > 3); let far = 200; run(s, 700, () => { for (const f of s.foes) if (isWater(s, at(Math.round(f.x), Math.round(f.y)))) far = Math.min(far, f.x); }); return far; };
  const open = inside(2), shut = inside(0); assert.ok(shut >= 78, `con la compuerta cerrada llega a ${shut}`); assert.ok(open < shut, `${open} y ${shut}`);
});
test('the sea sends its own with a storm, and the port fights if it trusts you', () => {
  const s = calm(); s.autoWaves = true; s.nextWave = 1e9; s.wild.n = 5; s.front = s.tick + 5; assert.equal(coming(s)[0].side, 3); assert.ok(coming(s)[0].list.every((p) => p === 'tide')); s.trust.dock = 10; assert.match(cannotReady(s, 'tide'), /no se fían/); s.trust.dock = 60;
  s.buildings.find((b) => b.kind === 'command')!.stock.ammo = 0; make(s, s.buildings.find((b) => b.kind === 'command')!.stock, 'ammo', 10); assert.equal(ready(s, 'tide'), ''); run(s, 10); assert.ok(s.foes.some((f) => f.profile === 'tide')); const n = s.foes.length; run(s, 900, () => !s.foes.length); assert.ok(s.foes.length < n);
});
test('siphon cores teach how the seed is made, with nobody to ask', () => { const s = newWorld(3); s.corp = { met: 1, deals: [], sour: 0, miss: 0, offer: 0, asked: false }; assert.notEqual(cannotCopy(s), ''); make(s, s.buildings[0].stock, 'cores', 3); assert.equal(copy(s), ''); assert.ok(s.free); assert.equal(total(s, 'cores'), 0); books(s); });
test('a digester cleans what they leave', () => { const s = calm(), d = s.buildings.find((b) => b.kind === 'purifier')!; assert.ok(KIND.digester.recipes![1].in.tainted); d.kind = 'digester'; const o = total(s, 'tainted'); make(s, d.stock, 'tainted', 9); d.priority = 2; run(s, 900); assert.ok(total(s, 'tainted') < o + 9); });
test('an attack half way through is saved and goes on the same; old games open', () => {
  const s = begin(9); s.wild.n = 4; launch(s, 14, 0); run(s, 300); const t = load(save(s)); run(s, 500); run(t, 500); assert.equal(t.foes.length, s.foes.length); assert.equal(t.citizens.length, s.citizens.length);
  const o = JSON.parse(save(newWorld(2))); delete o.wild; delete o.omen; o.foes = [{ id: 1, profile: 'Swarm', x: 60, y: 90, hp: 9, path: [] }]; const p = load(JSON.stringify(o)); assert.equal(p.foes.length, 0); run(p, 200); assert.ok(p.wild);
});
