/**
 * Where those outside live. Whoever is caught watching leaves a trail to it. It is a real place, a walk away: people go, are missed at home while
 * they are out, and come back with something or without it. Doing the same thing twice is always dearer.
 */
import { dist } from './breach.ts';
import { lately, mark } from './chronicle.ts';
import { DAY, type Bag, type Res } from './data.ts';
import { TEMPER, feel, rethink } from './chief.ts';
import { meeting } from './ally.ts';
import { spied } from './cunning.ts';
import { cost, route } from './path.ts';
import { next } from './rng.ts';
import { lean } from './rules.ts';
import { heap } from './agents.ts';
import { D, X, Y, add, afford, at, float, inside, pay, say, type Citizen, type State } from './state.ts';
import { grit, skill } from './tales.ts';
import { willing } from './ties.ts';
import { shots, threat } from './threat.ts';

export type Way3 = 'raid' | 'steal' | 'deal';
export const WAYS: Way3[] = ['raid', 'steal', 'deal'];
/** How long it stays, how many go for each thing, what they take for the road, how long it takes once there, how long they wait for each other, and what is left of the next attack after each. */
export const CAMP = { days: 4, party: { raid: 5, steal: 2, deal: 1 }, lasts: { raid: 160, steal: 90, deal: 90 }, wait: 220, over: DAY * 1.2, thin: { raid: 0.5, steal: 0.65 }, calm: DAY * 3, odds: { base: 0.6, each: 0.08, less: 0.2, low: 0.2, high: 0.95 }, hurt: 28, toll: 20 };

const times = (s: State, k: Way3) => s.wild.gone?.[k] ?? 0;
/** How many keep it. More as they grow, more after an assault, and very few while the rest are at your wall. */
export function keepers(s: State): number {
  // What was counted before leaving is what they find.
  if (s.camp?.go) return s.camp.go.n;
  const n = Math.min(9, 2 + Math.round(s.waveSize / 9) + times(s, 'raid')); return s.foes.some((f) => f.profile !== 'tide') ? Math.ceil(n / 3) : n;
}
/** Whether a tree there would stand on it or hide it from sight. */
export const clears = (i: number, j: number) => { const u = X(j) - X(i), v = Y(j) - Y(i); return u > -3 && v > -3 && u + v < 7 && Math.abs(u - v) < 5; };
/** The same for one person standing at `i`. */
export const inFront = (i: number, j: number) => { const u = X(j) - X(i), v = Y(j) - Y(i); return u >= 0 && v >= 0 && u + v < 5 && Math.abs(u - v) < 3; };
const shade = (s: State, i: number) => { let n = 0; for (let v = -2; v < 7; v++) for (let u = -2; u < 7; u++) if (inside(X(i) + u, Y(i) + v) && s.tree[at(X(i) + u, Y(i) + v)] && clears(i, at(X(i) + u, Y(i) + v))) n++; return n * 1.5; };
/** Flat, dry and empty ground by where they come in, that somebody on foot can get to. */
function ground(s: State, side: number): number {
  const o = threat().spawnVectors(s, 'scav')[side], b = s.buildings.find((q) => q.kind === 'command'); if (!o || !b) return -1; const l: [number, number][] = [];
  for (let y = o.y - 14; y <= o.y + 14; y++) for (let x = o.x - 16; x <= o.x + 16; x++) {
    const d = Math.hypot(x - o.x, y - o.y); if (d < 6 || !inside(x - 2, y - 2) || !inside(x + 2, y + 2)) continue; let ok = true;
    for (let v = -1; ok && v < 2; v++) for (let u = -1; ok && u < 2; u++) { const i = at(x + u, y + v); ok = cost(s, i, 'person') < Infinity && s.elev[i] === s.elev[at(x, y)] && !s.wall[i] && !s.road[i]; }
    if (ok) l.push([at(x, y), d + shade(s, at(x, y))]);
  }
  l.sort((p, q) => p[1] - q[1]); return l.slice(0, 14).find(([i]) => route(s, b.x - 1, b.y + b.h, X(i), Y(i) + 2, 1, 1))?.[0] ?? -1;
}
/** Somebody has followed the trail. */
export function found(s: State, side: number, ev: number) {
  if (s.camp) return; const i = ground(s, side); if (i < 0) return;
  s.camp = { i, side, until: s.tick + DAY * CAMP.days }; mark(s, 'camp', 'Encuentran su campamento', 'good', ev, X(i), Y(i)); say(s, 'Sus huellas llevan a un campamento', 'good', X(i), Y(i));
}

