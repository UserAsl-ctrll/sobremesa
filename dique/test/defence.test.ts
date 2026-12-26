import test from 'node:test';
import assert from 'node:assert/strict';
import { tips } from '../src/sim/advisor.ts';
import { breachAt, towersAt } from '../src/sim/breach.ts';
import { LEVY, best, cannotFortify, cannotLevy, cannotTower, fit, fortify, levy, odds, post, take, tucked, verdict, wayIn } from '../src/sim/defence.ts';
import { climb } from '../src/sim/path.ts';
import { load, save, staff, step } from '../src/sim/sim.ts';
import { D, X, Y, type State } from '../src/sim/state.ts';
import { launch } from '../src/sim/threat.ts';
import { GAPS, newWorld } from '../src/sim/world.ts';

const RAMS = ['ram', 'scav', 'ram', 'scav', 'ram', 'ram'];
/** A city with its wall closed and enough put by. */
const city = (seed = 1): State => {
  const s = newWorld(seed); s.nextWave = 1e9; s.wild.n = 3; for (const i of GAPS) { s.wall[i] = 2; s.wallHp[i] = 220; } D(s).version++;
  for (const b of s.buildings) if (b.kind === 'command') { b.stock.concrete = 90; b.stock.parts = 30; b.stock.ammo = 28; }
  return s;
};
const run = (s: State, n: number, f?: () => void) => { for (let k = 0; k < n; k++) { step(s); f?.(); } };
/** The signs are out: this many ticks until they come. */
const signs = (s: State, list = RAMS, left = 600, side = 0) => { s.nextWave = s.tick + left; s.omen = { at: s.nextWave, side, list: [...list] }; step(s); return s.omen!.way!; };

