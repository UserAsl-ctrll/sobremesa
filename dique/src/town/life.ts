/** What a place is like to live in: who looks after it, how clean the air is, what the land is worth and how people feel about all of it. */
import { BEDS, N, RANKS, SERVICE, TRADES, type Care } from './data.ts';
import { ROCK, RUINS, SEA, X, Y, at, inside, isZone, net, open, people, season, size, type City, type Lot } from './city.ts';
import { asks, draws, hands, juice, posts, smokes, tier, wet, working, works } from './economy.ts';
import { walk } from './flood.ts';
import { hash, next } from '../sim/rng.ts';

export const beds = (l: Lot) => Math.round(BEDS[l.lv] * size(l) * (size(l) > 1 ? 1.15 : 1));
export const care = (c: City, l: Lot, k: Care) => (l.door < 0 ? 0 : net(c).care[k][l.door]);
export const smog = (c: City, l: Lot) => c.smoke[at(l.x + (l.w >> 1), l.y + (l.h >> 1))];
export const worth = (c: City, l: Lot) => net(c).value[at(l.x + (l.w >> 1), l.y + (l.h >> 1))];

/** Light, water and rubbish, every day: they travel under the streets, so whoever has a street has them, if there is enough. */
export function pipes(c: City) {
  const sun = [0.95, 1.1, 0.85, 0.5][season(c)] * (c.storm ? 0.1 : 1), wind = [1, 0.8, 1.05, 1.15][season(c)] * (c.storm ? 1.3 : 0.85 + hash(Math.floor(c.tick / 60), 3, c.seed % 50) * 0.3); let kw = 0, use = 0, water = 0, drink = 0, clean = 0;
  for (const l of c.lots) { if (!l.lv || l.door < 0) continue; use += draws(c, l); if (l.kind === 'home') drink += l.n; else if (l.kind === 'farm' && open(l)) drink += l.w * l.h * 3; if (isZone(l.kind)) continue; const s = SERVICE[l.kind], w = s.kw || s.water || s.clean ? works(c, l) : 0; if (s.kw) kw += s.kw * w * (l.kind === 'solar' ? sun : l.kind === 'turbine' ? wind : 1); if (s.water) water += s.water * w * (c.dry ? 0.65 : 1); if (s.clean) clean += s.clean * w; }
  // What fits in a few barrels and the lanterns they brought.
  c.power = { made: kw + 12, used: use }; c.water = { made: water + 60, used: drink, clean };
}
/** Every ten days: who is looked after by what, the smoke, and what each tile is worth. */
export function survey(c: City) {
  const q = net(c); for (const k of Object.keys(q.care) as Care[]) q.care[k].fill(0); q.high.fill(0); c.smoke.fill(0);
  for (const l of c.lots) {
    const s = smokes(c, l); if (s) puff(c, l, s); if (isZone(l.kind) || !l.lv) continue; const k = SERVICE[l.kind]; if (!k.care) continue;
    const far = k.reach! * 4, seen: [number, number][] = []; let folk = 0; walk(c, l.door, far, (h) => { folk += h.n; }, (i, d) => seen.push([i, d])); l.load = folk / k.serves!;
    const e = works(c, l) * Math.min(1, 1 / Math.max(0.01, l.load)), m = q.care[k.care]; for (const [i, d] of seen) { const v = e * (1 - 0.6 * (d / far) ** 2); m[i] = 1 - (1 - m[i]) * (1 - v); if (l.kind === 'college') q.high[i] = 1 - (1 - q.high[i]) * (1 - v); }
  }
  for (let i = 0; i < N * N; i++) if (c.smoke[i] < 0) c.smoke[i] = 0;
  const v = q.value, x1 = N - 1; let green = 0, land = 0;
  for (let i = 0; i < N * N; i++) {
    if (c.ground[i] === SEA) { v[i] = 0; continue; } land++; if (c.life[i] > 1) green++; const x = X(i), y = Y(i); let d = -1; if (c.road[i]) d = i; else for (let r = 1; r < 3 && d < 0; r++) for (const j of [x + r <= x1 ? i + r : -1, x >= r ? i - r : -1, i + N * r, i - N * r]) if (j >= 0 && j < N * N && c.road[j]) { d = j; break; }
    let n = 26 + c.life[i] * 3 - Math.min(34, c.smoke[i] * 7) - (c.ground[i] === RUINS ? 8 : 0); if (d >= 0) n += q.care.fun[d] * 22 + q.care.health[d] * 8 + q.care.school[d] * 10 + q.care.safe[d] * 7 + q.care.fire[d] * 4 - Math.min(14, c.traffic[d] / 14); if (shoreNear(c, x, y)) n += 9;
    v[i] += (Math.max(0, Math.min(100, n)) - v[i]) * 0.5;
  }
  c.green = green / land;
}
const shores = new WeakMap<Uint8Array, Uint8Array>();
function shoreNear(c: City, x: number, y: number) { let m = shores.get(c.ground); if (!m) { m = new Uint8Array(N * N); for (let i = 0; i < N * N; i++) if (c.ground[i] === SEA) for (let v = -4; v < 5; v++) for (let u = -4; u < 5; u++) if (inside(X(i) + u, Y(i) + v)) m[i + v * N + u] = 1; shores.set(c.ground, m); } return m[at(x, y)]; }
function puff(c: City, l: Lot, s: number) { const cx = l.x + l.w / 2 - 0.5, cy = l.y + l.h / 2 - 0.5, R = s < 0 ? 6 : 8; for (let y = Math.floor(cy - R); y <= cy + R; y++) for (let x = Math.floor(cx - R); x <= cx + R; x++) if (inside(x, y)) { const d = Math.hypot(x - cx, y - cy); if (d < R) c.smoke[at(x, y)] += s * 0.42 * (1 - d / R); } }
/** Dead land wakes up near water, gardens and fields, and dies under the smoke. A few tiles a day, all over the valley. */
export function sprout(c: City) {
  const q = net(c);
  for (let k = 0; k < 160; k++) {
    const i = Math.floor(next(c) * N * N); if (c.ground[i] === SEA || c.ground[i] === ROCK || c.ground[i] === RUINS) continue; const s = c.smoke[i], o = q.occ[i] && q.byId.get(q.occ[i]); let up = 0; const x = X(i), y = Y(i);
    for (let v = -2; v < 3; v++) for (let u = -2; u < 3; u++) if (inside(x + u, y + v)) { const j = at(x + u, y + v); if (c.life[j] > c.life[i]) up++; const b = q.occ[j] && q.byId.get(q.occ[j]); if (b && (b.kind === 'park' || b.kind === 'grove' || b.kind === 'mother' || b.kind === 'farm')) up += 4; }
    const was = c.life[i]; if (s > 1.6 && was > 0 && next(c) < 0.5) c.life[i]--; else if (s < 0.7 && was < 4 && next(c) < up * 0.045) c.life[i]++;
    if (c.life[i] !== was) q.dirty.add(i); if (!o && !c.road[i] && !c.zone[i] && !c.tree[i] && c.life[i] > 2 && next(c) < 0.03) { c.tree[i] = 1 + Math.floor(next(c) * 7); q.dirty.add(i); } else if (c.tree[i] && c.life[i] < 1 && was === 1) q.dirty.add(i);
  }
}
/** How a home feels, and why: every reason with what it adds or takes, the heaviest first. */
export function mood(c: City, h: Lot) {
  const w: [string, number][] = [], t = h.lv - 1, put = (k: string, n: number) => { if (Math.abs(n) >= 1) w.push([k, Math.round(n)]); }, folk = people(c), need = hands(c, h);
  put('Trabajo', need ? (working(h) / need - 0.6) * 42 : 0); put('Comida', h.fed > 0.98 ? 5 : -(1 - h.fed) * 45); put('Cosas para casa', (h.had - 0.5) * 14); put('Luz', (juice(c) - 1) * 38); put('Agua', (wet(c) - 1) * 48); put('Sueldo sin cobrar', -h.off * 30);
  if (c.rank > 0) { put('Salud', (care(c, h, 'health') - 0.35) * [14, 18, 22][t]); put('Escuela', (care(c, h, 'school') - 0.3) * [8, 14, 16][t]); put('Basura', -Math.min(18, (c.waste / Math.max(1, folk)) * 5)); }
  put('Parques y ocio', (care(c, h, 'fun') - 0.3) * [12, 16, 24][t]); if (c.rank > 1) put('Seguridad', (care(c, h, 'safe') - 0.35 - (c.laws.includes('open') ? 0.2 : 0) + (c.laws.includes('watch') ? 0.35 : 0)) * 14);
  put('Humo', -Math.min(26, smog(c, h) * 6) * [0.7, 1, 1.4][t]); const far = h.jobs.length ? h.jobs.reduce((n, j) => n + j.n * j.far, 0) / Math.max(1, working(h)) : 0; put('Camino al trabajo', far > 110 ? -Math.min(15, (far - 110) / 12) : 0); put('Impuestos', (9 - c.tax.home) * 1.7);
  put('Jornada corta', c.laws.includes('short') ? 8 : 0); put('Toque de queda', c.laws.includes('watch') ? -5 : 0); put('Fiesta', c.done.includes('party') ? 6 : 0); put('Les fallamos', c.done.includes('shame') ? -5 : 0);
  w.sort((a, b) => Math.abs(b[1]) - Math.abs(a[1])); h.why = w; const to = Math.max(0, Math.min(100, 52 + w.reduce((n, q) => n + q[1], 0))); h.happy += (to - h.happy) * 0.4;
}
/** Schooling raises what people can do, up to technicians with a school and to scientists with a university. */
export function learn(c: City, h: Lot) { const s = care(c, h, 'school'), u = h.door < 0 ? 0 : net(c).high[h.door], to = Math.max(0.12, Math.min(0.64, s * 0.85) + (s > 0.3 ? u * 0.5 : 0)); h.skill += (to - h.skill) * (to > h.skill ? 0.12 * (c.laws.includes('school') ? 1.6 : 1) : 0.015); h.skill = Math.max(0, Math.min(1, h.skill)); }

