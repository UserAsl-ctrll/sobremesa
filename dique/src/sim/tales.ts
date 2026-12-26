/**
 * What each attack leaves behind: who stood at the wall, whom each one stopped and who did not come back. Nothing is made up:
 * it is written down blow by blow, and the name and the story come out of that. Having stood there counts the next time.
 */
import { DAY, type Bag } from './data.ts';
import { breachAt, dist } from './breach.ts';
import { mark } from './chronicle.ts';
import { lean } from './rules.ts';
import { season, wallMax } from './scars.ts';
import { remember } from './society.ts';
import { D, X, Y, afford, at, float, pay, say, type Citizen, type Deed, type Foe, type State, type Tale } from './state.ts';
import { hourOf } from './time.ts';
import { BEASTS } from './wild.ts';

/** How many are kept, how much each attack behind them adds to a guard's blows and up to how many, what the names on the wall add for whoever defends it, and what is left of someone who was made to go. */
const MOST = 24;
export const GRIT = { each: 0.1, most: 3, names: 0.15, reach: 5, sour: 0.7 };
export const PLATE: Bag = { concrete: 4 };

/** The names that are still up on the stretch they are going for. */
const watched = (s: State): boolean => { const w = breachAt(s); return !!w && s.tales.some((t) => up(s, t) && dist(w.i, X(t.plate!), Y(t.plate!)) <= GRIT.reach); };
export const up = (s: State, t: Tale) => t.plate !== undefined && s.wall[t.plate] > 0;
/** What they know of holding a wall: what they have been through and what they have been taught. */
export const skill = (c: Citizen) => Math.min(GRIT.most, (c.stood ?? 0) + (c.drill ?? 0));
/** How hard they hit, for what they know and why they are there. */
export const grit = (c: Citizen) => (1 + GRIT.each * (skill(c) + +!!c.vow)) * (c.sour ? GRIT.sour : 1);
/** What the names of those who stood here before are worth to whoever stands here now. */
export const pride = (s: State) => (s.tales.length && watched(s) ? 1 + GRIT.names : 1);

// ---------------------------------------------------------------- While it lasts

function deed(s: State, c: Citizen): Deed | undefined {
  if (!s.wave) return undefined; const l = (s.wave.by ??= []); let d = l.find((q) => q.id === c.id);
  if (!d) { d = { id: c.id, name: c.name, nth: (c.stood ?? 0) + 1, stop: 0, ...(c.left && { left: c.left }), ...(c.by && { by: c.by }), ...(c.vow && { vow: c.vow }) }; l.push(d); } return d;
}
/** One of the guard has hit something. */
export function fought(s: State, c: Citizen, f: Foe) {
  const d = deed(s, c); if (!d) return; d.post = true;
  if (f.hp <= 0) { d.stop++; float(s, f.x, f.y, c.name, 'good'); }
}
export function wounded(s: State, c: Citizen, by: string) { const d = deed(s, c); if (d) d.hurt = by; }
export function downed(s: State, c: Citizen) { const d = deed(s, c); if (d) { d.dead = true; d.kin = home(s, c); } }
/** Those who lived with them. */
const home = (s: State, c: Citizen) => (c.home ? s.citizens.filter((q) => q !== c && q.home === c.home).map((q) => q.id) : []);

// ---------------------------------------------------------------- When it is over

