/** Memory, grievance and what a crowd does with it. Nothing here is on a timer: it all starts with what happened to someone. */
import { DAY, KIND, MEMORY, SEASONS, UNREST, type MemoryKind } from './data.ts';
import { D, X, Y, at, float, get, say, type Citizen, type State } from './state.ts';
import { seasonOf } from './time.ts';
import { next } from './rng.ts';
import { spilled } from './economy.ts';

export const zoneOf = (s: State, b: { x: number; y: number } | undefined) => (b ? s.zone[at(Math.round(b.x), Math.round(b.y))] : 0);
export const policyOf = (s: State, c: Citizen) => s.policy[zoneOf(s, get(s, c.home) ?? c)];

export function remember(s: State, c: Citizen, kind: MemoryKind) {
  const m = c.memory.find((x) => x.kind === kind);
  // The same thing again does not add up in full: it wears less each time, but it stays fresh.
  if (m) { m.n = Math.min(4, m.n * 0.5 ** ((s.tick - m.t) / DAY / MEMORY[kind].half) + 1); m.t = s.tick; } else c.memory.unshift({ kind, t: s.tick, n: 1 });
  c.memory.sort((a, b) => b.t - a.t);
  if (c.memory.length > 10) c.memory.pop();
}
export const weight = (s: State, m: Citizen['memory'][number]) => MEMORY[m.kind].w * m.n * 0.5 ** ((s.tick - m.t) / DAY / MEMORY[m.kind].half);
export const angry = (c: Citizen) => c.grief > 24;

/** What hurts most right now, across everyone. */
export function causes(s: State): { kind: MemoryKind; n: number; w: number }[] {
  const m = new Map<MemoryKind, { n: number; w: number }>();
  for (const c of s.citizens) for (const x of c.memory) { const w = weight(s, x); if (Math.abs(w) < 0.5) continue; const v = m.get(x.kind) ?? { n: 0, w: 0 }; v.n++; v.w += w; m.set(x.kind, v); }
  return [...m].map(([kind, v]) => ({ kind, ...v })).sort((a, b) => b.w - a.w);
}

export function society(s: State) {
  const n = s.citizens.length;
  if (!n) return;
  let sum = 0, bad = 0;
  for (const c of s.citizens) {
    c.grief = Math.max(0, c.memory.reduce((g, m) => g + weight(s, m), 0));
    sum += c.grief; if (angry(c)) bad++;
  }
  const goal = Math.max(0, Math.min(100, 88 - (sum / n) * 1.9 - (s.tax - 0.12) * 40));
  s.legitimacy += (goal - s.legitimacy) * 0.05;
  const u = s.unrest, share = bad / n;
  u.share = share;
  if (u.hold > 0) u.hold--;
  let to = 0;
  UNREST.forEach((q, i) => { if (share >= q.at - (i <= u.stage ? 0.04 : 0)) to = i; });
  if (u.calm > s.tick) to = Math.min(to, 2);
  if (to === u.stage || u.hold > 0) return;
  // One step at a time, so there is always a moment to answer.
  u.stage += Math.sign(to - u.stage); u.hold = 5;
  if (u.stage >= 4 && u.site < 0) u.site = busiest(s);
  if (u.stage < 4) u.site = -1;
  const top = causes(s)[0];
  if (to >= u.stage && u.stage > 0) say(s, `${UNREST[u.stage].name}${top ? `: ${MEMORY[top.kind].text.toLowerCase()}` : ''}`, 'bad', u.site < 0 ? -1 : X(u.site), u.site < 0 ? -1 : Y(u.site));
  else say(s, `Baja la tensión: ${UNREST[u.stage].name.toLowerCase()}`, 'good');
}
function busiest(s: State): number {
  let best = at(62, 60), v = 0;
  for (let i = 0; i < s.traffic.length; i++) if (s.traffic[i] > v && s.road[i] && !s.wall[i]) { v = s.traffic[i]; best = i; }
  return best;
}
/** Where the crowd stands, nobody else gets through easily. */
export function blockade(s: State) {
  const d = D(s), u = s.unrest;
  d.block.fill(0);
  if (u.stage < 4 || u.site < 0) return;
  const x = X(u.site), y = Y(u.site), n = s.citizens.filter((c) => (c.act === 'protest' || c.act === 'riot') && Math.abs(c.x - x) + Math.abs(c.y - y) < 5).length;
  if (n >= 3) for (let v = y - 1; v <= y + 1; v++) for (let w = x - 1; w <= x + 1; w++) d.block[at(w, v)] = 1;
}

