/** El cuaderno en pantalla: lo que se ha roto, lo que hay que decidir y lo que ha dicho el solucionador. Aquí no se corrige nada: eso es de `town/lab.ts`. */
import { CARD, CARDS, FIELD, FIELDS, TRIAL, type Case, type Field, type Slot } from '../town/book.ts';
import { caseOf, level, master, options, probe, type Lab, type Mark, type Open } from '../town/lab.ts';
import { type Control } from '../town/control.ts';
import { scheme } from '../render/scheme.ts';
import { NOTE } from '../town/notes.ts';
import { PIEZA, PIEZAS } from '../town/pieces.ts';
import { draw, PIECE } from '../render/piece.ts';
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

/** Una foto con sus números encima, lo que dice cada uno debajo, y de quién es. */
const foto = (q: Foto) => {
  const nums = q.marcas.map(([x, y], i) => `<span class="marca" style="left:${x}%;top:${y}%" aria-hidden="true">${i + 1}</span>`).join('');
  const dice = q.marcas.length ? `<ol class="leyenda">${q.marcas.map(([, , t]) => `<li>${esc(t)}</li>`).join('')}</ol>` : '';
  return `<figure><div class="marco"><img class="foto" alt="${esc(q.pie)}" src="${esc(q.file)}" width="${q.w}" height="${q.h}" loading="lazy">${nums}</div><figcaption>${esc(q.pie)}</figcaption>${dice}${button('origen', `Foto: ${esc(q.autor)}, ${esc(q.lic)}${q.corte ? ', recortada' : ''}. Ver original`, { v: q.de })}</figure>`;
};
/** Cómo se llama una pieza: lo dice ella o, si no, su dibujo. */
const nombre = (id: string) => PIEZA[id].name ?? PIECE[id].name;
/** La cara de la pieza en una lista: su primera foto o, si no hay ninguna, su dibujo. */
const cara = (id: string) => (FOTO[id]?.length ? `<img class="foto" alt="" src="${esc(FOTO[id][0].file)}">` : draw(id, 'real'));

/** La pieza por fuera y por dentro: qué es, para qué sirve y por qué está hecha así. */
export function pieza(id: string): string {
  const d = PIEZA[id];
  const lista = (l: string[]) => `<ol class="pasos">${l.map((q) => `<li>${esc(q)}</li>`).join('')}</ol>`;
  return `${head(nombre(id), 'Del taller')}
${part('', `<div class="laminas">${FOTO[id]?.length ? FOTO[id].map(foto).join('') : `<figure>${draw(id, 'real')}<figcaption>por fuera</figcaption></figure><figure>${draw(id, 'dentro')}<figcaption>por dentro</figcaption></figure>`}</div>`)}
${part('Qué es', `<p>${esc(d.que)}</p>`)}
${part('Para qué sirve', `<p>${esc(d.sirve)}</p>`)}
${part('Cómo está hecha', lista(d.dentro))}
${d.lee?.length ? part('Lo que lleva escrito', lista(d.lee)) : ''}
${part('', `<p class="small">En el valle: ${esc(d.donde)}</p>${d.card ? button('ficha', `El concepto: ${esc(CARD[d.card].name.toLowerCase())}`, { v: d.card }) : ''}${d.card ? button('train', 'Resolver un problema con esto', { v: d.card }) : ''}${d.busca ? button('ver', `Verlo hecho: «${esc(d.busca)}»`, { v: `p:${id}` }) : ''}`)}
${part('', button('lab', 'Volver al cuaderno', { v: '-1' }))}`;
}

/** El taller entero, para mirar piezas sin que nadie te lo pida. */
export const taller = () => part('El taller', `<p class="small">Cada pieza que se toca en el juego, en fotos, por fuera y por dentro.</p><div class="piezas">${PIEZAS.map((id) => `${button('pieza', `${cara(id)}<span>${esc(nombre(id))}</span>`, { v: id })}`).join('')}</div>`);

/** La ficha entera de un concepto: lo que dice, cómo se usa con otros números, y cómo se hace con las manos. */
export function page(card: string): string {
  const d = CARD[card], n = NOTE[card] ?? { ejemplo: [] };
  const lista = (l: string[]) => `<ol class="pasos">${l.map((q) => `<li>${esc(q)}</li>`).join('')}</ol>`;
  return `${head(d.name, `${FIELD[d.field].name}, nivel ${d.lv}`)}
${part('', `<p>${esc(d.law)}.</p><p class="math2">${esc(d.math)}</p><p class="small">${esc(d.why)}.</p>`)}
${n.ejemplo.length ? part('Un ejemplo resuelto', lista(n.ejemplo)) : ''}
${n.monta?.length ? part('Cómo se hace de verdad', lista(n.monta)) : ''}
${(() => { const l = PIEZAS.filter((q) => PIEZA[q].card === card); return l.length ? part('Las piezas', l.map((q) => button('pieza', `${cara(q)}<span>${esc(nombre(q))}</span>`, { v: q })).join('')) : ''; })()}
${part('', button('train', 'Resolver un problema de esto', { v: card }))}
${n.busca ? part('', `${button('ver', `Verlo hecho: «${esc(n.busca)}»`, { v: card })}<p class="small">Sale del juego para buscarlo en vídeo.</p>`) : ''}
${part('', button('lab', 'Volver al cuaderno', { v: '-1' }))}`;
}

