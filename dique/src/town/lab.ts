/**
 * El cuaderno de la ciudad: qué se ha roto, qué sabes y si lo que propones funciona.
 * La respuesta no la juzga nadie de oídas. Se monta el circuito que has dicho, se resuelve, y se compara con lo que pedía el problema.
 * Si falta un dato, no se adivina: se pide. Si falla, se dice con qué número y por qué.
 */
import { solve, type Part, type Run } from './circuit.ts';
import { CARD, CARDS, TRIAL, guesses, pickTrial, reading, tidy, type Case, type Goal, type Slot } from './book.ts';
import { next } from './rng.ts';
import { buy, dayOf, earn, get, say, type City, type Lot } from './city.ts';

/** Un problema abierto: de qué reto, con qué números, cuántas veces se ha intentado y qué avería arregla. */
export interface Open {
  trial: string;
  seed: number;
  tries: number;
  tip: boolean;
  /** El edificio parado, o 0 si es un problema de práctica. */
  lot: number;
  day: number;
}
export interface Lab {
  open: Open[];
  /** Ficha → veces resuelta a la primera y sin pista. Con tres, se da por sabida. */
  got: Record<string, number>;
  /** Ficha → veces fallada. Lo que más fallas es lo que más vuelve. */
  flop: Record<string, number>;
  seen: string[];
}
export const SABE = 3;
export const freshLab = (): Lab => ({ open: [], got: {}, flop: {}, seen: [] });
export const master = (l: Lab, card: string) => (l.got[card] ?? 0) >= SABE;
export const learned = (l: Lab) => CARDS.filter((k) => master(l, k));
/** Al nivel 1 se pasa sabiendo cuatro conceptos del 0: lo justo para que el resto tenga sentido. */
export const level = (l: Lab) => (learned(l).filter((k) => CARD[k].lv === 0).length >= 4 ? 1 : 0);
export const caseOf = (o: Open): Case => TRIAL[o.trial].make(o.seed);

// ---------------------------------------------------------------- Corregir
export type Status = 'falta' | 'mal' | 'bien';
export interface Mark {
  status: Status;
  /** Lo que ha salido, en una línea cada cosa: el número medido, el que pedía y el porqué. */
  why: string[];
  run: Run | null;
  parts: Part[];
}
const n2 = (v: number, unit: string) => `${String(tidy(v)).replace('.', ',')} ${unit}`.trim();

/** Las opciones que se le ofrecen al jugador para una predicción, sacadas de resolver el circuito bien montado. */
export function options(cs: Case, s: Slot, pick: Record<string, number> = {}): { v: number; name: string }[] {
  if (s.opts) return s.opts;
  const run = solve(cs.wire({ ...cs.key, ...pick }));
  return guesses(reading(run, s), cs.trial.length + s.id.length);
}
const limit = (g: Goal, pick: Record<string, number>): number => (g.k === 'e' && g.room ? (pick[g.room.slot] ?? 0) * g.room.k : (g.k === 'e' ? g.max : undefined) ?? 0);

/** Corrige un intento. No admite respuestas a medias ni aproximadas: o están los datos y salen los números, o no. */
export function grade(cs: Case, pick: Record<string, number>): Mark {
  const miss = cs.slots.filter((s) => !Number.isFinite(pick[s.id]));
  if (miss.length) return { status: 'falta', why: miss.map((s) => `Falta por decidir: ${s.name.toLowerCase()}`), run: null, parts: [] };

  const parts = cs.wire(pick), run = solve(parts), why: string[] = [];
  for (const f of run.fault) why.push(`${f.text}: ${n2(f.got, f.unit)}, y el límite son ${n2(f.limit, f.unit)}`);

  for (const g of cs.goals) {
    if (g.k === 'safe') continue;
    const f = run.flow[g.part];
    if (!f) { why.push(`No hay ${g.part} en el montaje`); continue; }
    const got = g.k === 'e' ? Math.abs(f.p) * g.h : g.k === 'i' ? Math.abs(f.i) : g.k === 'v' ? Math.abs(f.v) : Math.abs(f.p);
    const unit = g.k === 'e' ? 'Wh' : g.k === 'i' ? 'A' : g.k === 'v' ? 'V' : 'W';
    if (g.k === 'e') { const max = limit(g, pick); if (got > max * 1.001) why.push(`${g.name}: salen ${n2(got, unit)} y caben ${n2(max, unit)}`); continue; }
    if (g.min !== undefined && got < g.min * 0.999) why.push(`${g.name}: solo hay ${n2(got, unit)}`);
    if (g.max !== undefined && got > g.max * 1.001) why.push(`${g.name}: hay ${n2(got, unit)}`);
  }

  for (const s of cs.slots) {
    if (!s.of) continue;
    const real = reading(run, s), said = pick[s.id], tol = s.tol ?? 0.05;
    if (Math.abs(said - real) > Math.max(real * tol, 1e-9)) why.push(`${s.name}: dijiste ${n2(said, s.unit)} y salen ${n2(real, s.unit)}`);
  }
  return { status: why.length ? 'mal' : 'bien', why, run, parts };
}

