/** The alliance against the city upriver: what is proposed, what whoever proposes it sees in each wall, and what can be done before leaving. */
import { ALLY, cannotLeave, strength, those, weigh } from '../sim/ally.ts';
import { chief } from '../sim/chief.ts';
import { cannotHunt, stays } from '../sim/cunning.ts';
import { DAY } from '../sim/data.ts';
import { RIVAL } from '../sim/rival.ts';
import type { State } from '../sim/state.ts';
import { SIDES } from '../sim/threat.ts';
import { hours } from '../sim/time.ts';
import { LEAD } from '../sim/wild.ts';
import { bar, button, choice, esc, part } from './kit.ts';

const city = RIVAL.name, opt = (b: string, text: string) => `<div class="opt">${b}<small>${text}</small></div>`;
/** In words: the network is a judge, not an oracle. */
const ease = (v: number) => (v < 0.2 ? 'Muy difícil' : v < 0.4 ? 'Difícil' : v < 0.6 ? 'Posible' : 'Fácil');
/** Both walls, as they see them. The easier one is where they will go. */
function scales(s: State, n: number): string {
  const w = weigh(s, n), name = esc(chief(s).name);
  return `<p>${name} compara los dos muros e irá a por el más fácil:</p>${bar('El vuestro, sin los que van', w.you, w.you > w.them, ease(w.you))}${bar(`El de ${city}`, w.them, false, ease(w.them))}`;
}
export function proposal(s: State): string {
  const c = chief(s), a = c.ask!;
  return part('Qué propone', `<p>Asaltar ${city} con vosotros. Salen de dos a cuatro de vuestra guardia, dentro de dos días.</p><p><b class="pos">Si entráis:</b> la mitad del botín y ${ALLY.dam / DAY} días con el río entero.</p><p><b class="neg">A cambio:</b> ${city} se fiará mucho menos de vosotros y se acaban los tratos con ellos.</p>`
    + opt(button('chief', 'Aceptar la alianza', { v: 'yes', kind: 'main' }), `Este ataque no viene. ${esc(c.name)} puede traicionaros`) + opt(button('chief', 'Decir que no', { v: 'no' }), 'Vienen como estaba previsto')
    + `<p class="dim">Contestad en ${hours(Math.max(0, a.until - s.tick) / DAY)}. Si no, será que no.</p>`)
    + part('Si os podéis fiar', scales(s, 3));
}
/** What has been found out, or what there is still to find out. */
function trust(s: State): string {
  const c = chief(s), a = c.ally!, name = esc(c.name);
  if (a.known) return a.plan ? `<p><b class="neg">Es una trampa.</b> Cuando salga vuestra guardia, ${name} vendrá por el ${SIDES[a.plan.side]}.</p>` : `<p><b class="pos">Va en serio.</b> El ojeador ha contado que cumplirá.</p>`;
  if (!a.set) return `<p class="dim">Lo decidirá en ${hours(Math.max(0, a.at - LEAD - s.tick) / DAY)}. Hasta entonces, un muro mejor o menos gente fuera puede cambiarlo.</p>`;
  if (!a.eye) return `<p>${name} ya lo ha decidido, y no sabéis qué.</p>`; if (a.eye.by.length) return `<p class="pos">Van a por su ojeador. Si llegan, contará si va en serio.</p>`;
  const no = cannotHunt(s); return `<p>${name} ya lo ha decidido, y su ojeador os mira. Se irá en ${hours(Math.max(0, stays(s)) / DAY)}.</p>${opt(button('hunt', 'Ir a por él', { off: !!no, kind: 'main' }), no ? `<span class="dim">${no}</span>` : 'Contará si va en serio. Uno de los dos vuelve con heridas')}`;
}
export function pact(s: State): string {
  const c = chief(s), a = c.ally, name = esc(c.name); if (!a) return '';
  if (a.fight) return part(`Asalto a ${city}`, `<p>Han empezado. Es ${city} quien tiene que aguantar ahora.</p>${button('visit', 'Mirar el asalto', { kind: 'main' })}`);
  if (a.by) { const l = s.citizens.filter((q) => a.by!.includes(q.id)); return part(`Hacia ${city}`, `<p>${l.map((q) => esc(q.name)).join(', ')} van a encontrarse con ${name}.</p>${l[0] ? button('follow', 'Seguirlos', { v: l[0].id }) : ''}`); }
  const trap = !!a.known && !!a.plan, can = those(s, 9).length, no = cannotLeave(s);
  return part(`Contra ${city}`, `<p>Salís en ${hours(Math.max(0, a.at - s.tick) / DAY)}.</p>${trust(s)}${trap ? a.feign ? '<p class="pos">Vuestra guardia se quedará en casa, escondida.</p>' : opt(button('feign', 'Fingir que vais', { kind: 'main' }), `La guardia se queda y los recibe. ${name} vendrá sin trucos`) : ''}`)
    + (a.set ? '' : part('Los dos muros', `${scales(s, a.n)}<p>Cuántos van de los vuestros:</p>${choice('crew', ALLY.folk.map((n) => `${n}`), ALLY.folk.indexOf(a.n), 'Cuántos van')}<p class="dim">Con su gente seréis ${strength(s, a.n)}.${can < a.n ? ` <span class="neg">Ahora mismo solo pueden ir ${can}.</span>` : ''}</p>`))
    + (no || a.feign ? '' : part('Cambiar de idea', opt(button('inform', `Avisar a ${city}`), `Se fiarán más de vosotros y ${name} perderá gente. Vendrá a vengarse`) + opt(button('quit', 'Dejar la alianza'), 'Volvéis a ser enemigos en dos días')));
}
