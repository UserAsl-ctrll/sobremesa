/** What runs under everything: the weather, light and water hour by hour, supper, health, how each person feels and the land coming back. */
import { next } from './rng.ts';
import { DRAWS, DRINK, DRINKS, FAC, HALL, KW, LAWS, N, SERVICE, SMOKE, WATER, YEAR, type Care, type Fac, type ServiceId } from './data.ts';
import { RUINS, SEA, at, beside, crowded, dayOf, get, hourOf, isZone, living, net, open, say, season, size, staff, stock, type City, type Lot, type Person } from './city.ts';
import { reflect, remember, tell, TRAITS, weight } from './memory.ts';
import { part, shift } from './folk.ts';

// ---------------------------------------------------------------- Weather
/** Of each ten days in spring, summer, autumn and winter: rain, clouds, storms, heat. The rest is sun. */
const SKIES = [[3, 3, 0.5, 0], [0.8, 1.5, 0.5, 3], [2.5, 3, 1, 0], [2, 4, 1, 0]];
export function weather(c: City) { const s = SKIES[season(c)]; let r = next(c) * 10; const was = c.sky; c.sky = (r -= s[0]) < 0 ? 'rain' : (r -= s[1]) < 0 ? 'cloud' : (r -= s[2]) < 0 ? 'storm' : (r -= s[3]) < 0 ? 'heat' : 'sun'; const wet = c.sky === 'rain' || c.sky === 'storm'; c.dry = wet ? 0 : c.dry + (c.sky === 'heat' ? 2 : 1); if (wet && c.done.includes('dry')) { c.first.water = 'home'; c.done = c.done.filter((d) => d !== 'dry'); } if (c.sky === 'storm' && was !== 'storm') say(c, 'Hoy hay tormenta: poco sol, mucho viento', 'info'); if (c.dry === 7 || c.dry === 8) say(c, 'Hace una semana que no llueve. El río baja con la mitad', 'bad'); }
export const drought = (c: City) => c.dry >= 7;
/** How much of what a panel can give there is at each hour: four times as much on a summer noon as over a winter day. */
export const sun = (c: City, h = hourOf(c)) => { const s = season(c), day = [6.5, 7.5, 5.5, 4.5][s], a = Math.abs(h - 13) / day; return a >= 1 ? 0 : Math.cos((a * Math.PI) / 2) * [0.75, 0.9, 0.6, 0.42][s] * { sun: 1, heat: 1, cloud: 0.4, rain: 0.25, storm: 0.12 }[c.sky]; };
export const wind = (c: City) => ({ sun: 0.28, heat: 0.12, cloud: 0.4, rain: 0.5, storm: 0.85 })[c.sky] * [1, 0.8, 1.1, 1.2][season(c)];

