/** The people that are seen. They are a sample of those there are, and each one goes where somebody in the books really goes. Nothing here is saved. */
import { SERVICE } from './data.ts';
import { X, Y, get, isZone, net, open, type City, type Lot } from './city.ts';
import { tier } from './economy.ts';
import { trail, walk } from './flood.ts';

export interface Folk { id: number; path: number[]; k: number; speed: number; suit: string; cart: boolean; load: string | null; home: number; to: number; does: string; x: number; y: number; px: number; py: number; face: 1 | -1; side: number }
export interface Crowd { list: Folk[]; id: number; me: Folk; goal: number; seen: Set<number> }
const pick = <T>(l: T[]): T | undefined => l[Math.floor(Math.random() * l.length)];
const LOAD = { food: '#8CC152', goods: '#E4602A', scrap: '#9A5A38' };
const put = (q: Partial<Folk> & { path: number[] }, id: number): Folk => { const i = q.path[0]; return { id, k: 0, suit: 'work', cart: false, load: null, home: 0, to: 0, does: '', x: X(i), y: Y(i), px: X(i), py: Y(i), face: 1, ...q, side: 0.1 + (id % 5) * 0.06, speed: (q.speed ?? 0.055) * (0.85 + (id % 7) * 0.05) }; };
export function crowd(c: City): Crowd { const h = c.lots.find((l) => l.kind === 'hall')!; return { list: [], id: 1, me: put({ path: [h.door >= 0 ? h.door : net(c).exit], suit: 'mayor', speed: 0.09, does: 'Eres tú' }, 0), goal: -1, seen: new Set(c.lots.map((l) => l.id)) }; }
function way(c: City, a: number, b: number): number[] | null { if (a < 0 || b < 0) return null; if (a === b) return null; let ok = false; walk(c, a, 700, null, (i) => { if (i === b) ok = true; }); return ok ? trail(b) : null; }
const suitOf = (h: Lot) => (h.happy < 32 ? 'angry' : ['', 'haul', 'work', 'science'][tier(h)]);

