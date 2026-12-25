/**
 * Buildings turn into something else according to where they stand and how they are used. What each one can become is data
 * (src/data/drifts.json): what it needs around it, what it does and who likes it. Here is the only code that reads it.
 * To add a change: one more entry there and its look in render/drift.ts. To add a sense: its line in SENSES.
 */
import DATA from '../data/drifts.json' with { type: 'json' };
import { DAY, KIND, MEMORY, RES_INFO, the, type Bag, type Kind, type MemoryKind, type Res } from './data.ts';
import { lately, mark } from './chronicle.ts';
import { basin } from './hydro.ts';
import { CURRENTS, active, lean } from './rules.ts';
import { remember } from './society.ts';
import { D, afford, at, float, has, inside, isWater, make, pay, say, use, type Building, type State } from './state.ts';
import { seasonOf } from './time.ts';

const clip = (n: number) => Math.max(0, Math.min(1, n));
/** Goes over the tiles around a building, up to `r` away. */
function ring(b: Building, r: number, f: (i: number, d: number) => void) {
  for (let y = b.y - r; y < b.y + b.h + r; y++) for (let x = b.x - r; x < b.x + b.w + r; x++) {
    const d = Math.max(b.x - x, x - b.x - b.w + 1, b.y - y, y - b.y - b.h + 1, 0); if (d && inside(x, y)) f(at(x, y), d);
  }
}
const part = (b: Building, r: number, f: (i: number) => number) => { let n = 0, all = 0; ring(b, r, (i) => { n += f(i); all++; }); return all ? n / all : 0; };
const SMOKY: Kind[] = ['generator', 'foundry', 'mixer', 'quarry', 'scrapyard', 'cellfab', 'digester', 'armory'];

/** What a building notices, from 0 to 1, and how the player can change it. */
export const SENSES = {
  damp: { name: 'Humedad', tip: 'Baja si el canal lleva menos agua. En verano se seca sola', of: (s: State, b: Building) => { const r = basin(s, b), l = r < 0 ? 0.8 : s.canal.level[r] / 100, q = seasonOf(s); let wet = 0; ring(b, 3, (i) => { if (isWater(s, i) || s.flood[i] > 0) wet++; }); return clip(Math.min(1, wet / 12) * (0.35 + 0.65 * l) + (wet ? [0.05, -0.15, 0.1, 0.1][q] : 0)); } },
  dark: { name: 'Falta de luz', tip: 'Baja con más corriente y al subirlo de nivel', of: (s: State, b: Building) => clip([0.5, 0.45, 0.25, 0, 0][b.tier] + (1 - b.power) * 0.5 + part(b, 2, (i) => +!!(s.tree[i] || D(s).occ[i])) * 0.6 + [0, -0.1, 0.05, 0.15][seasonOf(s)] + (active(s, 'dark') ? 0.1 : 0)) },
  smoke: { name: 'Humo', tip: 'Baja si las fábricas de al lado van más despacio o suben de nivel', of: (s: State, b: Building) => { let n = 0; for (const q of s.buildings) if (q !== b && q.tier > 0 && SMOKY.includes(q.kind)) { const d = Math.max(b.x - q.x - q.w, q.x - b.x - b.w, 0) + Math.max(b.y - q.y - q.h, q.y - b.y - b.h, 0); if (d < 8) n += (1 - d / 8) * (KIND[q.kind].signal / 3) * (0.3 + 0.7 * Math.min(1, q.eff)) * (q.tier > 2 ? 0.5 : 1); } return clip(n * 0.8); } },
  scarce: { name: 'Escasez', tip: 'Baja si la tienda tiene género o si el tope de precios es más bajo', of: (_s: State, b: Building) => { const l = (KIND[b.kind].sells ?? []).filter((r) => r !== 'rations'); return l.length ? clip(l.reduce((n, r) => n + (has(b.stock, r) < 4 ? 1 : has(b.stock, r) < 10 ? 0.4 : 0), 0) / l.length) : 0; } },
  gap: { name: 'Desigualdad', tip: 'Baja con ayudas, con mejor sueldo o con más impuesto a quien tiene', of: (s: State) => clip(gini(s) * 3) },
  loose: { name: 'Nadie vigila', tip: 'Baja con más guardias', of: (s: State) => clip(1 - (s.crew.guard * 6) / Math.max(1, s.citizens.length)) },
  crowd: { name: 'Gente que pasa', tip: 'Sube con calles que lleven hasta la puerta', of: (s: State, b: Building) => { let n = 0; ring(b, 2, (i) => { n += s.traffic[i]; }); return clip(n / 300); } },
  calm: { name: 'Calma', tip: 'Baja cuando hay enfado en la calle', of: (s: State) => clip(1 - s.unrest.share * 2.5) },
  alive: { name: 'Verde alrededor', tip: 'Sube plantando y dejando árboles cerca', of: (s: State, b: Building) => clip(part(b, 4, (i) => +!!s.tree[i]) * 2.5 + b.bio / 200) },
  craft: { name: 'Oficio', tip: 'Sube trabajando a buen ritmo, sin parones ni cortes de luz', of: (_s: State, b: Building) => clip(b.eff) },
} as const;
export type Sense = keyof typeof SENSES;
/** How unevenly money is spread, from 0 to 1. */
function gini(s: State) { const l = s.citizens.map((c) => c.cash).sort((a, b) => a - b), all = l.reduce((n, v) => n + v, 0); return l.length && all ? clip(l.reduce((n, v, i) => n + (2 * (i + 1) - l.length - 1) * v, 0) / (l.length * all)) : 0; }

