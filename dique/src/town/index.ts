/** Everything on one clock. `step` is all that is needed to let the city live: people move at every tick and the rest has its hour. */
import { DAY, HOUR, RANKS, SERVICE, START, ZONES, one } from './data.ts';
import { add, apply, dayOf, draftZone, earn, found, get, gone, isZone, living, make, net, newDay, people, say, tiles, type City, type Day } from './city.ts';
import { govern } from './council.ts';
import { caravan, owe, tills } from './economy.ts';
import { born, done, family, hire, meet, opened, step as walk } from './folk.ts';
import { comeAndGo, cradle, farewell, improve, settle, venture } from './growth.ts';
import { air, flows, greens, sprout, supper, wake, weather } from './life.ts';
import { remember } from './memory.ts';
import { assembly, built, forget, matter } from './politics.ts';
import { breakdown, giveUp } from './lab.ts';

export * from './city.ts';

opened.push((c, l, first) => {
  if (!first) { if (l.kind !== 'home') say(c, `Ahora es ${l.lv > 1 && isZone(l.kind) ? { farm: ['', '', 'un invernadero', 'una granja vertical'], work: ['', '', 'un taller', 'un laboratorio'], shop: ['', '', 'una tienda', 'una galería'], home: ['', '', '', ''] }[l.kind][l.lv] : 'mejor'}`, 'good', l); return; }
  if (!isZone(l.kind)) { say(c, `Se estrena ${one(l.kind)}`, 'good', l); built(c, l); return; } if (l.kind === 'shop' || l.kind === 'work') { const n = Math.max(0, Math.min(l.kind === 'shop' ? 60 : 20, c.cash)); add(c.now.out, 'start', n); c.cash -= n; l.cash += n; }
});
gone.push((c, l) => { const k = isZone(l.kind) ? ZONES.indexOf(l.kind) : -(Object.keys(SERVICE).indexOf(l.kind) + 1); for (const p of c.folk) { if (p.home === l.id && l.lv) remember(c, p, 'lost'); else { const h = get(c, p.home); if (l.lv && h && Math.hypot(h.x - l.x, h.y - l.y) < 9) remember(c, p, 'razed', k); } } });

/** The first morning: a street, the common house, a painted quarter and six families, with somebody of every side, two of them with a roof already. */
export function begin(seed: number): City {
  const c = found(seed); apply(c, draftZone(c, 'home', 40, 57, 49, 62)); c.cash = START.cash; c.outside = 0; c.now = newDay(c);
  const hut = (x: number, y: number) => { const h = make(c, 'home', x, y, 2, 2, null, 0); h.lv = 1; h.next = 2; h.food = 14; return h; }; hut(45, 60); hut(47, 60); c.pile = { ...START.pile };
  for (const [i, n] of [4, 4, 4, 4, 3, 3].entries()) { const l = family(c, n, 22, (i % 4) as 0); for (const p of l) { p.x = 52 + (p.id % 5); p.y = 63 + (p.id % 2); p.mem = []; } } settle(c); for (const p of c.folk) { p.mem = p.mem.filter((m) => m[0] !== 'home'); }
  hire(c, false); air(c); flows(c); greens(c); for (const f of [0, 1, 2, 3]) c.trust[f] = 50; assembly(c); c.now = newDay(c); c.now.people = people(c); say(c, 'Veintidós personas y un valle muerto. Hoy empieza todo', 'info'); return c;
}
const at = (c: City, h: number) => c.tick % DAY === Math.round(h * HOUR);
export function step(c: City) {
  if (c.over) return; c.tick++; for (const p of c.folk.slice()) walk(c, p); caravan(c); if (c.tick % 10 === 0) sprout(c); if (c.tick % 50 === 25) meet(c);
  const t = c.tick % DAY; if (t % HOUR) return; const h = t / HOUR; flows(c);
  if (h === 0) close(c); if (h === 6) { weather(c); wake(c); farewell(c); assembly(c); hire(c); cradle(c, born); giveUp(c); breakdown(c); if (c.auto) govern(c); }
  if (h === 8 || h === 13 || h === 17) { settle(c); venture(c); improve(c); air(c); hire(c, false); } if (h > 8 && h < 18) comeAndGo(c); if (h === 10 || h === 15) matter(c); if (h === 12) { greens(c); forget(c); if (c.auto && !c.rank) govern(c); } if (h === 19) tills(c); if (at(c, 20)) supper(c);
}
/** Midnight: the balance of the day and what the city has become. */
function close(c: City) {
  owe(c); const n = people(c); const d: Day = Object.assign(c.now, { cash: c.cash, people: n, mood: mood(c), pile: { ...c.pile } }); c.past.push(d); if (c.past.length > 56) c.past.shift(); c.now = newDay(c); c.now.people = n; c.now.mood = d.mood;
  while (c.rank < RANKS.length - 1 && n >= RANKS[c.rank + 1].people) { c.rank++; const r = RANKS[c.rank]; c.outside -= r.gift; earn(c, 'gift', r.gift); say(c, `Ya sois ${r.name.toLowerCase()}. Otras ciudades mandan ${r.gift} para que sigáis`, 'good'); }
  if (!n) { c.over = true; say(c, 'No queda nadie en el valle', 'bad'); }
}
export const mood = (c: City) => c.folk.reduce((n, p) => n + p.mood, 0) / Math.max(1, c.folk.length);
export const sums = (m: Day | undefined) => { const f = (b: Record<string, number>) => Object.values(b).reduce((n, v) => n + v, 0); return m ? { in: f(m.in), out: f(m.out), net: f(m.in) - f(m.out) } : { in: 0, out: 0, net: 0 }; };
export { net, done, living, tiles, dayOf };
