/** The valley, the people of the world and the book that keeps it all. */
import { DAY, KIND, SEASONS } from '../sim/data.ts';
import { CORES, COPY, cored, CORP, OFFER, SERVICES, angry, bill, cannotCopy, met, priceOf } from '../sim/corp.ts';
import { PLANT } from '../sim/green.ts';
import { known } from '../sim/rival.ts';
import type { State } from '../sim/state.ts';
import { dayOf, hours, seasonOf } from '../sim/time.ts';
import { friend } from '../sim/trade.ts';
import { CHAPTERS, FACTIONS, GOAL, lush, rents, roots, share, yieldOf } from '../sim/valley.ts';
import { bag, bar, button, head, icon, num, part, pct } from './kit.ts';
import { feel } from './rival.ts';
import { bestiary } from './wild.ts';
import { fields } from './soil.ts';
import { archive, notes } from './story.ts';

/** How fast it goes, in words, and what is holding it back. */
const PACE = ['Primavera: es cuando más se extiende', 'Verano: casi no se extiende, y lo recién plantado se quema si está solo', 'Otoño: se extiende bien', 'Invierno: la tierra duerme'];
export function valley(s: State): string {
  const c = CHAPTERS[s.chapter], n = CHAPTERS[s.chapter + 1], hired = share(s, true), slow = [s.tick - s.spill < DAY ? 'El lodo derramado la frena' : '', s.grid.burn > 0 ? 'El humo de los generadores la frena' : '', s.canal.level[1] < 25 ? 'El canal va bajo y no riega' : ''].filter(Boolean), wait = s.works.filter((w) => w.what === 'plant').length;
  return head('El valle', `Capítulo ${s.chapter + 1}: ${c.name}`)
    + `<section><div class="verdant"><b>${pct(s.green)}</b><span>del valle está vivo.<br>El pacto se cumple con el ${pct(GOAL)}</span></div><div class="road" role="img" aria-label="${pct(s.green)} de ${pct(GOAL)}"><i style="width:${Math.min(100, (s.green / GOAL) * 100)}%"></i>${CHAPTERS.slice(1).map((q) => `<em style="left:calc(${(q.at / GOAL) * 100}% - 4px)"></em>`).join('')}</div><p>${c.text}</p>${n ? `<p class="dim">El capítulo ${s.chapter + 2} empieza con el ${pct(n.at)}.</p>` : ''}${hired > 0.001 ? `<p class="neg">Otro ${pct(hired)} creció con semilla de ${CORP.name}: no cuenta mientras no sea vuestra.</p>` : ''}</section>`
    + part('Plantar', `<div class="opt">${button('tool', 'Elegir dónde plantar', { v: 'plant', kind: 'main' })}<small>Cada viaje cubre unas veinte casillas y gasta ${PLANT} de biomasa. Lo hace quien construye${wait ? `. Hay ${wait} ${wait > 1 ? 'viajes' : 'viaje'} pendientes` : ''}</small></div><div class="opt">${button('tend', s.tend ? 'Plantan solos: sí' : 'Plantan solos: no', { on: s.tend })}<small>Si no hay obras ni peligro, salen por su cuenta. Donde eliges tú agarra mejor</small></div>`)
    + fields(s, (b) => { const l = s.buildings.filter((q) => q.kind === b.kind); return `${KIND[b.kind].name} ${l.indexOf(b) + 1}`; })
    + part('Cómo se extiende', `<p>Lo verde contagia a lo que tiene al lado, más deprisa cerca del canal. Lo pisan los intrusos y lo salva una riada.</p><p>${PACE[seasonOf(s)]}.</p>${slow.map((t) => `<p class="neg">${t}.</p>`).join('')}`)
    + part('Qué os devuelve', `<ul class="list"><li class="flat"><span>Biomasa del campo cada mañana</span><b>+${num(yieldOf(s))}</b></li><li class="flat"><span>Las riadas bajan</span><b>−${pct(1 - roots(s))}</b></li><li class="flat"><span>Sequía del verano</span><b>−${pct(lush(s) / 2)}</b></li></ul>`);
}

