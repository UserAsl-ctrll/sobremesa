/** Une las piezas: el bucle, los mandos y las pantallas. Las reglas están en `nucleo/` y el dibujo en `vista/`. */
import { entre01, tira, tope } from './nucleo/azar.ts';
import { CLASES, pega, pilaDe, type Bulto } from './nucleo/carga.ts';
import { corre, cronometra, LISTA, marca, medalla, PRUEBAS, type Carrera, type ClavePrueba } from './nucleo/crono.ts';
import { avanza, cocheEn, MEJORAS0, PASO_FIJO, type Coche, type Mandos, type Mejoras, type Paso } from './nucleo/fisica.ts';
import { CLAVES, enLago, haceMundo, sitioEn, SITIOS, viaCerca, type ClaveSitio } from './nucleo/mundo.ts';
import * as P from './nucleo/partida.ts';
import { capta, EMISORAS, habla, rota } from './nucleo/radio.ts';
import { suceso, type Suceso } from './nucleo/sucesos.ts';
import { TEXTOS } from './nucleo/textos.ts';
import { deCasa, enMovil, pide, type Hola } from './movil.ts';
import { Escena } from './vista/escena.ts';
import type { Cuarto } from './vista/interiores.ts';
import { Sonido } from './vista/sonido.ts';

type Marcas = Partial<Record<ClavePrueba, number>> & { finales?: P.Fin[] };
type Hijo = Node | string | null | false | undefined;
const raiz = document.querySelector('main')!, lienzo = document.querySelector('canvas')!, m = haceMundo(), son = new Sonido();
let e: Escena, p: P.Partida | null = null, marcas: Marcas = {}, carrera: Carrera | null = null, cocheCrono: Coche = cocheEn(0, 0, 0);
let modo: 'titulo' | 'conduce' | 'hoja' | 'crono' = 'titulo', atras: (() => void) | null = null, ultimo: Paso | null = null;
const mandos: Mandos = { volante: 0, gas: 0, freno: 0, mano: false }, QUIETO: Mandos = { volante: 0, gas: 0, freno: 1, mano: false };
const euros = (v: number) => `${Math.round(v)} €`, azarVista = { s: Date.now() | 0 };

/** Un elemento con sus hijos. Todo texto entra como texto. */
function h<K extends keyof HTMLElementTagNameMap>(k: K, a: { c?: string; toca?: () => void; id?: string; no?: boolean; di?: string } = {}, ...hijos: Hijo[]): HTMLElementTagNameMap[K] {
  const o = document.createElement(k); if (a.c) o.className = a.c; if (a.id) o.id = a.id; if (a.di) o.setAttribute('aria-label', a.di); if (a.no) (o as HTMLButtonElement).disabled = true;
  if (a.toca) o.addEventListener('click', () => { son.arranca(); son.toque(); a.toca!(); }); for (const x of hijos) if (x) o.append(x); return o;
}
const boton = (t: string, toca: () => void, c = '', no = false) => h('button', { c: `boton ${c}`, toca, no }, t);
const fila = (t: string, s: string, v: string, toca: () => void, no = false) => h('button', { c: 'fila', toca, no }, h('span', {}, h('b', {}, t), s ? h('small', {}, s) : null), v ? h('strong', {}, v) : null);
const suma = (a: string, b: string) => h('div', { c: 'suma' }, h('span', {}, a), h('b', {}, b));
/** Pone una pantalla. `ancho` es el tanto por ciento que ocupa la escena, a la izquierda; al volante la ocupa toda y los mandos van encima. */
const abre = (o: HTMLElement, ancho: number) => { const c = document.body, vuela = ancho === 100; c.style.setProperty('--ancho', `${ancho}%`); c.style.setProperty('--barra', vuela ? '52px' : '0px'); c.classList.toggle('volando', vuela); raiz.replaceChildren(o); e.tamano(); };
/** El juego va siempre en horizontal. En un móvil de pie que no deja girar, se tumba la página; en un ordenador se encaja en una ventana apaisada. */
let girada = false;
function encaja() {
  const W = innerWidth, H = innerHeight, c = document.body, dedo = matchMedia('(pointer: coarse)').matches; girada = H > W && dedo;
  const w = girada ? H : W, a = girada ? W : Math.min(H, Math.round(W * 0.66)); c.classList.toggle('girada', girada); c.classList.toggle('chica', Math.min(w, a) < 350 || w < 640);
  c.style.width = `${w}px`; c.style.height = `${a}px`; c.style.transformOrigin = '0 0'; c.style.transform = girada ? `translateX(${W}px) rotate(90deg)` : ''; c.style.top = girada ? '0' : `${(H - a) / 2}px`;
}
/** Dónde está el dedo a lo ancho del juego, aunque la página esté tumbada. */
const aLoAncho = (x: PointerEvent) => (girada ? x.clientY : x.clientX);
/** Una hoja de papel: título, contenido, y abajo un botón principal y otro más discreto. */
function hoja(titulo: string, cuerpo: Hijo[], si: [string, () => void, boolean?], no?: [string, () => void], ancho = 42) {
  modo = 'hoja'; pinta = null; suelta(); atras = no ? no[1] : si[1];
  abre(h('section', { c: 'hoja' }, h('div', { c: 'rollo' }, h('h1', {}, titulo), ...cuerpo), h('div', { c: 'pie' }, boton(si[0], si[1], 'rojo', si[2]), no ? h('button', { c: 'otro', toca: no[1] }, no[0]) : null)), ancho);
}
const parr = (t: string) => h('p', { c: 'dicho' }, t);

// ——— Guardar ———
const guarda = () => { if (p && !p.fin) pide({ t: 'save', s: JSON.stringify(p), day: p.dia }); };
const ponMarcas = () => pide({ t: 'marks', s: JSON.stringify(marcas) });

