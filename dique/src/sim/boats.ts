/**
 * Barges. Each one goes round its stops in order. At every stop it leaves its share of what it carries and picks up
 * what that stop is told to give. On the canal it goes through the sluices, which work as locks.
 */
import { rule } from './rules.ts';
import { GOODS, KIND, type Bag, type Kind, type Res } from './data.ts';
import { near, walk } from './agents.ts';
import { FED, feeds, pile, stored } from './economy.ts';
import { REACH, around, basin, reachOf, surging } from './hydro.ts';
import { route } from './path.ts';
import { called, waits } from './sea.ts';
import { buy, buys, nameOf, sell, townOf, wanted } from './trade.ts';
import { X, Y, add, get, has, isWater, type Barge, type Building, type State, type Town } from './state.ts';

/** How much fits, how long it waits for more, how long a lock takes, the water it spends and the least it needs to float. */
export const HOLD = 60, PATIENCE = 400, LOCK = 80, SPEND = 2, SHALLOW = 20;

export const docks = (s: State) => s.buildings.filter((b) => b.kind === 'dock' && b.tier > 0);
export const berths = (b: Building) => (b.tier >= 3 || KIND[b.kind].away ? 2 : 1);
/** Water right by a dock. */
export function berth(s: State, b: Building): number { let r = -1; around(b, (i) => { if (r < 0 && isWater(s, i)) r = i; }); return r; }
export const laden = (g: Barge) => Object.values(g.cargo).reduce((n, v) => n + v, 0);
const stopOf = (s: State, g: Barge) => get(s, g.stops[g.at]?.dock);
/** Barges tied up at a dock. One that is out of service lets the others in. */
const tied = (s: State, b: Building) => s.barges.filter((q) => q.phase === 'dock' && q.stops[q.at]?.dock === b.id && (q.on || (laden(q) > 0 && !q.stuck)));
const queue = (s: State, b: Building) => s.barges.filter((q) => q.phase === 'queue' && q.stops[q.at]?.dock === b.id).sort((p, q) => q.wait - p.wait || p.id - q.id);

/** What a barge leaves here: an even part for each stop until the next one that picks up the same thing. A village takes what it wants, no more. */
export function share(s: State, g: Barge): Bag {
  const l = g.stops, out: Bag = {}, here = townOf(s, l[g.at].dock);
  for (const r of Object.keys(g.cargo) as Res[]) {
    if (l[g.at].take.includes(r)) continue;
    if (here) { const n = Math.min(g.cargo[r]!, wanted(here, r)); if (n >= 1) out[r] = n; continue; }
    let k = 1; for (let j = 1; j < l.length && !l[(g.at + j) % l.length].take.includes(r); j++) { const t = townOf(s, l[(g.at + j) % l.length].dock); k += +(!t || wanted(t, r) >= 1); }
    out[r] = Math.ceil(g.cargo[r]! / k);
  }
  return out;
}

/** The sluice between two tiles of water, or -1. */
const sill = (s: State, a: number, b: number) => (s.elev[a] === s.elev[b] ? -1 : reachOf(s, s.elev[a] > s.elev[b] ? a : b));
function barred(s: State, g: Barge, r: number): Barge['stuck'] {
  const c = s.canal;
  if (surging(s)) return 'surge';
  if (c.gate[r] === 2) return 'open';
  if (c.level[r] < SHALLOW || (r < REACH.length - 1 && c.level[r + 1] < SHALLOW)) return 'dry';
  return s.barges.some((q) => q !== g && q.phase === 'lock' && q.lock === r) ? 'lock' : '';
}

/** How much more of this the stops ahead have room for. */
function room(s: State, g: Barge, r: Res): number { let n = -has(g.cargo, r); for (const t of g.stops) if (!t.take.includes(r)) { const b = get(s, t.dock); if (b) n += Math.max(0, pile(s, b, r) - has(b.stock, r)); } return n; }

