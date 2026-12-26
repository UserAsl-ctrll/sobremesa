/**
 * «Las siete noches»: how it is played, with no screen in sight. By day you walk, talk and pay for what goes up; by night you hold the dam.
 * It borrows the land and the buildings of the city, and none of its rules. `Tale` is what is saved; `Game` is what is on the ground right now.
 */
import { AFTER, BEASTS, BREAK, DAYS, ENDINGS, INCOME, LANES, LAST, LOOT, TOUGH, NIGHTS, SIDES, SPOTS, type Beast, type Choice, type Flag, type Group, type Lane, type Side, type Spot } from './sagadata.ts';
import { DAY, N } from './data.ts';
import { next } from './rng.ts';
import { D, SEA, X, Y, at, isWater, type Building, type State } from './state.ts';
import { newWorld, place } from './world.ts';

/** What is kept from one time to the next. It is written down at dawn, so a lost night starts again from its own day. */
export interface Tale { v: 1; rng: number; night: number; coin: number; lv: Record<Spot, number>; trust: Record<Side, number>; flags: Flag[]; gone: Side[]; asked: boolean; met: Beast[]; falls: number; end?: string; dam?: number }
export const begin = (seed = 7): Tale => ({ v: 1, rng: seed, night: 0, coin: 0, lv: Object.fromEntries(Object.keys(SPOTS).map((k) => [k, 0])) as Tale['lv'], trust: { wall: 0, green: 0, motor: 0 }, flags: [], gone: [], asked: false, met: [], falls: 0 });
export const keep = (t: Tale) => JSON.stringify(t);
export function load(text: string): Tale | null { try { const t = JSON.parse(text); return t?.v === 1 && t.lv && t.trust ? { ...begin(), ...t } : null; } catch { return null; } }

export interface Unit { id: number; kind: 'you' | 'spear' | 'bow' | Side | 'chief' | 'guest'; x: number; y: number; hp: number; max: number; face: 1 | -1; run: boolean; cool: number; swing: number; hurt: number; down: number; px: number; py: number; shy: number }
export interface Foe { id: number; kind: Beast; x: number; y: number; hp: number; max: number; face: 1 | -1; cool: number; hurt: number; dizzy: number; kx: number; ky: number; wind: number; slow: number }
export interface Shot { x: number; y: number; z: number; to: number; v: number; hit: number; kind: 'arrow' | 'bolt' | 'spit'; mine: boolean }
export interface Drop { x: number; y: number; n: number; t: number; got?: boolean }
/** Things that are only seen: they live `len` seconds. */
export interface Spark { kind: 'slash' | 'ring' | 'puff' | 'word' | 'arc' | 'coin' | 'leaf'; x: number; y: number; t: number; len: number; a?: number; text?: string; tone?: 'good' | 'bad' | 'info'; u?: number; v?: number }
export type Sound = 'swing' | 'hit' | 'strike' | 'coin' | 'pay' | 'built' | 'horn' | 'dawn' | 'hurt' | 'down' | 'crack' | 'talk' | 'lost' | 'shot';
export interface Game {
  tale: Tale; s: State; phase: 'day' | 'night' | 'lost' | 'end'; t: number; id: number;
  you: Unit; mates: Unit[]; foes: Foe[]; shots: Shot[]; drops: Drop[]; sparks: Spark[]; noise: Sound[];
  queue: Group[]; total: number; dam: number; damMax: number; hold: { x: number; y: number } | null;
  /** Seconds until the strike is ready, and how much of the spot you stand on has been paid. */
  strike: number; paid: { spot: Spot; n: number; wait: number } | null; field: Float32Array; stale: boolean; quiet: Record<string, number>; slow: number;
  shake: number; dash: { t: number; x: number; y: number } | null;
}
export interface Pad { x: number; y: number; strike?: boolean }

