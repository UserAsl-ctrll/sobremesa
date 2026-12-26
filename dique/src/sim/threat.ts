/**
 * What attacks is not decided here. An adapter says where it comes from, what draws it and how it hits;
 * the rest of the simulation only knows about damage to tiles. The one of the story is in monsters.ts; the tests bring their own.
 */
import { DAY, KIND } from './data.ts';
import { climb, route } from './path.ts';
import { heap } from './agents.ts';
import { fell } from './repair.ts';
import { broke, held } from './scars.ts';
import { lately, mark } from './chronicle.ts';
import { scent, watched } from './valley.ts';
import { LEAD, den } from './wild.ts';
import { shield } from './rival.ts';
import { GUARD, TOWER } from './breach.ts';
import { tucked, wayIn } from './defence.ts';
import { rule } from './rules.ts';
import { grieve } from './ties.ts';
import { fallen, inShort, fought, grit, pride, shattered, tell, wounded } from './tales.ts';
import { CAMP, camping } from './camp.ts';
import { allying } from './ally.ts';
import { siding, turn } from './third.ts';
import { LESS } from './brain.ts';
import { MUSTER, brood, demand, lived, march, muster, rethink } from './chief.ts';
import { blunt, peek, raids, spy, type Trick } from './cunning.ts';
import { remember } from './society.ts';
import { D, X, Y, at, float, get, has, isWater, say, unregister, use, type Building, type Foe, type State, type Way } from './state.ts';
import { next } from './rng.ts';

export interface Profile { hp: number; speed: number; reach: number; damage: number; every: number; /** Climbs over walls, or swims. */ way?: 'climb' | 'wade' }
/** Somewhere to go: a building, or a place of its own with a number below zero. */
export interface Spot { id: number; x: number; y: number; w: number; h: number }
export interface ThreatAdapter {
  id: string;
  profiles: Record<string, Profile>;
  /** Where they come in: south, north and beach. */
  spawnVectors(s: State, profile: string): { x: number; y: number }[];
  /** How much each building draws them: noise, light, heat, green. Without a kind, how much it draws in all. */
  attraction(s: State, b: Building, profile?: string): number;
  /** Which kinds make up a wave of this size. */
  compose(size: number, s?: State, side?: number): string[];
  /** Where this one goes, when it is not simply to what draws it most. */
  aim?(s: State, f: Foe): Spot | undefined;
  /** What it does on getting there. False when it is plain damage. */
  reach?(s: State, f: Foe, id: number): boolean;
  force?(s: State, f: Foe, dmg: number): number;
  onImpact?(s: State, tile: number, dmg: number): void;
  onArrival?(s: State, list: string[]): void;
  onDeath?(s: State, f: Foe): void;
  /** When the last one is gone. */
  onEnd?(s: State): void;
  tick?(s: State): void;
}
export const useThreat = (a: ThreatAdapter) => { den.is = a; };
export const threat = () => den.is!;
/** Noise, light and heat of the whole place. The bigger it is, the bigger what comes. */
export const signature = (s: State) => Math.round(s.buildings.reduce((n, b) => n + (b.tier > 0 ? threat().attraction(s, b) : 0), 0) + s.grid.burn * 0.6);