export function boats(s: State) { for (const g of s.barges) sail(s, g); }
function sail(s: State, g: Barge) {
  if (s.tick % 20 === 0 && g.stops.some((t) => !get(s, t.dock))) { const now = g.stops[g.at]; g.stops = g.stops.filter((t) => get(s, t.dock)); g.at = Math.max(0, g.stops.indexOf(now)); if (!g.stops.includes(now)) cast(s, g, g.at); }
  const b = stopOf(s, g); g.moving = false;
  if (!b || g.stops.length < 2) { g.stuck = 'route'; g.path = []; if (g.phase !== 'lock') g.phase = 'sail'; return; }
  if (g.stuck === 'raid') { if (s.raiders.length) return; g.stuck = ''; }
  if (g.phase === 'lock') return pass(s, g);
  if (s.harbor && g.phase !== 'dock' && townOf(s, b.id)) return cast(s, g, g.at + 1);
  if (g.phase === 'dock') return moor(s, g, b);
  const line = queue(s, b), place = g.phase === 'queue' ? line.indexOf(g) : line.length, free = berths(b) - tied(s, b).length;
  if (g.phase === 'queue') { g.wait++; if (place < free) { g.phase = 'sail'; g.wait = 0; } return; }
  if (!g.path.length) {
    if (near(g, b, 2.5)) { if (place >= free) { g.phase = 'queue'; g.wait = 0; } else { g.phase = 'dock'; g.wait = 0; g.stuck = ''; g.leave = share(s, g); } return; }
    if (g.wait > 0) { g.wait--; return; }
    const p = route(s, g.x, g.y, b.x, b.y, b.w, b.h, 'boat'); if (!p) { g.stuck = 'way'; g.wait = 60; return; }
    g.path = p; if (!p.length) return;
  }
  // The queue forms along the way in, first come first served.
  if (place >= free && g.path.length <= 3 + 3 * place) { g.phase = 'queue'; g.wait = 0; return; }
  const r = sill(s, Math.round(g.y) * 128 + Math.round(g.x), g.path[0]);
  if (r >= 0) { g.stuck = barred(s, g, r); if (!g.stuck) { g.phase = 'lock'; g.lock = r; g.wait = LOCK; } return; }
  g.stuck = ''; walk(s, g, 'boat', (s.storm > 0 ? 0.6 : 1) * rule(s, 'barge'));
}
/** Inside a lock: it fills or empties with water from the basin above. */
function pass(s: State, g: Barge) {
  if (--g.wait > 0) return;
  const c = s.canal, r = g.lock, i = g.path.shift();
  c.level[r] = Math.max(0, c.level[r] - (SPEND / REACH[r].cap) * 100); if (r < REACH.length - 1) c.level[r + 1] += (SPEND / REACH[r + 1].cap) * 100;
  if (i !== undefined) { g.x = X(i); g.y = Y(i); }
  g.phase = 'sail'; g.wait = 0;
}
function moor(s: State, g: Barge, b: Building) {
  g.wait++; if (s.tick % 6) return;
  const t = townOf(s, b.id); if (t) return swap(s, g, t);
  g.out = false;
  const off = (Object.keys(g.leave) as Res[]).find((r) => has(g.leave, r) > 0 && has(g.cargo, r) > 0);
  g.stuck = off && stored(b) >= KIND.dock.store! ? 'full' : '';
  if (off && !g.stuck) { const n = Math.min(3, g.cargo[off]!, g.leave[off]!); add(g.cargo, off, -n); if (has(g.cargo, off) <= 0) delete g.cargo[off]; add(g.leave, off, -n); add(b.stock, off, n); g.wait = 0; return; }
  // Out of service it empties its hold and lets the others in.
  if (!g.on) { if (!g.stuck && laden(g) > 0) g.leave = { ...g.cargo }; return; }
  // A dock with no room left does not hold a barge for ever.
  if (g.stuck && g.wait > PATIENCE) return cast(s, g, g.at + 1);
  // It does not sail without the guards who are on their way, and with a fight waiting it does not stay to load.
  if (waits(s, g)) return;
  if (called(s, g)) return cast(s, g, g.at + 1);
  const n = laden(g), list = g.stops[g.at].take, take = list.filter((r) => has(b.stock, r) - b.floor >= 1 && room(s, g, r) >= 1).sort((p, q) => has(g.cargo, p) - has(g.cargo, q))[0];
  if (take && n < HOLD) { const k = Math.min(3, HOLD - n, Math.floor(room(s, g, take)), Math.floor(has(b.stock, take) - b.floor)); add(b.stock, take, -k); add(g.cargo, take, k); return; }
  // It waits for more only while someone further on has room for it, and the fuller it is the sooner it leaves.
  if (n >= HOLD || g.wait > PATIENCE * (1 - n / HOLD) || !list.some((r) => room(s, g, r) >= 1)) cast(s, g, g.at + 1);
}
/** At a village: first what they want, then what they give for it. */
function swap(s: State, g: Barge, t: Town) {
  g.stuck = '';
  const off = (Object.keys(g.leave) as Res[]).find((r) => has(g.leave, r) >= 1 && has(g.cargo, r) >= 1 && wanted(t, r) >= 1);
  if (off) { add(g.leave, off, -3); sell(s, t, g.cargo, off, 3); return; }
  g.leave = {};
  const n = laden(g), r = g.on && n < HOLD ? g.stops[g.at].take.filter((q) => buys(t, q) >= 1 && room(s, g, q) >= 1).sort((p, q) => has(g.cargo, p) - has(g.cargo, q))[0] : undefined;
  if (r) { buy(s, t, g.cargo, r, Math.min(3, Math.floor(HOLD - n), Math.floor(room(s, g, r)))); return; }
  // Whoever came to defend them stays until it is over.
  if (s.raiders.some((q) => q.prey === t.id && q.sent === g.id && q.phase !== 'away')) return;
  g.out = true; cast(s, g, g.at + 1);
}
/** Off to a stop. While they keep to the coast, the villages wait. */
function cast(s: State, g: Barge, at: number) { const l = g.stops.length; if (s.harbor) for (let k = 0; k < l && townOf(s, g.stops[at % l].dock); k++) at++; bound(g, l ? at % l : 0); }
export function bound(g: Barge, at: number) { g.at = at; g.phase = g.phase === 'lock' ? 'lock' : 'sail'; if (g.phase !== 'lock') { g.path = []; g.wait = 0; } g.leave = {}; }

