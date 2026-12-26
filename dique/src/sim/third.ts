/**
 * Three sides, and one rule: before every attack, whoever is in charge of those outside looks at your wall and at the other city's, and goes for the easier one with everyone they have.
 * When it is the other city's turn, it looks for somebody. If it trusts you, it asks you for people; if it does not, it pays them to go for you instead.
 * It remembers which one you have been, and so does whoever you have fought against.
 */
import { LESS, PLANS, went } from './brain.ts';
import { crewAt, faith, release, those, setOut, strength, weigh } from './ally.ts';
import { chief, feel, furious, losses, rethink } from './chief.ts';
import { lately, mark } from './chronicle.ts';
import { raids } from './cunning.ts';
import { DAY, type Res } from './data.ts';
import { odds, verdict, wayIn } from './defence.ts';
import { lend, recall } from './lend.ts';
import { RIVAL, ROAD, WARY, amount, known, present, pull } from './rival.ts';
import { lean } from './rules.ts';
import { say, total, type Pact, type State } from './state.ts';
import { inShort } from './tales.ts';
import { launch, threat } from './threat.ts';

/** From which attack on, how often they may turn, how much easier the other wall looks for each time running that yours has held, how many go and until when, and how long before it their guard is ready if yours have told them; what they pay for and how much each one costs; how much trust each thing is worth, how many they send back, and what the attack leaves them with. */
export const THIRD = { from: 3, every: DAY * 5, tired: 0.05, folk: 2, last: DAY * 0.35, told: DAY * 0.25, over: DAY * 1.3, calm: DAY * 3, paid: { share: 0.25, least: 2, most: 8, meals: 3 }, held: 20, tried: 10, left: 18, alone: 6, amends: 70, owe: 2, won: 1.1, lost: 0.85 };

export const past = (p: Pact) => (p.past ??= {});
/** Where their trust settles by itself, given what you have been to them. */
export const settles = (p: Pact) => { const q = p.past ?? {}; return Math.max(18, Math.min(70, 45 + 6 * ((q.aided ?? 0) + (q.warned ?? 0)) - 10 * (q.sacked ?? 0) - 8 * (q.left ?? 0))); };

// ---------------------------------------------------------------- Whose turn it is

/** As they make up their mind. True when it is not you they are coming for. */
export function turn(s: State): boolean {
  const c = chief(s), p = s.pact, r = s.rival; if (!known(s) || !p || !r || p.gone || p.call || c.ally || furious(c) || raids(s).length < THIRD.from || r.lost || s.tick < (p.rest.turn ?? 0)) return false;
  const w = weigh(s, 0); if (w.you > w.them + faith(c) + losses(s) * THIRD.tired) return false; p.rest.turn = s.tick + THIRD.every; if (p.trust < WARY && bribe(s, r, p)) return false;
  // The attack up there is fought in their own game, with their signs and their time to get ready.
  const q = PLANS[w.j], at = s.nextWave, side = q.side, list = threat().compose(Math.max(1, Math.round(strength(s, 0) * (q.how ? LESS : 1))), r, side); Object.assign(chief(r), { name: c.name, face: c.face }); rethink(r); r.omen = null; r.nextWave = s.nextWave = at + THIRD.calm;
  const ev = mark(s, 'riv:call', `${c.name} va a por ${RIVAL.name}, y piden ayuda`, 'info', lately(s, ['wave', 'held'], 6), ...ROAD); p.call = { at, list, way: wayIn(r, side, list), plan: { ...q, sure: Math.round(w.them * 100) / 100, x: w.y[w.j] }, was: r.tales.at(-1)?.id ?? 0, size: r.waveSize, ev };
  if (p.trust < WARY) p.call.no = true; else say(s, `${c.name} va a por ${RIVAL.name}. Os piden gente`, 'info', ...ROAD); return true;
}
/** They would rather it were you. It comes out of their stores. */
function bribe(s: State, r: State, p: Pact): boolean {
  const c = chief(s), q = THIRD.paid, n = Math.max(q.least, Math.min(q.most, Math.round(s.waveSize * q.share))); if (total(r, 'meals') < n * q.meals * 1.5) return false; pull(r, 'meals', n * q.meals); p.plot = n;
  mark(s, 'riv:plot', `${RIVAL.name} paga a ${c.name} para que venga a por vosotros`, 'bad', lately(s, ['riv:sack', 'riv:raid', 'riv:refused', 'riv:missed', 'riv:broken'], 20), ...ROAD); say(s, `${RIVAL.name} ha pagado a ${c.name}. Vendrán ${n} más`, 'bad', ...ROAD); return true;
}

