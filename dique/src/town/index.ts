/** One day after another. `step` is all that is needed to let the city live. */
import { DAY, KEEP_ROAD, LOANS, MONTH, RANKS, SERVICE, START, type Zone } from './data.ts';
import { add, apply, dayOf, draftZone, earn, found, get, isZone, make, monthOf, net, people, say, type City, type Lot, type Month } from './city.ts';
import { books, farm, home, service, shop, work } from './economy.ts';
import { govern } from './council.ts';
import { blaze, borrow, month } from './events.ts';
import { come, dwell, rise, settle, toil, wants } from './growth.ts';
import { pipes, sprout, survey, tally } from './life.ts';

export * from './city.ts'; export { beds, care, lacks, smog, tally, worth } from './life.ts'; export { come } from './growth.ts';
const TURN: Record<Zone, (c: City, l: Lot) => void> = { home: (c, h) => { home(c, h); dwell(c, h); }, shop: (c, l) => { shop(c, l); if (get(c, l.id)) rise(c, l); }, work: (c, l) => { work(c, l); if (get(c, l.id)) rise(c, l); }, farm: (c, l) => { farm(c, l); if (get(c, l.id)) rise(c, l); } };

/** The city on its first morning: a street, a town hall and five families who have already put up something to sleep in. */
export function begin(seed: number): City {
  const c = found(seed); apply(c, draftZone(c, 'home', 40, 57, 49, 62)); c.cash = START; c.outside = 0; c.now.out = {};
  for (const [x, y] of [[45, 61], [47, 61], [42, 61], [44, 60], [47, 59]]) { const h = make(c, 'home', x, y, 1, 1, 0); h.lv = 1; come(c, h, 4); } pipes(c); survey(c); wants(c); return c;
}
export function step(c: City) { if (c.over) return; c.tick++; if (c.tick % DAY === 0) day(c); }
export function day(c: City) {
  const d = dayOf(c); pipes(c); if (d % 10 === 1) survey(c); if (d % 5 === 0) wants(c);
  settle(c); toil(c, (l) => { if (!isZone(l.kind)) say(c, `Abre: ${SERVICE[l.kind].name.toLowerCase()}`, 'good', l); });
  // Everybody settles once a month, a few each day.
  for (const l of c.lots.slice()) if (l.id % MONTH === d % MONTH && l.lv && !l.fire) { if (isZone(l.kind)) TURN[l.kind](c, l); else service(c, l); }
  for (let i = 0; i < c.traffic.length; i++) if (c.traffic[i]) c.traffic[i] *= 0.968;
  sprout(c); blaze(c); if (d % MONTH === 0) close(c); if (c.auto && d % 6 === 3) govern(c);
}
/** The first of each month: rubbish, rents, what was sold outside, the balance and what the city has become. */
function close(c: City) {
  const folk = people(c), t = tally(c); let can = 0; for (const l of c.lots) if (l.kind === 'recycler' && l.lv) can += 400 * Math.min(1, 0.25 + 0.75 * (l.staff / 6)) * (0.4 + 0.6 * c.budget.light);
  const made = c.rank ? folk * (c.laws.includes('sort') ? 0.6 : 1) : 0, taken = Math.min(can, made + c.waste * 0.5); c.waste = Math.max(0, c.waste * 0.93 + made - taken); c.scrap += taken * 0.35; if (c.laws.includes('sort')) { c.outside += folk * 0.2; c.cash -= folk * 0.2; add(c.now.out, 'laws', folk * 0.2); }
  books(c, KEEP_ROAD); c.sold.was = c.sold.now; c.sold.now = { food: 0, goods: 0 }; month(c);
  Object.assign(c.now, { cash: c.cash, people: folk, happy: t.happy }); c.past.push(c.now); if (c.past.length > 60) c.past.shift(); c.now = { in: {}, out: {}, cash: c.cash, people: folk, happy: t.happy } as Month;
  while (c.rank < RANKS.length - 1 && folk >= RANKS[c.rank + 1].people) { c.rank++; const r = RANKS[c.rank]; c.outside -= r.gift; earn(c, 'gift', r.gift); say(c, `Ya sois ${r.name.toLowerCase()}. Llegan ${r.gift.toLocaleString('es')} de los que os miran desde lejos`, 'good'); }
  c.red = c.cash < 0 ? c.red + 1 : 0; if (c.red === 1) say(c, 'La caja está en números rojos', 'bad'); if (c.red > 7 || c.cash < -15000) { c.over = true; say(c, 'La ciudad no puede pagar a nadie', 'bad'); }
}
export const sums = (m: Month | undefined) => { const f = (b: Record<string, number>) => Object.values(b).reduce((n, v) => n + v, 0); return m ? { in: f(m.in), out: f(m.out), net: f(m.in) - f(m.out) } : { in: 0, out: 0, net: 0 }; };
export const canBorrow = (c: City, k: number) => (c.rank < LOANS[k].rank ? `Desde ${RANKS[LOANS[k].rank].name.toLowerCase()}` : c.loans.length > 1 ? 'Ya debes dos' : '');
export { borrow, monthOf, net };
