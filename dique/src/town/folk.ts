/** People, one by one: who they are and what each of them decides to do next. Nobody moves them: the player opens posts and they choose. */
import { next } from './rng.ts';
import { DAY, FACS, GOOD, GROWS, HOUR, MAKES, N, POSTS, SECTOR_IDS, SERVES, SERVICE, SERVICES, SHOP, TAKES, WAGE, ZONES, type Fac, type Good, type Sector, type ServiceId, type Zone } from './data.ts';
import { RUINS, X, Y, at, beside, crowded, dayOf, earn, get, hourOf, inside, isZone, living, net, open, owed, room, salvage, season, sites, size, spend, staff, stock, tiles, type Act, type City, type Lot, type Person } from './city.ts';
import { remember, show } from './memory.ts';
import { reach, way } from './path.ts';

const GIVEN = 'Alba,Bruno,Carmen,Darío,Elena,Fermín,Gala,Hugo,Inés,Julián,Kenia,Lucía,Marcos,Noa,Omar,Paula,Quim,Rosa,Samir,Teresa,Unai,Valeria,Wanda,Xoel,Yara,Zoe,Aitor,Berta,Ciro,Dunia,Eloy,Fátima,Gael,Helena,Iker,Jara,Leo,Manuela,Nadir,Olalla,Pilar,Ramón,Sara,Tomás,Vega,Yeray,Amina,Blas,Celia,Diego,Emma,Farid,Greta,Izan,Joana,Luna,Mateo,Nuria,Óscar,Petra'.split(','), FAMILY = 'Arce,Barro,Cano,Duarte,Encina,Ferrán,Granda,Haro,Izar,Jurado,Lago,Mora,Navas,Olmo,Prado,Quiroga,Rey,Soto,Trigo,Urbán,Vela,Yuste,Zamora,Brisa,Campos,Dalí,Fuentes,Gris,Lobo,Marín'.split(',');
const pick = <T>(c: City, l: T[]): T => l[Math.floor(next(c) * l.length)];
export const child = (p: Person) => p.age < 14, tileOf = (p: Person) => at(Math.max(0, Math.min(N - 1, Math.round(p.x))), Math.max(0, Math.min(N - 1, Math.round(p.y))));

export function born(c: City, fam: string, age: number, like?: Fac, k = 0.6): Person {
  const fac = (like !== undefined && next(c) < k ? like : Math.floor(next(c) * 4)) as Fac, aff = FACS.map((f) => (f === fac ? 56 : f === 3 - fac ? 20 : 36) + next(c) * 12), used = new Set(c.folk.map((p) => `${p.name} ${p.fam}`)); let name = pick(c, GIVEN); for (let k = 0; k < 8 && used.has(`${name} ${fam}`); k++) name = pick(c, GIVEN);
  const p: Person = { id: ++c.id, name, fam, age, trait: Math.floor(next(c) * 9), fac, aff, likes: pick(c, SECTOR_IDS), skill: 0.15 + next(c) * 0.2, home: 0, work: 0, crew: '', hours: 0, cash: 0, hungry: 0, sick: 0, mate: 0, pals: [], foe: 0, mem: [], core: [], mood: 55, why: [], opin: 50, x: 0, y: 62, path: [], k: 0, act: 'idle', until: 0, to: 0, inn: 0, job: -1, load: '', n: 0, ride: '', face: 1, sign: '', till: 0 };
  c.folk.push(p); net(c).moved = true; return p;
}
/** A family comes along the road with what it can carry. */
export function family(c: City, n: number, cash: number, fac?: Fac): Person[] {
  const fam = pick(c, FAMILY), l: Person[] = []; for (let i = 0; i < n; i++) l.push(born(c, fam, i < 2 ? 20 + Math.floor(next(c) * 34) : 3 + Math.floor(next(c) * 14), l[0]?.fac ?? fac, i ? 0.6 : 1));
  if (n > 1) { l[0].mate = l[1].id; l[1].mate = l[0].id; } const e = net(c).exit; for (const p of l) { if (!child(p)) { p.cash += cash; c.outside -= cash; } p.x = X(e); p.y = Y(e); remember(c, p, 'came'); } return l;
}
/** Somebody is no longer here. Whoever cared for them remembers it. */
export function part(c: City, p: Person, kind: 'death' | 'away') {
  c.lost[p.id] = p.name; const keys = Object.keys(c.lost); if (keys.length > 80) delete c.lost[+keys[0]]; const heir = c.folk.find((q) => q !== p && q.home && q.home === p.home && !child(q)); if (heir) heir.cash += p.cash; else c.outside += p.cash;
  for (const q of c.folk) if (q !== p) { const near = q.mate === p.id || q.fam === p.fam ? 1 : q.pals.includes(p.id) ? 0.6 : 0; if (near) remember(c, q, kind, p.id, near); if (q.mate === p.id) q.mate = 0; q.pals = q.pals.filter((i) => i !== p.id); if (q.foe === p.id) q.foe = 0; }
  c.lead = c.lead.map((i) => (i === p.id ? 0 : i)); c.folk.splice(c.folk.indexOf(p), 1); net(c).moved = true;
}

