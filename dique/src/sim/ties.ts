/**
 * What those who stood at the wall do to the city afterwards. Whoever has held it most can teach the others, if they come down from it.
 * Whoever was closest to someone who fell there will not go up again until they are given what they ask for.
 * Neither is on a timer: both come out of what `tales.ts` wrote down.
 */
import { DAY, KIND, WALLS, type Bag } from './data.ts';
import { TOWER, dist } from './breach.ts';
import { lately, mark } from './chronicle.ts';
import { route } from './path.ts';
import { lean } from './rules.ts';
import { build, lay, staff } from './sim.ts';
import { remember } from './society.ts';
import { D, X, Y, afford, at, float, get, inside, isWater, say, type Citizen, type State, type Tale, type Wont } from './state.ts';
import { GRIT, cannotCarve, carve, skill, up } from './tales.ts';
import { hourOf } from './time.ts';
import { EARLY } from './wild.ts';
import { cannotPlace } from './world.ts';

/** Attacks it takes to teach, how many learn at once, how long a lesson lasts and how long until the next, in ticks. */
export const SCHOOL = { from: 3, pupils: 3, lasts: 120, wait: 480, every: DAY * 0.8 };
/** Days until someone goes back on their own, how many can refuse at once and how many attacks side by side make two people close. */
export const GRIEF = { days: 5, most: 3, side: 2 };

/** Whether they can be called to the wall at all. */
export const willing = (s: State, c: Citizen) => !c.wont && c.guest === undefined && s.school?.id !== c.id;
/** Who goes first when somebody has to: those who go up for someone, and then those who know how. */
export const eager = (c: Citizen) => skill(c) + (c.vow ? 10 : 0);

// ---------------------------------------------------------------- Teaching

export function cannotTeach(s: State, c: Citizen): string {
  if (c.wont) return 'Ahora mismo no quiere saber nada del muro'; if ((c.stood ?? 0) < SCHOOL.from) return `Hacen falta ${SCHOOL.from} ataques a la espalda`;
  return s.foes.length ? 'Ahora no: están atacando' : yard(s) < 0 ? 'No hay sitio para un patio' : '';
}
/** Flat, empty ground by the common house, for a target, someone who shows and three who try. */
function yard(s: State): number {
  const b = s.buildings.find((q) => q.kind === 'command') ?? s.buildings[0]; if (!b) return -1; const d = D(s);
  const free = (x: number, y: number, e: number) => { const i = at(x, y); return inside(x, y) && !d.occ[i] && !s.wall[i] && !s.road[i] && !s.tree[i] && !isWater(s, i) && s.elev[i] === e; };
  for (let r = 3; r < 16; r++) for (let x = b.x - r; x <= b.x + r; x++) for (let y = b.y - r; y <= b.y + r; y++) {
    if (Math.max(Math.abs(x - b.x), Math.abs(y - b.y)) !== r || !inside(x, y)) continue; const e = s.elev[at(x, y)]; let ok = true;
    for (let u = x - 1; ok && u <= x + 1; u++) for (let v = y; ok && v <= y + 2; v++) ok = free(u, v, e);
    if (ok && route(s, b.x - 1, b.y + b.h, x, y + 2, 1, 1)) return at(x, y);
  }
  return -1;
}
/** They come down from the wall for good, and teach. Only one at a time: the city follows one voice. */
export function teach(s: State, id: number): string {
  const c = s.citizens.find((q) => q.id === id); if (!c) return 'Ya no está'; const no = cannotTeach(s, c); if (no) return no;
  s.school = { id, name: c.name, i: yard(s), next: s.tick, until: 0, who: [], n: 0 }; c.job = 'work'; delete c.left; c.task = null; staff(s);
  mark(s, 'school', `${c.name} deja el muro para enseñar`, 'good', lately(s, ['held', 'wave'], 6), X(s.school.i), Y(s.school.i)); return '';
}
export function dismiss(s: State) { if (!s.school) return; s.school = null; staff(s); }

/** Where each one stands in the yard: the teacher by the target, the others in a row. */
const place = (s: State, c: Citizen): [number, number] => { const q = s.school!, k = q.who.indexOf(c.id); return c.id === q.id ? [X(q.i) + 1, Y(q.i) + 1] : [X(q.i) - 1 + k, Y(q.i) + 2]; };
/** Called to the yard, if there is a lesson on and they are up to it. */
export function called(s: State, c: Citizen): [number, number] | null {
  const q = s.school; if (!q || q.until <= s.tick || (c.id !== q.id && !q.who.includes(c.id))) return null;
  return c.sick > 0 || c.thirst > 78 || c.hunger > 82 || s.foes.length ? null : place(s, c);
}
const there = (s: State, id: number) => { const c = s.citizens.find((q) => q.id === id); return c && c.act === 'drill' && !c.path.length ? c : undefined; };
/** Those with most to gain: whoever is on guard already, whoever has begun, and then free hands. */
const ready = (c: Citizen) => !c.aboard && c.sick <= 0 && c.fatigue < 60 && c.thirst < 55 && c.hunger < 60 && !['rest', 'heal', 'store', 'build'].includes(c.act) && !c.carry;
const pupils = (s: State) => s.citizens.filter((c) => willing(s, c) && ready(c) && c.job !== 'haul' && skill(c) < GRIT.most)
  .sort((a, b) => +(b.job === 'guard') - +(a.job === 'guard') || (b.drill ?? 0) - (a.drill ?? 0) || +!!a.work - +!!b.work || dist(s.school!.i, a.x, a.y) - dist(s.school!.i, b.x, b.y)).slice(0, SCHOOL.pupils);

