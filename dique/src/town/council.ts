/**
 * Whoever governs when the mayor only gives general orders: every few days it looks at what is worst and does one thing about it,
 * keeping some money aside. It plays by the same rules as a person, so the tests use it to measure the game.
 */
import { next } from '../sim/rng.ts';
import { LOANS, SERVICE, WAGE, ZONES, type Care, type ServiceId, type Zone } from './data.ts';
import { GX, GY, apply, at, cannot, clear, door, draftZone, net, plan, put, say, shore, tiles, type City, type Lot, street } from './city.ts';
import { near } from './economy.ts';
import { care } from './life.ts';
import { borrow } from './events.ts';

/** Blocks of the grid that touch a street already there: where the city can go next. */
function* blocks(c: City): Generator<[number, number]> { const q = net(c); for (let by = 0; by < 25; by++) for (let bx = 0; bx < 13; bx++) { const x = bx * GX + 4, y = by * GY + 2; let on = false; for (let u = x; u <= x + GX && !on; u++) if (q.on[at(u, y)] || q.on[at(u, y + GY)]) on = true; for (let v = y; v <= y + GY && !on; v++) if (q.on[at(x, v)] || q.on[at(x + GX, v)]) on = true; if (on && x + GX < 126 && y + GY < 126) yield [x, y]; } }
export function area(c: City, z: Zone): boolean {
  const q = net(c), hs = c.lots.filter((l) => l.kind === 'home'), hx = hs.reduce((n, l) => n + l.x, 0) / Math.max(1, hs.length), hy = hs.reduce((n, l) => n + l.y, 0) / Math.max(1, hs.length); let top = -1e9, best: [number, number] | null = null;
  for (const [x, y] of blocks(c)) {
    let free = 0, rich = 0, value = 0, smoke = 0, sky = 0, homes = 0; for (let v = y + 1; v < y + GY; v++) for (let u = x + 1; u < x + GX; u++) { const i = at(u, v); if (c.zone[i] || q.occ[i] || c.road[i] || c.ground[i] === 7 || c.ground[i] === 2) continue; free++; rich += c.rich[i]; value += q.value[i]; smoke += c.smoke[i]; if (c.elev[i] !== c.elev[at(x + 1, y + 1)]) sky++; }
    if (free < 14) continue; for (const l of c.lots) if (l.kind === 'home' && Math.hypot(l.x - x - 4, l.y - y - 2) < 9) homes++; let work = 0; for (const l of c.lots) if (l.kind === 'work' && Math.hypot(l.x - x - 4, l.y - y - 2) < 10) work++;
    const n = near(c, { x, y, w: GX, h: GY } as Lot).n, far = Math.hypot(x + 4 - hx, y + 2 - hy), s = free * 0.6 - sky * 1.5 - far * (z === 'home' ? 0.7 : 0.75) + (z === 'home' ? value / free - (smoke / free) * 14 - work * 5 : z === 'farm' ? (rich / free) * 0.9 - homes : z === 'work' ? Math.min(26, n / 80) - homes * 2.2 + work * 2 : homes * 2 - (smoke / free) * 6) + next(c) * 4;
    if (s > top) { top = s; best = [x, y]; }
  }
  if (!best) return false; const d = draftZone(c, z, best[0], best[1], best[0] + GX, best[1] + GY); if (d.cost > c.cash - plan(c).save * 0.4) return false; if (!apply(c, d)) return false; say(c, `Barrio nuevo: ${{ home: 'viviendas', shop: 'tiendas', work: 'talleres', farm: 'huertas' }[z]}`, 'info', { x: best[0] + 4, y: best[1] + 2 }); return true;
}
/** The best free spot for something, near where it is needed. */
export function spot(c: City, id: ServiceId, tx: number, ty: number, r = 26): [number, number] | null {
  const s = SERVICE[id]; let best: [number, number] | null = null, top = 1e9;
  for (let y = Math.max(1, ty - r); y < Math.min(126, ty + r); y++) for (let x = Math.max(1, tx - r); x < Math.min(125, tx + r); x++) { const d = Math.abs(x - tx) + Math.abs(y - ty); if (d >= top || (s.shore && !shore(c, x, y, s.w, s.h)) || !clear(c, x, y, s.w, s.h)) continue; let bad = 0; for (const i of tiles({ x, y, w: s.w, h: s.h })) if (c.zone[i]) bad += 1.5; if (d + bad >= top || door(c, x, y, s.w, s.h) < 0) continue; const no = cannot(c, id, x, y); if (no && !no.startsWith('Faltan')) continue; top = d + bad; best = [x, y]; } return best;
}
const soon = (c: City, id: ServiceId) => c.lots.some((l) => l.kind === id && !l.lv);
function build(c: City, id: ServiceId, x: number, y: number, r = 26): boolean { const s = SERVICE[id]; if (c.rank < s.rank || soon(c, id) || c.cash < s.cost + plan(c).save * 0.35) return false; const p = spot(c, id, Math.round(x), Math.round(y), r); if (!p || !put(c, id, p[0], p[1])) return false; say(c, `En obras: ${s.name.toLowerCase()}`, 'info', { x: p[0], y: p[1] }); return true; }
export function govern(c: City) {
  const homes = c.lots.filter((l) => l.kind === 'home' && l.n), folk = homes.reduce((n, l) => n + l.n, 0), cx = homes.length ? homes.reduce((n, l) => n + l.x, 0) / homes.length : 48, cy = homes.length ? homes.reduce((n, l) => n + l.y, 0) / homes.length : 62, p = c.plan, q = net(c);
  const m = c.past.at(-1), bill = m ? Object.values(m.out).reduce((a, b) => a + b, 0) - (m.out.build ?? 0) : 300, safe = plan(c).save * 0.4 + bill * 1.5, left = m ? Object.values(m.in).reduce((a, b) => a + b, 0) - Object.values(m.out).reduce((a, b) => a + b, 0) + (m.out.build ?? 0) - (m.in.gift ?? 0) : 1; const poor = c.past.length > 3 && left < -60 && c.cash < 4000, runs = (id: ServiceId) => SERVICE[id].keep + SERVICE[id].jobs * WAGE[SERVICE[id].tier], soonest = c.lots.reduce((n, l) => n + (!l.lv && l.kind in SERVICE ? runs(l.kind as ServiceId) : 0), 0), bear = (id: ServiceId) => left - soonest - runs(id) > -Math.max(0, c.cash - SERVICE[id].cost - safe) / 45;
  // Money first: when it runs short, taxes go up and offices tighten their belts; when there is plenty, the other way round.
  if (c.past.length > 3) { const thin = c.cash < bill * 1.2 && left < bill * 0.08, fat = c.cash > bill * 5 && left > 0; if (thin || fat) { for (const z of ZONES) c.tax[z] = Math.max(8, Math.min(12, c.tax[z] + (thin ? 1 : -1) * 0.5)); for (const d of Object.keys(c.budget) as (keyof City['budget'])[]) c.budget[d] = Math.max(0.7, Math.min(1, c.budget[d] + (thin ? -0.1 : 0.1))); } if (c.cash < 0 && c.red > 1 && c.loans.length < 2) borrow(c, LOANS[c.rank > 2 ? 1 : 0].sum); }
  if (c.power.used * 1.18 > c.power.made) { const id: ServiceId = p === 'clean' ? (c.rank ? 'solar' : 'turbine') : folk > 260 && c.power.used - c.power.made > 40 ? (p === 'live' && c.rank ? 'solar' : 'generator') : c.rank ? 'solar' : 'turbine'; const w = c.lots.find((l) => l.kind === 'work'); if (build(c, id, id === 'generator' && w ? w.x : cx, (id === 'generator' && w ? w.y : cy) - 8, 34)) return; }
  if (c.water.used * 1.15 > c.water.made && bank(c, 'pump', cx, cy)) return;
  if (poor) return;
  if (c.rank) {
    if (c.waste > folk * 1.2 && c.lots.filter((l) => l.kind === 'recycler').length * 400 < folk * 1.15 && bear('recycler') && build(c, 'recycler', cx + 10, cy, 34)) return; if (c.water.clean < c.water.used * 0.8 && folk > 160 && bear('purifier') && build(c, 'purifier', cx + 8, cy, 34)) return;
    // One of each before a second of any, and the purse stays shut until the next one can be paid.
    if (folk > 130) for (const id of ['clinic', 'school', 'fire', 'guard'] as ServiceId[]) if (c.rank >= SERVICE[id].rank && !c.lots.some((l) => l.kind === id) && (id === 'clinic' || id === 'school' || folk > 300)) { if (left > -120 || c.cash > 5000) { build(c, id, cx, cy, 30); return; } break; }
    const order: [ServiceId, Care, number][] = [['clinic', 'health', 0.42], ['school', 'school', 0.42], ['fire', 'fire', 0.3], ['guard', 'safe', 0.35], ['square', 'fun', 0.35], ['hospital', 'health', 0.6], ['college', 'school', 0.0], ['arena', 'fun', 0.55]];
    for (const [id, k, low] of order) { if (c.rank < SERVICE[id].rank || !bear(id) || (p === 'thrift' && !['clinic', 'school', 'fire'].includes(id))) continue; if (id === 'college') { if (!c.lots.some((l) => l.kind === id) && c.cash > 14000 && build(c, id, cx, cy, 40)) return; continue; } const bare = homes.filter((h) => care(c, h, k) < low + (p === 'live' ? 0.1 : 0)), n = bare.reduce((a, l) => a + l.n, 0); if (n < Math.max(45, folk * (p === 'live' ? 0.2 : 0.32)) || (id === 'square' && c.lots.filter((l) => l.kind === id).length > folk / (p === 'live' ? 180 : 300))) continue; const w = bare[Math.floor(next(c) * bare.length)]; if (build(c, id, w.x, w.y, 16)) return; }
    if (c.rank > 1 && !c.lots.some((l) => l.kind === 'dock') && c.cash > 6500 && bank(c, 'dock', cx, cy)) return;
  }
  if (c.cash < Math.max(plan(c).save, safe)) return;
  if ((p === 'clean' || p === 'live') && next(c) < 0.5) { const h = homes.filter((l) => c.smoke[at(l.x, l.y)] > 1.2 || care(c, l, 'fun') < 0.2); if (h.length) { const w = h[Math.floor(next(c) * h.length)]; if (build(c, c.smoke[at(w.x, w.y)] > 1.2 ? 'grove' : 'park', w.x, w.y, 7)) return; } }
  const zs = (['home', 'work', 'farm', 'shop'] as Zone[]).filter((z) => c.want[z] > (p === 'thrift' ? 0.45 : 0.2) && q.free[z].length < 10 + folk / 60).sort((a, b) => c.want[b] - c.want[a]); if (zs.length && area(c, zs[0])) return;
  const jam: [number, number][] = []; for (let i = 0; i < c.road.length; i++) if (c.road[i] === 1 && c.traffic[i] > 95) jam.push([i, 3]); if (jam.length && c.cash > 3000 + jam.length * 12) apply(c, { zone: [], road: jam.slice(0, 40), wipe: [], cost: Math.min(40, jam.length) * 12, note: '' });
}
/** What has to touch the water may be far: the nearest good bank, even if a street has to be brought to it. */
export function far(c: City, id: ServiceId, cx: number, cy: number): [number, number] | null {
  const s = SERVICE[id], l: [number, number, number][] = []; for (let y = 1; y < 125; y++) for (let x = 1; x < 125; x++) if (shore(c, x, y, s.w, s.h) && clear(c, x, y, s.w, s.h)) l.push([x, y, Math.abs(x - cx) + Math.abs(y - cy) + (c.zone[at(x, y)] ? 3 : 0)]);
  l.sort((a, b) => a[2] - b[2]); for (const [x, y] of l.slice(0, 12)) if (/^(Faltan|$)/.test(cannot(c, id, x, y))) return [x, y]; return null;
}
function bank(c: City, id: ServiceId, cx: number, cy: number): boolean {
  if (c.rank < SERVICE[id].rank || soon(c, id)) return false; const p = far(c, id, cx, cy); if (!p || c.cash < SERVICE[id].cost + (street(c, id, ...p)?.cost ?? 0) + 200 || !put(c, id, ...p)) return false; say(c, `En obras: ${SERVICE[id].name.toLowerCase()}`, 'info', { x: p[0], y: p[1] }); return true;
}
