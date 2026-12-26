/**
 * What everybody earns and spends. Each building settles its accounts once a month, on a day of its own, with real money:
 * a home is paid by those who employ it, buys in the shops it can reach and pays its taxes; a shop pays whoever made what it sells.
 */
import { DRAWS, EATS, GROWS, INTEREST, KW, MAKES, POSTS, PRICE, SERVES, SERVICE, SMOKE, TAKES, TERM, USES, WAGE, WORKERS, type Good, type Zone } from './data.ts';
import { RUINS, X, Y, add, at, buy, earn, get, inside, isZone, net, open, quit, raze, say, season, size, spend, tiles, type City, type Lot } from './city.ts';
import { tread, walk } from './flood.ts';

export const posts = (c: City, l: Lot) => (l.kind === 'home' || !open(l) ? 0 : isZone(l.kind) ? Math.max(1, Math.round(POSTS[l.kind][l.lv] * size(l) * (size(l) > 1 ? 1.1 : 1))) : Math.round(SERVICE[l.kind].jobs * (l.kind === 'hall' ? 1 : c.budget[SERVICE[l.kind].dept])));
/** What a post asks for, and what a home can offer. */
export const asks = (l: Lot) => (isZone(l.kind) ? (l.kind === 'farm' ? Math.min(2, l.lv) : l.lv) : SERVICE[l.kind].tier);
export const tier = (h: Lot) => (h.skill < 0.34 ? 1 : h.skill < 0.67 ? 2 : 3);
export const hands = (c: City, h: Lot) => Math.round(h.n * WORKERS * (c.laws.includes('school') ? 0.92 : 1));
export const working = (h: Lot) => h.jobs.reduce((n, j) => n + j.n, 0);
export const juice = (c: City) => Math.min(1, c.power.made / Math.max(1, c.power.used)), wet = (c: City) => Math.min(1, c.water.made / Math.max(1, c.water.used));
const effort = (c: City) => (c.laws.includes('short') ? 0.9 : 1);
/** The more that is sold outside, the less they pay for it. A port and each agreement open more doors. */
export const market = (c: City) => 140 + c.rank * 90 + c.lots.filter((l) => l.kind === 'dock' && open(l)).length * 900;
export const price = (c: City, g: Good) => PRICE[g].out * Math.max(0.35, market(c) / (market(c) + c.sold.was[g] * 0.45));
/** What it costs to bring something from outside. */
export const dear = (c: City) => (c.lots.some((l) => l.kind === 'dock' && open(l)) ? 0.85 : 1);

/** Tax goes to the city the moment money moves. */
const levy = (c: City, z: Zone, l: Lot, n: number) => { const t = Math.min(l.cash, (n * c.tax[z]) / 100); l.cash -= t; add(l.now, 'tax', -t); earn(c, z, t); };
const outside = (c: City, l: Lot, k: string, n: number) => { l.cash += n; c.outside -= n; add(l.now, k, n); };

