import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readdirSync } from 'node:fs';
import { CARD, CARDS, TRIAL, TRIALS, reading, tidy } from '../src/town/book.ts';
import { FOTO } from '../src/town/photos.ts';
import { NOTE } from '../src/town/notes.ts';
import { PIEZA, PIEZAS } from '../src/town/pieces.ts';
import { MANO } from '../src/town/componentes.ts';
import { PRACTICA, PRACTICAS } from '../src/town/practicas.ts';
import { CAMINO, despues, ETAPA, ETAPAS, etapaDe, siguiente } from '../src/town/ruta.ts';
import { bandas, PIECE, PIECES } from '../src/render/piece.ts';
import { DAY, HOUR } from '../src/town/data.ts';
import { begin, get, step, wealth, type City } from '../src/town/index.ts';
import { breakdown, caseOf, giveUp, grade, hand, hint, level, master, meter, mount, options, practice, probe, type Open } from '../src/town/lab.ts';

/** La respuesta buena de un reto: lo que hay que elegir, y las medidas que salen de ese montaje. */
const key = (o: Open) => {
  const cs = caseOf(o), pick: Record<string, number> = { ...cs.key };
  if (cs.calc) { const out = cs.calc(pick); for (const s of cs.slots) if (s.of) pick[s.id] = tidy(out[s.of.read] ?? 0); return pick; }
  if (cs.ctrl) return pick;
  const run = mount(cs, pick);
  for (const s of cs.slots) if (s.of) pick[s.id] = tidy(reading(run, s));
  return pick;
};
const live = (c: City, days: number) => { for (let d = 0; d < days && !c.over; d++) for (let k = 0; k < DAY; k++) step(c); };

test('el temario está entero: cada ficha tiene lo suyo y lo que hay que saber antes existe', () => {
  for (const k of CARDS) { const d = CARD[k]; assert.ok(d.name && d.law && d.math && d.why, k); for (const q of d.needs) assert.ok(CARD[q], `${k} necesita ${q}, que no existe`); }
  for (const t of TRIALS) assert.ok(CARD[TRIAL[t].card], `${t} apunta a una ficha que no existe`);
  for (const k of CARDS) assert.ok(TRIALS.some((t) => TRIAL[t].card === k), `${k} no tiene ningún reto`);
});

test('cada ficha trae su ejemplo resuelto, y lo que dice cuadra con sus números', () => {
  for (const k of CARDS) {
    const n = NOTE[k];
    assert.ok(n, `${k} no tiene libro`);
    assert.ok(n.ejemplo.length >= 3, `${k}: el ejemplo tiene ${n.ejemplo.length} pasos`);
    for (const l of [...n.ejemplo, ...(n.monta ?? [])]) {
      assert.ok(l.length > 20 && /[.:,]$|[.]$/.test(l.trim()), `${k}: «${l}»`);
      assert.ok(!/\bundefined\b|NaN|TODO/.test(l), `${k}: «${l}»`);
      // En español los decimales van con coma; el punto solo separa los miles, que van de tres en tres.
      assert.ok(!/\d\.\d{1,2}(?!\d)/.test(l), `${k}: un número con punto decimal, «${l}»`);
    }
    // El ejemplo lleva números y una cuenta, que es lo que lo hace un ejemplo y no un consejo.
    assert.ok(n.ejemplo.some((l) => /[=·×/]/.test(l) && /\d/.test(l)), `${k}: el ejemplo no hace ninguna cuenta`);
    if (n.busca) assert.ok(n.busca.length > 10 && !/https?:/.test(n.busca), `${k}: la búsqueda es un enlace, y los enlaces caducan`);
  }
});

