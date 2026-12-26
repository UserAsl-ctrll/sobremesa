/**
 * What the place itself remembers. A wall that broke and was closed again keeps its name and its weak seam; where many died,
 * people would rather not live for years; and where the wall held, they are proud to. Nothing here is ever wiped, only answered.
 */
import { DAY, KIND, N as SIZE, SEASONS, SEASON_DAYS, WALLS, type Bag, type Cause } from './data.ts';
import { lean } from './rules.ts';
import { remember } from './society.ts';
import { D, X, Y, afford, at, get, isWater, pay, say, type Citizen, type Scar, type State } from './state.ts';
import { mark } from './chronicle.ts';
import { next } from './rng.ts';

/** Fewer deaths than this are a loss, but not of the whole street. */
export const MANY = 3;
const REACH = 11, MOST = 40;
/** How much each kind weighs on a street, and for how many days. */
const WEIGHS = { breach: { w: -0.2, days: 24 }, dead: { w: -1, days: 72 }, held: { w: 0.4, days: 48 } } as const;
export const SEAM = 0.85, STRONG = 1.3, STONE: Bag = { concrete: 6 };

const LOSS: Record<Cause, string> = { thirst: 'La sed', hunger: 'El hambre', fever: 'La fiebre', cold: 'El frío', blow: 'Los caídos' };
/** «de la primavera 1», «del invierno 3»: which one it was, since the city began. */
export function season(s: State, t: number): string { const k = Math.floor(t / DAY / SEASON_DAYS + s.seasonShift), q = SEASONS[k % 4].name.toLowerCase(); return `${q === 'primavera' ? 'de la' : 'del'} ${q} ${Math.floor(k / 4) + 1}`; }
function named(s: State, first: string, t: number): string {
  const l = first.toLowerCase(), all = [first, first === 'Brecha' ? 'Segunda brecha' : `Otra vez ${l}`].map((q) => `${q} ${season(s, t)}`), free = all.find((n) => !s.scars.some((q) => q.name === n)); if (free) return free;
  let k = 3; while (s.scars.some((q) => q.name === `${all[0]} (${k})`)) k++; return `${all[0]} (${k})`;
}
export const seen = (q: Scar) => q.kind !== 'dead' || q.n >= MANY;
export const scars = (s: State) => s.scars.filter(seen).sort((a, b) => b.t - a.t);

/** Worked out from the list, and again whenever it changes or half a day goes by. */
interface Made { half: number; seam: Map<number, Scar>; fame: Float32Array }
const made = new WeakMap<State, Made>();
const changed = (s: State) => { made.delete(s); D(s).version++; };
export const fades = (s: State, q: Scar) => Math.max(0, 1 - (s.tick - q.t) / DAY / (q.done === 'buried' ? WEIGHS[q.kind].days / 4 : WEIGHS[q.kind].days));
/** Days until its street is like any other. */
export const left = (s: State, q: Scar) => fades(s, q) * (q.done === 'buried' ? WEIGHS[q.kind].days / 4 : WEIGHS[q.kind].days);
/** What one of them does to its street, from -1 to 1. */
export function weighs(s: State, q: Scar): number {
  if (!seen(q) || q.done === 'strong') return 0;
  return WEIGHS[q.kind].w * fades(s, q) * (q.kind === 'dead' ? Math.min(1, 0.35 + q.n * 0.08) * (q.done === 'stone' ? 0.35 : 1) : 1) + 0;
}
function work(s: State): Made {
  const half = Math.floor((s.tick * 2) / DAY), old = made.get(s); if (old && old.half === half) return old;
  const m: Made = { half, seam: new Map(), fame: new Float32Array(SIZE * SIZE) };
  for (const q of s.scars) {
    if (q.kind !== 'dead') for (const i of q.tiles) if (q.kind === 'breach' || !m.seam.has(i)) m.seam.set(i, q);
    const w = weighs(s, q); if (w) for (let y = Math.max(0, Math.round(q.y) - REACH); y < Math.min(SIZE, q.y + REACH); y++) for (let x = Math.max(0, Math.round(q.x) - REACH); x < Math.min(SIZE, q.x + REACH); x++) { const d = 1 - Math.hypot(x - q.x, y - q.y) / REACH; if (d > 0) m.fame[at(x, y)] += w * d; }
  }
  made.set(s, m); return m;
}
/** The mark on a stretch of wall. The last time it broke is the one that counts. */
export const seam = (s: State, i: number): Scar | undefined => work(s).seam.get(i);
export const wallMax = (s: State, i: number) => { const q = s.scars.length ? seam(s, i) : undefined; return WALLS[s.wall[i]].hp * (q?.kind !== 'breach' ? 1 : q.done === 'strong' ? STRONG : SEAM); };
/** How a place is spoken of, from -1 to 1. */
export const fame = (s: State, b: { x: number; y: number }) => (s.scars.length ? Math.max(-1, Math.min(1, work(s).fame[at(Math.round(b.x), Math.round(b.y))])) : 0);

