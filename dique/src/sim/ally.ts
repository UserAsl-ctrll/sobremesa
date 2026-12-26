/**
 * An alliance with whoever is in charge of those outside, against the city upriver. Both assaults are real ones: the one up there is fought in its own game,
 * and if they turn on you, what comes is the attack they have planned. There is no dice in whether they do: the network looks at your wall without
 * those who are leaving and at the other city's, and they go for the easier of the two. What they owe you only tips it a little.
 */
import { heap } from './agents.ts';
import { LESS, PLANS, chance, guess, look, went } from './brain.ts';
import { dist } from './breach.ts';
import { stock } from './camp.ts';
import { TEMPER, because, chief, feel, furious } from './chief.ts';
import { lately, mark } from './chronicle.ts';
import { peek } from './cunning.ts';
import { DAY, type Bag } from './data.ts';
import { wayIn } from './defence.ts';
import { cost, route } from './path.ts';
import { RIVAL, ROAD, known, sack } from './rival.ts';
import { lean } from './rules.ts';
import { D, X, Y, at, float, say, type Ally, type Chief, type Citizen, type State } from './state.ts';
import { grit } from './tales.ts';
import { crowd, launch } from './threat.ts';
import { willing } from './ties.ts';
import { LEAD } from './wild.ts';

/** How many deals before they propose it, how long until you leave and how many can go, how much each one adds, how many more they bring when they go up there alone, how much easier you have to look for them to turn on you,
 * how long they wait for each other and for the gates to open, how soon they are at your wall if they do, and what comes of each way it can end. */
export const ALLY = { after: 1, ready: DAY * 2, folk: [2, 3, 4], each: 2, all: 1.5, faith: { base: -0.03, mood: 0.06, joint: 0.06 }, wait: 240, late: DAY * 0.4, over: DAY * 1.2, soon: DAY * 0.3, dam: DAY * 4, trust: 35, sold: 22, less: 0.7, hurt: 12, calm: DAY * 3, back: DAY * 2, won: 1.1, lost: 0.8 };

const past = (c: Chief) => (c.past ??= {});
/** What has been agreed and kept. What has been stolen or burnt already weighs on their mood, and that passes. */
const deals = (s: State, c: Chief) => (c.paid ?? 0) + (c.peace ?? 0) + (s.wild.gone?.deal ?? 0);
/** Whoever has kept their word a few times, and has never sold them, is worth asking. */
export function proposes(s: State): boolean {
  const c = chief(s), p = past(c); return known(s) && !s.pact!.gone && !s.pact!.call && !c.ally && !furious(c) && c.mood >= 0 && !p.broke && !p.sold && deals(s, c) >= ALLY.after + (p.joint ?? 0) && s.citizens.length >= 14;
}
export function pledge(s: State, ev: number) {
  const c = chief(s); c.ally = { at: s.tick + ALLY.ready, n: 3 }; s.nextWave = Math.max(s.nextWave, c.ally.at + ALLY.calm); feel(s, 0.5); lean(s, 'silt', -3);
  mark(s, 'ally', `Alianza con ${c.name} contra ${RIVAL.name}`, 'info', ev); say(s, `${c.name} y vosotros, contra ${RIVAL.name}. Salís en dos días`, 'info', ...ROAD);
}

// ---------------------------------------------------------------- What they make of each wall

export interface Scales { /** The chance they give themselves against you without those who leave, and against the other city with them. */ you: number; them: number; k: number; j: number; x: number[][]; y: number[][] }
/** How many go for the other city: theirs, and what yours are worth. On their own they leave nobody behind. */
export const strength = (s: State, n = chief(s).ally?.n ?? 3) => Math.min(40, Math.round(n ? s.waveSize + n * ALLY.each : s.waveSize * ALLY.all));
const top = (l: number[]) => l.reduce((b, v, k) => (v > l[b] ? k : b), 0);
const weighed = new WeakMap<State, { key: string; w: Scales }>();
/** The panel asks at every turn, so the answer is kept for a while. */
export function weigh(s: State, n = chief(s).ally?.n ?? 3): Scales {
  const key = `${n}|${s.tick >> 5}|${D(s).version}|${s.crew.guard}|${s.waveSize}`, old = weighed.get(s); if (old?.key === key) return old.w;
  const c = chief(s), x = look(s, (side) => crowd(s, side), n), y = look(s.rival!, () => strength(s, n)), you = x.map((v, k) => guess(PLANS[k], v, c.own)), them = y.map((v) => chance(v)), k = top(you), j = top(them), w = { you: you[k], them: them[j], k, j, x, y }; weighed.set(s, { key, w }); return w;
}
export const faith = (c: Chief) => ALLY.faith.base + c.mood * ALLY.faith.mood + (past(c).joint ?? 0) * ALLY.faith.joint;
/** Whether they would turn on you as things are. */
export const tempted = (s: State, w = weigh(s)) => w.you > w.them + faith(chief(s));
/** They make up their mind once, a while before leaving, and somebody of theirs comes closer to look. */
function decide(s: State, a: Ally) {
  const c = chief(s), w = weigh(s, a.n), p = PLANS[w.k]; a.set = true; if (tempted(s, w)) a.plan = { ...p, sure: Math.round(w.you * 100) / 100, x: w.x[w.k], why: because(w.x, w.k) };
  const i = peek(s, wayIn(s, p.side, ['ram', 'scav'])); if (i >= 0) a.eye = { i, by: [] }; say(s, `${c.name} ya ha decidido si cumplirá`, 'info', ...ROAD);
}