// ——— Portada ———
function titulo() {
  if (p) guarda();
  modo = 'titulo'; pinta = null; carrera = null; e.ponPuertas(null); e.entra(null); e.camara = 'paseo'; e.escarcha = e.parpado = 0; e.salto(); atras = () => pide({ t: 'exit' });
  const hay = p && !p.fin;
  abre(h('section', { c: 'titulo' }, h('h1', {}, 'Cencellada'), h('p', {}, hay ? `Día ${p!.dia}, ${P.reloj(p!.hora)}. Llevas ${euros(p!.dinero)} y debes ${euros(p!.deuda)}.` : 'Niebla que se congela sobre lo que toca. También sobre quien reparte.'),
    boton(hay ? 'Seguir el turno' : 'Empezar el turno', () => (hay ? conduce() : empieza()), 'rojo'), h('div', { c: 'dos' }, boton('Contrarreloj', pruebas), hay ? boton('Empezar de cero', () => hoja('Empezar de cero', [parr(`Se pierde este turno: ${p!.dia} ${p!.dia === 1 ? 'día' : 'días'} y ${euros(p!.dinero)}. Las marcas de contrarreloj se quedan.`)], ['Seguir con el mío', titulo], ['Borrarlo y empezar', empieza])) : enMovil ? boton('Salir', () => pide({ t: 'exit' })) : null)), 48);
}
function empieza() {
  p = P.nueva(m, (Date.now() ^ (Math.random() * 1e9)) | 0); e.salto();
  e.entra('coop'); son.puerta();
  hoja('La Cooperativa', [parr('«La furgoneta la pagas tú, a plazos. La gasolina también. Las cajas, no: esas solo si las pierdes».'), parr(`Debes ${euros(p.deuda)}. Cada noche se cobra una letra de ${euros(P.REGLAS.letra)}. Sin GPS: te dicen por dónde se va y te aprendes el valle.`)], ['Ver los envíos', mostrador]);
}

// ——— Salpicadero ———
let pinta: (() => void) | null = null, dialAbierto = false;
const frase = { texto: '', va: 0, t: 0, quien: '', grave: 1, resta: 0 };
/** Una frase en la pantalla de la radio. Se escribe letra a letra y luego se queda un rato. */
function dice(texto: string, quien = '', grave = 1) { Object.assign(frase, { texto, quien, grave, va: 0, t: 0, resta: 4.5 + texto.length * 0.045 }); }

function salpicadero(accion: () => { t: string; f: () => void } | null, lado: HTMLElement, hora: () => [string, string, string], tocaRadio: (() => void) | null) {
  const quien = h('span'), barras = h('span', { c: 'barras' }, h('i'), h('i'), h('i'), h('i')), texto = h('p'), lcd = h(tocaRadio ? 'button' : 'div', { c: 'lcd', toca: tocaRadio ?? undefined, di: tocaRadio ? 'Radio. Tocar para buscar emisora' : undefined }, h('b', {}, quien, barras), texto);
  const hh = h('b'), eu = h('span'), av = h('em'), accionB = h('button', { c: 'boton mano' });
  const vol = h('div', { c: 'volante', id: 'volante', di: 'Volante: arrastra a los lados' }); vol.innerHTML = '<svg viewBox="-50 -50 100 100" aria-hidden="true"><circle r="38" fill="none" stroke="#3c474a" stroke-width="9"/><path d="M-36 2H36M0 2V38" stroke="#3c474a" stroke-width="8"/><circle r="11" fill="#c4412f"/></svg>';
  const fre = h('div', { c: 'pedal', id: 'freno', di: 'Freno y marcha atrás' }, h('span', {}, 'Freno')), gas = h('div', { c: 'pedal', id: 'gas', di: 'Acelerador' }, h('span', {}, 'Gas')), rueda = vol.firstElementChild as SVGElement;
  let desde: number | null = null;
  vol.onpointerdown = (x) => { vol.setPointerCapture(x.pointerId); desde = aLoAncho(x); son.arranca(); };
  // Zona muerta en el centro y curva suave: cerca del centro se corrige fino; al final, todo.
  vol.onpointermove = (x) => { if (desde === null) return; const d = tope((aLoAncho(x) - desde) / 62, -1, 1), a = Math.max(0, Math.abs(d) - 0.05) / 0.95; mandos.volante = -Math.sign(d) * a ** 1.55; };
  vol.onpointerup = vol.onpointercancel = () => { desde = null; mandos.volante = 0; };
  const pedal = (o: HTMLElement, k: 'gas' | 'freno') => { const pisa = (x: PointerEvent) => { const r = o.getBoundingClientRect(), baja = girada ? (r.right - x.clientX) / r.width : (x.clientY - r.top) / r.height; mandos[k] = 0.45 + 0.55 * entre01(1.25 - baja * 1.25); }; o.onpointerdown = (x) => { o.setPointerCapture(x.pointerId); o.classList.add('si'); pisa(x); son.arranca(); }; o.onpointermove = (x) => { if (o.classList.contains('si')) pisa(x); }; o.onpointerup = o.onpointercancel = () => { o.classList.remove('si'); mandos[k] = 0; }; };
  pedal(fre, 'freno'); pedal(gas, 'gas');
  let haz: { t: string; f: () => void } | null = null;
  accionB.onpointerdown = (x) => { son.arranca(); if (!haz) { mandos.mano = true; accionB.setPointerCapture(x.pointerId); accionB.classList.add('si'); } }; accionB.onpointerup = accionB.onpointercancel = () => { mandos.mano = false; accionB.classList.remove('si'); };
  accionB.addEventListener('click', () => { if (haz) { son.toque(); haz.f(); } });
  const dial = h('div', { c: 'dial', id: 'dial' }), out = h('output'), num = h('input'); Object.assign(num, { type: 'range', min: '87.5', max: '108', step: '0.1' }); num.setAttribute('aria-label', 'Frecuencia'); num.oninput = () => { if (p) p.emisora = +num.value; frase.texto = ''; siguienteRadio = 1.2; }; dial.append(out, num);
  const t = h('section', { c: 'tablero' }, h('div', { c: 'arriba' }, lcd, h('div', { c: 'hora' }, hh, eu, av), lado), vol, h('div', { c: 'pedales' }, accionB, fre, gas), dial);
  pinta = () => {
    haz = dialAbierto ? { t: 'Dejar la radio', f: () => { dialAbierto = false; } } : accion(); accionB.textContent = haz?.t ?? 'Freno de mano'; accionB.classList.toggle('rojo', !!haz); accionB.id = haz ? 'accion' : 'mano';
    vol.hidden = fre.hidden = gas.hidden = dialAbierto; dial.hidden = !dialAbierto; if (dialAbierto && p) { out.textContent = `${p.emisora.toFixed(1).replace('.', ',')} FM`; if (document.activeElement !== num) num.value = String(p.emisora); }
    [hh.textContent, eu.textContent, av.textContent] = hora(); quien.textContent = frase.texto && frase.quien ? frase.quien : p && tocaRadio ? `${p.emisora.toFixed(1).replace('.', ',')} FM` : ''; texto.textContent = frase.texto.slice(0, Math.floor(frase.va)); texto.scrollTop = 1e4;
    const n = tocaRadio && p ? Math.ceil(capta(p, p.emisora).calidad * 4 - 0.15) : 0; barras.hidden = !tocaRadio; [...barras.children].forEach((b, i) => b.classList.toggle('si', i < n)); rueda.style.transform = `rotate(${-mandos.volante * 110}deg)`;
  };
  return t;
}
const suelta = () => { Object.assign(mandos, { volante: 0, gas: 0, freno: 0, mano: false }); };

