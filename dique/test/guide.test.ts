import test from 'node:test';
import assert from 'node:assert/strict';
import { DAY, RES } from '../src/sim/data.ts';
import { BEACH, BEATS, GUIDE, NORTH, answerBoat, begins, cannotChoose, choose, ends, guide, landed, met, plot, spots, touch, type Beat, type How } from '../src/sim/guide.ts';
import { begin, build, load, save, shutAll, step } from '../src/sim/sim.ts';
import { X, Y, cashTotal, has, total, type State } from '../src/sim/state.ts';
import { firstTale, guided } from '../src/ui/guide.ts';

/** Somebody who has never played: takes a while over each thing and does what it says. */
function play(seed: number, yes: boolean, how: How | null, to: Beat | '' = 'told', think = 120): State {
  const s = begin(seed); begins(s); let was: Beat | undefined, t = s.tick, shut = false;
  for (let k = 0; k < DAY * 8 && s.guide && s.guide.at !== to; k++) {
    step(s); const g = s.guide!; if (g.at !== was) { was = g.at; t = s.tick; } if (g.at === to) break; if (s.tick - t < think) continue;
    if (g.at === 'wall' || g.at === 'plant') touch(s); else if (g.at === 'boat') answerBoat(s, yes); else if (g.at === 'cook') { const i = plot(s); assert.equal(build(s, 'bakery', X(i), Y(i)), ''); guide(s); } else if (g.at === 'folk') met(s);
    else if (g.at === 'signs' && how && !g.how && s.omen) assert.equal(choose(s, how), ''); else if (g.at === 'fight' && !shut) { shut = true; shutAll(s); }
  }
  return s;
}
const minutes = (s: State) => (s.tick - s.guide!.since) / 600;

test('empieza con un hueco que cerrar, la barca en camino y sin ataques', () => {
  const s = begin(4); begins(s); assert.equal(s.guide!.at, 'wall'); assert.equal(s.autoWaves, false); assert.deepEqual(spots(s), BEACH); assert.ok(NORTH.every((i) => s.works.some((w) => w.i === i))); assert.equal(s.skiffs.find((q) => q.id === s.guide!.boat)!.people, GUIDE.folk);
});
test('una partida cualquiera no lleva guía, y sin ella nada cambia', () => { const s = begin(4); assert.equal(s.guide, undefined); assert.equal(s.autoWaves, true); assert.deepEqual(spots(s), []); });
test('tocar una casilla hace todo el tramo', () => { const s = begin(4); begins(s); assert.equal(touch(s), ''); assert.ok(BEACH.every((i) => s.works.some((w) => w.i === i))); assert.deepEqual(spots(s), []); });

for (const [seed, yes, how] of [[1, true, 'levy'], [2, false, 'levy'], [3, true, 'bait'], [4, false, 'bait']] as const) test(`de principio a fin: ciudad ${seed}, ${yes ? 'entran' : 'no entran'}, ${how}`, () => {
  const s = play(seed, yes, how); assert.equal(s.guide!.at, 'told'); assert.ok(minutes(s) < 10, `${minutes(s).toFixed(1)} min`);
  const t = s.tales.find((q) => q.id === s.guide!.tale)!; assert.ok(t, 'no queda contado'); assert.equal(t.breaches, 0); assert.equal(s.buildings.filter((b) => b.kind === 'bakery').length, 2, 'una cocina más y ya'); assert.equal(landed(s).length > 0, yes);
  for (const r of RES) assert.ok(Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)) < 1e-3, `${r}: no cuadra`); assert.ok(Math.abs(cashTotal(s) - s.cashIn + s.cashOut) < 1e-3, 'el dinero no cuadra');
  const text = firstTale(s); assert.match(text, /El muro aguantó/); assert.match(text, yes ? /barca/ : /De la barca que se fue/); if (how === 'bait') assert.match(text, /se fueron con la comida/);
  ends(s); assert.equal(s.guide, undefined); assert.ok(s.autoWaves); assert.ok(s.nextWave - s.tick >= GUIDE.next); assert.ok(s.waveSize < GUIDE.wave);
});
test('la primera decisión llega antes de un minuto', () => { const s = play(6, true, null, 'boat'); assert.ok(minutes(s) < 1, `${minutes(s)}`); });
test('sin tocar nada, el ataque llega igual y la partida sigue', () => {
  const s = begin(8); begins(s); while (s.guide!.at !== 'told' && s.tick < DAY * 7) step(s); assert.equal(s.guide!.at, 'told'); assert.match(firstTale(s), /Volverán/);
});
test('guardar a medias no pierde nada y sigue igual', () => {
  const a = play(5, true, null, 'signs'), b = load(save(a))!; assert.ok(b); assert.equal(b.guide!.at, 'signs'); for (let k = 0; k < 400; k++) { step(a); step(b); } assert.equal(save(a).length, save(b).length); assert.equal(a.citizens.map((c) => c.x + c.y).join(), b.citizens.map((c) => c.x + c.y).join());
});
test('quitarla a medias devuelve los ataques, sin prisa', () => { const s = play(5, true, null, 'cook'); ends(s); assert.ok(s.autoWaves); assert.ok(s.nextWave - s.tick >= DAY * 2); ends(s); for (let k = 0; k < 200; k++) step(s); assert.equal(s.guide, undefined); });
test('no se puede elegir cuando no viene nadie', () => { const s = begin(4); begins(s); assert.equal(cannotChoose(s, 'levy'), 'Ya no vienen'); assert.equal(choose(s, 'bait'), 'Ya no vienen'); });
test('cada momento dice algo corto, y con botones solo cuando hacen falta', () => {
  const s = begin(4); begins(s);
  for (const at of BEATS) { if (at === 'told' || at === 'signs') continue; s.guide!.at = at; const h = guided(s, false), words = h.replace(/<[^>]+>/g, ' ').split(/\s+/).filter(Boolean).length; assert.ok(words >= 4 && words <= 32, `${at}: ${words} palabras`); }
  s.guide!.at = 'wall'; assert.doesNotMatch(guided(s, false), /data-a="touch"/); assert.match(guided(s, true), /data-a="touch"/);
});