// ---------------------------------------------------------------- What can be done

const fit = (s: State, c: Citizen) => willing(s, c) && !c.aboard && c.sick <= 0 && c.health > 60 && c.fatigue < 70 && !spied(s)?.eye?.by.includes(c.id) && !s.chief?.ally?.by?.includes(c.id);
/** Those who hit hardest, those who know most, or somebody who is not needed on the wall. */
export function party(s: State, k: Way3): Citizen[] {
  const l = s.citizens.filter((c) => fit(s, c)); return l.sort((a, b) => (k === 'deal' ? +(a.job === 'guard') - +(b.job === 'guard') || +!!a.work - +!!b.work : k === 'raid' ? grit(b) - grit(a) || +(b.job === 'guard') - +(a.job === 'guard') : skill(b) - skill(a)) || a.fatigue - b.fatigue || a.id - b.id).slice(0, CAMP.party[k]);
}
/** What they take: food and water for the way, and what they pay with. */
export function toll(s: State, k: Way3): Bag { const n = CAMP.party[k]; return { water: n, meals: n + (k === 'deal' ? Math.round((CAMP.toll + s.waveSize * 2) * (1 + times(s, 'deal') / 2)) : 0) }; }
/** How strong they are for each one that keeps it. From 1 on, they win. */
export const force = (s: State, l: Citizen[]) => l.reduce((n, c) => n + grit(c), 0) / keepers(s);
/** What each one loses in it. */
export const wounds = (f: number) => Math.round(Math.max(10, Math.min(60, CAMP.hurt / f)));
/** How likely they are to get out unseen. */
export function luckOf(s: State, l: Citizen[]) { const o = CAMP.odds; return Math.max(o.low, Math.min(o.high, o.base + l.reduce((n, c) => n + skill(c), 0) * o.each - times(s, 'steal') * o.less)); }
export function cannotGo(s: State, k: Way3): string {
  const c = s.camp; if (!c) return 'Ya no están ahí'; if (s.chief?.ally) return 'Ahora vais juntos'; if (c.go) return 'Ya hay gente en camino'; if (s.shut) return 'Con las puertas cerradas no se puede salir';
  if (c.until - s.tick < DAY * 0.4) return 'Están recogiendo: no daría tiempo'; if (k === 'deal' && s.wild.truce) return 'Ya tenéis un trato';
  return party(s, k).length < CAMP.party[k] ? `No hay ${CAMP.party[k] === 1 ? 'nadie' : `${CAMP.party[k]} personas`} en condiciones` : afford(s, toll(s, k));
}
export function set(s: State, k: Way3): string {
  const no = cannotGo(s, k); if (no) return no; const l = party(s, k), n = keepers(s); pay(s, toll(s, k)); s.camp!.go = { how: k, by: l.map((c) => c.id), t: s.tick, n };
  // They eat and drink before they leave, and drop what they were at.
  for (const c of l) { c.thirst = Math.min(c.thirst, 10); c.hunger = Math.min(c.hunger, 10); if (c.carry) { heap(s, Math.round(c.x), Math.round(c.y), { [c.carry.res]: c.carry.n }); c.carry = null; } c.act = 'camp'; c.path = []; c.task = null; c.wait = 0; }
  return '';
}
const spots: [number, number][] = [[0, 2], [-1, 2], [1, 2], [-2, 1], [2, 1]];
/** Where each one goes, while there is something to go for. */
export function bound(s: State, c: Citizen): number {
  const m = meeting(s, c); if (m >= 0) return m; const q = s.camp, k = q?.go ? q.go.by.indexOf(c.id) : -1; if (k < 0 || c.thirst > 88) return -1; const [u, v] = spots[k], i = at(X(q!.i) + u, Y(q!.i) + v);
  return cost(s, i, 'person') < Infinity ? i : at(X(q!.i), Y(q!.i) + 1);
}

// ---------------------------------------------------------------- What comes of it