// ——— Conducir ———
let siguienteRadio = 6;
function conduce(aviso?: string) {
  if (!p) return titulo();
  if (p.fin) return final(p.fin);
  modo = 'conduce'; suelta(); dialAbierto = false; e.entra(null); e.camara = 'sigue'; guarda(); atras = () => { if (dialAbierto) dialAbierto = false; else papeles(); };
  if (aviso) { dice(aviso); siguienteRadio = 14; }
  abre(salpicadero(accionAqui, h('button', { c: 'boton', id: 'papeles', toca: papeles }, 'Papeles'), () => [P.reloj(p!.hora), euros(p!.dinero), p!.gasolina < 6 ? (p!.gasolina <= 0 ? 'Sin gasolina' : 'Reserva') : ''], () => { dialAbierto = !dialAbierto; }), 100);
  pinta?.();
}
const quieta = () => Math.hypot(p!.coche.u, p!.coche.v) < 1.4;
function accionAqui(): { t: string; f: () => void } | null {
  if (!p || !quieta()) return null;
  const c = p.coche, k = sitioEn(c.x, c.z, 17);
  if (p.caidos.some((q) => Math.hypot(q.x - c.x, q.z - c.z) < 7)) return { t: 'Recoger lo que se ha caído', f: () => { const b = P.recoge(p!, c.x, c.z); if (b) son.caja(b.kg); dice(b ? (b.daño > 0.3 ? 'Está golpeado. A ver si no lo miran mucho.' : 'Un poco de nieve. Como nuevo.') : 'No cabe en ningún hueco.'); } };
  if (k) {
    const n = P.paraAqui(p, k).length;
    if (n) return { t: n === 1 ? 'Dejar el bulto' : `Dejar ${n} bultos`, f: () => deja(k) };
    if (k === 'coop') return { t: 'Entrar en la Cooperativa', f: mostrador };
    if (k === 'tienda') return { t: 'Entrar en Casa Remedios', f: tienda };
    if (k === 'casa') return { t: 'Entrar en casa', f: casa };
    if (k === 'refugio') return { t: 'Entrar en el Refugio', f: refugio };
    if (k === 'bunker') return { t: 'Acercarte a la puerta', f: puerta };
    if (k === 'puerto') return { t: 'Mirar la barrera', f: barrera };
  }
  if (enLago(c.x, c.z) && p.cebo > 0) return { t: 'Pescar aquí', f: () => pesca(conduce) };
  if (p.gasolina <= 0) return { t: `Llamar a la grúa (${P.REGLAS.grua} €)`, f: () => { P.garrafa(p!); son.dinero(); dice('Una garrafa y una factura. Quien la trae no habla.'); } };
  return null;
}
function deja(k: ClaveSitio) {
  const r = P.entrega(p!, k)!, nota = TEXTOS.puertas[k][Math.min(2, Math.max(0, Math.floor(p!.total.envios / 5) + (tira(azarVista) < 0.3 ? 1 : 0)))];
  son.caja(30); e.sacude(0.8);
  if (r.paga > 0) setTimeout(() => son.dinero(), 350);
  dice(r.acaba ? `+${r.paga} €${r.tarde ? ', con recorte por llegar tarde' : ''}${r.rotos ? ', y otro por lo roto' : ''}. ${nota}` : 'Dejado. Falta algún bulto de este envío.', SITIOS[k].nombre); siguienteRadio = 13; guarda();
}

// ——— Papeles: lo que llevas, el mapa y los apuros ———
function papeles() {
  const q = P.cogidos(p!);
  hoja('Papeles', [
    q.length ? null : parr('No llevas ningún envío. En la Cooperativa siempre hay.'),
    ...q.map((x) => { const falta = p!.carga.filter((b) => b.pedido === x.id).length; return h('div', { c: 'fila' }, h('span', {}, h('b', {}, SITIOS[x.destino].nombre), h('small', {}, `${falta} de ${x.quedan} en la caja. Antes de las ${P.reloj(x.limite)}${p!.hora > x.limite ? ', y ya es tarde' : ''}.`), h('small', {}, TEXTOS.senas[x.destino])), h('strong', {}, euros(x.paga))); }),
    p!.carga.some((b) => b.clase === 'raro') ? fila('Abrir el paquete sin remite', 'No lo has cargado tú.', '', () => { const t = P.abrePaquete(p!)!; son.raro(); hoja('Paquete sin remite', [parr(t)], ['Guardarlo', () => conduce()]); }) : null,
    fila('Beber café', p!.cafes ? 'Quita sueño y algo de frío.' : 'El termo está vacío. En Casa Remedios hay.', `${p!.cafes}`, () => { P.bebe(p!); conduce('Está frío. Sirve igual.'); }, !p!.cafes),
    fila('Mapa', 'De papel. No dice dónde estás.', '', mapa),
    h('details', {}, h('summary', {}, 'Apuros y ajustes'), h('div', {},
      fila('Sacarla con la pala', `Vuelves a la carretera. Cuesta ${P.REGLAS.rescate} minutos.`, '', () => { P.pala(m, p!); e.salto(); conduce('Media hora de pala. La espalda lo apunta.'); }),
      ...q.map((x) => fila(`Dar por perdido: ${SITIOS[x.destino].nombre}`, `Se descuentan ${P.REGLAS.perdido} € por cada bulto que falte.`, '', () => { const v = P.cierra(p!, x.id); conduce(v >= 0 ? `Envío cerrado: ${v} €.` : 'Envío perdido. Lo descuentan.'); })),
      fila(son.mudo ? 'Encender el sonido' : 'Apagar el sonido', '', '', () => { son.mudo = !son.mudo; pide({ t: 'mute', v: son.mudo }); papeles(); }),
      fila('Dejarlo por ahora', 'Se guarda donde estás.', '', titulo))),
  ], ['Volver al volante', () => conduce()]);
}
function mapa() {
  const l = h('canvas', { c: 'mapa' }), W = 720; l.width = l.height = W; const c = l.getContext('2d')!, f = (v: number) => ((v + 600) / 1200) * W;
  c.lineCap = 'round'; c.strokeStyle = '#8d8068'; c.lineWidth = 7; for (const t of m.tramos) if (!t.pista) { c.beginPath(); t.p.forEach((q, i) => (i ? c.lineTo(f(q.x), f(q.z)) : c.moveTo(f(q.x), f(q.z)))); c.stroke(); }
  c.fillStyle = '#b9c8cc'; c.beginPath(); c.arc(f(-26), f(268), 60, 0, 7); c.fill(); c.fillStyle = '#4a5b60'; c.font = '700 24px "Courier Prime"'; c.textAlign = 'center'; c.fillText('lago', f(-26), f(268) + 8);
  c.font = '700 27px "Courier Prime"'; for (const k of CLAVES) { if (k === 'bunker') continue; const s = SITIOS[k], x = f(s.x), y = f(s.z); c.fillStyle = '#c4412f'; c.beginPath(); c.arc(x, y, 9, 0, 7); c.fill(); const n = s.nombre.replace(/^(La|El) /, ''), w = c.measureText(n).width / 2 + 8, tx = tope(x, w, W - w), ty = y + (k === 'casa' || k === 'puerto' || k === 'tienda' ? 36 : -18); c.fillStyle = '#f6f0e1cc'; c.fillRect(tx - w + 4, ty - 22, w * 2 - 8, 28); c.fillStyle = '#2a2623'; c.fillText(n, tx, ty); }
  // El plano es cuadrado y ocupa el sitio de la escena, de arriba abajo; a la izquierda queda margen para la muesca.
  const c0 = document.body, lado = c0.clientHeight; l.style.width = `${lado}px`;
  hoja('El valle', [parr('El norte está arriba. Lo dibujó alguien que ya no reparte.')], ['Volver al volante', () => conduce()], ['Papeles', papeles], Math.min(57, ((lado + 48) / c0.clientWidth) * 100)); raiz.append(h('div', { c: 'plano' }, l));
}