// ---------------------------------------------------------------- Light and water
const manned = (c: City, l: Lot) => { const j = isZone(l.kind) ? 0 : SERVICE[l.kind].jobs; return j ? Math.min(1, staff(c, l).length / j) : 1; };
export const gives = (c: City, l: Lot): number => { if (!open(l) || isZone(l.kind)) return 0; const kw = SERVICE[l.kind].kw ?? 0; return l.kind === 'hall' ? HALL.kw : l.kind === 'solar' ? kw * sun(c) : l.kind === 'turbine' ? kw * wind(c) : l.kind === 'wheel' ? kw * (drought(c) ? 0.5 : 1) : kw * (0.3 + 0.7 * manned(c, l)); };
export const uses = (c: City, l: Lot): number => { if (!open(l)) return 0; if (l.kind === 'home') { const h = hourOf(c); return living(c, l).length * KW[l.lv] * (h > 18 && h < 23 ? 2.2 : h < 6 ? 0.45 : 0.85) * (c.laws.includes('meter') ? 0.75 : 1); } if (isZone(l.kind)) { const h = hourOf(c); return l.lv && (l.kind !== 'farm' || l.lv > 1) && h > 6.5 && h < 7 + shift(c) ? DRAWS[l.lv] * (size(l) > 1 ? 2.2 : 1) * (l.kind === 'shop' ? 0.5 : 1) : 0; } return l.kind === 'hall' ? 0.6 : SERVICE[l.kind].jobs || l.kind === 'pump' ? 1.2 : 0; };
export const drinks = (c: City, l: Lot): number => (!open(l) ? 0 : l.kind === 'home' ? living(c, l).length * WATER * (c.laws.includes('meter') ? 0.75 : 1) : l.kind === 'farm' ? DRINKS[l.lv] * (size(l) > 1 ? 3 : 1) * (l.lv === 1 && (c.sky === 'rain' || c.sky === 'storm') ? 0 : c.sky === 'heat' ? 1.5 : season(c) === 3 ? 0.4 : 1) : 0);
/** Each hour what there is goes round in the order the player has chosen. What is left over is kept, if there is anywhere to keep it. */
export function flows(c: City) {
  const e = c.light, w = c.water, need = { home: 0, care: 0, work: 0 }, thirst = { home: 0, farm: 0 }; e.made = w.made = e.room = w.room = 0; let clean = 0;
  for (const l of c.lots) { if (!open(l)) continue; e.made += gives(c, l); need[l.kind === 'home' ? 'home' : isZone(l.kind) ? 'work' : 'care'] += uses(c, l); const d = drinks(c, l); if (l.kind === 'farm') thirst.farm += d; else thirst.home += d; if (isZone(l.kind)) continue; const s = SERVICE[l.kind]; e.room += s.bank ?? 0; w.room += s.tank ?? 0; clean += (s.clean ?? 0) * manned(c, l); w.made += l.kind === 'hall' ? HALL.water : (s.water ?? 0) * (drought(c) ? 0.5 : 1); if (s.tank && (c.sky === 'rain' || c.sky === 'storm')) w.bank += 1.2; }
  thirst.home += c.folk.filter((p) => !p.home).length * WATER; e.used = need.home + need.care + need.work; let have = e.made + e.bank; const order = (['home', 'care', 'work'] as const).slice().sort((a, b) => +(b === c.first.light) - +(a === c.first.light));
  for (const k of order) { const g = Math.min(need[k], have); e[k] += ((need[k] ? g / need[k] : 1) - e[k]) * 0.5; have -= g; } e.bank = Math.max(0, Math.min(e.room, have));
  w.used = thirst.home + thirst.farm; let left = w.made / 24 + w.bank;
  const sip = { home: thirst.home / 24, farm: thirst.farm / 24 }, got = { home: Math.min((thirst.home / 24) * DRINK, left), farm: 0 };
  left -= got.home;
  for (const k of c.first.water === 'home' ? (['home', 'farm'] as const) : (['farm', 'home'] as const)) { const g = Math.min(sip[k] - got[k], left); got[k] += g; left -= g; }
  for (const k of ['home', 'farm'] as const) w[k] += ((sip[k] ? got[k] / sip[k] : 1) - w[k]) * 0.5;
  w.bank = Math.max(0, Math.min(w.room, left)); w.clean = Math.min(1, clean / Math.max(1, c.folk.length));
}

// ---------------------------------------------------------------- What reaches a place
/** From 0 to 1, how well somebody living there is looked after. */
export function care(c: City, l: { x: number; y: number }, k: Care): number { let best = 0, all = 0; for (const s of c.lots) { if (!open(s) || isZone(s.kind)) continue; const d = SERVICE[s.kind]; if (d.care !== k) continue; const m = manned(c, s); all += d.serves! * m; const f = Math.hypot(s.x - l.x, s.y - l.y) / d.reach!; if (f < 1.25) best = Math.max(best, m * Math.min(1, (1.25 - f) * 3)); } return best * Math.min(1, all / Math.max(1, c.folk.length)); }
export const smog = (c: City, l: { x: number; y: number }) => c.smoke[at(l.x, l.y)];
const hasKitchen = (c: City, l: Lot) => c.lots.some((k) => k.kind === 'kitchen' && open(k) && staff(c, k).length && Math.hypot(k.x - l.x, k.y - l.y) < SERVICE.kitchen.reach!);

