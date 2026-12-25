/**
 * What an attack leaves behind: which buildings fell, what they gave the city, and how to put them back.
 * Nothing goes up again on its own: there is little to build with, and what goes first is the player's to say.
 */
import { DAY, KIND, RES_INFO, TIERS, UPGRADE, VITAL, WALLS, type Bag, type Kind, type Res } from './data.ts';
import { cannotPlace, place } from './world.ts';
import { lately, mark } from './chronicle.ts';
import { lay } from './sim.ts';
import { stain } from './scars.ts';
import { D, at, has, say, type Building, type Fallen, type State } from './state.ts';

const MALE = /^(invernadero|aerogenerador|digestor|mercado|taller|desguace|almacén|muelle|generador)/;
export const male = (k: Kind) => MALE.test(KIND[k].name.toLowerCase());
/** «la bomba», «el taller de piezas», «las viviendas». */
export const the = (k: Kind) => { const n = KIND[k].name.toLowerCase(); return `${/^(viviendas|placas)/.test(n) ? 'las' : male(k) ? 'el' : 'la'} ${n}`; };
/** The ending of a verb for it: levantarla, levantarlo, levantarlas. */
export const it = (k: Kind) => (/^(viviendas|placas)/i.test(KIND[k].name) ? 'las' : male(k) ? 'lo' : 'la');

const many = (k: Kind) => it(k) === 'las';
/** «Cayó la bomba», «Cayeron las viviendas»; and the same as it happens. */
export const down = (k: Kind, now = false) => `${now ? (many(k) ? 'Caen' : 'Cae') : many(k) ? 'Cayeron' : 'Cayó'} ${the(k)}`;

const yields = (k: Kind, r: Res) => Math.max(0, ...(KIND[k].recipes ?? []).map((q) => (q.out[r] ?? 0) / q.ticks));
const main = (k: Kind) => { const o = KIND[k].recipes?.[0]?.out; return o ? (Object.keys(o) as Res[])[0] : undefined; };
/** How much of what the city makes of its main thing comes from this one, from 0 to 1. */
export function share(s: State, b: Building): number {
  const k = KIND[b.kind], r = main(b.kind), up = s.buildings.filter((q) => q.tier > 0 && !KIND[q.kind].away), eff = (q: Building) => TIERS[q.tier].eff;
  const sum = (f: (q: Building) => number) => f(b) / Math.max(1e-9, up.reduce((n, q) => n + f(q), 0));
  if (k.gen) return sum((q) => (KIND[q.kind].gen ?? 0) * eff(q));
  if (r) return sum((q) => yields(q.kind, r) * eff(q));
  return k.beds ? sum((q) => KIND[q.kind].beds ?? 0) : 0;
}
/** What is gone with it, in a few words. */
export function did(f: Fallen): string {
  const k = KIND[f.kind], r = main(f.kind), n = Math.round(f.share * 100), all = n >= 98;
  if (k.gen) return `${all ? 'Daba toda' : `Daba el ${n} % de`} la luz`;
  if (r) return all ? `No queda nadie que haga ${RES_INFO[r].name.toLowerCase()}` : `Hacía el ${n} % de ${RES_INFO[r].name.toLowerCase()}`;
  return k.beds ? `Dormían ${k.beds} personas` : f.kind === 'tower' ? 'Cubría este lado del muro' : k.text;
}
/** What hurts most first. */
const weight = (f: Fallen) => (VITAL.includes(f.kind) ? 1 : 0) + f.share + (f.kind === 'tower' ? 0.3 : 0);
export const worst = (s: State): Fallen[] => [...s.fallen].sort((a, b) => weight(b) - weight(a) || a.id - b.id);
export const covers = (f: { x: number; y: number; w: number; h: number }, x: number, y: number) => x >= f.x && x < f.x + f.w && y >= f.y && y < f.y + f.h;

