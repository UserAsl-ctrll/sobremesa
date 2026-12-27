// El juego de verdad, en un navegador: un envío entero, todas las pantallas a varios tamaños de móvil en horizontal y sus medidas. «dedo» en el tamaño es un móvil de pie que no deja girar: la página se tumba sola. Necesita Playwright.
// FOTOS=carpeta guarda además una foto de cada pantalla.
import { createRequire } from 'node:module';
import { execSync } from 'node:child_process';
const { chromium } = createRequire(`${execSync('npm root -g').toString().trim()}/`)('playwright');
const b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), mal = [], pagina = new URL('../../assets/cencellada/index.html', import.meta.url).href;
const vale = (si, que) => { if (!si) mal.push(que); };
async function abre(w, h, dedo) {
  const g = await b.newPage({ viewport: { width: w, height: h }, hasTouch: !!dedo, isMobile: !!dedo }); g.on('pageerror', (x) => mal.push(`${w}×${h}: ${x.message}`));
  await g.goto(pagina); await g.waitForSelector('.titulo'); return g;
}
/** Letra de 13 y dedo de 44 (11 y 36 en un móvil de 320), nada fuera de la pantalla y nada tapado. */
const mide = (g, nombre) => g.evaluate((nombre) => {
  const tumbada = document.body.classList.contains('girada'), W = tumbada ? innerHeight : innerWidth, H = tumbada ? innerWidth : innerHeight, [l, d] = H < 360 ? [11, 36] : [13, 44], r = [];
  // En la página tumbada se mide como la ve quien gira el móvil.
  const caja = (o) => { const q = o.getBoundingClientRect(); return tumbada ? { left: q.top, right: q.bottom, top: innerWidth - q.right, bottom: innerWidth - q.left, width: q.height, height: q.width } : q; };
  if (W <= H) r.push('no está en horizontal');
  for (const o of document.querySelectorAll('main *')) {
    if (o.closest('.plano')) continue;
    const q = caja(o); if (!q.width || !q.height) continue; const texto = [...o.childNodes].some((n) => n.nodeType === 3 && n.data.trim());
    if (texto && parseFloat(getComputedStyle(o).fontSize) < l) r.push(`letra de ${getComputedStyle(o).fontSize}: ${o.textContent.slice(0, 30)}`);
    if (o.matches('button, summary, input, .volante, .pedal') && (q.width < d - .5 || q.height < d - .5)) r.push(`dedo de ${Math.round(q.width)}×${Math.round(q.height)}: ${o.textContent.slice(0, 30) || o.id}`);
    if (q.left < -1 || q.right > W + 1) r.push(`se sale: ${o.textContent.slice(0, 30)}`);
    if (o.matches('button') && o.scrollHeight > o.clientHeight + 2 && !o.matches('.lcd')) r.push(`no cabe: ${o.textContent.slice(0, 30)}`);
    if (o.matches('.pie .boton, .pie .otro, .tablero button, .titulo .boton') && q.bottom > H + 1) r.push(`por debajo: ${o.textContent.slice(0, 30)}`);
  }
  return r.map((x) => `${nombre} ${W}×${H}: ${x}`);
}, nombre);
async function pantallas(w, h, dedo) {
  const g = await abre(+w, +h, dedo), mira = async (n) => { await g.waitForTimeout(120); mal.push(...await mide(g, n)); if (process.env.FOTOS) await g.screenshot({ path: `${process.env.FOTOS}/${w}_${n}.png` }); }, haz = (x) => g.evaluate(x);
  await mira('portada'); await g.click('text=Contrarreloj'); await mira('pruebas'); await g.click('text=Vuelta al lago'); await mira('crono'); await g.click('text=Dejarlo'); await g.click('text=Volver');
  await g.click('text=Empezar el turno'); await mira('intro'); await g.click('text=Ver los envíos'); await g.click('.fila >> nth=1'); await g.click('.fila >> nth=2'); await mira('envios');
  await g.click('.pie .rojo'); await mira('carga'); await g.click('.caja button >> nth=0'); await mira('carga2'); await g.click('.pie .rojo'); await mira('conduce'); await g.click('.lcd'); await mira('radio');
  for (const k of ['papeles', 'mapa', 'tienda', 'taller', 'casa', 'refugio', 'puerta', 'barrera', 'bunker']) { await haz(`cencellada.p.paquetes = 0; cencellada.${k}()`); await mira(k); }
  await haz('cencellada.casa()'); await g.click('text=Dormir hasta mañana'); await mira('amanece'); for (const f of ['puerto', 'relevo', 'silencio', 'embargo']) { await haz(`cencellada.final('${f}')`); await mira(`final_${f}`); }
  await g.close();
}
async function envio() {
  const g = await abre(740, 360); await g.click('text=Empezar el turno'); await g.click('text=Ver los envíos'); await g.click('text=Casa Ochoa'); await g.click('.pie .rojo');
  await g.click('.caja button >> nth=0'); await g.click('.caja button >> nth=1'); await g.click('text=Salir a la carretera');
  const antes = await g.evaluate('cencellada.coche.x'); const gas = await g.locator('#gas').boundingBox(); await g.mouse.move(gas.x + 20, gas.y + 12); await g.mouse.down(); await g.waitForTimeout(2500);
  const v = await g.evaluate('cencellada.coche.u'); await g.mouse.up(); vale(v > 1, `el gas no empuja: ${v}`); vale(await g.evaluate('cencellada.coche.x') < antes, 'no sale hacia casa');
  const vo = await g.locator('#volante').boundingBox(); await g.mouse.move(vo.x + 60, vo.y + 40); await g.mouse.down(); await g.mouse.move(vo.x + 10, vo.y + 40); vale(await g.evaluate('cencellada.mandos.volante') > 0.3, 'el volante a la izquierda no gira a la izquierda'); await g.mouse.up(); vale(await g.evaluate('cencellada.mandos.volante') === 0, 'el volante no vuelve');
  await g.evaluate(() => Object.assign(cencellada.coche, { x: -452, z: 118, u: 0, v: 0, w: 0 })); await g.click('text=Dejar 2 bultos'); vale(await g.evaluate('cencellada.p.dinero') > 45, 'no se cobra');
  vale(!!(await g.evaluate('cencellada.e.coste.triangulos')), 'no se dibuja'); console.log('triángulos junto a Casa Ochoa:', await g.evaluate('cencellada.e.coste.triangulos'));
  // Atrás, desde el volante, abre los papeles; y desde ahí vuelve. Al recargar, la partida sigue.
  await g.evaluate('cencellada.back()'); vale(await g.isVisible('text=Volver al volante'), 'atrás no abre los papeles'); await g.evaluate('cencellada.back()'); vale(await g.evaluate('cencellada.modo') === 'conduce', 'atrás no vuelve al volante');
  await g.evaluate('cencellada.keep()'); const d = await g.evaluate('cencellada.p.dinero'); await g.reload(); await g.click('text=Seguir el turno'); vale(await g.evaluate('cencellada.p.dinero') === d, 'no se guarda');
  for (const k of ['figura', 'faros', 'paquete', 'lista', 'apagon', 'cartel', 'silencio']) { await g.evaluate(`cencellada.p.hora = 1300; cencellada.ocurre('${k}')`); await g.waitForTimeout(150); }
  await g.evaluate('cencellada.p.sueño = 1'); await g.waitForFunction('cencellada.p.sueño < .6', null, { timeout: 25000 }).catch(() => mal.push('no se desmaya')); await g.close();
}
/** Móvil de pie que no gira: con la página tumbada, los mandos siguen el dedo de quien gira el móvil en la mano. */
async function tumbada() {
  const g = await abre(360, 740, true); await g.click('text=Contrarreloj'); await g.click('text=Vuelta al lago');
  const vo = await g.locator('#volante').boundingBox(), x = vo.x + 60, y = vo.y + 90; await g.mouse.move(x, y); await g.mouse.down(); await g.mouse.move(x, y - 50); vale(await g.evaluate('cencellada.mandos.volante') > 0.3, 'tumbada: el volante no gira a la izquierda'); await g.mouse.up();
  const q = await g.locator('#gas').boundingBox(), pisa = async (px) => { await g.mouse.move(px, q.y + 20); await g.mouse.down(); const v = await g.evaluate('cencellada.mandos.gas'); await g.mouse.up(); return v; };
  vale(await pisa(q.x + q.width - 5) > await pisa(q.x + 5), 'tumbada: arriba del pedal no acelera más que abajo'); await g.close();
}
const o = (process.argv[2] ?? 'envio,tumbada,568x320,740x360,915x412,1280x800,360x740xdedo').split(',');
await Promise.all(o.map((x) => (x === 'envio' ? envio() : x === 'tumbada' ? tumbada() : pantallas(...x.split('x'))).catch((e) => mal.push(`${x}: ${e.message.split('\n').slice(0, 4).join(' ')}`))));
await b.close(); console.log(mal.length ? [...new Set(mal)].join('\n') : 'Todo bien'); process.exit(mal.length ? 1 : 0);
