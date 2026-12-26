/** The three sides, as seen from the page of the other city: that they are being attacked, that they have paid for you to be, who has gone to help whom, and what they remember. */
import { DAY, RES_INFO } from '../sim/data.ts';
import { chief } from '../sim/chief.ts';
import { RIVAL, WARY } from '../sim/rival.ts';
import type { State } from '../sim/state.ts';
import { THIRD, amendsCost, cannotSend, theirs } from '../sim/third.ts';
import { SIDES } from '../sim/threat.ts';
import { hours } from '../sim/time.ts';
import { button, esc, num, part } from './kit.ts';

const opt = (b: string, text: string) => `<div class="opt">${b}<small>${text}</small></div>`, city = RIVAL.name;
/** Whatever there is to decide first, or nothing. */
export function sides(s: State): string {
  const p = s.pact!, a = p.call, name = esc(chief(s).name);
  if (a) {
    const on = s.rival!.foes.length > 0, look = button('visit', on ? 'Mirar el combate' : `Mirar ${city}`, { kind: a.by || a.no ? 'main' : undefined });
    if (a.by || a.no || on) return part(on ? `${name} ataca ${city}` : `${name} va a por ${city}`, `<p>${a.up ? `${a.up === 1 ? 'Uno de los vuestros' : `${a.up} de los vuestros`} ${on ? (a.up === 1 ? 'lucha' : 'luchan') : a.up === 1 ? 'está ya' : 'están ya'} en su muro.` : a.by ? 'Vuestra gente va de camino.' : 'Se defienden solos.'}${on ? '' : ` Llegan en ${hours(Math.max(0, a.at - s.tick) / DAY)}.`}</p>${look}`);
    const no = cannotSend(s), v = theirs(s), wall = v === 'hold' ? 'Avisados, su muro aguantaría.' : v === 'tight' ? 'Avisados, su muro iría justo.' : 'Ni avisados es seguro que aguanten.';
    return part('Os piden ayuda', `<p>${name} cree que el muro de ${city} es más fácil que el vuestro. Van ${a.list.length} por el ${SIDES[a.plan.side]} en ${hours(Math.max(0, a.at - s.tick) / DAY)}. Allí saben que viene, pero no por dónde. Vuestra gente lo ha visto. ${wall}</p>`
      + opt(button('stand', 'Mandar a dos de la guardia', { v: 'yes', off: !!no, kind: 'main' }), no ? `<span class="neg">${no}</span>` : `Les dicen por dónde viene y luchan allí. Pueden volver con heridas, o no volver. ${city} os deberá una`) + opt(button('stand', 'Dejarlos solos', { v: 'no' }), `Los pillará por sorpresa. Se fiarán menos, y si dejan de fiarse pagarán a ${name}`)
      + `<p class="dim">Contestad en ${hours(Math.max(0, a.at - THIRD.last - s.tick) / DAY)}. Si no, será que no.</p>`);
  }
  if (p.plot) {
    const k = amendsCost(s);
    return part(`Han pagado a ${name}`, `<p>Iba a atacarlos a ellos. No se fían de vosotros y le han dado comida para que venga aquí. <span class="neg">Vendrán ${p.plot} más.</span></p>${opt(button('amends', k ? `Hacer las paces: ${k.res === 'meals' ? `${num(k.n)} comidas` : `${num(k.n)} de ${RES_INFO[k.res].name.toLowerCase()}`}` : 'Hacer las paces', { off: !k || s.foes.length > 0, kind: 'main' }), k ? 'Retiran su dinero: esos no vienen, y vuelven a fiarse un poco' : 'No os sobra nada que les sirva')}`);
  }
  if (p.guests !== undefined) { const l = s.citizens.filter((c) => c.guest !== undefined); return part('Han venido a ayudaros', `<p>${l.length ? `${l.map((c) => esc(c.name)).join(' y ')} ${l.length === 1 ? 'está' : 'están'} con vuestra guardia. ${p.leave === undefined ? 'Se irán cuando acabe el ataque.' : 'Ya se vuelven a casa.'}` : 'Ninguno de los que vinieron sigue en pie.'}</p>`); }
  return '';
}
/** What weighs on their trust, and where it settles by itself. */
export function remembers(s: State): string {
  const q = s.pact!.past ?? {}, l: [number, string, string][] = [[q.aided ?? 0, 'Veces que fuisteis a su muro', 'pos'], [q.warned ?? 0, 'Veces que los avisasteis', 'pos'], [q.repaid ?? 0, 'Veces que os devolvieron el favor', 'pos'], [q.left ?? 0, 'Veces que los dejasteis solos', 'neg'], [q.sacked ?? 0, 'Veces que los asaltasteis', 'neg']], on = l.filter(([n]) => n);
  return part('Lo que recuerdan', `<ul class="list">${on.length ? on.map(([n, t, k]) => `<li class="flat"><span>${t}</span><b class="${k}">${n}</b></li>`).join('') : '<li class="flat"><span>Nada importante todavía</span></li>'}</ul><p class="dim">Si alguien va a por ellos y se fían de vosotros, os pedirán ayuda. Si no se fían, le pagarán para que venga aquí.${s.pact!.trust < WARY ? ' <span class="neg">Ahora mismo no se fían.</span>' : ''}</p>`);
}