// ——— La Cooperativa ———
let saludo = '';
function mostrador() {
  if (modo !== 'hoja' || !saludo) { saludo = TEXTOS.mostrador[Math.floor(tira(azarVista) * TEXTOS.mostrador.length)]; }
  e.entra('coop');
  if (P.esNoche(p!) && !p!.pedidos.some((q) => q.noche)) P.ofrece(m, p!, 2);
  else if (p!.pedidos.filter((q) => !q.cogido).length === 0 && P.cogidos(p!).length < 3) { p!.hora += 15; P.ofrece(m, p!, 3); }
  const lista = p!.pedidos.filter((q) => p!.muelle.some((b) => b.pedido === q.id) || !q.cogido), n = P.enMuelle(p!).length, sale = () => { saludo = ''; conduce(primera()); };
  hoja('Envíos', [parr(saludo),
    ...lista.map((q) => { const b = h('button', { c: `fila ${q.cogido ? 'si' : ''}`, toca: () => { P.coge(p!, q.id); mostrador(); } }, h('i', { c: 'casilla' }), h('span', {}, h('b', {}, SITIOS[q.destino].nombre), h('small', {}, `${q.bultos} ${q.bultos === 1 ? 'bulto' : 'bultos'}, ${q.kg} kg. Antes de las ${P.reloj(q.limite)}.${q.noche ? ' Turno de noche.' : ''}`)), h('strong', {}, euros(q.paga))); b.setAttribute('aria-pressed', String(q.cogido)); return b; }),
    p!.deuda > 0 ? fila('Adelantar deuda', `Te quedan ${euros(p!.deuda)}. Sin deuda se abre el Puerto.`, '', () => hoja('Adelantar deuda', [parr(`Debes ${euros(p!.deuda)} y llevas ${euros(p!.dinero)}. Guarda al menos para gasolina.`), ...[50, 100, 200].filter((v) => v < p!.deuda).map((v) => fila(`Pagar ${v} €`, '', '', () => { P.paga(p!, v); son.dinero(); mostrador(); }, p!.dinero < v)), fila('Pagar todo', '', euros(p!.deuda), () => { P.paga(p!, p!.deuda); son.dinero(); mostrador(); }, p!.dinero < p!.deuda)], ['Volver a los envíos', mostrador])) : null,
  ], [n ? `Cargar ${n} ${n === 1 ? 'bulto' : 'bultos'}` : 'Marca algún envío', carga, !n], ['Salir', sale]);
}
const primera = () => (p!.total.envios === 0 && p!.carga.length ? `Volante a la izquierda, pedales a la derecha. ${TEXTOS.senas[p!.pedidos.find((q) => q.id === p!.carga[0].pedido)?.destino ?? 'ochoa']}` : undefined);
let quitando = false, aviso = '';
function carga() {
  e.entra(null); e.camara = 'caja'; if (modo !== 'hoja') e.salto();
  // La furgoneta está en el patio.
  const cola = P.enMuelle(p!), b: Bulto | undefined = cola[0], peso = p!.carga.reduce((s, x) => s + x.kg, 0), arriba = p!.carga.some((x) => x.piso > 0);
  if (!p!.carga.length) quitando = false;
  const casillas = [0, 1, 2, 3, 4, 5].map((i) => { const pila = pilaDe(p!.carga, i), kg = pila.reduce((s, x) => s + x.kg, 0), no = quitando ? !pila.length : !b || !!pega(p!.carga, i, P.pisos(p!)); const o = h('button', { c: no ? 'no' : '', di: `Hueco ${i + 1}: ${pila.length} bultos`, toca: () => {
    if (quitando) { const x = P.descarga(p!, i); aviso = x ? '' : 'Eso no se deja aquí.'; if (x) son.caja(x.kg); } else if (b) { aviso = pega(p!.carga, i, P.pisos(p!)) ?? ''; if (P.carga(p!, b, i)) son.caja(b.kg); else son.mal(); }
    carga();
  } }, pila.length ? `${'▪'.repeat(pila.length)} ${kg} kg` : 'libre'); o.style.gridArea = `${1 + (i % 2)} / ${3 - (i >> 1)}`; return o; });
  const de = b && p!.pedidos.find((q) => q.id === b.pedido), sale = () => { aviso = ''; quitando = false; conduce(primera() ?? (arriba ? 'Llevas cajas en alto. En las curvas lo vas a notar antes tú que ellas.' : undefined)); };
  hoja(quitando ? 'Quitar de la caja' : b ? `${CLASES[b.clase].nombre}, ${b.kg} kg` : 'Todo cargado', [parr(aviso || (quitando ? 'Toca un hueco para bajar lo de arriba.' : b ? `Para ${SITIOS[de!.destino].nombre}. Quedan ${cola.length}. ¿Dónde va?` : `Llevas ${peso} kg. Lo pesado, abajo y contra la cabina, da menos sustos.`)), h('div', { c: 'caja' }, ...casillas, h('div', { c: 'cabina' }, h('span', {}, 'cabina'))),
    p!.carga.length ? h('button', { c: 'otro', toca: () => { quitando = !quitando; aviso = ''; carga(); } }, quitando ? 'Seguir cargando' : 'Quitar algún bulto') : null,
  ], [b ? 'Salir sin el resto' : 'Salir a la carretera', sale], ['Volver al mostrador', () => { aviso = ''; quitando = false; mostrador(); }], 38);
}

