/** Nobody orders a house to be built. People look at what is missing and put their own money: this is that decision, over and over. */
import { next } from '../sim/rng.ts';
import { DAYS, ZONES, type Zone } from './data.ts';
import { X, Y, add, at, make, net, raze, size, type City, type Lot } from './city.ts';
import { near, price } from './economy.ts';
import { beds, lacks, learn, mood, sum, tally } from './life.ts';

const cut = (n: number) => Math.max(-1, Math.min(1, n));
/** How much each thing is wanted, from -1 to 1. */
export function wants(c: City) {
  const t = tally(c), h = sum(t.hands), p = sum(t.asks), idle = h - t.work, gaps = p - t.staff, tax = (z: Zone) => (9 - c.tax[z]) / 14, w = c.want, young = t.folk < 60 ? 0.35 : 0;
  const to: Record<Zone, number> = {
    home: cut((gaps - idle) / Math.max(8, h * 0.14) + (t.happy - 52) / 45 + 0.12 + tax('home') + young + (c.laws.includes('open') ? 0.15 : 0)) - (t.vacant > Math.max(14, t.room * 0.14) ? 0.8 : 0),
    shop: cut((t.folk * 1.15 + 14 - t.seats) / Math.max(30, t.folk * 0.25) + tax('shop')),
    farm: cut((t.folk * 1.15 + 16 - t.food) / Math.max(40, t.folk * 0.3) + tax('farm') + (idle - gaps > h * 0.08 ? 0.15 : 0)),
    work: cut((idle - gaps * 0.8) / Math.max(6, h * 0.1) + 0.18 + tax('work') + (price(c, 'goods') / 7.5 - 0.62) * 0.8),
  };
  for (const z of ZONES) w[z] += (cut(to[z]) - w[z]) * 0.5;
}
/** Every day somebody looks for a plot. */
export function settle(c: City) {
  const q = net(c), t = c.lots.length;
  for (const z of ZONES) {
    const d = c.want[z]; if (d < 0.08) continue; const tries = d * (0.35 + Math.sqrt(t) / 14) * (z === 'home' && c.laws.includes('open') ? 1.5 : 1); let n = Math.floor(tries) + (next(c) < tries % 1 ? 1 : 0);
    while (n-- > 0) { const l = q.free[z]; if (!l.length) break; let best = -1, top = -1e9; for (let k = 0; k < 7; k++) { const i = l[Math.floor(next(c) * l.length)], v = taste(c, z, i); if (v > top && reach(c, i)) { top = v; best = i; } } if (best >= 0) raise(c, z, best); }
  }
}
const reach = (c: City, i: number) => { const x = X(i), y = Y(i), q = net(c); for (let v = -2; v < 3; v++) for (let u = -2; u < 3; u++) if (Math.abs(u) + Math.abs(v) < 3 && q.on[at(x + u, y + v)]) return true; return false; };
/** What each one looks for: homes, a good street; shops, people walking by; workshops, ruins close at hand; fields, dark soil. */
function taste(c: City, z: Zone, i: number) { const q = net(c), v = q.value[i] - c.smoke[i] * (z === 'home' ? 8 : 0); if (z === 'home') return v; if (z === 'farm') return c.rich[i]; let walk = 0; for (let k = 1; k < 3; k++) for (const j of [i + k, i - k, i + 128 * k, i - 128 * k]) walk = Math.max(walk, c.traffic[j] ?? 0); return z === 'shop' ? v + walk : -Math.abs(X(i) - 48) * 0.05 + near(c, { x: X(i), y: Y(i), w: 1, h: 1 } as Lot).n / 40; }
function raise(c: City, z: Zone, i: number) {
  const q = net(c), k = c.zone[i], ok = (x: number, y: number) => { const e = c.elev[at(x, y)]; for (const j of [at(x, y), at(x + 1, y), at(x, y + 1), at(x + 1, y + 1)]) if (c.zone[j] !== k || q.occ[j] || c.road[j] || c.elev[j] !== e) return false; return true; }, x = X(i), y = Y(i);
  let big: [number, number] | null = null; if (z === 'farm' || next(c) < (z === 'work' ? 0.6 : z === 'home' ? 0.3 + c.rank * 0.12 : 0.15 + c.rank * 0.1)) for (const [a, b] of [[0, 0], [-1, 0], [0, -1], [-1, -1]]) if (ok(x + a, y + b)) { big = [x + a, y + b]; break; }
  if (z === 'farm' && !big) return; const s = big ? 2 : 1, l = make(c, z, big ? big[0] : x, big ? big[1] : y, s, s, DAYS[1] + (big ? 8 : 0));
  // They bring what they have with them.
  const own = z === 'home' ? 0 : size(l) * (z === 'work' ? 190 : z === 'shop' ? 170 : 90) + 120; l.cash += own; c.outside -= own; add(l.now, 'start', own);
}
/** A day of work on whatever is half built. */
export function toil(c: City, done: (l: Lot) => void) { for (const l of c.lots) if (l.left > 0 && --l.left === 0) { const first = !l.lv; l.lv = l.next; for (let y = l.y; y < l.y + l.h; y++) for (let x = l.x; x < l.x + l.w; x++) net(c).dirty.add(at(x, y)); net(c).version++; if (first && l.kind === 'home') come(c, l, Math.max(2, Math.ceil(beds(l) * 0.4))); done(l); } }
export function come(c: City, h: Lot, n: number) { n = Math.min(n, beds(h) - h.n); if (n <= 0) return 0; const each = 32; h.skill = (h.skill * h.n + 0.13 * n) / (h.n + n); h.n += n; h.cash += each * n; c.outside -= each * n; add(h.now, 'start', each * n); return n; }
export function go(c: City, h: Lot, n: number) { n = Math.min(h.n, n); if (!n) return; const k = (h.cash * n) / h.n; h.cash -= k; c.outside += k; add(h.now, 'gone', -k); h.n -= n; }

/** The end of the month at home: how it went, whether somebody comes or goes, and whether they can afford better. */
export function dwell(c: City, h: Lot) {
  if (!h.n) { if (h.lv && !h.left) { if (c.want.home > 0.05 && h.happy > 40 && ++h.bad < 9) { if (h.bad > 1) come(c, h, Math.ceil(beds(h) * 0.3)); } else if (++h.bad > 6) raze(c, h); } return; }
  h.bad = 0; learn(c, h); mood(c, h); const f = Math.ceil(beds(h) * 0.25);
  if (h.happy < 34) go(c, h, Math.max(1, Math.round(h.n * (0.15 + (34 - h.happy) / 90)))); else if (h.happy > 44 && c.want.home > 0 && h.n < beds(h)) come(c, h, c.laws.includes('open') ? Math.ceil(f * 1.5) : f);
  rise(c, h, h.n * [0, 16, 40][h.lv]);
}
export function rise(c: City, l: Lot, cost = size(l) * [0, 110, 260][l.lv]) { if (l.left || l.lv > 2 || l.shut || lacks(c, l).length || next(c) > 0.55) return; l.cash -= cost; c.outside += cost; add(l.now, 'build', -cost); l.next = l.lv + 1; l.left = l.days = DAYS[l.lv + 1]; }
