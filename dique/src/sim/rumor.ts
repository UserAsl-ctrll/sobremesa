/** What one person lived through and tells another. It arrives changed, weighs less and is told on once more at most, because it fades. */
import { DAY, MEMORY, type MemoryKind } from './data.ts';
import { next } from './rng.ts';
import { rule } from './rules.ts';
import { weight } from './society.ts';
import type { Citizen, Memory, State } from './state.ts';

/** What is worth telling. Nobody spreads that they had a good lunch. */
export const TOLD: MemoryKind[] = ['priceShock', 'stockout', 'breach', 'death', 'curfew', 'flood', 'wage', 'broken', 'kept', 'held', 'turned', 'welcome', 'escort', 'lawBad', 'lawGood', 'command'];
const LOUD = 4, CHANCE = 0.035;
const best = (s: State, c: Citizen): Memory | undefined => { let q: Memory | undefined, v = LOUD; for (const m of c.memory) { const w = Math.abs(weight(s, m)); if (w >= v && TOLD.includes(m.kind)) { v = w; q = m; } } return q; };
export function rumors(s: State) {
  const l = s.citizens, p = CHANCE * rule(s, 'talk');
  for (const c of l) {
    if (c.act === 'rest' || c.act === 'flee' || next(s) >= p) continue;
    const m = best(s, c); if (!m) continue;
    const o = l.find((q) => q !== c && q.act !== 'rest' && Math.abs(q.x - c.x) + Math.abs(q.y - c.y) < 3 && !q.memory.some((z) => z.kind === m.kind)); if (!o) continue;
    // Some tell it smaller than it was and some much bigger.
    o.memory.unshift({ kind: m.kind, t: s.tick, n: Math.min(1, m.n * (0.25 + next(s) * 0.45)), told: c.name, by: m.by });
    if (o.memory.length > 10) o.memory.pop();
  }
}
/** What goes round: how many lived it and how many have only heard. */
export function talk(s: State): { kind: MemoryKind; lived: number; told: number }[] {
  const n = new Map<MemoryKind, { lived: number; told: number }>();
  for (const c of s.citizens) for (const m of c.memory) if (TOLD.includes(m.kind) && s.tick - m.t < DAY * 4) { const q = n.get(m.kind) ?? { lived: 0, told: 0 }; if (m.told) q.told++; else q.lived++; n.set(m.kind, q); }
  return [...n].map(([kind, q]) => ({ kind, ...q })).filter((q) => q.told).sort((a, b) => b.told - a.told || MEMORY[b.kind].w - MEMORY[a.kind].w);
}
