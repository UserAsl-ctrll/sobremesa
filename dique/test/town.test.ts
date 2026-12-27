import test from 'node:test';
import assert from 'node:assert/strict';
import { DAY, DRINK, FACS, GOODS, HOUR, RANKS, SERVICE, SERVICES, YEAR, type LawId, type ServiceId, type Zone } from '../src/town/data.ts';
import { X, Y, apply, at, begin, cannot, date, draftRoad, draftWipe, draftZone, get, isZone, load, mood, net, people, put, save, sites, step, wealth, who, type City } from '../src/town/index.ts';
import { advice } from '../src/town/advice.ts';
import { area, labour, spot } from '../src/town/council.ts';
import { borrow, canBorrow, deal, owe } from '../src/town/economy.ts';
import { homeless } from '../src/town/growth.ts';
import { hands, hire } from '../src/town/folk.ts';
import { has, sides } from '../src/town/life.ts';
import { heardToday, mayor, stroll, walk } from '../src/town/mayor.ts';
import { KIND, opinion, reflect, remember, tell, weight } from '../src/town/memory.ts';
import { reach, way } from '../src/town/path.ts';
import { MATTERS, NEED, SEATS, answer, count, promise, seats, vote, wish } from '../src/town/politics.ts';

const live = (c: City, days: number, each: (c: City) => void = () => {}) => { for (let d = 0; d < days && !c.over; d++) for (let k = 0; k < DAY; k++) { step(c); if (k % HOUR === 0) each(c); } return c; };
/** Somebody who only does what the city asks for. */
const heed = (c: City) => {
  if (c.ask) answer(c, true); if (Math.floor(c.tick / HOUR) % 3) return; const t = advice(c); if (t.act === 'zone') area(c, t.v as Zone); if (t.v === 'work') { labour(c); hire(c, false); }
  if (t.act === 'group') { const id = SERVICES.filter((s) => SERVICE[s].group === t.v && SERVICE[s].rank <= c.rank && s !== 'mother' && !c.lots.some((l) => l.kind === s && l.left > 0)).sort((a, b) => +has(c, a) - +has(c, b))[0], p = id && spot(c, id); if (p) put(c, id, p[0], p[1]); }
};
const near = (a: number, b: number, m = '') => assert.ok(Math.abs(a - b) < 1e-6, `${m} ${a} ${b}`);

test('un día son 24 horas y seis minutos de reloj, y las estaciones siguen su orden', () => {
  assert.equal(DAY / 10 / 60, 6); const c = begin(1); assert.equal(date(c).hour, 7); c.tick = DAY * 8 + HOUR * 13.5; assert.deepEqual(date(c), { day: 2, season: 1, year: 1, hour: 13, min: 30 }); c.tick = DAY * YEAR; assert.equal(date(c).year, 2);
});
test('el dinero no se crea ni se pierde, y nada del almacén baja de cero', () => {
  const c = begin(4), w = wealth(c); c.auto = true; live(c, 14, (q) => { for (const g of GOODS) assert.ok(q.pile[g] >= -1e-9); if (q.ask) answer(q, q.tick % 7 > 2); }); near(wealth(c), w); if (!canBorrow(c)) borrow(c); near(wealth(c), w); owe(c); near(wealth(c), w);
});
test('sin nadie que mande, el campamento no prospera', () => {
  // En seis valles distintos: siempre se queda por debajo de su mejor momento, nadie está contento y no se levanta un solo negocio.
  for (const seed of [1, 2, 3, 4, 5, 6]) {
    let most = 0; const c = live(begin(seed), 14, (q) => { most = Math.max(most, people(q)); });
    assert.ok(people(c) < most * 0.85, `${seed}: ${people(c)} de ${most}`);
    assert.ok(mood(c) < 50, `${seed}: ánimo ${mood(c)}`);
    assert.ok(!c.lots.some((l) => isZone(l.kind) && l.kind !== 'home'), `${seed}: alguien montó un negocio`);
  }
});
test('haciendo caso a los consejos se llega a aldea y nadie acaba enfadado', () => { const c = live(begin(3), 14, heed); assert.ok(c.rank >= 1 && c.lots.some((l) => l.kind === 'farm' && l.lv) && c.lots.some((l) => l.kind === 'work' && l.lv), `${people(c)}`); assert.ok(mood(c) > 50, `${mood(c)}`); });
test('el consejo, solo, levanta un pueblo', () => { const c = begin(5); c.auto = true; live(c, 22, (q) => { if (q.ask) answer(q, true); }); assert.ok(people(c) > 80, `${people(c)}`); assert.ok(sides(c).every((n) => n > 0), String(sides(c))); });