/** Everyone there is, what they live off and how things stand. */
export function world(s: State): string {
  const how = (id: string): [string, string, string] => {
    if (id === 'dique') return ['panel', 'people', `${s.citizens.length} personas`];
    if (id === 'rival') return known(s) ? ['panel', 'rival', s.pact!.gone ? 'Nadie contesta' : feel(s.pact!.trust).split(':')[0]] : ['', '', 'Aún no los conocéis'];
    if (id === 'corp') return ['panel', 'corp', !met(s) ? 'Se ven luces. No contestan' : angry(s) ? 'No os hablan' : s.corp!.offer ? 'Quieren comprar el valle' : s.corp!.deals.length ? `Os cobra ${bill(s)} al día` : 'Esperan que llaméis'];
    const t = s.towns.find((q) => q.kind === id); return t ? ['see', String(t.id), t.ask ? 'Piden ayuda' : friend(t) ? 'Amigos' : t.traded ? 'Hacéis trueque' : 'Aún no hay trato'] : ['', '', 'Nadie contesta'];
  };
  return head('El mundo', 'Quién queda y de qué vive cada uno') + `<section>${FACTIONS.map((f) => { const [a, v, t] = how(f.id); return `<button class="who" style="--tone:${f.color}" ${a ? `data-a="${a}" data-v="${v}"` : 'disabled'}><i class="tag">${icon(f.id)}</i><span><b>${f.name}</b><small>${f.trade}</small></span><em>${t}</em></button>`; }).join('')}</section>`;
}
export function corp(s: State): string {
  const c = s.corp; if (!c) return head(CORP.name, KIND.platform.text) + part('Nadie contesta', '<p>Hay luces en todas las plantas y ninguna ventana. De vez en cuando sale un dron, da una vuelta por el valle y vuelve.</p><p class="dim">Llamarán cuando tengáis algo que les interese.</p>');
  const mad = angry(s), due = bill(s), no = cannotCopy(s);
  return head(CORP.name, mad ? `No os venden nada en ${hours((c.sour - s.tick) / DAY)}` : due ? `Os cobra ${due} cada mañana` : 'La tecnología, a cuota') + `<section><p>${CORP.text}</p></section>`
    + (c.offer ? part('Quieren el valle', `<p>Pagan ${OFFER} ahora mismo. A cambio, todo el verde de fuera del muro pasa a ser suyo: deja de contar para el pacto y empezáis a pagar la semilla.</p><p class="dim">Esperan ${hours((c.offer - s.tick) / DAY)}.</p><div class="row">${button('unsold', 'No se vende', { kind: 'main' })}${button('sold', `Vender por ${OFFER}`, { kind: 'warn' })}</div>`) : '')
    + part('Lo que alquilan', SERVICES.map((q) => { const on = rents(s, q.id), own = q.id === 'seed' && s.free; return `<div class="serve ${on ? 'mine' : ''}"><h4>${q.name}<span>${own ? 'Ya no hace falta' : `${priceOf(s, q.id)} al día`}</span></h4><p>${q.text}.</p><p class="dim">${q.catch}.</p>${own ? '' : button(on ? 'unhire' : 'hire', on ? 'Dejar de pagar' : 'Contratar', { v: q.id, off: !on && (mad || s.treasury < priceOf(s, q.id)) })}</div>`; }).join('') + `<p class="dim">Cada día sube un 3 %. Si faltas dos mañanas, lo cortan todo. En la caja hay ${num(s.treasury)}.</p>`)
    + part('Hacerla vuestra', s.free ? '<p class="pos">La semilla es vuestra. Se extiende un 25 % más deprisa y nadie os la puede quitar.</p>' : `<p>Con ayuda de quien aún sabe, o con tres núcleos de sifón, se puede copiar su semilla. Todo lo suyo pasa a ser vuestro, se extiende un 25 % más deprisa, y ${CORP.name} no os lo perdona en doce días.</p><p>${bag(cored(s) ? { cores: CORES } : COPY)}</p><div class="opt">${button('copyseed', 'Copiar la semilla', { off: !!no, kind: no ? undefined : 'main' })}<small>${no || (cored(s) ? `Con ${CORES} núcleos de sifón no hace falta nadie más` : 'Tenéis todo lo que hace falta')}</small></div>`);
}

/** The book: the way here, everyone in it, what was found written, and what is really known. */
export const codex = (s: State, fact: string): string => head('Códice', `Día ${dayOf(s)} · ${SEASONS[seasonOf(s)].name.toLowerCase()}`)
  + `<section><p class="lead">La humanidad no desapareció porque el planeta se volviera inhabitable. Desapareció porque destruyó lo que le permitía vivir en él.</p></section>`
  + part('El camino', `<ul class="leafs">${CHAPTERS.map((c, i) => `<li class="${i < s.chapter ? 'was' : i === s.chapter ? 'now' : ''}"><b>${i + 1}. ${i > s.chapter + 1 ? '…' : c.name}</b>${i <= s.chapter ? c.text : i === s.chapter + 1 ? `Empieza cuando el ${pct(c.at)} del valle esté vivo` : ''}</li>`).join('')}</ul>`)
  + part('Quién es quién', `<ul class="list">${FACTIONS.map((f) => `<li><button data-a="note" data-v="f-${f.id}" aria-expanded="${fact === `f-${f.id}`}"><i class="dot" style="background:${f.color}"></i><span>${f.name}</span><em>${f.trade}</em></button>${fact === `f-${f.id}` ? `<div class="dag"><p>${f.text}</p></div>` : ''}</li>`).join('')}</ul>`)
  + bestiary(s, fact)
  + (archive(s, fact) || part('El archivo', '<p class="dim">Lo que quedó escrito del mundo de antes. Aparece cuando algo parecido vuelve a pasar.</p>')) + notes(s, fact);