test('cada pieza del taller está dibujada por fuera y por dentro, y explicada', () => {
  for (const id of PIECES) assert.ok(PIEZA[id], `${id} está dibujada y no existe`);
  for (const id of PIEZAS) {
    const d = PIEZA[id], p = PIECE[id];
    // Una pieza nueva puede venir solo con fotos y su nombre; si trae dibujo, tiene que ser bueno.
    assert.ok(d.name || p?.name, `${id} no tiene nombre`);
    for (const cual of p ? (['real', 'dentro'] as const) : []) {
      assert.ok(p[cual].length > 80, `${id}: dibujo pobre`);
      assert.ok(p[cual].includes('<text'), `${id}/${cual}: el dibujo no señala nada`);
      assert.equal((p[cual].match(/</g) ?? []).length, (p[cual].match(/>/g) ?? []).length, `${id}/${cual}: el dibujo está roto`);
    }
    assert.ok(d.que.length > 30 && d.sirve.length > 30, `${id}: qué es y para qué sirve, más despacio`);
    assert.ok(d.dentro.length >= 3, `${id}: por dentro tiene ${d.dentro.length} líneas`);
    if (d.card) assert.ok(CARD[d.card], `${id} apunta a una ficha que no existe: ${d.card}`);
    for (const l of [d.que, d.sirve, ...d.dentro, ...(d.lee ?? [])]) {
      assert.ok(/[.:]$/.test(l.trim()), `${id}: «${l}»`);
      assert.ok(!/\d\.\d{1,2}(?!\d)/.test(l), `${id}: decimal con punto, «${l}»`);
    }
  }
  // Cada concepto que tiene pieza puede llegar a ella, y al revés.
  for (const id of PIEZAS) if (PIEZA[id].card) assert.ok(CARDS.includes(PIEZA[id].card!));
});

test('cada pieza tiene sus fotos dentro de la app, con autor, licencia y números en su sitio', () => {
  assert.deepEqual(Object.keys(FOTO).sort(), PIEZAS.slice().sort());
  const usadas = new Set<string>();
  for (const id of PIEZAS) {
    assert.ok(FOTO[id].length >= 2, `${id}: ${FOTO[id].length} fotos`);
    for (const q of FOTO[id]) {
      usadas.add(q.file);
      assert.ok(existsSync(`../assets/dique/${q.file}`), `falta ${q.file}`);
      assert.ok(q.autor && /^(CC BY|CC0|dominio público)/.test(q.lic) && !/NC|ND/.test(q.lic), `${q.file}: ${q.autor}, ${q.lic}`);
      assert.ok(q.de.startsWith('https://commons.wikimedia.org/wiki/File:'), q.de);
      for (const [x, y, t] of q.marcas) assert.ok(x > 0 && x < 100 && y > 0 && y < 100 && t.length > 5, `${q.file}: ${t}`);
    }
  }
  for (const f of readdirSync('../assets/dique').filter((q) => q.startsWith('foto-'))) assert.ok(usadas.has(f), `${f} no se usa`);
});

test('cada pieza dice cómo se usa y cómo saber si está rota', () => {
  assert.deepEqual(Object.keys(MANO).sort(), PIEZAS.slice().sort());
  for (const id of PIEZAS) for (const l of [MANO[id].usa, MANO[id].prueba]) {
    assert.ok(l.length >= 1, id);
    for (const q of l) assert.ok(/[.]$/.test(q) && !/\d\.\d{1,2}(?!\d)/.test(q), `${id}: «${q}»`);
  }
});

test('el camino pasa una vez por cada cosa, y nada pide saber algo que viene después', () => {
  const luz = CARDS.filter((k) => CARD[k].field === 'luz');
  assert.deepEqual(CAMINO.slice().sort(), luz.sort());
  assert.deepEqual(ETAPAS.flatMap((k) => ETAPA[k].piezas).sort(), PIEZAS.slice().sort());
  assert.deepEqual(ETAPAS.flatMap((k) => ETAPA[k].practicas).sort(), PRACTICAS.slice().sort());
  for (const k of CAMINO) for (const q of CARD[k].needs) assert.ok(CAMINO.indexOf(q) < CAMINO.indexOf(k), `${k} pide ${q}, que se enseña después`);
  const c = begin(3);
  assert.equal(siguiente(c.lab), CAMINO[0]);
  c.lab.got[CAMINO[0]] = 3;
  assert.equal(siguiente(c.lab), CAMINO[1]);
  assert.equal(despues(CAMINO.at(-1)!), undefined);
  assert.equal(etapaDe('zener'), 'semis');
});

