/** Who decides, what each current thinks, and the laws: in force, being voted on and still to be put forward. */
import { DAY } from '../sim/data.ts';
import { NOTES, stories } from '../sim/chronicle.ts';
import { granted, vote } from '../sim/politics.ts';
import { CHARTERS, CURRENTS, HATE, KNOBS, LAWS, LOVE, active, charter, comply, currentOf, lawOf, shares, trust, type Current, type Knob, type Law, type Mods } from '../sim/rules.ts';
import type { State } from '../sim/state.ts';
import { hours } from '../sim/time.ts';
import { bar, button, esc, head, num, part, pct } from './kit.ts';

const low = (t: string) => t[0].toLowerCase() + t.slice(1), and = (l: string[]) => l.join(', ').replace(/, ([^,]*)$/, ' y $1');
/** «Huerto +15 %», in the colour of good or bad news. */
export const chips = (m: Mods, how = 1) => (Object.keys(m) as Knob[]).map((k) => { const v = Math.round((m[k]! - 1) * how * 100), up = KNOBS[k].up; return v ? `<span class="res ${up === null ? '' : v > 0 === up ? 'pos' : 'neg'}">${KNOBS[k].name} ${v > 0 ? '+' : '−'}${Math.abs(v)} %</span>` : ''; }).join('');
const tag = (id: string) => { const c = currentOf(id); return `<span class="res"><i class="dot" style="background:${c.color}"></i>${c.name}</span>`; };
const sides = (l: Law) => { const f = Object.keys(l.likes).filter((k) => l.likes[k] > 0), a = Object.keys(l.likes).filter((k) => l.likes[k] < 0); return (f.length ? `<p>A favor: ${f.map(tag).join('')}</p>` : '') + (a.length ? `<p>En contra: ${a.map(tag).join('')}</p>` : ''); };

