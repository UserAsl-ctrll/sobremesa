/** How a quarter fills up: what is missing, who starts something, what gets better, who comes and who leaves. */
import { next } from './rng.ts';
import { BEDS, GOOD, GOODS, HOUR, RAISE, SERVES, ZONES, pile, type Fac, type Pile, type Zone } from './data.ts';
import { clear, door, earn, get, isZone, living, make, net, owed, say, sites, size, staff, type City, type Lot, type Person } from './city.ts';
import { child, family, go, posts } from './folk.ts';
import { remember } from './memory.ts';
import { care, smog } from './life.ts';

export const beds = (l: Lot) => BEDS[size(l) > 1 ? 1 : 0][l.lv];
/** Without a finished roof: a plot with four stakes is not a home yet. */
export const homeless = (c: City) => { const ok = new Set(c.lots.filter((l) => l.kind === 'home' && l.lv).map((l) => l.id)); return c.folk.filter((p) => !ok.has(p.home)).length; };
export const spare = (c: City) => c.lots.reduce((n, l) => n + (l.kind === 'home' && l.lv ? Math.max(0, beds(l) - living(c, l).length) : 0), 0);
export const idle = (c: City) => c.folk.filter((p) => !p.work && !child(p) && p.age < 74).length;
/** What people miss of each kind of quarter, from -1, there is too much, to 1. */
export function demand(c: City): Record<Zone, number> {
  const n = c.folk.length, sum = (z: Zone, f: (l: Lot) => number) => c.lots.reduce((t, l) => t + (l.kind === z ? f(l) : 0), 0), full = (l: Lot) => (l.lv ? posts(l) : size(l) > 1 ? 3 : 1), k = (x: number) => Math.max(-1, Math.min(1, x));
  const coming = sum('home', (l) => (l.lv ? 0 : size(l) > 1 ? 8 : 3)), feeds = sum('farm', (l) => full(l) * [4.6, 4.8, 7.5, 12][l.lv]) * (0.6 + 0.4 * c.water.farm), soon = sum('work', (l) => (l.lv ? 0 : size(l) > 1 ? 3 : 1)), serves = sum('shop', (l) => (l.lv ? posts(l) : 1) * SERVES);
  return { home: k((homeless(c) + 4 + mean(c) / 12 - spare(c) - coming) / 12), farm: k((n * 1.25 - feeds) / Math.max(8, n * 0.35)), shop: n < 24 ? 0 : k((n - serves) / 26), work: k((idle(c) - soon - 1) / 6 + (c.pile.parts + 10 < owed(c).parts ? 0.4 : 0) - (c.pile.parts > c.aim.parts * 3 + 60 ? 0.7 : 0) - (c.pile.scrap < 5 ? 0.5 : 0)) };
}
const mean = (c: City) => c.folk.reduce((n, p) => n + p.mood, 0) / Math.max(1, c.folk.length);
export const cost = (l: Lot, lv: number): Pile => { const r = RAISE[l.kind as Zone][lv].need, k = size(l) > 1 ? 3 : 1; return pile(0, r.wood * k, r.scrap * k, r.parts * k); };
export const bill = (p: Pile) => GOODS.reduce((n, g) => n + p[g] * GOOD[g].ask, 0);
/** A plot for it, close to somebody or to the middle: four tiles if they fit and it has to be big. */
function plot(c: City, z: Zone, wide: boolean, near: { x: number; y: number }): Lot | null {
  const q = net(c), k = ZONES.indexOf(z) + 1; let top = -1e9, best: [number, number, number] | null = null; const l = q.free[z];
  for (const i of l) { const x = i % 128, y = (i / 128) | 0; for (const s of wide ? [2, 1] : [1]) { if (s === 2 && ![i, i + 1, i + 128, i + 129].every((j) => c.zone[j] === k)) continue; if (!clear(c, x, y, s, s) || door(c, x, y, s, s) < 0) continue; const v = (s === 2 ? 14 : 0) - Math.hypot(x - near.x, y - near.y) * 0.8 + (z === 'farm' ? c.rich[i] * 0.25 : z === 'home' ? -c.smoke[i] * 6 + c.life[i] : 0) + next(c) * 3; if (v > top) { top = v; best = [x, y, s]; } break; } }
  if (!best) return null; const [x, y, s] = best, r = RAISE[z][1], f = s === 2 ? 3 : 1; return make(c, z, x, y, s, s, pile(0, r.need.wood * f, r.need.scrap * f, r.need.parts * f), r.hours * f);
}
/** Families without a roof take the beds there are, and if there are none, start their own. */
export function settle(c: City) {
  const hall = c.lots.find((l) => l.kind === 'hall')!, fams = new Map<string, Person[]>(); for (const p of c.folk) if (!p.home) { const l = fams.get(p.fam); if (l) l.push(p); else fams.set(p.fam, [p]); }
  for (const l of fams.values()) { const room = c.lots.filter((h) => h.kind === 'home' && (h.lv ? beds(h) : size(h) > 1 ? 8 : 3) - living(c, h).length >= l.length).sort((a, b) => b.lv - a.lv)[0], h = room ?? (net(c).free.home.length ? plot(c, 'home', l.length > 3 || net(c).free.home.length < 40 || c.folk.length > 50, hall) : null); if (!h) continue; if (!room) h.own = l[0].id; for (const p of l) { p.home = h.id; if (h.lv) remember(c, p, 'home'); } net(c).moved = true; }
}
/** Somebody with nothing better to do starts what is missing, where the player has said it can go. */
export function venture(c: City) {
  const d = demand(c), full = sites(c).filter((l) => isZone(l.kind) && !l.lv).length > 3 + c.folk.length / 14;
  for (const z of ['farm', 'shop', 'work'] as Zone[]) { if (d[z] < 0.12 || !net(c).free[z].length || (full && (z !== 'farm' || d.farm < 0.4))) continue; const l = c.folk.filter((p) => !child(p) && p.age < 70 && !c.lots.some((q) => q.own === p.id && q.kind !== 'home')), s = z === 'farm' ? 'food' : z === 'work' ? 'make' : 'shop', p = l.sort((a, b) => +(b.likes === s) + +!b.work - +(a.likes === s) - +!a.work)[0]; if (!p) continue; const h = get(c, p.home) ?? c.lots[0], q = plot(c, z, z !== 'shop' || c.folk.length > 60, h); if (!q) continue; q.own = p.id; say(c, `${p.name} ${p.fam} empieza ${z === 'farm' ? 'una huerta' : z === 'work' ? 'un taller' : 'un puesto de comida'}`, 'info', q); }
}