// ——— Casa Remedios ———
function tienda() {
  e.entra('tienda'); if (modo === 'conduce') { son.puerta(); saludo = TEXTOS.remedios[Math.min(5, Math.floor(p!.dia / 2) + Math.floor(tira(azarVista) * 3))]; }
  const cerrada = p!.hora >= P.REGLAS.cierraTienda, falta = Math.max(0, P.REGLAS.deposito - p!.gasolina), lleno = Math.min(Math.ceil(falta * P.REGLAS.litro), Math.max(0, p!.dinero)), k = p!;
  if (cerrada) e.entra(null);
  hoja('Casa Remedios', [parr(cerrada ? 'Está cerrado, pero el surtidor funciona. Echas el dinero por la ranura.' : saludo),
    fila('Echar 10 €', `Depósito: ${Math.round(k.gasolina)} de ${P.REGLAS.deposito} litros.`, '10 €', () => { P.reposta(k, 10 / P.REGLAS.litro); son.dinero(); tienda(); }, k.dinero < 10 || falta < 5),
    ...(cerrada ? [] : [k.pescado > 0 ? fila('Vender el pescado', `${k.pescado.toFixed(1).replace('.', ',')} kg, del lago.`, euros(k.pescado * P.REGLAS.pescado), () => { P.vendePescado(k); son.dinero(); tienda(); }) : null,
      ...(Object.keys(P.COSAS) as P.Cosa[]).map((c) => fila(P.COSAS[c].nombre, `${P.COSAS[c].para} Tienes ${c === 'cafe' ? k.cafes : c === 'lena' ? k.lena : k.cebo}.`, euros(P.COSAS[c].precio), () => { P.compra(k, c); son.dinero(); tienda(); }, k.dinero < P.COSAS[c].precio)),
      fila('El taller', 'Ruedas, cinchas, faros. Lo hace en el patio, con guantes.', '', taller)]),
  ], falta < 1 ? ['Salir', () => conduce()] : [`Llenar el depósito, ${euros(lleno)}`, () => { P.reposta(k, 99); son.dinero(); tienda(); }, lleno < 1], falta < 1 ? undefined : ['Salir', () => conduce()]);
}
function taller() {
  hoja('El taller', (Object.keys(P.TALLER) as (keyof Mejoras)[]).map((k) => { const t = P.TALLER[k], n = p!.mejoras[k], v = t.precios[n]; return fila(t.nombre + (n && v ? ', mejores' : ''), v === undefined ? 'Puesto.' : t.para, v === undefined ? '' : euros(v), () => { if (P.mejora(p!, k)) son.golpe(2); taller(); }, v === undefined || p!.dinero < v); }), ['Volver a la tienda', tienda], ['Salir', () => conduce()]);
}

// ——— Tu casa y el Refugio ———
function casa() {
  e.entra('casa'); if (modo === 'conduce') son.puerta(); p!.frio = Math.max(0, p!.frio - 0.4);
  const pronto = p!.hora < 1020;
  hoja('Tu casa', [parr(TEXTOS.casa[p!.dia % 3]), parr(`${P.reloj(p!.hora)}. ${pronto ? 'Es pronto para acostarse. Se puede, pero la letra se cobra igual.' : P.esNoche(p!) ? 'De noche se paga más. También se nota más.' : 'Queda algo de tarde.'}`), suma('Hoy has ganado', euros(p!.hoy.ganado)), suma('Letra de esta noche', p!.deuda > 0 ? euros(Math.min(P.REGLAS.letra, p!.deuda)) : 'nada')], ['Dormir hasta mañana', duerme], ['Volver a salir', () => conduce()]);
}
function duerme() { const antes = p!.dia, r = P.acuesta(m, p!); amanece(antes, r); }
function amanece(dia: number, r: { cuentas: P.Cuentas; letra: boolean }) {
  if (p!.fin) return final(p!.fin);
  const c = r.cuentas, t = P.clima(p!, 500); guarda();
  hoja(`Día ${dia}, cerrado`, [suma('Envíos', `${c.envios}`), suma('Ganado', euros(c.ganado)), suma('Gastado', euros(c.gastado)), c.tarde ? suma('Con retraso', `${c.tarde}`) : null, c.rotos ? suma('Bultos rotos', `${c.rotos}`) : null, suma('Letra', p!.deuda <= 0 ? 'pagado todo' : r.letra ? `−${P.REGLAS.letra} €` : 'sin pagar'), suma('Te queda por pagar', euros(p!.deuda)),
    parr(!r.letra ? 'No había para la letra. Si mañana tampoco, vienen a por la furgoneta.' : p!.deuda <= 0 ? 'No debes nada. El Puerto está al noreste, pasado el Aserradero.' : t.niebla > 0.6 ? 'Amanece con niebla cerrada.' : t.nieve > 0.45 ? 'Amanece nevando.' : 'Amanece claro, para lo que es esto.')], [`Empezar el día ${p!.dia}`, () => conduce()]);
}
function refugio() {
  e.entra('refugio'); if (modo === 'conduce') son.puerta();
  hoja('El Refugio', [parr(TEXTOS.refugio[p!.dia % 3]), fila('Encender fuego', p!.lena ? 'Media hora. Te quitas todo el frío.' : 'No te queda leña. En Casa Remedios hay.', `${p!.lena}`, () => { P.fuego(p!); son.golpe(0.4); refugio(); }, !p!.lena), fila('Pescar', p!.cebo ? 'Por el agujero del hielo. Se vende a peso.' : 'No te queda cebo. En Casa Remedios hay.', `${p!.cebo}`, () => pesca(refugio), !p!.cebo), p!.hora >= 1080 ? fila('Dormir en el banco', 'Gratis. Se duerme regular.', '', () => { const a = p!.dia, r = P.acuesta(m, p!); p!.sueño = 0.25; amanece(a, r); }) : null], ['Volver a la furgoneta', () => conduce()]);
}
let espera = 0;
function pesca(vuelve: () => void) {
  p!.cebo--; p!.hora += 12; p!.frio = Math.min(0.95, p!.frio + 0.04); clearTimeout(espera);
  const sale = () => { clearTimeout(espera); vuelve(); }, acaba = (t: string, s: string) => { clearTimeout(espera); hoja(t, [parr(s), parr(`Llevas ${p!.pescado.toFixed(1).replace('.', ',')} kg de pescado y ${p!.cebo} ${p!.cebo === 1 ? 'cebo' : 'cebos'}.`)], p!.cebo ? ['Echar otra vez', () => pesca(vuelve)] : ['Recoger la caña', sale], p!.cebo ? ['Recoger la caña', sale] : undefined); };
  const pica = () => { son.marca(); pide({ t: 'buzz', v: 60 }); hoja('¡Pica!', [parr('El corcho se ha hundido.')], ['Tirar', () => { const kg = 0.5 + tira(p!.azar) ** 2 * 2.6; p!.pescado += kg; son.caja(8); acaba(`${kg.toFixed(1).replace('.', ',')} kg`, kg > 2 ? 'Grande y viejo. Te mira como si te conociera.' : 'Pequeño, pero cuenta.'); }]); espera = setTimeout(() => { son.mal(); acaba('Se ha ido', 'El anzuelo sube limpio.'); }, 1300) as unknown as number; };
  hoja('El corcho está quieto', [parr('Cuando se hunda, tira. Antes, no.')], ['Tirar', () => { son.mal(); acaba('Demasiado pronto', 'No había nada. Ahora, tampoco.'); }], ['Recoger la caña', sale]);
  espera = setTimeout(pica, 1800 + tira(p!.azar) * 4200) as unknown as number;
}