// ---------------------------------------------------------------- Posts
export const sectorOf = (l: Lot): Sector | '' => (l.kind === 'farm' ? 'food' : l.kind === 'work' ? 'make' : l.kind === 'shop' ? 'shop' : l.kind === 'home' ? '' : SERVICE[l.kind].jobs ? 'care' : '');
export const posts = (l: Lot) => (!open(l) || l.kind === 'home' ? 0 : isZone(l.kind) ? POSTS[l.kind][size(l) > 1 ? 1 : 0][l.lv] : SERVICE[l.kind].jobs);
export interface Hands { posts: number; want: number; now: number }
/** How many fit in each sector, how many the player wants and how many there are. */
export function hands(c: City): Record<Sector, Hands> {
  const t = Object.fromEntries(SECTOR_IDS.map((s) => [s, { posts: 0, want: 0, now: 0 }])) as Record<Sector, Hands>; for (const l of c.lots) { const s = sectorOf(l); if (s) t[s].posts += posts(l); }
  for (const s of ['build', 'gather', 'land'] as Sector[]) t[s].posts = 60; for (const p of c.folk) if (p.work && p.crew) t[p.crew].now++; for (const s of SECTOR_IDS) t[s].want = c.want[s] < 0 ? t[s].posts : Math.min(c.want[s], t[s].posts); return t;
}
/** Every dawn: whoever is over what is wanted stops, and whoever has nothing looks for the post that suits them best among those that are most needed. */
export function hire(c: City, dawn = true) {
  const t = hands(c), hall = c.lots.find((l) => l.kind === 'hall')!, quit = (p: Person) => { if (p.crew) t[p.crew].now--; p.work = 0; p.crew = ''; net(c).moved = true; };
  for (const p of c.folk) if (p.work && !get(c, p.work)) quit(p); for (const s of SECTOR_IDS) for (let k = c.folk.length - 1; k >= 0 && t[s].now > t[s].want; k--) if (c.folk[k].crew === s) quit(c.folk[k]);
  const free = c.folk.filter((p) => !p.work && !child(p) && p.age < 74);
  // When hands are short, somebody leaves the sector that has most of what it asked for.
  if (!free.length) { const lack = SECTOR_IDS.filter((s) => t[s].want > t[s].now).sort((a, b) => t[a].now / t[a].want - t[b].now / t[b].want)[0], rich = SECTOR_IDS.filter((s) => t[s].now > 1).sort((a, b) => t[b].now / t[b].want - t[a].now / t[a].want)[0]; if (lack && rich && lack !== rich && t[rich].now / t[rich].want - t[lack].now / t[lack].want > 0.3) { const p = c.folk.find((q) => q.crew === rich); if (p) { quit(p); free.push(p); } } }
  for (const p of free) {
    let top = -1e9, best: { s: Sector; l: Lot } | null = null; const home = get(c, p.home) ?? hall;
    for (const s of SECTOR_IDS) { const h = t[s]; if (h.now >= h.want) continue; const need = (1 - h.now / h.want) * 60 + (s === 'food' ? 14 : 0) + (p.likes === s ? 18 : 0) + (s === 'land' && p.fac === 2 ? 14 : s === 'make' && p.fac === 1 ? 14 : s === 'food' && p.fac === 0 ? 14 : s === 'care' && p.fac === 3 ? 14 : 0); const l = s === 'build' || s === 'gather' || s === 'land' ? [hall] : c.lots.filter((q) => sectorOf(q) === s && staff(c, q).length < posts(q)); for (const q of l) { const v = need - (Math.abs(q.x - home.x) + Math.abs(q.y - home.y)) * 0.7 + (q.own === p.id ? 40 : 0) + next(c) * 6; if (v > top) { top = v; best = { s, l: q }; } } }
    if (!best) { if (dawn && c.tick > DAY) remember(c, p, 'idle'); continue; } p.work = best.l.id; p.crew = best.s; t[best.s].now++; net(c).moved = true; remember(c, p, 'job', SECTOR_IDS.indexOf(best.s) + 1);
  }
}