/** What a building still needs to get better, in words. Nothing means it is about to. */
export function lacks(c: City, l: Lot): string[] {
  if (!isZone(l.kind) || !l.lv || l.lv > 2 || l.left > 0) return []; const o: string[] = [], up = l.lv + 1, need = bill(cost(l, up)); if (up === 3 && c.rank < 2) o.push('Que seáis Pueblo');
  if (l.kind === 'home') { const f = living(c, l), purse = f.reduce((n, p) => n + p.cash, 0); if (!f.length) return ['Que viva alguien']; if (c.light.home < 0.85) o.push('Luz sin cortes'); if (c.water.home < 0.85) o.push('Agua sin cortes'); if (care(c, l, 'fun') < 0.3) o.push('Un jardín o una plaza cerca'); if (up === 3 && care(c, l, 'school') < 0.3) o.push('Una escuela cerca'); if (up === 3 && care(c, l, 'health') < 0.3) o.push('Un consultorio cerca'); if (smog(c, l) > 1.2) o.push('Menos humo'); if (purse < need) o.push(`Ahorrar ${Math.ceil(need - purse)} más`); return o; }
  const s = staff(c, l), sk = s.reduce((n, p) => n + p.skill, 0) / Math.max(1, s.length); if (s.length < posts(l)) o.push('Más manos'); if (sk < (up === 3 ? 0.6 : 0.38)) o.push(up === 3 ? 'Gente con mucho oficio: escuela' : 'Gente con más oficio'); if (c.light.work < 0.8) o.push('Luz en horas de trabajo'); if (up === 2 && l.kind !== 'shop' && c.pile.parts < 12) o.push('Piezas en el almacén'); const own = s.reduce((n, p) => n + p.cash, 0) + l.cash; if (own < need) o.push(`Ahorrar ${Math.ceil(need - own)} más`); return o;
}
/** Whoever lives or works there pays for the materials, and the builders are sent by the city. */
export function improve(c: City) {
  let n = Math.max(1, Math.round(c.folk.length / 30)) - sites(c).filter((l) => l.lv).length; const l = c.lots.filter((q) => isZone(q.kind) && q.lv && q.lv < 3 && !q.left); for (let k = l.length - 1; k > 0; k--) { const j = Math.floor(next(c) * (k + 1)); [l[k], l[j]] = [l[j], l[k]]; }
  for (const q of l) { if (n <= 0) return; if (lacks(c, q).length) continue; const p = cost(q, q.lv + 1); let due = bill(p); const who = q.kind === 'home' ? living(c, q) : staff(c, q), all = who.reduce((t, w) => t + w.cash, 0) + (q.kind === 'home' ? 0 : q.cash); earn(c, 'goods', due); if (q.kind !== 'home') { const t = (due * q.cash) / all; q.cash -= t; const rest = due - t; const f = who.reduce((a, w) => a + w.cash, 0) || 1; for (const w of who) w.cash -= (rest * w.cash) / f; } else for (const w of who) w.cash -= (due * w.cash) / all; due = 0; q.next = q.lv + 1; q.need = p; q.total = q.left = RAISE[q.kind as Zone][q.next].hours * (size(q) > 1 ? 3 : 1); n--; }
}

