/**
 * Laws, ways of deciding and currents are data (src/data/*.json). Here is the only code that reads them.
 * Each one turns a few knobs. A knob is a number the rest of the simulation multiplies by, and 1 changes nothing.
 * To add a law: one more entry in laws.json. To add a knob: its line in KNOBS and one `rule(s, 'knob')` where it matters.
 */
import CHARTER from '../data/charters.json' with { type: 'json' };
import CURRENT from '../data/currents.json' with { type: 'json' };
import LAW from '../data/laws.json' with { type: 'json' };
import { KIND, MEMORY, type Kind, type MemoryKind } from './data.ts';
import { get, type Citizen, type State } from './state.ts';

/** What can be turned, how it is called and whether more of it is good news. */
export const KNOBS = {
  farm: { name: 'Huerto', up: true }, water: { name: 'Agua', up: true }, industry: { name: 'Industria', up: true }, build: { name: 'Obras', up: true }, haul: { name: 'Acarreo', up: true }, barge: { name: 'Barcazas', up: true },
  bio: { name: 'Verde', up: true }, growth: { name: 'Gente nueva', up: true }, homes: { name: 'Luz que gastan las casas', up: false }, tired: { name: 'Cansancio', up: false }, price: { name: 'Precios', up: false },
  fever: { name: 'Contagios', up: false }, attract: { name: 'Tamaño de los ataques', up: false }, talk: { name: 'Rumores', up: null },
} as const;
export type Knob = keyof typeof KNOBS;
export type Mods = Partial<Record<Knob, number>>;
export interface Law { id: string; group: string; name: string; text: string; upkeep: number; mods: Mods; likes: Record<string, number>; /** How people get round it. */ loophole: string }
export interface Charter { id: string; name: string; text: string; votes: 'all' | 'none' | string[]; hours: number; settle: number; cost: number; comply: number; max: number; mods: Mods; sours: Record<string, number>; daily?: MemoryKind }
export type Wish = 'wall' | 'green' | 'light' | 'wage' | 'cap';
export interface Current { id: string; name: string; color: string; text: string; kinds: Kind[]; jobs: Citizen['job'][]; wish: { what: Wish; good: number; text: string }; love: { text: string; mods: Mods }; hate: { text: string; mods: Mods } }
export const LAWS = LAW as unknown as Law[], CHARTERS = CHARTER as unknown as Charter[], CURRENTS = CURRENT as unknown as Current[];
export const lawOf = (id: string) => LAWS.find((l) => l.id === id)!, currentOf = (id: string) => CURRENTS.find((c) => c.id === id)!;
export const charter = (s: State) => CHARTERS.find((c) => c.id === s.charter) ?? CHARTERS[0];
export const active = (s: State, id: string) => s.laws.some((l) => l.id === id);

/** What is wrong with the data, in plain words. The build and the tests stop if there is anything. */
export function faults(laws = LAWS, charters = CHARTERS, currents = CURRENTS): string[] {
  const l: string[] = [], who = new Set(currents.map((c) => c.id)), ids = new Set<string>();
  const mods = (at: string, m: Mods | undefined) => { for (const [k, v] of Object.entries(m ?? {})) { if (!(k in KNOBS)) l.push(`${at}: no existe el mando «${k}»`); if (typeof v !== 'number' || !(v > 0 && v <= 3)) l.push(`${at}: «${k}» tiene que ir de 0 a 3`); } };
  const side = (at: string, m: object) => { for (const k of Object.keys(m)) if (!who.has(k)) l.push(`${at}: no existe la corriente «${k}»`); };
  for (const q of [...laws, ...charters, ...currents]) { if (ids.has(q.id)) l.push(`${q.id}: repetido`); ids.add(q.id); if (!q.name || !q.text) l.push(`${q.id}: le falta el nombre o el texto`); }
  for (const q of laws) { mods(q.id, q.mods); side(q.id, q.likes); if (!Object.keys(q.mods).length) l.push(`${q.id}: no cambia nada`); if (!(q.upkeep >= 0)) l.push(`${q.id}: coste raro`); if (!q.loophole) l.push(`${q.id}: le falta la trampa`); }
  for (const q of charters) { mods(q.id, q.mods); side(q.id, q.sours); if (Array.isArray(q.votes)) side(q.id, Object.fromEntries(q.votes.map((v) => [v, 1]))); if (q.daily && !(q.daily in MEMORY)) l.push(`${q.id}: no existe el recuerdo «${q.daily}»`); }
  for (const q of currents) { mods(q.id, q.love.mods); mods(q.id, q.hate.mods); for (const k of q.kinds) if (!(k in KIND)) l.push(`${q.id}: no existe el edificio «${k}»`); }
  return l;
}

/** Changes what a current thinks of you. */
export const lean = (s: State, id: string, n: number) => { s.trust[id] = Math.max(0, Math.min(100, trust(s, id) + n)); };
/** Which current someone leans to: the one of their work. Whoever has no trade of their own leans to one by temper. */
export function leans(s: State, c: Citizen): string {
  const k = c.job === 'work' ? get(s, c.work)?.kind : undefined;
  return (CURRENTS.find((q) => (k ? q.kinds.includes(k) : q.jobs.includes(c.job))) ?? CURRENTS[c.id % CURRENTS.length]).id;
}
export const trust = (s: State, id: string) => s.trust[id] ?? 55;
/** «Los Cimentadores se plantan», «Coro Verde se planta». */
export const agree = (c: Current, one: string, many: string) => `${c.name} ${c.name.startsWith('Los ') ? many : one}`;
export const LOVE = 70, HATE = 30;
/** Which part of the city each current is, from 0 to 1. */
export function shares(s: State): Record<string, number> {
  const n: Record<string, number> = Object.fromEntries(CURRENTS.map((c) => [c.id, 0]));
  for (const c of s.citizens) n[leans(s, c)] += 1 / Math.max(1, s.citizens.length);
  return n;
}
/** How far a law is really obeyed: support, guards, how it was passed, and how many are against it. */
export function comply(s: State, l: Law, part = shares(s)): number {
  const against = Object.keys(l.likes).reduce((n, k) => n + (l.likes[k] < 0 ? part[k] ?? 0 : 0), 0);
  return Math.max(0.15, Math.min(1, 0.3 + s.legitimacy / 200 + 0.15 * Math.min(1, s.crew.guard / 4) + charter(s).comply - 0.35 * against));
}

/** Every knob at once, worked out once a tick. Never saved: it always comes out the same from the state. */
const seen = new WeakMap<State, { t: number; m: Record<Knob, number> }>();
export const stale = (s: State) => { seen.delete(s); };
export function knobs(s: State): Record<Knob, number> {
  const old = seen.get(s); if (old?.t === s.tick) return old.m;
  const m = Object.fromEntries(Object.keys(KNOBS).map((k) => [k, 1])) as Record<Knob, number>, turn = (q: Mods, how = 1) => { for (const k of Object.keys(q) as Knob[]) m[k] *= 1 + (q[k]! - 1) * how; };
  turn(charter(s).mods);
  const part = shares(s);
  for (const l of s.laws) { const q = lawOf(l.id); if (q) turn(q.mods, comply(s, q, part)); }
  for (const c of CURRENTS) { const v = trust(s, c.id); if (v >= LOVE) turn(c.love.mods); else if (v <= HATE) turn(c.hate.mods); }
  seen.set(s, { t: s.tick, m }); return m;
}
export const rule = (s: State, k: Knob): number => knobs(s)[k];