// ---------------------------------------------------------------- Lo que pasa en la ciudad
/** Lo que puede pararse, y lo que se nota cuando se para. */
const BREAKS: Record<string, string> = { pump: 'La bomba del río se ha parado', solar: 'Las placas han dejado de dar', battery: 'Las baterías no cargan', turbine: 'El aerogenerador se ha parado', wheel: 'La noria se ha parado', repair: 'La casa de arreglos se ha quedado sin corriente' };
export const broken = (c: City) => c.lots.filter((l) => l.off);
export const openOf = (c: City, l: Lot) => c.lab.open.find((o) => o.lot === l.id);

/** Una vez al día: algo se para y queda un problema que resolver. Cuanto más hay montado, más hay que se puede romper. */
export function breakdown(c: City) {
  const lab = c.lab, day = dayOf(c);
  if (lab.open.some((o) => o.lot) || day < 3) return;
  const kinds = Object.keys(BREAKS);
  const could = c.lots.filter((l) => kinds.includes(l.kind) && l.lv && !l.off);
  if (!could.length || next(c) > 0.1 + could.length * 0.015) return;
  const lot = could[Math.floor(next(c) * could.length)];
  const fits = Object.keys(TRIAL).filter((t) => TRIAL[t].breaks?.includes(lot.kind) && TRIAL[t].lv <= level(lab));
  if (!fits.length) return;
  const trial = fits.includes(pickTrial(c.tick, level(lab), lab.seen)) ? pickTrial(c.tick, level(lab), lab.seen) : fits[Math.floor(next(c) * fits.length)];
  lot.off = true;
  lab.open.push({ trial, seed: Math.floor(next(c) * 9999), tries: 0, tip: false, lot: lot.id, day });
  say(c, `${BREAKS[lot.kind]}. Te toca a ti`, 'bad', lot);
}
/** Un problema para practicar, sin que nada se haya roto. Vuelve antes lo que más se falla. */
export function practice(c: City): Open {
  const lab = c.lab, weak = CARDS.filter((k) => (lab.flop[k] ?? 0) > (lab.got[k] ?? 0) && CARD[k].lv <= level(lab));
  const from = weak.length && next(c) < 0.6 ? Object.keys(TRIAL).filter((t) => weak.includes(TRIAL[t].card) && !lab.seen.includes(t)) : [];
  const trial = from.length ? from[Math.floor(next(c) * from.length)] : pickTrial(c.tick + lab.seen.length, level(lab), lab.seen);
  const o: Open = { trial, seed: Math.floor(next(c) * 9999), tries: 0, tip: false, lot: 0, day: dayOf(c) };
  lab.open.push(o);
  return o;
}
/** Enseña la pista. Deja de contar para darlo por sabido, pero no para arreglar la avería. */
export function hint(c: City, o: Open) { o.tip = true; }

/** Entrega una solución. Si funciona, el aparato vuelve a andar y la ficha queda en el cuaderno. */
export function hand(c: City, o: Open, pick: Record<string, number>): Mark {
  const cs = caseOf(o), m = grade(cs, pick);
  if (m.status === 'falta') return m;
  if (m.status === 'mal') {
    o.tries++;
    c.lab.flop[cs.card] = (c.lab.flop[cs.card] ?? 0) + 1;
    if (o.lot) say(c, 'El montaje no aguanta. Mira el cuaderno', 'bad', get(c, o.lot));
    return m;
  }
  if (!o.tries && !o.tip) c.lab.got[cs.card] = (c.lab.got[cs.card] ?? 0) + 1;
  c.lab.seen = [cs.trial, ...c.lab.seen].slice(0, 5);
  c.lab.open = c.lab.open.filter((q) => q !== o);
  const l = o.lot ? get(c, o.lot) : undefined;
  if (l) { l.off = false; say(c, `${cs.fixes ?? 'Arreglado'}. Lo has hecho tú`, 'good', l); }
  else say(c, `Sabes algo más: ${CARD[cs.card].name.toLowerCase()}`, 'good');
  return m;
}
/** Si una avería se queda sin arreglar, al cuarto día la arregla la cuadrilla y la paga la caja. Ni se aprende, ni sale gratis. */
export function giveUp(c: City) {
  for (const o of c.lab.open.slice()) {
    if (!o.lot || dayOf(c) - o.day < 4) continue;
    const l = get(c, o.lot);
    c.lab.open = c.lab.open.filter((q) => q !== o);
    if (!l) continue;
    l.off = false;
    const cost = Math.min(120, Math.max(0, c.cash));
    buy(c, 'repair', cost);
    say(c, `Han arreglado ${l.kind === 'pump' ? 'la bomba' : 'la avería'} sin ti, y ha costado ${Math.round(cost)}`, 'bad', l);
  }
}
export { earn };