function lessons(s: State) {
  const q = s.school!, c = s.citizens.find((z) => z.id === q.id), h = hourOf(s);
  if (!c) { s.school = null; say(s, `Ya no está ${q.name}. Nadie más enseña a defender el muro`, 'bad', X(q.i), Y(q.i)); return; }
  if (D(s).occ[q.i] || s.wall[q.i]) { const i = yard(s); if (i < 0) { dismiss(s); return; } q.i = i; }
  if (q.until) {
    // A lesson only counts if the one who gives it is there, and only for those who came.
    if (there(s, q.id)) { const l = q.who.filter((id) => there(s, id)); if (l.length) q.done = (q.done ?? 0) + 30; if ((q.done ?? 0) >= SCHOOL.lasts) { for (const id of l) { const z = there(s, id)!; z.drill = (z.drill ?? 0) + 1; z.by = c.name; q.n++; remember(s, z, 'learnt'); float(s, z.x, z.y, 'Aprende', 'good'); } q.until = 0; } }
    if (s.foes.length || q.until <= s.tick) { q.until = 0; delete q.done; q.who = []; q.next = s.tick + SCHOOL.every; }
    return;
  }
  if (s.tick < q.next || h < 8 || h > 19 || s.foes.length || s.storm > 0 || (s.omen && s.omen.at - s.tick < EARLY + SCHOOL.wait) || !ready(c)) return;
  const l = pupils(s); if (!l.length) return; q.who = l.map((z) => z.id); q.until = s.tick + SCHOOL.wait; delete q.done;
  // They leave what they were at, unless their hands are full.
  for (const z of [c, ...l]) if (['work', 'idle', 'meet', 'fix'].includes(z.act)) { z.act = 'idle'; z.path = []; z.task = null; z.wait = 0; }
}
/** Who could teach now, best first. */
export const masters = (s: State) => s.citizens.filter((c) => (c.stood ?? 0) >= SCHOOL.from && !c.wont).sort((a, b) => b.stood! - a.stood! || a.id - b.id);

// ---------------------------------------------------------------- Those who will not go up