/** Half of everything that was put into it. The rest is still there, under the rubble. */
export function price(f: Fallen): Bag {
  const base = KIND[f.kind].cost, l: Bag = {};
  for (const c of [base, ...UPGRADE.slice(2, f.tier + 1)]) for (const r of Object.keys(c) as Res[]) l[r] = has(l, r) + c[r]!;
  for (const r of Object.keys(l) as Res[]) { const n = Math.max(base[r] ? 1 : 0, Math.floor(l[r]! / 2)); if (n) l[r] = n; else delete l[r]; }
  return l;
}
/** Remembers a building the moment before it is lost. */
export function fell(s: State, b: Building) {
  if (b.kind === 'pile' || !b.tier) return;
  const f: Fallen = { id: s.id++, kind: b.kind, x: b.x, y: b.y, w: b.w, h: b.h, turned: b.turned, tier: b.tier, t: s.tick, share: share(s, b), ...(b.fell && { times: b.fell.n }) };
  s.fallen.push(f); mark(s, `fell:${b.kind}`, `${down(b.kind)}. ${did(f)}`, 'bad', s.wave ? lately(s, ['breach', 'wave'], 1) : 0, b.x, b.y); say(s, `${down(b.kind, true)}. ${did(f)}`, 'bad', b.x, b.y);
}
/** Puts it back where it was and as it was. In a hurry, it gets material and hands before anything else until it is up. Returns why it cannot be done, or nothing. */
export function raise(s: State, id: number, hurry = true): string {
  const f = s.fallen.find((q) => q.id === id); if (!f) return 'Ya no está';
  if (s.foes.length) return 'Con el ataque encima no se puede';
  const no = cannotPlace(s, f.kind, f.x, f.y, f.turned); if (no) return no;
  const b = place(s, f.kind, f.x, f.y, 0, f.turned); s.works = s.works.filter((w) => D(s).occ[w.i] !== b.id);
  b.site = { to: f.tier, need: price(f), got: {}, progress: 0, work: 40 + b.w * b.h * 15 }; b.raised = true; b.fell = { n: (f.times ?? 0) + 1, t: f.t }; if (hurry) b.priority = 2;
  s.fallen = s.fallen.filter((q) => q !== f); return '';
}
/** Takes the rubble away. The ground keeps the shape of what stood there. */
export const clear = (s: State, id: number) => { const f = s.fallen.find((q) => q.id === id); if (f) for (let y = f.y; y < f.y + f.h; y++) for (let x = f.x; x < f.x + f.w; x++) stain(s, at(x, y), 2); s.fallen = s.fallen.filter((q) => q.id !== id); };

/** What a site still needs that nobody has anywhere. */
export function lacking(s: State, b: Building): { r: Res; n: number } | null {
  if (b.site) for (const r of Object.keys(b.site.need) as Res[]) {
    const n = b.site.need[r]! - has(b.site.got, r); if (n < 0.01) continue;
    const free = s.buildings.reduce((m, q) => m + (KIND[q.kind].away || !q.tier ? 0 : has(q.stock, r)), 0) + [...s.citizens, ...s.carts].reduce((m, c) => m + (c.carry?.res === r ? c.carry.n : 0), 0);
    if (free < 1) return { r, n: Math.ceil(n) };
  }
  return null;
}

/** Stretches of wall that were broken and nobody has closed or ordered closed. */
export const holes = (s: State) => s.holes.filter((h) => !s.wall[h.i] && !D(s).occ[h.i] && !s.works.some((w) => w.i === h.i));
export function mend(s: State): string {
  let why = ''; for (const h of holes(s)) why = lay(s, h.gate ? 'gate' : 'wall', h.i, Math.min(h.tier, WALLS.length - 1)) || why;
  s.holes = holes(s); return why;
}
/** Something the city cannot do without, still standing but not for long. */
export const shaky = (s: State): Building | undefined => s.buildings.filter((b) => b.tier > 0 && !b.pin && b.hp < b.maxHp * 0.45 && VITAL.includes(b.kind)).sort((a, b) => share(s, b) - share(s, a) || a.id - b.id)[0];
/** When they come back, if they do. */
export const soon = (s: State) => (s.autoWaves && s.nextWave > s.tick ? (s.nextWave - s.tick) / DAY : 0);