test('they choose where to come in when the signs show, and that is where they hit', () => {
  for (const side of [0, 1, 2]) {
    const s = city(side + 2), w = signs(s, RAMS, 300, side), hits = new Set<number>(), was = w.l.map((i) => s.wallHp[i]); assert.ok(w.l.includes(w.i) && s.wall[w.i]);
    run(s, 300 + 700, () => { if (s.wave?.at !== undefined && !s.wave.breaches) hits.add(s.wave.at); }); assert.ok(hits.size, `por el lado ${side} no golpean`); for (const i of hits) assert.ok(w.l.includes(i), `golpean ${X(i)},${Y(i)}`); assert.ok(was.every((n) => n > 0));
  }
});
test('a stronger wall does not send them somewhere else', () => { const s = city(), w = signs(s, RAMS, 900); assert.equal(fortify(s, w), ''); run(s, 780); assert.deepEqual(s.omen!.way, w); assert.ok(w.l.every((i) => s.wall[i] === 3), 'no dio tiempo a reforzar'); });
test('an opening is the way in, all of it, and closing it is the first thing to do', () => {
  const s = city(); for (const i of GAPS.slice(0, 5)) { s.wall[i] = 0; s.wallHp[i] = 0; } D(s).version++; const w = wayIn(s, 2, ['scav'])!; assert.deepEqual([...w.l].sort(), GAPS.slice(0, 5).sort());
  assert.equal(odds(s, w, ['scav']).state, 'open'); assert.equal(best(s, w, ['scav']), 'fort'); assert.equal(fortify(s, w), ''); assert.notEqual(odds(s, w, ['scav'], 'plan').state, 'open'); assert.match(cannotFortify(s, w), /van a ello/);
});
test('those who climb or swim need no way in', () => { const s = city(); assert.equal(wayIn(s, 0, ['weaver', 'weaver']), null); assert.equal(wayIn(s, 3, ['tide']), null); });
test('the odds get worse with more of them, and better with each thing that can be done', () => {
  const s = city(), w = signs(s), n = (l: string[], p?: 'fort' | 'tower' | 'levy') => odds(s, w, l, p).share; assert.ok(n([...RAMS, ...RAMS]) > n(RAMS)); for (const p of ['fort', 'tower', 'levy'] as const) assert.ok(n(RAMS, p) < n(RAMS), p);
  const t = towersAt(s, w)[0]; if (t) { const was = n(RAMS); t.stock.ammo = 0; assert.ok(n(RAMS) > was, 'una torre sin balas cuenta'); }
});
test('looking changes nothing', () => { const s = city(); signs(s); const was = save(s); verdict(s); odds(s, s.omen!.way!, RAMS, 'plan'); best(s, s.omen!.way!, RAMS); tips(s); wayIn(s, 1, RAMS); assert.equal(save(s), was); });
test('what is promised is kept: it falls when it says so and holds when it does not', () => {
  const end = (seed: number, side: number, list: string[], ready: boolean) => {
    const s = city(seed), w = signs(s, list, 900, side); if (ready) for (let k = 0; k < 5; k++) { const b = best(s, w, list); if (b) take(s, w, b); }
    let last = verdict(s)!.now; run(s, 1800, () => { const v = verdict(s); if (v) last = v.now; }); return { state: last.state, broke: s.holes.length > 0 };
  };
  let right = 0, sure = 0; const four = [...RAMS, 'ram', 'ram'];
  for (const [seed, side] of [[1, 0], [2, 1], [3, 0], [4, 1]] as const) for (const ready of [false, true]) { const r = end(seed, side, ready ? RAMS : four, ready); if (r.state === 'tight') continue; sure++; if (r.broke === (r.state !== 'hold')) right++; }
  assert.ok(sure >= 5 && right >= sure - 1, `${right} de ${sure}`);
});
test('a tower goes up behind the stretch, inside, and never more than four', () => {
  const s = city(), w = signs(s); assert.equal(take(s, w, 'tower'), ''); const b = s.buildings.find((q) => q.kind === 'tower' && !q.tier)!; assert.equal(b.priority, 2); assert.ok(towersAt(s, w).includes(b)); assert.ok(Y(w.i) - b.y >= 1, 'fuera del muro'); assert.match(cannotTower(s, w), /levantando/);
  run(s, 580); assert.equal(b.tier, 1, 'no dio tiempo'); assert.ok((b.stock.ammo ?? 0) >= 6, 'nace sin balas');
});
test('with no rounds to spare or no time left, it says so instead of promising', () => {
  const s = city(), w = signs(s, RAMS, 900), n = odds(s, w, RAMS, 'tower').share; for (const b of s.buildings) if (b.kind !== 'tower') b.stock.ammo = 0; assert.match(cannotTower(s, w), /munición/); assert.ok(odds(s, w, RAMS, 'tower').share > n);
  const u = city(), v = signs(u, RAMS, 200); assert.match(cannotTower(u, v), /tiempo/); assert.match(cannotFortify(u, v), /tiempo/); assert.equal(cannotLevy(u), '');
});
test('volunteers leave their work, are never too many, and go back when it is over', () => {
  const s = city(), n = () => s.citizens.filter((c) => c.job === 'guard').length; run(s, 31); const was = n(); signs(s, ['scav'], 200); assert.equal(levy(s), ''); assert.equal(n(), was + LEVY); while (!cannotLevy(s)) levy(s); assert.ok(n() <= s.citizens.length * 0.36);
  run(s, 900); assert.equal(s.foes.length, 0); s.omen = null; run(s, 60); s.nextWave = 1e9; staff(s); assert.equal(s.levy, 0); assert.equal(n(), s.crew.guard);
});
test('the guard is rested, fed and behind the stretch by the time they come', () => {
  const s = city(3); run(s, 31); const w = signs(s, RAMS, 900); for (const c of s.citizens) if (c.job === 'guard') { c.fatigue = 80; c.thirst = 50; } run(s, 920); const l = s.citizens.filter(fit), there = l.filter((c) => Math.hypot(c.x - X(w.in), c.y - Y(w.in)) < 6);
  assert.ok(s.foes.length); assert.equal(post(s), w.in); assert.ok(there.length >= l.length - 1, `${there.length} de ${l.length}`); assert.ok(l.every((c) => c.fatigue < 75), l.map((c) => Math.round(c.fatigue)).join(' '));
});
test('with something at the wall the towers get what light there is', () => {
  const s = city(); launch(s, 6, 0, RAMS); let lit = 0, dark = 0; for (let k = 0; k < 400 && s.foes.length; k++) { s.battery = Math.min(s.battery, 4); step(s); if (s.grid.supply > 2) for (const b of s.buildings) if (b.kind === 'tower' && b.tier) b.power > 0.2 ? lit++ : dark++; }
  assert.equal(dark, 0); assert.ok(lit > 0);
});
test('nobody walks past them on the way to lunch, and behind a door they are safe', () => {
  const s = city(); run(s, 30); launch(s, 1, 0, ['ram']); const f = s.foes[0], c = s.citizens.find((q) => q.job !== 'guard')!; f.hp = f.maxHp = 1e5; delete f.via; f.x = c.x + 3; f.y = c.y; f.repath = 1e6; c.act = 'eat'; c.path = [Math.round(c.y) * 128 + Math.round(c.x) + 1]; c.thirst = c.hunger = 30;
  run(s, 12); assert.equal(c.act, 'flee'); c.path = []; assert.ok(tucked(s, c) || !c.target); const h = s.citizens.find((q) => q.home && q !== c)!; h.act = 'rest'; h.path = []; assert.ok(tucked(s, h));
});
test('they all come from the same ground, never from the top of a cliff', () => { for (let seed = 1; seed < 7; seed++) for (const side of [0, 1, 2]) { const s = city(seed); launch(s, 12, side, Array(12).fill('scav')); const o = s.foes[1]; for (const f of s.foes) assert.ok(climb(s, f.home, o.home) <= 4, `semilla ${seed}`); assert.ok(s.foes.every((f) => f.via !== undefined)); } });
test('the advice says when, how many and whether it will hold, and takes you there', () => { const s = city(), w = signs(s, [...RAMS, ...RAMS]), t = tips(s).find((q) => q.id.startsWith('omen'))!; assert.match(t.text, /llegan 12 por el sur\. El muro no aguantará/); assert.equal(t.x, X(w.i)); assert.equal(t.panel, 'wild'); });
test('an old game with the signs already out finds its way in, and a saved one goes on the same', () => {
  const s = city(4); signs(s); const o = JSON.parse(save(s)); delete o.omen.way; delete o.levy; const t = load(JSON.stringify(o)); step(t); assert.ok(t.omen?.way); const u = load(save(s)); run(s, 900); run(u, 900); assert.equal(save(u), save(s)); assert.equal(breachAt(u)?.i, breachAt(s)?.i);
});
