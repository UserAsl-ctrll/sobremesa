/** El cuaderno en pantalla: lo que se ha roto, lo que hay que decidir y lo que ha dicho el solucionador. Aquí no se corrige nada: eso es de `town/lab.ts`. */
import { CARD, CARDS, FIELD, FIELDS, TRIAL, type Case, type Field, type Slot } from '../town/book.ts';
import { caseOf, level, master, options, probe, type Lab, type Mark, type Open } from '../town/lab.ts';
import { type Control } from '../town/control.ts';
import { scheme } from '../render/scheme.ts';
import { NOTE } from '../town/notes.ts';
import { PIEZA, PIEZAS } from '../town/pieces.ts';
import { draw, PIECE } from '../render/piece.ts';
import { MANO } from '../town/componentes.ts';
import { PRACTICA, PRACTICAS } from '../town/practicas.ts';
import { CAMINO, despues, ETAPA, ETAPAS, etapaDe, sabidas, siguiente } from '../town/ruta.ts';
import { FOTO, type Foto } from '../town/photos.ts';
import { get, type City } from '../town/city.ts';
import { button, esc } from './kit.ts';

const head = (t: string, sub: string) => `<header><div><h2>${esc(t)}</h2><p>${esc(sub)}</p></div>${button('close', '✕', { title: 'Cerrar' })}</header>`;
const part = (title: string, body: string) => `<section>${title ? `<h3>${esc(title)}</h3>` : ''}${body}</section>`;

/** Lo que se teclea se guarda como se escribe, con su coma, y se convierte al mandarlo. */
export const reads = (t: string) => Number((t || '').replace(',', '.'));
export const typedOk = (t: string) => !!t && Number.isFinite(reads(t));

/** El teclado: números de verdad, no un test de cuatro opciones. */
const pad = (s: Slot, now: string) => `<div class="disp"><b>${esc(now || '—')}</b><span>${esc(s.unit)}</span></div>
<div class="keys">${['7', '8', '9', '4', '5', '6', '1', '2', '3', ',', '0'].map((k) => button('key', k, { v: k })).join('')}${button('del', '⌫', { title: 'Borrar' })}</div>`;

/** La respuesta del lazo, dibujada: la raya de lo que se pedía, su margen, y lo que ha hecho de verdad. */
function curve(c: Control, unit: string): string {
  const lo = Math.min(c.set - c.band * 3, ...c.y), hi = Math.max(c.set + c.band * 3, ...c.y), k = hi - lo || 1;
  const at = (v: number) => ((hi - v) / k) * 40;
  const line = c.y.map((v, i) => `${((i / Math.max(1, c.y.length - 1)) * 100).toFixed(2)},${at(v).toFixed(2)}`).join(' ');
  const mando = c.u.map((v, i) => `${((i / Math.max(1, c.u.length - 1)) * 100).toFixed(2)},${(40 - v * 6).toFixed(2)}`).join(' ');
  const mins = Math.round((c.t.at(-1) ?? 0) / 60);
  return `<svg class="curva" viewBox="0 0 100 40" preserveAspectRatio="none" aria-hidden="true">
<rect stroke="none" x="0" y="${at(c.set + c.band).toFixed(2)}" width="100" height="${Math.max(0.6, (c.band * 2 * 40) / k).toFixed(2)}" class="banda"/>
<polyline points="${mando}" class="mando"/><polyline points="${line}" class="dato"/></svg>
<p class="small">De ${String(Math.round(lo * 10) / 10).replace('.', ',')} a ${String(Math.round(hi * 10) / 10).replace('.', ',')} ${esc(unit)} en ${mins} minutos. La franja es lo que se pedía; la línea de abajo, lo que manda a la estufa.</p>`;
}

/** Dónde buscar un concepto en vídeo. No es un enlace guardado, que caduca, sino una búsqueda. */
export const busca = (card: string) => NOTE[card]?.busca ?? '';
/** `p:tornillo` busca lo de una pieza del taller; lo demás, lo de un concepto. */
export const buscaUrl = (k: string) => {
  const q = k.startsWith('p:') ? PIEZA[k.slice(2)]?.busca ?? '' : busca(k);
  return `https://www.youtube.com/results?search_query=${encodeURIComponent(q)}`;
};

