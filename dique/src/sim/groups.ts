/**
 * Groups: people who remember the same thing gather under a flag and want one thing that can be checked.
 * ask → you answer → promise → pact or kept. No answer, a refusal or a broken promise → strike.
 * To add a demand: its id in data.ts, one entry in ASKS here, and its place in the list of a topic.
 */
import { DAY, KIND, N, TOPICS, VITAL, type AskId, type Kind, type Topic } from './data.ts';
import { FED, foodDays, narrow, vends, waterDays } from './economy.ts';
import { hours } from './time.ts';
import { gaps, wallShare } from './world.ts';


import { mark } from './chronicle.ts';
import { forgotten } from './scars.ts';
import { hated } from './politics.ts';
import { active, lawOf } from './rules.ts';
import { beds, remember, weight } from './society.ts';
import { D, X, Y, at, get, has, inside, isWater, say, type Building, type Citizen, type Group, type State } from './state.ts';

export interface Ask {
  /** What they want, after «piden». */
  text: (n: number, g?: Group) => string;
  now: (s: State, g?: Group) => number;
  full: (s: State) => number;
  /** What they settle for. If it is the same, they give you twice the time. */
  half: (n: number) => number;
  /** Fewer is better. */
  low?: boolean;
  /** Something you can change with a finger: it has to stay that way for three days. */
  pact?: boolean;
  /** Whether it would help these people. Without it, it always would. */
  fits?: (s: State, l: Citizen[]) => boolean;
  days: number;
  show: (v: number) => string;
  /** The way to get it done. */
  do: Way | ((s: State) => Way);
}
interface Way { text: string; build?: Kind | 'wall'; panel?: 'economy' | 'people' | 'zones' | 'canal' | 'laws' | 'memory' }
const more = (r: 'water' | 'meals') => (s: State): Way => { const k = narrow(s, r); return k ? { text: `Construir ${KIND[k].name.toLowerCase()}`, build: k } : { text: 'Repartir manos', panel: 'people' }; };
const pct = (v: number) => `${Math.round(v * 100)} %`, whole = (v: number) => String(Math.round(v)), up = (s: State, l: Kind[]) => s.buildings.filter((b) => b.tier > 0 && l.includes(b.kind)).length;
const sludge = (s: State) => s.buildings.reduce((n, b) => (b.kind === 'purifier' ? Math.max(n, has(b.stock, 'sludge')) : n), 0);
const curfews = (s: State, what: 'curfew' | 'ration') => s.policy.filter((p) => (what === 'curfew' ? p.curfew : p.ration === 1)).length;
const close = (s: State, x: number, y: number) => s.buildings.some((b) => b.tier > 0 && b.mode === 'on' && FED.some((r) => vends(s, b, r)) && Math.abs(b.x - x) + Math.abs(b.y - y) < 16);
/** Where these people live or work with nowhere to eat or drink within reach. */
function far(s: State, l: Citizen[]): Building | null {
  const n = new Map<Building, number>();
  for (const c of l) for (const id of new Set([c.home, c.work])) { const b = get(s, id); if (b && !close(s, b.x, b.y)) n.set(b, (n.get(b) ?? 0) + 1); }
  const best = [...n].sort((a, b) => b[1] - a[1] || a[0].id - b[0].id)[0];
  return best && best[1] >= 2 ? best[0] : null;
}
export const ASKS: Record<AskId, Ask> = {
  ration: { text: () => 'que quites la media ración', now: (s) => curfews(s, 'ration'), full: () => 0, half: (n) => n, low: true, pact: true, days: 1, show: whole, do: { text: 'Cambiar el reparto', panel: 'zones' } },
  water: { fits: (s) => waterDays(s) < 0.55, text: (n) => `agua limpia para ${hours(n)}`, now: waterDays, full: () => 0.75, half: () => 0.5, days: 2, show: hours, do: more('water') },
  food: { fits: (s) => foodDays(s) < 0.75, text: (n) => `comida para ${hours(n)}`, now: foodDays, full: () => 1, half: () => 0.7, days: 3, show: hours, do: more('meals') },
  near: { text: (_, g) => (g?.place === 'habitat' ? 'una tienda cerca de casa' : `una tienda cerca del trabajo${g?.place ? ` (${KIND[g.place].name.toLowerCase()})` : ''}`), now: (s, g) => +(!!g && close(s, X(g.site), Y(g.site))), full: () => 1, half: (n) => n, fits: (s, l) => !!far(s, l), days: 2.5, show: (v) => (v ? 'sí' : 'no'), do: { text: 'Poner un mercado', build: 'market' } },
  aid: { fits: (_, l) => l.filter((c) => c.cash < 20).length * 2 >= l.length, text: (n) => `que pagues el ${pct(n)} de cada compra`, now: (s) => s.subsidy, full: () => 0.4, half: () => 0.2, pact: true, days: 1, show: pct, do: { text: 'Ayuda a la compra', panel: 'economy' } },
  cap: { text: (n) => `que nada cueste más de ×${n.toFixed(1).replace('.', ',')}`, now: (s) => s.cap, full: () => 1.4, half: () => 1.7, low: true, pact: true, days: 1, show: (v) => `×${v.toFixed(1).replace('.', ',')}`, do: { text: 'Tope de precio', panel: 'economy' } },
  till: { text: (n) => `sueldos para ${n < 1 ? 'medio día' : 'un día entero'} en la caja`, now: (s) => s.treasury / Math.max(1, s.citizens.length * s.wage), full: () => 1, half: () => 0.5, days: 1.5, show: pct, do: { text: 'Llenar la caja', panel: 'economy' } },
  wage: { text: (n) => `cobrar ${n} al día`, now: (s) => s.wage, full: (s) => Math.min(24, s.wage + 4), half: (n) => n - 2, pact: true, days: 1, show: whole, do: { text: 'Subir el sueldo', panel: 'economy' } },
  power: { text: (n) => `${n} fuentes de luz en marcha`, now: (s) => up(s, ['battery', 'solar', 'turbine', 'generator']), full: (s) => up(s, ['battery', 'solar', 'turbine', 'generator']) + 2, half: (n) => n - 1, days: 2.5, show: whole, do: { text: 'Otra batería', build: 'battery' } },
  gaps: { text: () => 'que cierres los huecos del muro', now: gaps, full: () => 0, half: (n) => n, low: true, days: 1.5, show: (v) => `quedan ${v}`, do: { text: 'Trazar muro', build: 'wall' } },
  mend: { text: (n) => `el muro reparado al ${pct(n)}`, now: wallShare, full: () => 0.92, half: () => 0.75, days: 2, show: pct, do: { text: 'Más manos', panel: 'people' } },
  guard: { text: (n) => `${n} personas de guardia`, now: (s) => s.crew.guard, full: (s) => s.crew.guard + 3, half: (n) => n - 2, pact: true, days: 1, show: whole, do: { text: 'Repartir manos', panel: 'people' } },
  curfew: { text: () => 'que quites el toque de queda', now: (s) => curfews(s, 'curfew'), full: () => 0, half: (n) => n, low: true, pact: true, days: 1, show: whole, do: { text: 'Ver las normas', panel: 'zones' } },
  force: { text: () => 'que no vuelvas a mandar a la guardia', now: (s, g) => +(!g || s.forced > g.since), full: () => 0, half: (n) => n, low: true, pact: true, days: 1, show: whole, do: { text: 'Ver a la gente', panel: 'people' } },
  beds: { text: (n) => `${n} camas`, now: beds, full: (s) => s.citizens.length, half: (n) => n - 3, days: 2.5, show: whole, do: { text: 'Más viviendas', build: 'habitat' } },
  clean: { fits: (s) => sludge(s) > 25, text: (n) => `menos de ${n} de lodo en la depuradora`, now: sludge, full: () => 15, half: () => 25, low: true, days: 2.5, show: whole, do: { text: 'Construir digestor', build: 'digester' } },
  dam: { fits: (s) => s.canal.level[0] > 60, text: (n) => `que la presa no pase del ${n} %`, now: (s) => s.canal.level[0], full: () => 60, half: () => 80, low: true, pact: true, days: 1.5, show: (v) => `${Math.round(v)} %`, do: { text: 'Ver el canal', panel: 'canal' } },
  repeal: { text: (_, g) => (g?.law ? `que quites «${lawOf(g.law).name}»` : 'que quites una ley'), now: (s, g) => (g ? +(!!g.law && active(s, g.law)) : +(s.laws.length > 0)), full: () => 0, half: (n) => n, low: true, pact: true, days: 1, fits: (s, l) => !!hated(s, l), show: whole, do: { text: 'Ver las leyes', panel: 'laws' } },
  civil: { text: () => 'que dejes el mando de emergencia', now: (s) => +(s.charter === 'command'), full: () => 0, half: (n) => n, low: true, pact: true, days: 1, show: whole, do: { text: 'Ver quién decide', panel: 'laws' } },
  stone: { fits: (s) => forgotten(s).length > 0, text: () => 'un recuerdo para sus muertos', now: (s) => forgotten(s).length, full: () => 0, half: (n) => n, low: true, days: 2, show: (v) => `faltan ${v}`, do: { text: 'Ver la memoria', panel: 'memory' } },
  kits: { text: (n) => `${n} botiquines guardados`, now: (s) => s.buildings.reduce((n, b) => n + has(b.stock, 'medkits'), 0), full: () => 3, half: () => 2, days: 2.5, show: whole, do: { text: 'Clínica', build: 'clinic' } },
};

