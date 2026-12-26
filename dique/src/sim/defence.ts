/**
 * Where the next ones will come in, whether that stretch will hold, and what can be done before they get there.
 * They choose it when the first signs show and never change their mind, so what is shown is what happens.
 */
import { GUARD, TOWER, breachAt, dist, towersAt } from './breach.ts';
import { DAY, N, WALLS, type Bag } from './data.ts';
import { spare } from './economy.ts';
import { abed } from './fever.ts';
import { boxes, route } from './path.ts';
import { wallMax } from './scars.ts';
import { EARLY } from './wild.ts';
import { build, lay, staff } from './sim.ts';
import { D, X, Y, at, afford, get, has, type Building, type Citizen, type Foe, type State, type Way } from './state.ts';
import { blunt, trickOf } from './cunning.ts';
import { grit, pride } from './tales.ts';
import { goal, threat } from './threat.ts';
import { GAPS, cannotPlace } from './world.ts';

/** How many come forward each time, how much of the city can, how many towers fit by one stretch and how early the guard is there. */
export const LEVY = 4, MOST = 0.35, TOWERS = 4;
/** Where the odds stop being good, and where they are lost. */
export const TIGHT = 0.3, LOST = 0.6;
/** How many of the guard are really there at any one time: the rest eat, drink or sleep. */
const SHOWS = 0.6;

const walks = (p: string) => !threat().profiles[p]?.way;
/** Gates are shut by the time they get there, so the way is looked for as if they already were. */
function shut<T>(s: State, f: () => T): T { const was = s.gate; s.gate = s.gate.map((g) => (g ? 4 : 0)) as typeof was; try { return f(); } finally { s.gate = was; } }
/** Where the wall is open, or never was closed. */
const open = (s: State, i: number) => !s.wall[i] && (s.holes.some((h) => h.i === i) || GAPS.includes(i));
/** The whole opening, not just the tile they would step on. */
function gap(s: State, i: number): number[] {
  const run = (d: number) => { const l: number[] = []; for (let j = i + d; open(s, j) && l.length < 5; j += d) l.push(j); return l; }, x = [...run(-1), i, ...run(1)], y = [...run(-N), i, ...run(N)];
  return x.length >= y.length ? x : y;
}
/** The stretch those of this side will go for: the way of the heaviest one, up to the wall. Null when none of them has to cross it. */
export function wayIn(s: State, side: number, list: string[]): Way | null {
  const p = [...new Set(list)].filter(walks).sort((a, b) => threat().profiles[b].damage - threat().profiles[a].damage)[0]; if (!p) return null;
  const l = threat().spawnVectors(s, p), o = l[side % l.length], g = goal(s, { id: 0, x: o.x, y: o.y, profile: p } as Foe), w = g && shut(s, () => route(s, o.x, o.y, g.x, g.y, g.w, g.h, 'foe')); if (!w) return null;
  const k = w.findIndex((i) => s.wall[i] > 0 || open(s, i)); if (k < 1) return null;
  const i = w[k], along = s.wall[i - 1] && s.wall[i + 1] ? 1 : s.wall[i - N] && s.wall[i + N] ? N : 0;
  return { i, l: s.wall[i] ? (along ? [i - along, i, i + along].filter((j) => !s.gate[j] && Math.abs(s.elev[j] - s.elev[i]) < 2) : [i]) : gap(s, i), out: w[k - 1], in: w[Math.min(w.length - 1, k + 1)], path: w.slice(0, k) };
}