function decides(s: State, sure: string): string {
  const now = charter(s), wait = s.settle > s.tick, open = sure === 'charter' || sure.startsWith('to-');
  const card = CHARTERS.filter((c) => c !== now).map((c) => `<div class="opt">${button('charter', sure === `to-${c.id}` ? `Sí, que decida: ${low(c.name)}` : c.name, { v: c.id, kind: sure === `to-${c.id}` ? (c.daily ? 'warn' : 'main') : undefined, off: wait })}<small>${c.text}. Hasta ${c.max} leyes.</small>${Object.keys(c.mods).length ? `<p>${chips(c.mods)}</p>` : ''}<small>${c.cost ? `Cuesta ${c.cost} puntos de apoyo` : 'No cuesta apoyo'}${c.settle ? ` y ${c.settle} h sin poder aprobar nada` : ''}. ${Object.keys(c.sours).length ? `Molesta a ${and(Object.keys(c.sours).map((k) => currentOf(k).name))}` : 'No molesta a nadie'}</small></div>`).join('');
  return part('Quién decide', `<p><b>${now.name}.</b> ${now.text}.</p>${Object.keys(now.mods).length ? `<p>${chips(now.mods)}</p>` : ''}${wait ? `<p class="dim">El cambio se asienta en ${hours((s.settle - s.tick) / DAY)}. Hasta entonces no se aprueba nada.</p>` : ''}${button('charters', open ? 'Dejarlo como está' : 'Cambiar quién decide')}${open ? card : ''}`);
}
function current(s: State, c: Current, share: number): string {
  const v = trust(s, c.id), hot = v <= HATE, good = v >= LOVE;
  return `<div class="cur"><h4><i class="dot" style="background:${c.color}"></i>${c.name} <small>${pct(share)} de la gente</small></h4>${bar('Se fían de ti', v / 100, hot)}<p class="${hot ? 'neg' : good ? 'pos' : 'dim'}">${hot ? c.hate.text : good ? c.love.text : c.text}.</p>${hot || good ? `<p>${chips((hot ? c.hate : c.love).mods)}</p>` : ''}<p class="dim">${c.wish.text}${granted(s, c) ? ': lo tienen' : ''}.</p></div>`;
}
function inForce(s: State, l: Law, part_: Record<string, number>): string {
  const k = comply(s, l, part_);
  return `<div class="opt"><h4>${l.name}</h4>${bar('Se cumple', k, k < 0.6)}<p>${chips(l.mods, k)}</p>${k < 0.6 ? `<p class="neg">${l.loophole}.</p>` : ''}<small>${l.upkeep ? `Cuesta ${l.upkeep} al día. ` : ''}Se cumple más con apoyo y con guardias</small>${button('repeal', 'Quitar la ley', { v: l.id })}</div>`;
}
function offer(s: State, l: Law, open: boolean): string {
  const c = charter(s), v = vote(s, l), full = s.laws.length >= c.max, off = !!s.bill || full || s.settle > s.tick;
  const why = s.bill ? 'Hay otra en votación' : full ? `No caben más de ${c.max}. Quita una antes` : s.settle > s.tick ? 'Aún se asienta el último cambio' : '';
  return `<li><button data-a="law" data-v="${l.id}" aria-expanded="${open}"><span>${l.name}<small>${l.text}</small></span></button>${open ? `<div class="dag"><p>${chips(l.mods)}</p>${sides(l)}${c.votes === 'none' ? '<p class="dim">No se vota: entra en vigor hoy.</p>' : `<p class="${v.yes >= 0.5 ? 'pos' : 'neg'}">Ahora la votaría el ${pct(v.yes)}. ${v.yes >= 0.5 ? 'Saldría' : 'No saldría'}.</p>`}${l.upkeep ? `<p>Cuesta ${l.upkeep} al día.</p>` : ''}${button('propose', c.votes === 'none' ? 'Ordenarla' : 'Proponerla', { v: l.id, kind: 'main', off })}${why ? `<p class="dim">${why}.</p>` : ''}</div>` : ''}</li>`;
}
export function laws(s: State, open: string, sure: string): string {
  const c = charter(s), n = shares(s), left = LAWS.filter((l) => !active(s, l.id) && s.bill?.id !== l.id), groups = [...new Set(LAWS.map((l) => l.group))];
  const b = s.bill && lawOf(s.bill.id), v = b && vote(s, b);
  return head('Leyes', `${c.name} · ${s.laws.length} de ${c.max} en vigor`)
    + (b && v ? part('Se está votando', `<div class="opt"><h4>${b.name}</h4>${bar('Votarían que sí', v.yes, v.yes < 0.5)}<p>Se cierra en ${hours((s.bill!.at - s.tick) / DAY)}. Hace falta la mitad.</p>${v.against.length ? `<p>Dirían que no: ${v.against.map(tag).join('')}</p>` : ''}</div>`) : '')
    + (s.laws.length ? part('En vigor', s.laws.map((l) => inForce(s, lawOf(l.id), n)).join('')) : '')
    + part('Qué puedes proponer', groups.map((g) => { const l = left.filter((q) => q.group === g); return l.length ? `<h4>${g}</h4><ul class="list">${l.map((q) => offer(s, q, open === q.id)).join('')}</ul>` : ''; }).join(''))
    + part('Corrientes <small>lo que piensa cada oficio</small>', CURRENTS.map((q) => current(s, q, n[q.id])).join(''))
    + decides(s, sure);
}

/** The stories of the city, from the first cause to what came of it. */
export function story(s: State, when: (t: number) => string): string {
  const l = stories(s); if (!l.length) return '';
  return part('Por qué ha pasado', l.map((q) => `<ol class="chain">${q.map((e) => `<li><button data-a="spot" data-v="${e.x},${e.y}"><span class="${e.tone === 'bad' ? 'neg' : e.tone === 'good' ? 'pos' : ''}">${esc(e.text)}</span><em>${when(e.t)}</em></button></li>`).join('')}</ol>`).join(''));
}
/** Real things, earned by living through them here. */
export function notes(s: State, open: string): string {
  const l = NOTES.filter((n) => s.notes.includes(n.id)); if (!l.length) return '';
  return part(`Notas de campo <small>${num(l.length)} de ${NOTES.length}</small>`, `<ul class="list">${l.map((n) => `<li><button data-a="note" data-v="${n.id}" aria-expanded="${open === n.id}"><span>${n.title}</span></button>${open === n.id ? `<div class="dag"><p>${n.text}</p></div>` : ''}</li>`).join('')}</ul>`);
}