export const members = (s: State, g: Group) => s.citizens.filter((c) => c.group === g.id);
export const met = (s: State, g: Group) => { const a = ASKS[g.ask], v = a.now(s, g); return a.low ? v <= g.n + 1e-6 : v >= g.n - 1e-6; };
export const way = (s: State, g: Group): Way => { const d = ASKS[g.ask].do; return typeof d === 'function' ? d(s) : d; };
export const wants = (g: Group) => ASKS[g.ask].text(g.n, g);
/** How close it is, 0 to 1. */
export const progress = (s: State, g: Group) => { const a = ASKS[g.ask]; return met(s, g) ? 1 : a.low ? 0 : Math.max(0, Math.min(1, a.now(s, g) / Math.max(0.01, g.n))); };
/** The support it takes for them to settle for less: more if they are many, much more if you have broken your word. */
export function trustNeeded(s: State, g: Group) {
  const n = Math.max(1, s.citizens.length), cheated = s.citizens.filter((c) => c.memory.some((m) => m.kind === 'broken' && weight(s, m) > 3)).length;
  return Math.min(100, Math.round(45 + (40 * members(s, g).length) / n + (60 * cheated) / n));
}
const JOIN = 5, LEAVE = 2.5, KEYS = Object.keys(TOPICS) as Topic[];
const pain = (s: State, c: Citizen, t: Topic) => c.memory.reduce((n, m) => n + ((TOPICS[t].kinds as readonly string[]).includes(m.kind) ? weight(s, m) : 0), 0);
/** What weighs most on someone, leaving out what has just been argued over. */
const worst = (s: State, c: Citizen): Topic | null => { let best: Topic | null = null, v = JOIN; for (const t of KEYS) { if ((s.quiet[t] ?? 0) > s.tick) continue; const p = pain(s, c, t); if (p >= v) { v = p; best = t; } } return best; };
/** The sick stay home, so a gathering does not spread it, and nobody strikes against their neighbours' water, food or health. */
const willing = (s: State, c: Citizen) => c.sick <= 0 && !VITAL.includes(get(s, c.work)?.kind as Kind);
/** How many hands a strike takes away. */
export const strikers = (s: State, g: Group) => members(s, g).filter((c) => willing(s, c)).length;
/** Why the people of a group have stopped what they were doing, if they have: a strike, or the first hours, when they talk it over. */
export function gathered(s: State, c: Citizen): Group | null {
  const g = s.groups.find((q) => q.id === c.group);
  if (!g || (g.phase !== 'strike' && (g.phase !== 'ask' || s.tick - g.since > DAY / 7))) return null;
  return willing(s, c) ? g : null;
}