// ---------------------------------------------------------------- What a building can become

export type Turn = 'make' | 'light' | 'fever' | 'rest' | 'price';
export interface Drift {
  id: string; name: string; /** «un bazar negro». */ one: string; color: string; /** Whether people would rather have it. */ good: boolean; /** How long it takes. */ days: number; /** How many of them a city can have. */ most?: number; kinds: Kind[];
  /** Between what and what each sense has to be. */
  needs: Partial<Record<Sense, [number, number]>>; sign: string; text: string; mods: Partial<Record<Turn, number>>;
  /** Each day: what it makes, what it gets rid of, what it brings from outside when the shelf is empty, how much of its till is lost, how much it wears and what those around remember. */
  gives?: Bag; eats?: Bag; brings?: Bag; leak?: number; wear?: number; mood?: MemoryKind;
  cure: Bag; cured: string; likes: Record<string, number>; /** What may have started it, in the chronicle. */ after: string[];
}
export const DRIFTS = DATA as unknown as Drift[];
export const driftOf = (id: string) => DRIFTS.find((d) => d.id === id)!;
/** Half way there, it shows. */
export const SHOWS = 0.5;
const PER = 8, REST = 6 * DAY;

/** What a building has become, if it has. */
export const turned = (b: Building): Drift | undefined => (b.drift?.t !== undefined ? driftOf(b.drift.id) : undefined);
/** What it is on its way to, once it can be seen. */
export const turning = (b: Building): Drift | undefined => (b.drift && b.drift.t === undefined && b.drift.k >= SHOWS ? driftOf(b.drift.id) : undefined);
/** What becoming something else does to one of its numbers. 1 changes nothing. */
export const twist = (b: Building | undefined, k: Turn): number => (b?.drift?.t !== undefined ? driftOf(b.drift.id).mods[k] ?? 1 : 1);
export const gives = (b: Building, r: Res) => !!turned(b)?.gives?.[r];

/** Everything it needs, with what there is today. */
export const signs = (s: State, b: Building, d: Drift) => (Object.keys(d.needs) as Sense[]).map((k) => { const v = SENSES[k].of(s, b), [lo, hi] = d.needs[k]!; return { k, v, lo, hi, ok: v >= lo && v <= hi }; });
export const fits = (s: State, b: Building, d: Drift) => d.kinds.includes(b.kind) && signs(s, b, d).every((q) => q.ok);

/** Whether one more fits in the city. */
const room = (s: State, d: Drift) => !d.most || s.buildings.filter((b) => b.drift?.id === d.id && b.drift.t !== undefined).length < d.most;

/** Eight times a day, each building takes one step towards what surrounds it, or back. */
export function drifts(s: State) {
  for (const b of s.buildings) {
    if (b.tier === 0 || KIND[b.kind].away || b.mode === 'quarantine') continue;
    if (!b.drift) { if ((b.scrubbed ?? 0) > s.tick) continue; const d = DRIFTS.find((q) => room(s, q) && fits(s, b, q)); if (d) b.drift = { id: d.id, k: 1 / PER / d.days }; continue; }
    const q = b.drift, d = driftOf(q.id), was = q.k, on = fits(s, b, d) && (q.t !== undefined || room(s, d));
    if (q.t !== undefined) daily(s, b, d);
    if (q.kept) continue;
    // It comes faster than it goes: a bad week leaves its mark.
    q.k = Math.min(1, q.k + (on ? 1 : -0.4) / PER / d.days);
    if (was < SHOWS && q.k >= SHOWS && q.t === undefined) { D(s).version++; float(s, b.x + b.w / 2, b.y, d.sign, d.good ? 'good' : 'info'); }
    if (q.k >= 1 && q.t === undefined) turn(s, b, d); else if (q.t !== undefined && q.k < SHOWS) { say(s, `${KIND[b.kind].name}: vuelve a ser como antes`, 'info', b.x, b.y); back(s, b); } else if (q.k <= 0) back(s, b);
  }
}
function back(s: State, b: Building) { delete b.drift; D(s).version++; }
function turn(s: State, b: Building, d: Drift) {
  b.drift!.t = s.tick; D(s).version++; const text = `Nace ${d.one} en ${the(b.kind)}`;
  float(s, b.x + b.w / 2, b.y, d.name, d.good ? 'good' : 'info'); say(s, text, d.good ? 'good' : 'info', b.x, b.y); mark(s, `drift:${d.id}`, text, d.good ? 'good' : 'info', d.after.length ? lately(s, d.after, 6) : 0, b.x, b.y);
}
/** An eighth of what it does in a day. */
function daily(s: State, b: Building, d: Drift) {
  for (const r of Object.keys(d.gives ?? {}) as Res[]) if (has(b.stock, r) < 20) make(s, b.stock, r, d.gives![r]! / PER);
  for (const r of Object.keys(d.eats ?? {}) as Res[]) { const q = s.buildings.filter((z) => has(z.stock, r) > 0 && !KIND[z.kind].away).sort((x, y) => has(y.stock, r) - has(x.stock, r))[0]; if (q) use(s, q.stock, r, Math.min(has(q.stock, r), d.eats![r]! / PER)); }
  // What comes in through the back door is paid for, and that money does not come back.
  for (const r of Object.keys(d.brings ?? {}) as Res[]) if (KIND[b.kind].sells?.includes(r) && has(b.stock, r) < 6) { const p = RES_INFO[r].price, n = Math.min(d.brings![r]! / PER, b.cash / p); if (n > 0) { make(s, b.stock, r, n); b.cash -= n * p; s.cashOut += n * p; } }
  if (d.leak) { const n = b.cash * d.leak / PER; b.cash -= n; s.cashOut += n; }
  if (d.wear) b.hp = Math.max(b.maxHp * 0.4, b.hp - d.wear / PER);
  if (d.mood && s.tick % DAY < DAY / PER) for (const c of s.citizens) if (c.home === b.id || (!KIND[b.kind].beds && Math.abs(c.x - b.x) + Math.abs(c.y - b.y) < 9)) remember(s, c, d.mood);
}

