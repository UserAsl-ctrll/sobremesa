/**
 * Fever: where it is caught, how it stays in a place and how it is cut short. Spilled sludge makes ill whoever is near it. Whoever is
 * ill leaves germs in the buildings they stop at, and those who come later catch it there. The first hours nobody notices. Two things end it: washing the place
 * (`scrub`) and a bed at the clinic, where nobody passes it on. Every case is written down with its place (`s.cases`): the map,
 * the panel and the advice only count them.
 */
import { DAY, KIND, RES_INFO, SEASONS, type Kind } from './data.ts';
import { next } from './rng.ts';
import { lately } from './chronicle.ts';
import { twist } from './drift.ts';
import { light, runs, spilled } from './economy.ts';
import { rule } from './rules.ts';
import { remember, zoneOf } from './society.ts';
import { X, Y, at, float, get, has, note, use, type Building, type Citizen, type State, type Why } from './state.ts';
import { seasonOf } from './time.ts';

/** Chances of falling ill, each half hour. `sludge` is right beside the spill and fades to nothing at `reach` tiles; `germ`, in a place full of it. */
export const FEVER = { always: 0.0003, sludge: 0.02, reach: 13, cold: 0.00008, rations: 0.0012, near: 0.002, germ: 0.03, immune: 8 * DAY };
/** What each ill person leaves in a place every half hour, what is left of it after another, how long a washed place stays clean, and how much sludge is taken away. */
const LEAVE = 0.07, FADE = 0.986, CLEAN = 2 * DAY, CART = 24;
/** How far back the counts go, and from how many germs a place is worth washing. */
export const BACK = 2 * DAY, DIRTY = 0.15;

const beside = (c: { x: number; y: number }, b: Building, r = 1.6) => c.x > b.x - r && c.y > b.y - r && c.x < b.x + b.w - 1 + r && c.y < b.y + b.h - 1 + r;
const close = (a: { x: number; y: number }, b: { x: number; y: number }) => Math.abs(a.x - b.x) + Math.abs(a.y - b.y) < 3;
export const resting = (c: Citizen) => c.act === 'rest' && !c.path.length && !!c.home;
/** The first hours nobody notices: they go on with their day, and leave it wherever they stop. */
export const UNAWARE = DAY * 0.3;
export const aware = (s: State, c: Citizen) => c.sick > 0 && (!c.caught || s.tick - c.caught.t > UNAWARE);
/** The building they have stopped at, if any. */
const spot = (s: State, c: Citizen) => { const b = c.path.length ? undefined : get(s, c.target); return b && b.tier > 0 && beside(c, b) ? b : undefined; };

// ---------------------------------------------------------------- Falling ill

