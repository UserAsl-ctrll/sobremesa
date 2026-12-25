/** What a building is turning into: why, what it does and what can be done about it. */
import { DAY, KIND, RES_INFO, type Bag, type Kind, type Res } from '../sim/data.ts';
import { SENSES, cannotCure, driftOf, signs, turned, turning, type Drift, type Turn } from '../sim/drift.ts';
import { CURRENTS } from '../sim/rules.ts';
import { type Building, type State } from '../sim/state.ts';
import { hours } from '../sim/time.ts';
import { bag, bar, button, num, part, pct } from './kit.ts';

const chip = (t: string, good: boolean) => `<span class="res say ${good ? 'pos' : 'neg'}">${t}</span>`;
const WHAT: Record<Turn, [string, boolean]> = { make: ['Producción', true], light: ['Luz que gasta', false], fever: ['Fiebre en casa', false], rest: ['Descanso', true], price: ['Precios', false] };
const goods = (b: Bag) => (Object.keys(b) as Res[]).map((r) => `${num(b[r]!)} de ${RES_INFO[r].name.toLowerCase()}`).join(' y ');
/** Only what matters to a building of this kind. */
function effects(d: Drift, k: Kind): string {
  const q = KIND[k], counts: Record<Turn, boolean> = { make: !!q.recipes, light: q.power > 0, fever: !!q.beds, rest: !!q.beds, price: !!q.sells };
  return (Object.keys(d.mods) as Turn[]).filter((t) => counts[t]).map((t) => { const v = Math.round((d.mods[t]! - 1) * 100); return chip(`${WHAT[t][0]} ${v > 0 ? '+' : '−'}${Math.abs(v)} %`, v > 0 === WHAT[t][1]); }).join('')
    + (d.gives ? chip(`Da ${goods(d.gives)} al día`, true) : '') + (d.eats ? chip(`Se come ${goods(d.eats)} al día`, true) : '')
    + (d.brings ? chip(`Si falta, trae hasta ${goods(Object.fromEntries(Object.entries(d.brings).filter(([r]) => q.sells?.includes(r as Res))) as Bag)} al día`, true) : '')
    + (d.mood ? chip('Anima a quien vive o pasa cerca', true) : '') + (d.leak ? chip(`Se pierde el ${pct(d.leak)} de su caja al día`, false) : '') + (d.wear ? chip('Se gasta más rápido', false) : '');
}
const who = (d: Drift, up: boolean) => CURRENTS.filter((c) => (d.likes[c.id] ?? 0) > 0 === up && d.likes[c.id]).map((c) => c.name).join(' y ');

/** The part of a building's card about this. Nothing until there is something to see. */
export function change(s: State, b: Building): string {
  const now = turned(b), d = now ?? turning(b); if (!d) return '';
  const l = signs(s, b, d), on = l.every((q) => q.ok), kept = !!b.drift!.kept, no = cannotCure(s, b), likes = who(d, true), hates = who(d, false);
  const lead = !now ? `${d.sign}. Va camino de ser <b>${d.one}</b>${on ? '' : ', pero se está parando'}.` : `${d.text}.`;
  const why = l.map((q) => `<div class="bar need${q.ok ? '' : ' off'}"><span>${SENSES[q.k].name}<b>${pct(q.v)}</b></span><i><i style="width:${q.v * 100}%"></i><u class="${q.lo ? 'lo' : ''} ${q.hi < 1 ? 'hi' : ''}" style="left:${q.lo * 100}%;width:${(q.hi - q.lo) * 100}%"></u></i>${q.ok !== d.good ? `<small>${SENSES[q.k].tip}</small>` : ''}</div>`).join('');
  const because = kept ? '' : part('Por qué <small>la raya marca lo que hace falta</small>', `${why}<p class="dim">${on ? 'Mientras siga así, va a más.' : 'Ya no se dan todas: se irá solo, despacio.'}</p>`);
  const act = part(kept ? 'Decidiste que se quede' : 'Qué hacer', (now && !kept ? `<div class="opt">${button('embrace', 'Que se quede', { v: b.id, kind: 'main' })}<small>Gratis y para siempre, pase lo que pase alrededor${likes ? `. Gusta a ${likes}` : ''}${hates ? `. Molesta a ${hates}` : ''}</small></div>` : '')
    + `<div class="opt">${button('cure', d.cured, { v: b.id, off: !!no })}<small>${no ? `<span class="neg">${no}</span><br>` : ''}Vuelve a ser como antes. En seis días no puede volver a pasar${now && !kept && likes ? `. Molesta a ${likes}` : ''} ${bag(d.cure)}</small></div>`);
  // Once it has turned, the decision comes first.
  return part(now ? `${d.name} <small>desde hace ${hours((s.tick - b.drift!.t!) / DAY)}</small>` : 'Está cambiando', `<p>${lead}</p>${now ? '' : bar('Cambio', b.drift!.k, false)}<p>${effects(d, b.kind)}</p>`) + (now ? act + because : because + act);
}
/** All of them, for the whole city. */
export function changes(s: State, name: (b: Building) => string): string {
  const l = s.buildings.filter((b) => turned(b) || turning(b)).sort((a, b) => +!!turned(b) - +!!turned(a) || b.drift!.k - a.drift!.k);
  return part('Edificios que cambian', l.length ? `<ul class="list">${l.map((b) => { const d = driftOf(b.drift!.id); return `<li><button data-a="see" data-v="${b.id}"><i class="dot" style="background:${d.color}"></i><span>${turned(b) ? d.name : d.sign}<small>${name(b)}</small></span><em>${turned(b) ? (b.drift!.kept ? 'Se queda' : 'Decide tú') : pct(b.drift!.k)}</em></button></li>`; }).join('')}</ul>${button('over', 'Verlos en el mapa', { v: 'drift' })}` : '<p class="dim">Ninguno todavía. Un edificio cambia según lo que tiene alrededor y cómo lo usas: la humedad, el humo, los árboles, la gente que pasa.</p>');
}