// ---------------------------------------------------------------- Going from one place to another
const air = (l: Lot) => l.lv === 0 || l.kind === 'farm' || (!isZone(l.kind) && !!SERVICE[l.kind].open);
/** Where somebody stands to be at a place: inside its ground if it is open, or at its door. */
export function spot(c: City, l: Lot): number { if (air(l)) { const q = [...tiles(l)]; return pick(c, q); } if (l.door >= 0) return l.door; for (const i of tiles(l)) for (const j of beside(i)) if (!net(c).occ[j] && c.ground[j] !== 7) return j; return at(l.x, l.y); }
export function go(c: City, p: Person, i: number, act: Act, ticks: number, l: Lot | null = null, job = -1): boolean {
  const w = way(c, tileOf(p), i); p.inn = 0; p.job = job; p.to = l?.id ?? 0; if (!w) { p.path = []; p.act = 'idle'; p.until = c.tick + HOUR; return false; } p.path = w; p.k = 0; p.act = act; p.until = -Math.round(ticks); if (w.length < 2) arrive(c, p); return true;
}
const visit = (c: City, p: Person, l: Lot, act: Act, ticks: number) => go(c, p, spot(c, l), act, ticks, l);
function arrive(c: City, p: Person) { if (p.path.length) { const i = p.path[p.path.length - 1]; p.x = X(i); p.y = Y(i); } p.path = []; p.k = 0; const l = p.to ? get(c, p.to) : undefined; p.inn = l && !air(l) && p.act !== 'strike' ? l.id : 0; p.until = c.tick + Math.max(1, -p.until); if (p.act !== 'haul') p.ride = ''; }
export const pace = (c: City, p: Person) => (c.road[p.path[Math.floor(p.k)]] ? (c.road[p.path[Math.floor(p.k)]] === 3 ? 0.28 : 0.24) : 0.16) * (p.ride === 'bike' ? 1.7 : p.ride ? 0.8 : p.age > 65 ? 0.8 : 1);
export function step(c: City, p: Person) {
  if (p.path.length) { p.k += pace(c, p); if (p.k >= p.path.length - 1) { arrive(c, p); return; } const a = p.path[Math.floor(p.k)], b = p.path[Math.floor(p.k) + 1], t = p.k % 1, dx = X(b) - X(a), dy = Y(b) - Y(a); p.x = X(a) + dx * t; p.y = Y(a) + dy * t; if (dx - dy) p.face = dx - dy > 0 ? 1 : -1; return; }
  if (c.tick >= p.until) { finish(c, p); if (c.tick >= p.until && !p.path.length) decide(c, p); }
}

