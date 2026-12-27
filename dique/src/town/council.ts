/**
 * The council, for whoever wants to look away for a while: each morning it does the most urgent thing with the same tools a person has.
 * The tests use it to measure the game.
 */
import { next } from './rng.ts';
import { GOODS, SERVICE, type Sector, type ServiceId, type Zone } from './data.ts';
import { GX, GY, apply, at, cannot, clear, door, draftZone, net, put, say, shore, sites, tiles, type City, type Lot } from './city.ts';
import { demand } from './growth.ts';
import { care, has } from './life.ts';

/** Blocks of the grid that touch a street already there: where the city can go next. */
function* blocks(c: City): Generator<[number, number]> { const q = net(c); for (let by = 0; by < 25; by++) for (let bx = 0; bx < 13; bx++) { const x = bx * GX + 4, y = by * GY + 2; let on = false; for (let u = x; u <= x + GX && !on; u++) if (q.on[at(u, y)] || q.on[at(u, y + GY)]) on = true; for (let v = y; v <= y + GY && !on; v++) if (q.on[at(x, v)] || q.on[at(x + GX, v)]) on = true; if (on && x + GX < 126 && y + GY < 126) yield [x, y]; } }
export function area(c: City, z: Zone): boolean {
  const q = net(c), h = c.lots[0], near = (k: Lot['kind'], x: number, y: number) => c.lots.filter((l) => l.kind === k && Math.hypot(l.x - x - 4, l.y - y - 2) < 10).length; let top = -1e9, best: [number, number] | null = null;
  for (const [x, y] of blocks(c)) { let free = 0, rich = 0, smoke = 0, off = 0; for (let v = y + 1; v < y + GY; v++) for (let u = x + 1; u < x + GX; u++) { const i = at(u, v); if (c.zone[i] || q.occ[i] || c.road[i] || c.ground[i] === 7 || c.ground[i] === 2) continue; free++; rich += c.rich[i]; smoke += c.smoke[i]; if (c.elev[i] !== c.elev[at(x + 1, y + 1)]) off++; } if (free < 14) continue; const s = free * 0.6 - off * 1.5 - Math.hypot(x + 4 - h.x, y + 2 - h.y) * 0.75 + (z === 'home' ? (-smoke / free) * 14 - near('work', x, y) * 5 : z === 'farm' ? (rich / free) * 0.5 : z === 'work' ? -near('home', x, y) * 2.2 : near('home', x, y) * 2) + next(c) * 3; if (s > top) { top = s; best = [x, y]; } }
  if (!best) return false; const d = draftZone(c, z, best[0], best[1], best[0] + GX, best[1] + GY); if (d.cost > c.cash - 150 || !apply(c, d)) return false; say(c, `Barrio nuevo: ${{ home: 'viviendas', shop: 'mercado', work: 'talleres', farm: 'huertas' }[z]}`, 'info', { x: best[0] + 4, y: best[1] + 2 }); return true;
}
/** The best free spot for something, near where it is needed. What has to touch the water may be far: a street is brought to it. */
export function spot(c: City, id: ServiceId, tx = c.lots[0].x, ty = c.lots[0].y, r = 34): [number, number] | null {
  const s = SERVICE[id], l: [number, number, number][] = []; if (s.shore) r = 80; for (let y = Math.max(1, ty - r); y < Math.min(126, ty + r); y++) for (let x = Math.max(1, tx - r); x < Math.min(125, tx + r); x++) { if ((s.shore && !shore(c, x, y, s.w, s.h)) || !clear(c, x, y, s.w, s.h) || (!s.shore && door(c, x, y, s.w, s.h) < 0)) continue; let bad = 0; for (const i of tiles({ x, y, w: s.w, h: s.h })) if (c.zone[i]) bad += 1.5; l.push([x, y, Math.abs(x - tx) + Math.abs(y - ty) + bad]); } l.sort((a, b) => a[2] - b[2]);
  for (const [x, y] of l.slice(0, 12)) if (/^(Faltan|$)/.test(cannot(c, id, x, y))) return [x, y]; return null;
}
const soon = (c: City, id: ServiceId) => c.lots.some((l) => l.kind === id && !l.lv);
/** Only what can be paid for and brought without leaving everything else without material. */
function build(c: City, id: ServiceId, x?: number, y?: number): boolean { const s = SERVICE[id]; if (c.rank < s.rank || soon(c, id) || sites(c).filter((l) => !(l.kind in { home: 1, farm: 1, work: 1, shop: 1 })).length > c.rank + 1 || (c.pile.food < c.folk.length && sites(c).filter((l) => l.kind === 'farm' && !l.lv).length > 2) || GOODS.some((g) => s.need[g] > c.pile[g] + 40)) return false; const p = spot(c, id, x, y); return !!p && !!put(c, id, p[0], p[1]); }
export function labour(c: City) { const n = c.folk.filter((p) => p.age >= 14 && p.age < 74).length, w = c.want, set = (s: Sector, k: number) => (w[s] = Math.max(1, Math.round(k))); const open = sites(c).length; set('build', Math.min(n * 0.28, 3 + open * 0.9)); set('gather', Math.min(n * 0.28, 3 + n * (c.pile.wood < 40 || c.pile.scrap < 40 ? 0.15 : c.pile.wood > c.aim.wood && c.pile.scrap > c.aim.scrap ? 0.02 : 0.07))); w.land = Math.floor(n * 0.06); }
export function govern(c: City) {
  labour(c); const n = c.folk.length, q = net(c), d = demand(c), e = c.light, w = c.water;
  for (const z of ['home', 'farm', 'work', 'shop'] as Zone[]) if (d[z] > 0.1 && q.free[z].length < 8 + n / 25) { area(c, z); break; }
  const power = c.lots.reduce((t, l) => t + (l.lv ? { solar: 7, turbine: 4.5, wheel: 8, digester: 5, hall: 4 }[l.kind as 'solar'] ?? 0 : 0), 0), need = n * 0.17 + c.lots.filter((l) => l.kind === 'work' || l.kind === 'shop').length * 0.8;
  if (power < need * (e.home < 0.85 ? 2.2 : 1.3) && build(c, n < 60 || next(c) < 0.6 ? 'turbine' : 'solar')) return; if (has(c, 'solar') && e.room < n * 1.6 && build(c, 'battery')) return;
  if (w.used * 1.15 > w.made && build(c, 'pump')) return; const home = c.lots.filter((l) => l.kind === 'home' && l.lv), pick = home[Math.floor(next(c) * home.length)]; if (!pick) return;
  if (care(c, pick, 'fun') < 0.3 && n > 26 && build(c, 'square', pick.x, pick.y)) return; if (n > 40 && c.lots.filter((l) => l.kind === 'store').length < Math.ceil(n / 160) && build(c, 'store')) return;
  for (const [id, k, low] of [['square', 'fun', 0.3], ['clinic', 'health', 0.35], ['school', 'school', 0.35]] as const) if (n > 30 && care(c, pick, k) < low && build(c, id, pick.x, pick.y)) return;
  for (const id of ['reeds', 'kitchen', 'nursery', 'repair', 'cistern', 'grove', 'dock', 'arena', 'mother'] as ServiceId[]) if (!has(c, id) && n > 45 && build(c, id)) return; if (w.clean < 0.7 && n > 60 && build(c, 'reeds')) return; if (next(c) < 0.3) build(c, next(c) < 0.5 ? 'park' : 'grove', pick.x, pick.y);
}