/** Somebody falls ill, and it is written down where and what from. */
export function fall(s: State, c: Citizen, why: Why, b?: Building, by?: string, sick = 100) {
  c.sick = Math.max(c.sick, sick); c.caught = { t: s.tick, why, b: b?.id ?? 0, ...(by ? { by } : {}) };
  s.cases = [...(s.cases ?? []).filter((q) => s.tick - q.t < BACK), { t: s.tick, why, i: at(Math.round(c.x), Math.round(c.y)), b: b?.id ?? 0 }].slice(-150);
}
/** How strong the spill is here: 1 beside it, 0 out of reach. */
export const reek = (s: State, x: number, y: number) => (s.leak && spilled(s) ? Math.max(0, 1 - Math.hypot(x - s.leak.x, y - s.leak.y) / FEVER.reach) : 0);
/** Called every half hour. */
export function health(s: State) {
  const cold = SEASONS[seasonOf(s)].cold, loose = s.citizens.filter((c) => c.sick > 0 && !abed(s, c) && zoneOf(s, c) !== 6);
  if (s.leak && !spilled(s)) delete s.leak;
  for (const b of s.buildings) if (b.germ) { b.germ *= FADE; if (b.germ < 0.01) delete b.germ; }
  for (const c of loose) { const b = spot(s, c); if (b && !((b.clean ?? 0) > s.tick)) b.germ = Math.min(1, (b.germ ?? 0) + LEAVE); }
  for (const c of s.citizens) {
    if (c.health <= 0) continue; // Too late: nobody comes back from that.
    const home = get(s, c.home);
    c.exposure = Math.max(0, Math.min(100, c.exposure + (cold > 0 && (!home || home.power < 0.4) ? cold * 4 : -5)));
    if (c.sick <= 0 && c.immune < s.tick && c.aboard === undefined) {
      const b = spot(s, c), by = loose.filter((q) => close(q, c));
      const from: [Why, number][] = [['chance', FEVER.always], ['sludge', FEVER.sludge * reek(s, c.x, c.y)], ['place', FEVER.germ * (b?.germ ?? 0)], ['near', FEVER.near * by.length], ['cold', c.exposure * FEVER.cold], ['rations', c.memory[0]?.kind === 'ration' ? FEVER.rations : 0]];
      const all = from.reduce((n, q) => n + q[1], 0), roll = next(s) / (rule(s, 'fever') * twist(home, 'fever'));
      if (roll < all) { let k = 0, sum = from[0][1]; while (sum < roll) sum += from[++k][1]; fall(s, c, from[k][0], b, from[k][0] === 'near' ? by[0].name : undefined); float(s, c.x, c.y, 'Enferma', 'bad'); }
    }
    // In bed it passes twice as fast and takes far less out of you; at the clinic, faster still, and it takes nothing.
    const ward = abed(s, c);
    if (c.sick > 0) { const bed = resting(c); c.sick = Math.max(0, c.sick - (ward ? 4 : bed ? 2.4 : 1.2)); c.health = Math.min(100, c.health + (ward ? 1 : bed ? -0.4 : -0.8)); if (!c.sick) well(s, c); }
    if (c.hunger >= 100 || c.thirst >= 100) { c.health -= 1.6; if (next(s) < 0.1) remember(s, c, 'hunger'); }
    if (c.exposure > 80) c.health -= 0.8;
    if (!c.sick && c.hunger < 70 && c.thirst < 70) c.health = Math.min(100, c.health + (ward ? 2.4 : 1.2));
    if (home && home.power < 0.2 && next(s) < 0.05) remember(s, c, 'blackout', lately(s, ['dark'], 1));
    if (home && home.tier === 4 && next(s) < 0.012) remember(s, c, 'garden');
  }
}
function well(s: State, c: Citizen) { c.sick = 0; c.immune = s.tick + FEVER.immune; delete c.caught; }

// ---------------------------------------------------------------- The clinic

/** Beds for the ill: four, and two more with each improvement. */
export const wards = (b: Building) => (b.kind === 'clinic' && runs(b) ? 2 + 2 * b.tier : 0);
const patients = (s: State, b: Building) => s.citizens.filter((c) => c.act === 'heal' && c.target === b.id);
/** Lying at the clinic: they pass it on to nobody. */
export const abed = (s: State, c: Citizen) => { if (c.act !== 'heal' || c.path.length) return false; const b = get(s, c.target); return !!b && wards(b) > 0 && beside(c, b); };
/** Clinics with a bed left for them, the closest first. */
export const bedsFor = (s: State, c: Citizen) => s.buildings.filter((b) => wards(b) > patients(s, b).filter((q) => q !== c).length).sort((a, b) => Math.hypot(a.x - c.x, a.y - c.y) - Math.hypot(b.x - c.x, b.y - c.y));
export const wardOf = (s: State) => ({ in: s.citizens.filter((c) => abed(s, c)).length, beds: s.buildings.reduce((n, b) => n + wards(b), 0) });
/** One moment in bed at the clinic: a kit for the fever, and water and food if there is any. Returns whether they stay. */
export function tend(s: State, c: Citizen, b: Building): boolean {
  if (!wards(b)) return false;
  if (c.sick > 30 && has(b.stock, 'medkits') >= 1) {
    // Whoever cannot pay is looked after just the same, and the till makes up for it.
    const p = b.prices.medkits ?? RES_INFO.medkits.price, own = Math.min(p, Math.max(0, c.cash)); c.cash -= own; s.treasury -= p - own; b.cash += p; note(s, b, 'Cura a un enfermo', p);
    use(s, b.stock, 'medkits', 1); c.sick -= 70; c.health = Math.min(100, c.health + 35); if (c.sick <= 0) well(s, c);
  }
  if (c.thirst > 55 && has(b.stock, 'water') >= 1) { use(s, b.stock, 'water', 1); c.thirst = Math.max(0, c.thirst - 62); }
  if (c.hunger > 60 && has(b.stock, 'meals') >= 1) { use(s, b.stock, 'meals', 1); c.hunger = Math.max(0, c.hunger - 62); }
  c.fatigue = Math.max(0, c.fatigue - 250 / DAY);
  return (c.sick > 0 || c.health < 55) && c.thirst < 84 && c.hunger < 90;
}

