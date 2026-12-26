/** Somebody who plays «Las siete noches» on their own, to measure how long it takes and how hard it is. `skill` from 0 (does not touch it) to 2 (plays well). */
import { SPOTS, type Spot } from './sagadata.ts';
import { again, chart, decide, night, price, spots, step, today, type Game, type Pad } from './saga.ts';

const ways = new Map<Spot, Float32Array>();
/** On foot: to the neighbouring tile that is closest to where it is going. */
function walk(g: Game, k: Spot): Pad { let f = ways.get(k); if (!f) ways.set(k, f = chart(g.s, SPOTS[k].at)); const x = Math.round(g.you.x), y = Math.round(g.you.y); let b = [0, 0], v = 1e9; for (const [i, j] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (f[(y + j) * 128 + x + i] < v) { v = f[(y + j) * 128 + x + i]; b = [i, j]; } const dx = x + b[0] - g.you.x, dy = y + b[1] - g.you.y, d = Math.hypot(dx, dy) || 1; return { x: dx / d, y: dy / d }; }
const LOVED: Spot[] = ['homes', 'spears', 'wallN', 'north', 'bows', 'garden', 'south', 'forge', 'heart', 'beach', 'clinic', 'wallS'];
export function bot(g: Game, skill: 0 | 1 | 2, pick = 0): Pad {
  const y = g.you, to = (x: number, z: number, near = 0.3): Pad => { const dx = x - y.x, dy = z - y.y, d = Math.hypot(dx, dy); return d < near ? { x: 0, y: 0 } : { x: dx / d, y: dy / d }; };
  if (g.phase === 'day') {
    const q = today(g.tale).ask; if (q && !g.tale.asked) decide(g, (g.tale.night * 7 + pick) % 2 ? q.a : q.b);
    const l = spots(g.tale), k = g.paid && g.tale.coin + g.paid.n >= price(g.tale, g.paid.spot) ? g.paid.spot : skill && LOVED.find((q) => l.includes(q) && price(g.tale, q) <= g.tale.coin); if (!k || g.t > 90) { night(g); return { x: 0, y: 0 }; }
    return Math.hypot(SPOTS[k].at[0] - y.x, SPOTS[k].at[1] - y.y) < 3 ? to(SPOTS[k].at[0], SPOTS[k].at[1], 0.8) : walk(g, k);
  }
  if (g.phase !== 'night' || !skill) return { x: 0, y: 0 };
  // Whoever is closest to the dam goes first; playing well also means leaving the circle and using the strike on several.
  const f = g.foes.slice().sort((a, b) => Math.hypot(a.x - 59, a.y - 55) - Math.hypot(b.x - 59, b.y - 55))[0]; if (!f) return to(62, 57);
  if (skill === 2 && f.kind === 'chief' && f.wind > 0) return to(2 * y.x - f.x, 2 * y.y - f.y);
  const p = to(f.x, f.y, 1.3), n = g.foes.filter((q) => Math.hypot(q.x - y.x, q.y - y.y) < 2.6).length;
  if (skill === 2) { p.strike = n > 2 || (f.kind === 'ram' && f.dizzy > 0 && n > 0) || (f.kind === 'chief' && n > 0); if (y.hp < 28 && !g.strike) { p.x = -p.x; p.y = -p.y; } } else p.strike = Math.floor(g.t * 30) % 90 === 0;
  return p;
}
/** A whole game, and what came of it. Gives up after `tries` lost nights. */
export function whole(g: Game, skill: 0 | 1 | 2, pick = 0, tries = 12) {
  const l: { night: number; secs: number; day: number; dam: number; lost: number; down: number }[] = []; let lost = 0, down = 0, was = false, day = 0, secs = 0;
  while (g.phase !== 'end' && lost < tries) {
    const n = g.tale.night, ph = g.phase; step(g, bot(g, skill, pick)); if (ph === 'day') day += 1 / 30; else secs += 1 / 30;
    if (g.you.down > 0 && !was) down++; was = g.you.down > 0;
    if ((g.phase as string) === 'lost') { lost++; again(g); } else if (ph === 'night' && g.phase !== 'night') { l.push({ night: n, secs: Math.round(secs), day: Math.round(day), dam: +(g.tale.dam ?? 0).toFixed(2), lost, down }); secs = day = 0; down = 0; }
  }
  return { list: l, lost, end: g.tale.end, coin: g.tale.coin, lv: g.tale.lv, gone: g.tale.gone };
}
