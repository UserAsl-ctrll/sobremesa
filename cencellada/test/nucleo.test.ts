import assert from 'node:assert/strict';
import { test } from 'node:test';
import { pega, pon, quita, reparto, sacude, type Bulto } from '../src/nucleo/carga.ts';
import { corre, cronometra, LISTA, marca } from '../src/nucleo/crono.ts';
import { avanza, cocheEn, MEJORAS0, PASO_FIJO } from '../src/nucleo/fisica.ts';
import { altura, camino, CLAVES, haceMundo, SITIOS } from '../src/nucleo/mundo.ts';
import * as P from '../src/nucleo/partida.ts';
import { capta, CIFRAS, habla } from '../src/nucleo/radio.ts';
import { suceso } from '../src/nucleo/sucesos.ts';
import { TEXTOS } from '../src/nucleo/textos.ts';
import { conduce } from '../tools/piloto.ts';

const m = haceMundo(), saco = (id: number, kg = 60): Bulto => ({ id, pedido: 1, clase: 'saco', kg, hueco: -1, piso: 0, daño: 0, suelta: 0 });
const lleno = (kg = 45, n = 12) => { const c: Bulto[] = []; for (let i = 0; i < n; i++) assert.ok(pon(c, saco(i, kg), i % 6, 3)); return c; };