// ---------------------------------------------------------------- How they come to be

function add(s: State, q: Omit<Scar, 'id'>): Scar {
  const n: Scar = { id: s.id++, ...q }; s.scars.push(n);
  // Never too many to draw or to save. The old and small go first; the dead stay.
  if (s.scars.length > MOST) s.scars.splice(Math.max(0, s.scars.findIndex((z) => z.kind !== 'dead')), 1);
  changed(s); return n;
}
const near = (q: Scar, x: number, y: number, r: number) => Math.hypot(q.x - x, q.y - y) <= r;
export function broke(s: State, i: number, ev: number, t = s.tick) {
  const q = s.scars.find((z) => z.kind === 'breach' && t - z.t < DAY / 2 && near(z, X(i), Y(i), 6));
  if (!q) { add(s, { kind: 'breach', name: named(s, 'Brecha', t), x: X(i), y: Y(i), tiles: [i], t, n: 1, ev }); return; }
  if (!q.tiles.includes(i)) { q.tiles.push(i); q.n = q.tiles.length; changed(s); }
}
/** The wall was hit and did not give. Once a season is enough to be proud of. */
export function held(s: State, i: number, n: number, ev: number) {
  const name = `El aguante ${season(s, s.tick)}`; if (n < 4 || !s.wall[i] || s.scars.some((q) => q.name === name)) return;
  const l = [i, i - 1, i + 1, i - SIZE, i + SIZE].filter((j) => s.wall[j] && !s.gate[j]); if (l.length) add(s, { kind: 'held', name, x: X(i), y: Y(i), tiles: l.slice(0, 3), t: s.tick, n, ev });
}
/** Those who fall fighting are remembered where they fell; the rest, where they lived. */
export function mourn(s: State, c: Citizen, cause: Cause, ev: number) {
  const h = cause === 'blow' ? c : get(s, c.home) ?? c, x = Math.round(h.x), y = Math.round(h.y);
  s.scars = s.scars.filter((q) => seen(q) || s.tick - q.t < DAY * 3);
  let q = s.scars.find((z) => z.cause === cause && !z.done && s.tick - z.t < DAY * 2.5 && near(z, x, y, 12));
  if (!q) q = add(s, { kind: 'dead', name: '', x, y, tiles: [], t: s.tick, n: 0, ev, cause, who: [] });
  q.x = (q.x * q.n + x) / (q.n + 1); q.y = (q.y * q.n + y) / (q.n + 1); q.n++; q.ev = ev || q.ev; if (q.who!.length < 12) q.who!.push(c.name);
  if (q.n === MANY) { q.name = named(s, LOSS[cause], q.t); say(s, `${q.name}: esta calle no lo va a olvidar`, 'bad', Math.round(q.x), Math.round(q.y)); }
  if (seen(q)) changed(s);
}
/** Ground that will not be the same: 1, slag; 2, where something burned down. */
export function stain(s: State, i: number, what: 1 | 2) { if (isWater(s, i) || s.wall[i]) return; s.stain[i] = what; if (what === 1) s.foul[i] = 80; D(s).dirty.add(i); }

// ---------------------------------------------------------------- Living with them

/** Each morning. Whoever lives in a bad place feels it, and one leaves if there is a better bed close enough not to go thirsty for it. */
export function dwell(s: State) {
  if (!s.scars.length) return;
  for (const c of s.citizens) { const h = get(s, c.home); if (!h) continue; const f = fame(s, h); if (f < -0.3 && next(s) < 0.2) remember(s, c, 'place'); else if (f > 0.15 && next(s) < 0.2) remember(s, c, 'held'); }
  const free = (id: number) => (KIND[get(s, id)!.kind].beds ?? 0) - s.citizens.filter((c) => c.home === id).length, homes = s.buildings.filter((b) => b.tier > 0 && b.mode !== 'quarantine' && KIND[b.kind].beds);
  const from = homes.filter((b) => fame(s, b) < -0.35 && s.citizens.some((c) => c.home === b.id)).sort((a, b) => fame(s, a) - fame(s, b))[0]; if (!from) return;
  const to = homes.filter((b) => free(b.id) > 0 && Math.hypot(b.x - from.x, b.y - from.y) < 16 && fame(s, b) > fame(s, from) + 0.3).sort((a, b) => fame(s, b) - fame(s, a))[0], c = to && s.citizens.find((q) => q.home === from.id); if (!c) return;
  c.home = to.id; say(s, `${c.name} se muda: no quiere seguir viviendo ahí`, 'info', from.x, from.y);
}

// ---------------------------------------------------------------- What can be done. Each one returns why not, or nothing.

