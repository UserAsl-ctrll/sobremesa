/** What deserves to interrupt, and when. One card at a time, a breath between them, and the rest waits in a list. */
import { DAY, TOPICS } from '../sim/data.ts';
import type { Tip } from '../sim/advisor.ts';
import type { LogLine, State } from '../sim/state.ts';

/** How urgent each thing has to be to earn a card, and to break in on whatever is there. Whatever is not here waits in the list. */
const NEVER = 999, WHEN: Record<string, [card: number, now: number]> = {
  // They are here, or somebody is about to die.
  gate: [0, 0], wave: [0, 0], ammo: [0, 0], surge: [0, 0], thin: [0, 0], broke: [0, 0], trap: [0, 0], water: [0, 90], food: [0, 90], lost: [90, 90], holes: [71, 78], fell: [76, NEVER],
  // Somebody is waiting for an answer. A promise only comes back when it is running out.
  omen: [0, NEVER], chief: [0, NEVER], eye: [0, NEVER], camp: [0, NEVER], raid: [0, NEVER], boat: [0, NEVER], plea: [0, NEVER], vow: [70, NEVER], group: [59.01, NEVER], front: [0, NEVER],
  ask: [0, NEVER], call: [0, NEVER], plot: [0, NEVER], dam: [0, NEVER], drying: [0, NEVER], sell: [0, NEVER], bill: [0, NEVER], loss: [0, NEVER], wont: [0, NEVER], tale: [0, NEVER], turn: [58, NEVER], spore: [0, NEVER],
  leak: [0, NEVER], hot: [0, NEVER], fever: [0, NEVER],
  // Left alone, it ends in thirst or in a strike.
  dry: [67, NEVER], gates: [70, NEVER], light: [0, NEVER], unrest: [76, NEVER],
};
export const family = (id: string) => /^[a-z]+/.exec(id)![0];
export const KNOWN = Object.keys(WHEN);
const level = (t: Tip) => { const w = WHEN[family(t.id)]; return !w || t.urg < w[0] ? 0 : t.urg < w[1] ? 1 : 2; };

/** Whether it asks for a decision, or is only something that could be better. */
export const asks = (t: Tip) => level(t) > 0;
/** After a card, nothing else for a while: twenty seconds at normal speed. */
export const REST = 200;
/** Something that comes and goes is the same thing until it has been gone this long. */
const FORGET = DAY * 2;
/** What is on screen, until when there is quiet, and what has been seen already: how serious it was, when it was last true and when to insist. */
export interface Calm { id: string; level: number; rest: number; past: Map<string, { level: number; seen: number; back: number }> }
export const calm = (rest = 0): Calm => ({ id: '', level: 0, rest, past: new Map() });

/** The card for now, if there is one. What has been put away does not come back while it lasts, unless it gets worse or the danger goes on. */
export function call(c: Calm, s: State, l: Tip[]): Tip | null {
  for (const t of l) { const p = c.past.get(t.id); if (p) p.seen = s.tick; }
  for (const [k, p] of c.past) if (s.tick - p.seen > FORGET) c.past.delete(k);
  const open = l.filter((t) => { const n = level(t), p = c.past.get(t.id); return n > 0 && (!p || n > p.level || s.tick > p.back); });
  const was = open.find((t) => t.id === c.id), now = open.find((t) => level(t) > 1); if (was) c.level = level(was);
  if (was && !(now && (level(was) < 2 || now.urg > was.urg + 9))) return was;
  if (c.id && !was) done(c, s);
  const t = now ?? (s.tick >= c.rest ? open[0] : undefined); if (!t) return null;
  c.id = t.id; c.level = level(t); return t;
}
/** Put away, over by itself or, if `heeded`, done as it said: then it is said again if a day later nothing has changed. */
export function done(c: Calm, s: State, id = c.id, heeded = false) {
  const level = id === c.id ? c.level : 1; c.past.set(id, { level, seen: s.tick, back: heeded ? s.tick + DAY : level > 1 ? s.tick + DAY / 2 : Infinity });
  if (c.id === id) c.id = ''; c.rest = s.tick + REST;
}

/** News that a card, or the map itself, already tells. */
export const TOLD = /^(Baja una riada|La riada entra|Intrusión|La depuradora vierte|Se levanta mar|Saqueadores|Farallón avisa|Meridiano|La caja no llega)/;
/** Whether something that has happened is said out loud: what is lost, how an attack ended, and what has been achieved. All of it is kept in the diary. */
export const loud = (q: LogLine, outcome: boolean) => outcome || /^Logro/.test(q.text) || (q.tone === 'bad' && !TOLD.test(q.text) && !Object.values(TOPICS).some((t) => q.text.startsWith(`${t.name}:`)));
