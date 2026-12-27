/** El cuaderno en pantalla: lo que se ha roto, lo que hay que decidir y lo que ha dicho el solucionador. Aquí no se corrige nada: eso es de `town/lab.ts`. */
import { CARD, CARDS, TRIAL, type Case, type Slot } from '../town/book.ts';
import { CARDS as ALL } from '../town/book.ts';
import { caseOf, level, master, options, type Lab, type Mark, type Open } from '../town/lab.ts';
import { get, type City } from '../town/city.ts';
import { button, esc } from './kit.ts';

const head = (t: string, sub: string) => `<header><div><h2>${esc(t)}</h2><p>${esc(sub)}</p></div>${button('close', '✕', { title: 'Cerrar' })}</header>`;
const part = (title: string, body: string) => `<section>${title ? `<h3>${esc(title)}</h3>` : ''}${body}</section>`;
const num = (v: number) => String(v).replace('.', ',');

/** Las fichas que ya sabes y las que te quedan. */
export function shelf(l: Lab): string {
  const lv = level(l), got = CARDS.filter((k) => master(l, k));
  const rows = ALL.filter((k) => CARD[k].lv <= lv || master(l, k)).map((k) => {
    const d = CARD[k], n = l.got[k] ?? 0, yes = master(l, d.id);
    return `<li class="${yes ? 'yes' : ''}"><div><b>${esc(d.name)}</b><small>${esc(yes ? d.law : d.why)}</small></div><em>${yes ? esc(d.math) : `${n} de 3`}</em></li>`;
  });
  return part(`Lo que sabes: ${got.length} de ${ALL.length}`, `<ul class="fichas">${rows.join('')}</ul>${lv === 0 ? '<p class="small">Con cuatro fichas del nivel 0 se abre el nivel 1.</p>' : ''}`);
}

/** Un problema abierto: lo que pasa, lo que se pide y lo que has elegido. */
export function job(c: City, o: Open, ans: Record<string, number>, mark: Mark | null): string {
  const cs: Case = caseOf(o), l = o.lot ? get(c, o.lot) : undefined, d = CARD[cs.card];
  const row = (s: Slot) => {
    const l2 = options(cs, s, ans);
    return `<h4>${esc(s.name)}${s.unit ? ` <small>(${esc(s.unit)})</small>` : ''}</h4>${s.help && !mark ? `<p class="small">${esc(s.help)}</p>` : ''}<div class="opts">${l2
      .map((q) => button('pin', `${esc(q.name)}`, { v: `${s.id}:${q.v}`, on: ans[s.id] === q.v }))
      .join('')}</div>`;
  };
  const said = cs.slots.every((s) => Number.isFinite(ans[s.id]));
  return `${head(cs.title, l ? 'Está parado hasta que lo arregles' : `Práctica: ${d.name.toLowerCase()}`)}
${part('', `<p>${esc(cs.text)}</p><p class="ask2"><b>${esc(cs.ask)}</b></p>`)}
${part('', cs.slots.map(row).join(''))}
${mark ? part(mark.status === 'bien' ? 'Funciona' : mark.status === 'falta' ? 'Faltan datos' : 'No sale', `<ul class="why ${mark.status}">${mark.why.map((w) => `<li>${esc(w)}</li>`).join('') || '<li>Todo dentro de sus límites</li>'}</ul>${mark.status === 'bien' ? `<p class="small">${esc(d.law)}. <b>${esc(d.math)}</b></p>` : ''}`) : ''}
${part('', `${button('check', said ? 'Comprobar' : 'Faltan datos por elegir', { kind: 'main', off: !said })}${o.tip ? `<p class="small">${esc(cs.tip)}</p>` : button('tip', 'Dame una pista', {})}`)}`;
}

/** El cuaderno cuando no hay nada abierto. */
export function lab(c: City): string {
  const l = c.lab, hurt = l.open.filter((o) => o.lot);
  return `${head('Cuaderno', `Electricidad, nivel ${level(l)}`)}
${hurt.length ? part('Parado ahora mismo', hurt.map((o) => `${button('lab', `<b>${esc(caseOf(o).title)}</b><small>${esc(TRIAL[o.trial].card === 'cable' ? 'Toca arreglarlo' : CARD[TRIAL[o.trial].card].name)}</small>`, { v: String(l.open.indexOf(o)), kind: 'main' })}`).join('')) : part('', '<p>No hay nada roto. Se aprende igual: pide un problema y resuélvelo antes de que haga falta.</p>')}
${part('', button('train', 'Un problema para practicar', hurt.length ? {} : { kind: 'main' }))}
${shelf(l)}`;
}

/** La ficha que se acaba de aprender. */
export const won = (card: string) => {
  const d = CARD[card];
  return `<div class="veil"><div class="paper"><h2>${esc(d.name)}</h2><p>${esc(d.law)}.</p><p class="math">${esc(d.math)}</p><p>${esc(d.why)}.</p>${button('close', 'Seguir', { kind: 'main' })}</div></div>`;
};
/** La entrada al cuaderno desde la ficha de la ciudad. */
export const entry = (c: City) => {
  const l = c.lab, hurt = l.open.filter((o) => o.lot).length, got = CARDS.filter((k) => master(l, k)).length;
  return part('Cuaderno', `<p>${hurt ? 'Hay algo parado esperándote.' : `Sabes ${got} ${got === 1 ? 'cosa' : 'cosas'} de ${ALL.length}.`}</p>${button('panel', hurt ? 'Ver la avería' : 'Abrir el cuaderno', { v: 'lab', kind: hurt ? 'main' : undefined })}`);
};
export const num2 = num;