const lista = (l: string[]) => `<ol class="pasos">${l.map((q) => `<li>${esc(q)}</li>`).join('')}</ol>`;
const puntos = (l: string[]) => `<ul class="hoja">${l.map((q) => `<li>${esc(q)}</li>`).join('')}</ul>`;
const volver = () => part('', button('atras', 'Volver'));

/** Una foto con sus números encima, lo que dice cada uno debajo, y de quién es. */
const foto = (q: Foto) => {
  const nums = q.marcas.map(([x, y], i) => `<span class="marca" style="left:${x}%;top:${y}%" aria-hidden="true">${i + 1}</span>`).join('');
  const dice = q.marcas.length ? `<ol class="leyenda">${q.marcas.map(([, , t]) => `<li>${esc(t)}</li>`).join('')}</ol>` : '';
  return `<figure><div class="marco"><img class="foto" alt="${esc(q.pie)}" src="${esc(q.file)}" width="${q.w}" height="${q.h}" loading="lazy">${nums}</div><figcaption>${esc(q.pie)}</figcaption>${dice}${button('origen', `Foto: ${esc(q.autor)}, ${esc(q.lic)}${q.corte ? ', recortada' : ''}. Ver original`, { v: q.de })}</figure>`;
};
/** Cómo se llama una pieza: lo dice ella o, si no, su dibujo. */
const nombre = (id: string) => PIEZA[id].name ?? PIECE[id].name;
/** La cara de la pieza en una lista: su primera foto o, si no hay ninguna, su dibujo. */
const cara = (id: string) => (FOTO[id]?.length ? `<img class="foto" alt="" src="${esc(FOTO[id][0].file)}">` : PIECE[id] ? draw(id, 'real') : '');

/** La pieza por fuera y por dentro: qué es, para qué sirve y por qué está hecha así. */
export function pieza(id: string): string {
  const d = PIEZA[id];
  return `${head(nombre(id), 'Del taller')}
${part('', `<div class="laminas">${FOTO[id]?.length ? FOTO[id].map(foto).join('') : !PIECE[id] ? '' : `<figure>${draw(id, 'real')}<figcaption>por fuera</figcaption></figure><figure>${draw(id, 'dentro')}<figcaption>por dentro</figcaption></figure>`}</div>`)}
${part('Qué es', `<p>${esc(d.que)}</p>`)}
${part('Para qué sirve', `<p>${esc(d.sirve)}</p>`)}
${part('Cómo está hecha', lista(d.dentro))}
${d.lee?.length ? part('Lo que lleva escrito', lista(d.lee)) : ''}
${part('Cómo se usa', lista(MANO[id].usa))}
${part('Cómo saber si está bien', lista(MANO[id].prueba))}
${(() => { const l = PRACTICAS.filter((k) => PRACTICA[k].piezas.includes(id)); return l.length ? part('Pruébala en la mesa', l.map((k) => button('libro', esc(PRACTICA[k].name), { v: `p:${k}` })).join('')) : ''; })()}
${part('', `<p class="small">En el valle: ${esc(d.donde)}</p>${d.card ? button('ficha', `El concepto: ${esc(CARD[d.card].name.toLowerCase())}`, { v: d.card }) : ''}${d.card ? button('train', 'Resolver un problema con esto', { v: d.card }) : ''}${d.busca ? button('ver', `Verlo hecho: «${esc(d.busca)}»`, { v: `p:${id}` }) : ''}`)}
${volver()}`;
}

const caras = (l: string[]) => `<div class="piezas">${l.map((id) => button('pieza', `${cara(id)}<span>${esc(nombre(id))}</span>`, { v: id })).join('')}</div>`;
/** El taller entero, para mirar piezas sin que nadie te lo pida. */
const taller = () => `${head('El taller', `${PIEZAS.length} piezas y herramientas, por fuera y por dentro`)}
${ETAPAS.map((k) => part(ETAPA[k].name, caras(ETAPA[k].piezas))).join('')}
${volver()}`;

