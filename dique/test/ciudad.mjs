// The city: opens the page the way the app does, at four sizes, plays it with a finger and checks what a finger and an eye need.
// node test/ciudad.mjs [folder for screenshots, or -] [one width]
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
const { chromium } = createRequire(process.env.PLAYWRIGHT_FROM ?? import.meta.url)('playwright');
const page = 'file://' + fileURLToPath(new URL('../../assets/dique/index.html', import.meta.url)), pics = !process.argv[2] || process.argv[2] === '-' ? '' : process.argv[2], bad = [], b = await chromium.launch();
async function play([w, h, d]) {
  const no = (t) => bad.push(`${w}x${h}: ${t}`), c = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: d, hasTouch: true, isMobile: true }), p = await c.newPage(); p.setDefaultTimeout(5000);
  p.on('pageerror', (e) => no(String(e))); p.on('request', (r) => { if (!/^(file|data|blob):/.test(r.url())) no(`pide ${r.url()}`); }); await p.addInitScript(() => { window.sent = []; window.Movil = { postMessage: (t) => window.sent.push(JSON.parse(t)) }; });
  const open = async (save) => { await p.goto(page); await p.waitForTimeout(120); await p.evaluate((save) => { let n = 7; Math.random = () => (n = (n * 16807) % 2147483647) / 2147483647; diqueStart({ save, muted: true, top: 30, bottom: 20 }); }, save); await p.waitForTimeout(250); };
  const check = async (what) => {
    await p.waitForTimeout(170); await p.evaluate(() => document.getAnimations().forEach((a) => a.finish())); if (pics) await p.screenshot({ path: `${pics}/${w}-${what}.png` });
    for (const t of await p.evaluate(() => {
      const l = [], seen = (e) => { const r = e.getBoundingClientRect(); return r.width && r.height && getComputedStyle(e).visibility !== 'hidden'; };
      for (const e of document.querySelectorAll('#town button')) if (seen(e)) { const r = e.getBoundingClientRect(); if (r.width < 43.5 || r.height < 43.5) l.push(`toque ${Math.round(r.width)}x${Math.round(r.height)} ${e.dataset.a} ${e.dataset.v ?? ''}`); if (e.scrollWidth > e.clientWidth + 1) l.push(`no cabe: ${e.textContent.slice(0, 30)}`); }
      for (const e of document.querySelectorAll('#town small,#town b,#town em,#town p,#town span,#town button,#town h2,#town h3,#town li,#town figcaption')) if (seen(e) && e.textContent.trim() && parseFloat(getComputedStyle(e).fontSize) < 13) l.push(`letra ${getComputedStyle(e).fontSize} ${e.textContent.slice(0, 20)}`);
      for (const e of document.querySelectorAll('#t-hud .line,#town .box,#town .okay,#town .sheet,#town .paper,#town .ask,#t-pops button,.go2 button')) if (seen(e)) { const r = e.getBoundingClientRect(); if (r.left < -1 || r.right > innerWidth + 1 || r.top < 0 || r.bottom > innerHeight + 7) l.push(`se sale: ${e.className} ${[r.left, r.top, r.right, r.bottom].map(Math.round)}`); }
      const row = document.querySelector('#t-hud .line'); if (row && row.scrollWidth > row.clientWidth + 1) l.push('la franja no cabe'); const s = document.querySelector('#town .scroll'); if (s && s.scrollWidth > s.clientWidth + 1) l.push(`panel más ancho que su sitio: ${s.scrollWidth}`);
      // The city is always in sight: whatever is open leaves at least a quarter of the screen.
      const top = Math.max(0, ...[...document.querySelectorAll('#t-hud')].map((e) => e.getBoundingClientRect().bottom)), low = Math.min(innerHeight, ...[...document.querySelectorAll('#town .sheet,#town .box,#town .okay,#town .ask')].filter(seen).map((e) => e.getBoundingClientRect().top)); if (innerWidth < 760 && !document.querySelector('#town .veil,#town .paper') && low - top < innerHeight * 0.13) l.push(`solo se ven ${Math.round(low - top)} px de ciudad`);
      return l;
    })) no(`${what}: ${t}`);
  };
  const cd = await c.newCDPSession(p), touch = (type, l) => cd.send('Input.dispatchTouchEvent', { type, touchPoints: l.map(([x, y], id) => ({ x, y, id })) }), drag = async (x, y, X, Y) => { await touch('touchStart', [[x, y]]); for (let i = 1; i <= 6; i++) { await touch('touchMove', [[x + ((X - x) * i) / 6, y + ((Y - y) * i) / 6]]); await p.waitForTimeout(16); } await touch('touchEnd', []); await p.waitForTimeout(60); };
  /** Toca «Dejarlo» y se asegura de que el dibujo se ha ido: si el toque cae mientras la pantalla se rehace, se repite. */
  const drop = async () => { for (let k = 0; k < 3; k++) { await p.tap('[data-a=no]').catch(() => {}); await p.waitForTimeout(90); if (!(await p.evaluate(() => !!dique.town.draft))) return; } no('no se puede dejar lo que se está dibujando'); };
  const at = (f, v) => p.evaluate(([f, v]) => new Function('t', 'c', 'v', `return ${f}`)(dique.town, dique.town.c, v), [f, v]), tap = async (x, y) => { await touch('touchStart', [[x, y]]); await touch('touchEnd', []); await p.waitForTimeout(140); }, mid = [w / 2, h * 0.36];
  /** Lets days go by without painting them. */
  const run = (days) => p.evaluate(async (n) => { const t = dique.town, to = t.c.tick + n * 3600, draw = t.r.draw; t.follow = 0; t.r.draw = () => {}; while (t.c.tick < to && !t.c.over) { if (t.c.ask) t.act('ask', '1'); for (let i = 0; i < 40 && t.c.tick < to; i++) { t.speed = 40; t.nap = false; t.full = ''; t.acc = 3; t.frame(performance.now(), 0, true); } await new Promise((r) => setTimeout(r)); } t.r.draw = draw; t.speed = 0; t.full = ''; t.pops = []; t.draw(); }, days);
  // Who has never played: one button, what this is about, and in.
  await open(null); await check('hola'); await p.tap('[data-a=play]'); await check('pacto'); await p.tap('[data-a=begin]'); await p.waitForTimeout(300); await check('empieza'); if (await at('t.intro || c.auto || t.full')) no('no empieza construyendo');
  // The clock: a second is four minutes of the day at the pace it starts with.
  const t0 = await at('c.tick'); await p.waitForTimeout(1500); const went = (await at('c.tick')) - t0; if (went < 8 || went > 24) no(`en segundo y medio pasan ${went} pasos`); await p.tap('[data-a=pause]'); if (await at('t.speed')) no('no se para');
  // A tap marks a block, dragging draws one, and two fingers move the map.
  await p.tap('#t-dock [data-v=zones]'); await check('zonas'); await p.tap('[data-a=zone][data-v=farm]'); await tap(mid[0] - 40, mid[1] - 20); let n = await at('t.draft ? t.draft.zone.length : 0'); if (!n) { await tap(mid[0] + 60, mid[1] + 30); n = await at('t.draft ? t.draft.zone.length : 0'); } if (n < 8) no(`un toque marca ${n} parcelas`); await check('marcando'); const cash = await at('c.cash'); await p.tap('[data-a=yes]'); if (!(await at('c.zone.some((z) => z === 2)')) || (await at('c.cash')) >= cash) no('no marca la zona');
  await p.tap('[data-a=zone][data-v=work]'); await drag(mid[0] - 50, mid[1] - 30, mid[0] + 60, mid[1] - 16); if (!(await at('!!t.draft'))) no('arrastrar no dibuja'); await drop();
  await p.tap('[data-a=zone][data-v=home]'); const was = await at('[t.r.cam.x, t.r.cam.y]'); await touch('touchStart', [mid]); await touch('touchStart', [mid, [mid[0] + 60, mid[1]]]); for (let i = 1; i < 6; i++) await touch('touchMove', [[mid[0] - i * 9, mid[1]], [mid[0] + 60 - i * 9, mid[1]]]); await touch('touchEnd', []); await p.waitForTimeout(80); if (String(await at('[t.r.cam.x, t.r.cam.y]')) === String(was)) no('dos dedos no mueven el mapa'); if (await at('!!t.draft')) no('dos dedos pintan');
  await p.tap('[data-a=road][data-v="1"]'); await drag(mid[0] - 70, mid[1] + 20, mid[0] + 40, mid[1] + 60); await check('trazando'); await drop(); await p.evaluate(() => dique.back()); if (await at('t.tray')) no('atrás no cierra las zonas');
  // A building: its card, its place, its reasons, and a site that is there.
  await p.tap('#t-dock [data-v=things]'); await check('construir'); for (const g of ['Agua', 'Cuidar', 'Encuentro', 'Tierra', 'Energía']) { await p.tap(`[data-a=group][data-v="${g}"]`); await check(`construir-${g}`); } await p.tap('[data-a=put][data-v=turbine]'); await p.waitForTimeout(250); await check('molino'); await p.tap('[data-a=yes]'); if (!(await at("c.lots.some((l) => l.kind === 'turbine' && l.left > 0)"))) no('no construye'); await at("t.act('see', '' + c.lots.find((l) => l.kind === 'turbine').id)"); await p.waitForTimeout(150); await check('obra'); await p.tap('[data-a=rush]'); if (!(await at('c.rush'))) no('no se le da prisa'); await p.evaluate(() => dique.back());
  // Hands, stores, sides and the whole city.
  await p.tap('#t-dock [data-v=work]'); await check('trabajo'); const g0 = await at('c.want.gather'); await p.tap('[data-a=want][data-v="gather+"]'); if ((await at('c.want.gather')) !== g0 + 1) no('no suben las manos'); await p.tap('[data-a=even]'); await p.tap('#t-side [data-a=close]');
  await p.tap('#t-dock [data-v=store]'); await check('almacén'); const a0 = await at('c.aim.food'); await p.tap('[data-a=aim][data-v="food+"]'); if ((await at('c.aim.food')) <= a0) no('no se guarda más comida'); const tax = await at('c.tax'); await p.tap('[data-a=tax][data-v="+"]'); if ((await at('c.tax')) <= tax) no('la aportación no sube'); await p.evaluate(() => dique.back());
  await p.tap('#t-dock [data-v=council]'); await check('asamblea'); await p.locator('[data-a=promise]').first().tap(); if (!(await at('c.vows.length'))) no('no se promete'); await p.locator('[data-a=vote]:not([disabled])').first().tap(); if ((await at('c.vote')) < 2) no('no se vota'); await check('votado'); await p.evaluate(() => dique.back());
  await p.tap('#t-dock [data-v=city]'); await check('ciudad'); await p.tap('[data-a=map][data-v=fac]'); await check('mapas'); await p.evaluate(() => dique.back()); if (await at('t.tray || t.layer')) no('atrás no cierra los mapas');
  // Night, and straight on to the morning.
  await run(0.62); await check('noche'); if (!(await at('t.night() > 0.9'))) no('a las diez no es de noche'); await p.tap('[data-a=nap]'); await p.waitForFunction(() => !dique.town.nap, null, { timeout: 15000 }); if (!(await at('Math.floor((c.tick % 3600) / 150) === 6'))) no('la noche no acaba a las seis'); await at('(t.speed = 0)');
  // The council builds for a week, and whoever is touched has something to say.
  await at('(c.auto = true)'); await run(8); if ((await at('c.folk.length')) < 36) no('en nueve días no llega a aldea'); await check('nueve-días');
  for (const k of ['home', 'farm', 'work', 'shop', 'hall']) { const id = await at('(c.lots.find((l) => l.kind === v && l.lv && !l.left) || {}).id', k); if (!id) continue; await at("t.act('see', '' + v)", id); await p.waitForTimeout(120); await check(`ficha-${k}`); } await at("t.act('close', '')");
  await run(0.1); await at("(c.ask = null, t.pops = [], t.draw())"); const spot = await p.evaluate(() => { const t = dique.town, f = t.c.folk.find((q) => !q.inn && q.act !== 'sleep' && q.age > 14) ?? t.c.folk.find((q) => !q.inn); if (!f) return null; t.r.cam.go = null; t.r.cam.x = f.x; t.r.cam.y = f.y; t.r.cam.zoom = 2.6 * t.r.dpr; t.frame(performance.now(), 0, true); const q = t.r.folk.find((e) => e.f === f); return q ? [((q.x - t.r.cam.left) * t.r.cam.zoom) / t.r.dpr, ((q.y - 7 - t.r.cam.top) * t.r.cam.zoom) / t.r.dpr] : null; });
  if (!spot) no('no se ve a nadie'); else { await p.waitForTimeout(60); await tap(...spot); if ((await at('t.panel')) !== 'who') no(`tocar a alguien abre ${await at('t.panel')}`); else { await check('vecino'); const id = await at('t.who'); await p.tap('[data-a=hear]'); await p.evaluate(async () => { const t = dique.town; for (let i = 0; i < 900 && t.me.to; i++) { t.acc = 1; t.speed = 1; t.frame(performance.now(), 0, true); if (i % 60 === 0) await new Promise((r) => setTimeout(r)); } t.speed = 0; }); if (!(await at("c.folk.find((q) => q.id === v).mem.some((m) => m[0] === 'heard')", id))) no('ir a escuchar no se recuerda'); await check('escuchado'); await p.evaluate(() => dique.back()); } }
  // What waits for an answer never covers the city, and the answer closes it.
  await at("(c.ask = { id: 'gate', t: c.tick, n: 7, fac: -1, kind: '', x: -1, y: -1 }, t.draw())"); await check('aviso'); await p.tap('[data-a=decide]'); await check('pregunta'); await p.tap('#town [data-a=ask][data-v="0"]'); if (await at('!!c.ask')) no('la pregunta no se cierra'); await at("(t.full = 'rank', c.rank = 1, t.draw())"); await check('rango'); await p.tap('.veil [data-a=close]');
  // El cuaderno: algo se para, el aviso lleva hasta él, y solo pasa el montaje que cumple los números.
  await at("(c.lots[0].off = true, c.lab.open = [{ trial: 'fusible', seed: 1, tries: 0, tip: false, lot: c.lots[0].id, day: 0 }], t.draw())");
  await check('averia');
  await p.tap('#t-hud [data-a=lab]');
  if ((await at('t.panel')) !== 'lab') no('el aviso no lleva al cuaderno');
  await check('reto');
  await p.tap('[data-a=tip]');
  if (!(await at('c.lab.open[0] && c.lab.open[0].tip'))) no('no da pista');
  await check('pista');
  if (!(await p.$('#town .esquema'))) no('no se ve el circuito que se está montando');
  // Tocando una pieza del esquema se abre lo que es.
  await p.locator('#town .esquema [data-a=pieza]').first().tap();
  if (!(await at('t.pieza'))) no('tocar una pieza del esquema no abre su página');
  await check('pieza-esquema');
  await p.tap('[data-a=atras]');
  if (!(await p.$('#town [data-a=check]'))) no('volver no devuelve al problema que se estaba resolviendo');
  await p.locator('#town [data-a=ficha]').first().tap();
  await check('libro-reto');
  await p.tap('[data-a=atras]');
  if (!(await p.$('#town [data-a=check]'))) no('volver no devuelve al problema que se estaba resolviendo');
  // Se prueban todas las opciones: una tiene que funcionar, y las demás tienen que decir con qué número fallan.
  let bien = false, razones = 0;
  for (let k = 0; k < 12 && !bien; k++) {
    const groups = await p.$$('#town .opts:not(.medir)');
    if (!groups.length) break;
    let n = k;
    for (const g of groups) { const b = await g.$$('button'); await b[n % b.length].tap(); n = Math.floor(n / b.length); }
    await p.tap('[data-a=check]');
    await p.waitForTimeout(60);
    if (await at('!c.lab.open.length')) bien = true;
    else if (/salen |límite|tienen que|se funde/.test(await p.textContent('#t-side'))) razones++;
  }
  if (!bien) no('ninguna opción resuelve el reto');
  if (!razones) no('los fallos no dicen por qué');
  if (await at('c.lots[0].off')) no('resolverlo no arregla la avería');
  await check('ficha');
  await p.tap('.veil [data-a=close]');
  // Las medidas se escriben con el teclado, no se eligen de una lista. Lo que sale mal dice el número de verdad.
  await at("(c.lab.open = [{ trial: 'ohm', seed: 3, tries: 0, tip: false, lot: 0, day: 0 }], t.act('lab', '0'))");
  await check('teclado');
  if (!(await p.$('#town .keys'))) no('no hay con qué escribir el número');
  await p.tap('#town .keys [data-v="9"]');
  if ((await at('t.typed.i')) !== '9') no('no se escribe');
  await p.tap('[data-a=check]');
  const dice = /salen ([\d,]+) A/.exec(await p.textContent('#t-side'));
  if (!dice) no(`no dice qué corriente sale: ${(await p.textContent('#t-side')).slice(0, 120)}`);
  else {
    await p.tap('[data-a=del]');
    for (const ch of dice[1]) await p.tap(`#town .keys [data-a=key][data-v="${ch}"]`);
    await p.tap('[data-a=check]');
    if (await at('c.lab.open.length')) no('con el número que dice el juego, sigue sin valer');
    await check('acertado');
    await p.tap('.veil [data-a=close]');
  }
  // El bucle entero: medir, que falte algo, equivocarse con la cuenta delante, y acertar.
  await at("(c.lots[0].off = true, c.lab.open = [{ trial: 'regulador', seed: 1, tries: 0, tip: false, lot: c.lots[0].id, day: 0 }], t.act('lab', '0'))");
  await check('regulador');
  if (!(await p.$('#town .sheet .piezas .foto'))) no('el problema no enseña la pieza');
  await p.tap('[data-a=check]');
  if (!/Especificación incompleta. Falta: modelo de regulador/.test(await p.textContent('#t-side'))) no('no dice qué falta por especificar');
  if (!(await at('c.lots[0].off'))) no('sin datos, se arregla');
  await check('incompleta');
  for (const k of ['vin', 'vout', 'i', 'amb']) await p.tap(`[data-a=meter][data-v=${k}]`);
  const amp = parseFloat((await p.textContent('[data-a=meter][data-v=i] b')).replace(',', '.')), calor = 7 * amp;
  const escribe = async (k, n) => {
    const e = await p.$(`#town [data-a=type][data-v=${k}]`); if (e) await e.tap();
    for (let i = 0; i < 7; i++) await p.tap('#town .keys [data-a=del]');
    for (const ch of String(Math.round(n * 100) / 100).replace('.', ',')) await p.tap(`#town .keys [data-v="${ch}"]`);
  };
  const monta = async (sa, rth) => {
    await p.tap('[data-a=pin][data-v="mod:0"]'); await p.tap(`[data-a=pin][data-v="sa:${sa}"]`);
    await escribe('i', amp); await escribe('p', calor); await escribe('t', 40 + calor * rth);
    await p.tap('[data-a=check]');
  };
  await monta(0, 50);
  if (!/V × .* A = .* W[^]*°C del aire/.test(await p.textContent('#t-side'))) no('al fallar no enseña la cuenta');
  if (!(await at('c.lots[0].off'))) no('sin disipador, se arregla');
  await check('quemado');
  await monta(4, 9.5);
  if (await at('c.lots[0].off')) no('con el disipador bueno sigue parado');
  if (!/Tu montaje/.test(await p.textContent('.veil'))) no('al acertar no enseña tu montaje');
  await check('salvado');
  await p.tap('.veil [data-a=close]');
  // Un mando con tres números: se escriben, y lo que sale se ve dibujado antes de darlo por bueno.
  await at("(c.lab.open = [{ trial: 'pid', seed: 2, tries: 0, tip: false, lot: 0, day: 0 }], t.act('lab', '0'))");
  await check('mando');
  for (const [k, v] of [['kp', '1'], ['ki', '0'], ['kd', '0']]) {
    await p.tap(`#town [data-a=type][data-v=${k}]`).catch(() => {});
    for (const ch of v) await p.tap(`#town .keys [data-a=key][data-v="${ch}"]`);
  }
  await p.tap('[data-a=check]');
  const dicho = await p.textContent('#t-side');
  if (!/°C|s$|segundo|Se queda corto|Tarda/m.test(dicho)) no(`el mando no dice qué ha pasado: ${dicho.slice(0, 140)}`);
  if (!(await p.$('#town .curva'))) no('no dibuja la respuesta del lazo');
  await check('curva');
  await p.evaluate(() => dique.back());
  await at('(c.lab.open = [])');

  await p.tap('#t-dock [data-v=city]');
  await p.tap('[data-a=panel][data-v=lab]');
  await check('cuaderno');
  // El libro: cada concepto se puede abrir y leer, con su ejemplo resuelto y dónde verlo hecho.
  await p.locator('#town .fichas [data-a=libro]').first().tap();
  await check('tramo');
  if (!(await p.$('#town .fichas [data-a=ficha]')) || !(await p.$('#town .piezas .foto'))) no('el tramo no enseña sus fichas y sus piezas');
  await p.locator('#town [data-a=libro][data-v="p:led"]').tap();
  await check('mesa');
  if (!/14,9 mA/.test(await p.textContent('#town .sheet'))) no('la práctica no dice lo que tiene que marcar');
  await p.tap('[data-a=atras]'); if ((await at('t.panel')) !== 'lab') no('volver cierra el cuaderno');
  await at("t.act('libro', 'e:semis')"); await check('tramo-semis');
  await p.locator('#town .fichas [data-a=ficha]').first().tap();
  await check('libro');
  if (!(await p.$('#town .pasos li'))) no('la ficha no trae su ejemplo resuelto');
  if (!(await p.$('#town .math2'))) no('la ficha no enseña la fórmula');
  if (!(await p.$('[data-a=ver]'))) no('la ficha no dice qué buscar en vídeo');
  await p.tap('[data-a=atras]');
  if ((await at('t.card')) || (await at('t.libro')) !== 'e:semis') no('no se vuelve del libro a su tramo');
  await at("t.act('libro', 't')"); await check('taller');
  // El taller: cada pieza, por fuera y por dentro.
  await p.evaluate(() => { const e = document.querySelector('#town .scroll'); if (e) e.scrollTop = e.scrollHeight; });
  await p.locator('#town .piezas [data-a=pieza]').first().tap();
  await check('pieza');
  const vistas = await p.evaluate(async () => { const l = [...document.querySelectorAll('#town .laminas .foto')]; l.forEach((q) => { q.loading = 'eager'; }); await Promise.all(l.map((q) => q.decode().catch(() => {}))); return l.length > 1 && l.every((q) => q.naturalWidth > 0); });
  if (!vistas) no('las fotos de la pieza no se ven');
  if (!(await p.$('#town .pasos li'))) no('la pieza no cuenta cómo está hecha');
  if (!/Cómo saber si está bien/.test(await p.textContent('#town .sheet'))) no('la pieza no dice cómo probarla');
  await p.evaluate(() => dique.back());
  if ((await at('t.pieza')) || (await at('t.libro')) !== 't') no('atrás no vuelve de la pieza al taller');
  await at("t.act('lab', '-1')");
  await p.tap('[data-a=train]');
  if (!(await at('c.lab.open.length'))) no('no da problemas para practicar');
  await check('practica');
  await p.evaluate(() => dique.back());
  await at('(c.lab.open = [])');

  // Kept, and there again tomorrow.
  await p.evaluate(() => dique.keep()); const box = await p.evaluate(() => window.sent.filter((q) => q.t === 'save').pop()?.s), folk = await at('c.folk.length'); await open(box); if (!new RegExp(`${folk.toLocaleString('es')} vecinos`).test((await p.textContent('.go2')).replace(/\u00a0/g, ' '))) no('no se guarda'); await check('vuelve'); await p.tap('[data-a=play]'); if (await at('t.intro')) no('no sigue');
  await at("(t.full = 'over', c.over = true, t.past = '', t.draw())"); await check('fin'); await p.tap('.veil [data-a=fresh]'); await check('otra'); if ((await p.evaluate(() => dique.back())) !== true || (await p.evaluate(() => dique.back()))) no('atrás en el título no sale');
  // A city made with other rules is kept as it was, said once, and never in the way.
  const old = JSON.stringify({ box: 2, town: '{"v":1,"tick":5}' }); await open(old); if (!/Sigue guardada/.test(await p.textContent('.go2'))) no('no avisa de la ciudad de antes'); await check('antes'); await p.tap('[data-a=play]'); await p.tap('[data-a=begin]'); await p.evaluate(() => dique.keep()); const kept = JSON.parse(await p.evaluate(() => window.sent.filter((q) => q.t === 'save').pop().s)); if (kept.old !== '{"v":1,"tick":5}' || !kept.town) no('se pierde la ciudad de antes'); await c.close();
}
/** What was on the page of that size when it stopped: enough to play it again. */
const left = async (w) => { for (const c of b.contexts()) for (const p of c.pages()) if (p.viewportSize()?.width === w) return p.evaluate(() => { const t = dique.town; return JSON.stringify({ seed: t.c.seed, tick: t.c.tick, tool: t.tool, tray: t.tray, panel: t.panel, full: t.full, draft: !!t.draft, ghost: !!t.ghost }); }).catch(() => ''); return ''; };
const sizes = [[320, 568, 2], [360, 740, 3], [390, 844, 3], [820, 1180, 2]].filter((q) => !process.argv[3] || q[0] === +process.argv[3]); for (let i = 0; i < sizes.length; i += 2) await Promise.all(sizes.slice(i, i + 2).map((z) => play(z).catch(async (e) => bad.push(`${z[0]}: ${await left(z[0])} ${String(e).slice(0, 300)}`)))); await b.close();
console.log(bad.length ? [...new Set(bad)].join('\n') : 'ciudad: todo bien'); process.exit(bad.length ? 1 : 0);