// ---------------------------------------------------------------- What you can answer

export const listenCost = (s: State) => Math.round(s.citizens.filter((c) => c.grief > 12).length * 8);
export function listen(s: State): boolean {
  const cost = listenCost(s);
  if (!cost || s.treasury < cost) return false;
  for (const c of s.citizens) if (c.grief > 12) { c.cash += 8; s.treasury -= 8; remember(s, c, 'heard'); if (c.act === 'protest' || c.act === 'riot') c.act = 'idle'; }
  s.unrest.calm = s.tick + DAY / 3;
  say(s, `Escuchas y compensas a ${cost / 8} personas`, 'good');
  society(s);
  return true;
}
/** It ends today and is paid for later: everyone sent home remembers it for a long time. */
export function disperse(s: State): number {
  let n = 0;
  for (const c of s.citizens) if (c.act === 'protest' || c.act === 'riot' || c.act === 'meet' || c.grief > 24) { remember(s, c, 'curfew'); c.act = 'idle'; c.path = []; n++; }
  // A strike ends here too; what they wanted is still owed to them.
  for (const g of s.groups) if (g.phase === 'strike') s.quiet[g.topic] = s.tick + DAY * 2;
  s.groups = s.groups.filter((g) => g.phase !== 'strike');
  s.forced = s.tick;
  s.unrest.calm = s.tick + DAY * 0.8; s.unrest.stage = Math.min(s.unrest.stage, 2); s.unrest.site = -1;
  say(s, `La guardia disuelve la protesta. ${n} personas no lo olvidarán`, 'bad');
  return n;
}

// ---------------------------------------------------------------- Health

export function health(s: State) {
  const cold = SEASONS[seasonOf(s)].cold, bad = spilled(s), ill = s.citizens.filter((c) => c.sick > 0);
  for (const c of s.citizens) {
    const home = get(s, c.home);
    c.exposure = Math.max(0, Math.min(100, c.exposure + (cold > 0 && (!home || home.power < 0.4) ? cold * 4 : -5)));
    let p = 0.0012 + (bad ? 0.006 : 0) + c.exposure * 0.00008 + (c.memory[0]?.kind === 'ration' ? 0.002 : 0);
    for (const q of ill) if (q !== c && Math.abs(q.x - c.x) + Math.abs(q.y - c.y) < 3 && zoneOf(s, q) !== 6) p += 0.004;
    if (c.sick <= 0 && next(s) < p) { c.sick = 100; float(s, c.x, c.y, 'Enferma', 'bad'); }
    if (c.sick > 0) { c.sick = Math.max(0, c.sick - 1.1); c.health -= 0.7; }
    if (c.hunger >= 100 || c.thirst >= 100) { c.health -= 1.6; if (next(s) < 0.1) remember(s, c, 'hunger'); }
    if (c.exposure > 80) c.health -= 0.8;
    if (!c.sick && c.hunger < 70 && c.thirst < 70) c.health = Math.min(100, c.health + 1.2);
    const work = get(s, c.home);
    if (work && work.power < 0.2 && next(s) < 0.05) remember(s, c, 'blackout');
    if (work && work.tier === 4 && next(s) < 0.012) remember(s, c, 'garden');
  }
}
export const beds = (s: State) => s.buildings.reduce((n, b) => n + (b.tier > 0 && b.mode !== 'quarantine' ? KIND[b.kind].beds ?? 0 : 0), 0);
