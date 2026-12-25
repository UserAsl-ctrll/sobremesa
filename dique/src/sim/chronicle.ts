/**
 * What happened and what it came from. Each entry points to the one that caused it, so the story of a city can be read backwards.
 * Causes are never guessed from the text: whoever writes an entry knows why, or people carry it in their memory (`by`).
 */
import NOTE from '../data/notes.json' with { type: 'json' };
import PAST from '../data/archive.json' with { type: 'json' };
import { DAY, type Res } from './data.ts';
import { has, type Entry, type State } from './state.ts';

export const NOTES = NOTE as { id: string; on: string; title: string; text: string }[];
/** What is left written of the world before. It turns up when something like it happens again. */
export const ARCHIVE = PAST as { id: string; on: string; year: string; title: string; text: string }[];
const MOST = 160;
export function mark(s: State, tag: string, text: string, tone: Entry['tone'] = 'info', why = 0, x = -1, y = -1): number {
  const id = s.id++; s.chron.push({ id, t: s.tick, tag, text, tone, why, x, y }); if (s.chron.length > MOST) s.chron.shift();
  for (const n of NOTES) if (tag.startsWith(n.on) && !s.notes.includes(n.id)) { s.notes.push(n.id); break; }
  for (const n of ARCHIVE) if (tag.startsWith(n.on) && !s.archive.includes(n.id)) { s.archive.push(n.id); break; }
  return id;
}
/** The latest entry of any of these kinds in the last days, or 0. */
export function lately(s: State, tags: string[], days: number): number {
  for (let k = s.chron.length - 1; k >= 0 && s.tick - s.chron[k].t < DAY * days; k--) if (tags.some((t) => s.chron[k].tag.startsWith(t))) return s.chron[k].id;
  return 0;
}
/** The first cause that fits, in the order they are asked for. */
const first = (s: State, ...l: [string[], number][]) => { for (const [t, d] of l) { const id = lately(s, t, d); if (id) return id; } return 0; };

/** Someone finds nothing to buy: either there is none left anywhere, or there is and they cannot have it. */
export function short(s: State, r: Res, name: string, sellers: { stock: Partial<Record<Res, number>> }[], poor: boolean): number {
  if (sellers.some((b) => has(b.stock, r) >= 1)) return lately(s, [`denied:${r}`], 1) || mark(s, `denied:${r}`, poor ? `Hay quien no puede pagar ${name}` : `Queda ${name.split(' ')[1]}, pero la tienda está parada`, 'bad', poor ? lately(s, ['law', 'charter:guilds', 'sour:ledger'], 3) : lately(s, ['strike', 'dark'], 0.7));
  const old = lately(s, [`short:${r}`], 1); if (old) return old;
  const why = r === 'water' ? first(s, [['fell:pump', 'fell:purifier', 'fell:depot'], 3], [['dark'], 0.7], [['strike'], 0.7]) : first(s, [['fell:greenhouse', 'fell:bakery'], 3], [['short:water'], 1], [['dark'], 0.7], [['law:fallow'], 4], [['strike'], 0.7]);
  return mark(s, `short:${r}`, `Se acaba ${name} en las tiendas`, 'bad', why);
}
/** Called now and then: what nobody else would write down. */
export function watch(s: State) {
  if (s.grid.ratio < 0.35 && s.tick > DAY / 4 && !lately(s, ['dark'], 1)) mark(s, 'dark', s.blackout ? 'Apagón general' : 'La ciudad se queda casi sin luz', 'bad', s.blackout ? 0 : first(s, [['fell:solar', 'fell:turbine', 'fell:mill', 'fell:battery', 'fell:generator'], 3], [['storm'], 1]));
}
/** Deaths of the same day and cause go together. */
export function died(s: State, cause: string, text: string, x: number, y: number): number {
  const old = s.chron.find((q) => q.tag === `dead:${cause}` && s.tick - q.t < DAY);
  if (old) { old.n = (old.n ?? 1) + 1; old.text = `Mueren ${old.n} personas ${text}`; return old.id; }
  const why = cause === 'thirst' ? first(s, [['short:water', 'denied:water'], 2], [['fell:pump', 'fell:purifier'], 3]) : cause === 'hunger' ? first(s, [['short:meals', 'denied:meals'], 2], [['fell:greenhouse', 'fell:bakery'], 3]) : cause === 'fever' ? first(s, [['spill'], 2], [['law:port', 'law:open'], 5]) : cause === 'cold' ? lately(s, ['dark'], 2) : lately(s, ['wave'], 1);
  return mark(s, `dead:${cause}`, `Muere una persona ${text}`, 'bad', why, x, y);
}
const find = (s: State, id: number) => s.chron.find((q) => q.id === id);
/** From the first cause to what came of it. */
export function chainOf(s: State, id: number): Entry[] { const l: Entry[] = []; let e = find(s, id); while (e && l.length < 7) { l.unshift(e); e = e.why && e.why !== e.id ? find(s, e.why) : undefined; } return l; }
/** The stories worth telling: one for each first cause, the longest that came of it, the most recent first. */
export function stories(s: State, most = 5): Entry[][] {
  const used = new Set(s.chron.map((q) => q.why)), l = new Map<number, Entry[]>();
  for (const q of s.chron) if (q.why && !used.has(q.id)) { const c = chainOf(s, q.id); if (c.length > 1 && c.length >= (l.get(c[0].id)?.length ?? 0)) l.set(c[0].id, c); }
  return [...l.values()].sort((a, b) => b.at(-1)!.t - a.at(-1)!.t).slice(0, most);
}
