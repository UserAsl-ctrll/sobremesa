/** Someone else in charge of a city. It reads the same advice and gives the same orders as the player: there is no other way in. */
import { scrub } from './fever.ts';
import { cannotGo, force, party, set, type Way3 } from './camp.ts';
import { feign, inform } from './ally.ts';
import { amends, stand } from './third.ts';
import { answer as answerTo } from './chief.ts';
import { hunt } from './cunning.ts';
import { best, take, verdict } from './defence.ts';
import { DAY, KIND, type Kind } from './data.ts';
import { tips, type Tip } from './advisor.ts';
import { cannotUpgrade, upgrade } from './agents.ts';
import { foodDays, waterDays } from './economy.ts';
import { answer, met, way } from './groups.ts';
import { charterTo, propose, repeal, vote } from './politics.ts';
import { mend, raise } from './repair.ts';
import { active, charter, lawOf } from './rules.ts';
import { cure, embrace, turned } from './drift.ts';
import { honour, strengthen } from './scars.ts';
import { carve } from './tales.ts';
import { grant, teach } from './ties.ts';
import { build, lay, rebridge, shutAll } from './sim.ts';
import { listen } from './society.ts';
import { X, Y, get, total, type State } from './state.ts';
import { sowAll } from './soil.ts';
import { turnTo } from './thirst.ts';
import { GAPS, cannotPlace } from './world.ts';

