import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DAY, LAWS, LOANS, MONTH, RANKS, SERVICE, SERVICES, ZONES, type LawId, type Zone } from '../src/town/data.ts';
import { advice } from '../src/town/advice.ts';
import { area, far, spot } from '../src/town/council.ts';
import { answer } from '../src/town/events.ts';
import { at, begin, borrow, canBorrow, cannot, draftRoad, draftWipe, draftZone, apply, get, lacks, load, net, people, put, save, step, street, tally, wealth, X, Y, type City } from '../src/town/index.ts';
import { crowd, most, stir } from '../src/town/people.ts';

const months = (c: City, n: number, each?: () => void, yes = false) => { for (let m = 0; m < n && !c.over; m++) { each?.(); for (let k = 0; k < DAY * MONTH; k++) step(c); if (c.ask) answer(c, yes); } return c; };
const council = (seed: number) => { const c = begin(seed); c.auto = true; return c; };
/** Someone who only does what the line at the top says, and nothing else. */
function obey(c: City) {
  for (let k = 0; k < 3; k++) { const t = advice(c); if (t.act === 'zone') { if (!area(c, t.v as Zone)) return; } else if (t.act === 'group') { const id = /luz/i.test(t.text) ? 'turbine' : /agua/.test(t.text) ? 'pump' : /basura/.test(t.text) ? 'recycler' : /médico/.test(t.text) ? 'clinic' : /escuela/.test(t.text) ? 'school' : /bomberos/.test(t.text) ? 'fire' : 'guard'; const p = SERVICE[id].shore ? far(c, id, 48, 60) : spot(c, id, 48, 60, 40); if (!p || !put(c, id, ...p)) return; } else return; }
}

test('no se crea ni se pierde dinero: todo sale de alguien y va a alguien', () => { const c = council(1), w = wealth(c); months(c, 30, undefined, true); assert.ok(Math.abs(wealth(c) - w) < 0.01, `${wealth(c) - w}`); });
test('una ciudad sin nadie que mande no prospera sola', () => { const c = months(begin(1), 18); assert.ok(people(c) < 40, `${people(c)}`); });
for (const seed of [1, 2, 3]) test(`con el consejo se llega a pueblo, en el valle ${seed}`, () => { const c = council(seed); let village = 0; months(c, 24, () => { if (!village && c.rank) village = c.past.length; }); assert.ok(village && village < 9, `aldea en el mes ${village}`); assert.ok(c.rank >= 2, `${RANKS[c.rank].name}, ${people(c)}`); });
test('quien solo sigue el consejo de arriba llega a aldea', () => { const c = begin(4); months(c, 14, () => obey(c)); assert.ok(c.rank >= 1, `${people(c)} vecinos, caja ${c.cash}`); assert.ok(!c.over); });
test('lo guardado sigue igual que lo que no se guardó', () => { const a = months(council(2), 10), b = load(save(a)); assert.equal(people(b), people(a)); for (const c of [a, b]) months(c, 2); assert.ok(Math.abs(people(a) - people(b)) <= people(a) * 0.05, `${people(a)} ${people(b)}`); assert.throws(() => load('{"v":9}')); });
test('un barrio pintado sale con sus calles, unidas a la entrada, y cuesta lo que dice', () => {
  const c = begin(1), d = draftZone(c, 'work', 42, 50, 56, 56), was = c.cash; assert.equal(d.note, ''); assert.ok(d.road.length && d.zone.length > 40); assert.ok(apply(c, d)); assert.ok(Math.abs(was - c.cash - d.cost) < 1e-6); const q = net(c); for (const [i] of d.road) assert.ok(q.on[i], `calle suelta en ${X(i)},${Y(i)}`);
  assert.ok(q.free.work.length > 30); c.cash = 0; assert.equal(apply(c, draftZone(c, 'home', 60, 50, 70, 60)), false);
});
test('lo que se pone lejos llega con su calle', () => { const c = begin(1), p = far(c, 'pump', 48, 60)!; assert.ok(p); const d = street(c, 'pump', ...p), cost = SERVICE.pump.cost + (d?.cost ?? 0), was = c.cash, l = put(c, 'pump', ...p)!; assert.ok(l && l.door >= 0 && net(c).on[l.door]); assert.ok(Math.abs(was - c.cash - cost) < 1e-6); assert.match(cannot(c, 'pump', 40, 50), /agua/); assert.match(cannot(c, 'hospital', 60, 50), /Se abre/); });
test('cortar la calle deja sin puerta a quien vivía en ella', () => { const c = begin(1), i = at(30, 62); assert.ok(c.road[i]); assert.ok(apply(c, draftWipe(c, 30, 62, 30, 62))); assert.equal(net(c).on[at(45, 62)], 0); assert.ok(apply(c, draftRoad(c, 29, 62, 31, 62))); assert.ok(net(c).on[at(45, 62)]); });
test('los impuestos altos echan a la gente', () => { const a = months(council(1), 14), b = load(save(a)); a.auto = b.auto = false; for (const z of ZONES) { a.tax[z] = 7; b.tax[z] = 20; } months(a, 8); months(b, 8); assert.ok(tally(b).happy < tally(a).happy - 3, `${tally(a).happy} ${tally(b).happy}`); assert.ok(people(b) < people(a), `${people(a)} ${people(b)}`); });
test('un préstamo se devuelve y no se puede pedir sin fin', () => { const c = months(council(1), 4), was = c.cash; borrow(c, LOANS[0].sum); assert.ok(Math.abs(c.cash - was - LOANS[0].sum) < 1e-6); const debt = c.loans[0].owed; months(c, 3); assert.ok(c.loans[0].owed < debt); while (!canBorrow(c, 0)) borrow(c, LOANS[0].sum); assert.ok(c.loans.length < 6); });
test('cada edificio dice qué le falta para crecer, y algunos crecen', () => { const c = months(council(1), 26), l = c.lots.filter((q) => ZONES.includes(q.kind as Zone) && q.lv && q.lv < 3); assert.ok(c.lots.some((q) => q.lv === 2 && q.kind === 'home')); assert.ok(l.some((q) => lacks(c, q).length)); for (const q of l) for (const t of lacks(c, q)) assert.ok(t.length < 70, t); });
test('todo lo que se abre con un rango existe, y cada rango abre algo', () => { for (let r = 1; r < 5; r++) assert.ok(SERVICES.some((k) => SERVICE[k].rank === r) || (Object.keys(LAWS) as LawId[]).some((k) => LAWS[k].rank === r), RANKS[r].name); });
test('la gente que se ve es una muestra y anda siempre por calles', () => { const c = months(council(1), 6), w = crowd(c); for (let k = 0; k < 600; k++) stir(c, w); assert.ok(w.list.length > 8 && w.list.length <= most(c) + 30, `${w.list.length}`); for (const f of w.list) assert.ok(c.road[f.path[Math.floor(f.k)]]); assert.ok(w.list.every((f) => !f.home || get(c, f.home))); });
