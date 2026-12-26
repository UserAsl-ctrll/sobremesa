/**
 * Who is in charge of those outside. The network in brain.ts says how likely each plan is to go well; here is what somebody with a temper does with that:
 * attack where it looks best, ask for food instead, pretend to be surer than they are, offer peace when tired of losing, or get even.
 */
import { PLANS, guess, learn, look, reasons, went, type Sense } from './brain.ts';
import { lately, mark } from './chronicle.ts';
import { raids } from './cunning.ts';
import { DAY, type Bag } from './data.ts';
import { next } from './rng.ts';
import { lean } from './rules.ts';
import { afford, pay, say, type Chief, type State, type Tale } from './state.ts';
import { stock } from './camp.ts';
import { pledge, proposes } from './ally.ts';
import { EARLY } from './wild.ts';

/** When they make up their mind: before the first signs, so that whoever warns of it already knows. */
export const MUSTER = DAY * 1.25;
/** How much is left to chance: a lot in the first attacks and little once they know the city. From which attack on they bring something, and from which one they talk. */
export const HEAD = { green: 0.3, less: 0.05, least: 0.05, tricks: 2, talks: 2 };
/** From what chance on they mean what they say, how many lost in a row make them want peace, what they ask for, how long they stay away and how much each thing weighs on their mood. */
export const TEMPER = { sure: 0.32, weary: 2, toll: { base: 12, each: 1.4, more: 0.3 }, calm: DAY * 3, back: DAY * 1.5, grown: 1.12, fed: 1.08, furious: -2, cools: 0.3, burnt: -5, robbed: -1, caught: -0.5, paid: 1.5, refused: -0.5, dealt: 2, even: 2 };
const NAMES = ['Ortiga', 'Zarza', 'Tizón', 'Grajo', 'Brea', 'Cardo', 'Hollín', 'Liquen', 'Yesca', 'Cizaña', 'Rescoldo', 'Óxido'];

/** The first time anybody asks, there is one. */
export const chief = (s: State): Chief => (s.chief ??= { name: NAMES[Math.abs(s.seed) % NAMES.length], face: Math.abs(s.seed * 31 + 7) % 997, mood: 0, own: [] });
export const furious = (c: Chief) => c.mood <= TEMPER.furious;
/** What has been done to them, for better or worse. */
export function feel(s: State, n: number) { const c = chief(s); c.mood = Math.round(Math.max(-3, Math.min(3, c.mood + n)) * 100) / 100; }
/** What was planned is no longer worth anything. */
export const rethink = (s: State) => { if (s.chief) { delete s.chief.plan; delete s.chief.ask; } if (s.pact) delete s.pact.plot; };
/** How many in a row have gone badly for them. */
export const losses = (s: State) => { let n = 0; for (const t of raids(s).reverse()) { if (went(t)) break; n++; } return n; };