// ——— La puerta, la barrera y los finales ———
function puerta(puestas: number[] = []) {
  if (p!.abierto) return bunker();
  const oye = p!.oidas.map((o, i) => (o ? p!.codigo[i] : '·')).join(' ');
  hoja('Puerta sin nombre', [parr('Hormigón, nieve y un teclado con luz. Detrás zumba algo.'), h('div', { c: 'cifras' }, [0, 1, 2].map((i) => puestas[i] ?? '_').join('')), h('div', { c: 'teclas' }, ...[1, 2, 3, 4, 5, 6, 7, 8, 9, 0].map((n) => h('button', { toca: () => { const q = [...puestas, n]; if (q.length < 3) return puerta(q); if (q.every((v, i) => v === p!.codigo[i])) { p!.abierto = true; son.puerta(); son.raro(); return bunker(); } son.mal(); puerta(); } }, `${n}`))), p!.oidas.some(Boolean) ? parr(`Lo que has oído en la 103,7: ${oye}`) : parr('Tres cifras. Alguien las tiene que estar diciendo en alguna parte.')], ['Volver a la furgoneta', () => conduce()], undefined);
}
function bunker() { e.entra('bunker'); hoja('Dentro', [parr(TEXTOS.bunker), fila('Sentarte al micrófono', 'Alguien tiene que leer la lista.', '', () => final('relevo')), fila('Bajar la palanca', 'Y que se calle.', '', () => final('silencio'))], ['Salir y cerrar', () => conduce('No has tocado nada. La radio lo sabe.')]); }
function barrera() {
  const libre = p!.deuda <= 0;
  hoja('El Puerto', [parr(libre ? 'La barrera está bajada. En la caseta no hay nadie, pero hay un papel con tu matrícula y un sello: «Pagado».' : `La barrera está bajada. Un papel dice: «Vehículo con deuda pendiente: ${euros(p!.deuda)}». Está plastificado.`), libre ? parr('Si cruzas, no vuelves.') : null], libre ? ['Cruzar', () => final('puerto')] : ['Dar la vuelta', () => conduce()], libre ? ['Dar la vuelta', () => conduce()] : undefined);
}
function final(k: P.Fin) {
  const f = TEXTOS.finales[k], x = p!, vistos = new Set([...(marcas.finales ?? []), k]); x.fin = k; marcas.finales = [...vistos]; ponMarcas(); pide({ t: 'save', s: null, day: x.dia }); son.raro(); if (k !== 'relevo') e.entra(null); e.camara = 'paseo';
  hoja(f.titulo, [parr(f.texto), suma('Días', `${x.dia}`), suma('Envíos', `${x.total.envios}`), suma('Ganado en total', euros(x.total.ganado)), suma('Finales vistos', `${vistos.size} de 4`)], ['Volver al principio', () => { p = null; titulo(); }]);
}

// ——— Contrarreloj ———
const seg = (t: number) => t.toFixed(1).replace('.', ',');
function pruebas() {
  hoja('Contrarreloj', [parr('Pasa entre los banderines. Derrapar con control quita segundos; saltarse una puerta suma dos.'), ...LISTA.map((k) => { const v = marcas[k], q = v === undefined ? null : medalla(k, v); return fila(PRUEBAS[k].nombre, `${PRUEBAS[k].lema} ${v === undefined ? `Bronce en ${PRUEBAS[k].bronce} s.` : `Tu marca: ${seg(v)} s${q ? `, ${q}` : ''}.`}`, '', () => crono(k)); })], ['Volver', titulo]);
}
function crono(k: ClavePrueba) {
  carrera = corre(m, k); const q = carrera.puertas[0], lejos = 16; cocheCrono = cocheEn(q.x - Math.sin(q.giro) * lejos, q.z - Math.cos(q.giro) * lejos, q.giro);
  if (k !== 'lago') { const v = viaCerca(m, cocheCrono.x, cocheCrono.z); cocheCrono.x = v.x; cocheCrono.z = v.z; }
  modo = 'crono'; suelta(); dialAbierto = false; e.entra(null); e.camara = 'sigue'; e.salto(); e.ponPuertas(carrera.puertas); e.enciendePuertas(0); atras = pruebasSale; frase.texto = ''; dice('El reloj empieza en la primera puerta.', PRUEBAS[k].nombre);
  abre(salpicadero(() => null, boton('Dejarlo', pruebasSale), () => [seg(carrera!.t), carrera!.derrape > 0 ? `−${seg(carrera!.derrape)}` : '', `${carrera!.va} de ${carrera!.puertas.length}`], null), 100);
}
const pruebasSale = () => { carrera = null; e.ponPuertas(null); pruebas(); };
function acabaCrono() {
  const k = carrera!, v = Math.round(marca(k) * 10) / 10, antes = marcas[k.clave], mejor = antes === undefined || v < antes, q = medalla(k.clave, v); if (mejor) { marcas[k.clave] = v; ponMarcas(); } son.dinero();
  hoja(q ? `Medalla de ${q}` : 'Llegaste', [suma('Tiempo', `${seg(k.t)} s`), suma('Derrape', `−${seg(k.derrape)} s`), suma('Puertas falladas', `+${k.fallos * 2} s`), suma('Marca', `${seg(v)} s`), parr(mejor ? (antes === undefined ? 'Primera marca.' : `Mejoras en ${seg(antes - v)} s.`) : `Tu mejor marca sigue en ${seg(antes!)} s.`)], ['Otra vez', () => crono(k.clave)], ['Elegir otra', pruebasSale]);
}