test('el valle: siempre igual, sin cuestas imposibles y con sitio para los edificios', () => {
  assert.deepEqual(haceMundo().alto, m.alto);
  for (const t of m.tramos) for (let i = 1; i < t.p.length; i++) { const d = Math.hypot(t.p[i].x - t.p[i - 1].x, t.p[i].z - t.p[i - 1].z); if (d > 1) assert.ok(Math.abs(t.y[i] - t.y[i - 1]) / d < 0.2, `${t.de}-${t.a}`); }
  for (const k of CLAVES) { const e = m.edificios[k], d = Math.min(...m.tramos.flatMap((t) => t.p.map((q) => Math.hypot(q.x - e.x, q.z - e.z)))); assert.ok(d > 9, `${k}: ${d}`); assert.ok(Math.abs(e.y - altura(m, SITIOS[k].x, SITIOS[k].z)) < 3, k); }
});
for (const k of CLAVES) if (k !== 'coop') test(`se llega a ${SITIOS[k].nombre} con la caja llena, sin prisa y sin perder nada`, () => {
  const w = camino(m, 'coop', k), v = conduce(m, w.p, lleno(), MEJORAS0, 10);
  assert.ok(v.llega, JSON.stringify(v)); assert.equal(v.caen, 0); assert.ok(v.t < 230, `${v.t}`);
});
test('la física: con los mismos mandos sale lo mismo, y parada en cuesta no resbala', () => {
  const corre = () => { const c = cocheEn(0, 0, 1), k = lleno(); for (let i = 0; i < 2400; i++) avanza(m, c, { volante: Math.sin(i / 200) * 0.6, gas: 0.7, freno: 0, mano: i % 700 > 640 }, k, MEJORAS0); return c; };
  assert.deepEqual(corre(), corre());
  const c = cocheEn(-196, 172, 0); for (let i = 0; i < 1200; i++) avanza(m, c, { volante: 0, gas: 0, freno: 0, mano: false }, [], MEJORAS0); assert.ok(Math.hypot(c.x + 196, c.z - 172) < 1);
});
test('la carga: lo alto sube el centro de gravedad, lo de atrás lo retrasa, y nada va encima de lo frágil', () => {
  const alta: Bulto[] = [], baja: Bulto[] = []; for (let i = 0; i < 3; i++) { pon(alta, saco(i), 4, 3); pon(baja, saco(i), i, 3); }
  assert.ok(reparto(alta).alto > reparto(baja).alto + 0.05); assert.ok(reparto(alta).z < reparto(baja).z); assert.ok(reparto(alta).giro > reparto(baja).giro);
  const c: Bulto[] = []; pon(c, { ...saco(1), clase: 'fragil' }, 0, 3); assert.ok(pega(c, 0, 3)); assert.ok(!pon(c, saco(2), 0, 3));
  quita(alta, alta[0]); assert.deepEqual(alta.map((b) => b.piso).sort(), [0, 1]);
});
test('en una curva fuerte se cae lo de arriba, no lo de abajo, y las cinchas ayudan', () => {
  const tira = (cinchas: boolean) => { const c = lleno(30, 18), caen: Bulto[] = []; for (let i = 0; i < 130; i++) caen.push(...sacude(c, 0.34, cinchas, PASO_FIJO)); return { c, caen }; };
  const a = tira(false); assert.ok(a.caen.length >= 6); assert.ok(a.c.some((b) => b.piso === 0)); assert.equal(a.c.filter((b) => b.piso === 0).length, 6); assert.ok(tira(true).caen.length < a.caen.length);
});
test('un envío: se coge, se carga, se entrega y se cobra; tarde, la mitad', () => {
  for (const tarde of [false, true]) {
    const p = P.nueva(m, 5), q = p.pedidos[0], antes = p.dinero; assert.equal(q.destino, 'ochoa'); P.coge(p, q.id);
    P.enMuelle(p).forEach((b, i) => assert.ok(P.carga(p, b, i))); assert.equal(P.paraAqui(p, 'ochoa').length, q.bultos); assert.equal(P.entrega(p, 'molino'), null);
    if (tarde) p.hora = q.limite + 10; const r = P.entrega(p, 'ochoa')!; assert.equal(r.paga, tarde ? Math.round(q.paga / 2) : q.paga); assert.equal(p.dinero, antes + r.paga); assert.equal(p.carga.length, 0);
  }
});
test('lo que se cae se recoge, y si no, se descuenta', () => {
  const p = P.nueva(m, 6), q = p.pedidos[0]; P.coge(p, q.id); P.enMuelle(p).forEach((b, i) => P.carga(p, b, i)); const b = p.carga[0]; quita(p.carga, b); P.cae(p, b, 50, 50);
  assert.equal(P.recoge(p, 0, 0), null); assert.equal(P.recoge(p, 52, 50), b); assert.equal(p.caidos.length, 0);
  quita(p.carga, b); P.cae(p, b, 50, 50); P.entrega(p, q.destino); assert.equal(p.total.envios, 0); const v = P.cierra(p, q.id); assert.equal(v, Math.max(0, Math.round(q.paga / 2) - P.REGLAS.perdido)); assert.equal(p.caidos.length, 0);
});
test('dos letras sin pagar y se acaba; sin deuda no se cobra', () => {
  const p = P.nueva(m, 7); p.dinero = 0; P.acuesta(m, p); assert.equal(p.fin, null); P.acuesta(m, p); assert.equal(p.fin, 'embargo');
  const q = P.nueva(m, 7); q.deuda = 0; q.dinero = 100; P.acuesta(m, q); assert.equal(q.dinero, 100);
});
test('la partida se guarda y sigue igual; una rota se descarta', () => {
  const p = P.nueva(m, 8), q = P.lee(JSON.stringify(p))!; P.ofrece(m, p, 2); P.ofrece(m, q, 2); assert.deepEqual(p, q);
  for (const x of ['', '{', '{"v":9}', 'null', '{"v":1}', null]) assert.equal(P.lee(x), null);
});
test('la 103,7: muda de día; de noche da cada cifra en su sitio y abre la puerta', () => {
  const p = P.nueva(m, 9); p.emisora = 103.7; assert.equal(capta(p, 103.7).calidad, 0); p.hora = 1300;
  CIFRAS.forEach((k, i) => { p.coche.x = SITIOS[k].x; p.coche.z = SITIOS[k].z; assert.ok(capta(p, 103.7).calidad > 0.7); assert.match(habla(p, p.azar)!, new RegExp(TEXTOS.cifras[p.codigo[i]])); }); assert.deepEqual(p.oidas, [true, true, true]);
});
test('lo raro solo pasa de noche, y cuanto más desvelo, más seguido', () => {
  const cuenta = (hora: number, d: number) => { const p = P.nueva(m, 3); p.hora = hora; p.desvelo = d; let n = 0; for (let i = 0; i < 6000; i++) if (suceso(p, 0.2)) n++; return n; };
  assert.equal(cuenta(700, 5), 0); assert.ok(cuenta(1300, 0) > 5); assert.ok(cuenta(1300, 5) > cuenta(1300, 0) * 1.4);
});
test('sin dormir uno se cae de sueño de madrugada, no antes', () => { const p = P.nueva(m, 4); p.frio = 0; let h = 0; while (!h) { p.frio = 0; if (P.pasa(p, 1, 0) === 'cae') h = p.hora; } assert.ok(h > 1440 && h < 1620, P.reloj(h)); });
for (const k of LISTA) test(`contrarreloj ${k}: se acaba pasando las puertas en orden`, () => {
  const r = corre(m, k), a = r.puertas[0], c = cocheEn(a.x, a.z, a.giro); let q = 0;
  // Se lleva la furgoneta de puerta en puerta: aquí solo se mira que el cronómetro las cuente todas.
  while (!r.fin && q++ < 200) { const g = r.puertas[r.va]; c.x = g.x + Math.sin(g.giro); c.z = g.z + Math.cos(g.giro); c.u = 10; cronometra(r, c, 0, 1); } assert.ok(r.fin); assert.equal(r.fallos, 0); assert.ok(marca(r) > 0);
});
test('hay textos para todas las puertas, y señas para llegar', () => { for (const k of CLAVES) if (SITIOS[k].entrega) { assert.equal(TEXTOS.puertas[k].length, 3, k); assert.ok(TEXTOS.senas[k], k); } });