// ---------------------------------------------------------------- Cutting it short

export interface Hot { b: Building; n: number }
/** Where most people have caught it these two days, among the places that still carry it. */
export function hot(s: State): Hot[] {
  const n = new Map<number, number>(); for (const q of s.cases ?? []) if (q.b && s.tick - q.t < BACK) n.set(q.b, (n.get(q.b) ?? 0) + 1);
  return s.buildings.filter((b) => (b.germ ?? 0) >= DIRTY).map((b) => ({ b, n: n.get(b.id) ?? 0 })).filter((q) => q.n > 0).sort((a, b) => b.n - a.n || b.b.germ! - a.b.germ!);
}
export const leaking = (s: State) => (s.leak && spilled(s) ? s.buildings.find((b) => b.x === s.leak!.x && b.y === s.leak!.y) : undefined);
export const scrubbing = (s: State, b: Building) => s.works.some((w) => w.what === 'scrub' && w.i === at(b.x, b.y));
/** Sends someone to wash it. Returns why not, or nothing. */
export function scrub(s: State, b: Building): string {
  if (scrubbing(s, b)) return 'Ya van a limpiarlo';
  s.works.push({ id: s.id++, what: 'scrub', i: at(b.x, b.y), tier: 0, by: 0 }); return '';
}
export function scrubbed(s: State, i: number) {
  const b = s.buildings.find((q) => q.x === X(i) && q.y === Y(i)); if (!b) return;
  // What was about to spill next goes too. It buys a day or so: only a digester ends it.
  if (leaking(s) === b) { delete s.leak; s.spill = -9999; use(s, b.stock, 'sludge', Math.min(CART, has(b.stock, 'sludge'))); }
  delete b.germ; b.clean = s.tick + CLEAN; float(s, b.x + b.w / 2, b.y, 'Limpio', 'good');
}
/** What these two days' cases come from, worst first. */
export function fever(s: State): { why: Why; n: number }[] {
  const n: Partial<Record<Why, number>> = {}; for (const q of s.cases ?? []) if (s.tick - q.t < BACK) n[q.why] = (n[q.why] ?? 0) + 1;
  return (Object.keys(n) as Why[]).map((why) => ({ why, n: n[why]! })).sort((a, b) => b.n - a.n);
}
/** What would help most right now. */
export function remedy(s: State): { text: string; do: string; build?: Kind; order?: 'ward' | 'scrub'; see?: number } {
  const top = fever(s)[0]?.why, leak = leaking(s), h = hot(s).find((q) => !scrubbing(s, q.b)), w = wardOf(s), ill = s.citizens.filter((c) => c.sick > 0).length;
  if (leak && !scrubbing(s, leak)) return { text: 'Hay lodo en la calle y enferma a quien está cerca', do: 'Limpiar la calle', order: 'scrub', see: leak.id };
  if (!w.beds) return { text: 'No hay clínica abierta', do: s.buildings.some((b) => b.kind === 'clinic') ? 'Otra clínica' : 'Construir clínica', build: 'clinic' };
  if (h) return { text: `Lo que más contagia: ${KIND[h.b.kind].name.toLowerCase()}`, do: 'Limpiar', order: 'scrub', see: h.b.id };
  if (top === 'sludge') return { text: 'Viene del lodo de la depuradora', do: s.buildings.some((b) => b.kind === 'digester') ? 'Otro digestor' : 'Construir digestor', build: 'digester' };
  if (ill > w.beds) return { text: `Hay ${w.beds} camas en la clínica`, do: 'Otra clínica', build: 'clinic' };
  if (top === 'cold') return { text: 'Hay casas sin luz y con frío', do: 'Más luz', build: light(s) };
  return { text: 'Se contagia de cerca', do: 'Aislar un barrio', order: 'ward' };
}