// ---------------------------------------------------------------- What you can do about it

/** Whether their wall would hold if they knew which way it is coming. */
export const theirs = (s: State) => { const a = s.pact!.call!; return a.way ? odds(s.rival!, a.way, a.list).state : 'hold'; };
export function cannotSend(s: State): string { const a = s.pact?.call; return !a || a.no || s.tick > a.at - THIRD.last ? 'Ya no da tiempo' : a.by ? 'Ya van de camino' : s.foes.length ? 'Ahora os atacan a vosotros' : those(s, THIRD.folk).length < 2 ? 'No hay dos personas de la guardia en condiciones de ir' : ''; }
/** The answer to their call. */
export function stand(s: State, yes: boolean): string {
  const p = s.pact!, a = p.call; if (!a) return 'Ya no hace falta'; if (!yes) { if (a.no || a.by) return ''; a.no = true; p.trust = Math.max(0, p.trust - THIRD.left); past(p).left = (past(p).left ?? 0) + 1; mark(s, 'riv:no', `${RIVAL.name} se queda sola frente a ${chief(s).name}`, 'info', a.ev); return ''; }
  const no = cannotSend(s); if (no) return no; const l = setOut(s, THIRD.folk); if (!l) return 'Las puertas están cerradas y no pueden salir'; a.by = l; a.t = s.tick; mark(s, 'riv:stand', `${l.length} de la guardia van a defender ${RIVAL.name}`, 'good', a.ev, ...ROAD); say(s, `${l.length} de la guardia van a ayudar a ${RIVAL.name}`, 'good', ...ROAD); return '';
}
/** What it would take for them to take it back. */
export function amendsCost(s: State): { res: Res; n: number } | null { const r = present(s) ?? (total(s, 'meals') > 20 ? 'meals' : undefined); return r ? { res: r, n: amount(s, r, THIRD.amends) } : null; }
export function amends(s: State): string {
  const p = s.pact!, k = amendsCost(s), n = p.plot; if (!n) return 'Ya no hace falta'; if (!k) return 'No te sobra nada que les sirva'; if (s.foes.length) return 'Ya están aquí';
  pull(s, k.res, k.n, s.rival!); delete p.plot; p.trust = Math.max(p.trust, WARY + 5); if (s.omen) s.omen.list.length = Math.max(1, s.omen.list.length - n);
  mark(s, 'riv:amends', `Haces las paces con ${RIVAL.name}`, 'good', lately(s, ['riv:plot'], 3)); say(s, `${RIVAL.name} retira su dinero. Vendrán ${n} menos`, 'good', ...ROAD); return '';
}

// ---------------------------------------------------------------- Every ten ticks