// ---------------------------------------------------------------- The land
const HEART = { x: 58, y: 54 }, TOWER: Record<'north' | 'south' | 'beach', [number, number]> = { north: [63, 41], south: [60, 73], beach: [79, 71] };
export const TOWERS = Object.keys(TOWER) as (keyof typeof TOWER)[];
export const FEET = 30;
const heartOf = (s: State) => s.buildings.find((b) => b.kind === 'command')!;
/** Which buildings show each thing that can be raised. */
const SHOWS: Partial<Record<Spot, (b: Building) => boolean>> = { heart: (b) => b.kind === 'command', homes: (b) => b.kind === 'habitat' && b.y > 45 && b.x < 82 && b.y < 90, garden: (b) => b.kind === 'greenhouse', spears: (b) => b.kind === 'mixer' || b.kind === 'warehouse', bows: (b) => b.kind === 'bakery' || b.kind === 'market', forge: (b) => b.kind === 'foundry', clinic: (b) => b.kind === 'clinic', north: (b) => b.kind === 'tower' && b.y < 50, south: (b) => b.kind === 'tower' && b.y > 50 && b.x < 70, beach: (b) => b.kind === 'tower' && b.x > 70 };
export function land(t: Tale): State {
  const s = newWorld(7);
  s.citizens = []; s.carts = []; s.barges = [];
  const post = s.buildings.find((b) => b.x > 90); if (post) post.tier = 2;
  if (!s.buildings.some(SHOWS.beach!)) { const [x, y] = TOWER.beach; for (let v = y; v < y + 1; v++) s.tree[at(x, v)] = 0; if (!D(s).occ[at(x, y)]) place(s, 'tower', x, y, 1); }
  s.tick = Math.floor(DAY * 0.5); dress(s, t); return s;
}
/** Puts the land as the story says: how high each building is, what is walled and how far the green reaches. */
export function dress(s: State, t: Tale) {
  for (const k of Object.keys(SHOWS) as Spot[]) for (const b of s.buildings) if (SHOWS[k]!(b)) { const n = Math.min(4, 1 + t.lv[k] + (SPOTS[k].cost.length < 3 && t.lv[k] ? 1 : 0)); if (b.tier !== n) { b.tier = n; b.site = null; b.bio = n === 4 ? 85 : n === 3 ? 30 : 0; } }
  for (const side of ['wallN', 'wallS'] as const) { const y = side === 'wallN' ? 40 : 74, n = t.lv[side]; for (let x = 44; x <= 87; x++) { const i = at(x, y); if (isWater(s, i) || D(s).occ[i]) continue; const gap = side === 'wallN' ? x >= 70 && x <= 73 : x >= 80 && x <= 84, tier = n ? n + 1 : gap ? 0 : 1; if (s.wall[i] !== tier) { s.wall[i] = tier; D(s).dirty.add(i); } s.wallHp[i] = tier ? WALL[tier] : 0; if (tier && x === 62) s.gate[i] = 1; } }
  if (t.flags.includes('open')) { const i = at(62, 74); s.wall[i] = 0; s.wallHp[i] = 0; s.gate[i] = 0; D(s).dirty.add(i); }
  // Every dawn the green goes a little further.
  const c = heartOf(s), r = 9 + t.night * 4.5;
  for (let y = 36; y < 90; y++) for (let x = 36; x < 92; x++) { const i = at(x, y), d = Math.hypot(x - c.x - 1, (y - c.y - 1) * 1.15); if (s.ground[i] >= 5) continue; const v = d < r - 5 ? 4 : d < r ? 3 : d < r + 5 ? 2 : d < r + 9 ? 1 : 0; s.life[i] = v; if (d > r + 7 && s.tree[i] > 9) s.tree[i] = 0; }
  D(s).version++; for (const b of s.buildings) b.hp = b.maxHp;
}
/** How much each kind of wall takes. Not the numbers of the city: here a wall lasts part of a night. */
const WALL = [0, 55, 130, 260];
const solid = (s: State, x: number, y: number) => { const i = at(Math.round(x), Math.round(y)); if (x < 40 || y < 28 || x > 90 || y > 88) return true; return !!D(s).occ[i] || (isWater(s, i) && !s.road[i]) || s.ground[i] === SEA; };
/** Goes as far as it can: if something is in the way it slides along it. */
function go(s: State, u: { x: number; y: number }, dx: number, dy: number) {
  const was = [u.x, u.y]; if (!solid(s, u.x + dx, u.y + dy)) { u.x += dx; u.y += dy; return; }
  if (!solid(s, u.x + dx, u.y)) u.x += dx; else if (!solid(s, u.x, u.y + dy)) u.y += dy;
  // Head on against something: round it by the side that opens sooner.
  const n = Math.hypot(dx, dy); if (Math.hypot(u.x - was[0], u.y - was[1]) > n * 0.69) return; [u.x, u.y] = was;
  const flat = Math.abs(dx) > Math.abs(dy), ax = flat ? Math.sign(dx) : 0, ay = flat ? 0 : Math.sign(dy), shut = [false, false]; for (let k = 0.4; k < 4.5; k += 0.4) for (const [i, q] of [1, -1].entries()) { if (shut[i]) continue; const x = u.x - ay * q * k, y = u.y + ax * q * k; if (solid(s, x, y)) shut[i] = true; else if (!solid(s, x + ax * 0.9, y + ay * 0.9)) { const ex = u.x - ay * q * n, ey = u.y + ax * q * n; if (!solid(s, ex, ey)) { u.x = ex; u.y = ey; } return; } }
}
/** How far everything is from the dam, on foot. A wall counts as a long way round, so they look for the gap and, if there is none, for the gate. */
export function chart(s: State, to?: [number, number]): Float32Array {
  // A row of buckets by distance: no need for anything cleverer on a map this small.
  const f = new Float32Array(N * N).fill(1e9), line: number[][] = [], c = heartOf(s), occ = D(s).occ, put = (i: number, k: number) => { f[i] = k; (line[Math.round(k * 2)] ??= []).push(i); };
  if (to) put(at(...to), 0); else for (let y = c.y - 1; y <= c.y + c.h; y++) for (let x = c.x - 1; x <= c.x + c.w; x++) { const i = at(x, y); if (occ[i] !== c.id && !(isWater(s, i) && !s.road[i])) put(i, 0); }
  for (let q = 0; q < line.length; q++) for (const i of line[q] ?? []) if (Math.round(f[i] * 2) === q) for (const d of [1, -1, N, -N]) {
    const j = i + d, x = X(j), y = Y(j); if (x < 40 || y < 28 || x > 90 || y > 88 || occ[j] || (isWater(s, j) && !s.road[j])) continue;
    const up = Math.abs(s.elev[i] - s.elev[j]), k = f[i] + (s.road[j] ? 1 : 1.7) + (up > 1 && s.road[j] !== 5 && s.road[i] !== 5 ? 5 : 0) + (s.wall[j] && s.wallHp[j] > 0 ? (s.gate[j] ? 16 : 26) : 0);
    if (k < f[j] - 1e-3) put(j, k);
  }
  return f;
}