export interface Tally { folk: number; hands: number[]; work: number; asks: number[]; staff: number; room: number; happy: number; seats: number; food: number; vacant: number }
/** The city in a few figures. `hands` and `asks` go by schooling. */
export function tally(c: City): Tally {
  const t: Tally = { folk: 0, hands: [0, 0, 0, 0], work: 0, asks: [0, 0, 0, 0], staff: 0, room: 0, happy: 0, seats: 0, food: 0, vacant: 0 };
  for (const l of c.lots) {
    if (l.kind === 'home') { if (!l.lv) { t.room += 4 * size(l); t.vacant += 4 * size(l); continue; } t.folk += l.n; t.hands[tier(l)] += hands(c, l); t.work += working(l); t.room += beds(l); t.vacant += Math.max(0, beds(l) - l.n); t.happy += l.happy * l.n; continue; }
    if (l.door < 0) continue; if (!l.lv) { t.asks[1] += isZone(l.kind) ? size(l) * 2 : 0; if (l.kind === 'shop') t.seats += size(l) * 20; if (l.kind === 'farm') t.food += size(l) * 11; continue; } const p = posts(c, l); t.asks[asks(l)] += p; t.staff += l.staff; if (l.kind === 'shop' && open(l)) t.seats += p * 20; if (l.kind === 'farm' && open(l)) t.food += p * 14;
  }
  t.happy = t.folk ? t.happy / t.folk : 55; return t;
}
export const sum = (a: number[]) => a.reduce((n, v) => n + v, 0);