/** Una práctica: lo que hace falta, los pasos, lo que tiene que marcar el aparato y qué mirar si no sale. */
function practica(k: string): string {
  const d = PRACTICA[k];
  return `${head(d.name, 'Para hacer en tu mesa, con pilas')}
${part('Para qué', `<p>${esc(d.para)}</p>${caras(d.piezas)}`)}
${part('Lo que necesitas', puntos(d.necesitas))}
${part('Paso a paso', lista(d.pasos))}
${part('Lo que tiene que salir', puntos(d.debe))}
${part('Si no sale', puntos(d.falla))}
${volver()}`;
}
/** Un tramo del camino: lo que se aprende, con qué piezas y qué se monta. */
function etapa(l: Lab, k: string): string {
  const d = ETAPA[k], sigue = ETAPAS[ETAPAS.indexOf(k) + 1];
  return `${head(d.name, `${sabidas(l, k)} de ${d.cards.length} aprendidas`)}
${part('', `<p>${esc(d.text)}.</p>`)}
${part('Lo que se aprende', `<ul class="fichas">${d.cards.map((q) => renglon(l, q)).join('')}</ul>`)}
${part('Prácticas con piezas de verdad', d.practicas.map((q) => button('libro', esc(PRACTICA[q].name), { v: `p:${q}` })).join(''))}
${part('Las piezas', caras(d.piezas))}
${part('', `${sigue ? button('libro', `Siguiente tramo: ${esc(ETAPA[sigue].name.toLowerCase())}`, { v: `e:${sigue}` }) : ''}${button('atras', 'Volver')}`)}`;
}
/** Lo que se lee sin que haya nada roto: `t` es el taller, `e:` un tramo del camino y `p:` una práctica. */
export const libro = (l: Lab, v: string) => (v === 't' ? taller() : v.startsWith('p:') && PRACTICA[v.slice(2)] ? practica(v.slice(2)) : etapa(l, ETAPA[v.slice(2)] ? v.slice(2) : ETAPAS[0]));

/** La ficha entera de un concepto: lo que dice, cómo se usa con otros números, y cómo se hace con las manos. */
export function page(card: string): string {
  const d = CARD[card], n = NOTE[card] ?? { ejemplo: [] };
  return `${head(d.name, `${FIELD[d.field].name}, nivel ${d.lv}`)}
${part('', `<p>${esc(d.law)}.</p><p class="math2">${esc(d.math)}</p><p class="small">${esc(d.why)}.</p>`)}
${n.ejemplo.length ? part('Un ejemplo resuelto', lista(n.ejemplo)) : ''}
${n.monta?.length ? part('Cómo se hace de verdad', lista(n.monta)) : ''}
${(() => { const l = PIEZAS.filter((q) => PIEZA[q].card === card); return l.length ? part('Las piezas', caras(l)) : ''; })()}
${part('', `${button('train', 'Resolver un problema de esto', { v: card, kind: 'main' })}${despues(card) ? button('ficha', `Lo siguiente: ${esc(CARD[despues(card)!].name.toLowerCase())}`, { v: despues(card)! }) : ''}`)}
${n.busca ? part('', `${button('ver', `Verlo hecho: «${esc(n.busca)}»`, { v: card })}<p class="small">Sale del juego para buscarlo en vídeo.</p>`) : ''}
${volver()}`;
}