/** Supper, at half past eight: one ration each, a fifth less for those who eat together. */
export function supper(c: City) {
  let seats = c.lots.filter((l) => l.kind === 'kitchen' && open(l) && staff(c, l).length).length * SERVICE.kitchen.serves!; const eat = (p: Person, ok: boolean, together = false) => { if (ok) { p.hungry = 0; if (together) remember(c, p, 'fed'); } else { p.hungry++; remember(c, p, 'hungry'); } };
  for (const l of c.lots) { if (l.kind !== 'home') continue; const all = living(c, l), k = seats >= all.length && hasKitchen(c, l) ? 0.8 : 1; if (k < 1) seats -= all.length; for (const p of all) { if (l.lv && l.food >= k * 0.7) { l.food = Math.max(0, l.food - k); eat(p, true, k < 1); } else eat(p, stock(c, 'food', -k, 'hall') >= k * 0.6); } }
  for (const p of c.folk) if (!p.home) eat(p, stock(c, 'food', -1, 'hall') >= 0.6);
}

// ---------------------------------------------------------------- Health and mood, once a day each
export function health(c: City, p: Person) {
  const h = get(c, p.home); if (dayOf(c) % YEAR === p.id % YEAR) p.age++; if (p.sick) { p.sick -= h && care(c, h, 'health') > 0.3 ? 2 : 1; if (p.sick <= 0) { p.sick = 0; remember(c, p, h && care(c, h, 'health') > 0.3 ? 'cured' : 'sick'); } else if (p.age > 66 && next(c) < 0.12) { say(c, `Muere ${p.name} ${p.fam}, a los ${p.age}`, 'bad', p); part(c, p, 'death'); } return; }
  const risk = 0.004 + p.hungry * 0.02 + (h?.lv ? 0 : 0.006) + (c.folk.length > 60 ? (1 - c.water.clean) * 0.008 : 0) + (h ? Math.min(3, smog(c, h)) * 0.004 : 0) + (season(c) === 3 ? 0.006 : 0) + (c.laws.includes('shift') ? 0.004 : 0) + Math.max(0, p.age - 60) * 0.0008; if (next(c) < risk) { p.sick = 3 + Math.floor(next(c) * 3); if (c.folk.length < 60) say(c, `${p.name} ${p.fam} tiene fiebre`, 'info', p); }
}
/** Everything that weighs on them, in words. The interface shows it as it is. The bigger the place, the more is taken for granted: a hut is luck in a camp and a disgrace in a city. */
export function feel(c: City, p: Person) {
  const day = dayOf(c), h = get(c, p.home), l: [string, number][] = [], add = (t: string, n: number) => { if (Math.abs(n) >= 1) l.push([t, Math.round(n)]); };
  const near = (good: string, bad: string, v: number, n: number) => { const k = v * n - c.rank * n * 0.3; add(k > 0 ? good : bad, k); }; const seen = new Set<string>(); for (const m of [...p.mem, ...p.core]) { const k = m[0] + m[2]; if (seen.has(k)) continue; seen.add(k); add(tell(c, m), weight(m, day) * 0.75); }
  add(TRAITS[p.trait].name, TRAITS[p.trait].mood); if (h?.lv) { add(['', 'Una cabaña pequeña', 'Una buena casa', 'Una casa preciosa'][h.lv], (h.lv - 1) * 6 - c.rank * 2.5); near('Sitio para verse cerca', 'Ningún sitio para verse', care(c, h, 'fun'), 8); if (c.rank) { near('Médico cerca', 'Ningún médico cerca', care(c, h, 'health'), 6); if (living(c, h).some((q) => q.age < 14)) near('Escuela para los niños', 'Los niños no tienen escuela', care(c, h, 'school'), 6); } if (c.light.home < 0.8) add('Falta luz en casa', (c.light.home - 1) * 9); if (c.water.home < 0.8) add('Falta agua en casa', (c.water.home - 1) * 14); add('Humo en el barrio', -Math.min(3, smog(c, h)) * 4); } else add('Sin techo propio', -7);
  add(c.tax > 18 ? 'Aportación alta' : 'Aportación baja', (18 - c.tax) * 0.7); for (const k of c.laws) add(`«${LAWS[k].name}»`, LAWS[k].views[p.fac] * 2.5 + (k === 'short' ? 4 : k === 'shift' ? -4 : 0)); add('El valle revive', Math.min(8, c.green / 6) * (p.fac === 2 ? 1.3 : 0.7));
  l.sort((a, b) => Math.abs(b[1]) - Math.abs(a[1])); p.why = l.slice(0, 7); p.mood = Math.max(0, Math.min(100, 40 + l.reduce((n, q) => n + q[1], 0)));
}
/** The morning after: what the night was like, what they make of it, and how they feel. */
export function wake(c: City) {
  for (const p of c.folk.slice()) { const h = get(c, p.home); if (!h?.lv) remember(c, p, 'street'); else { if (c.light.home < 0.55 && next(c) < 0.6) remember(c, p, 'dark'); if (c.water.home < 0.6) remember(c, p, 'dry'); if (smog(c, h) > 1.4 && next(c) < 0.4) remember(c, p, 'smoke'); } if (c.laws.includes('shift') && p.crew && next(c) < 0.5) remember(c, p, 'tired'); if (c.tax > 26 && p.crew && next(c) < 0.4) remember(c, p, 'robbed'); if (c.cut && p.fac !== 1 && next(c) < 0.12 * Math.min(4, c.cut)) remember(c, p, 'felled'); reflect(c, p); health(c, p); }
  c.cut = 0; for (const p of c.folk) feel(c, p);
}
export const sides = (c: City) => { const n = [0, 0, 0, 0]; for (const p of c.folk) if (p.age >= 14) n[p.fac]++; return n; };
export const nameOf = (f: number) => FAC[f as Fac].name;

