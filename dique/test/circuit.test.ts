import test from 'node:test';
import assert from 'node:assert/strict';
import { cable, energy, solve, type Part } from '../src/town/circuit.ts';

const near = (a: number, b: number, tol: number, m = '') => assert.ok(Math.abs(a - b) < tol, `${m}: ${a} ≠ ${b}`);
const src = (v: number, extra: Partial<Part> = {}): Part => ({ id: 'bat', kind: 'src', a: 1, b: 0, v, r: 0.001, ...extra });

test('ley de Ohm: doce voltios en seis ohmios son dos amperios', () => {
  const r = solve([src(12), { id: 'r1', kind: 'res', a: 1, b: 0, r: 6 }]);
  near(r.flow.r1.i, 2, 0.01, 'corriente');
  near(r.flow.r1.p, 24, 0.1, 'potencia');
  assert.ok(r.ok);
});
test('en serie se suman las resistencias y la corriente es la misma', () => {
  const r = solve([src(12), { id: 'a', kind: 'res', a: 1, b: 2, r: 3 }, { id: 'b', kind: 'res', a: 2, b: 0, r: 3 }]);
  near(r.flow.a.i, 2, 0.01); near(r.flow.b.i, 2, 0.01); near(r.flow.a.v, 6, 0.02, 'cada una cae la mitad');
});
test('en paralelo se reparte la corriente y la tensión es la misma', () => {
  const r = solve([src(12), { id: 'a', kind: 'res', a: 1, b: 0, r: 6 }, { id: 'b', kind: 'res', a: 1, b: 0, r: 6 }]);
  near(r.flow.a.i, 2, 0.01); near(r.flow.b.i, 2, 0.01); near(r.flow.a.v, 12, 0.02);
  near(r.flow.bat.i, 4, 0.02, 'la fuente da la suma');
});
test('un divisor de tensión da lo que dice la fórmula', () => {
  const r = solve([src(12), { id: 'alta', kind: 'res', a: 1, b: 2, r: 1000 }, { id: 'baja', kind: 'res', a: 2, b: 0, r: 2000 }]);
  near(r.node[2], 8, 0.02, 'el punto medio');
});
test('un fusible corto se funde, corta el paso y lo dice con los dos números', () => {
  const l: Part[] = [src(12, { r: 0.01 }), { id: 'f', kind: 'fuse', a: 1, b: 2, imax: 10 }, { id: 'bomba', kind: 'load', a: 2, b: 0, vn: 12, w: 200 }];
  const r = solve(l);
  assert.equal(r.ok, false);
  const q = r.fault[0];
  assert.equal(q.card, 'fusible'); near(q.got, 16.6, 0.3, 'la corriente que lo funde'); assert.equal(q.limit, 10);
  near(r.flow.bomba.i, 0, 1e-6, 'después no pasa nada');
  assert.ok(solve([...l.slice(0, 1), { ...l[1], imax: 25 }, l[2]]).ok, 'con el fusible que toca, funciona');
});
test('el cable largo y fino se come la tensión', () => {
  near(cable(40, 2.5), 0.56, 0.001, 'ida y vuelta de cobre');
  const l = (mm2: number): Part[] => [src(12, { r: 0.01 }), { id: 'linea', kind: 'wire', a: 1, b: 2, r: cable(40, mm2), imax: 25 }, { id: 'bomba', kind: 'load', a: 2, b: 0, vn: 12, w: 100 }];
  near(solve(l(2.5)).flow.bomba.v, 8.6, 0.1, 'con 2,5 mm² llega poco');
  near(solve(l(16)).flow.bomba.v, 11.24, 0.05, 'con 16 mm² llega casi todo');
});
test('un LED quiere su resistencia, y sin ella se quema', () => {
  const led = { id: 'led', kind: 'led' as const, a: 2, b: 0, vf: 2, imax: 0.03 };
  near(solve([src(12), { id: 'r', kind: 'res', a: 1, b: 2, r: 470 }, led]).flow.led.i, 0.021, 0.002, '(12−2)/470');
  const malo = solve([src(12), { id: 'r', kind: 'res', a: 1, b: 2, r: 100 }, led]);
  assert.equal(malo.ok, false); assert.equal(malo.fault[0].unit, 'A');
});
test('un diodo deja pasar en un sentido y no en el otro', () => {
  const d = (a: number, b: number) => solve([src(12), { id: 'd', kind: 'diode', a, b, vf: 0.7, r: 0.1 }, { id: 'r', kind: 'res', a: 2, b: 0, r: 100 }]);
  near(d(1, 2).flow.r.i, 0.113, 0.005, 'a favor, cae 0,7 V');
  near(d(2, 1).flow.r.i, 0, 1e-3, 'al revés, nada');
});
test('un MOSFET sin disipador se pasa de temperatura', () => {
  const m = (i: number): Part[] => [src(12, { r: 0.001 }), { id: 'm', kind: 'mosfet', a: 1, b: 2, r: 0.022, imax: 47, rth: 62, tjmax: 125, on: true }, { id: 'carga', kind: 'res', a: 2, b: 0, r: 12 / i }];
  const caliente = solve(m(10));
  near(caliente.flow.m.i, 9.81, 0.02, '12 V entre 1,2 + 0,022 ohmios');
  near(caliente.flow.m.p, 2.118, 0.01, 'I²·Rds(on)');
  near(caliente.flow.m.t!, 156.3, 0.5, '25 + P·Rth');
  assert.equal(caliente.ok, false); assert.equal(caliente.fault[0].card, 'termica');
  assert.ok(solve(m(3)).ok, 'con tres amperios aguanta');
});
test('un panel sube hasta su tensión de vacío y ahí se queda', () => {
  const p: Part = { id: 'sol', kind: 'panel', a: 1, b: 0, isc: 5.9, voc: 22.5 };
  near(solve([p, { id: 'r', kind: 'res', a: 1, b: 0, r: 2 }]).flow.r.i, 5.9, 0.05, 'con poca resistencia da su corriente');
  const flojo = solve([p, { id: 'r', kind: 'res', a: 1, b: 0, r: 100 }]);
  near(flojo.flow.r.v, 22.5, 0.3, 'con mucha, se queda en la de vacío');
});
test('la energía de la noche sale de la potencia por las horas', () => {
  const r = solve([src(12.8, { kind: 'battery', r: 0.02 }), { id: 'luz', kind: 'load', a: 1, b: 0, vn: 12, w: 50 }]);
  near(energy(r, 'luz', 12), 683, 20, 'vatios hora en doce horas');
});
test('un interruptor abierto deja el circuito a cero, y un corto dispara la fuente', () => {
  const abierto = solve([src(12), { id: 's', kind: 'switch', a: 1, b: 2, on: false }, { id: 'r', kind: 'res', a: 2, b: 0, r: 6 }]);
  near(abierto.flow.r.i, 0, 1e-5);
  const corto = solve([src(12, { r: 0.05, imax: 20 }), { id: 'cable', kind: 'wire', a: 1, b: 0, r: 0.01, imax: 25 }]);
  assert.equal(corto.ok, false); assert.ok(corto.fault.some((f) => f.got > 100), 'cientos de amperios');
});
test('nada se resuelve a la ligera: un circuito suelto no rompe el solucionador', () => {
  const r = solve([{ id: 'r', kind: 'res', a: 1, b: 2, r: 10 }]);
  assert.ok(Number.isFinite(r.node[1]) && Number.isFinite(r.flow.r.i));
  near(r.flow.r.i, 0, 1e-6);
});