// ---------------------------------------------------------------- Beginning, and going from day to night
const unit = (g: { id: number }, kind: Unit['kind'], x: number, y: number, hp: number): Unit => ({ id: g.id++, kind, x, y, hp, max: hp, face: 1, run: false, cool: 0, swing: 0, hurt: 0, down: 0, px: x, py: y, shy: 0 });
const lvl = (g: Game, k: Spot) => g.tale.lv[k], has = (t: Tale, f: Flag) => t.flags.includes(f);
export const youMax = (t: Tale) => 100 + [0, 40, 60][t.lv.clinic], damMax = (t: Tale) => Math.round(260 * [1, 1.5, 2][t.lv.heart]);
export function open(tale: Tale): Game {
  const s = land(tale), g = { id: 1 }, you = unit(g, 'you', tale.night ? 62 : 62.4, tale.night ? 58 : 66, youMax(tale));
  const q: Game = { tale, s, phase: 'day', t: 0, id: g.id, you, mates: [], foes: [], shots: [], drops: [], sparks: [], noise: [], queue: [], total: 0, dam: damMax(tale), damMax: damMax(tale), hold: null, strike: 0, paid: null, field: chart(s), stale: false, quiet: {}, slow: 0, shake: 0, dash: null };
  muster(q); if (tale.end) q.phase = 'end'; else if (!tale.night) night(q); return q;
}
/** Who goes with you: whoever has been trained, and everybody inside who still believes in this. */
export function muster(g: Game) {
  const want: Unit['kind'][] = [...Array(lvl(g, 'spears') * 2).fill('spear'), ...Array(lvl(g, 'bows') * 2).fill('bow'), ...(g.tale.night ? SIDES.filter((k) => !g.tale.gone.includes(k)) : [])];
  if (has(g.tale, 'open')) want.push('chief', 'guest', 'guest', 'guest');
  const left = g.mates.slice(); g.mates = [];
  for (const k of want) { const i = left.findIndex((u) => u.kind === k); if (i >= 0) g.mates.push(left.splice(i, 1)[0]); else { const p = post(k); g.mates.push(unit(g, k, p[0], p[1], HP[k] ?? 60)); } }
}
const HP: Partial<Record<Unit['kind'], number>> = { spear: 70, bow: 45, wall: 190, green: 100, motor: 110, chief: 260, guest: 70 };
const post = (k: Unit['kind']): [number, number] => (k === 'spear' ? [70, 59] : k === 'bow' ? [66, 62] : k === 'wall' ? [66, 57] : k === 'green' ? [57, 59] : k === 'motor' ? [71, 59] : [62, 71]);
/** What comes tonight. */
export function tonight(t: Tale): Group[] { const l = t.night === 7 ? LAST[has(t, 'open') ? 'open' : 'fight'].list : NIGHTS[t.night]?.list ?? []; return t.night === 5 && has(t, 'paid') ? l.map(([a, b, c, n]) => [a, b, c, Math.max(1, Math.round(n / 2))]) : l; }
export const saying = (t: Tale) => (t.night === 7 ? LAST[has(t, 'open') ? 'open' : 'fight'].says : NIGHTS[t.night].says);
/** By which sides, and how many of each. */
export function omens(t: Tale): { lane: Lane; list: [Beast, number][]; n: number }[] {
  const m = new Map<Lane, Map<Beast, number>>(); for (const [, a, b, n] of tonight(t)) { const q = m.get(a) ?? new Map(); q.set(b, (q.get(b) ?? 0) + n); m.set(a, q); }
  return [...m].map(([lane, q]) => ({ lane, list: [...q].sort((a, b) => b[1] - a[1]), n: [...q.values()].reduce((a, b) => a + b, 0) })).sort((a, b) => b.n - a.n);
}
export function night(g: Game) {
  g.phase = 'night'; g.t = 0; g.queue = tonight(g.tale).map((q) => [...q] as Group); g.total = g.queue.reduce((n, q) => n + q[3], 0); g.dam = g.damMax = damMax(g.tale); g.paid = null; g.hold = null; g.field = chart(g.s); g.noise.push('horn');
  muster(g); for (const u of [g.you, ...g.mates]) { u.max = u.kind === 'you' ? youMax(g.tale) : u.max; u.hp = u.max; u.down = 0; }
}
export const income = (t: Tale) => INCOME + [0, 3, 6, 10][t.lv.homes] + [0, 4, 9][t.lv.garden];
function dawn(g: Game) {
  const t = g.tale; for (const d of g.drops) t.coin += d.n; g.drops = []; g.shots = []; g.noise.push('dawn'); t.dam = g.dam / g.damMax;
  if (t.night === 7) { g.phase = 'end'; t.end = ending(t).id; return; }
  t.night++; t.asked = false; t.falls = 0; t.coin = Math.round(t.coin + (t.night === 1 ? 5 : income(t)));
  g.phase = 'day'; g.t = 0; g.hold = null; g.you.hp = g.you.max; g.you.down = 0; dress(g.s, t); muster(g); if (t.night > 1) { g.you.x = 62; g.you.y = 58; } else { g.you.x = 62; g.you.y = 63; } for (const u of g.mates) { u.down = 0; u.hp = u.max; } g.field = chart(g.s);
}
export const ending = (t: Tale) => ENDINGS.find((e) => e.if({ open: has(t, 'open'), gone: t.gone.length, dam: t.dam ?? 1 }))!;
export const after = (t: Tale) => SIDES.map((k) => ({ side: k, text: AFTER[k][t.gone.includes(k) ? 'without' : 'with'] }));