// ---------------------------------------------------------------- What you can do meanwhile

export function crew(s: State, n: number): string { const a = s.chief?.ally; if (!a || a.set) return 'Ya está decidido'; a.n = Math.max(ALLY.folk[0], Math.min(ALLY.folk.at(-1)!, n)); return ''; }
/** The guard stays at home and out of sight. Only when it is known that they are not to be trusted. */
export function feign(s: State): string { const a = s.chief?.ally; if (!a?.plan || !a.known || a.by) return 'Ya no hace falta'; a.feign = true; return ''; }
export const cannotLeave = (s: State) => (!s.chief?.ally ? 'Ya no hay alianza' : s.chief.ally.by ? 'Ya van de camino' : '');
/** The other city hears of it, and is waiting for them. */
export function inform(s: State): string {
  const no = cannotLeave(s); if (no) return no; const c = chief(s), p = s.pact!; delete c.ally; past(c).sold = 1; feel(s, -6); s.waveSize = Math.max(6, s.waveSize * ALLY.less); s.nextWave = s.tick + ALLY.back; p.trust = Math.min(100, p.trust + ALLY.sold); (p.past ??= {}).warned = (p.past.warned ?? 0) + 1; lean(s, 'silt', 3);
  mark(s, 'sold', `Avisáis a ${RIVAL.name} de lo que prepara ${c.name}`, 'info', lately(s, ['ally'], 4)); say(s, `${RIVAL.name} los espera. ${c.name} no os lo perdonará`, 'info', ...ROAD); return '';
}
export function quit(s: State): string {
  const no = cannotLeave(s); if (no) return no; const c = chief(s); delete c.ally; feel(s, -1); s.nextWave = s.tick + ALLY.back; mark(s, 'quit', `Dejáis a ${c.name} sin alianza`, 'info', lately(s, ['ally'], 4)); say(s, `Se acabó la alianza con ${c.name}`, 'info', ...ROAD); return '';
}

// ---------------------------------------------------------------- The day