// ---------------------------------------------------------------- What you can answer

const sides = (s: State, d: Drift, how: number) => { for (const c of CURRENTS) if (d.likes[c.id]) lean(s, c.id, d.likes[c.id] * how); };
/** Lets it be, for good: from now on it no longer depends on what is around it. */
export function embrace(s: State, b: Building): string {
  const d = turned(b); if (!d) return 'Todavía no ha cambiado'; if (b.drift!.kept) return 'Ya está decidido';
  b.drift!.kept = true; b.drift!.k = 1; sides(s, d, 1); mark(s, `kept:${d.id}`, `Se queda ${d.one} en ${the(b.kind)}`, 'info', lately(s, [`drift:${d.id}`], 30), b.x, b.y); return '';
}
export function cannotCure(s: State, b: Building): string { return b.drift ? afford(s, driftOf(b.drift.id).cure) : 'No hay nada que quitar'; }
/** Puts it back as it was. For a few days nothing takes hold again; after that, it depends on whether anything around it has changed. */
export function cure(s: State, b: Building): string {
  const why = cannotCure(s, b); if (why) return why;
  const d = driftOf(b.drift!.id); pay(s, d.cure); if (b.drift!.t !== undefined) { sides(s, d, -1); mark(s, `cured:${d.id}`, `Se acaba ${d.one} en ${the(b.kind)}`, 'info', lately(s, [`drift:${d.id}`], 30), b.x, b.y); }
  b.scrubbed = s.tick + REST; back(s, b); return '';
}
/** Those that have changed and still wait for a word, the worst first. */
export const unsettled = (s: State) => s.buildings.filter((b) => b.drift?.t !== undefined && !b.drift.kept).sort((a, b) => +turned(a)!.good - +turned(b)!.good || a.id - b.id);

/** What is wrong with the data, in plain words. */
export function driftFaults(l = DRIFTS): string[] {
  const out: string[] = [], ids = new Set<string>(), who = new Set(CURRENTS.map((c) => c.id));
  for (const d of l) {
    if (ids.has(d.id)) out.push(`${d.id}: repetido`); ids.add(d.id);
    for (const k of ['name', 'one', 'color', 'sign', 'text', 'cured'] as const) if (!d[k]) out.push(`${d.id}: le falta «${k}»`);
    for (const k of d.kinds) if (!(k in KIND)) out.push(`${d.id}: no existe el edificio «${k}»`);
    for (const [k, v] of Object.entries(d.needs)) if (!(k in SENSES)) out.push(`${d.id}: no existe el sentido «${k}»`); else if (!(v[0] >= 0 && v[1] <= 1 && v[0] < v[1])) out.push(`${d.id}: «${k}» tiene que ir de menos a más, entre 0 y 1`);
    if (!Object.keys(d.needs).length) out.push(`${d.id}: no depende de nada`); if (!(d.days > 0)) out.push(`${d.id}: le faltan los días`);
    for (const [k, v] of Object.entries(d.mods)) if (!['make', 'light', 'fever', 'rest', 'price'].includes(k) || !(v > 0 && v <= 3)) out.push(`${d.id}: «${k}» no vale`);
    for (const b of [d.gives, d.eats, d.brings, d.cure]) for (const r of Object.keys(b ?? {})) if (!(r in RES_INFO)) out.push(`${d.id}: no existe «${r}»`);
    for (const k of Object.keys(d.likes)) if (!who.has(k)) out.push(`${d.id}: no existe la corriente «${k}»`);
    if (d.mood && !(d.mood in MEMORY)) out.push(`${d.id}: no existe el recuerdo «${d.mood}»`);
  }
  return out;
}
