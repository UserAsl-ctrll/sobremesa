import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { tips, type Tip } from '../src/sim/advisor.ts';
import { DAY } from '../src/sim/data.ts';
import { begin, step } from '../src/sim/sim.ts';
import type { State } from '../src/sim/state.ts';
import { KNOWN, REST, TOLD, asks, call, calm, done, family, loud } from '../src/ui/calm.ts';
import { todo } from '../src/ui/todo.ts';

const at = (tick: number) => ({ tick }) as State;
const tip = (id: string, urg: number): Tip => ({ id, urg, text: id, do: 'Ver' });
const boat = tip('boat7', 61), plea = tip('plea3400', 61), quake = tip('surge900', 82), sow = tip('sowbeans2', 58.8);
const source = readdirSync('src/sim').map((f) => readFileSync(`src/sim/${f}`, 'utf8')).join('\n');

test('lo que solo es una mejora no interrumpe, y se queda en la lista', () => { const c = calm(); assert.equal(call(c, at(9999), [sow]), null); assert.ok(!asks(sow)); assert.match(todo([boat, sow]), /Por decidir.*boat7.*Para mejorar.*sowbeans2/s); assert.match(todo([]), /Todo al día/); });
test('una tarjeta se queda hasta que se contesta, aunque llegue otra', () => { const c = calm(); assert.equal(call(c, at(10), [boat]), boat); for (let k = 11; k < 900; k++) assert.equal(call(c, at(k), [plea, boat]), boat); });
test('entre una y otra hay un respiro, salvo que haya peligro', () => {
  const c = calm(); call(c, at(10), [boat]); done(c, at(10), 'boat7'); assert.equal(call(c, at(10 + REST - 1), [plea]), null); assert.equal(call(c, at(20), [quake, plea]), quake); done(c, at(20)); assert.equal(call(c, at(20 + REST), [plea]), plea);
});
test('el peligro aparta lo que hubiera, y luego vuelve', () => { const c = calm(); call(c, at(1), [boat]); assert.equal(call(c, at(2), [quake, boat]), quake); assert.equal(call(c, at(3), [boat]), null); assert.equal(call(c, at(3 + REST), [boat]), boat); });
test('lo que se quita no vuelve mientras dure, salvo que empeore', () => {
  const c = calm(), low = tip('water', 66), dry = tip('water', 95); call(c, at(1), [low]); done(c, at(1), 'water');
  for (let k = 2; k < DAY * 4; k += 10) assert.equal(call(c, at(k), [low]), null); assert.equal(call(c, at(DAY * 4), [dry]), dry);
});
test('lo que va y viene cuenta como lo mismo', () => { const c = calm(), low = tip('water', 66); let n = 0; for (let k = 0; k < DAY * 3; k += 4) { const t = call(c, at(k), k % 80 < 40 ? [low] : []); if (t && k % 80 === 0) n++; } assert.equal(n, 1); });
test('si se hizo caso y un día después sigue igual, lo repite', () => { const c = calm(), low = tip('water', 66); call(c, at(1), [low]); done(c, at(1), 'water', true); assert.equal(call(c, at(DAY), [low]), null); assert.equal(call(c, at(DAY + 2), [low]), low); });
test('un peligro que sigue insiste a la media jornada', () => { const c = calm(); call(c, at(1), [quake]); done(c, at(1)); assert.equal(call(c, at(DAY / 2), [quake]), null); assert.equal(call(c, at(DAY / 2 + 2), [quake]), quake); });
test('todo lo que la tabla nombra existe de verdad', () => { for (const k of KNOWN) assert.match(source, new RegExp(`id(:| =) ['\`]${k}\\b|id(:| =) ['\`]${k}\\$`), k); });
test('las noticias que se callan existen, y las que importan se dicen', () => {
  for (const q of TOLD.source.replace(/^\^\(|\)$/g, '').split('|')) assert.ok(source.includes(q), q); const say = (text: string, tone: 'good' | 'bad' | 'info') => loud({ t: 0, text, tone, x: 0, y: 0 }, false);
  assert.ok(say('Muere Berta, de sed', 'bad')); assert.ok(say('Logro: Una semana en pie', 'good')); assert.ok(!say('Cocina: estructura', 'good')); assert.ok(!say('Intrusión por el norte', 'bad')); assert.ok(loud({ t: 0, text: 'x', tone: 'info', x: 0, y: 0 }, true));
});
test('diez minutos sin tocar nada: pocas tarjetas, y la mitad del tiempo, ninguna', () => {
  const s = begin(4), c = calm(REST); let n = 0, quiet = 0, last = '', since = 0; for (let k = 0; k < 6000; k++) { step(s); if (k % 10) continue; const t = call(c, s, tips(s)); if (!t) quiet++; if (t && t.id !== last) { n++; since = s.tick; assert.ok(/^[a-z]+/.test(family(t.id))); } last = t?.id ?? ''; if (t && s.tick - since > 120) done(c, s, t.id); }
  assert.ok(n <= 26, `${n} tarjetas`); assert.ok(quiet > 300, `${quiet} de 600 en calma`);
});
