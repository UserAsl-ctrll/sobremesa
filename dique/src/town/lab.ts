/**
 * El cuaderno de la ciudad: qué se ha roto, qué sabes y si lo que propones funciona.
 * La respuesta no la juzga nadie de oídas. Se monta el circuito que has dicho, se resuelve, y se compara con lo que pedía el problema.
 * Si falta un dato, no se adivina: se pide. Si falla, se dice con qué número y por qué.
 */
import { run as overTime, solve, type Part, type Run } from './circuit.ts';
import { control, type Control } from './control.ts';
import { CARD, CARDS, FIELDS, TRIAL, fieldOf, measure, measureCtrl, pickTrial, tidy, type Case, type Field, type Goal, type Slot } from './book.ts';
import { next } from './rng.ts';
import { buy, dayOf, earn, get, say, type City, type Lot } from './city.ts';

/** Un problema abierto: de qué reto, con qué números, cuántas veces se ha intentado y qué avería arregla. */
export interface Open {
  trial: string;
  seed: number;
  tries: number;
  tip: boolean;
  /** Lo que ya se ha medido. */
  med?: string[];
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
/** Se sube de nivel sabiendo cuatro conceptos del nivel de abajo, y cada campo va por su cuenta: saber de cables no enseña a regar. */
export function level(l: Lab, f: Field = 'luz'): number {
  const got = learned(l).filter((k) => CARD[k].field === f);
  let lv = 0;
  while (lv < 3 && got.filter((k) => CARD[k].lv === lv).length >= 4) lv++;
  return lv;
}
/** El nivel de cada campo, para elegir qué problemas pueden salir. */
export const levels = (l: Lab) => (f: Field) => level(l, f);
/** Montar un reto cuesta: algunos buscan su propia solución probando. Como un reto con la misma semilla siempre sale igual, se guarda hecho. */
const made = new Map<string, Case>();
export function caseOf(o: Open): Case {
  const k = `${o.trial}:${o.seed}`, old = made.get(k);
  if (old) return old;
  const cs = TRIAL[o.trial].make(o.seed);
  if (made.size > 24) made.clear();
  made.set(k, cs);
  return cs;
}

// ---------------------------------------------------------------- Corregir
export type Status = 'falta' | 'mal' | 'bien';
export interface Mark {
  status: Status;
  /** Lo que ha salido, en una línea cada cosa: el número medido, el que pedía y el porqué. */
  why: string[];
  run: Run | null;
  /** Si el reto era un lazo de control, la curva de lo que ha hecho. */
  ctrl: Control | null;
  /** Las fichas que explican lo que ha fallado, para poder ir a leerlas. */
  cards: string[];
  parts: Part[];
  /** La cuenta hecha con lo que se ha elegido, paso a paso. */
  pasos: string[];
}
const n2 = (v: number, unit: string) => `${String(tidy(v)).replace('.', ',').replace('-', '−')} ${unit}`.trim();

/** Lo que hay para elegir en una pieza. Una predicción no se elige: se teclea. */
export const options = (s: Slot) => s.opts ?? [];
/** Hay metas que no se miden en una pieza sino en el conjunto: lo que tarda un lazo, o una cuenta que el reto se nombra a su manera. Se reconocen porque traen su unidad. */
const isNamed = (g: Goal): g is Extract<Goal, { unit: string }> => 'unit' in g;
/** Cuánto cabe: o un número fijo, o lo que dé la pieza que haya elegido el jugador, como la capacidad de un banco de baterías. */
const limit = (g: Extract<Goal, { k: 'e' }>, pick: Record<string, number>): number => (g.room ? (pick[g.room.slot] ?? 0) * g.room.k : g.max ?? 0);

/** Monta lo elegido y lo resuelve, en reposo o paso a paso en el tiempo, con el aire que haga ese día. */
export const mount = (cs: Case, pick: Record<string, number>): Run => {
  const parts = cs.wire(pick), amb = cs.amb ?? 25;
  return cs.sim ? overTime(parts, cs.sim.dt, cs.sim.steps, amb, cs.sim.change) : solve(parts, amb);
};
/** Lo que marca el aparato en un punto, antes de tocar nada. */
export function probe(cs: Case, id: string): string {
  const q = cs.mide?.puntos.find((k) => k.id === id);
  if (!q) return '';
  return n2(q.val ?? measure(solve(cs.mide!.antes!(), cs.amb ?? 25), q.part!, q.read!), q.unit);
}
/** La cuenta del calor de cada pieza que se calienta o se quema, con sus números: es lo que hay que aprender a hacer. */
function heat(parts: Part[], run: Run, amb: number): string[] {
  const out: string[] = [], n = (v: number) => n2(v, '');
  for (const p of parts) {
    const f = run.flow[p.id], quema = run.fault.some((q) => q.part === p.id && q.unit === 'W');
    if (!f || (f.t === undefined && !quema)) continue;
    const i = Math.abs(f.i), w = Math.abs(f.p);
    if (p.kind === 'reg') {
      const vo = run.node[p.b], sale = vo * i;
      out.push(p.eff ? `Calor: entran ${n(sale + w)} W y salen ${n(sale)} W, así que se quedan ${n(w)} W` : `Calor: (${n(run.node[p.a])} − ${n(vo)}) V × ${n(i)} A = ${n(w)} W`);
      out.push(`Rinde un ${Math.round((100 * sale) / Math.max(1e-9, sale + w))} %: lo demás se va en calor`);
    } else if (p.kind === 'mosfet' && p.r) out.push(`Calor: ${n(i)}² × ${n(p.r)} Ω = ${n(w)} W`);
    else out.push(`Calor: ${n(Math.abs(f.v))} V × ${n(i)} A = ${n(w)} W`);
    if (f.t !== undefined) out.push(`Temperatura: ${n(amb)} °C del aire + ${n(w)} W × ${n(p.rth!)} °C/W = ${n(f.t)} °C${p.tjmax ? `, y aguanta ${n(p.tjmax)}` : ''}`);
  }
  return out;
}

/** Metas de sí o no: se dicen sin número. */
const SI_NO: Record<string, true> = { bien: true, barato: true };

/** Corrige un intento. No admite respuestas a medias ni aproximadas: o están los datos y salen los números, o no. */
export function grade(cs: Case, pick: Record<string, number>): Mark {
  const miss = cs.slots.filter((s) => !Number.isFinite(pick[s.id]));
  if (miss.length) return { status: 'falta', why: [`Especificación incompleta. Falta: ${miss.map((s) => s.name[0].toLowerCase() + s.name.slice(1)).join(', ')}`], run: null, ctrl: null, cards: [], parts: [], pasos: [] };

  // Tres maneras de mirarlo: un lazo de control, un circuito paso a paso en el tiempo, o un circuito en reposo.
  const sums = cs.calc?.(pick) ?? null;
  const ctrl = cs.ctrl ? control(cs.ctrl.loop(pick), cs.ctrl.gains(pick)) : null;
  const parts = ctrl || sums ? [] : cs.wire(pick);
  const run = ctrl || sums ? null : mount(cs, pick), mas = cs.mas?.(pick) ?? {};
  const read = (part: string, k: string, h = 0) => (sums ? sums[k] ?? 0 : ctrl ? measureCtrl(ctrl, k) : measure(run!, part, k, h));
  const why: string[] = [];
  for (const f of run?.fault ?? []) why.push(`${f.text}: ${n2(f.got, f.unit)}, y el límite son ${n2(f.limit, f.unit)}`);

  for (const g of cs.goals) {
    if (isNamed(g)) {
      const got = mas[g.k] ?? read('', g.k);
      const bad = (g.max !== undefined && got > g.max * 1.001) || (g.min !== undefined && got < g.min * 0.999);
      if (bad && g.k in SI_NO) why.push(g.name);
      else if (bad) why.push(`${g.name}: ${Number.isFinite(got) ? n2(got, g.unit) : 'no llega a estabilizarse'}`);
      continue;
    }
    if (g.k === 'safe') continue;
    if (run && !run.flow[g.part]) { why.push(`No hay ${g.part} en el montaje`); continue; }
    const got = g.k === 'e' ? read(g.part, 'p') * g.h : read(g.part, g.k);
    const unit = g.k === 'e' ? 'Wh' : g.k === 'i' || g.k === 'ip' ? 'A' : g.k === 'v' || g.k === 'vp' ? 'V' : 'W';
    if (g.k === 'e') { const max = limit(g, pick); if (got > max * 1.001) why.push(`${g.name}: salen ${n2(got, unit)} y caben ${n2(max, unit)}`); continue; }
    if (g.min !== undefined && got < g.min * 0.999) why.push(`${g.name}: solo hay ${n2(got, unit)}`);
    if (g.max !== undefined && got > g.max * 1.001) why.push(`${g.name}: hay ${n2(got, unit)}`);
  }

  for (const s of cs.slots) {
    if (!s.of) continue;
    const real = read(s.of.part, s.of.read, s.of.h ?? 0), said = pick[s.id], tol = s.tol ?? 0.05, k = s.scale ?? 1;
    // Se compara por dentro en unidades del sistema y se cuenta en la unidad que se lee en el aparato.
    if (Math.abs(said - real) > Math.max(Math.abs(real) * tol, 1e-9)) why.push(`${s.name}: dijiste ${n2(said / k, s.unit)} y salen ${n2(real / k, s.unit)}`);
  }
  // Lo que se ha quemado sabe qué ficha lo explica: así, de un fallo se va derecho a lo que hay que leer.
  const cards = [...new Set((run?.fault ?? []).map((f) => f.card).filter((k) => k in CARD && k !== cs.card))];
  const pasos = [...(cs.pasos?.(pick) ?? []), ...(run ? heat(parts, run, cs.amb ?? 25) : [])];
  return { status: why.length ? 'mal' : 'bien', why, run, ctrl, cards, parts, pasos };
}

// ---------------------------------------------------------------- Lo que pasa en la ciudad
/** Lo que puede pararse, y lo que se nota cuando se para. */
const BREAKS: Record<string, string> = { pump: 'La bomba del río se ha parado', solar: 'Las placas han dejado de dar', battery: 'Las baterías no cargan', turbine: 'El aerogenerador se ha parado', wheel: 'La noria se ha parado', repair: 'La casa de arreglos se ha quedado sin corriente', farm: 'Una huerta se ha echado a perder' };
export const broken = (c: City) => c.lots.filter((l) => l.off);
export const openOf = (c: City, l: Lot) => c.lab.open.find((o) => o.lot === l.id);

/** Una vez al día: algo se para y queda un problema que resolver. Cuanto más hay montado, más hay que se puede romper. */
export function breakdown(c: City) {
  const lab = c.lab, day = dayOf(c);
  if (lab.open.some((o) => o.lot) || day < 3) return;
  const kinds = Object.keys(BREAKS);
  const could = c.lots.filter((l) => kinds.includes(l.kind) && l.lv && !l.off);
  // Cuanto más hay montado, más hay que se puede estropear, pero sin pasar de una avería cada cuatro días.
  if (!could.length || next(c) > Math.min(0.25, 0.1 + could.length * 0.015)) return;
  const lot = could[Math.floor(next(c) * could.length)];
  const fits = Object.keys(TRIAL).filter((t) => TRIAL[t].breaks?.includes(lot.kind) && TRIAL[t].lv <= level(lab, fieldOf(t)));
  if (!fits.length) return;
  const sorteo = pickTrial(c.tick, levels(lab), lab.seen);
  const trial = fits.includes(sorteo) ? sorteo : fits[Math.floor(next(c) * fits.length)];
  lot.off = true;
  lab.open.push({ trial, seed: Math.floor(next(c) * 9999), tries: 0, tip: false, lot: lot.id, day });
  say(c, `${BREAKS[lot.kind]}. Te toca a ti`, 'bad', lot);
}
/** Pone el aparato en un punto. Lo medido se queda apuntado. */
export function meter(o: Open, id: string) { if (!o.med?.includes(id)) (o.med ??= []).push(id); }
/** Un problema para practicar, sin que nada se haya roto. Vuelve antes lo que más se falla, salvo que se pida uno de un concepto. */
export function practice(c: City, card = ''): Open {
  const lab = c.lab, weak = CARDS.filter((k) => (lab.flop[k] ?? 0) > (lab.got[k] ?? 0) && CARD[k].lv <= level(lab, CARD[k].field));
  const from = weak.length && next(c) < 0.6 ? Object.keys(TRIAL).filter((t) => weak.includes(TRIAL[t].card) && !lab.seen.includes(t)) : [];
  const asked = Object.keys(TRIAL).filter((t) => TRIAL[t].card === card);
  const trial = asked.length ? asked[Math.floor(next(c) * asked.length)] : from.length ? from[Math.floor(next(c) * from.length)] : pickTrial(c.tick + lab.seen.length, levels(lab), lab.seen);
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