const tale = (s: State, w: Wont) => s.tales.find((t) => t.id === w.tale);
const guarded = (s: State, i: number) => s.buildings.some((b) => b.kind === 'tower' && b.tier > 0 && dist(i, b.x, b.y) < TOWER.reach);
/** What they ask for comes from how it happened: nothing to cover them, a wall that gave, or nobody who remembers. */
function wish(s: State, t: Tale): Pick<Wont, 'ask' | 'n'> {
  if (!guarded(s, t.i) && spot(s, t.i) >= 0) return { ask: 'tower' }; if (t.breaches && s.wall[t.i] < WALLS.length - 1 && !s.gate[t.i]) return { ask: 'wall', n: Math.max(1, s.wall[t.i]) };
  return { ask: up(s, t) || cannotCarve(s, t) === 'Ahí no hay muro en pie' ? 'time' : 'names' };
}
/** After an attack, the one who was closest to each of the fallen: someone they taught, lived with or stood beside. */
export function grieve(s: State, t: Tale) {
  for (const d of t.who) {
    const kin = d.kin ?? []; delete d.kin; if (!d.dead || s.citizens.filter((c) => c.wont).length >= GRIEF.most) continue;
    const side = (c: Citizen) => s.tales.filter((z) => z.who.some((q) => q.id === d.id && q.post) && z.who.some((q) => q.id === c.id && q.post)).length;
    const c = s.citizens.filter((q) => !q.wont && q.health > 0 && s.school?.id !== q.id && (q.by === d.name || kin.includes(q.id) || (q.stood && side(q) >= GRIEF.side))).sort((a, b) => (b.stood ?? 0) - (a.stood ?? 0) || a.id - b.id)[0]; if (!c) continue;
    c.wont = { tale: t.id, who: d.name, how: c.by === d.name ? 'pupil' : kin.includes(c.id) ? 'home' : 'side', k: side(c), t: s.tick, ...wish(s, t) }; delete c.vow; if (c.job === 'guard') { c.job = 'work'; delete c.left; c.act = 'idle'; c.path = []; }
    mark(s, 'wont', `${c.name} no quiere volver al muro`, 'bad', t.ev, X(t.i), Y(t.i));
  }
}
export function granted(s: State, w: Wont): boolean {
  const t = tale(s, w); if (!t) return true;
  return w.ask === 'names' ? up(s, t) : w.ask === 'wall' ? s.wall[t.i] > w.n! : w.ask === 'tower' ? guarded(s, t.i) : false;
}
/** Ground for a tower by that stretch, on the side of the houses. */
function spot(s: State, i: number): number {
  const b = s.buildings.find((q) => q.kind === 'command'); if (!b) return -1; const l: [number, number][] = [];
  for (let y = Y(i) - 5; y <= Y(i) + 5; y++) for (let x = X(i) - 5; x <= X(i) + 5; x++) { if (!inside(x, y)) continue; const e = dist(i, x, y); if (e > 1.5 && e < 5.5 && !cannotPlace(s, 'tower', x, y)) l.push([at(x, y), Math.hypot(x - b.x, y - b.y)]); }
  l.sort((p, q) => p[1] - q[1]); return l.slice(0, 4).find(([j]) => route(s, b.x - 1, b.y + b.h, X(j), Y(j), 1, 1))?.[0] ?? -1;
}
export const TOLL: Record<Wont['ask'], (s: State, w: Wont) => Bag> = { names: () => ({ concrete: 4 }), wall: (_s, w) => WALLS[w.n! + 1].cost, tower: () => KIND.tower.cost, time: () => ({}) };
/** Whether what they ask is already on its way. */
export const under = (s: State, w: Wont): boolean => { const t = tale(s, w); return !!t && (w.ask === 'wall' ? s.works.some((k) => k.i === t.i && k.what === 'wall') : w.ask === 'tower' && s.buildings.some((b) => b.kind === 'tower' && !b.tier && dist(t.i, b.x, b.y) < TOWER.reach)); };
export function cannotGrant(s: State, w: Wont): string {
  const t = tale(s, w); if (!t || w.ask === 'time') return 'Solo pide tiempo'; if (under(s, w)) return 'Ya está en obra';
  return w.ask === 'names' ? cannotCarve(s, t) : w.ask === 'tower' && spot(s, t.i) < 0 ? 'No cabe ninguna' : afford(s, TOLL[w.ask](s, w));
}
/** One touch does what they ask. They go back up when it is finished, not when it is promised. */
export function grant(s: State, id: number): string {
  const c = s.citizens.find((q) => q.id === id), w = c?.wont; if (!w) return 'Ya no hace falta'; const no = cannotGrant(s, w); if (no) return no; const t = tale(s, w)!;
  if (w.ask === 'names') { const why = carve(s, t.id); if (why) return why; } else if (w.ask === 'wall') { const why = lay(s, 'wall', t.i, w.n! + 1); if (why) return why; }
  else { const i = spot(s, t.i), why = build(s, 'tower', X(i), Y(i)); if (why) return why; const b = get(s, D(s).occ[i]); if (b) b.priority = 2; }
  mend(s, c!); return '';
}
function mend(s: State, c: Citizen) {
  const w = c.wont!; if (!granted(s, w)) return; delete c.wont; c.vow = w.who; delete c.sour;
  remember(s, c, 'kept'); lean(s, 'silt', 1); mark(s, 'vow', `${c.name} vuelve al muro por ${w.who}`, 'good', lately(s, ['wont'], 9)); say(s, `${c.name} vuelve a subir al muro. Lo hace por ${w.who}`, 'good', Math.round(c.x), Math.round(c.y));
}
/** They go up today. Their heart is not in it, and the others see it. */
export function force(s: State, id: number): string {
  const c = s.citizens.find((q) => q.id === id); if (!c?.wont) return 'Ya no hace falta'; const who = c.wont.who;
  delete c.wont; c.sour = true; s.legitimacy = Math.max(0, s.legitimacy - 3); remember(s, c, 'made', mark(s, 'made', `Obligas a ${c.name} a volver al muro`, 'bad', lately(s, ['wont'], 9)));
  say(s, `${c.name} sube al muro sin querer. Aún piensa en ${who}`, 'bad', Math.round(c.x), Math.round(c.y)); staff(s); return '';
}
/** Called every half hour. */
export function ties(s: State) {
  if (s.school) lessons(s);
  for (const c of s.citizens) if (c.wont) { if (granted(s, c.wont) && tale(s, c.wont)) mend(s, c); else if (s.tick - c.wont.t > DAY * GRIEF.days || !tale(s, c.wont)) { delete c.wont; float(s, c.x, c.y, 'Se le va pasando', 'info'); } }
}
export const refusing = (s: State) => s.citizens.filter((c) => c.wont).sort((a, b) => b.wont!.t - a.wont!.t);