/** Una ficha en una lista: lo que dice si ya la sabes, y para qué sirve si no. */
function renglon(l: Lab, k: string): string {
  const d = CARD[k], yes = master(l, k);
  return `<li class="${yes ? 'yes' : ''}">${button('ficha', `<div><b>${esc(d.name)}</b><small>${esc(yes ? d.law : d.why)}</small></div><em>${yes ? 'Sabida' : `${l.got[k] ?? 0} de 3`}</em>`, { v: k })}</li>`;
}
/** Lo que se puede aprender: la electrónica, por tramos y en orden; lo demás, en su lista. */
export function shelf(l: Lab): string {
  const cuenta = (f: Field) => { const mios = CARDS.filter((k) => CARD[k].field === f); return `${FIELD[f].name}: ${mios.filter((k) => master(l, k)).length} de ${mios.length}`; };
  const tramos = ETAPAS.map((k, i) => `<li class="${sabidas(l, k) === ETAPA[k].cards.length ? 'yes' : ''}">${button('libro', `<div><b>${i + 1}. ${esc(ETAPA[k].name)}</b><small>${esc(ETAPA[k].text)}</small></div><em>${sabidas(l, k)} de ${ETAPA[k].cards.length}</em>`, { v: `e:${k}` })}</li>`).join('');
  return part(cuenta('luz'), `<ul class="fichas">${tramos}</ul>${button('libro', `El taller: ${PIEZAS.length} piezas en fotos`, { v: 't' })}`)
    + FIELDS.filter((f) => f !== 'luz').map((f) => part(cuenta(f), `<ul class="fichas">${CARDS.filter((k) => CARD[k].field === f).map((k) => renglon(l, k)).join('')}</ul>`)).join('');
}

/** Un problema abierto: lo que pasa, lo que se pide y lo que llevas puesto. */
export function job(c: City, o: Open, ans: Record<string, number>, typed: Record<string, string>, typing: string, mark: Mark | null): string {
  const cs: Case = caseOf(o), l = o.lot ? get(c, o.lot) : undefined, d = CARD[cs.card];
  const row = (s: Slot) => {
    const head2 = `<h4>${esc(s.name)}${s.unit ? ` <small>(${esc(s.unit)})</small>` : ''}</h4>${s.help && !mark ? `<p class="small">${esc(s.help)}</p>` : ''}`;
    if (!s.of && !s.free) return `${head2}<div class="opts">${options(s).map((q) => button('pin', esc(q.name), { v: `${s.id}:${q.v}`, on: ans[s.id] === q.v })).join('')}</div>`;
    const now = typed[s.id] ?? '';
    return `${head2}${s.id === typing ? pad(s, now) : `<div class="opts">${button('type', `${esc(now || 'Escribir')} ${esc(now ? s.unit : '')}`.trim(), { v: s.id, on: !!now })}</div>`}`;
  };
  const piezas = cs.piezas ?? PIEZAS.filter((q) => PIEZA[q].card === cs.card).slice(0, 2);
  const cuenta = mark?.pasos.length ? `<h4>La cuenta</h4><ol class="pasos">${mark.pasos.map((q) => `<li>${esc(q)}</li>`).join('')}</ol>` : '';
  // Medir es tocar un punto: hasta que no se toca, el número no está.
  const medidas = cs.mide ? part('Mide antes de decidir', `<div class="opts medir">${cs.mide.puntos.map((q) => button('meter', `<span>${esc(q.name)}</span><b>${o.med?.includes(q.id) ? esc(probe(cs, q.id)) : 'Medir'}</b>`, { v: q.id, on: !!o.med?.includes(q.id) })).join('')}</div>`) : '';
  const visto = !cs.mide || cs.mide.puntos.every((q) => o.med?.includes(q.id)), plano = scheme(cs.wire(ans), visto);
  return `${head(cs.title, l ? 'Está parado hasta que lo arregles' : `Práctica: ${d.name.toLowerCase()}`)}
${part('', `<p class="small">${esc(FIELD[d.field].name)}, nivel ${d.lv}</p><p>${esc(cs.text)}</p><p class="ask2"><b>${esc(cs.ask)}</b></p>${piezas.length ? `<div class="piezas">${piezas.map((q) => button('pieza', `${cara(q)}<span>${esc(nombre(q))}</span>`, { v: q })).join('')}</div>` : ''}`)}
${medidas}
${cs.hoja ? part('Lo que hay en el almacén', `<ul class="hoja">${cs.hoja.map((q) => `<li>${esc(q)}</li>`).join('')}</ul>`) : ''}
${plano ? part('Lo que estás montando', `${plano}${!visto ? '<p class="small">Los valores salen cuando lo hayas medido todo.</p>' : cs.slots.some((s) => !s.of && !s.free) ? '<p class="small">Cambia al elegir las piezas.</p>' : ''}`) : ''}
${part('', cs.slots.map(row).join(''))}
${mark ? part(mark.status === 'bien' ? 'Funciona' : mark.status === 'falta' ? 'Faltan datos' : 'No sale', `${mark.ctrl ? curve(mark.ctrl, cs.ctrl?.unit ?? '') : ''}<ul class="why ${mark.status}">${mark.why.map((w) => `<li>${esc(w)}</li>`).join('') || '<li>Todo dentro de sus límites</li>'}</ul>${cuenta}${mark.status === 'bien' ? `<p class="small">${esc(d.law)}. <b>${esc(d.math)}</b></p>` : mark.cards.map((k) => button('ficha', `Leer: ${esc(CARD[k].name.toLowerCase())}`, { v: k })).join('')}`) : ''}
${part('', `${button('check', 'Comprobar', { kind: 'main' })}${o.tip ? `<p class="small">${esc(cs.tip)}</p>` : button('tip', 'Dame una pista', {})}${button('ficha', `Cómo se hace esto: ${esc(d.name.toLowerCase())}`, { v: cs.card })}`)}`;
}

