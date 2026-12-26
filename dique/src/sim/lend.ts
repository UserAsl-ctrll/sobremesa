/** People who go and fight for the other city. They are the same people: while they are up there nobody does their work down here, and they come back with what happened to them, or do not. */
import { heap } from './agents.ts';
import type { Citizen, State } from './state.ts';

/** What they were carrying stays where it was. */
const drop = (s: State, c: Citizen) => { if (c.carry) heap(s, Math.round(c.x), Math.round(c.y), { [c.carry.res]: c.carry.n }); c.carry = null; c.task = null; };
/** Out of the till, as far as it goes. */
const give = (s: State, n: number) => { const k = Math.max(0, Math.min(n, s.treasury)); s.treasury -= k; return k; };
/** What whoever is being helped gives them to live on: food and drink are paid for there too. */
const KEEP = 60;
/** From one city to the other. Here they are kept as they left; there they stand guard. */
export function lend(from: State, to: State, l: Citizen[], x: number, y: number) {
  for (const c of l) {
    drop(from, c); from.citizens.splice(from.citizens.indexOf(c), 1); from.treasury += c.cash; c.purse = c.cash; c.cash = 0; c.path = []; c.act = 'idle'; (from.lent ??= []).push(c);
    const g: Citizen = { ...JSON.parse(JSON.stringify(c)), id: to.id++, guest: c.id, x, y, home: 0, work: 0, job: 'guard', group: 0, cash: give(to, KEEP), target: 0, task: null, carry: null, wait: 0, until: 0 }; delete g.purse; delete g.left; delete g.wont; to.citizens.push(g);
  }
}
/** Everyone back, at the end of the road. Whoever fell there is buried here, by those who knew them. */
export function recall(from: State, to: State, x: number, y: number): { back: Citizen[]; dead: Citizen[] } {
  const l = from.lent ?? [], dead: Citizen[] = [], back: Citizen[] = []; delete from.lent;
  for (const c of l) {
    const g = to.citizens.find((q) => q.guest === c.id); c.x = x; c.y = y; c.cash = give(from, c.purse ?? 0); delete c.purse;
    if (g) { drop(to, g); to.citizens.splice(to.citizens.indexOf(g), 1); to.treasury += g.cash; }
    if (g && g.health > 0) { for (const k of ['hunger', 'thirst', 'fatigue', 'exposure', 'health', 'sick', 'immune', 'memory', 'stood', 'stopped'] as const) if (g[k] !== undefined) (c as unknown as Record<string, unknown>)[k] = g[k]; back.push(c); }
    else { c.health = 0; c.sick = 0; c.hunger = c.thirst = c.exposure = 0; dead.push(c); }
    from.citizens.push(c);
  }
  return { back, dead };
}