// ---------------------------------------------------------------- What comes of what they were doing
const cap = (c: City) => (c.laws.includes('clean') ? 0.88 : 1);
export const soil = (c: City, l: Lot) => { let n = 0; for (const i of tiles(l)) n += c.rich[i]; return 0.55 + (n / size(l) / 100) * 0.7; };
export const SOW = [1, 1.15, 1, 0.55];
/** What a farmer or a maker gets done in an hour. */
export const yieldOf = (c: City, l: Lot, p: Person) => (0.8 + p.skill * 0.6) * (l.kind === 'farm' ? (GROWS[l.lv] / 6) * soil(c, l) * (l.lv > 1 ? 0.45 + 0.55 * c.light.work : SOW[season(c)]) * (0.35 + 0.65 * c.water.farm) : (MAKES[l.lv] / 6) * (0.35 + 0.65 * c.light.work) * cap(c));
const busy = (c: City) => hourOf(c) < 7.4 + shift(c);
const pay = (c: City, p: Person, k: string, n: number) => { const m = Math.max(0, Math.min(n, c.cash)); if (m < n * 0.5) remember(c, p, 'unpaid'); spend(c, k, m); levy(c, p, m); };
/** Every wage leaves a part in the common purse the moment it is paid. */
export function levy(c: City, p: Person, n: number) { const t = (n * c.tax) / 100; p.cash += n - t; earn(c, 'tax', t); }
function finish(c: City, p: Person) {
  const l = p.to ? get(c, p.to) : undefined, a = p.act;
  if (a === 'work' && l) {
    if (l.kind === 'farm') { const n = yieldOf(c, l, p); l.food += n; l.made += n; } else if (l.kind === 'work') { const n = Math.min(yieldOf(c, l, p), l.scrap / TAKES[l.lv]); l.scrap -= n * TAKES[l.lv]; l.parts += n; l.made += n; } else if (!isZone(l.kind)) pay(c, p, 'care', WAGE);
    p.hours++; if (p.skill < 0.55) p.skill += 0.002; return;
  }
  if (a === 'gather') { const i = p.job, cut = p.load === 'wood' ? (c.tree[i] ? 8 : 0) : salvage(c, i, 9); if (p.load === 'wood' && cut) { if (c.life[i] > 1) c.cut++; c.tree[i] = 0; net(c).dirty.add(i); } p.n = cut; p.job = -1; if (!cut) p.load = ''; else home2(c, p, 'haul', 8); return; }
  if (a === 'haul' && p.load) {
    const site = p.job > 0 ? get(c, p.job) : undefined;
    if (site) { if (p.crew === 'build') pay(c, p, 'build', WAGE); } else if (l) { const from = p.job < -1 ? get(c, -p.job) : undefined, n = stock(c, p.load, p.n, from ? from.kind : p.load === 'scrap' ? 'ruins' : 'wood'), worth = Math.max(0, Math.min(c.cash, n * GOOD[p.load].pay)); if (from) { spend(c, 'goods', worth); from.cash += worth; from[p.load as 'food'] += p.n - n; p.load = ''; if (from.kind === 'work') { const k = Math.min(Math.max(0, posts(from) * MAKES[from.lv] * TAKES[from.lv] * 1.4 - from.scrap), c.pile.scrap, from.cash / GOOD.scrap.ask); if (k > 0.5) { stock(c, 'scrap', -k, 'work'); from.cash -= k * GOOD.scrap.ask; earn(c, 'goods', k * GOOD.scrap.ask); from.scrap += k; p.load = 'scrap'; p.n = k; } } p.job = -1; p.ride = p.load ? 'bike' : ''; visit(c, p, from, 'work', HOUR / 2); return; } pay(c, p, 'gather', worth); }
    p.load = ''; p.n = 0; p.ride = ''; p.job = -1; return;
  }
  // A shop is filled from the store, and a home from the shop.
  if (a === 'fetch' && l) { const s = get(c, p.work); if (s?.kind === 'shop') { const n = Math.min(c.pile.food, posts(s) * SERVES * 1.6 - s.food, s.cash / GOOD.food.ask); if (n > 0) { stock(c, 'food', -n, 'shop'); s.cash -= n * GOOD.food.ask; earn(c, 'goods', n * GOOD.food.ask); s.food += n; p.load = 'food'; p.n = n; } p.ride = p.load ? 'bike' : ''; visit(c, p, s, 'work', HOUR); } return; }
  if (a === 'work') { p.load = ''; return; }
  if (a === 'shop' && l) { purchase(c, p, l); const h = get(c, p.home); if (h) visit(c, p, h, 'rest', HOUR); return; }
  if (a === 'build' && l && l.left > 0) { l.left -= (0.8 + p.skill * 0.6) * (p.fac === 1 ? 1.1 : 1); if (p.crew === 'build' && busy(c)) { p.hours++; pay(c, p, 'build', WAGE); } if (l.left <= 0) { l.left = 0; done(c, l); } return; }
  if (a === 'land' && p.job >= 0) { heal(c, p.job, c.lots.some((q) => q.kind === 'nursery' && q.lv && staff(c, q).length) ? 2 : 1); pay(c, p, 'land', WAGE); remember(c, p, 'alive'); p.job = -1; return; }
  if (a === 'plant' && p.job >= 0) { const i = p.job; if (!c.tree[i] && !net(c).occ[i] && !c.road[i] && !c.zone[i]) { if (!crowded(c, i)) c.tree[i] = 1 + Math.floor(next(c) * 7); heal(c, i, 1); remember(c, p, 'alive'); } p.job = -1; return; }
  if (a === 'learn') { p.skill = Math.min(1, p.skill + (p.age < 14 ? 0.03 : 0.012)); if (next(c) < 0.04) remember(c, p, 'learnt'); return; }
  if (a === 'leave') { part(c, p, 'away'); p.until = Infinity; }
}
/** Dead ground wakes up under somebody's hands, and a little around it. */
export function heal(c: City, i: number, n: number) { const q = net(c); for (const j of [i, ...beside(i)]) { if (c.ground[j] || c.life[j] > 3 || (j !== i && next(c) > 0.35 * n)) continue; if (c.life[j] < 2 && c.life[j] + n >= 2) c.healed++; c.life[j] = Math.min(4, c.life[j] + (j === i ? n + 1 : 1)); if (!c.tree[j] && !q.occ[j] && !c.road[j] && !c.zone[j] && next(c) < 0.12 && !crowded(c, j)) c.tree[j] = 1 + Math.floor(next(c) * 7); q.dirty.add(j); } q.version++; }
/** The store closest to where they are, be it the town hall. */
const depot = (c: City, p: Person) => c.lots.filter((l) => (l.kind === 'hall' || l.kind === 'store') && l.lv).sort((a, b) => Math.hypot(a.x - p.x, a.y - p.y) - Math.hypot(b.x - p.x, b.y - p.y))[0];
const home2 = (c: City, p: Person, act: Act, ticks: number, job = -1) => { const d = depot(c, p); go(c, p, spot(c, d), act, ticks, d, job); };
/** Whoever does the shopping buys for the whole house, with the purse of the whole house. */
function purchase(c: City, p: Person, l: Lot) {
  const h = get(c, p.home); if (!h) return; const all = living(c, h), free = c.laws.includes('ration'), purse = all.reduce((n, q) => n + q.cash, 0), have = l.kind === 'shop' ? l.food : c.pile.food, n = Math.min(all.length * 3 - h.food, have, free ? 1e9 : purse / SHOP); if (n < 0.2) { if (!free && purse < SHOP) remember(c, p, 'poor'); return; }
  let bill = n * SHOP; if (free) { spend(c, 'ration', bill); if (l.kind === 'shop') l.cash += bill; else earn(c, 'goods', bill); } else { if (l.kind === 'shop') l.cash += bill; else earn(c, 'goods', bill); for (const q of all) { const k = Math.min(q.cash, bill); q.cash -= k; bill -= k; } } if (l.kind === 'shop') { l.food -= n; l.made += n; } else stock(c, 'food', -n, 'home'); h.food += n; p.load = 'food'; p.n = n;
}
/** A work is finished: what it is made for begins. */
export function done(c: City, l: Lot) {
  const first = !l.lv; l.lv = l.next; l.next = Math.min(3, l.lv + 1); l.need = null; for (const i of tiles(l)) net(c).dirty.add(i); net(c).version++; net(c).moved = true; const k = isZone(l.kind) ? ZONES.indexOf(l.kind as Zone) : -SERVICES.indexOf(l.kind as ServiceId) - 1;
  for (const p of c.folk) { if (p.act === 'build' && p.to === l.id) remember(c, p, 'built', k); if (l.kind === 'home') { if (p.home === l.id) remember(c, p, first ? 'home' : 'better'); } else if (first && !isZone(l.kind)) { const h = get(c, p.home); if (h && Math.hypot(h.x - l.x, h.y - l.y) < (SERVICE[l.kind].reach ?? 12)) remember(c, p, 'near', k, 1 + SERVICE[l.kind].views[p.fac] * 0.3); } }
  for (const f of opened) f(c, l, first);
}
export const opened: ((c: City, l: Lot, first: boolean) => void)[] = [];