test('cada práctica dice qué hace falta, qué tiene que salir y qué mirar si no sale', () => {
  for (const k of PRACTICAS) {
    const d = PRACTICA[k];
    for (const id of d.piezas) assert.ok(PIEZA[id], `${k}: ${id}`);
    assert.ok(d.pasos.length >= 5 && d.debe.length >= 2 && d.falla.length >= 1, k);
    assert.ok(!/undefined|NaN|\d\.\d{1,2}(?!\d)/.test([...d.necesitas, ...d.pasos, ...d.debe, ...d.falla].join(' ')), k);
    assert.ok(!/230/.test(d.pasos.join(' ')), `${k}: en la mesa no se toca la red`);
  }
  assert.match(PRACTICA.led.debe.join(' '), /7 V \/ 470 Ω = 14,9 mA/);
  assert.match(PRACTICA.baliza.debe.join(' '), /= 0,949 s/);
});

test('los colores de una resistencia son los de verdad', () => {
  assert.deepEqual(bandas(470).map((b) => b.name), ['amarillo', 'violeta', 'marrón', 'oro: ±5 %']);
  assert.deepEqual(bandas(10000).map((b) => b.name), ['marrón', 'negro', 'naranja', 'oro: ±5 %']);
  assert.deepEqual(bandas(220).map((b) => b.name), ['rojo', 'rojo', 'marrón', 'oro: ±5 %']);
  assert.equal(bandas(0).length, 0);
});