const NUM = ['ninguno', 'uno', 'dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', 'nueve', 'diez'];
export const word = (n: number) => NUM[n] ?? String(n);
const hour = (s: State) => { const h = hourOf(s); return h < 6 ? 'La madrugada' : h < 13 ? 'La mañana' : h < 21 ? 'La tarde' : 'La noche'; };
const plural = (id: string | undefined) => { const b = BEASTS.find((q) => q.id === id); return b ? `${id === 'tide' ? 'las' : 'los'} ${b.short}` : 'los de fuera'; };
/** The first thing that sets it apart from the others and has not been used yet. */
function called(s: State, t: Omit<Tale, 'id' | 'name'>, top: string): string {
  const w = hour(s), dead = t.who.filter((d) => d.dead), hero = t.who.find((d) => d.post && d.stop > 2 && d.stop >= t.stop * 0.3), post = t.who.filter((d) => d.post).length + t.more;
  const l = [dead.length === 1 && `El adiós a ${dead[0].name}`, dead.length > 1 && `${w} de los ${word(dead.length)}`, !s.tales.length && 'La primera vez', t.took > 0 && 'El saqueo', t.breaches > 0 && `${w} que entraron`, hero && `${w} de ${hero.name}`,
    !t.breaches && t.left < 0.25 && 'Por un palmo', !t.breaches && t.left > 0.95 && 'Ni un rasguño', post > 0 && post < 4 && `${w} de los pocos`, `${w} de ${top}`].filter((q): q is string => !!q);
  const free = l.find((q) => !s.tales.some((z) => z.name === q)); if (free) return free;
  const base = `${l[0]} ${season(s, s.tick)}`; let n = base, k = 2; while (s.tales.some((z) => z.name === n)) n = `${base} (${k++})`; return n;
}
/** Closes the account. An attack in which nobody stood and nothing happened is not a story. */
export function tell(s: State, w: NonNullable<State['wave']>, ev: number): Tale | null {
  const all = w.by ?? [], alive = (d: Deed) => s.citizens.find((c) => c.id === d.id); for (const d of all) { const c = alive(d); if (c && c.health <= 0) { d.dead = true; d.kin = home(s, c); } }
  const who = all.filter((d) => d.post || d.dead).sort((a, b) => +!!b.dead - +!!a.dead || b.stop - a.stop || b.nth - a.nth), post = who.filter((d) => d.post);
  // Whoever stood there and is still here carries it with them, and misses the ones who are not.
  for (const d of post) { const c = !d.dead && alive(d); if (!c) continue; c.stood = d.nth; delete c.sour; c.stopped = (c.stopped ?? 0) + d.stop; if (post.some((q) => q.dead)) remember(s, c, 'death', ev); }
  if (!who.length && !w.breaches && !w.killed) return null;
  const l = w.way?.l.filter((i) => s.wall[i]) ?? (w.at !== undefined && s.wall[w.at] ? [w.at] : []), i = w.way?.i ?? w.at ?? w.from ?? at(60, 60), came = w.came ?? {}, top = Object.keys(came).sort((a, b) => came[b] - came[a])[0];
  const t: Omit<Tale, 'id' | 'name'> = { t: s.tick, side: w.side ?? 0, i, came, stop: w.killed, towers: w.towers ?? 0, breaches: w.breaches, left: l.length ? Math.min(...l.map((q) => s.wallHp[q] / wallMax(s, q))) : 1, fell: w.fell ?? 0, took: Math.round(w.took ?? 0), who: who.slice(0, 12), more: post.length - who.slice(0, 12).filter((d) => d.post).length, ev, ...(w.trick && { trick: w.trick }), ...(w.fed && { fed: w.fed }) };
  const q: Tale = { id: s.id++, name: called(s, t, plural(top)), ...t }; s.tales.push(q);
  // The oldest that nobody put up on the wall makes room.
  if (s.tales.length > MOST) s.tales.splice(Math.max(0, s.tales.findIndex((z) => z.plate === undefined)), 1);
  return q;
}
export const fallen = (t: Tale) => t.who.filter((d) => d.dead);
export const hero = (t: Tale): Deed | undefined => t.who.filter((d) => d.post && d.stop > 0).sort((a, b) => b.stop - a.stop)[0];
/** In a few words, for a notice. */
export function inShort(t: Tale): string {
  const d = fallen(t), h = hero(t); if (d.length > 3) return `Cayeron ${d.length} personas`; if (d.length) return d.length === 1 ? `Cayó ${d[0].name}` : `Cayeron ${d.slice(0, -1).map((q) => q.name).join(', ')} y ${d.at(-1)!.name}`;
  return h ? `${h.name} paró a ${word(h.stop)}` : t.towers ? 'Lo hicieron las torres' : '';
}
export const veterans = (s: State) => s.citizens.filter((c) => c.stood).sort((a, b) => b.stood! - a.stood! || (b.stopped ?? 0) - (a.stopped ?? 0));

// ---------------------------------------------------------------- What can be done

/** A piece of wall that is up, by the stretch, with no other names on it. */
function place(s: State, t: Tale): number {
  let best = -1, d = 3.5; for (let y = Y(t.i) - 3; y <= Y(t.i) + 3; y++) for (let x = X(t.i) - 3; x <= X(t.i) + 3; x++) { const i = at(x, y), e = dist(t.i, x, y); if (e < d && s.wall[i] && !s.gate[i] && !s.tales.some((z) => z.plate === i)) { best = i; d = e; } } return best;
}
export function cannotCarve(s: State, t: Tale): string {
  if (up(s, t)) return 'Ya están ahí'; if (!t.who.length) return 'No hubo nadie en el muro';
  return place(s, t) < 0 ? 'Ahí no hay muro en pie' : afford(s, PLATE);
}
/** Their names, on the stretch they held. */
export function carve(s: State, id: number): string {
  const t = s.tales.find((q) => q.id === id); if (!t) return 'Ya no está'; const why = cannotCarve(s, t); if (why) return why;
  pay(s, PLATE); t.plate = place(s, t); D(s).dirty.add(t.plate); D(s).version++;
  const ev = mark(s, 'names', `Sus nombres, en el muro: ${t.name}`, 'good', t.ev, X(t.plate), Y(t.plate)), dead = fallen(t).length > 0;
  for (const c of s.citizens) if (t.who.some((d) => d.id === c.id)) remember(s, c, 'named', ev); else if (dead && c.memory.some((m) => m.kind === 'death')) remember(s, c, 'mourned', ev);
  lean(s, 'silt', 1); return '';
}
/** The wall has come down here, and with it whatever names it had. */
export function shattered(s: State, i: number) {
  for (const t of s.tales) if (t.plate === i) { delete t.plate; say(s, `Cae la placa de «${t.name}»`, 'bad', X(i), Y(i)); }
}
/** The one that waits for an answer: someone fell in it not long ago, and nobody has looked. */
export const unanswered = (s: State): Tale | undefined => s.tales.find((t) => !t.seen && s.tick - t.t < DAY * 2 && fallen(t).length > 0 && !cannotCarve(s, t));