// ---------------------------------------------------------------- Deciding
/** Returns who has had enough and leaves, if anybody does. */
export function decide(g: Game, c: Choice): Side | null {
  const t = g.tale; t.asked = true; if (!t.gone.includes(c.by)) t.trust[c.by]++; if (!t.gone.includes(c.not)) t.trust[c.not]--;
  for (const d of c.does) {
    if (d[0] === 'coin') { t.coin += d[1]; g.noise.push('coin'); } else if (d[0] === 'flag') { if (!has(t, d[1])) t.flags.push(d[1]); }
    else if (d[0] === 'level') { if (t.lv[d[1]] < SPOTS[d[1]].cost.length) raise(g, d[1]); else t.coin += 8; }
    else if (d[0] === 'fell') { for (let y = 41; y < 51; y++) for (let x = 45; x < 62; x++) { const i = at(x, y); if (g.s.tree[i]) { g.s.tree[i] = 0; if (g.sparks.length < 90) g.sparks.push({ kind: 'puff', x, y, t: 0, len: 0.6 }); } } D(g.s).version++; }
    else for (let k = 0; k < 26; k++) g.sparks.push({ kind: 'leaf', x: g.you.x + (next(g.tale) - 0.5) * 8, y: g.you.y + (next(g.tale) - 0.5) * 8, t: -next(g.tale), len: 1.6 });
  }
  dress(g.s, t); g.field = chart(g.s);
  const out = !t.gone.includes(c.not) && t.trust[c.not] <= BREAK && t.night < 7 ? c.not : null; if (out) t.gone.push(out);
  muster(g); return out;
}
function raise(g: Game, k: Spot) {
  g.tale.lv[k]++; dress(g.s, g.tale); muster(g); g.noise.push('built'); const p = SPOTS[k].at; g.sparks.push({ kind: 'ring', x: p[0], y: p[1], t: 0, len: 0.7 }, { kind: 'word', x: p[0], y: p[1], t: 0, len: 2, text: SPOTS[k].does[g.tale.lv[k] - 1], tone: 'good' });
  if (k === 'clinic') g.you.max = youMax(g.tale); g.field = chart(g.s);
}
/** What can be paid for today: open, not finished. */
export const spots = (t: Tale) => (Object.keys(SPOTS) as Spot[]).filter((k) => SPOTS[k].from <= t.night && t.lv[k] < SPOTS[k].cost.length);
export const price = (t: Tale, k: Spot) => SPOTS[k].cost[t.lv[k]];
/** Standing on a spot pays for it coin by coin; walking away gives it all back. */
function pay(g: Game, dt: number, still: boolean) {
  const t = g.tale, k = spots(t).find((q) => Math.hypot(SPOTS[q].at[0] - g.you.x, SPOTS[q].at[1] - g.you.y) < 1.5);
  if (!k || g.paid?.spot !== k) { if (g.paid) { t.coin += g.paid.n; g.paid = null; } if (!k) return; g.paid = { spot: k, n: 0, wait: 0.35 }; }
  const p = g.paid!; if (!still || t.coin + p.n < price(t, k)) { if (p.n) { t.coin += p.n; p.n = 0; } p.wait = 0.35; return; }
  if ((p.wait -= dt) > 0) return; p.wait = Math.max(0.05, 0.9 / price(t, k)); p.n++; t.coin--; g.noise.push('pay'); g.sparks.push({ kind: 'coin', x: g.you.x, y: g.you.y, u: SPOTS[k].at[0], v: SPOTS[k].at[1], t: 0, len: 0.3 });
  if (p.n >= price(t, k)) { g.paid = null; raise(g, k); }
}