test('cada reto se puede resolver, y su propia solución pasa el solucionador', () => {
  for (const t of TRIALS) for (const seed of [1, 7, 23, 99]) {
    const o: Open = { trial: t, seed, tries: 0, tip: false, lot: 0, day: 0 }, cs = caseOf(o);
    assert.ok(cs.text && cs.ask && cs.tip && cs.slots.length, t);
    assert.ok(!/undefined|NaN|\[object/.test(cs.text + cs.ask + cs.tip + cs.title), `${t} dice algo raro: ${cs.text}`);
    for (const s of cs.slots) if (!s.of) assert.ok(Number.isFinite(cs.key[s.id]), `${t} (${seed}) no trae respuesta para ${s.id}`);
    const m = grade(cs, key(o));
    assert.equal(m.status, 'bien', `${t} (${seed}): ${m.why.join(' | ')}`);
  }
});

test('las piezas que se eligen traen siempre la buena entre ellas, y las medidas se teclean', () => {
  for (const t of TRIALS) {
    const o: Open = { trial: t, seed: 5, tries: 0, tip: false, lot: 0, day: 0 }, cs = caseOf(o), good = key(o);
    for (const s of cs.slots) {
      if (s.of || s.free) { assert.equal(options(s).length, 0, `${t}/${s.id}: un número que se escribe no se elige de una lista`); continue; }
      const v = options(s).map((q) => q.v);
      assert.ok(v.length > 1, `${t}/${s.id} no da a elegir`);
      assert.equal(new Set(v).size, v.length, `${t}/${s.id} repite opciones`);
      assert.ok(v.includes(good[s.id]), `${t}/${s.id}: ${good[s.id]} no está entre ${v}`);
    }
  }
});

test('lo que se teclea va en la unidad que se lee, y el fallo lo dice en esa misma unidad', () => {
  const o: Open = { trial: 'led', seed: 1, tries: 0, tip: false, lot: 0, day: 0 }, cs = caseOf(o), good = key(o);
  const ma = cs.slots.find((s) => s.id === 'i')!;
  assert.equal(ma.unit, 'mA');
  assert.equal(ma.scale, 0.001);
  assert.ok(good.i < 0.05, 'por dentro, amperios');
  const m = grade(cs, { ...good, i: good.i * 3 });
  assert.equal(m.status, 'mal');
  const line = m.why.join(' ');
  assert.match(line, /mA/, 'y en pantalla, miliamperios');
  assert.match(line, new RegExp(`salen ${String(tidy(good.i * 1000)).replace('.', ',')} mA`), `lo dice en miliamperios: ${line}`);
  assert.ok(!/0,0\d+ mA/.test(line), `no mezcla unidades: ${line}`);
});

test('lo que falta no se adivina: se pide', () => {
  const o: Open = { trial: 'cable', seed: 3, tries: 0, tip: false, lot: 0, day: 0 }, cs = caseOf(o);
  const m = grade(cs, { s: 6 });
  assert.equal(m.status, 'falta');
  assert.match(m.why[0], /Especificación incompleta. Falta: tensión que le llegará/);
  assert.equal(m.run, null, 'ni se monta el circuito');
});

test('en cada reto que da a elegir, alguna elección es mala: decidir cuenta', () => {
  for (const t of TRIALS) for (let seed = 1; seed < 30; seed++) {
    const cs = TRIAL[t].make(seed), solo = { ...cs, slots: cs.slots.filter((s) => !s.of) };
    for (const s of solo.slots) if (s.opts) assert.ok(s.opts.some((q) => grade(solo, { ...cs.key, [s.id]: q.v }).status === 'mal'), `${t} (${seed}): en «${s.name}» vale todo`);
  }
});

test('el regulador que huele a quemado: la cuenta es la de la hoja de datos', () => {
  const seed = [1, 2, 3, 4, 5, 6, 7, 8, 9].find((q) => /./.test(TRIAL.regulador.make(q).title) && Math.abs(mount(TRIAL.regulador.make(q), { mod: 0, sa: 0 }).flow.reg.i - 0.8) < 0.01)!;
  const o: Open = { trial: 'regulador', seed, tries: 0, tip: false, lot: 0, day: 0 }, cs = caseOf(o);
  const pon = (mod: number, sa: number) => { const f = mount(cs, { mod, sa }).flow.reg; return grade(cs, { mod, sa, i: f.i, p: f.p, t: f.t! }); };
  // (12 − 5) · 0,8 = 5,6 W, por 50 °C/W son 280 grados por encima de los 40 del aire.
  const solo = mount(cs, { mod: 0, sa: 0 }).flow.reg;
  assert.ok(Math.abs(solo.p - 5.6) < 0.02 && Math.abs(solo.t! - 320) < 1, `${solo.p} W, ${solo.t} °C`);
  const mal = pon(0, 0);
  assert.equal(mal.status, 'mal');
  assert.match(mal.why.join(' '), /320 °C, y el límite son 125 °C/);
  assert.match(mal.pasos.join(' | '), /\(12 − 5\) V × 0,8 A = 5,6 W/);
  assert.match(mal.pasos.join(' | '), /40 °C del aire \+ 5,6 W × 50 °C\/W = 320 °C/);
  assert.ok(mal.cards.includes('termica'), 'y manda a leer lo del calor');
  // Con 10 °C/W se queda a dos grados de aguantar; con 4, aguanta.
  assert.equal(pon(0, 10).status, 'mal');
  assert.equal(pon(0, 4).status, 'bien');
  // El pequeño no da la corriente, y el conmutado se salva sin disipador.
  assert.equal(pon(1, 4).status, 'mal');
  assert.equal(pon(2, 0).status, 'bien');
  assert.ok(Math.abs(mount(cs, { mod: 2, sa: 0 }).flow.reg.p - 1) < 0.02, 'al 80 %, para sacar 4 W entran 5');
  assert.match(grade(cs, {}).why[0], /Falta: modelo de regulador, resistencia térmica del disipador, corriente de carga/);
});

test('se puede medir antes de decidir, y lo que marca sale del circuito', () => {
  const o: Open = { trial: 'regulador', seed: 1, tries: 0, tip: false, lot: 0, day: 0 }, cs = caseOf(o);
  assert.equal(probe(cs, 'vin'), '12 V'); assert.equal(probe(cs, 'vout'), '5 V'); assert.equal(probe(cs, 'amb'), '40 °C');
  meter(o, 'vin'); meter(o, 'vin'); assert.deepEqual(o.med, ['vin']);
  for (const t of TRIALS) for (const seed of [1, 5, 9]) { const q = TRIAL[t].make(seed); for (const k of q.mide?.puntos ?? []) assert.match(probe(q, k.id), /^−?[\d,]+( (V|mV|A|mA|°C|Ω|kΩ|W|kWh|h|ms|s|m|%|cm|mm|m²|L|t|kg|mol|µmol|Ah|Hz|µF|µH|vueltas|dS\/m|mg\/L|mg\/kg))?$/, `${t}/${k.id}`); }
});

test('todo problema se mide antes y enseña su cuenta, y la cuenta del libro la da por buena el solucionador', () => {
  for (const t of TRIALS) for (let seed = 1; seed < 25; seed++) {
    const o: Open = { trial: t, seed, tries: 0, tip: false, lot: 0, day: 0 }, cs = caseOf(o), good = key(o), m = grade(cs, good);
    assert.ok(cs.mide?.puntos.length, `${t}: no hay nada que medir`);
    assert.ok(m.pasos.length >= 1, `${t}: no enseña la cuenta`);
    assert.ok(!/undefined|NaN|Infinity|\d\.\d{1,2}(?!\d)/.test(m.pasos.join(' ')), `${t}: ${m.pasos.join(' | ')}`);
    // Lo que da la cuenta escrita tiene que servir como respuesta, no solo parecerse.
    const nums = m.pasos.flatMap((l) => l.match(/\d[\d.]*(?:,\d+)?/g) ?? []).map((q) => Number(q.replace(/\.(?=\d{3})/g, '').replace(',', '.')));
    for (const s of cs.slots) if (s.of) {
      const vale = nums.some((n) => grade(cs, { ...good, [s.id]: n * (s.scale ?? 1) }).status === 'bien');
      assert.ok(vale, `${t} (${seed}): «${s.name}» es ${good[s.id]} y la cuenta dice ${m.pasos.join(' | ')}`);
    }
  }
});

test('las decisiones que dependen de los números no tienen siempre la misma respuesta', () => {
  for (const [t, slot] of [['dli', 'que'], ['clorosis', 'causa'], ['bms', 'que'], ['calibracion', 'vale'], ['sed', 'riego']]) {
    const buenas = new Set(Array.from({ length: 40 }, (_, k) => TRIAL[t].make(k + 1).key[slot]));
    assert.ok(buenas.size > 1, `${t}: siempre se acierta con lo mismo`);
  }
});

test('el disipador se calcula con el aire que dice el problema', () => {
  const cs = TRIAL.termica.make(1), rth = cs.key.rth, i = parseFloat(probe(cs, 'i'));
  assert.equal(grade(cs, { rth, t: 40 + i * i * 0.022 * rth }).status, 'bien', 'la cuenta de la ayuda tiene que valer');
});

test('una predicción equivocada se corrige con el número que sale', () => {
  const o: Open = { trial: 'ohm', seed: 11, tries: 0, tip: false, lot: 0, day: 0 }, cs = caseOf(o), good = key(o);
  const m = grade(cs, { i: good.i * 2 });
  assert.equal(m.status, 'mal');
  assert.match(m.why[0], /dijiste .* y salen /);
});

test('un montaje que no aguanta se cae, y dice el valor y el límite', () => {
  const o: Open = { trial: 'cable', seed: 3, tries: 0, tip: false, lot: 0, day: 0 }, cs = caseOf(o);
  const fino = grade(cs, { s: 1.5, v: 7 });
  assert.equal(fino.status, 'mal');
  assert.ok(fino.why.some((w) => /11,4 V o más/.test(w)), fino.why.join(' | '));
  const led = caseOf({ trial: 'led', seed: 2, tries: 0, tip: false, lot: 0, day: 0 });
  const corto = grade(led, { r: 100, i: 0.098 });
  assert.equal(corto.status, 'mal');
  assert.ok(corto.why.some((w) => /límite/.test(w)), corto.why.join(' | '));
});

test('una ficha se da por sabida a la tercera, y con pista no cuenta', () => {
  const c = begin(5);
  for (let k = 0; k < 3; k++) { const o = { trial: 'ohm', seed: 10 + k, tries: 0, tip: false, lot: 0, day: 0 }; c.lab.open.push(o); assert.equal(hand(c, o, key(o)).status, 'bien'); }
  assert.ok(master(c.lab, 'ohm'));
  const con = { trial: 'potencia', seed: 4, tries: 0, tip: false, lot: 0, day: 0 };
  c.lab.open.push(con); hint(c, con); hand(c, con, key(con));
  assert.equal(c.lab.got.potencia ?? 0, 0, 'con la pista no se apunta');
  const mal = { trial: 'serie', seed: 4, tries: 0, tip: false, lot: 0, day: 0 };
  c.lab.open.push(mal); hand(c, mal, { i: 99 }); hand(c, mal, key(mal));
  assert.equal(c.lab.got.serie ?? 0, 0, 'a la segunda tampoco');
  assert.equal(c.lab.flop.serie, 1);
});

test('el nivel 1 se abre sabiendo cuatro cosas del 0, y antes no sale ningún reto de nivel 1', () => {
  const c = begin(5);
  assert.equal(level(c.lab), 0);
  for (let k = 0; k < 24; k++) { const t = ['ohm', 'potencia', 'serie', 'paralelo'][k % 4], o = { trial: t, seed: 100 + k, tries: 0, tip: false, lot: 0, day: 0 }; c.lab.open.push(o); hand(c, o, key(o)); }
  assert.equal(level(c.lab), 1);
});

test('una avería para el aparato de verdad, y arreglarla lo devuelve', () => {
  const c = begin(6);
  const pump = c.lots.find((l) => l.kind === 'hall')!;
  c.lab.open.push({ trial: 'cable', seed: 2, tries: 0, tip: false, lot: pump.id, day: 0 });
  pump.off = true;
  const o = c.lab.open[0];
  assert.equal(get(c, pump.id)!.off, true);
  assert.equal(hand(c, o, { s: 1.5, v: 7 }).status, 'mal', 'un apaño no vale');
  assert.equal(get(c, pump.id)!.off, true, 'y el aparato sigue parado');
  assert.equal(hand(c, o, key(o)).status, 'bien');
  assert.equal(get(c, pump.id)!.off, undefined === get(c, pump.id)!.off ? undefined : false);
  assert.ok(!get(c, pump.id)!.off, 'arreglado');
  assert.equal(c.lab.open.length, 0);
});

test('lo que no arreglas lo arregla la cuadrilla, cuesta dinero y no se aprende', () => {
  const c = begin(7), w = wealth(c), lot = c.lots[0];
  lot.off = true;
  c.lab.open.push({ trial: 'fusible', seed: 1, tries: 0, tip: false, lot: lot.id, day: 0 });
  c.tick += DAY * 5;
  giveUp(c);
  assert.ok(!lot.off && !c.lab.open.length, 'lo arreglan ellos');
  assert.ok(c.cash < w, 'y se paga');
  assert.equal(c.lab.got.fusible ?? 0, 0);
});

test('cada campo lleva su propio nivel: saber de cables no abre la huerta', () => {
  const c = begin(8);
  assert.equal(level(c.lab, 'luz'), 0);
  assert.equal(level(c.lab, 'tierra'), 0);
  for (let k = 0; k < 24; k++) { const t = ['ohm', 'potencia', 'serie', 'paralelo'][k % 4], o = { trial: t, seed: 200 + k, tries: 0, tip: false, lot: 0, day: 0 }; c.lab.open.push(o); hand(c, o, key(o)); }
  assert.equal(level(c.lab, 'luz'), 1);
  assert.equal(level(c.lab, 'tierra'), 0, 'la huerta sigue donde estaba');
});

test('la ciudad rompe cosas ella sola, sin dejar dos averías a la vez', () => {
  const c = begin(3); c.auto = true;
  let most = 0, seen = 0;
  for (let d = 0; d < 30 && !c.over; d++) { for (let k = 0; k < DAY; k++) step(c); most = Math.max(most, c.lab.open.filter((o) => o.lot).length); if (c.lab.open.some((o) => o.lot)) seen++; }
  assert.ok(seen > 0, 'en un mes se rompe algo');
  assert.equal(most, 1, 'pero nunca dos a la vez');
  for (const o of c.lab.open) assert.ok(TRIAL[o.trial].lv <= level(c.lab), 'ni nada de un nivel que no toca');
});

test('practicar no rompe nada y vuelve sobre lo que más fallas', () => {
  const c = begin(9);
  c.lab.flop.serie = 5;
  let serie = 0;
  for (let k = 0; k < 14; k++) { const o = practice(c); if (TRIAL[o.trial].card === 'serie') serie++; c.lab.open = []; }
  assert.ok(serie >= 3, `volvió ${serie} veces de 14`);
  assert.ok(!c.lots.some((l) => l.off));
});

test('con el cuaderno dentro, el dinero sigue sin crearse ni perderse', () => {
  const c = begin(4), w = wealth(c); c.auto = true;
  live(c, 12);
  assert.ok(Math.abs(wealth(c) - w) < 1e-6, `${wealth(c)} ≠ ${w}`);
});
