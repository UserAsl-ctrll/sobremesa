/** The city upriver: how they are doing, the river, what is agreed and what can be done about them. */
import { DAY, RES_INFO, type Res } from '../sim/data.ts';
import { stories } from '../sim/chronicle.ts';
import { foodDays, waterDays } from '../sim/economy.ts';
import { CLOSE, HELD, RIVAL, WARY, offer, odds, present, prize, river } from '../sim/rival.ts';
import { charter, lawOf } from '../sim/rules.ts';
import type { Deal, State } from '../sim/state.ts';
import { hours } from '../sim/time.ts';
import { remembers, sides } from './third.ts';
import { bar, button, esc, head, num, part } from './kit.ts';

const low = (r: Res) => RES_INFO[r].name.toLowerCase(), some = (n: number, r: Res) => `${num(n)} de ${low(r)}`;
export const feel = (v: number) => (v >= CLOSE ? 'Sois amigos: frenan riadas y ataques del norte, y si te falta agua o comida te la mandan' : v >= WARY + 10 ? 'Os vais conociendo' : v >= WARY ? 'Recelan de ti' : 'No se fían: pueden cerrar la presa');
const swap = (d: Deal) => (d.give === 'river' ? `Dejan pasar todo el río. Tú les das ${some(d.m, d.take)} al día` : `Te dan ${some(d.n, d.give)} al día. Tú les das ${some(d.m, d.take)}`);
const propose = (d: Deal, name: string) => `<div class="opt"><p>${swap(d)}.</p>${button('agree', name, { v: [d.give, d.n, d.take, d.m].join(), kind: 'main' })}</div>`;

export function rival(s: State, sure: string): string {
  const r = s.rival!, p = s.pact!, n = r.citizens.length, last = stories(r, 1)[0];
  if (p.gone) return head(RIVAL.name, 'No contesta nadie') + part('Lo que queda', `<p>${RIVAL.text}</p><p>Nadie toca ya la presa: el río baja entero, y las riadas también.</p>${button('visit', 'Mirar lo que queda')}`);
  const a = p.ask, o = offer(s), w = river(s), g = present(s), z = prize(s), mine = p.deals;
  return head(RIVAL.name, `${n} personas · ${charter(r).name.toLowerCase()}`)
    + sides(s)
    + (a ? part('Piden ayuda', `<p>${some(a.n, a.res)}. Tienen agua para ${hours(waterDays(r))} y comida para ${hours(foodDays(r))}. Contestas antes de ${hours((a.until - s.tick) / DAY)}.</p><div class="row">${button('succor', 'Mandarla', { kind: 'main' })}${button('deny', 'No')}</div>`) : '')
    + part('Entre vosotros', `${bar('Se fían de ti', p.trust / 100, p.trust < WARY)}<p class="${p.trust < WARY ? 'neg' : 'dim'}">${feel(p.trust)}.</p>${bar('Río que te llega', s.pass, p.held)}${s.tick < (p.rest.dam ?? 0) ? `<p class="pos">La presa quedó abierta en el asalto. Tardarán ${hours((p.rest.dam - s.tick) / DAY)} en arreglarla.</p>` : p.held ? `<p class="neg">${s.pass > HELD ? 'En verano hay poco río y van primero' : 'Tienen la presa cerrada'}. Tu canal baja y tus bombas sacan menos.</p>` : ''}`)
    + part('Tratos', mine.map((d) => `<div class="opt"><p>${swap(d)}.</p>${d.miss ? '<p class="neg">Ayer no pudiste pagar. Otro día así y lo rompen.</p>' : ''}${button('unagree', d.give === 'river' ? 'Dejar el pacto' : 'Dejar el trato', { v: d.give })}</div>`).join('') + (w ? propose(w, 'Pactar el río') : '') + (o ? propose(o, 'Aceptar el trato') : mine.some((d) => d.give !== 'river') ? '' : `<p class="dim">${p.trust < WARY ? 'Hoy no quieren comerciar contigo' : 'Ahora mismo no os sobra nada que el otro necesite'}.</p>`))
    + part('Qué puedes hacer', `<div class="opt">${button('beg', 'Pedir agua', { v: 'water' })}${button('beg', 'Pedir comida', { v: 'meals' })}<small>Si tienen para más de un día y se fían, la mandan. Gasta confianza</small></div><div class="opt">${button('gift', g ? `Regalar ${low(g)}` : 'Regalar algo', { off: !g })}<small>${g ? 'Es lo que más les falta de lo que te sobra' : 'No te sobra nada que les sirva'}</small></div><div class="opt">${button('rob', sure === 'rob' ? `Sí, robarles ${z ? low(z) : ''}` : 'Mandar una cuadrilla de noche', { off: !z, kind: sure === 'rob' ? 'warn' : undefined })}<small>${z ? `Van dos personas. Sale bien ${Math.round(odds(s) * 10)} de cada 10 veces; si no, una se queda allí. Se enteran siempre, y rompe los tratos` : 'No tienen nada que te falte'}</small></div>`)
    + remembers(s)
    + part('Cómo están', `<p>${RIVAL.text}</p>${bar('Agua', Math.min(1, waterDays(r) / 2), waterDays(r) < 0.5, hours(waterDays(r)))}${bar('Comida', Math.min(1, foodDays(r) / 2), foodDays(r) < 0.5, hours(foodDays(r)))}${bar('Luz', Math.min(1, r.grid.ratio), r.grid.ratio < 0.5)}${bar('Apoyo a quien manda', r.legitimacy / 100, r.legitimacy < 35)}${r.laws.length ? `<p>Leyes: ${r.laws.map((l) => lawOf(l.id).name).join(', ')}.</p>` : ''}${button('visit', `Mirar ${RIVAL.name}`)}`)
    + (last ? part(`Lo último en ${RIVAL.name}`, `<ol class="chain">${last.map((e) => `<li><span class="${e.tone === 'bad' ? 'neg' : e.tone === 'good' ? 'pos' : ''}">${esc(e.text)}</span></li>`).join('')}</ol>`) : '');
}