// ---------------------------------------------------------------- Fighting
const far = (a: { x: number; y: number }, b: { x: number; y: number }) => Math.hypot(a.x - b.x, a.y - b.y);
const power = (g: Game) => [1, 1.35, 1.35][lvl(g, 'forge')];
export const RECHARGE = (g: Game) => (lvl(g, 'forge') > 1 ? 3 : 4.5);
function wound(g: Game, f: Foe, n: number, from: { x: number; y: number }, push = 0) {
  if (f.hp <= 0) return; if (f.kind === 'ram' && f.dizzy <= 0) n *= 0.4; f.hp -= n; f.hurt = 0.16;
  const d = far(f, from) || 1, w = f.kind === 'ram' || f.kind === 'chief' ? 0.15 : 1; f.kx += ((f.x - from.x) / d) * push * w; f.ky += ((f.y - from.y) / d) * push * w;
  if (n >= 10) g.sparks.push({ kind: 'word', x: f.x, y: f.y, t: 0, len: 0.55, text: `${Math.round(n)}`, tone: f.dizzy > 0 && f.kind === 'ram' ? 'good' : 'info' });
  if (f.hp > 0) return; g.sparks.push({ kind: 'puff', x: f.x, y: f.y, t: 0, len: 0.5 });
  const c = BEASTS[f.kind].coin * LOOT; let k = Math.floor(c) + (next(g.tale) < c % 1 ? 1 : 0); while (k-- > 0) g.drops.push({ x: f.x + (next(g.tale) - 0.5) * 0.9, y: f.y + (next(g.tale) - 0.5) * 0.9, n: 1, t: 0 });
}
function harm(g: Game, u: Unit, n: number) {
  if (u.down > 0 || (u === g.you && g.dash)) return; u.hp -= n; u.hurt = 0.2; u.shy = 3; if (u === g.you) { g.noise.push('hurt'); g.shake = Math.max(g.shake, 0.18); }
  if (u.hp <= 0) { u.hp = 0; u.down = u.kind === 'you' ? (lvl(g, 'clinic') > 1 ? 3 : 6) : 14; g.sparks.push({ kind: 'puff', x: u.x, y: u.y, t: 0, len: 0.6 }); if (u === g.you) g.noise.push('down'); }
}
function bruise(g: Game, n: number) { g.dam -= n; g.shake = Math.max(g.shake, 0.1); if (g.t > (g.quiet.dam ?? 0)) { g.quiet.dam = g.t + 1.2; g.noise.push('crack'); } if (g.dam <= 0) { g.dam = 0; g.phase = 'lost'; g.noise.push('lost'); g.tale.falls++; } }
function spawn(g: Game, kind: Beast, x: number, y: number) { const b = BEASTS[kind], hp = b.hp * (kind === 'chief' ? 1 : TOUGH(g.tale.night, g.tale.falls)); g.foes.push({ id: g.id++, kind, x, y, hp, max: hp, face: 1, cool: 0.4, hurt: 0, dizzy: 0, kx: 0, ky: 0, wind: 0, slow: 0 }); if (!g.tale.met.includes(kind)) g.tale.met.push(kind); }
const nearest = <T extends { x: number; y: number }>(l: T[], p: { x: number; y: number }, r: number): T | null => { let b: T | null = null, d = r; for (const q of l) { const k = far(q, p); if (k < d) { d = k; b = q; } } return b; };
function blow(g: Game, u: Unit, r: number, n: number, push: number) { let k = 0; for (const f of g.foes) if (far(f, u) < r) { wound(g, f, n, u, push); k++; } return k; }

