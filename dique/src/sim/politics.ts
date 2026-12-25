/** How a law gets passed, what each current makes of it, and what it takes to change who decides. */
import { DAY, KIND, type MemoryKind } from './data.ts';
import { lately, mark } from './chronicle.ts';
import { agree, CHARTERS, CURRENTS, HATE, LOVE, active, charter, lawOf, leans, shares, stale, trust, type Charter, type Current, type Law, type Wish } from './rules.ts';
import { remember } from './society.ts';
import { say, type State } from './state.ts';
import { wallShare } from './world.ts';

const WISH: Record<Wish, (s: State) => number> = {
  wall: wallShare, light: (s) => s.grid.ratio, wage: (s) => s.wage, cap: (s) => s.cap,
  green: (s) => { const l = s.buildings.filter((b) => b.tier > 0 && b.kind !== 'pile' && !KIND[b.kind].away); return l.filter((b) => b.tier >= 3).length / Math.max(1, l.length); },
};
export const granted = (s: State, c: Current) => WISH[c.wish.what](s) >= c.wish.good - 1e-6;
/** What each current thinks of how things are, from 0 to 100. Trust goes there little by little. */
export function mood(s: State, c: Current): number {
  const likes = s.laws.reduce((n, l) => n + (lawOf(l.id)?.likes[c.id] ?? 0), 0);
  return Math.max(0, Math.min(100, 48 + likes * 11 + (granted(s, c) ? 12 : -6) + (s.legitimacy - 60) * 0.3 - (charter(s).sours[c.id] ?? 0)));
}

/** How a vote would go now: which part of those with a say would raise their hand. */
export function vote(s: State, l: Law): { yes: number; for: string[]; against: string[] } {
  const c = charter(s), part = shares(s), l2 = CURRENTS.filter((q) => c.votes === 'all' || (Array.isArray(c.votes) && c.votes.includes(q.id)));
  const says = (q: Current) => { const k = l.likes[q.id] ?? 0, v = trust(s, q.id); return k > 0 || (k === 0 ? v >= 45 : v >= 80); };
  const all = l2.reduce((n, q) => n + part[q.id], 0), yes = l2.filter(says);
  return { yes: all ? yes.reduce((n, q) => n + part[q.id], 0) / all : 1, for: yes.map((q) => q.id), against: l2.filter((q) => !says(q)).map((q) => q.id) };
}
/** Puts a law forward. Returns why not, or nothing. */
export function propose(s: State, id: string): string {
  const l = lawOf(id), c = charter(s);
  if (!l) return 'Esa ley no existe';
  if (active(s, id)) return 'Ya está en vigor';
  if (s.settle > s.tick) return 'Acaba de cambiar quién decide. Hay que esperar un poco';
  if (s.bill) return `Aún se está votando «${lawOf(s.bill.id).name}»`;
  if (s.laws.length >= c.max) return `Con ${c.name.toLowerCase()} no caben más de ${c.max} leyes`;
  if (!c.hours) { enact(s, l); return ''; }
  s.bill = { id, at: s.tick + (DAY * c.hours) / 24 }; say(s, `Se discute «${l.name}»`, 'info'); return '';
}
function enact(s: State, l: Law) {
  const ev = mark(s, `law:${l.id}`, `Se aprueba «${l.name}»`, 'info', charter(s).votes === 'none' ? lately(s, ['charter'], 30) : 0);
  s.laws.push({ id: l.id, since: s.tick, ev }); stale(s); feel(s, l, ev, 1); say(s, `Entra en vigor «${l.name}»`, 'good');
}
/** Those who wanted it, and those who did not. */
function feel(s: State, l: Law, ev: number, from: number) { for (const c of s.citizens) { const k = l.likes[leans(s, c)] ?? 0; if (Math.abs(k) >= from) remember(s, c, k > 0 ? 'lawGood' : 'lawBad', ev); } }
export function repeal(s: State, id: string): string {
  const q = s.laws.find((l) => l.id === id); if (!q) return 'No está en vigor';
  s.laws = s.laws.filter((l) => l !== q); stale(s); mark(s, 'repeal', `Se quita «${lawOf(id).name}»`, 'info', q.ev);
  // It stops hurting at once. Taking it back within the day makes everyone trust you a little less.
  for (const c of s.citizens) for (const m of c.memory) if (m.kind === 'lawBad' && m.by === q.ev) m.n *= 0.4;
  if (s.tick - q.since < DAY) for (const c of CURRENTS) s.trust[c.id] = Math.max(0, trust(s, c.id) - 5);
  say(s, `Se quita «${lawOf(id).name}»`, 'info'); return '';
}
/** Who decides from now on. It costs support, and for a while nothing can be passed. */
export function charterTo(s: State, id: string): string {
  const c = CHARTERS.find((q) => q.id === id) as Charter | undefined;
  if (!c) return 'No existe'; if (c.id === s.charter) return 'Ya se decide así';
  if (s.settle > s.tick) return 'El último cambio aún no se ha asentado';
  const was = s.charter; s.charter = c.id; s.bill = null; s.settle = s.tick + (DAY * c.settle) / 24; s.legitimacy = Math.max(0, s.legitimacy - c.cost); stale(s);
  const ev = mark(s, `charter:${c.id}`, `Ahora decide: ${c.name.toLowerCase()}`, c.daily ? 'bad' : 'info', c.id === 'command' ? lately(s, ['wave', 'riot', 'strike', 'short'], 1) : 0);
  // Giving power back is remembered as well.
  for (const q of s.citizens) if (c.daily) remember(s, q, c.daily, ev); else if (was === 'command') remember(s, q, 'heard');
  // Whatever no longer fits falls, the newest first.
  while (s.laws.length > c.max) repeal(s, s.laws.at(-1)!.id);
  say(s, `Ahora decide: ${c.name.toLowerCase()}`, c.daily ? 'bad' : 'info'); return '';
}

