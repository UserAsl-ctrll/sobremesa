/** Whoever will not go up to the wall and what they ask, and whoever can teach the others to hold it. */
import { DAY, WALLS } from '../sim/data.ts';
import { GRIT, grit, skill } from '../sim/tales.ts';
import { GRIEF, SCHOOL, TOLL, cannotGrant, cannotTeach, masters, refusing, under } from '../sim/ties.ts';
import type { Citizen, State, Wont } from '../sim/state.ts';
import { hours } from '../sim/time.ts';
import { bag, button, esc, part, pct } from './kit.ts';

const some = (n: number) => (n === 1 ? 'un ataque' : `${n} ataques`);
const lessons = (n: number) => (n === 1 ? 'Ha dado una lección' : `Ha dado ${n} lecciones`);
/** What they were to each other, as they would say it. */
const close = (w: Wont) => (w.how === 'pupil' ? `${w.who} le enseñó a defender el muro` : w.how === 'home' ? `Vivía con ${w.who}` : `Había aguantado ${some(w.k)} junto a ${w.who}`);
const ASK: Record<Wont['ask'], [string, string]> = {
  names: ['que su nombre esté en el muro', 'Ponerlo en el muro'],
  wall: ['que ese tramo sea más fuerte que cuando cayó', 'Reforzarlo'],
  tower: ['una torre que cubra ese tramo', 'Levantar la torre'],
  time: ['tiempo', ''],
};
/** In their own card, first of all: what is wrong, what they want and the three ways to answer. */
export function refusal(s: State, c: Citizen): string {
  const w = c.wont; if (!w) return ''; const no = cannotGrant(s, w), left = Math.max(0.05, GRIEF.days - (s.tick - w.t) / DAY), going = under(s, w);
  return part('No quiere volver al muro', `<p class="lead">${esc(close(w))}. Desde que cayó, no sube.</p><p>Pide <b>${ASK[w.ask][0]}</b>.${w.ask === 'wall' ? ` ${WALLS[w.n! + 1].name}.` : ''}</p>`
    + (going ? '<p class="pos">Está en obra. Volverá cuando la vea terminada.</p>' : w.ask === 'time' ? '' : `<div class="opt">${button('grant', ASK[w.ask][1], { v: c.id, off: !!no, kind: 'main' })}<small>${no ? `<span class="neg">${no}</span>` : `Volverá al muro por ${esc(w.who)} y pegará un ${pct(GRIT.each)} más. ${bag(TOLL[w.ask](s, w))}`}</small></div>`)
    + `<div class="opt">${button('force', 'Obligarle a subir', { v: c.id, kind: 'warn' })}<small>Sube hoy, pero pega un ${pct(1 - GRIT.sour)} menos en el próximo ataque. Te apoyan menos</small></div><p class="dim">Si no haces nada, se le pasará en ${hours(left)}.</p>`);
}
/** Whether they teach, could teach, or who taught them. */
export function taught(s: State, c: Citizen): string {
  const q = s.school, on = q?.id === c.id, l: string[] = [];
  if (on) return part('Enseña', `<p>${q!.n ? lessons(q!.n) : 'Está a punto de empezar'}. Cada día entrena a tres en el patio, y ya no sube al muro.</p><div class="row">${button('yard', 'Ver el patio')}${button('dismiss', 'Que vuelva al muro')}</div>`);
  if (c.by) l.push(`Le enseñó ${esc(c.by)}.`); if (c.vow) l.push(`Sube por ${esc(c.vow)}.`); if (c.sour) l.push('Le obligaste a subir, y se nota.');
  const no = (c.stood ?? 0) >= SCHOOL.from && !c.wont ? cannotTeach(s, c) : 'x';
  return (l.length ? `<p>${l.join(' ')}</p>` : '') + (no !== 'x' ? `<div class="opt">${button('teach', q ? `Que enseñe en vez de ${esc(q.name)}` : 'Que enseñe a los demás', { v: c.id, off: !!no, kind: q ? undefined : 'main' })}<small>${no || `Deja el muro. Cada día entrena a ${SCHOOL.pupils}: cada lección es un ${pct(GRIT.each)} más de fuerza, hasta un ${pct(GRIT.each * GRIT.most)}`}</small></div>` : '');
}
/** In the page about people: who would stand at the wall today. */
export function watchmen(s: State): string {
  const no = refusing(s), q = s.school, t = q && s.citizens.find((c) => c.id === q.id), g = s.citizens.filter((c) => c.job === 'guard').sort((a, b) => grit(b) - grit(a)), rest = s.citizens.filter((c) => c.job !== 'guard' && skill(c) && !c.wont && c !== t).length;
  const row = (c: Citizen, text: string, css = '') => `<li><button data-a="who" data-v="${c.id}"><span>${esc(c.name)}<small class="${css}">${text}</small></span></button></li>`;
  const can = !t && masters(s)[0];
  if (!no.length && !t && !g.length) return '';
  return part('Quién defiende el muro', `<ul class="list">${no.map((c) => row(c, `No quiere subir desde que cayó ${esc(c.wont!.who)}`, 'neg')).join('')}${t ? row(t, q!.n ? `Enseña. ${lessons(q!.n)}` : 'Enseña a los demás', 'pos') : ''}${g.slice(0, 6).map((c) => row(c, `${c.stood ? some(c.stood).replace(/^u/, 'U') : c.drill ? 'Ha entrenado' : 'Nunca ha estado en un ataque'}${grit(c) > 1 ? `. Pega un ${pct(grit(c) - 1)} más` : grit(c) < 1 ? `. Pega un ${pct(1 - grit(c))} menos` : ''}`)).join('')}</ul>`
    + (rest ? `<p class="dim">${rest === 1 ? 'Otra persona sabe' : `Otras ${rest} saben`} defenderse. Si llamas a voluntarios, ${rest === 1 ? 'viene' : 'vienen'} primero.</p>` : '') + (can ? `<div class="opt">${button('who', `${can.name} puede enseñar`, { v: can.id })}</div>` : ''));
}
