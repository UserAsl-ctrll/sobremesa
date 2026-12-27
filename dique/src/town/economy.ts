/** Where the money goes: tills at closing time, what is owed, and the caravan that buys what is left over and brings what is missing. */
import { DEBT, GOOD, GOODS, HOUR, LOAN, SERVES, VAN, YEAR, type Good, type Pile } from './data.ts';
import { X, Y, buy, dayOf, earn, isZone, net, open, say, spend, staff, stock, type City, type Lot } from './city.ts';
import { levy, posts, spot } from './folk.ts';
import { has } from './life.ts';
import { way } from './path.ts';

/** What a business keeps to buy tomorrow with. */
export const float = (l: Lot) => (l.kind === 'shop' ? posts(l) * SERVES * GOOD.food.ask : l.kind === 'work' ? posts(l) * 8 : 2);
/** At closing time each till is shared out by hours worked, and the common purse takes its part. */
export function tills(c: City) { for (const l of c.lots) { l.was = l.made; l.made = 0; if (!isZone(l.kind) || l.kind === 'home' || !open(l)) continue; const s = staff(c, l), h = s.reduce((n, p) => n + p.hours, 0), n = l.cash - float(l); if (n > 0 && h) { l.cash -= n; for (const p of s) levy(c, p, (n * p.hours) / h); } l.empty = s.length ? 0 : l.empty + 1; } for (const p of c.folk) p.hours = 0; const fix = c.lots.filter((l) => l.kind === 'repair' && open(l) && staff(c, l).length).length; if (fix) stock(c, 'scrap', Math.min(c.folk.length, fix * 60) * 0.2, 'repair'); }

// ---------------------------------------------------------------- Loans
export const canBorrow = (c: City) => (c.loan ? 'Primero hay que devolver lo que se debe' : '');
export function borrow(c: City) { if (canBorrow(c)) return; c.loan = LOAN; c.cash += LOAN; c.now.in.loan = (c.now.in.loan ?? 0) + LOAN; say(c, `La caravana os presta ${LOAN}. Se devuelven ${DEBT} al día`, 'info'); }
export function owe(c: City) { if (!c.loan || c.cash < DEBT) return; const k = Math.min(c.loan, DEBT / 1.1); spend(c, 'loan', k * 1.1); c.loan -= k; c.outside += k * 0.1; if (c.loan < 0.01) { c.loan = 0; say(c, 'Ya no se debe nada a nadie', 'good'); } }

// ---------------------------------------------------------------- The caravan
export const every = (c: City) => (has(c, 'dock') ? 2 : 4), due = (c: City) => every(c) - (dayOf(c) % every(c));
export const price = (c: City, g: Good, k: 'out' | 'in') => GOOD[g][k] * (1 + Math.sin((dayOf(c) / YEAR) * 9 + GOODS.indexOf(g) * 2) * 0.18);
/** What it would take and leave if it came now, with more carts for a bigger place: over what is to be kept, it goes; under a third of it, it is bought. */
export function deal(c: City): { out: Pile; in: Pile } {
  const out = { food: 0, wood: 0, scrap: 0, parts: 0 }, into = { ...out }; let van = Math.round((VAN + Math.max(0, c.folk.length - 60) * 0.7) * (has(c, 'dock') ? 1.5 : 1)), back = van, purse = c.cash - 60;
  for (const g of [...GOODS].sort((a, b) => GOOD[b].out - GOOD[a].out)) { const n = Math.floor(Math.min(van, c.pile[g] - c.aim[g])); if (n > 0) { out[g] = n; van -= n; purse += n * price(c, g, 'out'); } }
  for (const g of GOODS) { const n = Math.floor(Math.min(back, c.aim[g] / 3 - c.pile[g], purse / price(c, g, 'in'))); if (n > 0) { into[g] = n; back -= n; purse -= n * price(c, g, 'in'); } } return { out, in: into };
}
function swap(c: City) { const d = deal(c), l: string[] = [], m: string[] = []; for (const g of GOODS) { if (d.out[g]) { const n = stock(c, g, -d.out[g], 'van'), v = n * price(c, g, 'out'); c.outside -= v; earn(c, 'sold', v); l.push(`${Math.round(n)} de ${GOOD[g].one}`); c.van!.load = g; } if (d.in[g]) { const n = stock(c, g, d.in[g], 'van'); buy(c, 'bought', n * price(c, g, 'in')); m.push(`${Math.round(n)} de ${GOOD[g].one}`); } } say(c, l.length || m.length ? `Caravana: ${[l.length ? `se lleva ${l.join(' y ')}` : '', m.length ? `deja ${m.join(' y ')}` : ''].filter(Boolean).join(' y ')}` : 'La caravana se va de vacío: no sobraba nada', l.length ? 'good' : 'info', c.van!); }
export function caravan(c: City) {
  if (!c.van) { const h = (c.tick / HOUR) % 24; if (dayOf(c) % every(c) === every(c) - 1 && h >= 10 && h < 10.02 && c.folk.length) { const l = c.lots.find((q) => q.kind === 'hall')!, e = net(c).exit, w = way(c, e, spot(c, l)); if (w) c.van = { k: 0, path: w, x: X(e), y: Y(e), stay: 0, back: false, load: 'parts' }; } return; }
  const v = c.van; if (v.stay > 0) { if (--v.stay === 0) { swap(c); v.back = true; v.path = v.path.slice().reverse(); v.k = 0; } return; }
  v.k += 0.2; if (v.k >= v.path.length - 1) { if (v.back) c.van = null; else { v.stay = 2 * HOUR; const i = v.path[v.path.length - 1]; v.x = X(i); v.y = Y(i); say(c, 'Ha llegado la caravana', 'info', v); } return; } const a = v.path[Math.floor(v.k)], b = v.path[Math.floor(v.k) + 1], t = v.k % 1; v.x = X(a) + (X(b) - X(a)) * t; v.y = Y(a) + (Y(b) - Y(a)) * t;
}