/** For training and for tests: the plan somebody else makes. */
export const HAND: { plan?: (s: State, x: number[][]) => number } = {};
/** They weigh up the nine plans and keep one. */
export function muster(s: State, size: (s: State, side: number) => number) {
  const c = chief(s); if (c.plan) return; const x = look(s, (side) => size(s, side)), n = raids(s).length, loose = furious(c) ? 0 : Math.max(HEAD.least, HEAD.green - n * HEAD.less);
  // Never three times running by the same side: whoever defends would only have to look one way.
  const two = raids(s).slice(-2), worn = two.length > 1 && two[0].side === two[1].side ? two[0].side : -1;
  let k = 0, top = -9; PLANS.forEach((p, j) => { const v = guess(p, x[j], c.own) + loose * next(s); if ((!p.how || n >= HEAD.tricks) && p.side !== worn && v > top) { top = v; k = j; } });
  if (HAND.plan) k = HAND.plan(s, x);
  c.plan = { ...PLANS[k], sure: Math.round(guess(PLANS[k], x[k], c.own) * 100) / 100, x: x[k], why: because(x, k) }; s.side = PLANS[k].side;
}
/** What most decided it, as long as it can be said and it is true. */
export function because(all: number[][], k: number): Sense | undefined {
  const less: Sense[] = ['wall', 'towers', 'tired', 'same'], more: Sense[] = ['hole', 'luck', 'many', 'plates', 'smoke'];
  return reasons(all, k).find(([name, v, gap]) => v > 0.01 && ((less.includes(name) && gap < 0) || (more.includes(name) && gap > 0)))?.[0];
}
/** Once the signs show: whether they would rather have something in exchange. Never twice running. */
export function demand(s: State) {
  const c = chief(s), p = c.plan, n = raids(s).length; if (!p || !s.omen || n < HEAD.talks || furious(c) || s.camp?.go) return;
  const until = s.nextWave - EARLY, ally = proposes(s); if (until - s.tick < DAY * 0.3 || (!ally && (c.asked === n - 1 || c.asked === n))) return; c.asked = n;
  if (ally) { c.ask = { kind: 'ally', bag: {}, until }; mark(s, 'ask', `${c.name} propone una alianza`, 'info'); say(s, `${c.name} os propone algo`, 'info', 62, 60); return; }
  if (p.sure < TEMPER.sure && losses(s) >= TEMPER.weary && next(s) < 0.5) { const k = Math.min(30, s.waveSize); c.ask = { kind: 'peace', bag: { scrap: Math.round(10 + k), parts: 3, ammo: Math.round(4 + k / 3) }, until }; }
  else c.ask = { kind: 'toll', bag: { meals: Math.round((TEMPER.toll.base + s.waveSize * TEMPER.toll.each) * (1 + TEMPER.toll.more * (c.paid ?? 0))) }, until, ...(p.sure < TEMPER.sure && { bluff: true }) };
  mark(s, 'ask', c.ask.kind === 'peace' ? `${c.name} ofrece unos días de paz` : `${c.name} pide comida a cambio de no venir`, 'info'); say(s, c.ask.kind === 'peace' ? `${c.name} quiere hablar` : `${c.name} exige comida`, 'info', 62, 60);
}
export function cannotAnswer(s: State, yes: boolean): string { const a = s.chief?.ask; return !a ? 'Ya no espera respuesta' : yes && a.kind === 'toll' ? afford(s, a.bag) : ''; }
/** The ones who were on their way turn round, and come back after a while. */
function away(s: State, n: number) { s.omen = null; s.nextWave += n; rethink(s); for (const c of s.citizens) if (c.act === 'hunt') { c.act = 'idle'; c.path = []; } }
export function answer(s: State, yes: boolean): string {
  const no = cannotAnswer(s, yes); if (no) return no; const c = chief(s), a = c.ask!, ev = lately(s, ['ask'], 1); delete c.ask;
  if (yes && a.kind === 'toll') { pay(s, a.bag as Bag); c.paid = (c.paid ?? 0) + 1; s.waveSize = Math.min(40, s.waveSize * TEMPER.fed); feel(s, TEMPER.paid); lean(s, 'silt', -3); away(s, TEMPER.calm); mark(s, 'paid', `Se paga a ${c.name} y no vienen`, 'info', ev); say(s, `${c.name} cobra y se da la vuelta`, 'good', 62, 60); }
  else if (yes && a.kind === 'ally') { away(s, 0); pledge(s, ev); }
  else if (yes) { c.peace = (c.peace ?? 0) + 1; stock(s, a.bag); s.waveSize = Math.min(40, s.waveSize * TEMPER.grown); feel(s, 1); away(s, TEMPER.calm); mark(s, 'peace', `Tres días de paz con ${c.name}`, 'good', ev); say(s, `${c.name} deja lo prometido y se va`, 'good', 62, 60); }
  else {
    feel(s, TEMPER.refused); lean(s, 'silt', 2);
    // Whoever was only pretending has no wish to find out.
    if (a.bluff) { away(s, TEMPER.back); c.bluffs = (c.bluffs ?? 0) + 1; mark(s, 'bluff', `${c.name} iba de farol y se da la vuelta`, 'good', ev); say(s, `${c.name} iba de farol. Se dan la vuelta`, 'good', 62, 60); }
    else say(s, a.kind !== 'toll' ? `${c.name} no lo olvidará` : `${c.name} va en serio. Vienen`, 'bad', 62, 60);
  }
  return '';
}
/** Every ten ticks: whoever does not answer has said no, and tempers cool. */
export function brood(s: State) {
  const c = chief(s); if (c.ask && (!s.omen || s.foes.length)) delete c.ask; if (c.ask && s.tick >= c.ask.until) answer(s, false);
  if (s.tick % DAY === 0 && c.mood) { const n = Math.min(Math.abs(c.mood), TEMPER.cools); feel(s, c.mood > 0 ? -n : n); }
}
/** They set out. */
export function march(s: State) { const c = chief(s); if (furious(c)) mark(s, 'revenge', `${c.name} viene a vengarse`, 'bad', lately(s, ['raid', 'steal'], 9)); c.last = c.plan; rethink(s); }
/** It is over: they take note of how it went, and whoever came to get even has done so. */
export function lived(s: State, t: Tale) {
  const c = chief(s), p = c.last; delete c.last; if (furious(c)) feel(s, TEMPER.even); if (!p || t.side !== p.side) return;
  // Without what they meant to bring, it is as if they had not chosen it.
  if (p.how && !t.trick) { delete p.how; p.x[9] = p.x[10] = 0; } c.own = learn(c.own, p, p.x, went(t));
}
