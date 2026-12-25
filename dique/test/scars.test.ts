import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DAY, KIND, RES, WALLS } from '../src/sim/data.ts';
import { heap } from '../src/sim/agents.ts';
import { clear, fell, raise } from '../src/sim/repair.ts';
import { bury, cannotStrengthen, fame, forgotten, held, honour, mourn, scars, season, seam, strengthen, wallMax, weighs } from '../src/sim/scars.ts';
import { load, save, step } from '../src/sim/sim.ts';
import { D, at, has, make, total, type State } from '../src/sim/state.ts';
import { ruin, strike } from '../src/sim/threat.ts';
import { cannotPlace, newWorld } from '../src/sim/world.ts';

const calm = (seed = 7): State => { const s = newWorld(seed); s.autoWaves = false; s.prowl = s.news = 1e9; return s; };
const run = (s: State, n: number) => { for (let k = 0; k < n; k++) step(s); };
const stock = (s: State) => { const b = s.buildings.find((q) => q.kind === 'command')!; make(s, b.stock, 'concrete', 60); make(s, b.stock, 'scrap', 60); return b; };
const books = (s: State) => { for (const r of RES) assert.ok(Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)) < 1e-4, `${r} no cuadra`); };
const walls = (s: State) => { const l: number[] = []; for (let i = 0; i < s.wall.length; i++) if (s.wall[i] && !s.gate[i]) l.push(i); return l; };
/** So many of one house gone, one after another. */
const lose = (s: State, n: number) => { run(s, 60); const h = s.buildings.find((b) => KIND[b.kind].beds && s.citizens.filter((c) => c.home === b.id).length >= n)!; const l = s.citizens.filter((q) => q.home === h.id).slice(0, n); for (let k = 0; k < 30; k++) { for (const c of l) { c.thirst = 100; c.health = 0; } step(s); } return h; };