/** What is still missing for a building to become something better, in words. Nothing means it is about to. */
export function lacks(c: City, l: Lot): string[] {
  const up = l.lv + 1, m: string[] = []; if (!isZone(l.kind) || !l.lv || up > 3) return ['No puede crecer más']; const v = worth(c, l), rank = up === 2 ? 1 : 3; if (c.rank < rank) m.push(`Que esto sea ${RANKS[rank].name.toLowerCase()}`);
  if (l.kind === 'home') { if (l.skill < [0, 0, 0.34, 0.67][up]) m.push(up === 2 ? 'Escuela cerca, y tiempo para aprender' : 'Universidad cerca, y tiempo para aprender'); if (v < [0, 0, 38, 60][up]) m.push(`Un barrio mejor: vale ${Math.round(v)} y pide ${[0, 0, 38, 60][up]}`); if (h50(l) < [0, 0, 52, 62][up]) m.push('Vivir más contentos'); if (juice(c) < 0.9 || wet(c) < 0.9) m.push('Luz y agua sin cortes'); if (l.cash < l.n * [0, 0, 16, 40][up] || l.n < beds(l) * 0.7) m.push(l.n < beds(l) * 0.7 ? 'Que se llene' : 'Ahorrar para la obra'); return m; }
  const p = Math.round(size(l) * (up === 2 ? 3 : 5)); const y = tally(c), can = up === 2 ? y.hands[2] + y.hands[3] : y.hands[3], ask = up === 2 ? y.asks[2] + y.asks[3] : y.asks[3]; if (l.kind !== 'farm' && can < ask + p) m.push(`Más ${TRADES[up].toLowerCase()}: hay ${can} y harían falta ${Math.round(ask + p)}`);
  if (l.staff < posts(c, l) * 0.8) m.push('Tener la plantilla llena'); if (l.cash < size(l) * [0, 0, 110, 260][up]) m.push('Ganar para pagar la obra'); if (l.kind === 'shop' && l.load < 0.65) m.push('Más clientes'); if (l.kind === 'shop' && v < [0, 0, 36, 55][up]) m.push('Una calle mejor'); if (l.kind === 'work' && juice(c) < 0.9) m.push('Luz sin cortes'); return m;
}
const h50 = (l: Lot) => l.happy;