/** A month in the life of a home. */
export function home(c: City, h: Lot) {
  h.was = h.now; h.now = {}; quit(c, h); if (!h.n) { h.happy = 50; h.why = []; return; }
  const mine = tier(h), need = hands(c, h), jobs: [Lot, number][] = [], shops: [Lot, number][] = []; let good = 0, room = 0;
  walk(c, h.door, 480, (l, d) => {
    if (!open(l) || l.kind === 'home') return; const v = posts(c, l) - l.staff, t = asks(l);
    if (v > 0 && t <= mine && jobs.length < 40) { jobs.push([l, d]); if (t === mine) good += v; }
    if (l.kind === 'shop') { const r = l.staff * SERVES - l.served; if (r > 0) { shops.push([l, d]); room += r; } }
    return good >= need && room >= h.n * 1.5;
  });
  // The best paid that they can do, and of those the nearest.
  jobs.sort((a, b) => asks(b[0]) - asks(a[0]) || a[1] - b[1]); let left = need;
  for (const [l, d] of jobs) { if (!left) break; const n = Math.min(left, posts(c, l) - l.staff); if (n <= 0) continue; l.staff += n; left -= n; h.jobs.push({ to: l.id, n, far: d }); tread(c, l.door, n * 0.5); }
  // Payday.
  let owed = 0;
  for (const j of h.jobs) {
    const l = get(c, j.to)!, w = WAGE[asks(l)] * j.n, own = !isZone(l.kind); let got = w;
    if (own) { spend(c, SERVICE[l.kind as 'hall'].dept, w); add(l.now, 'wages', -w); } else { got = Math.min(w, Math.max(0, l.cash)); l.cash -= got; add(l.now, 'wages', -got); if (got < w - 0.01) { owed += w - got; add(l.now, 'owed', w - got); } }
    h.cash += got; add(h.now, 'wages', got);
    const b = Math.min(l.cash, l.bonus * j.n); if (b > 0) { l.cash -= b; h.cash += b; add(l.now, 'bonus', -b); add(h.now, 'bonus', b); }
  }
  levy(c, 'home', h, (h.now.wages ?? 0) + (h.now.bonus ?? 0));
  // Food first; then whatever makes life easier. Those with savings buy a bit more.
  const eat = h.n * EATS, use = h.n * USES[h.lv] * (h.cash > h.n * 45 ? 1.5 : 1); let food = eat, goods = use, went = 0;
  for (const [l, d] of shops) {
    if (food < 0.01 && goods < 0.01) break; const seats = Math.max(0, l.staff * SERVES - l.served); if (seats <= 0) continue;
    const share = Math.min(1, seats / h.n), a = Math.min(food, l.food, eat * share, h.cash / PRICE.food.shop); let pay = a * PRICE.food.shop;
    const b = Math.min(goods, l.goods, use * share, Math.max(0, h.cash - pay - 4 * h.n * (h.lv - 1)) / PRICE.goods.shop); pay += b * PRICE.goods.shop; if (a + b <= 0) continue;
    food -= a; goods -= b; l.food -= a; l.goods -= b; l.served += h.n * share; h.cash -= pay; l.cash += pay; went += (a + b) * d;
    add(h.now, 'food', -a * PRICE.food.shop); add(h.now, 'goods', -b * PRICE.goods.shop); add(l.now, 'sales', pay); levy(c, 'shop', l, pay); tread(c, l.door, h.n * share * 0.35);
  }
  // Without a shop there are the caravans, which charge what they like.
  if (food > 0.01 && c.road[net(c).exit]) { const a = Math.min(food, h.cash / PRICE.food.van); if (a > 0) { outside(c, h, 'van', -a * PRICE.food.van); food -= a; } }
  if (food > 0.01 && c.laws.includes('ration')) { const a = food * PRICE.food.van; buy(c, 'ration', a); food = 0; }
  h.fed = 1 - food / eat; h.had = use ? 1 - goods / use : 1; h.off = owed / Math.max(1, (h.now.wages ?? 0) + owed);
}