// ---------------------------------------------------------------- Coming and going
/** How many would like to come in a day: they hear how things are going here, and how many already sleep on the ground. */
export const call = (c: City) => { const room = spare(c) + (net(c).free.home.length ? 8 + c.folk.length * 0.06 : 0) - homeless(c); return room <= 0 ? 0 : Math.min(1, room / 8) * Math.max(0, Math.min(1.5, (mean(c) - 40) / 20)) * (3 + c.folk.length * 0.022) * (c.laws.includes('open') ? 2 : 1) * (c.pile.food < c.folk.length ? 0.35 : 1) * Math.max(0, 1 - (c.folk.filter((p) => p.hungry).length / Math.max(1, c.folk.length)) * 3); };
export function arrive(c: City, n: number, tell = true): Person[] { const l = family(c, n, c.laws.includes('open') ? 8 : 26); if (tell) say(c, `${n > 1 ? 'Llegan' : 'Llega'} ${n > 1 ? `los ${l[0].fam}, ${n} personas` : `${l[0].name} ${l[0].fam}`}`, 'good', l[0]); settle(c); return l; }
export function comeAndGo(c: City) {
  if (next(c) < call(c) / 3.4 / 9 / (1 + Math.max(0, c.folk.length - 300) / 100)) arrive(c, 1 + Math.floor(next(c) * 4) + (next(c) < 0.4 ? 1 : 0));
}
/** Those who cannot take it any more pack up, and their house with them. */
export function farewell(c: City) {
  let gone = 0; for (const p of c.folk.slice()) { if (child(p) || p.act === 'leave' || (p.mood > 20 && p.hungry < 4) || next(c) > 0.3) continue; const l = c.folk.filter((q) => q === p || (q.fam === p.fam && q.home === p.home)); say(c, l.length > 1 ? `Los ${p.fam} recogen sus cosas y se van` : `${p.name} ${p.fam} se va`, 'bad', p); for (const q of l) { q.work = 0; q.crew = ''; go(c, q, net(c).exit, 'leave', 1); if (!q.path.length) q.act = 'leave'; } net(c).moved = true; if (++gone > c.folk.length / 40) return; }
}
/** Couples with a bed to spare. */
export function cradle(c: City, born: (c: City, fam: string, age: number, f?: Fac) => Person) { for (const h of c.lots) { if (h.kind !== 'home' || !h.lv) continue; const l = living(c, h); if (l.length >= beds(h) || next(c) > 0.012) continue; const a = l.find((p) => p.mate && p.age < 44 && l.some((q) => q.id === p.mate) && p.mood > 50); if (!a) continue; const b = born(c, a.fam, 0, a.fac); b.home = h.id; b.x = h.x; b.y = h.y; b.inn = h.id; b.act = 'sleep'; b.until = c.tick + HOUR; net(c).moved = true; for (const q of l) if (q === a || q.id === a.mate) remember(c, q, 'birth', b.id); say(c, `Ha nacido ${b.name} ${b.fam}`, 'good', h); } }
