// Opens the page the way the app does, at four phone sizes, and checks what a finger and an eye need.
// Needs Playwright installed: node test/pantalla.mjs [folder for screenshots]
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
const { chromium } = createRequire(process.env.PLAYWRIGHT_FROM ?? import.meta.url)('playwright');
const page = 'file://' + fileURLToPath(new URL('../../assets/dique/index.html', import.meta.url)), pics = process.argv[2] === '-' ? '' : process.argv[2], bad = [];
// A second argument picks one size: node test/pantalla.mjs - 320
const sizes = [[320, 568, 2], [360, 740, 3], [390, 844, 3], [820, 1180, 2]].filter((q) => !process.argv[3] || q[0] === +process.argv[3]), b = await chromium.launch();
async function run([w, h, d]) {
  const name = `${w}x${h}`, no = (t) => bad.push(`${name}: ${t}`), c = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: d, hasTouch: true, isMobile: true }), p = await c.newPage(); p.setDefaultTimeout(5000);
  p.on('pageerror', (e) => no(String(e))); p.on('request', (r) => { if (!/^(file|data|blob):/.test(r.url())) no(`pide ${r.url()}`); });
  await p.addInitScript(() => { window.sent = []; window.Movil = { postMessage: (t) => window.sent.push(JSON.parse(t)) }; });
  await p.goto(page); await p.waitForTimeout(150);
  const sent = () => p.evaluate(() => window.sent.map((q) => q.t)), check = async (what) => {
    await p.waitForTimeout(230); await p.evaluate(() => document.getAnimations().forEach((a) => a.finish())); if (pics) await p.screenshot({ path: `${pics}/${name}-${what}.png` });
    for (const t of await p.evaluate(() => {
      const l = [], seen = (e) => { const r = e.getBoundingClientRect(); return r.width && r.height && getComputedStyle(e).visibility !== 'hidden'; };
      for (const e of document.querySelectorAll('button,input:not([type=range]),textarea')) if (seen(e)) { const r = e.getBoundingClientRect(); if (r.height < 34 || (r.height < 43.5 && !e.classList.contains('flat')) || r.width < 40) l.push(`toque ${Math.round(r.width)}x${Math.round(r.height)} ${e.dataset.a} ${e.dataset.v ?? ''}`); }
      for (const e of document.querySelectorAll('small,b,em,p,span,button,h2,h3,h4,li')) if (seen(e) && e.textContent.trim() && parseFloat(getComputedStyle(e).fontSize) < 13) l.push(`letra ${getComputedStyle(e).fontSize} ${e.textContent.slice(0, 20)}`);
      for (const q of ['#top', '#bar', '#tip', '#pal', '#side']) { const e = document.querySelector(q), r = e.getBoundingClientRect(); if (r.width && (r.left < -1 || r.right > innerWidth + 1 || r.bottom > innerHeight + 2 || r.top < 0)) l.push(`${q} se sale: ${[r.left, r.top, r.right, r.bottom].map(Math.round)}`); }
      const s = document.querySelector('#side .scroll'); if (s && s.scrollWidth > s.clientWidth + 1) l.push(`panel más ancho que su sitio: ${s.scrollWidth}`);
      const t = document.querySelector('#top').getBoundingClientRect(), r = document.querySelector('#top > div')?.scrollWidth ?? 0; if (r > innerWidth) l.push('la franja no cabe'); for (const e of document.querySelectorAll('.title button,.title h1')) { const q = e.getBoundingClientRect(); if (q.left < 0 || q.right > innerWidth) l.push(`el título se sale: ${e.textContent}`); }
      return l;
    })) no(`${what}: ${t}`);
  };
  if ((await sent())[0] !== 'ready') no('no avisa de que está lista');
  await p.evaluate(() => diqueStart({ save: null, muted: true, top: 30, bottom: 20 })); await p.waitForTimeout(500); await check('hola');
  for (const k of ['games', 'codex']) { await p.tap(`.go [data-v=${k}]`); await check(`titulo-${k}`); await p.evaluate(() => dique.back()); await p.waitForTimeout(60); }
  await p.tap('[data-a=start]'); await check('prologo'); for (let i = 0; i < 4; i++) { await p.tap('[data-a=page]'); await p.waitForTimeout(60); } if (await p.evaluate(() => dique.ui.intro)) no('el prólogo no acaba'); await check('mapa');
  const open = async (k) => { await p.tap('#bar [data-v=city]'); await p.waitForTimeout(80); await p.tap(`#pal [data-v=${k}]`); };
  await p.tap('#bar [data-v=city]'); await check('ciudad'); await p.tap('#bar [data-v=city]'); await p.tap('#bar [data-v=view]'); await check('vista'); await p.tap('#pal [data-a=over][data-v=power]'); await check('capa-luz'); await p.evaluate(() => dique.ui.act('over', 'power'));
  await p.tap('#bar [data-a=fast]'); await p.waitForTimeout(60); if (await p.evaluate(() => dique.ui.speed) !== 2) no('no acelera'); await p.tap('#bar [data-a=speed]'); await p.waitForTimeout(60); if (await p.evaluate(() => dique.ui.speed) !== 0) no('no se para'); await p.tap('#bar [data-a=speed]'); await p.evaluate(() => dique.ui.setSpeed(1));
  // The valley: planting, the company and everything it can do.
  await open('valley'); await check('valle'); await p.tap('#side [data-v=plant]'); await check('plantar'); await p.evaluate(() => { dique.back(); });
  await p.evaluate(() => { const s = dique.ui.s; s.corp = { met: 0, deals: [], sour: 0, miss: 0, offer: s.tick + 3000, asked: false }; s.treasury = 900; dique.ui.act('see', String(s.buildings.find((b) => b.kind === 'platform').id)); }); if (!(await p.evaluate(() => dique.ui.panel === 'corp'))) no('tocar la plataforma no abre Meridiano'); await p.waitForTimeout(700); await check('meridiano'); await p.tap('#side [data-a=hire][data-v=seed]'); if (!(await p.evaluate(() => dique.ui.s.corp.deals.length))) no('no se contrata'); await check('contratada');
  await p.evaluate(() => { dique.ui.act('sold', ''); if (dique.ui.s.treasury > 1500) throw Error('vende sin preguntar'); dique.ui.act('unsold', ''); if (dique.ui.s.corp.offer) throw Error('no contesta'); dique.back(); dique.ui.s.corp = null; });
  await p.evaluate(() => { dique.ui.s.chapter = 1; }); await p.waitForTimeout(450); await check('capitulo'); await p.tap('#tip [data-a=read]'); await p.evaluate(() => { dique.ui.s.chapter = 4; }); await p.waitForTimeout(450); await check('pacto'); await p.tap('#mid [data-a=stay]'); await p.evaluate(() => { dique.ui.s.chapter = 0; dique.ui.read = 0; });
  for (const k of ['economy', 'fleet', 'people', 'laws', 'world', 'codex', 'games', 'lab']) { await open(k); await check(k); if (!(await p.evaluate(() => dique.back()))) no(`atrás no cierra ${k}`); await p.waitForTimeout(60); }
  // A law, from the list to being in force, and the story of an attack.
  await open('laws'); await p.waitForTimeout(120); await p.tap('#side [data-a=law]'); await check('ley'); await p.tap('#side [data-a=propose]'); await check('voto'); if (!(await p.evaluate(() => dique.ui.s.bill))) no('no se vota');
  await p.evaluate(() => { const s = dique.ui.s; s.bill.at = s.tick; }); await p.waitForFunction(() => dique.ui.s.laws.length, null, { timeout: 8000 }).catch(() => no('la ley no sale')); await check('en-vigor');
  await p.evaluate(() => { dique.ui.act('charters', ''); }); await check('quien-decide'); await p.evaluate(() => { const u = dique.ui, q = u.s.laws[0]; if (q) u.act('repeal', q.id); if (u.s.laws.length) throw Error('no se quita'); dique.back(); }); await p.waitForTimeout(80);
  // The city upriver: its panel, a deal, a look at it and back.
  await p.evaluate(() => { const s = dique.ui.s; s.pact.met = s.tick; s.pact.ask = { res: 'water', n: 3, until: s.tick + 900, ev: 0 }; s.archive = ['basin', 'tap']; }); await open('rival'); await check('cabecera'); await p.tap('#side [data-a=agree]'); if (!(await p.evaluate(() => dique.ui.s.pact.deals.length))) no('no se cierra el trato');
  await p.evaluate(() => dique.ui.act('visit', '')); await check('visita'); if (await p.evaluate(() => dique.ui.view === dique.ui.s)) no('no se ve la otra ciudad'); if (!(await p.evaluate(() => dique.back())) || (await p.evaluate(() => dique.ui.visit))) no('atrás no vuelve a casa');
  await p.evaluate(() => { const u = dique.ui; u.act('panel', 'codex'); u.act('note', 'basin'); }); await check('archivo'); await p.evaluate(() => { dique.back(); dique.ui.s.pact.ask = null; }); await p.waitForTimeout(80);
  // Two groups: the notice, the answers and the flag on the map.
  await p.evaluate(() => { const s = dique.ui.s; s.autoWaves = false; s.citizens.forEach((c, i) => { if (i < 18) c.memory = [{ kind: i < 9 ? 'priceShock' : 'blackout', t: s.tick, n: 4 }]; }); }); await p.waitForFunction(() => dique.ui.s.groups.length > 1, null, { timeout: 9000 });
  await p.waitForTimeout(400); await check('aviso'); const over = await p.evaluate(() => { const a = document.querySelector('#tip .card')?.getBoundingClientRect(), l = [...document.querySelectorAll('.toast')].map((q) => q.getBoundingClientRect()); return a && l.some((q) => q.top < a.bottom && q.bottom > a.top); }); if (over) no('una noticia tapa el aviso');
  await p.tap('#tip [data-a=tip]'); await check('grupos'); for (const a of ['yes', 'no']) await p.evaluate((q) => dique.ui.act(q, String(dique.ui.s.groups.find((g) => g.phase === 'ask').id)), a); await check('respuesta');
  if (await p.evaluate(() => dique.ui.s.groups.map((g) => g.phase).sort().join()) !== 'promise,strike') no('las respuestas no llegan'); await p.evaluate(() => dique.back());
  await p.evaluate(() => { const i = dique.ui.s.groups[0].site; dique.ui.go((i % 128) - 4, (i >> 7) - 4); }); await p.waitForTimeout(900);
  const f = await p.evaluate(() => { const [x, y] = dique.r.banner(dique.ui.s, dique.ui.s.groups[0].site); return [x / dique.r.dpr, y / dique.r.dpr]; }); await p.touchscreen.tap(f[0], f[1]); if (!(await p.evaluate(() => dique.ui.panel === 'people'))) no('tocar la bandera no abre el grupo'); await p.evaluate(() => dique.back());
  // The canal: tap a sluice on the map, open all four, see where a surge would reach.
  await p.evaluate(() => { dique.back(); dique.ui.go(64, 49); }); await p.waitForTimeout(900);
  const k = await p.evaluate(() => { for (let i = 0; i < 160; i++) { const x = innerWidth / 2 + ((i % 10) - 5) * 20, y = innerHeight / 2 + ((i / 10 | 0) - 8) * 20, q = dique.r.hit(dique.ui.s, x * dique.r.dpr, y * dique.r.dpr); if (q?.type === 'sluice' && document.elementFromPoint(x, y)?.tagName === 'CANVAS') return [x, y]; } return null; });
  if (!k) return no('no hay compuerta que tocar'); else { await p.touchscreen.tap(k[0], k[1]); if (!(await p.evaluate(() => dique.ui.panel === 'canal'))) no('tocar la compuerta no abre el canal'); }
  await check('canal'); await p.tap('#side [data-a=sluices]'); if (await p.evaluate(() => dique.ui.s.canal.gate.join()) !== '2,2,2,2') no('las cuatro compuertas no se abren'); await check('canal-abierto'); await p.evaluate(() => dique.back());
  // A village: answer its plea, send a barge, and let people in.
  await p.evaluate(() => { const s = dique.ui.s; s.towns[0].ask = { k: 0, got: 6, until: s.tick + 2400, yes: false }; dique.ui.act('see', String(s.towns[0].id)); }); await p.waitForTimeout(80); await check('aldea'); await p.tap('#side [data-a=help]');
  if (!(await p.evaluate(() => dique.ui.s.towns[0].ask.yes && dique.ui.s.barges[0].stops.some((t) => t.dock === dique.ui.s.towns[0].id)))) no('no promete ayuda'); await check('aldea-prometida'); await p.tap('#side [data-a=trade]'); if (await p.evaluate(() => dique.ui.s.barges[0].stops.length) !== 2) no('la barcaza no deja de ir');
  await p.evaluate(() => { const s = dique.ui.s; s.towns[0].ask = null; s.skiffs.push({ id: 99999, x: 95, y: 64, path: [], face: 1, moving: false, town: s.towns[0].id, dock: s.barges[0].stops[1].dock, people: 4, sick: true, from: 'de la fiebre', bag: {}, phase: 'come', until: 0, yes: false }); dique.ui.draw(true); }); await check('huyen'); await p.tap('#side [data-a=admit]'); if (!(await p.evaluate(() => dique.ui.s.skiffs[0].yes))) no('no los acoge'); await p.evaluate(() => { dique.ui.s.skiffs = []; dique.back(); });
  // Raiders: see them, send guards, change your mind and keep everyone in port.
  await p.evaluate(() => { const s = dique.ui.s; dique.ui.act('raid', ''); s.raiders[0].prey = s.towns[0].id; dique.ui.draw(true); }); await p.waitForTimeout(80); await check('saqueadores'); await p.tap('#side [data-a=defend]'); if (!(await p.evaluate(() => dique.ui.s.barges[0].escort > 0 && dique.ui.s.raiders[0].told))) no('no manda escolta'); await check('escolta');
  await p.tap('#side [data-a=harbor]'); if (!(await p.evaluate(() => dique.ui.s.harbor))) no('no vuelven a puerto'); await check('a-puerto');
  await p.evaluate(() => { const s = dique.ui.s; s.raiders = []; s.harbor = false; s.barges[0].escort = 0; if (s.barges[0].stops.length > 2) dique.ui.act('trade', `${s.barges[0].id},${s.towns[0].id}`); dique.back(); });
  // An attack: a pump and some houses fall, the notice puts one back, the panel the other; then the wall is closed again.
  await p.evaluate(() => { const u = dique.ui, s = u.s, l = ['pump', 'habitat'].map((k) => s.buildings.find((q) => q.kind === k && q.tier)); u.act('wave', ''); s.foes = l.map((q, k) => { q.hp = 1; return { id: 9e6 + k, x: q.x - 1, y: q.y, hp: 24, maxHp: 24, profile: 'Swarm', path: [], repath: 1e6, hit: 0, born: s.tick, goal: q.id }; }); }); await p.waitForFunction(() => dique.ui.s.fallen.length > 1, null, { timeout: 4000 }).catch(() => no('nada cae'));
  await p.evaluate(() => { dique.ui.s.foes.forEach((f) => { f.hp = 0; }); }); await p.waitForFunction(() => !dique.ui.s.foes.length); await p.waitForTimeout(80); await p.evaluate(() => { const f = dique.ui.s.fallen[0]; dique.ui.go(f.x + 1, f.y + 1); }); await p.waitForTimeout(900); await check('ruinas-aviso');
  await p.evaluate(() => dique.ui.act('ruin', String(dique.ui.s.fallen[0].id))); await check('ruinas'); const left = await p.evaluate(() => dique.ui.s.fallen.length); await p.tap('#side [data-a=raise]'); if (await p.evaluate(() => dique.ui.s.fallen.length) !== left - 1 || !(await p.evaluate(() => dique.ui.s.buildings.some((q) => q.raised && q.priority === 2)))) no('no se levanta lo primero'); await check('ruinas-obra');
  if (await p.evaluate(() => { const s = dique.ui.s, i = [...s.wall].findIndex((w, k) => w && !s.gate[k]); s.holes.push({ i, tier: s.wall[i], gate: false }); s.wall[i] = 0; s.wallHp[i] = 0; dique.ui.tip = { id: 'holes', order: 'mend', x: 60, y: 60 }; dique.ui.tipDo(); return !s.works.some((w) => w.i === i); })) no('no se cierra el hueco'); await p.evaluate(() => dique.back());
  // A barge: open its round, tap a stop, change what it picks up, take water to the beach.
  await p.evaluate(() => dique.ui.act('barge', String(dique.ui.s.barges[0].id))); await p.waitForTimeout(80); await check('barcaza'); await p.tap('#side [data-a=stop][data-v="0"]'); await check('parada');
  await p.tap('#side [data-a=good][data-v=ore]'); if (await p.evaluate(() => dique.ui.s.barges[0].stops[0].take.includes('ore'))) no('no deja de recoger mineral');
  // A dock on the canal, already built.
  await p.evaluate(() => { const u = dique.ui, s = u.s, n = s.buildings.length, pick = u.pick, panel = u.panel; for (let y = 48; y < 58; y++) for (let x = 68; x < 78; x++) if (s.buildings.length === n) { u.tool = { t: 'build', kind: 'dock' }; u.hover = y * 128 + x; u.use(); } const b = s.buildings.at(-1); if (b.kind === 'dock') { b.tier = 2; b.site = null; } u.tool = { t: 'none' }; u.pick = pick; u.panel = panel; u.draw(true); });
  await p.tap('#side [data-a=addstop]'); if (await p.evaluate(() => dique.ui.s.barges[0].stops.length) !== 3) no('no añade la parada'); await check('tres-paradas'); await p.tap('#side [data-a=unstop]'); if (await p.evaluate(() => dique.ui.s.barges[0].stops.length) !== 2) no('no quita la parada');
  await p.tap('#side [data-a=ferry]'); if (!(await p.evaluate(() => dique.ui.s.barges[0].stops.some((t) => t.take.includes('water'))))) no('no lleva agua'); await check('reparto'); await p.evaluate(() => dique.back());
  await open('zones'); await check('zones'); await p.evaluate(() => dique.back());
  await p.waitForTimeout(80); await p.tap('#bar [data-a=make]'); for (let g = 0; g < 7; g++) { await p.evaluate((q) => dique.ui.act('group', String(q)), g); if (!g || g > 4) await check(`pal${g}`); }
  await p.evaluate(() => dique.ui.act('tool', 'road2')); await check('tool'); await p.evaluate(() => dique.back());
  for (const kind of await p.evaluate(() => [...new Set(dique.ui.s.buildings.map((q) => q.kind))])) { await p.evaluate((k) => dique.ui.act('see', String(dique.ui.s.buildings.find((q) => q.kind === k).id)), kind); if (['pump', 'bakery', 'command'].includes(kind)) await check(kind); }
  await p.evaluate(() => dique.back()); if (await p.evaluate(() => dique.back())) no('atrás no deja salir');
  await p.waitForTimeout(80); await p.tap('#bar [data-v=city]'); await p.waitForTimeout(80); await p.tap('#pal [data-a=exit]'); const l = await p.evaluate(() => window.sent.slice(-2)); if (l[0].t !== 'save' || l[1].t !== 'exit') no('salir no guarda antes');
  const save = l[0].s, tick = JSON.parse(save).tick;
  await p.reload(); await p.waitForTimeout(150); await p.evaluate((s) => diqueStart({ save: s, muted: false, top: 30, bottom: 20 }), save); await p.waitForTimeout(400); await check('vuelta');
  if (await p.evaluate(() => dique.ui.s.tick) > tick + 1) no('la partida corre antes de tocar Jugar'); if (await p.evaluate(() => dique.ui.s.tick) < tick - 1) no('la partida no vuelve donde estaba');
  await p.tap('.go [data-v=games]'); await p.waitForTimeout(80); await p.tap('#side [data-a=new]'); if (await p.evaluate(() => dique.ui.s.tick) < tick - 1) no('borra sin preguntar'); await p.evaluate(() => dique.back()); await p.waitForTimeout(80); await p.tap('.go [data-a=start]'); if (await p.evaluate(() => dique.ui.intro)) no('seguir no entra'); await c.close();
}
for (let i = 0; i < sizes.length; i += 2) await Promise.all(sizes.slice(i, i + 2).map(run)); await b.close();
console.log(bad.length ? [...new Set(bad)].join('\n') : 'pantallas: todo bien'); process.exit(bad.length ? 1 : 0);