/** Open ground beside what they complain about. */
function spot(s: State, b: Building): number {
  const d = D(s), taken = new Set(s.groups.map((g) => g.site));
  for (let r = 1; r < 8; r++) for (let x = b.x - r; x <= b.x + b.w - 1 + r; x++) for (let y = b.y + b.h - 1 + r; y >= b.y - r; y--) { const i = at(x, y); if (inside(x, y) && !d.occ[i] && !s.wall[i] && !isWater(s, i) && !taken.has(i) && Math.abs(s.elev[i] - s.elev[at(b.x, b.y)]) < 2) return i; }
  return at(Math.min(N - 1, b.x + b.w), b.y);
}
function end(s: State, g: Group, wait: number) {
  for (const c of members(s, g)) { c.group = 0; if (c.act === 'meet') { c.act = 'idle'; c.path = []; } }
  s.groups = s.groups.filter((q) => q !== g); s.quiet[g.topic] = s.tick + DAY * wait;
}
const tell = (s: State, g: Group, text: string, tone: 'good' | 'bad' | 'info') => say(s, `${TOPICS[g.topic].name}: ${text}`, tone, X(g.site), Y(g.site));
/** They down tools for half a day and stand by their flag. */
function strike(s: State, g: Group, kind: 'passed' | 'broken') {
  const l = members(s, g);
  for (const c of l) { remember(s, c, kind); if (!c.carry && !c.task?.got) { c.act = 'idle'; c.path = []; c.task = null; } }
  g.ev = mark(s, 'strike', `Huelga: «${TOPICS[g.topic].name}»`, 'bad', g.ev ?? 0, X(g.site), Y(g.site));
  g.phase = 'strike'; g.since = s.tick; g.until = s.tick + DAY / 2; g.held = 0;
}
function promise(s: State, g: Group) {
  const a = ASKS[g.ask];
  g.phase = 'promise'; g.until = s.tick + DAY * a.days * (g.half && g.n === a.half(g.n) ? 2 : 1); g.held = 0;
  if (g.ask === 'force') g.since = s.tick;
  for (const c of members(s, g)) if (c.act === 'meet') { c.act = 'idle'; c.path = []; }
}