/** A month of a shop: it looks at what it sold and buys for the next one. */
export function shop(c: City, l: Lot) {
  close(c, l); const cap = l.staff * SERVES; l.load = cap ? l.served / cap : 0;
  const folk = Math.max(l.served * 1.25, Math.min(cap, 24)); l.served = 0; const want: Record<Good, number> = { food: Math.max(0, folk * 1.1 - l.food), goods: Math.max(0, folk * USES[Math.max(1, l.lv)] * 1.1 - l.goods) };
  const take = (g: Good, n: number, p: number, from: Lot | null) => {
    n = Math.min(n, want[g], Math.max(0, l.cash - l.staff * WAGE[asks(l)] * 0.5) / p); if (n <= 0.01) return; const m = n * p; l[g] += n; want[g] -= n;
    if (from) { from[g] -= n; l.cash -= m; from.cash += m; add(l.now, 'stock', -m); add(from.now, 'sales', m); levy(c, from.kind as Zone, from, m); } else outside(c, l, 'bring', -m);
  };
  walk(c, l.door, 520, (f, d) => { if (!open(f)) return; if (f.kind === 'farm' && f.food > 0.5) { take('food', f.food, PRICE.food.made, f); tread(c, f.door, 1.5); } else if (f.kind === 'work' && f.goods > 0.5) { take('goods', f.goods, PRICE.goods.made, f); tread(c, f.door, 1.5); } return want.food < 0.5 && want.goods < 0.5; });
  for (const g of ['food', 'goods'] as Good[]) take(g, want[g], PRICE[g].bring * dear(c), null);
  settle(c, l);
}
/** What nobody bought here is sold outside: first what was promised, then at whatever they give. */
function ship(c: City, l: Lot, g: Good) {
  let n = l[g]; if (n < 0.5 || !c.road[net(c).exit]) return; l[g] = 0;
  for (const d of c.deals) if (d.good === g && d.sent < d.n && n > 0) { const k = Math.min(n, d.n - d.sent); d.sent += k; n -= k; outside(c, l, 'sold', k * d.price); levy(c, l.kind as Zone, l, k * d.price); }
  if (n > 0) { const m = n * price(c, g); c.sold.now[g] += n; outside(c, l, 'sold', m); levy(c, l.kind as Zone, l, m); }
}
export const smokes = (c: City, l: Lot) => (l.kind === 'work' && open(l) ? SMOKE[l.lv] * size(l) * (l.staff / Math.max(1, posts(c, l))) * (c.laws.includes('clean') ? 0.55 : 1) : !isZone(l.kind) && l.lv ? SERVICE[l.kind].smoke ?? 0 : 0);
/** Ruins within reach of a workshop: what is still under them. */
export function near(c: City, l: Lot, r = 8): { n: number; list: number[] } { const list: number[] = []; let n = 0; for (let y = l.y - r; y < l.y + l.h + r; y++) for (let x = l.x - r; x < l.x + l.w + r; x++) if (inside(x, y)) { const i = at(x, y); if (c.ore[i]) { n += c.ore[i]; list.push(i); } } return { n, list }; }