test('a breach gets a name of its own, and what falls beside it that night is the same one', () => {
  const s = calm(), l = walls(s), i = l[0], j = l.find((q) => q !== i && Math.abs((q % 128) - (i % 128)) + Math.abs(((q / 128) | 0) - ((i / 128) | 0)) < 4)!, k = l.find((q) => Math.abs((q % 128) - (i % 128)) + Math.abs(((q / 128) | 0) - ((i / 128) | 0)) > 14)!;
  strike(s, i, 1e4); strike(s, j, 1e4); assert.equal(s.scars.length, 1); assert.equal(s.scars[0].n, 2); assert.equal(s.scars[0].name, 'Brecha de la primavera 1');
  strike(s, k, 1e4); assert.deepEqual(s.scars.map((q) => q.name).at(-1), 'Segunda brecha de la primavera 1'); assert.equal(season(s, DAY * 24 * 2 + DAY * 19), 'del invierno 3');
});
test('a mended breach is the weak spot until it is done properly, and then the strongest; if it breaks again it starts over', () => {
  const s = calm(), i = walls(s)[0], t = s.wall[i]; strike(s, i, 1e4); const q = s.scars[0]; assert.equal(cannotStrengthen(s, q), 'Primero hay que cerrar la brecha');
  s.wall[i] = t; s.wallHp[i] = wallMax(s, i); assert.ok(s.wallHp[i] < WALLS[t].hp); stock(s); const c = total(s, 'concrete'); assert.equal(strengthen(s, q.id), ''); assert.ok(total(s, 'concrete') < c);
  assert.ok(s.wallHp[i] > WALLS[t].hp && s.wallHp[i] <= wallMax(s, i)); assert.equal(strengthen(s, q.id), 'Ya está hecho'); books(s);
  s.tick += DAY; strike(s, i, 1e4); s.wall[i] = t; assert.ok(wallMax(s, i) < WALLS[t].hp); assert.notEqual(seam(s, i), q);
});
test('a loss or two is not the whole street; three are, and nobody wants to live there', () => {
  const a = calm(); lose(a, 2); assert.equal(scars(a).length, 0);
  const s = calm(), h = lose(s, 4), q = scars(s)[0]; assert.equal(q.name, 'La sed de la primavera 1'); assert.equal(q.n, 4); assert.equal(q.who!.length, 4); assert.ok(fame(s, h) < -0.4);
  const live = () => s.citizens.filter((c) => c.home === h.id).length, was = live(); assert.ok(was > 0); for (let k = 0; k < 4 && live(); k++) { for (const c of s.citizens) c.hunger = c.thirst = 0; run(s, DAY); } assert.ok(live() < was || s.citizens.some((c) => c.memory.some((m) => m.kind === 'place')), 'nadie lo nota');
});
test('a memorial eases it, burying it makes it pass sooner and costs you with those who lost someone', () => {
  const s = calm(), h = lose(s, 4), q = scars(s)[0], f = fame(s, h), t = load(save(s)); stock(s);
  assert.equal(honour(s, q.id), ''); assert.ok(fame(s, h) > f / 2); assert.equal(forgotten(s).length, 0); assert.ok(s.citizens.some((c) => c.memory.some((m) => m.kind === 'mourned'))); assert.equal(cannotPlace(s, 'tower', q.stone! % 128, (q.stone! / 128) | 0) === '', false); books(s);
  assert.equal(bury(t, scars(t)[0].id), ''); assert.ok(t.citizens.some((c) => c.memory.some((m) => m.kind === 'buried'))); assert.equal(forgotten(t).length, 1); t.tick += DAY * 19; assert.equal(weighs(t, scars(t)[0]), 0); assert.ok(scars(t).length === 1, 'no se borra');
  const w = calm(); lose(w, 4); w.tick += DAY * 19; assert.ok(weighs(w, scars(w)[0]) < -0.3, 'sin hacer nada sigue pesando');
});
test('where the wall held, once a season, they are proud', () => {
  const s = calm(), i = walls(s)[5]; held(s, i, 6, 0); held(s, i, 6, 0); assert.equal(s.scars.length, 1); assert.ok(fame(s, { x: i % 128, y: (i / 128) | 0 }) > 0.3); assert.equal(wallMax(s, i), WALLS[s.wall[i]].hp); held(s, i, 2, 0); assert.equal(s.scars.length, 1);
});
test('what fell and went up again keeps count, and rubble cleared away leaves its shape on the ground', () => {
  const s = calm(), b = s.buildings.find((q) => q.kind === 'purifier')!, [x, y] = [b.x, b.y]; fell(s, b); ruin(s, b); const f = s.fallen[0]; for (const q of s.buildings.filter((z) => z.kind === 'pile')) ruin(s, q);
  assert.equal(raise(s, f.id), ''); const c = s.buildings.find((q) => q.x === x && q.y === y)!; assert.equal(c.fell!.n, 1); c.tier = 2; fell(s, c); ruin(s, c); assert.equal(s.fallen[0].times, 1); clear(s, s.fallen[0].id); assert.equal(s.stain[at(x, y)], 2);
});
test('it all survives saving, and an old game remembers what its chronicle still knows', () => {
  const s = calm(); strike(s, walls(s)[0], 1e4); lose(s, 3); s.stain[at(60, 80)] = 1; const t = load(save(s)); assert.deepEqual(t.scars, s.scars); assert.equal(t.stain[at(60, 80)], 1);
  const o = JSON.parse(save(s)); delete o.scars; delete o.stain; const u = load(JSON.stringify(o)); assert.deepEqual(u.scars.map((q) => q.name).sort(), scars(s).map((q) => q.name).sort()); run(u, 40);
});
test('they never pile up without end, and the dead are the last to be let go', () => {
  const s = calm(); const c = s.citizens[0]; for (let k = 0; k < 3; k++) mourn(s, c, 'fever', 0); for (const i of walls(s)) { s.tick += DAY; strike(s, i, 1e4); if (s.scars.length > 40) break; if (s.tick > DAY * 60) break; } assert.ok(s.scars.length <= 40); assert.equal(scars(s).filter((q) => q.kind === 'dead').length, 1); assert.equal(new Set(s.scars.map((q) => q.name)).size, s.scars.length);
});
test('a shop with no way in is no shop: the thirsty go to the next one, and what falls on the ground never shuts the last way in', () => {
  const s = calm(), d = s.buildings.find((b) => b.kind === 'depot')!, m = s.buildings.find((b) => b.kind === 'market')!, ring: number[] = []; make(s, d.stock, 'water', 30); make(s, m.stock, 'water', 30);
  for (let y = d.y - 1; y <= d.y + d.h; y++) for (let x = d.x - 1; x <= d.x + d.w; x++) if (!D(s).occ[at(x, y)]) ring.push(at(x, y)); const last = ring.pop()!;
  for (const i of ring) { s.wall[i] = 1; s.wallHp[i] = 1e6; s.road[i] = 0; } s.road[last] = 0; s.tree[last] = 0; D(s).version++; const n = s.buildings.length; heap(s, last % 128, (last / 128) | 0, { scrap: 5 }); assert.equal(s.buildings.length, n + 1); assert.equal(D(s).occ[last], 0, 'el montón tapa la entrada');
  s.wall[last] = 1; s.wallHp[last] = 1e6; const c = s.citizens.find((q) => q.job !== 'guard')!; for (const q of s.citizens) { q.thirst = 0; q.hunger = 0; } c.x = d.x; c.y = d.y + 5; c.thirst = 96; c.cash = 99; c.act = 'idle'; c.path = []; c.wait = 0; run(s, 250); assert.ok(c.thirst < 60, `sigue con sed: ${c.thirst}`);
});