/** One thirtieth of a second. `pad` is where the finger points, from 0 to 1. */
export function step(g: Game, pad: Pad) {
  const dt = 1 / FEET, { s, you } = g; if (g.phase === 'lost' || g.phase === 'end') { sparks(g, dt); return; }
  g.t += dt; g.shake = Math.max(0, g.shake - dt); g.strike = Math.max(0, g.strike - dt);
  // ---- You
  const m = Math.min(1, Math.hypot(pad.x, pad.y)); you.run = m > 0.12 && you.down <= 0; tick(you, dt);
  if (you.down > 0) { if ((you.down -= dt) <= 0) { you.hp = you.max; you.x = 62; you.y = 57; you.shy = 0; you.down = 0; g.sparks.push({ kind: 'ring', x: 62, y: 57, t: 0, len: 0.6 }); } }
  else {
    if (g.dash) { go(s, you, g.dash.x * dt, g.dash.y * dt); if ((g.dash.t -= dt) <= 0) { g.dash = null; const k = blow(g, you, 2.7, 42 * power(g), 5); for (const f of g.foes) if (far(f, you) < 2.7) f.slow = Math.max(f.slow, 0.9); g.sparks.push({ kind: 'ring', x: you.x, y: you.y, t: 0, len: 0.45 }); g.shake = k ? 0.22 : 0.1; g.noise.push('strike'); } }
    else if (you.run) { const v = (g.phase === 'day' ? 7.4 : 6.1) * m; const n = Math.hypot(pad.x, pad.y); go(s, you, (pad.x / n) * v * dt, (pad.y / n) * v * dt); const sx = pad.x - pad.y; if (Math.abs(sx) > 0.1) you.face = sx > 0 ? 1 : -1; }
    if (pad.strike && !g.strike && !g.dash && g.phase === 'night') { const f = nearest(g.foes, you, 5), a = you.run ? Math.atan2(pad.y, pad.x) : f ? Math.atan2(f.y - you.y, f.x - you.x) : 0, v = you.run || (f && far(f, you) > 1.4) ? 15 : 0; g.dash = { t: 0.17, x: Math.cos(a) * v, y: Math.sin(a) * v }; g.strike = RECHARGE(g); you.swing = 0.3; }
    const f = g.dash ? null : nearest(g.foes, you, 1.95);
    if (f && you.cool <= 0) { you.cool = 0.42; you.swing = 0.24; you.face = f.x - f.y > you.x - you.y ? 1 : -1; const a = Math.atan2(f.y - you.y, f.x - you.x); g.sparks.push({ kind: 'slash', x: you.x, y: you.y, a, t: 0, len: 0.18 }); g.noise.push('swing'); for (const q of g.foes) { const d = far(q, you), b = Math.abs(((Math.atan2(q.y - you.y, q.x - you.x) - a + 9.4248) % 6.2832) - 3.1416); if (d < 2.1 && b < 1.25) wound(g, q, 13 * power(g), you, 1.6); } }
    if (you.shy <= 0 && you.hp < you.max) you.hp = Math.min(you.max, you.hp + 9 * dt);
  }
  for (const d of g.drops) { d.t += dt; const k = far(d, you); if (k < 2.6 && d.t > 0.35 && you.down <= 0) { d.x += ((you.x - d.x) / k) * 11 * dt; d.y += ((you.y - d.y) / k) * 11 * dt; if (k < 0.5) { d.got = true; g.tale.coin += d.n; g.noise.push('coin'); } } }
  if (g.drops.some((d) => d.got)) g.drops = g.drops.filter((d) => !d.got);
  for (const [i, u] of g.mates.entries()) mate(g, u, i, dt);
  if (g.phase === 'day') pay(g, dt, !you.run); else battle(g, dt);
  sparks(g, dt);
}
function tick(u: Unit, dt: number) { u.cool = Math.max(0, u.cool - dt); u.swing = Math.max(0, u.swing - dt); u.hurt = Math.max(0, u.hurt - dt); u.shy = Math.max(0, u.shy - dt); }
function sparks(g: Game, dt: number) { for (const q of g.sparks) q.t += dt; if (g.sparks.length) g.sparks = g.sparks.filter((q) => q.t < q.len); }

function mate(g: Game, u: Unit, i: number, dt: number) {
  tick(u, dt); const { s, you } = g, ranged = u.kind === 'bow' || u.kind === 'green' || u.kind === 'motor', named = u.kind === 'wall' || ranged && u.kind !== 'bow';
  if (u.down > 0) { if ((u.down -= dt) <= 0) { u.down = 0; u.hp = u.max; [u.x, u.y] = post(u.kind); } return; }
  // By day each one stays in their own place, where they can be spoken to, and the rest stand by the barracks.
  const rally = g.phase === 'day' ? (named ? { x: post(u.kind)[0], y: post(u.kind)[1] } : { x: post(u.kind)[0] + (i % 3) * 1.1 - 1, y: post(u.kind)[1] + Math.floor(i / 3) * 0.9 }) : g.hold ?? you, a = i * 2.4, r = g.phase === 'day' ? 0 : 1.7 + (i % 3) * 0.75, tx = rally.x + Math.cos(a) * r, ty = rally.y + Math.sin(a) * r;
  const f = g.phase === 'night' ? nearest(g.foes, rally, g.hold ? 7.5 : 6) && nearest(g.foes, u, 7) : null, reach = u.kind === 'bow' ? 6.5 : u.kind === 'green' ? 6.5 : u.kind === 'motor' ? 5 : 1.5;
  let gx = tx, gy = ty, stop = 0.35; if (f) { gx = f.x; gy = f.y; stop = reach * 0.9; }
  const d = Math.hypot(gx - u.x, gy - u.y); u.run = d > stop; if (u.run) { const v = Math.min(u.kind === 'wall' ? 5.6 : 6, d * 4) * dt; const px = u.x, py = u.y; go(s, u, ((gx - u.x) / d) * v, ((gy - u.y) / d) * v); if (Math.abs(gx - gy - u.x + u.y) > 0.2) u.face = gx - gy > u.x - u.y ? 1 : -1; if (!f && far(u, rally) > 9 && Math.hypot(u.x - px, u.y - py) < v * 0.4) { u.x = rally.x; u.y = rally.y; } }
  // Everybody keeps a little room around them.
  if (g.phase === 'night') for (const q of [you, ...g.mates]) if (q !== u && q.down <= 0) { const e = far(q, u); if (e < 1.05 && e > 0.01) go(s, u, ((u.x - q.x) / e) * 2.2 * dt, ((u.y - q.y) / e) * 2.2 * dt); }
  if (f && u.cool <= 0 && far(f, u) < reach) {
    u.swing = 0.22; u.face = f.x - f.y > u.x - u.y ? 1 : -1;
    if (u.kind === 'bow') { u.cool = 1.1; shoot(g, u, f, 'arrow', 9); } else if (u.kind === 'green') { u.cool = 0.9; shoot(g, u, f, 'arrow', 13); }
    else if (u.kind === 'motor') { u.cool = 1.8; arc(g, u, f, 17, 3); } else { u.cool = u.kind === 'chief' ? 0.7 : 0.85; wound(g, f, u.kind === 'chief' ? 24 : u.kind === 'wall' ? 15 : 8, u, u.kind === 'wall' ? 2 : 0.6); }
  }
  if (u.kind === 'green' && g.phase === 'night' && g.t > (g.quiet.heal ?? 0)) { g.quiet.heal = g.t + 2.5; for (const q of [you, ...g.mates]) if (q.down <= 0 && q.hp < q.max && far(q, u) < 4.5) { q.hp = Math.min(q.max, q.hp + 9); g.sparks.push({ kind: 'leaf', x: q.x, y: q.y, t: 0, len: 0.8 }); } }
  if (u.shy <= 0 && u.hp < u.max) u.hp = Math.min(u.max, u.hp + 5 * dt);
}
const shoot = (g: Game, u: { x: number; y: number }, f: { id: number }, kind: Shot['kind'], hit: number, z = 1, mine = true) => { g.shots.push({ x: u.x, y: u.y, z, to: f.id, v: kind === 'spit' ? 7 : 15, hit, kind, mine }); if (g.t > (g.quiet.shot ?? 0)) { g.quiet.shot = g.t + 0.12; g.noise.push('shot'); } };
/** Lightning: it jumps to whoever is close. */
function arc(g: Game, u: { x: number; y: number }, f: Foe, n: number, jumps: number) { let a: { x: number; y: number } = u, b: Foe | null = f; const done = new Set<number>(); while (b && jumps-- >= 0) { done.add(b.id); g.sparks.push({ kind: 'arc', x: a.x, y: a.y, u: b.x, v: b.y, t: 0, len: 0.2 }); wound(g, b, n, a, 0.4); a = b; b = nearest(g.foes.filter((q) => !done.has(q.id) && q.hp > 0), a, 3.2); } g.noise.push('shot'); }