/** Before they come it is enough that there is some light to give them: they will be first in line for it. */
export const lit = (s: State, b: Building) => b.power > 0.2 || (!s.foes.length && (s.battery > 10 || s.grid.wind + s.grid.burn > 1));
const armed = (s: State, b: Building) => b.tier > 0 && lit(s, b) && has(b.stock, 'ammo') >= 1;
export const fit = (c: Citizen) => c.job === 'guard' && c.sick <= 0 && c.health > 25 && !c.aboard;
export interface Odds { /** Damage the worst stretch will take, against what it can. */ share: number; state: 'hold' | 'tight' | 'fall' | 'open'; wall: number; towers: number; guards: number }
/** What a new tower would find to shoot with: what is kept anywhere but in the other towers, and what the armoury turns out meanwhile. */
const rounds = (s: State) => Math.min(14, Math.floor(s.buildings.reduce((n, b) => n + (b.tier && b.kind !== 'tower' ? spare(s, b, 'ammo') + (b.kind === 'armory' && b.staff && has(b.stock, 'parts') >= 1 ? 6 : 0) : 0), 0)));
/** With what is already on its way finished in time, and one thing more. */
export type Plus = 'plan' | 'blind' | Step;
/** The fight in small: the same shots, the same walls and the same blows, five ticks at a time and without moving anybody. */
export function odds(s: State, w: Way, list: string[], what?: Plus): Odds {
  const trick = what === 'blind' ? undefined : trickOf(s), plus = what === 'blind' ? undefined : what, off = blunt(trick, 'tower');
  const q = threat().profiles, t = towersAt(s, w).filter((b) => (plus && !b.tier) || armed(s, b)).map((b) => ({ far: dist(w.out, b.x, b.y), hit: TOWER.round * (b.tier >= 3 ? 1.4 : 1) * off, ammo: b.tier ? has(b.stock, 'ammo') : rounds(s) })), l = s.citizens.filter(fit), g = l.length + (plus === 'levy' ? LEVY : 0), hit = (l.reduce((n, c) => n + grit(c), 0) + (plus === 'levy' ? LEVY : 0)) * pride(s) * blunt(trick, 'guard');
  if (plus === 'tower') t.push({ far: 3, hit: TOWER.round * off, ammo: rounds(s) });
  const tier = (i: number) => (plus === 'fort' ? Math.min(3, Math.max(2, s.wall[i] + 1)) : plus && s.works.find((k) => k.i === i && k.what === 'wall')?.tier) || 0;
  const hp = w.l.map((i) => (s.gate[i] ? 2 : 1) * Math.max(1, s.wallHp[i], tier(i) > s.wall[i] ? WALLS[tier(i)].hp : 0)), hurt = w.l.map(() => 0), stand = Math.min(4, dist(w.out, X(w.in), Y(w.in)));
  let bait = s.wild.ready.scav ? 6 : 0; const come = list.map((p, k) => ({ p, k, hp: q[p].hp, far: w.path.length + (k >> 2) })).filter((f) => q[f.p].way !== 'wade' && !(f.p === 'scav' && bait-- > 0));
  const DT = 5; for (let k = 0; k < DAY && come.length; k += DT) {
    for (const f of come) { const v = q[f.p]; if (f.far > 0 || v.way) f.far -= v.speed * DT; else hurt[f.k % w.l.length] += (v.damage / v.every) * DT * (f.p === 'ram' && s.wild.ready.ram ? 0.5 : 1); }
    const first = (reach: number) => come.find((f) => f.hp > 0 && f.far > -6 && Math.max(0, f.far) < reach);
    if (k % 10 === 0) for (const b of t) { const f = b.ammo >= 1 && first(TOWER.reach - b.far); if (f) { b.ammo--; f.hp -= b.hit; } }
    const f = first(GUARD.reach - stand); if (f) f.hp -= hit * SHOWS * GUARD.rate * DT;
    for (let n = come.length - 1; n >= 0; n--) if (come[n].hp <= 0 || come[n].far < -6) come.splice(n, 1);
  }
  const share = Math.max(...hurt.map((n, k) => n / hp[k]));
  return { share, wall: hp.reduce((n, v) => n + v, 0), towers: t.length, guards: g, state: w.l.some((i) => open(s, i) && !tier(i)) ? 'open' : share < TIGHT ? 'hold' : share < LOST ? 'tight' : 'fall' };
}

// ---------------------------------------------------------------- What can be done