// ---------------------------------------------------------------- Orders

export function addStop(g: Barge, dock: number): string {
  if (g.stops.length >= 6) return 'Seis paradas como mucho';
  if (g.stops[g.stops.length - 1]?.dock === dock || g.stops[0]?.dock === dock) return 'Ya para ahí antes de seguir';
  g.stops.push({ dock, take: [] }); return '';
}
export function dropStop(g: Barge, k: number) {
  if (g.stops.length <= 2) return;
  const now = g.stops[g.at]; g.stops.splice(k, 1);
  if (g.stops.includes(now)) g.at = g.stops.indexOf(now); else bound(g, k % g.stops.length);
  // What every stop picks up would never be left anywhere.
  const last = g.stops[g.stops.length - 1]; last.take = last.take.filter((r) => !g.stops.every((t) => t.take.includes(r)));
}
export function toggleGood(g: Barge, k: number, r: Res): string {
  const t = g.stops[k]; if (!t) return '';
  if (t.take.includes(r)) { t.take = t.take.filter((q) => q !== r); return ''; }
  if (g.stops.every((q) => q === t || q.take.includes(r))) return 'Alguna parada tiene que quedárselo';
  t.take = GOODS.filter((q) => q === r || t.take.includes(q)); return '';
}

/** Clean water and meals from the stop nearest home to all the others, for whoever lives far away. Asked again, it stops. */
export function ferry(s: State, g: Barge): string {
  if (g.stops.some((t) => FED.every((r) => t.take.includes(r)))) { for (const t of g.stops) t.take = t.take.filter((r) => !FED.includes(r)); return ''; }
  const h = s.buildings.find((b) => b.kind === 'command'), far = (t: Barge['stops'][number]) => { const b = get(s, t.dock); return b && h && !KIND[b.kind].away ? Math.abs(b.x - h.x) + Math.abs(b.y - h.y) : 999; };
  const home = [...g.stops].sort((p, q) => far(p) - far(q))[0]; if (!home) return 'Necesita dos muelles';
  for (const t of g.stops) if (!townOf(s, t.dock)) { const own = t.dock === home.dock; t.take = GOODS.filter((r) => (FED.includes(r) ? own : t.take.includes(r))); }
  return '';
}
/** Water and meals on the docks where some barge leaves them. */
export const ferried = (s: State) => docks(s).filter((b) => feeds(s, b, 'water')).reduce((n, b) => n + FED.reduce((m, r) => m + has(b.stock, r), 0), 0);

// ---------------------------------------------------------------- Words

const NAMED: [Kind, string][] = [['quarry', 'de la cantera'], ['scrapyard', 'del desguace'], ['command', 'de casa'], ['warehouse', 'de casa'], ['greenhouse', 'de la huerta']];
/** A name anyone can place on the map: by the basin of the canal or by what stands beside it. */
export function dockName(s: State, b: Building): string {
  const t = townOf(s, b.id); if (t) return nameOf(t);
  const call = (d: Building) => {
    const r = basin(s, d); if (r >= 0) return r ? `del ${REACH[r].name.toLowerCase()}` : 'de la presa';
    let best = 'de la orilla', top = 15; for (const [k, n] of NAMED) for (const q of s.buildings) if (q.kind === k && q.tier) { const l = Math.abs(q.x - d.x) + Math.abs(q.y - d.y); if (l < top) { top = l; best = n; } }
    return best;
  };
  const n = call(b), same = s.buildings.filter((q) => q.kind === 'dock' && call(q) === n), k = same.indexOf(b);
  return `Muelle ${n}${k > 0 ? ` ${k + 1}` : ''}`;
}
const WHY: Record<Exclude<Barge['stuck'], ''>, string> = {
  route: 'Necesita dos muelles', way: 'No hay agua hasta el muelle', open: 'La compuerta abierta del todo no deja pasar', surge: 'Espera a que pase la riada',
  dry: 'El canal va demasiado bajo', lock: 'Espera su turno en la compuerta', full: 'El muelle está lleno', raid: 'La están saqueando',
};
export function doing(s: State, g: Barge): string {
  if (g.stuck) return WHY[g.stuck];
  const b = stopOf(s, g), t = b && townOf(s, b.id), n = b ? dockName(s, b).replace('Muelle', 'muelle') : '';
  if (g.phase === 'lock') return 'Cambia de nivel en la compuerta';
  if (t) return g.phase === 'queue' ? `Espera su turno en ${n}` : g.phase === 'sail' ? `Va a ${n}` : `Hace trueque en ${n}`;
  if (g.phase === 'queue') return `Hace cola en el ${n}`;
  if (g.phase === 'sail') return `Va al ${n}`;
  return (Object.keys(g.leave) as Res[]).some((r) => has(g.leave, r) > 0 && has(g.cargo, r) > 0) ? `Descarga en el ${n}` : g.on ? `Carga en el ${n}` : `Parada en el ${n}`;
}
export const waiting = (s: State, b: Building) => queue(s, b).length;