function battle(g: Game, dt: number) {
  const { s, you } = g, T = g.t; while (g.queue.length && g.queue[0][0] <= T) { const [, lane, kind, n] = g.queue.shift()!, [x, y] = LANES[lane].from; for (let k = 0; k < n; k++) spawn(g, kind, x + (next(g.tale) - 0.5) * 3, y + (next(g.tale) - 0.5) * 3 + (k % 4) * 0.4); }
  // With nobody left there is no point in waiting for the next group.
  if (!g.foes.length && g.queue.length && g.queue[0][0] - T > 2.5) { const d = g.queue[0][0] - T - 2.5; for (const q of g.queue) q[0] -= d; }
  if (g.stale) { g.stale = false; g.field = chart(s); }
  // ---- The towers
  for (const k of TOWERS) { const n = g.tale.lv[k]; if (!n || (g.quiet[k] ?? 0) > T || (g.quiet[`off${k}`] ?? 0) > T) continue; const p = { x: TOWER[k][0], y: TOWER[k][1] }, f = nearest(g.foes, p, 8.5); if (!f) continue; g.quiet[k] = T + (n > 1 ? 0.55 : 1.05); if (k === 'north' && has(g.tale, 'arc')) { g.quiet[k] = T + 1.3; arc(g, p, f, 14 + n * 5, 3); } else shoot(g, p, f, 'bolt', 13, 4); }
  const units = [you, ...g.mates].filter((u) => u.down <= 0), c = heartOf(s), cx = c.x + c.w / 2 - 0.5, cy = c.y + c.h / 2 - 0.5;
  for (const f of g.foes) {
    const b = BEASTS[f.kind], hit = b.hit * TOUGH(g.tale.night, g.tale.falls); f.hurt = Math.max(0, f.hurt - dt); f.cool -= dt; f.slow = Math.max(0, f.slow - dt); f.dizzy = Math.max(0, f.dizzy - dt);
    if (Math.abs(f.kx) + Math.abs(f.ky) > 0.05) { go(s, f, f.kx * dt * 4, f.ky * dt * 4); f.kx *= 0.8; f.ky *= 0.8; }
    if (f.dizzy > 0 || f.slow > 0) { f.wind = 0; continue; }
    const float = f.kind === 'siphon', home = Math.max(Math.abs(f.x - cx) - c.w / 2, Math.abs(f.y - cy) - c.h / 2), eager = f.kind === 'raider' || f.kind === 'chief' ? 4.6 : f.kind === 'ram' || float ? 0 : 2.3;
    const u = eager ? nearest(units, f, Math.max(eager, f.kind === 'weaver' ? b.reach : 0)) : null; let tx = 0, ty = 0, hitting = false;
    // ---- The chief raises the staff, and whoever stays inside the circle gets it
    if (f.kind === 'chief') { if (f.wind > 0) { if ((f.wind -= dt) <= 0) { for (const q of units) if (far(q, f) < 3) harm(g, q, 38); g.sparks.push({ kind: 'ring', x: f.x, y: f.y, t: 0, len: 0.5 }); g.shake = 0.3; g.noise.push('strike'); f.slow = 1.1; } continue; } if (T > (g.quiet.slam ?? 0) && u && far(u, f) < 3) { g.quiet.slam = T + 6.5; f.wind = 1.1; g.sparks.push({ kind: 'word', x: f.x, y: f.y, t: 0, len: 1, text: '¡Apártate!', tone: 'bad' }); continue; } }
    if (u) { tx = u.x - f.x; ty = u.y - f.y; if (far(u, f) < b.reach) { hitting = true; if (f.cool <= 0) { f.cool = b.every; if (f.kind === 'weaver') shoot(g, f, u, 'spit', hit, 1, false); else harm(g, u, hit); } } }
    else if (home < b.reach) { hitting = true; tx = cx - f.x; ty = cy - f.y; if (f.cool <= 0) { f.cool = b.every; bruise(g, hit); if (g.phase === 'lost') return; if (f.kind === 'ram') f.dizzy = 1.6; } }
    else if (float) { tx = cx - f.x; ty = cy - f.y; }
    else {
      const i = at(Math.round(f.x), Math.round(f.y)); let best = i, v = g.field[i]; for (const d of [1, -1, N, -N]) if (g.field[i + d] < v) { v = g.field[i + d]; best = i + d; }
      tx = X(best) - f.x; ty = Y(best) - f.y; if (best === i) { tx = cx - f.x; ty = cy - f.y; }
      if (s.wall[best] && s.wallHp[best] > 0) { hitting = Math.hypot(tx, ty) < 1.3; if (hitting && f.cool <= 0) { f.cool = b.every; s.wallHp[best] -= hit * (f.kind === 'ram' ? 1.6 : 0.8); g.sparks.push({ kind: 'puff', x: X(best), y: Y(best), t: 0, len: 0.3 }); if (g.t > (g.quiet.wall ?? 0)) { g.quiet.wall = g.t + 0.5; g.noise.push('hit'); } if (f.kind === 'ram') f.dizzy = 1.6; if (s.wallHp[best] <= 0) { s.wall[best] = 0; s.gate[best] = 0; s.wallHp[best] = 0; D(s).version++; D(s).dirty.add(best); g.stale = true; g.noise.push('crack'); g.shake = 0.2; g.sparks.push({ kind: 'word', x: X(best), y: Y(best), t: 0, len: 1.6, text: '¡Han abierto brecha!', tone: 'bad' }); } } }
    }
    if (f.kind === 'weaver') { const k = TOWERS.find((q) => g.tale.lv[q] && (g.quiet[`off${q}`] ?? 0) < T && Math.hypot(TOWER[q][0] - f.x, TOWER[q][1] - f.y) < 5.5); if (k) { g.quiet[`off${k}`] = T + 9; g.sparks.push({ kind: 'word', x: TOWER[k][0], y: TOWER[k][1], t: 0, len: 1.6, text: 'Torre tapada', tone: 'bad' }); } }
    const d = Math.hypot(tx, ty) || 1; if (Math.abs(tx - ty) > 0.1) f.face = tx > ty ? 1 : -1;
    if (!hitting) { const v = (b.v * dt) / d; if (float) { f.x += tx * v; f.y += ty * v; } else { f.x += tx * v; f.y += ty * v; } }
    for (const q of g.foes) if (q !== f) { const ex = f.x - q.x, ey = f.y - q.y, e = Math.hypot(ex, ey); if (e < 0.7 && e > 0.01 && !solid(s, f.x + (ex / e) * 0.5, f.y + (ey / e) * 0.5)) { f.x += (ex / e) * 0.9 * dt; f.y += (ey / e) * 0.9 * dt; } }
  }
  // ---- What flies
  for (const q of g.shots) { const f = q.mine ? g.foes.find((z) => z.id === q.to) : units.find((z) => z.id === q.to); if (!f || f.hp <= 0) { q.to = 0; continue; } const d = far(f, q), v = q.v * dt; q.z += (0.8 - q.z) * Math.min(1, v / Math.max(d, 0.1)); if (d <= v + 0.2) { q.to = 0; if (q.mine) wound(g, f as Foe, q.hit, q, 0.5); else harm(g, f as Unit, q.hit); } else { q.x += ((f.x - q.x) / d) * v; q.y += ((f.y - q.y) / d) * v; } }
  g.shots = g.shots.filter((q) => q.to); g.foes = g.foes.filter((f) => f.hp > 0);
  if (!g.foes.length && !g.queue.length) { if ((g.slow += dt) > 1.6) { g.slow = 0; dawn(g); } }
}
/** How many are still to be beaten tonight. */
export const left = (g: Game) => g.queue.reduce((n, q) => n + q[3], 0) + g.foes.length;
/** The same night again, from its day: what was paid and decided stays. */
export function again(g: Game) { const t = g.tale; g.phase = 'day'; g.t = 0; g.foes = []; g.shots = []; g.drops = []; g.queue = []; g.you.x = 62; g.you.y = 58; g.you.down = 0; g.you.hp = g.you.max; t.coin += 6; for (const u of g.mates) { u.down = 0; u.hp = u.max; } dress(g.s, t); g.field = chart(g.s); g.dam = g.damMax; if (!t.night) night(g); }
export const near = (g: Game, k: Side | 'chief') => { const u = g.mates.find((q) => q.kind === k); return u ? far(u, g.you) : 99; };
export const today = (t: Tale) => DAYS[t.night];