// ---------------------------------------------------------------- What to do next
export const shift = (c: City) => (c.laws.includes('short') ? 6 : c.laws.includes('shift') ? 10 : 8);
function decide(c: City, p: Person) {
  const h = hourOf(c), home = get(c, p.home), roof = home && home.lv ? home : undefined, hall = c.lots.find((l) => l.kind === 'hall')!, start = 6.6 + (p.id % 5) * 0.2 - (p.trait === 7 ? 0.5 : 0); p.ride = ''; if (p.act !== 'rest') { p.load = ''; p.n = 0; }
  if (h > 21.4 - (p.age < 14 ? 1.5 : 0) || h < start - 0.4) { const wake = (((start - 0.3 - h + 24) % 24) * HOUR) | 0; if (roof) { if (p.inn === roof.id) { p.act = 'sleep'; p.until = c.tick + Math.max(20, wake); } else visit(c, p, roof, 'sleep', wake); } else camp(c, p, hall, 'sleep', wake); return; }
  if (p.sick > 0) { if (roof) visit(c, p, roof, 'sleep', 3 * HOUR); else camp(c, p, hall, 'sleep', 3 * HOUR); return; }
  if (c.strike.until > c.tick && c.strike.fac === p.fac && p.age >= 14 && h > 8 && h < 18) { const s = c.lots.find((l) => l.kind === 'square' && l.lv) ?? hall; camp(c, p, s, 'strike', 2 * HOUR); if (!p.mem.some((m) => m[0] === 'strike' && m[1] === dayOf(c))) remember(c, p, 'strike'); return; }
  const school = () => c.lots.filter((l) => l.kind === 'school' && l.lv && staff(c, l).length).sort((a, b) => Math.hypot(a.x - p.x, a.y - p.y) - Math.hypot(b.x - p.x, b.y - p.y))[0];
  if (p.age < 14) { const s = h > 8 && h < 13.5 ? school() : undefined; if (s && Math.hypot(s.x - p.x, s.y - p.y) < 40) { visit(c, p, s, 'learn', (14 - h) * HOUR); return; } play(c, p, hall); return; }
  const w = p.work ? get(c, p.work) : undefined; if (w && h >= start && h < start + shift(c)) { if (toil(c, p, w)) return; }
  // Whoever has a house or a business half done works on it after hours, and each side lends a hand with what it started.
  if (h < 20.5 && p.age < 74) { const own = home && home.left > 0 ? home : c.lots.find((l) => l.own === p.id && !l.lv && l.kind !== 'home'); if (own?.need && supply(c, p, own)) return; const s = own && !own.need ? own : c.lots.find((l) => l.by === p.fac && l.left > 0 && !l.need); if (s && (s === own || p.id % 3 === 0)) { visit(c, p, s, 'build', HOUR); return; } }
  // Whoever has no job lends the neighbours a hand with their house. The works of everybody are for the crew the player sets.
  if (!p.work && h > start && h < 17 && p.age < 70 && next(c) < 0.6 && raise(c, p, true)) return;
  // The pantry, before the shops run out.
  if (roof && h < 20) { const l = living(c, roof); if (roof.food < l.length && !l.some((q) => q !== p && q.act === 'shop')) { const s = c.lots.filter((q) => q.kind === 'shop' && q.lv && q.food > 2 && staff(c, q).length).sort((a, b) => Math.hypot(a.x - p.x, a.y - p.y) - Math.hypot(b.x - p.x, b.y - p.y))[0] ?? hall; visit(c, p, s, 'shop', HOUR / 4); return; } }
  if (c.laws.includes('learn') && h > 17 && h < 18.5 && p.skill < 0.8) { const s = school(); if (s) { visit(c, p, s, 'learn', HOUR); return; } }
  play(c, p, hall);
}
/** Around the fire of the town hall, on the ground. */
function camp(c: City, p: Person, l: Lot, act: Act, ticks: number) { for (let k = 0; k < 12; k++) { const x = l.x - 1 + Math.floor(next(c) * (l.w + 2)), y = l.y + l.h + Math.floor(next(c) * 3), i = at(x, y); if (inside(x, y) && !net(c).occ[i] && c.ground[i] !== 7 && c.ground[i] !== RUINS) { go(c, p, i, act, ticks); return; } } visit(c, p, l, act, ticks); }
function play(c: City, p: Person, hall: Lot) {
  const h = hourOf(c), r = next(c), long = HOUR * (0.7 + next(c)), bad = c.sky === 'storm'; const home = get(c, p.home);
  if ((bad || r < 0.18) && home?.lv) { visit(c, p, home, 'rest', long * 1.5); return; }
  // Those who love the land put something in it.
  if (r < (p.fac === 2 ? 0.34 : p.fac === 0 ? 0.24 : 0.2) && h < 20 && !p.mem.some((m) => m[0] === 'alive' && m[1] === dayOf(c))) { const i = bare(c, home ?? hall, 8, p); if (i >= 0) { go(c, p, i, 'plant', HOUR * 0.6, null, i); return; } }
  if (r > 0.86) { const f = c.folk.filter((q) => p.pals.includes(q.id) && !q.path.length && !q.inn && q.act !== 'sleep'); if (f.length) { go(c, p, tileOf(pick(c, f)), 'talk', long); return; } }
  const l = c.lots.filter((q) => !isZone(q.kind) && q.lv && SERVICE[q.kind].care === 'fun' && Math.hypot(q.x - p.x, q.y - p.y) < SERVICE[q.kind].reach! * 1.6); if (l.length) { visit(c, p, pick(c, l), 'talk', long); return; } camp(c, p, hall, 'talk', long);
}
const bare = (c: City, l: Lot, r: number, p: Person) => { const q = net(c); for (let k = 0; k < 14; k++) { const x = l.x + Math.floor((next(c) * 2 - 1) * r), y = l.y + Math.floor((next(c) * 2 - 1) * r), i = at(x, y); if (inside(x, y) && !q.occ[i] && !c.road[i] && !c.zone[i] && !c.ground[i] && !c.tree[i] && c.life[i] < 4 && !crowded(c, i) && way(c, tileOf(p), i)) return i; } return -1; };
/** The nearest tile that will do, circling out from a place. */
function nearest(x0: number, y0: number, r: number, ok: (i: number) => boolean): number { for (let d = 1; d <= r; d++) { let best = -1, far = 1e9; for (let v = -d; v <= d; v++) for (let u = -d; u <= d; u += Math.abs(v) === d ? 1 : d * 2) if (inside(x0 + u, y0 + v)) { const i = at(x0 + u, y0 + v), n = u * u + v * v; if (n < far && ok(i)) { far = n; best = i; } } if (best >= 0) return best; } return -1; }
/** An hour or so of their job. Returns false when there is nothing to do there. */
function toil(c: City, p: Person, w: Lot): boolean {
  if (p.crew === 'build') return raise(c, p) || collect(c, p); if (p.crew === 'gather') return collect(c, p);
  if (p.crew === 'land') { const from = c.lots.find((l) => l.kind === 'nursery' && l.lv) ?? w, busy = new Set(c.folk.filter((q) => q.act === 'land').map((q) => q.job)), q = net(c), near = reach(c), i = nearest(from.x + 1, from.y + 1, 34, (j) => near[j] > 0 && !c.ground[j] && c.life[j] < 2 && !q.occ[j] && !c.road[j] && !busy.has(j)); return i >= 0 && go(c, p, i, 'land', HOUR, null, i); }
  if (w.kind === 'shop' && w.food < posts(w) * SERVES * 0.6 && c.pile.food > 1 && w.cash > 4 && !staff(c, w).some((q) => q.act === 'fetch')) { const d = depot(c, p); go(c, p, spot(c, d), 'fetch', 15, d); return true; }
  // When there is a bike-load, somebody takes it to the store.
  if (w.kind === 'farm' || w.kind === 'work') { const g: Good = w.kind === 'farm' ? 'food' : 'parts', n = w[g as 'food'], load = w.kind === 'farm' ? 12 : 6, dry = w.kind === 'work' && w.scrap < 1.5; if ((n >= load || (n >= 1 && hourOf(c) > 6.6 + shift(c) - 1.5) || dry) && !staff(c, w).some((q) => q !== p && q.act === 'haul')) { if (n < 0.1 && c.pile.scrap < 1) return false; if (n < 0.1 && w.cash < 1) { spend(c, 'goods', 6); w.cash += 6; } if (c.pile[g] < room(c) - 1 || dry) { p.load = g; p.n = Math.min(n, 30); w[g as 'food'] -= p.n; home2(c, p, 'haul', 12, -w.id); p.ride = p.n > 0 ? 'bike' : ''; return true; } } }
  if (p.to === w.id && p.act === 'work') { if (air(w)) return go(c, p, spot(c, w), 'work', HOUR, w); p.inn = w.id; p.until = c.tick + HOUR; return true; } return visit(c, p, w, 'work', HOUR);
}
/** Which site first: the one the player has asked for, then the fields, then what is for everybody, then businesses and homes, which their owners also raise; and of those, the oldest. One builder in three sees to what is already lived in and only has to get better. */
export const queue = (c: City, p?: Person) => { const k = (l: Lot) => (l.id === c.rush ? 0 : l.lv ? (p && p.id % 3 === 0 ? 1.5 : 5) : l.kind === 'farm' ? 1 : !isZone(l.kind) ? 2 : l.kind === 'home' ? 4 : 3); return sites(c).sort((a, b) => k(a) - k(b) || a.id - b.id); };
/** A barrow of what a site is missing, from the nearest store. */
function supply(c: City, p: Person, l: Lot): boolean {
  const w = l.need; if (!w) return false; const g = (['wood', 'scrap', 'parts', 'food'] as Good[]).find((k) => w[k] > 0 && c.pile[k] >= 1); if (!g) return false; const d = depot(c, p), a = way(c, tileOf(p), spot(c, d)), b = a && way(c, a[a.length - 1], spot(c, l)); if (!a || !b) return false; const n = Math.min(16, w[g], Math.floor(c.pile[g])); w[g] -= n; stock(c, g, -n, 'build'); if (!Object.values(w).some((v) => v > 0)) l.need = null; p.path = [...a, ...b.slice(1)]; p.k = 0; p.act = 'haul'; p.until = -12; p.inn = 0; p.to = l.id; p.job = l.id; p.load = g; p.n = n; p.ride = 'barrow'; return true;
}
function raise(c: City, p: Person, homes = false): boolean {
  for (const l of queue(c, p)) {
    if (homes && (l.kind !== 'home' || l.lv)) continue; if (l.need) { if (supply(c, p, l)) return true; continue; }
    const at0 = c.folk.filter((q) => q.act === 'build' && q.to === l.id).length; if (at0 < 2 + size(l) * 1.5 && visit(c, p, l, 'build', HOUR)) return true;
  }
  return false;
}
/** Wood or scrap, whichever is shortest for what is coming. */
function collect(c: City, p: Person): boolean {
  const o = owed(c), low = (g: Good) => c.pile[g] / (30 + o[g] + c.aim[g] * 0.5), q = net(c), taken = new Set(c.folk.filter((f) => f.act === 'gather').map((f) => f.job)), hall = c.lots.find((l) => l.kind === 'hall')!, full = room(c) - 6;
  for (const g of (low('wood') < low('scrap') ? ['wood', 'scrap'] : ['scrap', 'wood']) as Good[]) {
    if (c.pile[g] >= full) continue; const near = reach(c), free = (i: number) => near[i] > 0 && !q.occ[i] && !c.road[i] && !taken.has(i), i = g === 'scrap' ? nearest(hall.x + 1, hall.y + 1, 70, (j) => c.ground[j] === RUINS && c.ore[j] > 0 && free(j)) : Math.max(nearest(hall.x + 1, hall.y + 1, 26, (j) => c.tree[j] > 0 && c.life[j] < 2 && !c.ground[j] && free(j)), -1), j = i >= 0 || g === 'scrap' || c.laws.includes('half') ? i : nearest(hall.x + 1, hall.y + 1, 45, (k) => c.tree[k] > 0 && !c.ground[k] && free(k));
    if (j >= 0) { p.load = ''; if (go(c, p, j, 'gather', HOUR * 0.8, null, j)) { p.load = g; return true; } }
  }
  return false;
}

