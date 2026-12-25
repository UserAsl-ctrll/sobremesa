/**
 * What attacks is not decided here. An adapter says where it comes from, what draws it and how it hits;
 * the rest of the simulation only knows about damage to tiles. The synthetic one ships so walls can be tested today.
 */
import { DAY, KIND } from './data.ts';
import { route } from './path.ts';
import { heap } from './agents.ts';
import { fell } from './repair.ts';
import { lately, mark } from './chronicle.ts';
import { scent, watched } from './valley.ts';
import { shield } from './rival.ts';
import { rule } from './rules.ts';
import { remember } from './society.ts';
import { D, X, Y, at, float, get, has, isWater, say, unregister, use, type Building, type Foe, type State } from './state.ts';
import { next } from './rng.ts';

export interface Profile { hp: number; speed: number; reach: number; damage: number; every: number }
export interface ThreatAdapter {
  id: string;
  profiles: Record<string, Profile>;
  /** Where they come in. */
  spawnVectors(s: State): { x: number; y: number }[];
  /** How much each building draws them: noise, light, heat, green. */
  attraction(s: State, b: Building): number;
  /** Which kinds make up a wave of this size. */
  compose(size: number): string[];
  onImpact?(s: State, tile: number, dmg: number): void;
}
export const synthetic: ThreatAdapter = {
  id: 'synthetic',
  profiles: {
    WallBreaker: { hp: 70, speed: 0.07, reach: 1, damage: 14, every: 12 },
    Swarm: { hp: 24, speed: 0.13, reach: 1, damage: 4, every: 8 },
    Siege: { hp: 90, speed: 0.05, reach: 5, damage: 22, every: 40 },
  },
  spawnVectors: () => [{ x: 62, y: 92 }, { x: 62, y: 22 }, { x: 82, y: 92 }],
  attraction: (_s, b) => (KIND[b.kind].signal * (0.5 + b.eff)) + (b.tier >= 3 ? b.bio / 60 : 0),
  compose: (n) => Array.from({ length: n }, (_, k) => (k % 5 === 4 ? 'Siege' : k % 3 === 0 ? 'WallBreaker' : 'Swarm')),
};
let adapter: ThreatAdapter = synthetic;
export const useThreat = (a: ThreatAdapter) => { adapter = a; };
export const threat = () => adapter;
/** Noise, light and heat of the whole place. The bigger it is, the bigger what comes. */
export const signature = (s: State) => Math.round(s.buildings.reduce((n, b) => n + (b.tier > 0 ? adapter.attraction(s, b) : 0), 0) + s.grid.burn * 0.6);