/** The best of the guard who can walk that far. */
export const those = (s: State, n: number) => s.citizens.filter((c) => c.job === 'guard' && willing(s, c) && !c.aboard && c.sick <= 0 && c.health > 45 && c.act !== 'hunt' && c.act !== 'camp').sort((a, b) => grit(b) - grit(a) || a.fatigue - b.fatigue || a.id - b.id).slice(0, n);
const spots: [number, number][] = [[1, 2], [0, 2], [2, 1], [-1, 2]];
/** Where each one of those who go waits. */
export function meeting(s: State, c: Citizen): number {
  if (c.guest !== undefined) return s.pact?.leave === undefined ? -1 : at(...ROAD); const k = (s.chief?.ally?.by ?? s.pact?.call?.by)?.indexOf(c.id) ?? -1; if (k < 0 || c.thirst > 88) return -1; const [u, v] = spots[k % spots.length], i = at(ROAD[0] + u, ROAD[1] + v); return cost(s, i, 'person') < Infinity ? i : at(...ROAD);
}
export function release(s: State, by: number[] = []) { for (const c of s.citizens) if (by.includes(c.id) && c.act === 'camp') { c.act = 'idle'; c.path = []; c.wait = 0; } }
function home(s: State, a: Ally) { delete chief(s).ally; release(s, a.by); }
/** Those of them who are already at the end of the road. */
export const crewAt = (s: State, by: number[]) => s.citizens.filter((q) => by.includes(q.id) && q.act === 'camp' && dist(at(...ROAD), q.x, q.y) < 4);
/** The best of the guard drop what they are doing and take the road north. Nothing when fewer than two can, or there is no way out. */
export function setOut(s: State, n: number): number[] | null {
  const l = those(s, n), b = s.buildings.find((q) => q.kind === 'command'); if (l.length < 2 || !b || s.shut || !route(s, b.x - 1, b.y + b.h, ...ROAD, 1, 1)) return null;
  for (const c of l) { c.thirst = Math.min(c.thirst, 10); c.hunger = Math.min(c.hunger, 10); if (c.carry) { heap(s, Math.round(c.x), Math.round(c.y), { [c.carry.res]: c.carry.n }); c.carry = null; } c.act = 'camp'; c.path = []; c.task = null; c.wait = 0; } return l.map((c) => c.id);
}
function leave(s: State, a: Ally): boolean {
  const l = setOut(s, a.n); if (!l) return false; a.by = l; a.t = s.tick;
  say(s, `${l.length} de la guardia salen a encontrarse con ${chief(s).name}`, 'info', ...ROAD); return true;
}
/** Nobody is at the meeting place: they are on their way to your wall. */
function betray(s: State, a: Ally) {
  const c = chief(s), p = a.plan!; home(s, a); past(c).broke = s.tick; c.plan = { ...p, ...(a.known && { known: true as const }) }; delete c.ask; delete s.wild.truce; s.side = p.side; s.omen = null; s.nextWave = s.tick + ALLY.soon;
  mark(s, 'broke', a.feign ? `${c.name} viene creyendo que vuestra guardia está lejos` : `${c.name} rompe la alianza y viene a por vosotros`, 'bad', lately(s, ['ally'], 4), ...ROAD); say(s, a.feign ? `${c.name} ha picado. Vienen, y la guardia está en casa` : `${c.name} os traiciona. Vienen con parte de la guardia fuera`, a.feign ? 'good' : 'bad', 62, 60);
}
/** Together, up the river. From here on it is the other city that has to hold. */
function assault(s: State, a: Ally) {
  const c = chief(s), r = s.rival!, p = s.pact!, w = weigh(s, a.n), q = PLANS[w.j], n = strength(s, a.n); a.was = r.tales.at(-1)?.id ?? 0; a.size = r.waveSize; Object.assign(chief(r), { name: c.name, face: c.face });
  p.trust = Math.max(0, p.trust - ALLY.trust); (p.past ??= {}).sacked = (p.past.sacked ?? 0) + 1; p.deals = []; p.ask = null; launch(r, Math.max(1, Math.round(n * (q.how ? LESS : 1))), q.side, undefined, undefined, q.how); a.fight = s.tick;
  mark(s, 'riv:sack', `${c.name} y tu gente asaltan ${RIVAL.name}`, 'info', lately(s, ['ally'], 4), ...ROAD); say(s, `Empieza el asalto a ${RIVAL.name}`, 'info', ...ROAD);
}
function over(s: State, a: Ally) {
  const c = chief(s), r = s.rival!, gone = s.pact!.gone, t = r.tales.at(-1), won = gone || (!!t && t.id !== a.was && went(t) > 0), l = s.citizens.filter((q) => a.by!.includes(q.id)), hurt = ALLY.hurt * (won ? 1 : 2), ev = lately(s, ['riv:sack'], 3); r.waveSize = a.size!; home(s, a);
  for (const q of l) { q.health = Math.max(5, q.health - hurt); float(s, q.x, q.y, `−${hurt}`, 'bad'); } s.nextWave = Math.max(s.nextWave, s.tick + ALLY.calm);
  if (won) {
    const bag: Bag = sack(s); stock(s, bag); s.pact!.rest.dam = s.tick + ALLY.dam; s.pact!.held = false; s.pass = 1; past(c).joint = (past(c).joint ?? 0) + 1; feel(s, 1); s.waveSize = Math.min(40, s.waveSize * ALLY.won);
    mark(s, 'joint', `Entran en ${RIVAL.name} con ${c.name}: botín a medias y la presa abierta`, 'good', ev, ...ROAD); say(s, `Han entrado en ${RIVAL.name}. ${c.name} cumple: la mitad es vuestra`, 'good', ...ROAD);
  } else { feel(s, TEMPER.refused); s.waveSize = Math.max(6, s.waveSize * ALLY.lost); mark(s, 'joint', `${RIVAL.name} aguanta el asalto`, 'bad', ev, ...ROAD); say(s, `${RIVAL.name} ha aguantado. Vuelven con heridas y sin nada`, 'bad', ...ROAD); }
}
/** Every ten ticks. */
export function allying(s: State) {
  const c = s.chief, a = c?.ally; if (!a) return; const r = s.rival;
  if (a.fight) { if (!r || s.pact!.gone || (!r.foes.length && !r.wave)) over(s, a); return; }
  const off = (why: string) => { home(s, a); s.nextWave = Math.max(s.tick + ALLY.back, Math.min(s.nextWave, s.tick + ALLY.calm)); say(s, why, 'info', ...ROAD); };
  if (!r || s.pact!.gone) return off(`En ${RIVAL.name} ya no queda nada que asaltar`);
  if (!a.set && s.tick >= a.at - LEAD) decide(s, a);
  if (s.tick < a.at) return;
  if (!a.by) { if (s.foes.length) return; if (a.feign) return betray(s, a); if (!leave(s, a) && s.tick > a.at + ALLY.late) off('No ha podido salir nadie. Se acabó la alianza'); return; }
  const all = s.citizens.filter((q) => a.by!.includes(q.id)), l = crewAt(s, a.by); if (!all.length || s.tick - a.t! > ALLY.over) return off(`No han llegado a encontrarse con ${c!.name}`);
  if (l.length) a.near ??= s.tick; if (!l.length || (l.length < all.length && s.tick - a.near! < ALLY.wait)) return;
  if (a.plan) betray(s, a); else if (!r.foes.length && !r.wave) assault(s, a);
}