const names = (l: Citizen[]) => (l.length > 1 ? `${l.slice(0, -1).map((c) => c.name).join(', ')} y ${l.at(-1)!.name}` : l[0]?.name ?? '');
/** The attack that is on its way, or the next one, is smaller. */
function thin(s: State, k: number) { if (s.omen) { const n = Math.max(1, Math.round(s.omen.list.length * k)), l = s.omen.list; s.omen.list = Array.from({ length: n }, (_, j) => l[Math.floor((j * l.length) / n)]); } else s.wild.thin = Math.min(s.wild.thin ?? 1, k); }
export function stock(s: State, bag: Bag) { const b = s.buildings.find((q) => q.kind === 'command'); if (!b) return; for (const r of Object.keys(bag) as Res[]) { add(b.stock, r, bag[r]!); add(s.made, r, bag[r]!); add(s.flowIn, r, bag[r]!); } }
/** What there is to take: more from those who have been taking more. */
export const spoils = (s: State, k: Way3): Bag => { const n = Math.min(30, s.waveSize); return k === 'raid' ? { scrap: Math.round(12 + n), meals: Math.round(8 + n / 2), ammo: Math.round(4 + n / 2), parts: 4 } : { ammo: Math.round(8 + n / 2), parts: 4, meals: Math.round(6 + n / 3) }; };
function end(s: State, l: Citizen[]) { const k = s.camp!.go!.how; (s.wild.gone ??= {})[k] = times(s, k) + 1; s.camp = null; for (const c of l) { c.act = 'idle'; c.path = []; c.wait = 0; } }
function settle(s: State, l: Citizen[]) {
  const q = s.camp!, k = q.go!.how, x = X(q.i), y = Y(q.i), ev = lately(s, ['camp'], CAMP.days + 1), who = names(l), hurt = (n: number) => { for (const c of l) { c.health -= n; float(s, c.x, c.y, `−${n}`, 'bad'); } };
  if (k === 'raid') {
    const f = force(s, l); hurt(wounds(f)); feel(s, f >= 1 ? TEMPER.burnt : TEMPER.robbed);
    if (f >= 1) { stock(s, spoils(s, k)); thin(s, CAMP.thin.raid); mark(s, 'raid', `Queman su campamento: ${who}`, 'good', ev, x, y); say(s, 'Campamento arrasado. El próximo ataque será la mitad', 'good', x, y); lean(s, 'silt', 3); }
    else { mark(s, 'raid', `Los echan del campamento: ${who}`, 'bad', ev, x, y); say(s, 'Eran demasiados. Vuelven con heridas y sin nada', 'bad', x, y); lean(s, 'silt', -4); }
  } else if (k === 'steal') {
    feel(s, TEMPER.robbed);
    if (next(s) < luckOf(s, l)) { stock(s, spoils(s, k)); thin(s, CAMP.thin.steal); mark(s, 'steal', `Les roban sin que se enteren: ${who}`, 'good', ev, x, y); say(s, `${who} vuelven cargados. Nadie los ha visto`, 'good', x, y); }
    else { hurt(CAMP.hurt); mark(s, 'steal', `Los pillan robando: ${who}`, 'bad', ev, x, y); say(s, `Han visto a ${who}. Vuelven con heridas y sin nada`, 'bad', x, y); }
  } else {
    // Whoever was on the way turns round; if nobody was, the next ones do not come.
    if (s.omen) { s.omen = null; s.nextWave += CAMP.calm; } else s.wild.truce = 1; rethink(s); feel(s, TEMPER.dealt);
    mark(s, 'deal', `Trato con los de fuera: ${who}`, 'good', ev, x, y); say(s, `${who} cierra un trato. El próximo ataque no vendrá`, 'good', x, y); lean(s, 'silt', -6);
  }
  end(s, l);
}
/** Every ten ticks. */
export function camping(s: State) {
  const q = s.camp; if (!q) return; const g = q.go;
  if (!g) { if (s.tick > q.until || D(s).occ[q.i]) { s.camp = null; say(s, 'Han levantado el campamento. Ya no están ahí', 'info', X(q.i), Y(q.i)); } return; }
  const all = s.citizens.filter((c) => g.by.includes(c.id)), l = all.filter((c) => c.act === 'camp' && dist(q.i, c.x, c.y) < 4);
  if (!all.length || (!g.at && s.tick - g.t > CAMP.over)) { say(s, 'No han llegado al campamento', 'bad', X(q.i), Y(q.i)); end(s, all); return; }
  // The first to get there waits for the rest, up to a point.
  if (!g.at) { if (l.length) g.near ??= s.tick; if (l.length && (l.length === all.length || s.tick - g.near! > CAMP.wait)) g.at = s.tick; return; }
  if (g.how === 'raid' && s.tick % 20 === 0) for (const c of l) shots.push({ x: c.x, y: c.y, u: X(q.i) + (c.id % 3) - 1, v: Y(q.i), t: s.tick, low: true });
  if (s.tick - g.at >= CAMP.lasts[g.how]) { if (l.length) settle(s, l); else end(s, all); }
}