/** El cuaderno cuando no hay nada abierto. */
export function lab(c: City): string {
  const l = c.lab, hurt = l.open.filter((o) => o.lot), va = siguiente(l);
  return `${head('Cuaderno', FIELDS.map((f) => `${FIELD[f].name.toLowerCase()}, nivel ${level(l, f)}`).join(' · '))}
${hurt.length ? part('Parado ahora mismo', hurt.map((o) => button('lab', `<b>${esc(caseOf(o).title)}</b><small>${esc(CARD[TRIAL[o.trial].card].name)}</small>`, { v: String(l.open.indexOf(o)), kind: 'main' })).join('')) : ''}
${va ? part(va === CAMINO[0] ? 'Empieza por aquí' : 'Sigue por aquí', `<p><b>${esc(CARD[va].name)}</b>. ${esc(CARD[va].why)}.</p>${button('ficha', 'Aprenderlo', { v: va, ...(hurt.length ? {} : { kind: 'main' }) })}${button('train', 'Un problema de lo que toque')}`) : part('', button('train', 'Un problema para practicar', hurt.length ? {} : { kind: 'main' }))}
${shelf(l)}`;
}

/** La ficha que se acaba de aprender, con la cuenta de tu propio montaje. */
export const won = (card: string, pasos: string[] = []) => {
  const d = CARD[card];
  return `<div class="veil"><div class="paper"><h2>${esc(d.name)}</h2>${pasos.length ? '' : `<p>${esc(d.law)}.</p>`}<p class="math">${esc(d.math)}</p>${pasos.length ? `<h3>Tu montaje</h3><ol class="pasos">${pasos.map((q) => `<li>${esc(q)}</li>`).join('')}</ol>` : `<p>${esc(d.why)}.</p>`}${button('close', 'Seguir', { kind: 'main' })}</div></div>`;
};
/** La entrada al cuaderno desde la ficha de la ciudad. */
export const entry = (c: City) => {
  const l = c.lab, hurt = l.open.filter((o) => o.lot).length, got = CARDS.filter((k) => master(l, k)).length;
  return part('Cuaderno', `<p>${hurt ? 'Hay algo parado esperándote.' : `Sabes ${got} ${got === 1 ? 'cosa' : 'cosas'} de ${CARDS.length}.`}</p>${button('panel', hurt ? 'Ver la avería' : 'Abrir el cuaderno', { v: 'lab', kind: hurt ? 'main' : undefined })}`);
};