// ---------------------------------------------------------------- Each other
/** Two who are in the same place, with time on their hands. */
export function meet(c: City) {
  const l = c.folk.filter((p) => (p.act === 'talk' || p.act === 'rest') && !p.path.length && !p.sick), seen = new Map<string, Person>();
  for (const a of l) {
    const k = p2(a), b = seen.get(k); if (!b) { seen.set(k, a); continue; } seen.delete(k); if (next(c) > 0.55) continue; const like = a.fac === b.fac ? 0.8 : a.fac === 3 - b.fac ? 0.42 : 0.62, r = next(c);
    if (r < like) {
      remember(c, a, 'chat', b.id); remember(c, b, 'chat', a.id); const both = a.age > 17 && b.age > 17 && a.fam !== b.fam;
      if (both && !a.mate && !b.mate && Math.abs(a.age - b.age) < 14 && next(c) < 0.12) { a.mate = b.id; b.mate = a.id; remember(c, a, 'love', b.id); remember(c, b, 'love', a.id); if (a.home && b.home && a.home !== b.home) { b.home = a.home; net(c).moved = true; } }
      else if (!a.pals.includes(b.id) && a.pals.length < 4 && b.pals.length < 4 && next(c) < 0.3) { a.pals.push(b.id); b.pals.push(a.id); remember(c, a, 'friend', b.id); remember(c, b, 'friend', a.id); if (a.foe === b.id) a.foe = 0; if (b.foe === a.id) b.foe = 0; }
      // Whoever feels it more brings the other a little closer.
      if (a.fac !== b.fac) { const [s, w] = a.aff[a.fac] > b.aff[b.fac] ? [a, b] : [b, a]; w.aff[s.fac] = Math.min(100, w.aff[s.fac] + 3); if (next(c) < 0.06) remember(c, w, 'won', s.id); }
    } else if (a.fac !== b.fac && r > 0.88) { remember(c, a, 'row', b.id); remember(c, b, 'row', a.id); a.foe = b.id; b.foe = a.id; }
    else if (next(c) < 0.2) { const [g, t] = a.trait === 4 ? [a, b] : [b, a]; remember(c, t, 'help', g.id); show(c, g, 'heart'); }
  }
}
const p2 = (p: Person) => (p.to ? `${p.act}${p.to}` : `${Math.round(p.x / 3)},${Math.round(p.y / 3)}`);