// ——— De noche ———
let faros = 0; const rastro: { x: number; z: number; giro: number }[] = [];
function ocurre(k: Suceso) {
  const c = p!.coche, s = Math.sin(c.giro), q = Math.cos(c.giro);
  if (k === 'figura') { const v = viaCerca(m, c.x + s * 46, c.z + q * 46); e.ponFigura(v.x + Math.cos(v.giro) * 5, v.z - Math.sin(v.giro) * 5, Math.atan2(c.x - v.x, c.z - v.z)); }
  if (k === 'faros') faros = 24;
  if (k === 'paquete') { son.caja(60); e.sacude(1); dice('Algo se ha movido en la caja.'); siguienteRadio = 12; }
  if (k === 'lista') { const b = p!.carga[Math.floor(tira(azarVista) * p!.carga.length)]; dice(b ? `…${p!.carga.length} bultos… uno de ${b.kg} kilos… quien conduce no se ha dado cuenta…` : '…caja vacía… quien conduce mira ahora la radio…', '103,7 FM', 0.7); siguienteRadio = 14; }
  if (k === 'apagon') { e.apagon = 11; son.raro(); }
  if (k === 'cartel') e.cartelRaro(c.x + s * 40, c.z + q * 40, c, tira(azarVista) < 0.5 ? ['YA HAS', 'PASADO'] : ['NO ES', 'AQUÍ']);
  if (k === 'silencio') son.quieto = 6;
}
function noche(dt: number) {
  const c = p!.coche, d = e.lejosFigura(c.x, c.z);
  if (d < 21 || (d < 1e6 && d > 110)) { e.quitaFigura(); if (d < 21) son.raro(); }
  if (!rastro.length || Math.hypot(rastro.at(-1)!.x - c.x, rastro.at(-1)!.z - c.z) > 1) { rastro.push({ x: c.x, z: c.z, giro: c.giro }); if (rastro.length > 24) rastro.shift(); }
  faros -= dt; e.ponDetras(faros > 0 && rastro.length > 15 ? rastro[rastro.length - 15] : null);
  const k = Math.hypot(c.u, c.v) > 3 ? suceso(p!, dt) : null; if (k) ocurre(k);
}

// ——— El bucle ———
const teclas = new Set<string>(); let resto = 0, antes = 0, somnolencia = 0, cayendo = 0;
addEventListener('keydown', (x) => { if (x.repeat) return; teclas.add(x.key.toLowerCase()); if (x.key === 'Escape') atras?.(); }); addEventListener('keyup', (x) => teclas.delete(x.key.toLowerCase())); addEventListener('blur', () => { teclas.clear(); suelta(); });
const tecla = (...k: string[]) => k.some((q) => teclas.has(q));
function lee(): Mandos {
  const i = tecla('arrowleft', 'a'), d = tecla('arrowright', 'd');
  return { volante: i || d ? (i ? 0.75 : -0.75) : mandos.volante, gas: tecla('arrowup', 'w') ? 0.9 : mandos.gas, freno: tecla('arrowdown', 's') ? 0.8 : mandos.freno, mano: mandos.mano || tecla(' ') };
}
function mueve(dt: number) {
  const k = lee(), crono = modo === 'crono', c = crono ? cocheCrono : p!.coche, mej = crono ? MEJORAS0 : p!.mejoras, carga = crono ? [] : p!.carga;
  if (dialAbierto) k.volante = 0;
  if (!crono) {
    if (p!.gasolina <= 0) k.gas = 0;
    // Con mucho sueño el volante se va solo; con mucho frío, las manos no llegan.
    if (p!.sueño > 0.7) k.volante = tope(k.volante + Math.sin(performance.now() / 900) * (p!.sueño - 0.7) * 0.9, -1, 1);
    if (p!.frio > 0.65) k.volante *= 1 - (p!.frio - 0.65) * 1.1;
  }
  resto = Math.min(0.1, resto + dt); let golpe = 0; const caen: Bulto[] = [];
  while (resto >= PASO_FIJO) { resto -= PASO_FIJO; ultimo = avanza(m, c, k, carga, mej); golpe = Math.max(golpe, ultimo.choque); caen.push(...ultimo.caen); }
  if (golpe > 1) { son.golpe(golpe); e.sacude(golpe); pide({ t: 'buzz', v: 40 }); }
  if (carga.some((b) => Math.abs(b.suelta) > 0.25)) son.cruje();
  if (crono) {
    const r = cronometra(carrera!, c, ultimo?.deriva ?? 0, dt); if (r) { e.enciendePuertas(carrera!.va); if (r === 'fuera') { son.mal(); dice('Puerta fallada: dos segundos.', PRUEBAS[carrera!.clave].nombre); } else son.marca(); } if (r === 'fin') acabaCrono();
    return k;
  }
  for (const b of caen) { P.cae(p!, b, c.x - Math.sin(c.giro) * 2.4, c.z - Math.cos(c.giro) * 2.4); son.caja(b.kg); son.golpe(2); dice(b.clase === 'fragil' ? 'Eso era lo frágil.' : 'Se ha caído un bulto. Para al lado y recógelo.'); siguienteRadio = 12; }
  const fin = P.pasa(p!, dt, (ultimo?.esfuerzo ?? 0) * (0.6 + (p!.carga.reduce((s, b) => s + b.kg, 0) / 900)));
  if (fin === 'dia') { const d = p!.dia, r = P.acuesta(m, p!, false); amanece(d, r); return k; }
  if (fin === 'cae' && !cayendo) { cayendo = 1; son.raro(); }
  noche(dt); hablaRadio(dt);
  return k;
}
function hablaRadio(dt: number) {
  siguienteRadio -= dt; if (siguienteRadio > 0 || frase.texto) return; siguienteRadio = 7 + tira(azarVista) * 9;
  const { e: em, calidad } = capta(p!, p!.emisora), t = habla(p!, p!.azar); if (t && em) dice(rota(t, calidad, azarVista), `${em.f.toFixed(1).replace('.', ',')} ${em.nombre === '—' ? 'FM' : em.nombre}`, em.clave === 'nadie' ? 0.7 : 1);
}
function escribe(dt: number) {
  if (!frase.texto) return; const n = Math.floor(frase.va); frase.va = Math.min(frase.texto.length, frase.va + dt * 34); frase.t += dt;
  if (Math.floor(frase.va) !== n && Math.floor(frase.va) % 3 === 0 && frase.quien && !frase.texto.startsWith('♪')) son.silaba(frase.grave);
  if (frase.t > frase.resta) frase.texto = '';
}
/** Con sueño los ojos se cierran un momento, cada vez más largo. */
function parpadea(dt: number) { const s = p && modo === 'conduce' ? p.sueño : 0; if (s < 0.62) return 0; somnolencia += dt; const ciclo = 7 - (s - 0.62) * 11, dura = 0.3 + (s - 0.62) * 2.6, t = somnolencia % ciclo; return t < dura ? Math.sin((t / dura) * Math.PI) : 0; }