export function politics(s: State) {
  for (const c of CURRENTS) {
    const old = trust(s, c.id), v = old + (mood(s, c) - old) * (20 / DAY) * 0.7; s.trust[c.id] = v;
    const worst = () => [...s.laws].sort((a, b) => (lawOf(a.id).likes[c.id] ?? 0) - (lawOf(b.id).likes[c.id] ?? 0))[0], sore = worst();
    if (old > HATE && v <= HATE) { mark(s, `sour:${c.id}`, `${c.name}: ${c.hate.text.toLowerCase()}`, 'bad', (sore && (lawOf(sore.id).likes[c.id] ?? 0) < 0 ? sore.ev : 0) || lately(s, ['charter'], 8)); say(s, `${agree(c, 'se planta', 'se plantan')}: ${c.hate.text.toLowerCase()}`, 'bad'); }
    if (old < LOVE && v >= LOVE) { mark(s, `sweet:${c.id}`, `${c.name}: ${c.love.text.toLowerCase()}`, 'good', s.laws.find((l) => (lawOf(l.id).likes[c.id] ?? 0) > 0)?.ev ?? 0); say(s, `${agree(c, 'está contigo', 'están contigo')}: ${c.love.text.toLowerCase()}`, 'good'); }
  }
  if (s.bill && s.tick >= s.bill.at) {
    const l = lawOf(s.bill.id), v = vote(s, l); s.bill = null;
    if (v.yes >= 0.5) enact(s, l); else { mark(s, 'nolaw', `No sale «${l.name}»`, 'info'); say(s, `No sale «${l.name}»: solo la quiere el ${Math.round(v.yes * 100)} %`, 'bad'); }
  }
}
/** Once a day: laws are paid for, and what grates grates again. */
export function toll(s: State) {
  for (const q of [...s.laws]) {
    const l = lawOf(q.id); if (!l) { s.laws = s.laws.filter((z) => z !== q); continue; }
    if (s.treasury < l.upkeep) { s.laws = s.laws.filter((z) => z !== q); mark(s, 'repeal', `«${l.name}» decae: no hay con qué pagarla`, 'bad', q.ev); say(s, `«${l.name}» decae: no hay con qué pagarla`, 'bad'); stale(s); continue; }
    s.treasury -= l.upkeep; s.cashOut += l.upkeep; if (s.tick - q.since > DAY / 2) feel(s, l, q.ev, 2);
  }
  const d: MemoryKind | undefined = charter(s).daily; if (d) { const ev = lately(s, ['charter'], 99); for (const c of s.citizens) remember(s, c, d, ev); }
}
/** The law in force that these people resent the most. */
export function hated(s: State, l: { memory: { kind: MemoryKind; by?: number }[] }[]): string | undefined {
  const n = new Map<string, number>(); for (const c of l) for (const m of c.memory) if (m.kind === 'lawBad') { const q = s.laws.find((z) => z.ev === m.by); if (q) n.set(q.id, (n.get(q.id) ?? 0) + 1); }
  return [...n].sort((a, b) => b[1] - a[1])[0]?.[0];
}