/** The answer to a group. Returns why it cannot be, or nothing. */
export function answer(s: State, id: number, what: 'yes' | 'half' | 'no'): string {
  const g = s.groups.find((q) => q.id === id);
  if (!g || g.phase === 'promise' || g.phase === 'pact') return 'Ya no esperan respuesta';
  if (what === 'no') { if (g.phase === 'strike') return 'Ya están plantados'; strike(s, g, 'passed'); tell(s, g, 'les dices que no y dejan de trabajar', 'bad'); return ''; }
  if (what === 'half') {
    const need = trustNeeded(s, g);
    if (s.legitimacy < need) return `Con menos del ${need} % de apoyo no aceptan medias tintas`;
    // The angriest third does not settle, and leaves.
    const l = members(s, g).sort((a, b) => pain(s, b, g.topic) - pain(s, a, g.topic));
    for (const c of l.slice(0, Math.floor(l.length / 3))) { remember(s, c, 'passed'); c.group = 0; if (c.act === 'meet') { c.act = 'idle'; c.path = []; } }
    g.n = ASKS[g.ask].half(g.n); g.half = true;
  }
  promise(s, g);
  tell(s, g, `les prometes ${wants(g)}`, 'info');
  return '';
}

export function groups(s: State) {
  for (const c of s.citizens) if (c.group && !s.groups.some((g) => g.id === c.group)) { c.group = 0; if (c.act === 'meet') { c.act = 'idle'; c.path = []; } }
  // ---- Who joins, who leaves and who starts something new
  const free = new Map<Topic, Citizen[]>();
  for (const c of s.citizens) {
    if (c.guest !== undefined) continue;
    const g = c.group ? s.groups.find((q) => q.id === c.group)! : null;
    if (g) { if (g.phase === 'ask' && pain(s, c, g.topic) < LEAVE) c.group = 0; continue; }
    const t = worst(s, c); if (!t) continue;
    const open = s.groups.find((q) => q.topic === t);
    if (open) { if (open.phase === 'ask') c.group = open.id; } else free.set(t, [...(free.get(t) ?? []), c]);
  }
  const need = Math.max(4, Math.ceil(s.citizens.length * 0.13));
  if (s.groups.length < 3 && !s.guide) for (const [t, l] of [...free].sort((a, b) => b[1].length - a[1].length)) {
    if (l.length < need) continue;
    const id = TOPICS[t].asks.find((q) => { const a = ASKS[q], n = a.full(s), v = a.now(s); return (a.low ? v > n : v < n) && (!a.fits || a.fits(s, l)); });
    if (!id) continue;
    const work = id === 'near' ? far(s, l) : null, by = work ?? TOPICS[t].near.map((k) => s.buildings.find((q) => q.kind === k && q.tier > 0)).find((q) => !!q) ?? s.buildings[0];
    const g: Group = { id: s.id++, topic: t, ask: id, n: ASKS[id].full(s), half: false, phase: 'ask', since: s.tick, until: s.tick + DAY, held: 0, lead: 0, site: spot(s, by), place: work?.kind, law: id === 'repeal' ? hated(s, l) : undefined };
    // What brought them together is in their own memory.
    const from = new Map<number, number>(); for (const c of l) for (const m of c.memory) if (m.by && (TOPICS[t].kinds as readonly string[]).includes(m.kind)) from.set(m.by, (from.get(m.by) ?? 0) + 1);
    g.ev = mark(s, `group:${t}`, `${l.length} personas se juntan: «${TOPICS[t].name}»`, 'info', [...from].sort((a, b) => b[1] - a[1] || b[0] - a[0])[0]?.[0] ?? 0, X(g.site), Y(g.site));
    s.groups.push(g); for (const c of l) c.group = g.id;
    tell(s, g, `${l.length} personas piden ${wants(g)}`, 'bad');
    break;
  }
  // ---- What becomes of each one
  for (const g of [...s.groups]) {
    const l = members(s, g), a = ASKS[g.ask], ok = met(s, g);
    if (!l.some((c) => c.id === g.lead)) g.lead = [...l].sort((p, q) => pain(s, q, g.topic) - pain(s, p, g.topic) || p.id - q.id)[0]?.id ?? 0;
    if (l.length < (g.phase === 'ask' ? 3 : 1)) { end(s, g, 1); continue; }
    g.held = ok ? g.held + 20 : 0;
    if (g.phase === 'pact') {
      if (!ok) { strike(s, g, 'broken'); tell(s, g, 'rompes el trato y se plantan', 'bad'); } else if (s.tick >= g.until) keep(s, g);
    } else if (a.pact && ok && (g.ask !== 'force' || g.phase === 'promise')) {
      // Doing it counts as promising it.
      if (g.phase !== 'promise') promise(s, g);
      g.phase = 'pact'; g.until = s.tick + DAY * 3; for (const c of l) remember(s, c, 'heard');
      tell(s, g, 'hay trato. Tiene que durar tres días', 'good');
    } else if (!a.pact && g.held >= DAY / 5) {
      if (g.phase === 'promise') keep(s, g); else { tell(s, g, 'ya lo tienen y recogen la bandera', 'good'); end(s, g, 1); }
    }
    else if (s.tick >= g.until && !(ok && g.held)) {
      if (g.phase === 'ask') { strike(s, g, 'passed'); tell(s, g, 'nadie les contesta y dejan de trabajar', 'bad'); }
      else if (g.phase === 'promise') { strike(s, g, 'broken'); tell(s, g, 'no cumples y se plantan', 'bad'); }
      else { tell(s, g, 'vuelven al trabajo, sin olvidarlo', 'info'); end(s, g, 2); }
    }
  }
}
function keep(s: State, g: Group) {
  const ev = mark(s, 'kept', `Cumples lo prometido a «${TOPICS[g.topic].name}»`, 'good', g.ev ?? 0, X(g.site), Y(g.site));
  for (const c of members(s, g)) remember(s, c, 'kept', ev);
  tell(s, g, 'cumples y guardan la bandera', 'good');
  end(s, g, 3);
}
export const speaker = (s: State, g: Group) => s.citizens.find((c) => c.id === g.lead);