test('nadie conduce sin carga, dueño y destino', () => {
  const c = begin(6); c.auto = true; let seen = 0; live(c, 8, () => {}); for (let k = 0; k < DAY; k++) { step(c); if (k % 5) continue; for (const p of c.folk) if (p.ride && p.path.length) { seen++; assert.ok(p.load && p.n > 0, `${p.name} ${p.ride} ${p.act} de vacío`); assert.ok(p.path[p.path.length - 1] >= 0 && (p.act === 'haul' || p.act === 'work' || p.act === 'fetch'), p.act); } } assert.ok(seen > 20, `${seen}`);
});
test('la caravana viene cuando dice, se lleva lo que sobra y se va', () => { const c = begin(7); c.pile.parts = 200; assert.equal(deal(c).out.parts, 60); let came = 0; live(c, 5, (q) => { if (q.van) came++; }); assert.ok(came > 0 && came < 12, `${came}`); assert.equal(c.van, null); assert.ok(c.past.some((d) => (d.in.sold ?? 0) > 100)); });

test('por mucha sequía, a las casas nunca les falta el agua de beber', () => {
  // Eligiendo que beban primero los campos: la ciudad lo nota, pero no se queda sin gente.
  const c = begin(2); c.auto = true; live(c, 10, (q) => { if (q.ask) answer(q, true); });
  c.first.water = 'farm'; const antes = people(c);
  let low = 1; live(c, 12, (q) => { q.dry = Math.max(q.dry, 12); q.sky = 'heat'; low = Math.min(low, q.water.home); });
  assert.ok(low >= DRINK * 0.95, `las casas bajaron a ${low}`);
  assert.ok(people(c) > antes * 0.75, `se fue demasiada gente: ${people(c)} de ${antes}`);
  assert.ok(c.folk.every((p) => !p.mem.some((m) => m[0] === 'dry')), 'nadie se queda sin agua en casa');
});

test('marcar zona pinta y trae su calle, y borrar la quita', () => {
  const c = begin(1), cash = c.cash, d = draftZone(c, 'farm', 50, 58, 57, 61); assert.ok(d.zone.length > 8 && !d.note, d.note); assert.ok(apply(c, d)); near(c.cash, cash - d.cost); assert.ok(net(c).free.farm.length >= d.zone.length - 2); assert.ok(apply(c, draftWipe(c, 50, 58, 57, 61))); assert.equal(net(c).free.farm.length, 0);
  const r = draftRoad(c, 49, 57, 49, 50); assert.ok(r.road.length > 3 && apply(c, r)); assert.ok(c.road[at(49, 53)]);
});
test('cada edificio cabe en algún sitio, con calle y con camino desde la Casa común', () => {
  for (const id of SERVICES) { if (id === 'hall') continue; const c = begin(8); c.rank = 4; const p = spot(c, id, undefined, undefined, SERVICE[id].shore ? 50 : 34); assert.ok(p, id); assert.equal(cannot(c, id, p[0], p[1]), '', id); const l = put(c, id, p[0], p[1]); assert.ok(l && l.left > 0, id); assert.ok(l.door >= 0 && way(c, c.lots[0].door, l.door), `${id} sin camino`); }
});
test('lo que se abre más tarde no se puede poner antes', () => { const c = begin(1); for (const id of SERVICES) if (SERVICE[id].rank) assert.match(cannot(c, id, 60, 60), /Se abre al llegar/, id); for (const i of RANKS.keys()) if (i !== 3) assert.ok(SERVICES.some((s) => SERVICE[s].rank === i), `nada nuevo en ${RANKS[i].name}`); });
test('una obra necesita material de verdad y manos, y se levanta', () => {
  const c = begin(3), p = spot(c, 'square')!, l = put(c, 'square', p[0], p[1])!; c.want.build = 0; c.want.gather = 0; hire(c); live(c, 1); assert.equal(l.left, l.total, 'sin manos no avanza'); c.want.build = 6; hire(c); live(c, 3); assert.ok(l.lv === 1, `quedan ${l.left}`); assert.equal(sites(c).filter((q) => q.id === l.id).length, 0);
});
test('nadie sale a por lo que está al otro lado del agua', () => { const c = begin(2), land = reach(c), out = [...c.ore.keys()].filter((i) => c.ore[i] && !land[i]).slice(0, 5), into = [...c.ore.keys()].filter((i) => c.ore[i] && land[i]).slice(0, 40); assert.ok(into.length); for (const i of out) assert.equal(way(c, c.lots[0].door, i), null); assert.ok(into.every((i) => way(c, c.lots[0].door, i))); c.pile.wood = 220; c.pile.scrap = 0; c.want.gather = 9; hire(c); live(c, 3); assert.ok(c.pile.scrap > 40, `${c.pile.scrap}`); });
test('casi nadie duerme al raso y ninguna casa espera sin fin', () => { const c = begin(4); c.auto = true; live(c, 14, (q) => { if (q.ask) answer(q, true); }); const bare = homeless(c); assert.ok(bare < people(c) * 0.2, `${bare} de ${people(c)}`); });
test('las manos se reparten como dices', () => { const c = begin(2); for (const n of [2, 7]) { c.want.gather = n; hire(c); assert.equal(hands(c).gather.now, n); } });

