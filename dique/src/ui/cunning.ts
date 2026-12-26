/** What those outside have learnt from the last attacks, why, and what can be done about it before they come. */
import { CUNNING, cannotHunt, habit, lesson, luck, stays, trickOf, wary, type Trick } from '../sim/cunning.ts';
import { DAY } from '../sim/data.ts';
import { odds } from '../sim/defence.ts';
import { SIDES } from '../sim/threat.ts';
import type { State } from '../sim/state.ts';
import { hours } from '../sim/time.ts';
import { button, esc, part, pct } from './kit.ts';

const LESS = pct(1 - CUNNING.blunt);
export const BRINGS: Record<Trick, string> = { plates: 'chapas', smoke: 'humo' };
const DOES: Record<Trick, string> = {
  plates: `<b>Traen chapas.</b> Las torres les hacen un ${LESS} menos. A tu gente no le afecta: llama a voluntarios.`,
  smoke: `<b>Traen humo.</b> Tu gente les hace un ${LESS} menos. A las torres no les afecta: levanta una.`,
};
/** The one who watches: what it would change to see them off, and what it costs. */
function watcher(s: State): string {
  const o = s.omen!, e = o.eye!; if (e.by.length) return `<p class="pos">Van a por el ojeador: ${e.by.map((id) => s.citizens.find((c) => c.id === id)).filter((c) => !!c).map((c) => esc(c!.name)).join(' y ')}. Se irá en ${hours(stays(s) / DAY)}.</p>`;
  const no = cannotHunt(s), now = o.way && odds(s, o.way, o.list), less = now && now.share > 0.1 ? 1 - odds(s, o.way!, o.list, 'blind').share / now.share : 0, shy = s.wild.shy ?? 0;
  return `<p>Un ojeador os mira desde fuera. Se irá en ${hours(Math.max(0, stays(s)) / DAY)}${shy ? `, antes que el último: ya habéis pillado a ${shy === 1 ? 'uno' : shy}` : ''}.</p><div class="opt">${button('hunt', 'Ir a por él', { off: !!no, kind: 'main' })}<small>${no ? `<span class="dim">${no}</span>` : `Salen dos de los que más saben. Uno vuelve con ${CUNNING.hurt} de salud menos<br>Si llegan, vienen sin ${BRINGS[o.trick!]}${less > 0.05 ? ` y el muro recibe <b class="pos">un ${pct(less)} menos</b>` : ''}`}</small></div><div class="opt">${button('spy', 'Ver dónde está')}</div>`;
}
export function learnt(s: State): string {
  const h = habit(s), t = trickOf(s), o = s.omen, from = o && luck(s, o.side), n = h.towers + h.people; if (!n) return '';
  const next = lesson(s), kept = o || s.wave ? t : next, l: string[] = [];
  if (kept) l.push(`<p>${DOES[kept]}</p>`); else l.push(`<p>${o || s.wave ? 'Esta vez no traen ningún truco.' : 'De momento no han sacado nada en claro.'}</p>`);
  if (from) l.push(`<p>Vuelven por el ${SIDES[o!.side]}: allí les fue bien en «${esc(from.name)}».</p>`);
  if (wary(s)) l.push('<p>Los carroñeros ya no pican el cebo. Hay que dejar pasar un ataque.</p>');
  if (o?.eye) l.push(watcher(s));
  return part('Lo que han aprendido', l.join('') + `<div class="bar"><span><em>Las torres pararon a ${h.towers}</em><em>La gente, a ${h.people}</em></span><i><i style="width:${Math.round(h.share * 100)}%"></i></i></div><p class="dim">Quién los paró en ${h.n > 1 ? 'los dos últimos ataques' : 'el último ataque'}. Si casi todo lo hace un lado, traen algo contra él. Si os lo repartís, no.</p>`);
}