export function siding(s: State) { const p = s.pact, r = s.rival; if (!p || !r) return; if (p.call) called(s, r, p, p.call); owed(s, r, p); }
const hallOf = (s: State): [number, number] => { const b = s.buildings.find((q) => q.kind === 'command') ?? s.buildings[0]; return b ? [b.x - 1, b.y + b.h] : [60, 57]; };
function called(s: State, r: State, p: Pact, a: NonNullable<Pact['call']>) {
  if (p.gone) { release(s, a.by); delete p.call; return; } if (!a.by && !a.no && s.tick > a.at - THIRD.last) stand(s, false);
  // Whoever gets to the end of the road goes on up.
  if (a.by) { const l = crewAt(s, a.by); if (l.length) { lend(s, r, l, ...hallOf(r)); a.by = a.by.filter((i) => !l.some((c) => c.id === i)); a.up = (a.up ?? 0) + l.length; } if (a.by.length && s.tick > a.at + THIRD.last) { release(s, a.by); a.by = []; } }
  // They know somebody is coming and not which way. Yours have seen it: with one of them there, the guard is at the wall when it starts.
  if (a.up && !a.told && s.tick >= a.at - THIRD.told && s.tick < a.at) { a.told = true; chief(r).plan = a.plan; r.nextWave = a.at; r.side = a.plan.side; r.omen = { at: a.at, side: a.plan.side, list: a.list, way: a.way, ...(a.plan.how && { trick: a.plan.how }) }; return; }
  if (!a.on && s.tick >= a.at && (a.told || (!r.foes.length && !r.wave))) { a.was = r.tales.at(-1)?.id ?? 0; a.on = s.tick; if (!a.told) { r.omen = null; r.nextWave = Math.max(r.nextWave, s.tick + THIRD.calm); launch(r, a.list.length, a.plan.side, a.list, a.way, a.plan.how); } return; }
  const t = r.tales.at(-1); const done = !!t && t.id !== a.was; if (!a.on ? s.tick < a.at + THIRD.over : r.foes.length || r.wave || (a.told && r.omen?.at === a.at && s.tick < a.at + THIRD.over)) return;
  const c = chief(s), got = done && went(t) > 0, up = a.up ?? 0, { back, dead } = up ? recall(s, r, ...ROAD) : { back: [], dead: [] }, ev = lately(s, ['riv:stand', 'riv:no', 'riv:call'], 4); release(s, a.by); delete p.call; r.waveSize = a.size;
  s.waveSize = Math.max(6, Math.min(40, s.waveSize * (got ? THIRD.won : THIRD.lost))); const how = done && inShort(t) ? `. ${inShort(t)}` : '';
  if (up) { past(p).aided = (past(p).aided ?? 0) + 1; p.trust = Math.min(100, p.trust + (got ? THIRD.tried : THIRD.held)); feel(s, -1); lean(s, 'silt', 2); mark(s, 'riv:aided', got ? `${c.name} entra en ${RIVAL.name}, aunque estuvisteis allí` : `${RIVAL.name} aguanta con vuestra ayuda`, got ? 'info' : 'good', ev, ...ROAD); say(s, `${got ? `Han entrado en ${RIVAL.name}, pero no olvidarán que fuisteis` : `${RIVAL.name} ha aguantado gracias a vosotros`}. ${dead.length ? `Vuelven ${back.length} de ${up}` : 'Vuelven todos'}`, got || dead.length ? 'info' : 'good', ...ROAD); }
  else { if (got) p.trust = Math.max(0, p.trust - THIRD.alone); mark(s, 'riv:alone', got ? `${c.name} entra en ${RIVAL.name}` : `${RIVAL.name} aguanta sin vosotros`, got ? 'bad' : 'info', ev, ...ROAD); say(s, `${got ? `${c.name} ha entrado en ${RIVAL.name}` : `${RIVAL.name} ha aguantado sola`}${how}`, got ? 'bad' : 'info', ...ROAD); }
}
/** Whoever was helped comes down once, when it looks bad here and not there. */
function owed(s: State, r: State, p: Pact) {
  if (p.guests !== undefined) {
    if (p.gone) { for (const c of r.lent ?? []) { const g = s.citizens.find((q) => q.guest === c.id); if (g) delete g.guest; } delete r.lent; delete p.guests; return; }
    if (s.tick < p.guests + 30 || s.foes.length || s.wave) return; const l = s.citizens.filter((c) => c.guest !== undefined); p.leave ??= s.tick;
    if (l.length && l.some((c) => Math.hypot(c.x - ROAD[0], c.y - ROAD[1]) > 4) && s.tick < p.leave + DAY * 0.5) return;
    const { dead } = recall(r, s, ...hallOf(r)); delete p.guests; delete p.leave; if (dead.length) p.trust = Math.max(0, p.trust - 5 * dead.length); mark(s, 'riv:home', dead.length ? `Los de ${RIVAL.name} se vuelven sin ${dead.map((c) => c.name).join(' ni ')}` : `Los de ${RIVAL.name} se vuelven a casa`, dead.length ? 'bad' : 'good', lately(s, ['riv:came'], 3), ...ROAD); return;
  }
  const o = s.omen, q = past(p); if (!o || p.gone || (q.aided ?? 0) <= (q.repaid ?? 0) || o.at - s.tick > DAY * 0.7 || o.at - s.tick < DAY * 0.25 || r.foes.length || (verdict(s)?.plan.state ?? 'hold') === 'hold' || (verdict(r)?.plan.state ?? 'hold') !== 'hold') return;
  const l = those(r, THIRD.owe); if (!l.length) return; q.repaid = (q.repaid ?? 0) + 1; lend(r, s, l, ...ROAD); p.guests = o.at;
  mark(s, 'riv:came', `${RIVAL.name} manda a ${l.map((c) => c.name).join(' y ')} a vuestro muro`, 'good', lately(s, ['riv:aided'], 30), ...ROAD); say(s, `${RIVAL.name} os devuelve el favor: ${l.length === 1 ? 'viene una persona' : `vienen ${l.length}`} a defender el muro`, 'good', ...ROAD);
}