test('una ley sale si juntan once votos, y cada uno se acuerda', () => {
  const c = begin(9); assert.equal(seats(c).reduce((a, b) => a + b, 0), SEATS); for (const k of ['ration', 'open', 'short'] as LawId[]) { const d = load(save(c)), n = count(d, k).all, ok = vote(d, k); assert.equal(ok, n >= NEED, k); assert.equal(d.laws.includes(k), ok); if (ok) assert.ok(d.folk.some((p) => p.mem.some((m) => m[0] === 'nolaw' || m[0] === 'yeslaw'))); assert.equal(vote(d, k), false, 'dos el mismo día'); }
});
test('una promesa cumplida une y una rota se paga', () => {
  for (const good of [true, false]) { const c = begin(3), v = wish(c, 0)!; promise(c, 0); assert.equal(c.vows.length, 1); if (good) { const l = put(c, v.id as ServiceId, ...spot(c, v.id as ServiceId)!)!; assert.ok(l, v.id); c.want.build = 8; hire(c); } live(c, 7); assert.equal(c.vows.length, 0); assert.ok(c.folk.some((p) => p.core.some((m) => m[0] === (good ? 'kept' : 'broken'))), good ? 'cumplida' : 'rota'); }
});
test('todas las decisiones tienen dos salidas y ninguna rompe nada', () => {
  for (const id of Object.keys(MATTERS)) for (const yes of [true, false]) { const c = begin(6), w = wealth(c), m = MATTERS[id]; c.tick += DAY * 6; c.pile.food = 200; let a = m.when(c); for (let k = 0; k < 9 && !a; k++) a = m.when(c); a ??= { id, t: c.tick, n: 5, fac: 1, kind: 'store', x: 60, y: 60 }; c.ask = a; assert.ok(m.title(c, a) && m.text(c, a) && !/undefined|NaN/.test(m.title(c, a) + m.text(c, a) + m.yes(c, a).text + m.no(c, a).text), id); answer(c, yes); assert.equal(c.ask, null); near(wealth(c), w, id); live(c, 1); }
});

test('cada persona recuerda poco, lo que más le pesa, y se le pasa', () => {
  const c = begin(5), p = c.folk[0]; for (const k of Object.keys(KIND)) remember(c, p, k, c.folk[1].id); assert.ok(p.mem.length <= 8 && p.core.length <= 6); const m = p.mem[0], day = m[1]; near(weight(m, day + KIND[m[0]].half), m[3] / 2); for (const q of [...p.mem, ...p.core]) assert.ok(!/%|undefined/.test(tell(c, q)), tell(c, q)); reflect(c, p); assert.ok(p.opin >= 0 && p.opin <= 100); assert.ok(opinion(c, p).length > 0);
});
test('lo que le pasa a alguien puede cambiarle de bando', () => { const c = begin(5), p = c.folk.find((q) => q.fac === 1 && q.age > 14)!; p.trait = 0; for (let k = 0; k < 30; k++) { remember(c, p, 'alive'); reflect(c, p); } assert.equal(p.fac, 2); assert.ok(p.core.some((m) => m[0] === 'turned')); assert.ok(FACS.every((f) => p.aff[f] >= 0 && p.aff[f] <= 100)); });
test('ir a escuchar a alguien cuenta una vez al día', () => { const c = begin(2), m = mayor(c), p = c.folk[2]; let n = 0; for (let t = 0; t < 2; t++) { walk(c, m, at(Math.round(p.x), Math.round(p.y)), p.id); for (let k = 0; k < 400; k++) { step(c); if (stroll(c, m) === p) n++; } } assert.equal(n, 1); assert.ok(heardToday(c, p)); });

test('guardar y seguir da la misma ciudad', () => { const a = begin(11); a.auto = true; live(a, 5); while (a.tick % DAY) step(a); const t = save(a), b = load(t); assert.equal(save(b), t); live(b, 2); assert.ok(people(b) > 0 && b.folk.every((p) => who(b, p.id) === p && (!p.home || get(b, p.home)))); assert.throws(() => load('{"v":1}')); });
test('nadie se queda en el agua ni dentro de una pared', () => { const c = begin(12); c.auto = true; live(c, 6); for (const p of c.folk) { const i = at(Math.round(p.x), Math.round(p.y)); assert.ok(c.ground[i] !== 7 || c.road[i], `${p.name} ${X(i)},${Y(i)}`); } });