export const SIDES = ['sur', 'norte', 'lado de la playa', 'mar'];
/** They come in together. If others are already here, they join them. */
export function launch(s: State, size: number, side = Math.floor(next(s) * 3), list = threat().compose(size, s, side), way: Way | null = wayIn(s, side, list), trick?: Trick) {
  let k = 0, first: { x: number; y: number } | undefined; const was = s.foes.length;
  for (const p of list) {
    const v = threat().spawnVectors(s, p), o = v[side % v.length], q = threat().profiles[p]; let x = o.x + (k % 4) - 2, y = o.y + Math.floor(k / 4) - 1; k++; first ??= o;
    // On the same ground as the rest: from the top of a cliff there is no way down to where they are going.
    if (climb(s, at(x, y), at(o.x, o.y)) > 2) { x = o.x; y = o.y; }
    if (isWater(s, at(x, y)) && q.way !== 'wade') continue;
    s.foes.push({ id: s.id++, x, y, hp: q.hp, maxHp: q.hp, profile: p, path: [], repath: 0, hit: 0, born: s.tick, goal: 0, home: at(x, y), ...(way && !q.way && { via: way.l[k % way.l.length] }) });
  }
  const n = s.foes.length - was; if (!n || !first) return;
  const ev = mark(s, 'wave', `Atacan ${n} por el ${SIDES[side]}`, 'bad', 0, first.x, first.y);
  if (s.wave) { s.wave.total += n; if (way) { s.wave.way = way; s.wave.side = side; } } else s.wave = { killed: 0, breaches: 0, total: n, ev, way, side, from: at(first.x, first.y) };
  if (trick) s.wave.trick = trick;
  const came = (s.wave.came ??= {}); for (const f of s.foes.slice(was)) came[f.profile] = (came[f.profile] ?? 0) + 1;
  s.alarm = s.tick; threat().onArrival?.(s, list);
  say(s, `Intrusión por el ${SIDES[side]}`, 'bad', first.x, first.y);
}
export function strike(s: State, i: number, dmg: number) {
  if (s.wallHp[i] <= 0) return;
  s.wallHp[i] -= s.gate[i] === 5 ? dmg * 0.5 : dmg;
  threat().onImpact?.(s, i, dmg);
  impacts.push({ i, t: s.tick }); if (impacts.length > 60) impacts.shift();
  D(s).dirty.add(i); if (s.wave) s.wave.at = i;
  if (s.wallHp[i] > 0) return;
  s.holes = s.holes.filter((h) => h.i !== i); s.holes.push({ i, tier: s.wall[i], gate: s.gate[i] > 0 });
  s.wallHp[i] = 0; s.wall[i] = 0; s.gate[i] = 0;
  if (s.wave) s.wave.breaches++;
  float(s, X(i), Y(i), 'Brecha', 'bad'); say(s, 'Han abierto una brecha', 'bad', X(i), Y(i));
  const ev = lately(s, ['breach'], 0.3) || mark(s, 'breach', 'Abren una brecha en el muro', 'bad', s.wave?.ev ?? 0, X(i), Y(i));
  broke(s, i, ev); shattered(s, i);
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
export function goal(s: State, f: Foe): Spot | undefined {
  const own = threat().aim?.(s, f); if (own) return own;
  let best: Building | undefined, v = -1e9;
  for (const b of s.buildings) { if (b.kind === 'pile' || KIND[b.kind].away) continue; const e = threat().attraction(s, b, f.profile) * 9 - Math.hypot(b.x - f.x, b.y - f.y); if (e > v) { v = e; best = b; } }
  return best;
}
/** To the foot of the stretch it chose, always from outside, and then against it. */
function siege(s: State, f: Foe, via: number): number[] | null {
  const w = s.wave?.way; if (!w) return null; if (Math.abs(X(via) - f.x) < 1.6 && Math.abs(Y(via) - f.y) < 1.6) return [via];
  for (const foot of [w.out + via - w.i, w.out]) { const l = route(s, f.x, f.y, X(foot), Y(foot), 1, 1, 'foe', true); if (l && !l.some((i) => s.wallHp[i] > 0)) return l; }
  return null;
}
/** How many would come by each side as things are. */
export const crowd = (s: State, side: number) => s.waveSize * rule(s, 'attract') * shield(s, side) * watched(s) * scent(s) * (s.wild.thin ?? 1) + (s.pact?.plot ?? 0);
/** The signs show a while before they do: what comes is settled then, and it does not change. */
function foresee(s: State) {
  if (s.omen && s.omen.at !== s.nextWave) s.omen = null;
  if (!s.autoWaves || s.foes.length) return;
  // A deal is a deal, once.
  if (!s.omen && s.wild.truce && s.nextWave - s.tick < LEAD) { delete s.wild.truce; rethink(s); s.nextWave += CAMP.calm; mark(s, 'truce', 'Cumplen el trato: esta vez no vienen', 'good', lately(s, ['deal'], 9)); say(s, 'Cumplen el trato: esta vez no vienen', 'good', 62, 60); }
  if (!s.omen && s.nextWave - s.tick < MUSTER && !(!s.chief?.plan && turn(s))) muster(s, crowd);
  if (!s.omen && s.nextWave - s.tick < LEAD) {
    const p = s.chief!.plan!;
    const o: NonNullable<State['omen']> = s.omen = { at: s.nextWave, side: s.side, list: threat().compose(Math.max(1, Math.round(crowd(s, s.side) * (p.how ? LESS : 1))), s, s.side) }; o.way = wayIn(s, o.side, o.list);
    delete s.wild.thin;
    // What they have learnt, and who is out there watching so that they know.
    const k = p.how, i = raids(s).length && s.nextWave - s.tick > LEAD / 2 ? peek(s) : -1; if (k) o.trick = k; if (i >= 0) o.eye = { i, by: [] }; demand(s);
  }
  if (s.omen && s.omen.way === undefined) s.omen.way = wayIn(s, s.omen.side, s.omen.list);
  if (s.omen && s.tick >= s.nextWave) { const o = s.omen; s.omen = null; march(s); launch(s, o.list.length, o.side, o.list, o.way, o.trick); s.nextWave = s.tick + DAY * 3; }
}
export function threats(s: State) {
  foresee(s); if (s.tick % 10 === 0) { spy(s); camping(s); brood(s); allying(s); siding(s); } threat().tick?.(s);
  if (s.levy && !s.foes.length && !s.omen) s.levy = 0;
  if (!s.foes.length) return;
  for (const f of s.foes) {
    const p = threat().profiles[f.profile], swim = p.way === 'wade';
    // All to the stretch they chose. Once it breaks, or if there is nothing there to break, each to its own.
    if (f.via !== undefined && (f.away || s.wave?.breaches || !s.wall[f.via])) { delete f.via; f.repath = 0; }
    if (f.repath-- <= 0) { const g = f.via === undefined ? goal(s, f) : undefined, w = f.via !== undefined ? siege(s, f, f.via) : g && route(s, f.x, f.y, g.x, g.y, g.w, g.h, p.way ?? 'foe'); if (!w) delete f.via; f.goal = w && g ? g.id : 0; f.path = w ?? []; f.lost = !w; f.repath = 45 + (f.id % 20); }
    if (f.hit > 0) f.hit--;
    // On its way out, and out.
    if (f.away && !f.lost && f.path.length < 2) { f.gone = true; continue; }
    // The first closed wall ahead, within reach.
    const wall = p.way === 'climb' ? undefined : f.path.slice(0, p.reach).find((i) => s.wallHp[i] > 0 && s.gate[i] !== 1 && s.gate[i] !== 2);
    const g = f.goal && f.path.length <= p.reach ? f.goal : 0, inWay = f.path[0] !== undefined && p.way !== 'climb' ? D(s).occ[f.path[0]] : 0, dmg = threat().force?.(s, f, p.damage) ?? p.damage;
    if (wall !== undefined) { if (!f.hit) { strike(s, wall, dmg); f.hit = p.every; } }
    else if (g || inWay) { if (!f.hit) { f.hit = p.every; f.repath = Math.min(f.repath, 10); if (!g || !threat().reach?.(s, f, g)) { const b = get(s, g || inWay); if (b) hurtBuilding(s, b, dmg); } } }
    else if (f.path.length) {
      const i = f.path[0], dx = X(i) - f.x, dy = Y(i) - f.y, l = Math.hypot(dx, dy), v = p.speed / (1 + (swim ? 0 : s.flood[at(Math.round(f.x), Math.round(f.y))] * 6));
      if (Math.abs(dx - dy) > 0.01) f.face = dx - dy > 0 ? 1 : -1;
      if (l < v) { f.x = X(i); f.y = Y(i); f.path.shift(); } else { f.x += (dx / l) * v; f.y += (dy / l) * v; }
    }
    for (const c of s.citizens) if (!f.hit && !tucked(s, c) && Math.abs(c.x - f.x) + Math.abs(c.y - f.y) < 1.4) { c.health -= p.damage; f.hit = p.every; wounded(s, c, f.profile); }
  }
  if (s.tick % 10 === 0) for (const b of s.buildings) if (b.kind === 'tower' && b.tier > 0 && b.power > 0.2) {
    const f = s.foes.find((q) => q.hp > 0 && Math.hypot(q.x - b.x, q.y - b.y) < TOWER.reach);
    if (f && has(b.stock, 'ammo') >= 1) { use(s, b.stock, 'ammo', 1); const was = f.hp; f.hp -= TOWER.round * (b.tier >= 3 ? 1.4 : 1) * blunt(s.wave?.trick, 'tower'); if (s.wave && was > 0 && f.hp <= 0) s.wave.towers = (s.wave.towers ?? 0) + 1; shots.push({ x: b.x, y: b.y, u: f.x, v: f.y, t: s.tick }); if (shots.length > 40) shots.shift(); } else if (f) b.why = 'Sin munición';
  }
  // Nobody hits what is already down, so each one is stopped by someone.
  if (s.tick % 14 === 0) { const more = pride(s) * blunt(s.wave?.trick, 'guard'); for (const c of s.citizens) if (c.job === 'guard') { const f = s.foes.find((q) => q.hp > 0 && Math.hypot(q.x - c.x, q.y - c.y) < GUARD.reach); if (f) { f.hp -= 9 * grit(c) * more; fought(s, c, f); shots.push({ x: c.x, y: c.y, u: f.x, v: f.y, t: s.tick }); } } }
  for (const f of s.foes) if (f.hp <= 0 && !f.gone) { if (s.wave) s.wave.killed++; threat().onDeath?.(s, f); }
  // What finds nothing to do goes back after a day, and sooner if there is no way in.
  s.foes = s.foes.filter((f) => f.hp > 0 && !f.gone && s.tick - f.born < (f.lost ? DAY / 3 : DAY));
  if (!s.foes.length && s.wave) {
    const w = s.wave, took = Math.round(w.took ?? 0), t = tell(s, w, w.ev ?? 0), tail = t && inShort(t) ? `. ${inShort(t)}` : ''; s.wave = null; if (t) grieve(s, t); if (t) lived(s, t); threat().onEnd?.(s);
    // Those who found nothing to take come back with more. Those who did, with the same: a city that has been hit gets room to stand up again.
    if (s.autoWaves && !w.fell && !took) s.waveSize = Math.min(40, s.waveSize * 1.3 + signature(s) / 60);
    if (!w.breaches) { const ev = mark(s, 'held', 'El muro aguanta', 'good', w.ev ?? 0); for (const c of s.citizens) remember(s, c, 'held', ev); if (w.at !== undefined) held(s, w.at, w.total, ev); }
    say(s, `${took ? `Se van con ${took} de comida${w.breaches ? ' y dejan el muro abierto' : ''}` : w.fell ? `${w.fell === 1 ? 'Un edificio' : `${w.fell} edificios`} en ruinas. El próximo ataque no será mayor` : w.breaches ? `Rechazados con ${w.breaches === 1 ? 'una brecha' : `${w.breaches} brechas`}` : 'El muro ha aguantado'}${tail}`, w.fell || took ? 'bad' : w.breaches || (t && fallen(t).length) ? 'info' : 'good');
  }
}
/** Only for drawing. */
export const impacts: { i: number; t: number }[] = [];
export const shots: { x: number; y: number; u: number; v: number; t: number; low?: boolean }[] = [];
