/** What this place does not forget: the list, each one by itself, and what can still be done about it. */
import { CAUSES, DAY } from '../sim/data.ts';
import { STONE, STRONG, SEAM, cannotHonour, cannotStrengthen, fame, left, scars, seam, strongCost, weighs } from '../sim/scars.ts';
import { type Building, type Scar, type State } from '../sim/state.ts';
import { hours } from '../sim/time.ts';
import { TINT } from '../render/scars.ts';
import { up } from '../sim/tales.ts';
import { bag, button, esc, head, part, pct } from './kit.ts';
import { attacks, longest } from './tales.ts';

const ago = (s: State, t: number) => { const d = (s.tick - t) / DAY; return d < 0.04 ? 'ahora' : `hace ${hours(d)}`; };
const more = Math.round((STRONG - 1) * 100), less = Math.round((1 - SEAM) * 100);
/** Where it stands today, in four or five words. */
function state(q: Scar): string {
  if (q.kind === 'held') return 'El muro no cayó';
  if (q.kind === 'breach') return q.done ? 'Reforzada' : 'Remendada de mala manera';
  return `${q.n} muertos ${CAUSES[q.cause!]}${q.done === 'stone' ? '. Tienen su recuerdo' : q.done === 'buried' ? '. Se pasó página' : ''}`;
}
const row = (s: State, q: Scar) => `<li><button data-a="scar" data-v="${q.id}"><i class="dot" style="background:${TINT[q.kind]}"></i><span>${esc(q.name)}<small>${state(q)}</small></span><em>${ago(s, q.t)}</em></button></li>`;

export function memory(s: State): string {
  const l = scars(s), ask = l.filter((q) => q.kind === 'dead' && !q.done), rest = l.filter((q) => !ask.includes(q));
  return head('Memoria', 'Lo que este sitio no olvida')
    + (l.length || s.tales.length ? '' : '<p class="lead">Todavía no hay nada que recordar.</p><p class="dim">Cada muro que caiga y cada calle que pierda a mucha gente se quedará aquí, con su nombre.</p>')
    + (ask.length ? part('Esperan un gesto', `<ul class="list">${ask.map((q) => row(s, q)).join('')}</ul>`) : '')
    + attacks(s)
    + (rest.length ? part('Lo que quedó', `<ul class="list">${rest.map((q) => row(s, q)).join('')}</ul>`) : '')
    + (l.length || s.tales.some((t) => up(s, t)) ? `<section>${button('over', 'Ver los nombres en el mapa', { v: 'memory' })}</section>` : '');
}
/** One of them: what happened, what it does today and what can be done. */
export function scar(s: State, q: Scar, sure: string): string {
  const w = weighs(s, q), days = left(s, q) > 2 ? Math.round(left(s, q)) : left(s, q), top = head(esc(q.name), ago(s, q.t));
  if (q.kind === 'held') return `${top}<p class="lead">Vinieron ${q.n} y ninguno tiró el muro.</p>` + part('Hoy', w > 0 ? `<p class="pos">Aquí se vive con la cabeza alta. Durará ${hours(days)}.</p>` : '<p class="dim">Ya es solo una historia, pero se sigue contando.</p>');
  if (q.kind === 'breach') {
    const no = cannotStrengthen(s, q), n = q.tiles.length;
    return `${top}<p class="lead">Por aquí entraron. ${n > 1 ? `Cayeron ${n} tramos` : 'Cayó un tramo'} de muro.</p>`
      + part('Hoy', q.done ? `<p class="pos">Está reforzada: aguanta un ${more} % más que un muro nuevo.</p>` : `<p class="neg">El remiendo aguanta un ${less} % menos, y quien venga lo va a notar.</p>`)
      + (q.done ? '' : part('Qué hacer', `<div class="opt">${button('strengthen', 'Reforzar', { v: q.id, off: !!no, kind: 'main' })}<small>${no ? `<span class="neg">${no}</span>` : `Pasa a ser lo más fuerte del muro. ${bag(strongCost(q))}`}</small></div>`));
  }
  const no = cannotHonour(s, q), ask = sure === `bury${q.id}`;
  return `${top}<p class="lead">${q.n} personas murieron ${CAUSES[q.cause!]}${q.who?.length ? `: ${q.who.slice(0, 8).map(esc).join(', ')}${q.n > Math.min(8, q.who.length) ? '…' : ''}` : ''}.</p>`
    + part('Hoy', w < 0 ? `<p class="neg">${w < -0.4 ? 'Quien puede se muda, y nadie elige vivir aquí' : 'Todavía cuesta vivir aquí'}. Pesará ${hours(days)} más.</p>` : '<p class="dim">La calle ha vuelto a llenarse. El nombre se queda.</p>')
    + (q.done === 'stone' ? part('Su recuerdo', `<p>Una piedra con sus nombres y una vela. Siempre hay alguien delante.</p>`)
      : part('Qué hacer', `<div class="opt">${button('honour', 'Levantar un recuerdo', { v: q.id, off: !!no, kind: 'main' })}<small>${no ? `<span class="neg">${no}</span><br>` : ''}Alivia a los suyos y quita dos tercios de la mala fama. ${bag(STONE)}</small></div>`
        + (q.done ? '' : `<div class="opt">${button('bury', ask ? 'Sí, taparlo' : 'Pasar página', { v: q.id, kind: 'warn' })}<small>Gratis. La calle se olvida cuatro veces antes, pero quien perdió a alguien no te lo perdona</small></div>`)));
}
/** What a stretch of wall has been through. */
export function past(s: State, i: number): string { const q = seam(s, i); return q ? part('Memoria', `<ul class="list">${row(s, q)}</ul>`) : ''; }
/** What a building has been through, and what is said of its street. */
export function told(s: State, b: Building): string {
  const f = fame(s, b), q = Math.abs(f) > 0.15 ? s.scars.filter((z) => Math.sign(weighs(s, z)) === Math.sign(f)).sort((a, c) => Math.hypot(a.x - b.x, a.y - b.y) - Math.hypot(c.x - b.x, c.y - b.y))[0] : undefined;
  if (!b.fell && !q) return '';
  return part('Memoria', (b.fell ? `<p>Ha caído ${b.fell.n === 1 ? 'una vez' : `${b.fell.n} veces`}, la última ${ago(s, b.fell.t)}, y sigue en pie.</p>` : '') + (q ? `<p class="${f < 0 ? 'neg' : 'pos'}">${f < 0 ? 'Mala fama' : 'Buena fama'}: ${pct(Math.abs(f))}</p><ul class="list">${row(s, q)}</ul>` : ''));
}
/** For the last page: the names that stay. */
export const names = (s: State): string => { const l = scars(s).slice(0, 5); return `${l.length ? `<p><b>Lo que queda escrito.</b> ${l.map((q) => esc(q.name)).join(' · ')}</p>` : ''}${longest(s)}`; };