/** A tier more for the stretch, or closing it. */
export const fortCost = (s: State, w: Way): Bag => { const c: Bag = {}; for (const i of w.l) for (const [r, n] of Object.entries(WALLS[Math.min(3, Math.max(2, s.wall[i] + 1))].cost)) if (s.wall[i] < 3) c[r as 'concrete'] = has(c, r as 'concrete') + n; return c; };
/** Too late to finish something that takes this long. */
const late = (s: State, n: number) => !!s.omen && s.omen.at - s.tick < n;
const laying = (s: State, w: Way) => s.works.some((q) => w.l.includes(q.i) && (q.what === 'wall' || q.what === 'gate'));
export function cannotFortify(s: State, w: Way): string {
  if (laying(s, w)) return 'Ya van a ello';
  if (w.l.every((i) => s.wall[i] >= 3)) return 'No puede ser más fuerte';
  return late(s, DAY * 0.2) ? 'Ya no da tiempo' : afford(s, fortCost(s, w));
}
export function fortify(s: State, w: Way): string {
  const no = cannotFortify(s, w); if (no) return no; let why = '';
  for (const i of w.l) if (s.wall[i] < 3) why = lay(s, 'wall', i, Math.max(2, s.wall[i] + 1)) || why;
  return why;
}
/** Behind the wall, as near as it fits, without shutting anybody in. */
function spot(s: State, w: Way): number {
  const dx = Math.sign(X(w.in) - X(w.out)), dy = Math.sign(Y(w.in) - Y(w.out)); let best = -1, d = 6.5;
  for (let y = Y(w.i) - 6; y <= Y(w.i) + 6; y++) for (let x = X(w.i) - 6; x <= X(w.i) + 6; x++) {
    const i = at(x, y), e = dist(w.out, x, y); if (e >= d || e < 2 || (x - X(w.i)) * dx + (y - Y(w.i)) * dy < 1 || w.path.includes(i) || i === w.in || Math.abs(s.elev[i] - s.elev[w.in]) > 2) continue;
    if (cannotPlace(s, 'tower', x, y) || boxes(s, x, y, 1, 1)) continue; best = i; d = e;
  }
  return best;
}
export function cannotTower(s: State, w: Way): string {
  const l = towersAt(s, w); if (l.some((b) => !b.tier)) return 'Ya se está levantando una'; if (l.length >= TOWERS) return 'Ya hay cuatro torres';
  if (rounds(s) < 6) return 'No hay munición para otra: la hace la armería'; if (late(s, DAY * 0.35)) return 'Ya no da tiempo';
  return spot(s, w) < 0 ? 'No cabe ninguna' : afford(s, { concrete: 8, parts: 2 });
}
export function tower(s: State, w: Way): string {
  const no = cannotTower(s, w); if (no) return no; const i = spot(s, w), why = build(s, 'tower', X(i), Y(i)); if (why) return why;
  const b = get(s, D(s).occ[i]); if (b) { b.priority = 2; b.site!.need.ammo = 8; } return '';
}
/** They leave what they were doing, and go back to it when it is over. */
export function cannotLevy(s: State): string {
  return (s.levy ?? 0) + s.crew.guard + LEVY > s.citizens.length * MOST ? 'No puede venir más gente' : '';
}
export function levy(s: State): string { const no = cannotLevy(s); if (no) return no; s.levy = (s.levy ?? 0) + LEVY; staff(s); return ''; }

export type Step = 'fort' | 'tower' | 'levy';
const TRY: [Step, (s: State, w: Way) => string][] = [['fort', cannotFortify], ['tower', cannotTower], ['levy', cannotLevy]];
/** What would help most and can be done now. Nothing when it already holds. */
export function best(s: State, w: Way, list: string[]): Step | null {
  const o = odds(s, w, list, 'plan'); if (o.state === 'hold') return null; const l = TRY.filter(([, no]) => !no(s, w)).map(([k]) => k);
  if (o.state === 'open') return l.includes('fort') ? 'fort' : l[0] ?? null;
  // Against what they bring for one, the other.
  if (trickOf(s) === 'plates' && l.includes('levy')) return 'levy'; if (trickOf(s) === 'smoke' && l.includes('tower')) return 'tower';
  // More hands and towers cut the fight short; a better wall only buys time.
  return (o.towers < 2 && l.includes('tower') ? 'tower' : l.includes('fort') ? 'fort' : l.includes('tower') ? 'tower' : l[0]) ?? null;
}
export const take = (s: State, w: Way, k: Step): string => (k === 'fort' ? fortify(s, w) : k === 'tower' ? tower(s, w) : levy(s));

/** The same answer for everyone who asks within a few ticks: the map asks at every frame. */
const known = new WeakMap<State, { key: string; now: Odds; plan: Odds }>();
export function verdict(s: State): { now: Odds; plan: Odds } | null {
  const o = s.omen; if (!o?.way) return null; const key = `${o.at}|${s.tick >> 4}|${s.works.length}|${s.levy ?? 0}|${s.buildings.length}|${s.wild.ready.ram ?? 0}${s.wild.ready.scav ?? 0}${o.trick ?? ''}${o.list.length}`, k = known.get(s); if (k?.key === key) return k;
  const n = { key, now: odds(s, o.way, o.list), plan: odds(s, o.way, o.list, 'plan') }; known.set(s, n); return n;
}

// ---------------------------------------------------------------- Where each one stands

/** Where the guard waits: behind the stretch, from a little before they come until it breaks. */
export function post(s: State): number {
  const w = breachAt(s); if (!w) return -1;
  return s.wave ? (s.foes.some((f) => f.via !== undefined) ? w.in : -1) : s.omen!.at - s.tick < EARLY ? w.in : -1;
}
/** Behind a door nobody can hurt them. */
export const tucked = (s: State, c: Citizen) => !c.path.length && ((c.act === 'rest' && !!c.home) || (c.act === 'flee' && c.target > 0) || abed(s, c));