/** Somebody new steps out of a door. */
function send(c: City, w: Crowd) {
  const r = Math.random(), homes = c.lots.filter((l) => l.kind === 'home' && l.n); if (!homes.length) return; const h = pick(homes)!;
  if (r < 0.58 && h.jobs.length) { const j = pick(h.jobs)!, l = get(c, j.to); if (!l) return; const p = way(c, h.door, l.door); if (!p) return; const back = Math.random() < 0.45; w.list.push(put({ path: back ? p.reverse() : p, suit: l.kind === 'farm' ? 'farmer' : l.kind === 'guard' || l.kind === 'fire' ? 'guard' : suitOf(h), home: h.id, to: l.id, does: back ? 'Vuelve a casa del trabajo' : 'Va a trabajar' }, w.id++)); return; }
  if (r < 0.8) { const s = pick(c.lots.filter((l) => l.kind === 'shop' && open(l) && l.staff)), p = s && way(c, h.door, s.door); if (p) { const back = Math.random() < 0.5; w.list.push(put({ path: back ? p.reverse() : p, suit: suitOf(h), load: back ? (Math.random() < 0.6 ? LOAD.food : LOAD.goods) : null, home: h.id, to: s!.id, does: back ? 'Vuelve de comprar' : 'Va a comprar' }, w.id++)); } return; }
  if (r < 0.94) {
    // Whoever makes something takes it to a shop or out of the valley.
    const f = pick(c.lots.filter((l) => (l.kind === 'farm' || l.kind === 'work') && open(l) && l.staff)); if (!f) return; const s = Math.random() < 0.55 ? pick(c.lots.filter((l) => l.kind === 'shop' && open(l))) : undefined, p = way(c, f.door, s ? s.door : net(c).exit); if (p) w.list.push(put({ path: p, cart: true, speed: 0.1, load: f.kind === 'farm' ? LOAD.food : LOAD.goods, suit: 'haul', home: 0, to: s?.id ?? 0, does: s ? 'Lleva cosas a una tienda' : 'Va a vender fuera' }, w.id++)); return;
  }
  const g = pick(c.lots.filter((l) => !isZone(l.kind) && SERVICE[l.kind].care === 'fun' && l.lv)), p = g && way(c, h.door, g.door); if (p) w.list.push(put({ path: p, suit: suitOf(h), home: h.id, to: g!.id, does: 'Sale a pasear' }, w.id++));
}
export const most = (c: City) => { const n = c.lots.reduce((n, l) => n + l.n, 0); return Math.min(150, Math.round(n * 0.4), 6 + Math.round(Math.sqrt(n) * 4.2)); };
/** One tenth of a second. */
export function stir(c: City, w: Crowd) {
  // Those who come to live here walk in from outside, with what they have on a cart.
  for (const l of c.lots) if (!w.seen.has(l.id)) { w.seen.add(l.id); const p = l.door >= 0 && w.list.length < 170 ? way(c, net(c).exit, l.door) : null; if (p) w.list.push(put({ path: p, cart: l.kind !== 'home' || Math.random() < 0.6, suit: 'haul', load: l.kind === 'home' ? '#C99A5B' : '#A7A9A6', speed: 0.12, to: l.id, does: l.kind === 'home' ? 'Viene a quedarse' : 'Trae material para la obra' }, w.id++)); if (w.goal < 0 && !isZone(l.kind)) w.goal = l.door; }
  const room = most(c); if (w.list.length < room && Math.random() < 0.02 + room / 320) send(c, w);
  const burn = c.lots.find((l) => l.fire > 1 && l.fire < 5), st = burn && c.lots.find((l) => l.kind === 'fire' && l.lv); if (burn && st && !w.list.some((f) => f.to === burn.id && f.does.startsWith('Va a apagar'))) { const p = way(c, st.door, burn.door); if (p) for (let k = 0; k < 3; k++) w.list.push(put({ path: p, k: 0, speed: 0.17 - k * 0.012, suit: 'guard', to: burn.id, load: '#4FB4BE', does: 'Va a apagar un fuego' }, w.id++)); }
  for (const f of w.list) move(c, f); w.list = w.list.filter((f) => f.k < f.path.length - 1 && c.road[f.path[Math.floor(f.k)]]);
  const me = w.me; if (w.goal >= 0 && me.k >= me.path.length - 1) { const p = way(c, me.path[me.path.length - 1], w.goal); w.goal = -1; if (p) { me.path = p; me.k = 0; } } move(c, me);
}
function move(c: City, f: Folk) {
  f.px = f.x; f.py = f.y; f.k = Math.min(f.path.length - 1, f.k + f.speed * (c.road[f.path[Math.floor(f.k)]] === 3 ? 1.25 : 1)); const a = f.path[Math.floor(f.k)], b = f.path[Math.min(f.path.length - 1, Math.floor(f.k) + 1)], t = f.k % 1, dx = X(b) - X(a), dy = Y(b) - Y(a);
  // Everybody keeps to the right.
  f.x = X(a) + dx * t - dy * f.side; f.y = Y(a) + dy * t + dx * f.side; if (dx - dy) f.face = dx - dy > 0 ? 1 : -1;
}
/** What somebody would say about how things are going, from what weighs most at home. */
export const TALK: Record<string, [string, string]> = {
  Trabajo: ['Hay trabajo, menos mal', 'Llevo un mes sin trabajo'], Comida: ['Hoy hay sopa', 'En casa no hay para comer'], 'Cosas para casa': ['Me he comprado una silla', 'No hay dónde comprar nada'], Luz: ['Luz toda la noche', 'Otra noche a oscuras'], Agua: ['Agua del grifo, qué lujo', 'Del grifo no sale nada'], 'Sueldo sin cobrar': ['', 'Este mes no me han pagado'],
  Salud: ['La doctora me sabe el nombre', 'El médico queda lejísimos'], Escuela: ['La niña ya lee', 'Los críos necesitan escuela'], Basura: ['', 'La basura llega a la ventana'], 'Parques y ocio': ['Quedamos en la plaza', 'Aquí no hay ni un banco'], Seguridad: ['Se puede salir de noche', 'Han entrado en casa del vecino'], Humo: ['', 'Tiendo blanco y recojo gris'], 'Camino al trabajo': ['', 'Tardo más en llegar que en trabajar'], Impuestos: ['Pagamos poco, se agradece', 'Trabajo para el ayuntamiento'], 'Jornada corta': ['Salgo con sol', ''], 'Toque de queda': ['', 'Ni a la puerta podemos salir'], Fiesta: ['Aún me duelen los pies de bailar', ''], 'Les fallamos': ['', 'Nos cerraron la puerta'],
};
/** Not always the loudest reason: neighbours of one street would all say the same. The unhappy complain first. */
export const thought = (h: Lot): string => { const l = h.why.flatMap(([k, n]) => { const t = TALK[k]?.[n > 0 ? 0 : 1]; return t ? [{ t, bad: n < 0 }] : []; }).slice(0, 5), sad = l.filter((q) => q.bad), of = h.happy < 55 && sad.length ? sad : l; return of.length ? of[h.id % of.length].t : 'Aquí estamos'; };