export function work(c: City, l: Lot) {
  ship(c, l, 'goods'); close(c, l); const out = l.staff * MAKES[l.lv] * (0.35 + 0.65 * juice(c)) * effort(c) * (c.laws.includes('clean') ? 0.88 : 1), need = out * TAKES;
  // First what is under the ruins, then what the recycler has, and if not it has to be brought.
  if (l.scrap < need) { const q = near(c, l); q.list.sort((a, b) => Math.hypot(X(a) - l.x, Y(a) - l.y) - Math.hypot(X(b) - l.x, Y(b) - l.y)); let k = 0; while (l.scrap < need && k < q.list.length) { const i = q.list[k], n = Math.min(c.ore[i], Math.ceil(need - l.scrap)); c.ore[i] -= n; l.scrap += n; add(l.now, 'dug', n); if (!c.ore[i]) { c.ground[i] = 0; net(c).dirty.add(i); k++; } else break; } }
  if (l.scrap < need && c.scrap > 0) { const n = Math.min(c.scrap, need - l.scrap, l.cash / PRICE.scrap.made); if (n > 0) { c.scrap -= n; l.scrap += n; l.cash -= n * PRICE.scrap.made; add(l.now, 'stock', -n * PRICE.scrap.made); earn(c, 'scrap', n * PRICE.scrap.made); } }
  if (l.scrap < need) { const p = PRICE.scrap.bring * dear(c), n = Math.min(need - l.scrap, Math.max(0, l.cash - l.staff * WAGE[asks(l)] * 0.6) / p); if (n > 0) { l.scrap += n; outside(c, l, 'bring', -n * p); } }
  const done = Math.min(out, l.scrap / TAKES); l.scrap -= done * TAKES; l.goods += done; l.load = out ? done / out : 0; add(l.now, 'made', done); settle(c, l);
}
export const soil = (c: City, l: Lot) => { let n = 0; for (const i of tiles(l)) n += c.rich[i]; return 0.45 + (n / size(l) / 100) * 0.85; };
const SOW = [1.1, 1.2, 1, 0.65];
export function farm(c: City, l: Lot) {
  ship(c, l, 'food'); close(c, l); const roof = l.lv > 1, out = l.staff * GROWS[l.lv] * soil(c, l) * (roof ? 1 : SOW[season(c)]) * (0.4 + 0.6 * wet(c)) * (roof ? 0.4 + 0.6 * juice(c) : 1) * (c.dry ? (roof ? 0.85 : 0.55) : 1) * effort(c);
  l.food += out; l.load = l.staff / Math.max(1, posts(c, l)); add(l.now, 'made', out); settle(c, l);
}
/** The books of the month are closed and kept to be looked at. */
function close(c: City, l: Lot) { l.was = l.now; l.now = {}; }
/** What is left over is shared among those who work there. Who cannot pay three months in a row shuts, and after a while somebody clears the plot. */
function settle(c: City, l: Lot) {
  if (l.shut) { if (--l.shut <= 0) { raze(c, l); } return; }
  const bill = l.staff * WAGE[asks(l)], keep = bill * 2.2 + 120; l.bonus = l.staff && l.cash > keep ? ((l.cash - keep) * 0.35) / l.staff : 0;
  if ((l.was.owed ?? 0) > 0 || l.cash < bill * 0.4) l.bad++; else l.bad = Math.max(0, l.bad - 1);
  if (!posts(c, l) || l.staff) l.off = 0; else if (++l.off > 7) l.bad = 9;
  if (l.bad >= 5) { l.shut = 3; quitters(c, l); say(c, `${l.off > 7 ? 'Sin nadie que trabaje' : 'Sin dinero'}, cierra ${l.kind === 'shop' ? 'una tienda' : l.kind === 'work' ? 'un taller' : 'una huerta'}`, 'bad', l); }
}
function quitters(c: City, l: Lot) { for (const h of c.lots) if (h.jobs.length) h.jobs = h.jobs.filter((j) => j.to !== l.id); l.staff = 0; }

/** What belongs to everybody: its fuel and its mending. Its wages are paid to each home. */
export function service(c: City, l: Lot) { l.was = l.now; l.now = {}; const s = SERVICE[l.kind as 'hall'], n = s.keep * (l.kind === 'hall' ? 1 : c.budget[s.dept]); buy(c, s.dept, n); add(l.now, 'keep', -n); }
/** How well something of the city does its job: its budget, its hands and its light. */
export const works = (c: City, l: Lot) => { if (!l.lv || isZone(l.kind)) return 0; const s = SERVICE[l.kind], p = posts(c, l); return (s.jobs ? 0.25 + 0.75 * Math.min(1, l.staff / Math.max(1, p)) : 1) * (l.kind === 'hall' ? 1 : 0.4 + 0.6 * c.budget[s.dept]) * (s.kw ? 1 : 0.4 + 0.6 * juice(c)); };
export function draws(c: City, l: Lot): number { if (!l.lv || l.shut) return 0; if (l.kind === 'home') return l.n * KW * (season(c) === 3 ? 1.25 : 1); return isZone(l.kind) ? l.staff * DRAWS[l.lv] : SERVICE[l.kind].kw ? 0 : 3 + SERVICE[l.kind].jobs * 0.8; }

/** The city's own month: streets, loans and the balance. */
export function books(c: City, keepRoad: number) {
  let n = 0; for (let i = 0; i < c.road.length; i++) if (c.road[i]) n += c.road[i] === 3 ? 2.5 : c.road[i] === 4 ? 4 : 1; buy(c, 'roads', n * keepRoad * c.budget.roads);
  for (const l of c.loans) { const i = l.owed * INTEREST, p = Math.min(l.owed, l.sum / TERM); buy(c, 'loan', i); spend(c, 'loan', p); l.owed -= p; l.left--; } c.loans = c.loans.filter((l) => l.owed > 0.5);
}
export { RUINS };
