/** What loose water does to people, houses and fields, and when the river comes down in a surge. */
import { lately, mark } from './chronicle.ts';
import { DAY, KIND, N, type Res } from './data.ts';
import { WET, depthAt, nextSize, pools, reachOf, water } from './hydro.ts';
import { next, noise } from './rng.ts';
import { remember } from './society.ts';
import { D, FERTILE, X, Y, at, float, has, isWater, say, use, type State } from './state.ts';
import { hours } from './time.ts';

const SPOILS: Res[] = ['biomass', 'meals', 'rations', 'medkits'];
/** The level at which a bridge gives way. */
export const BRIDGE = 118;

/** Announces a surge. It takes a while to come down, and that while is yours. */
export function surge(s: State, wait = 0.4, size = nextSize(s)) {
  if (s.surge) return;
  const from = s.tick + Math.round(DAY * wait); s.surge = { from, until: from + DAY / 2, size }; s.surges++;
  say(s, `Baja una riada: llega en ${hours(wait)}`, 'bad', 42, 52);
}
export function river(s: State) {
  for (const i of water(s)) if (s.ground[i] === 0 && !s.road[i] && noise(X(i) / 4, Y(i) / 4, s.seed % 53) > 0.56) { s.ground[i] = FERTILE; D(s).dirty.add(i); }
  const g = s.surge;
  if (g && s.tick === g.from) { mark(s, 'surge', 'Entra una riada', 'bad', lately(s, ['storm'], 1), 40, 52); say(s, 'La riada entra en la presa', 'bad', 40, 52); }
  if (g && s.tick >= g.until) { s.surge = null; say(s, 'Pasa la riada', 'good'); }
  if (s.tick % 30 === 0) soak(s);
}
function soak(s: State) {
  const c = s.canal;
  // An open dam washes the sludge away.
  if (c.gate[0] === 2 && c.level[0] > 5) for (const b of s.buildings) if (has(b.stock, 'sludge') > 0) use(s, b.stock, 'sludge', 0.35);
  // Harvests wear the good soil out, little by little.
  for (const b of s.buildings) if (b.kind === 'greenhouse' && b.eff > 0) for (let y = b.y; y < b.y + b.h; y++) for (let x = b.x; x < b.x + b.w; x++) if (s.ground[at(x, y)] === FERTILE && next(s) < 30 / DAY / 9) s.ground[at(x, y)] = 0;
  if (!pools(s).length && c.level.every((v) => v <= 100)) return;
  for (const b of s.buildings) {
    const d = depthAt(s, b); if (d <= WET || !b.tier) continue;
    b.hp = Math.max(1, b.hp - d * (b.tier === 4 ? 15 : 30)); float(s, b.x + b.w / 2, b.y, 'Inundado', 'bad');
    say(s, 'El canal se sale y entra en los edificios', 'bad', b.x, b.y);
    for (const r of SPOILS) if (has(b.stock, r) > 0) use(s, b.stock, r, has(b.stock, r) * 0.08);
    if (b.kind === 'greenhouse') { b.cycle = 0; let n = 0; for (let y = b.y; y < b.y + b.h; y++) for (let x = b.x; x < b.x + b.w; x++) if (s.ground[at(x, y)] !== FERTILE && next(s) < 0.2) { s.ground[at(x, y)] = FERTILE; n++; } if (n) float(s, b.x, b.y, 'Deja limo', 'good'); }
    if (KIND[b.kind].beds) for (const q of s.citizens) if (q.home === b.id && next(s) < 0.3) { remember(s, q, 'flood', lately(s, ['surge'], 2)); if (q.sick <= 0 && next(s) < 0.02) q.sick = 100; }
  }
  for (const q of s.citizens) if (s.flood[at(Math.round(q.x), Math.round(q.y))] > 0.45) { q.health -= 2; float(s, q.x, q.y, 'Le lleva el agua', 'bad'); }
  for (let i = 0; i < N * N; i++) if (s.road[i] === 4) { const r = reachOf(s, i); if (r >= 0 && c.level[r] > BRIDGE && next(s) < 0.04) { snap(s, i); break; } }
}
/** Takes a whole bridge away. Whoever was on it ends up on the bank. */
function snap(s: State, from: number) {
  const seen = new Set<number>(), go = [from]; let bank = -1;
  while (go.length) { const i = go.pop()!; if (seen.has(i)) continue; if (!isWater(s, i)) { if (s.road[i] && bank < 0) bank = i; continue; } if (s.road[i] !== 4) continue; seen.add(i); go.push(i + 1, i - 1, i + N, i - N); }
  for (const i of seen) { s.road[i] = 0; D(s).dirty.add(i); s.canal.broken.push(i); }
  if (bank >= 0) for (const m of [...s.citizens, ...s.carts]) if (seen.has(at(Math.round(m.x), Math.round(m.y)))) { m.x = X(bank); m.y = Y(bank); m.path = []; if ('health' in m) { m.health -= 25; m.sick = Math.max(m.sick, 40); remember(s, m, 'flood'); } }
  say(s, 'El agua se lleva un puente', 'bad', X(from), Y(from)); float(s, X(from), Y(from), '¡El puente!', 'bad');
}
/** Tiles of lost bridges that nobody has put back. */
export const lost = (s: State) => s.canal.broken.filter((i) => s.road[i] !== 4 && !s.works.some((w) => w.i === i));