const SIDES = ['sur', 'norte', 'lado de la playa'];
export function launch(s: State, size: number, side = Math.floor(next(s) * 3)) {
  const v = adapter.spawnVectors(s), o = v[side % v.length];
  let k = 0;
  for (const p of adapter.compose(size)) {
    const x = o.x + (k % 4) - 2, y = o.y + Math.floor(k / 4) - 1; k++;
    if (isWater(s, at(x, y))) continue;
    const q = adapter.profiles[p];
    s.foes.push({ id: s.id++, x, y, hp: q.hp, maxHp: q.hp, profile: p, path: [], repath: 0, hit: 0, born: s.tick, goal: 0 });
  }
  s.wave = { killed: 0, breaches: 0, total: s.foes.length, ev: mark(s, 'wave', `Atacan ${s.foes.length} por el ${SIDES[side % 3]}`, 'bad', 0, o.x, o.y) };
  s.alarm = s.tick;
  say(s, `Intrusión por el ${SIDES[side % 3]}`, 'bad', o.x, o.y);
}
export function strike(s: State, i: number, dmg: number) {
  if (s.wallHp[i] <= 0) return;
  s.wallHp[i] -= s.gate[i] === 5 ? dmg * 0.5 : dmg;
  adapter.onImpact?.(s, i, dmg);
  impacts.push({ i, t: s.tick }); if (impacts.length > 60) impacts.shift();
  D(s).dirty.add(i);
  if (s.wallHp[i] > 0) return;
  s.holes = s.holes.filter((h) => h.i !== i); s.holes.push({ i, tier: s.wall[i], gate: s.gate[i] > 0 });
  s.wallHp[i] = 0; s.wall[i] = 0; s.gate[i] = 0;
  if (s.wave) s.wave.breaches++;
  float(s, X(i), Y(i), 'Brecha', 'bad'); say(s, 'Han abierto una brecha', 'bad', X(i), Y(i));
  const ev = lately(s, ['breach'], 0.3) || mark(s, 'breach', 'Abren una brecha en el muro', 'bad', s.wave?.ev ?? 0, X(i), Y(i));
  for (const c of s.citizens) if (Math.abs(c.x - X(i)) + Math.abs(c.y - Y(i)) < 16) remember(s, c, 'breach', ev);
}
export function ruin(s: State, b: Building) {
  const bag = { ...b.stock };
  if (b.site) for (const r of Object.keys(b.site.got) as (keyof typeof bag)[]) bag[r] = has(bag, r) + b.site.got[r]!;
  s.treasury += b.cash; b.cash = 0;
  s.buildings.splice(s.buildings.indexOf(b), 1); unregister(s, b);
  for (const c of s.citizens) { if (c.home === b.id) c.home = 0; if (c.work === b.id) c.work = 0; }
  if (Object.values(bag).some((n) => n > 0)) heap(s, b.x, b.y, bag);
}
export function hurtBuilding(s: State, b: Building, dmg: number) {
  b.hp -= dmg * (b.tier === 4 ? 0.7 : 1);
  if (b.hp > 0) return;
  if (b.kind === 'command') { b.hp = 1; return; }
  if (s.wave && b.tier && b.kind !== 'pile') s.wave.fell = (s.wave.fell ?? 0) + 1;
  fell(s, b); ruin(s, b);
}
function goal(s: State, f: Foe): Building | null {
  let best: Building | null = null, v = -1e9;
  for (const b of s.buildings) { if (b.kind === 'pile' || KIND[b.kind].away) continue; const e = adapter.attraction(s, b) * 9 - Math.hypot(b.x - f.x, b.y - f.y); if (e > v) { v = e; best = b; } }
  return best;
}
export function threats(s: State) {
  if (s.autoWaves && s.tick >= s.nextWave && !s.foes.length) { launch(s, Math.round(s.waveSize * rule(s, 'attract') * shield(s) * watched(s) * scent(s)), s.side); s.side = Math.floor(next(s) * 3); s.nextWave = s.tick + DAY * 3; }
  if (!s.foes.length) return;
  for (const f of s.foes) {
    const p = adapter.profiles[f.profile];
    if (f.repath-- <= 0) { const g = goal(s, f); f.goal = g?.id ?? 0; f.path = g ? route(s, f.x, f.y, g.x, g.y, g.w, g.h, 'foe') ?? [] : []; f.repath = 45 + (f.id % 20); }
    if (f.hit > 0) f.hit--;
    // The first closed wall ahead, within reach.
    const wall = f.path.slice(0, p.reach).find((i) => s.wallHp[i] > 0 && s.gate[i] !== 1 && s.gate[i] !== 2);
    const g = f.path.length <= p.reach ? get(s, f.goal) : undefined, inWay = f.path[0] !== undefined ? D(s).occ[f.path[0]] : 0;
    if (wall !== undefined) { if (!f.hit) { strike(s, wall, p.damage); f.hit = p.every; } }
    else if (g || inWay) { if (!f.hit) { const b = g ?? get(s, inWay); if (b) hurtBuilding(s, b, p.damage); f.hit = p.every; f.repath = Math.min(f.repath, 10); } }
    else if (f.path.length) {
      const i = f.path[0], dx = X(i) - f.x, dy = Y(i) - f.y, l = Math.hypot(dx, dy), v = p.speed / (1 + s.flood[at(Math.round(f.x), Math.round(f.y))] * 6);
      if (l < v) { f.x = X(i); f.y = Y(i); f.path.shift(); } else { f.x += (dx / l) * v; f.y += (dy / l) * v; }
    }
    for (const c of s.citizens) if (!f.hit && !(c.act === 'rest' && c.home) && Math.abs(c.x - f.x) + Math.abs(c.y - f.y) < 1.4) { c.health -= p.damage; f.hit = p.every; }
  }
  if (s.tick % 10 === 0) for (const b of s.buildings) if (b.kind === 'tower' && b.tier > 0 && b.power > 0.2) {
    const f = s.foes.find((q) => Math.hypot(q.x - b.x, q.y - b.y) < 7.5);
    if (f && has(b.stock, 'ammo') >= 1) { use(s, b.stock, 'ammo', 1); f.hp -= 15 * (b.tier >= 3 ? 1.4 : 1); shots.push({ x: b.x, y: b.y, u: f.x, v: f.y, t: s.tick }); if (shots.length > 40) shots.shift(); } else if (f) b.why = 'Sin munición';
  }
  if (s.tick % 14 === 0) for (const c of s.citizens) if (c.job === 'guard') { const f = s.foes.find((q) => Math.hypot(q.x - c.x, q.y - c.y) < 4.5); if (f) { f.hp -= 9; shots.push({ x: c.x, y: c.y, u: f.x, v: f.y, t: s.tick }); } }
  for (const f of s.foes) if (f.hp <= 0 && s.wave) s.wave.killed++;
  // What finds nothing to do goes back after a day.
  s.foes = s.foes.filter((f) => f.hp > 0 && s.tick - f.born < DAY);
  if (!s.foes.length && s.wave) {
    const w = s.wave; s.wave = null;
    // Those who found nothing to take come back with more. Those who did, with the same: a city that has been hit gets room to stand up again.
    if (s.autoWaves && !w.fell) s.waveSize = Math.min(30, s.waveSize * 1.18 + signature(s) / 60);
    if (!w.breaches) { const ev = mark(s, 'held', 'El muro aguanta', 'good', w.ev ?? 0); for (const c of s.citizens) remember(s, c, 'held', ev); }
    say(s, w.fell ? `${w.fell === 1 ? 'Un edificio' : `${w.fell} edificios`} en ruinas. El próximo ataque no será mayor` : w.breaches ? `Rechazados con ${w.breaches === 1 ? 'una brecha' : `${w.breaches} brechas`}` : 'El muro ha aguantado', w.fell ? 'bad' : w.breaches ? 'info' : 'good');
  }
}
/** Only for drawing. */
export const impacts: { i: number; t: number }[] = [];
export const shots: { x: number; y: number; u: number; v: number; t: number; low?: boolean }[] = [];