let pausado = false;
function cuadro(t: number) {
  requestAnimationFrame(cuadro); if (pausado) return;
  const dt = Math.min(0.05, (t - antes) / 1000 || 0.016); antes = t; let k = QUIETO; const anda = modo === 'conduce' || modo === 'crono';
  if (anda && !cayendo) k = mueve(dt); else if (p && modo !== 'crono' && !carrera) { Object.assign(p.coche, { u: 0, v: 0, w: 0 }); if (e.camara === 'caja') ultimo = avanza(m, p.coche, QUIETO, p.carga, p.mejoras, PASO_FIJO); }
  if (cayendo) { cayendo -= dt * 0.45; e.negro = Math.min(1, (1 - cayendo) * 2.2); if (cayendo <= 0) { cayendo = 0; P.desmayo(m, p!); e.salto(); guarda(); if (p!.hora >= P.REGLAS.amanece) { const d = p!.dia; amanece(d, P.acuesta(m, p!, false)); } else conduce('Te despiertas con las manos en el volante. Aquí no es donde estabas.'); } } else e.negro = Math.max(0, e.negro - dt * 0.7);
  // En el final «Silencio» no queda niebla: se ve el valle entero.
  const callado = p?.fin === 'silencio' && !carrera;
  const hora = callado ? 760 : carrera ? (carrera.clave === 'lago' ? 1040 : 640) : p?.hora ?? 1130, clima = callado ? { niebla: -0.6, nieve: 0, viento: 0 } : carrera ? { niebla: 0.12, nieve: 0.15, viento: 0.2 } : p ? P.clima(p, p.hora) : { niebla: 0.3, nieve: 0.5, viento: 0.3 };
  const c = carrera ? cocheCrono : p?.coche ?? portadaCoche, mej = carrera ? MEJORAS0 : p?.mejoras ?? MEJORAS0;
  e.cielo(hora, clima, 1, mej); e.coche(c, carrera ? [] : p?.carga ?? [], mej, k, anda ? ultimo : null, dt); e.caidos(carrera ? [] : p?.caidos ?? []);
  e.escarcha += ((p && modo === 'conduce' ? entre01((p.frio - 0.35) / 0.65) : 0) - e.escarcha) * Math.min(1, dt * 2); e.parpado = parpadea(dt); e.dibuja(dt);
  escribe(dt); pinta?.();
  const cap = p ? capta(p, p.emisora) : { e: null, calidad: 0 };
  son.sigue({ dentro: modo === 'hoja' && e.camara !== 'caja', motor: anda, seca: !!p && !carrera && p.gasolina <= 0, v: Math.abs(c.u), esfuerzo: anda ? ultimo?.esfuerzo ?? 0 : 0, patina: anda ? ultimo?.patina ?? 0 : 0, deriva: anda ? ultimo?.deriva ?? 0 : 0, honda: ultimo?.suelo.tipo === 'honda', viento: clima.viento, radio: modo === 'conduce' ? 1 : 0, calidad: cap.calidad, musica: cap.e?.clave === 'verbena' ? 'verbena' : cap.e?.clave === 'nadie' && cap.calidad > 0.1 ? 'nadie' : null }, dt);
}
const portadaCoche = cocheEn(8, 1, 1.9);

// ——— Arranque ———
let arrancado = false;
async function arranca(x: Hola) {
  if (arrancado) return; arrancado = true;
  son.mudo = !!x.muted; p = P.lee(x.save); try { marcas = JSON.parse(x.marks ?? '{}') ?? {}; } catch { marcas = {}; }
  // Los carteles se pintan con la letra ya cargada.
  await Promise.all([document.fonts.load('900 40px Overpass'), document.fonts.load('700 27px "Courier Prime"')]).catch(() => null);
  e = new Escena(lienzo, m); addEventListener('resize', () => { encaja(); e.tamano(); }); titulo(); requestAnimationFrame(cuadro);
}
document.addEventListener('visibilitychange', () => { pausado = document.hidden; son.pausa(pausado); if (pausado) { suelta(); guarda(); } });
window.cencelladaStart = (x) => void arranca(x);
/** Lo que usan la app (volver atrás y guardar) y las pruebas de pantalla (mirar y colocar la partida). */
window.cencellada = {
  /** Lo que tapan la muesca y los bordes del móvil: izquierda, derecha y abajo. */
  bordes: (iz: number, de: number, ab: number) => { [['--iz', iz], ['--de', de], ['--abajo', ab]].forEach(([k, v]) => document.body.style.setProperty(k as string, `${v}px`)); },
  back: () => { atras?.(); return true; }, keep: () => { guarda(); }, get p() { return p; }, set p(x) { p = x; }, get modo() { return modo; }, get carrera() { return carrera; }, conduce, casa, tienda, refugio, papeles, bunker, puerta, taller, barrera, mostrador, final, mapa, ocurre, mandos, get e() { return e; }, get coche() { return carrera ? cocheCrono : p?.coche; }, emisoras: EMISORAS,
};
encaja();
if (enMovil) pide({ t: 'ready' }); else void arranca(deCasa());