// ---------------------------------------------------------------- The land
/** Smoke from what is running, spread over what is near. */
export function air(c: City) {
  const a = c.smoke; a.fill(0); for (const l of c.lots) { if (!open(l)) continue; const s = l.kind === 'work' ? SMOKE[l.lv] * (size(l) > 1 ? 2 : 1) * (c.laws.includes('clean') ? 0.4 : 1) * Math.min(1, staff(c, l).length) : isZone(l.kind) ? 0 : SERVICE[l.kind].smoke ?? 0; if (!s) continue; const r = 9; for (let v = -r; v <= r; v++) for (let u = -r; u <= r; u++) { const x = l.x + u, y = l.y + v, d = Math.hypot(u, v); if (d < r && x >= 0 && y >= 0 && x < N && y < N) a[at(x, y)] += s * (1 - d / r) ** 1.5; } } for (let i = 0; i < a.length; i++) if (a[i] < 0) a[i] = 0;
}
/** Some tiles at a time, all through the day: life goes from where there is some to where there is none, unless there is smoke. */
export function sprout(c: City) {
  const q = net(c), k = (c.laws.includes('half') ? 2 : 1) * [1.4, 0.7, 1, 0.2][season(c)] * (drought(c) ? 0.3 : 1); for (let n = 0; n < 90; n++) { const i = Math.floor(next(c) * N * N); if (c.ground[i] || c.road[i] || q.occ[i]) continue; const v = c.life[i], dirty = c.smoke[i] > 1; if (dirty) { if (v > 1 && next(c) < 0.2) { c.life[i]--; q.dirty.add(i); } continue; } let near = 0; for (const j of beside(i)) near = Math.max(near, c.ground[j] === SEA ? 3 : c.tree[j] ? c.life[j] + 1 : c.life[j]); if (near > v + 1 && next(c) < 0.05 * k) { c.life[i]++; if (v === 1) c.healed++; if (!c.tree[i] && !c.zone[i] && c.life[i] > 2 && next(c) < 0.15 && !crowded(c, i)) c.tree[i] = 1 + Math.floor(next(c) * 7); q.dirty.add(i); } }
}
export function greens(c: City) { let g = 0, all = 0; for (let i = 0; i < N * N; i++) if (c.ground[i] !== SEA && c.ground[i] !== 2) { all++; if (c.life[i] > 2 && c.ground[i] !== RUINS) g++; } c.green = Math.round((g / all) * 1000) / 10; }
export const has = (c: City, id: ServiceId) => c.lots.some((l) => l.kind === id && open(l));
