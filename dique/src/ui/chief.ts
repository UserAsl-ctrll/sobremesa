/** Whoever is in charge of those outside: how they are, what they want, what they mean to do if somebody has found out, and what they have learnt. */
import { TEMPER, cannotAnswer, chief, furious, losses } from '../sim/chief.ts';
import { pact, proposal } from './ally.ts';
import { went } from '../sim/brain.ts';
import { raids } from '../sim/cunning.ts';
import { DAY } from '../sim/data.ts';
import { verdict } from '../sim/defence.ts';
import { SIDES } from '../sim/threat.ts';
import type { Chief, State } from '../sim/state.ts';
import { RIVAL } from '../sim/rival.ts';
import { hours } from '../sim/time.ts';
import { bag, button, esc, head, num, part } from './kit.ts';

const side = (n: number) => `por el ${SIDES[n]}`, last = (s: State) => raids(s).at(-1);
export const temper = (c: Chief): -1 | 0 | 1 => (c.mood <= -1 ? -1 : c.mood >= 1 ? 1 : 0);
const FEELS = (c: Chief, up = false) => (c.ally ? 'Con vosotros, por ahora' : up ? `Va a por ${RIVAL.name}` : furious(c) ? 'Quiere venganza' : c.mood <= -1 ? 'Os guarda rencor' : c.mood >= 1 ? 'Os tiene algo de respeto' : 'Os observa');
/** What made them choose, in their own words. Only what is true: the reason comes from the network and is checked before it is kept. */
const WHY: Record<string, string> = { wall: 'el muro es más flojo', hole: 'hay un hueco en el muro', towers: 'hay menos torres', luck: 'ya nos fue bien', many: 'podemos ir más', tired: 'nos han parado menos veces', same: 'no nos esperáis dos veces seguidas', plates: 'con chapas, vuestras torres no bastan', smoke: 'con humo, vuestra gente no bastará' };
const REASON: Record<string, string> = { wall: 'Allí el muro es más flojo que en los otros lados', hole: 'Ha visto un hueco en el muro', towers: 'Allí hay menos torres que en los otros lados', luck: 'Allí ya les fue bien', many: 'Por allí pueden venir más', tired: 'Allí los habéis parado menos veces', same: 'Cree que no lo esperáis por ahí', plates: 'Cree que las chapas cambian el resultado', smoke: 'Cree que el humo cambia el resultado' };
export function voice(s: State): string {
  const c = chief(s), a = c.ask, p = c.plan, t = last(s);
  if (a?.kind === 'ally') return `Río arriba hay más de lo que nos queda a los dos. Venid conmigo a ${RIVAL.name} y vamos a medias.`;
  if (c.ally) return c.ally.fight ? 'Ahora, todos a una.' : c.ally.set ? 'Nos vemos en el camino del norte. No lleguéis tarde.' : c.past?.joint ? 'La otra vez salió bien. Repitamos.' : 'Yo pongo a los míos. Poned vosotros a los vuestros.';
  if (c.past?.broke !== undefined && s.tick - c.past.broke < DAY * 3) return 'Teníais la puerta abierta. ¿Qué esperabais?';
  if (s.pact?.call) return s.pact.call.by ? `He visto a los vuestros en ${RIVAL.name}. Lo tendré en cuenta.` : `Esta vez no voy a por vosotros. ${RIVAL.name} es más fácil. No os metáis.`;
  if (s.pact?.plot && !a) return `En ${RIVAL.name} me han llenado la despensa para que venga aquí. No es nada personal.`;
  if (a?.kind === 'toll') return `${p?.why && WHY[p.why] ? `${side(p.side)[0].toUpperCase()}${side(p.side).slice(1)} ${WHY[p.why]}. ` : 'Sé por dónde entrar. '}Dadme ${num(a.bag.meals!)} comidas y nos damos la vuelta.`;
  if (a) return 'He perdido a demasiados. Tres días sin pelear, y os quedáis con esto.';
  if (furious(c)) return `${c.past?.sold ? `Nos vendisteis a ${RIVAL.name}` : s.wild.gone?.raid ? 'Quemasteis donde dormíamos' : s.wild.gone?.steal ? 'Nos habéis robado lo poco que teníamos' : 'Ya hemos hablado bastante'}. Esta vez no voy a pedir nada.`;
  if (!t) return 'Aún no sé qué escondéis ahí dentro. Pronto lo sabré.';
  if (went(t)) return `En «${t.name}» entramos. Podemos repetirlo.`;
  return losses(s) >= TEMPER.weary ? `Ya van ${losses(s)} seguidas. Algo se nos está escapando.` : `En «${t.name}» aguantasteis. He tomado nota.`;
}
/** What has been got out of their watcher. */
function plot(s: State): string {
  const c = chief(s), p = c.plan; if (!p || !s.omen) return ''; if (!p.known) return `<p class="dim">No sabéis si va en serio. ${s.omen.eye ? 'Si pilláis al ojeador, lo contará.' : 'Mirad si el muro aguantaría.'}</p>`;
  const sure = p.sure < TEMPER.sure ? 'Cree que les irá mal' : p.sure < 0.5 ? 'No lo tiene claro' : 'Cree que les irá bien';
  return `<p><b>El ojeador lo ha contado.</b> ${sure}: le da ${Math.max(1, Math.round(p.sure * 10))} de cada 10.${p.why ? ` ${REASON[p.why]}.` : ''}</p>${c.ask?.bluff ? '<p class="pos">Va de farol: si no pagáis, se dará la vuelta.</p>' : ''}`;
}
function talks(s: State): string {
  const c = chief(s), a = c.ask; if (!a) return pact(s); if (a.kind === 'ally') return proposal(s); const no = cannotAnswer(s, true), v = verdict(s), toll = a.kind === 'toll', wall = v ? { hold: '<span class="pos">El muro aguantaría</span>', tight: 'El muro va justo', fall: '<span class="neg">El muro no aguantaría</span>', open: '<span class="neg">Hay un hueco en el muro</span>' }[v.plan.state] : '';
  // What makes most sense goes first: nobody pays when the wall would hold, or when it is known to be a bluff.
  const stand = toll && (v?.plan.state === 'hold' || (!!a.bluff && !!c.plan?.known)), opt = (yes: boolean, name: string, text: string) => `<div class="opt">${button('chief', name, { v: yes ? 'yes' : 'no', off: yes && !!no, kind: yes !== stand ? 'main' : undefined })}<small>${text}</small></div>`;
  const l = [opt(true, toll ? `Pagar ${num(a.bag.meals!)} comidas` : 'Aceptar la paz', no ? `<span class="neg">${no}</span>` : toll ? 'Este ataque no viene. Comen de lo vuestro: volverán siendo más y pedirá más. <span class="neg">Los Cimentadores −3</span>' : `Este ataque no viene y os da ${bag(a.bag)}. Volverán siendo más`),
    opt(false, toll ? 'No pagar' : 'Decir que no', `${toll ? 'Si va en serio, vienen. Si va de farol, se dan la vuelta' : 'Vienen como estaba previsto'}. <span class="pos">Los Cimentadores +2</span>`)];
  return part(toll ? 'Qué exige' : 'Qué ofrece', `${wall ? `<p>${wall}. Vienen ${s.omen!.list.length} ${side(s.omen!.side)}.</p>` : ''}${toll ? plot(s) : ''}${(stand ? l.reverse() : l).join('')}<p class="dim">Contestad en ${hours(Math.max(0, a.until - s.tick) / DAY)}. Si no, será que no.</p>`);
}
export function chiefly(s: State): string {
  const c = chief(s), l = raids(s), w = l.filter((t) => went(t)).length;
  return head(c.name, FEELS(c, !!s.pact?.call)) + `<section class="boss"><canvas class="mug face" data-face="${c.face}|${temper(c)}" width="40" height="40"></canvas><p class="lead">«${esc(voice(s))}»</p></section>` + talks(s)
    + (s.omen && !c.ask && c.plan?.known ? part('Qué piensa hacer', plot(s)) : '')
    + part('Lo que sabe de vosotros', `${l.length ? `<p>Ha dirigido ${l.length === 1 ? 'un ataque' : `${l.length} ataques`} y ${w ? `en ${w} logró entrar` : 'nunca ha logrado entrar'}.</p>` : '<p>Todavía no os ha atacado.</p>'}<p class="dim">Antes de venir compara los tres lados: el muro, las torres, la guardia y cómo le fue allí. Aprende de cada ataque, así que cambiar lo que hacéis le confunde.</p>`)
    + part('Lo que recuerda', `<ul class="list">${memories(s, c)}</ul>`);
}
function memories(s: State, c: Chief): string {
  const g = s.wild.gone ?? {}, l: [number, string, string][] = [[g.raid ?? 0, 'Asaltos a su campamento', 'neg'], [g.steal ?? 0, 'Robos', 'neg'], [c.bluffs ?? 0, 'Faroles que no colaron', ''], [(c.paid ?? 0) + (g.deal ?? 0), 'Veces que habéis pagado', 'pos'], [c.past?.joint ?? 0, `Asaltos juntos a ${RIVAL.name}`, 'pos'], [c.past?.sold ?? 0, 'Veces que lo vendisteis', 'neg'], [c.past?.broke === undefined ? 0 : 1, 'Veces que os traicionó', '']], on = l.filter(([n]) => n);
  return on.length ? on.map(([n, t, k]) => `<li class="flat"><span>${t}</span><b class="${k}">${n}</b></li>`).join('') : '<li class="flat"><span>Nada todavía. Según lo tratéis, vendrá a hablar o a vengarse</span></li>';
}
/** The way in from the page of what lives outside. */
export const rules = (s: State) => { const c = chief(s); return part('Quién manda', `<div class="boss small"><canvas class="mug face" data-face="${c.face}|${temper(c)}" width="40" height="40"></canvas><p><b>${c.name}</b><br>${FEELS(c, !!s.pact?.call)}</p></div>${button('panel', c.ask ? 'Contestar' : `Ver a ${c.name}`, { v: 'chief', kind: c.ask ? 'main' : undefined })}`); };