/** Las fichas que ya sabes y las que te quedan, campo por campo. */
export function shelf(l: Lab): string {
  const got = CARDS.filter((k) => master(l, k));
  const uno = (f: Field) => {
    const lv = level(l, f);
    const rows = CARDS.filter((k) => CARD[k].field === f && (CARD[k].lv <= lv || master(l, k))).map((k) => {
      const d = CARD[k], n = l.got[k] ?? 0, yes = master(l, d.id);
      return `<li class="${yes ? 'yes' : ''}">${button('ficha', `<div><b>${esc(d.name)}</b><small>${esc(yes ? d.law : d.why)}</small></div><em>${yes ? esc(d.math) : `${n} de 3`}</em>`, { v: k })}</li>`;
    });
    const mios = CARDS.filter((k) => CARD[k].field === f);
    return part(`${FIELD[f].name}: ${got.filter((k) => CARD[k].field === f).length} de ${mios.length}`, `<p class="small">${esc(FIELD[f].text)}. Nivel ${lv}${lv < 3 ? `, y con cuatro fichas más se abre el ${lv + 1}` : ''}.</p><ul class="fichas">${rows.join('')}</ul>`);
  };
  return FIELDS.map(uno).join('');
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
  const plano = cs.ctrl || cs.calc ? '' : scheme(cs.wire(ans));
  return `${head(cs.title, l ? 'Está parado hasta que lo arregles' : `Práctica: ${d.name.toLowerCase()}`)}
${part('', `<p class="small">${esc(FIELD[d.field].name)}, nivel ${d.lv}</p><p>${esc(cs.text)}</p><p class="ask2"><b>${esc(cs.ask)}</b></p>${piezas.length ? `<div class="piezas">${piezas.map((q) => button('pieza', `${cara(q)}<span>${esc(nombre(q))}</span>`, { v: q })).join('')}</div>` : ''}`)}
${medidas}
${cs.hoja ? part('Lo que hay en el almacén', `<ul class="hoja">${cs.hoja.map((q) => `<li>${esc(q)}</li>`).join('')}</ul>`) : ''}
${plano ? part('Lo que estás montando', `${plano}<p class="small">Cambia al elegir las piezas.</p>`) : ''}
${part('', cs.slots.map(row).join(''))}
${mark ? part(mark.status === 'bien' ? 'Funciona' : mark.status === 'falta' ? 'Faltan datos' : 'No sale', `${mark.ctrl ? curve(mark.ctrl, cs.ctrl?.unit ?? '') : ''}<ul class="why ${mark.status}">${mark.why.map((w) => `<li>${esc(w)}</li>`).join('') || '<li>Todo dentro de sus límites</li>'}</ul>${cuenta}${mark.status === 'bien' ? `<p class="small">${esc(d.law)}. <b>${esc(d.math)}</b></p>` : mark.cards.map((k) => button('ficha', `Leer: ${esc(CARD[k].name.toLowerCase())}`, { v: k })).join('')}`) : ''}
${part('', `${button('check', 'Comprobar', { kind: 'main' })}${o.tip ? `<p class="small">${esc(cs.tip)}</p>` : button('tip', 'Dame una pista', {})}${button('ficha', `Cómo se hace esto: ${esc(d.name.toLowerCase())}`, { v: cs.card })}`)}`;
}

/** El cuaderno cuando no hay nada abierto. */
export function lab(c: City): string {
  const l = c.lab, hurt = l.open.filter((o) => o.lot);
  return `${head('Cuaderno', FIELDS.map((f) => `${FIELD[f].name.toLowerCase()}, nivel ${level(l, f)}`).join(' · '))}
${hurt.length ? part('Parado ahora mismo', hurt.map((o) => button('lab', `<b>${esc(caseOf(o).title)}</b><small>${esc(CARD[TRIAL[o.trial].card].name)}</small>`, { v: String(l.open.indexOf(o)), kind: 'main' })).join('')) : part('', '<p>No hay nada roto. Se aprende igual: pide un problema y resuélvelo antes de que haga falta.</p>')}
${part('', button('train', 'Un problema para practicar', hurt.length ? {} : { kind: 'main' }))}
${shelf(l)}
${taller()}`;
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