const find = (s: State, id: number) => s.scars.find((q) => q.id === id);
export const strongCost = (q: Scar): Bag => ({ concrete: q.tiles.length * 3, scrap: q.tiles.length * 2 });
export function cannotStrengthen(s: State, q: Scar): string {
  if (q.kind !== 'breach' || q.done) return 'Ya está hecho';
  if (q.tiles.some((i) => !s.wall[i])) return 'Primero hay que cerrar la brecha';
  if (q.tiles.every((i) => seam(s, i) !== q)) return 'Se volvió a abrir después: refuerza la última';
  return afford(s, strongCost(q));
}
/** Badly mended it is the weak spot; well mended, the strongest of the whole wall. */
export function strengthen(s: State, id: number): string {
  const q = find(s, id); if (!q) return 'Ya no está'; const why = cannotStrengthen(s, q); if (why) return why;
  const was = q.tiles.map((i) => s.wallHp[i] / wallMax(s, i)); pay(s, strongCost(q)); q.done = 'strong'; changed(s);
  q.tiles.forEach((i, k) => { s.wallHp[i] = was[k] * wallMax(s, i); D(s).dirty.add(i); }); lean(s, 'silt', 3); return '';
}
/** Open ground close by, out of everyone's way and, if it can be, with nothing in front that hides it. */
function plot(s: State, q: Scar): number {
  const x = Math.round(q.x), y = Math.round(q.y), hid = (i: number) => [1, SIZE, SIZE + 1, 2 * SIZE + 1, SIZE + 2, 2 * SIZE + 2].some((d) => D(s).occ[i + d] || s.wall[i + d] || s.tree[i + d]);
  for (const clear of [true, false]) for (let r = 0; r < 9; r++) for (let v = -r; v <= r; v++) for (let u = -r; u <= r; u++) { const i = at(x + u, y + v); if (Math.max(Math.abs(u), Math.abs(v)) === r && s.ground[i] !== undefined && !(clear && hid(i)) && !isWater(s, i) && !D(s).occ[i] && !s.wall[i] && !s.road[i] && !s.scars.some((z) => z.stone === i) && !s.fallen.some((f) => x + u >= f.x && x + u < f.x + f.w && y + v >= f.y && y + v < f.y + f.h)) return i; }
  return -1;
}
const hurt = (s: State, q: Scar) => s.citizens.filter((c) => { const h = get(s, c.home); return c.memory.some((m) => m.kind === 'death' || m.kind === 'place') || (!!h && near(q, h.x, h.y, REACH)); });
export function cannotHonour(s: State, q: Scar): string { return q.kind !== 'dead' || q.done === 'stone' ? 'Ya está hecho' : plot(s, q) < 0 ? 'No hay sitio cerca' : afford(s, STONE); }
/** A stone with their names. It takes what would have been a piece of wall, and the street can breathe again. */
export function honour(s: State, id: number): string {
  const q = find(s, id); if (!q) return 'Ya no está'; const why = cannotHonour(s, q); if (why) return why;
  pay(s, STONE); q.done = 'stone'; q.stone = plot(s, q); s.tree[q.stone] = 0; changed(s);
  const ev = mark(s, 'stone', `Un recuerdo para ${low(q.name)}`, 'good', q.ev, X(q.stone), Y(q.stone)); for (const c of hurt(s, q)) remember(s, c, 'mourned', ev);
  lean(s, 'silt', 2); lean(s, 'ledger', -3); return '';
}
/** Paint it over and say no more. The street fills up again soon, and those who lost someone know why. */
export function bury(s: State, id: number): string {
  const q = find(s, id); if (!q || q.kind !== 'dead' || q.done) return 'Ya está hecho';
  q.done = 'buried'; changed(s); const ev = mark(s, 'buried', `Se pasa página: ${low(q.name)}`, 'bad', q.ev, Math.round(q.x), Math.round(q.y));
  for (const c of s.citizens) if (c.memory.some((m) => m.kind === 'death')) remember(s, c, 'buried', ev);
  lean(s, 'ledger', 3); lean(s, 'green', -3); return '';
}
const low = (t: string) => t[0].toLowerCase() + t.slice(1);
/** The dead nobody has remembered yet. */
export const forgotten = (s: State) => scars(s).filter((q) => q.kind === 'dead' && q.done !== 'stone');
/** Games saved before this: whatever the chronicle still knows. */
export function recall(s: State) {
  for (const e of [...s.chron]) {
    if (e.tag === 'breach' && e.x >= 0) broke(s, at(e.x, e.y), e.id, e.t);
    else if (e.tag.startsWith('dead:') && (e.n ?? 1) >= MANY && e.x >= 0) { const cause = e.tag.slice(5) as Cause; if (LOSS[cause]) add(s, { kind: 'dead', name: named(s, LOSS[cause], e.t), x: e.x, y: e.y, tiles: [], t: e.t, n: e.n!, ev: e.id, cause, who: [] }); }
  }
}