/** Puts a building as near as it fits, inside the walls unless told where. */
function put(s: State, kind: Kind, x0 = 60, y0 = 60): boolean {
  if (s.buildings.filter((b) => b.tier === 0).length > 2 && s.buildings.some((b) => b.kind === kind)) return false;
  for (let r = 1; r < 18; r++) for (let x = x0 - r; x <= x0 + r; x++) for (let y = y0 - r; y <= y0 + r; y++)
    if ((Math.abs(x - x0) === r || Math.abs(y - y0) === r) && (x0 !== 60 || (x > 44 && x < 87 && y > 41 && y < 73)) && !cannotPlace(s, kind, x, y)) { build(s, kind, x, y); return true; }
  return false;
}
export function lead(s: State) {
  if (s.tick % 120 === 0) { advice(s); promises(s); }
  if (s.tick % 600 === 0) plan(s);
  if (s.tick % (DAY / 2) === 0) govern(s);
}
function advice(s: State) {
  for (const i of GAPS) if (!s.wall[i] && !s.works.some((w) => w.i === i)) lay(s, 'wall', i, 2);
  for (const t of tips(s)) heed(s, t);
  if (JOIN[0] === 'sell' && s.chief?.ally) inform(s);
  brace(s);
  if (!s.surge) s.canal.gate = s.canal.gate.map((g) => (g === 2 ? 1 : g));
}
/** Does what one piece of advice says. */
export function heed(s: State, t: Tip) {
  if (t.order === 'spill') s.canal.gate = [2, 2, 2, 2]; else if (t.order === 'bridge') rebridge(s); else if (t.order === 'raise') raise(s, t.fell!); else if (t.order === 'mend') mend(s);
  else if (t.order === 'pin') { const b = get(s, t.see!); if (b) b.pin = true; } else if (t.order === 'close') shutAll(s);
  else if (t.order === 'open') { for (let i = 0; i < s.gate.length; i++) if (s.gate[i]) s.gate[i] = 1; } else if (t.order?.startsWith('set')) turnTo(s, t.order); else if (t.order === 'sow') sowAll(s); else if (t.order === 'first') s.first = t.see!; else if (t.order === 'scrub') { const b = get(s, t.see!); if (b) scrub(s, b); }
  // What is good stays; what is not, goes, if there is anything to do it with.
  if (t.id.startsWith('turn')) { const b = get(s, t.see!); if (b && (turned(b)?.good || cure(s, b))) embrace(s, b); }
  if (t.tale) carve(s, t.tale);
  if (t.who) { if (t.id.startsWith('teach')) teach(s, t.who); else grant(s, t.who); }
  if (t.id.startsWith('camp')) visit(s); if (t.id.startsWith('chief')) reply(s); if (t.id.startsWith('trap')) feign(s); if (t.id.startsWith('call')) { stand(s, AID[0] !== 'no'); } if (t.id.startsWith('plot') && AID[0] !== 'no') amends(s);
  if (t.id.startsWith('eye') && !(globalThis as { calm?: boolean }).calm && !(s.chief?.ally && JOIN[0] === 'blind')) hunt(s);
  if (t.scar) { if (t.id.startsWith('loss')) honour(s, t.scar); else strengthen(s, t.scar); }
  // What goes by the water goes there; the rest, wherever it fits.
  if (t.build && t.build !== 'wall') { if (/^(far|side)/.test(t.id) && t.x !== undefined) put(s, t.build, t.x, t.y); else if (t.build === 'quarry') put(s, t.build, 78, 96); else if (t.build === 'scrapyard') put(s, t.build, 71, 63); else put(s, t.build); }
}
/** An assault if it can be won well, a deal if there is food to spare and they are many, and otherwise a visit by night. */
const visit = (s: State) => { const only = ONLY[0]; const weak = s.omen && verdict(s)?.plan.state !== 'hold'; for (const k of only ? [s.omen && only !== 'deal' ? 'none' : only] : [weak && foodDays(s) > 2 && 'deal', !s.omen && force(s, party(s, 'raid')) >= 1.2 && 'raid', !s.omen && 'steal'] as const) if (k && k !== 'none' && !cannotGo(s, k as Way3)) { set(s, k as Way3); return; } };
/** Peace is always welcome. Food is only given when the wall would not hold and there is enough of it. */
const reply = (s: State) => { const a = s.chief!.ask!; if (a.kind === 'ally') { answerTo(s, JOIN[0] !== 'no'); return; } if (answerTo(s, SAY[0] ? SAY[0] === 'yes' : a.kind === 'peace' || (verdict(s)?.plan.state !== 'hold' && foodDays(s) > 2.5))) answerTo(s, false); };
/** For measuring: never helping the other city, nor making peace with it. */
export const AID: 'no'[] = [];
/** For measuring: what is done with an alliance once it is offered. */
export const JOIN: ('no' | 'blind' | 'sell')[] = [];
export const SAY: ('yes' | 'no')[] = [];
/** For measuring: always the same way of dealing with the camp. */
export const ONLY: (Way3 | 'none')[] = [];
/** Whatever helps most where they are coming in, one thing at a time. */
export function brace(s: State) { const o = s.omen, k = o?.way && best(s, o.way, o.list); if (k) take(s, o!.way!, k); }
function promises(s: State) {
  for (const g of s.groups) {
    if (g.phase === 'ask') answer(s, g.id, 'yes');
    if (g.phase !== 'promise' || met(s, g)) continue;
    const w = way(s, g);
    if (w.build && w.build !== 'wall') put(s, w.build, ...(g.ask === 'near' ? ([X(g.site), Y(g.site)] as const) : ([60, 60] as const)));
    else if (g.ask === 'cap') s.cap = g.n; else if (g.ask === 'aid') s.subsidy = g.n; else if (g.ask === 'wage') s.wage = g.n; else if (g.ask === 'guard') s.crew.guard = g.n; else if (g.ask === 'dam') s.canal.gate[0] = 2;
    else if (g.ask === 'repeal' && g.law) repeal(s, g.law); else if (g.ask === 'civil') charterTo(s, 'assembly');
  }
}
/** What a city of this size should have, one thing at a time. */
function plan(s: State) {
  const n = s.citizens.length, has = (k: Kind) => s.buildings.filter((b) => b.kind === k).length;
  s.crew.haul = Math.round(n * 0.33); s.crew.build = Math.max(2, Math.round(n * 0.1));
  for (const [k, most] of [['armory', 1], ['digester', 1], ['pump', 2], ['purifier', 2], ['bakery', 2], ['greenhouse', 1 + n / 11], ['habitat', 6]] as const) if (has(k) < most) { put(s, k); break; }
  const b = s.buildings.filter((q) => (q.tier === 1 || q.tier === 2) && !KIND[q.kind].away).find((q) => !cannotUpgrade(q)); if (b && total(s, 'parts') > 14) upgrade(s, b);
  if (s.unrest.stage > 1) listen(s);
}
/** One law for what hurts the most, and an iron hand when it all comes apart. */
function govern(s: State) {
  if (s.charter !== 'command' && s.unrest.stage >= 4) charterTo(s, 'command'); else if (s.charter === 'command' && (s.legitimacy < 45 || s.tick > s.settle + DAY * 6) && s.unrest.stage < 3) charterTo(s, 'assembly');
  if (s.bill || s.laws.length >= charter(s).max) return;
  const sick = s.citizens.filter((c) => c.sick > 0).length / Math.max(1, s.citizens.length);
  const need = [sick > 0.12 && 'bed', waterDays(s) < 0.7 && 'quota', foodDays(s) < 0.9 && 'seeds', s.grid.ratio < 0.7 && 'dark'].filter((q): q is string => !!q && !active(s, q));
  const id = need.find((q) => vote(s, lawOf(q)).yes >= 0.5); if (id) propose(s, id);
}
