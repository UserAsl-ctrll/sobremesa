/** You, on the map: you walk to what you order and to whoever you want to listen to. It is not kept with the city. */
import { X, Y, at, dayOf, net, who, type City, type Person } from './city.ts';
import { remember } from './memory.ts';
import { way } from './path.ts';

export interface Mayor { x: number; y: number; path: number[]; k: number; face: 1 | -1; to: number }
export function mayor(c: City): Mayor { const h = c.lots.find((l) => l.kind === 'hall')!, i = h.door >= 0 ? h.door : net(c).exit; return { x: X(i), y: Y(i), path: [], k: 0, face: 1, to: 0 }; }
export function walk(c: City, m: Mayor, i: number, to = 0) { const w = way(c, at(Math.round(m.x), Math.round(m.y)), i); if (w) { m.path = w; m.k = 0; m.to = to; } }
export const heardToday = (c: City, p: Person) => p.mem.some((q) => q[0] === 'heard' && q[1] === dayOf(c));
/** Once a day somebody can be listened to. Returns them when it has just happened. */
export function stroll(c: City, m: Mayor): Person | null {
  const p = m.to ? who(c, m.to) : undefined; if (m.to && !p) m.to = 0;
  if (p && Math.hypot(p.x - m.x, p.y - m.y) < 1.6) { m.to = 0; m.path = []; m.face = p.x - p.y > m.x - m.y ? 1 : -1; if (heardToday(c, p)) return null; remember(c, p, 'heard'); if (!p.inn) { p.path = []; p.act = 'talk'; p.until = c.tick + 40; } return p; }
  if (!m.path.length) { if (p) walk(c, m, at(Math.round(p.x), Math.round(p.y)), p.id); return null; }
  m.k += 0.42; if (m.k >= m.path.length - 1) { const i = m.path[m.path.length - 1]; m.x = X(i); m.y = Y(i); m.path = []; return null; } const a = m.path[Math.floor(m.k)], b = m.path[Math.floor(m.k) + 1], t = m.k % 1, dx = X(b) - X(a), dy = Y(b) - Y(a); m.x = X(a) + dx * t; m.y = Y(a) + dy * t; if (dx - dy) m.face = dx - dy > 0 ? 1 : -1; return null;
}
