import assert from 'node:assert/strict';
import { test } from 'node:test';
import { bot, whole } from '../src/sim/sagabot.ts';
import { after, again, begin, chart, decide, ending, income, keep, left, load, muster, night, open, price, spots, step, today, type Tale } from '../src/sim/saga.ts';
import { BEASTS, DAYS, LANES, LAST, NIGHTS, PEOPLE, SIDES, SPOTS, type Spot } from '../src/sim/sagadata.ts';
import { at } from '../src/sim/state.ts';

const day = (n: number, x: Partial<Tale> = {}): Tale => ({ ...begin(1), night: n, coin: 50, ...x }), still = { x: 0, y: 0 };

test('se llega andando a todo lo que se puede construir y a cada jefe', () => {
  const g = open(day(3, { asked: true })), f = chart(g.s, [62, 58]);
  for (const k of Object.keys(SPOTS) as Spot[]) assert.ok(f[at(...SPOTS[k].at)] < 200, k);
  for (const k of SIDES) { const [x, y] = PEOPLE[k].hut; let b = 1e9; for (let i = -2; i < 3; i++) for (let j = -2; j < 3; j++) b = Math.min(b, f[at(x + i, y + j)]); assert.ok(b < 200, k); }
});
test('quien anda en línea recta rodea las casas en vez de quedarse pegado', () => {
  const g = open(day(3, { asked: true, coin: 0 }));
  for (const k of ['homes', 'garden', 'south', 'bows', 'forge', 'beach', 'spears'] as Spot[]) { const [x, y] = SPOTS[k].at; g.you.x = 62; g.you.y = 58; let i = 0; for (; i < 600; i++) { const dx = x - g.you.x, dy = y - g.you.y, d = Math.hypot(dx, dy); if (d < 1.4) break; step(g, { x: dx / d, y: dy / d }); } assert.ok(i < 600, `${k}: ${g.you.x}, ${g.you.y}`); }
});
test('las noches y las decisiones están completas', () => {
  assert.equal(NIGHTS.length, 8); for (let n = 1; n <= 7; n++) { const d = DAYS[n]; assert.ok(d.lines.length && d.ask, `día ${n}`); for (const c of [d.ask!.a, d.ask!.b]) { assert.notEqual(c.by, c.not); assert.ok(c.label && c.hint && c.then.text && c.does.length, `día ${n}`); } }
  for (const l of [...NIGHTS.map((q) => q.list), LAST.fight.list, LAST.open.list]) for (const [sec, lane, b, n] of l) assert.ok(sec > 0 && LANES[lane] && BEASTS[b] && n > 0);
});
test('decidir cuesta: uno confía más, otro menos, y quien ya no aguanta se va con los suyos', () => {
  const g = open(day(1)), q = today(g.tale).ask!; assert.equal(decide(g, q.a), null); assert.equal(g.tale.trust[q.a.by], 1); assert.equal(g.tale.trust[q.a.not], -1); assert.ok(g.tale.asked);
  const h = open(day(1, { trust: { wall: 0, green: 0, motor: 0, [q.a.not]: -1 } as Tale['trust'] })), out = decide(h, q.a); assert.equal(out, q.a.not); assert.ok(h.tale.gone.includes(q.a.not)); assert.ok(!h.mates.some((m) => m.kind === q.a.not));
});
test('quedarse en un precio lo paga y se nota: más gente, más monedas', () => {
  const g = open(day(1, { asked: true, coin: 60 })), was = income(g.tale), n = g.mates.length;
  for (const k of ['homes', 'spears'] as Spot[]) { [g.you.x, g.you.y] = SPOTS[k].at; for (let i = 0; i < 150 && !g.tale.lv[k]; i++) step(g, still); assert.equal(g.tale.lv[k], 1, k); }
  assert.ok(income(g.tale) > was); assert.ok(g.mates.length > n); assert.ok(g.tale.coin < 60);
});
test('no da para todo: hay que elegir', () => { const r = whole(open(begin(4)), 2, 0), all = (Object.keys(SPOTS) as Spot[]).reduce((n, k) => n + SPOTS[k].cost.length, 0); assert.ok(Object.values(r.lv).reduce((a, b) => a + b, 0) < all); });
test('jugando se gana, y sin tocarlo se pierde pronto', () => {
  const lost = [0, 1, 2, 3].map((p) => { const r = whole(open(begin(p + 1)), 1, p, 12); assert.ok(r.end, `no acaba con ${p}`); const m = r.list.reduce((n, q) => n + q.secs, 0) / 60; assert.ok(m > 5 && m < 20, `${m} minutos`); return r.lost; }); assert.ok(lost.reduce((a, b) => a + b) > 0, 'nadie pierde nunca');
  const idle = whole(open(begin(1)), 0, 0, 4); assert.equal(idle.end, undefined); assert.ok(idle.list.length <= 4);
});
test('la primera pelea dura menos de medio minuto y se gana', () => { const g = open(begin(2)); assert.equal(g.phase, 'night'); let i = 0; while (g.phase === 'night' && i++ < 30 * 30) step(g, bot(g, 1)); assert.equal(g.phase, 'day'); assert.equal(g.tale.night, 1); });
test('perder devuelve al mismo día, con algo más y sin perder lo construido', () => {
  const g = open(day(4, { asked: true, coin: 3 })); g.tale.lv.homes = 2; night(g); g.dam = 0.1; let i = 0; while (g.phase === 'night' && i++ < 6000) step(g, still); assert.equal(g.phase, 'lost'); again(g);
  assert.equal(g.phase as string, 'day'); assert.equal(g.tale.night, 4); assert.equal(g.tale.lv.homes, 2); assert.ok(g.tale.coin >= 9); assert.ok(g.tale.asked); assert.equal(left(g), 0);
});
test('se guarda y vuelve igual, y lo que no es una partida no rompe nada', () => { const g = open(day(3, { asked: true })); g.tale.lv.north = 1; const t = load(keep(g.tale)); assert.deepEqual(t, g.tale); assert.equal(load('{'), null); assert.equal(load('{"a":1}'), null); });
test('la misma partida da lo mismo', () => { const a = whole(open(begin(5)), 2, 1), b = whole(open(begin(5)), 2, 1); assert.deepEqual(a, b); });
test('hay más de un final, y cada bando tiene el suyo', () => { const seen = new Set([ending(day(7, { dam: 1 })).id, ending(day(7, { dam: 1, flags: ['open'] })).id, ending(day(7, { dam: 0.1 })).id, ending(day(7, { dam: 1, gone: ['wall', 'green'] })).id]); assert.ok(seen.size >= 4, [...seen].join()); assert.equal(after(day(7)).length, 3); });
test('no se ofrece lo que aún no toca', () => { const l = spots(day(1)); assert.ok(l.length > 2 && l.length < 8); for (const k of l) assert.ok(price(day(1), k) > 0); assert.ok(spots(day(3)).length > l.length); const g = open(day(2)); muster(g); assert.ok(g.mates.length >= 3); });
