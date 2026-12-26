/** Fever: who has it, where it is caught, and what one touch can do about it. */
import { DAY, KIND, the } from '../sim/data.ts';
import { BACK, DIRTY, fever, hot, leaking, remedy, scrubbing, wardOf, wards, abed, aware } from '../sim/fever.ts';
import { get, type Building, type Citizen, type State, type Why } from '../sim/state.ts';
import { hours } from '../sim/time.ts';
import { bar, button, part, pct } from './kit.ts';

type Name = (b: Building) => string;
const FROM: Record<Why, string> = { sludge: 'Lodo en la calle', place: 'Sitios sucios', near: 'Contagio de cerca', cold: 'Casas frías', rations: 'Comer solo raciones', pump: 'Agua sin limpiar', flood: 'La riada', boat: 'Vino en barca', chance: 'No se sabe' };
const n_ = (n: number, one: string, many: string) => (n === 1 ? `Una ${one}` : `${n} ${many}`), cases = (n: number) => (n === 1 ? '1 contagio' : `${n} contagios`);
export function illness(s: State, name: Name): string {
  const n = s.citizens.filter((c) => c.sick > 0).length, safe = s.citizens.filter((c) => c.immune >= s.tick).length, w = wardOf(s), l = hot(s).slice(0, 4), why = fever(s).slice(0, 3), r = remedy(s), leak = leaking(s);
  return part('Fiebre', `<p>${n ? `${n_(n, 'persona tiene', 'personas tienen')} fiebre` : 'Nadie tiene fiebre'}.${w.beds ? ` En la clínica, ${w.in} de ${w.beds} camas.` : ' No hay clínica abierta.'}${safe ? ` ${safe === 1 ? 'Una ya la pasó y está' : `${safe} ya la pasaron y están`} a salvo unos días.` : ''}</p>`
    + (n && (r.order !== 'ward' || n > 3) ? `<div class="opt">${r.order === 'scrub' ? button('scrub', r.do, { v: r.see!, kind: 'main' }) : r.order ? button(r.order, r.do) : button('tool', r.do, { v: r.build })}<small>${r.text}</small></div>` : '')
    + (l.length || leak ? `<h4>Dónde se coge</h4><ul class="list">${leak ? `<li><button data-a="see" data-v="${leak.id}"><span>Lodo junto a ${the(leak.kind)}<small>${scrubbing(s, leak) ? 'Van a limpiarlo' : 'Enferma a quien pasa cerca'}</small></span><em class="neg">vertido</em></button></li>` : ''}${l.map((q) => `<li><button data-a="see" data-v="${q.b.id}"><span>${name(q.b)}<small>${scrubbing(s, q.b) ? 'Van a limpiarlo' : `Sucio al ${pct(q.b.germ!)}`}</small></span><em class="${q.n > 2 ? 'neg' : ''}">${cases(q.n)}</em></button></li>`).join('')}</ul>` : '')
    + (why.length ? `<h4>De qué, en dos días</h4>${why.map((q, k) => bar(FROM[q.why], q.n / (s.cases ?? []).filter((c) => s.tick - c.t < BACK).length, !k, String(q.n))).join('')}` : '')
    + (why.length || leak ? button('over', 'Ver los contagios en el mapa', { v: 'fever' }) : ''));
}
/** What a building's card says: beds, germs and whether it has been washed. */
export function germs(s: State, b: Building): string {
  if (b.tier === 0 || KIND[b.kind].away) return '';
  const beds = wards(b), leak = leaking(s) === b, g = b.germ ?? 0, n = (s.cases ?? []).filter((q) => q.b === b.id && s.tick - q.t < BACK).length, clean = (b.clean ?? 0) - s.tick, on = scrubbing(s, b);
  const ward = beds ? part('Camas para enfermos', bar('Ocupadas', s.citizens.filter((c) => c.target === b.id && abed(s, c)).length / beds, false, `${s.citizens.filter((c) => c.target === b.id && abed(s, c)).length} de ${beds}`) + '<p class="dim">Aquí nadie contagia y se cura antes. Cada mejora da dos camas más.</p>') : '';
  if (!leak && g < DIRTY && !on) return ward + (clean > 0 ? `<p class="pos">Recién limpio: nadie se contagia aquí en ${hours(clean / DAY)}.</p>` : '');
  return ward + part('Fiebre', `${leak ? '<p class="neg">Ha vertido lodo a la calle. Enferma a quien pasa cerca.</p>' : ''}${n ? `<p>${n_(n, 'persona la ha cogido', 'personas la han cogido')} aquí en dos días.</p>` : ''}${g >= DIRTY ? bar('Suciedad', g, g > 0.5) : ''}<div class="opt">${button('scrub', on ? 'Van a limpiarlo' : 'Limpiar', { v: b.id, kind: 'main', off: on })}<small>${on ? 'Va quien construye, con dos de agua' : 'Dos de agua limpia. Dura limpio dos días'}</small></div>`);
}
/** Since when somebody has it and where they caught it. */
export function ails(s: State, c: Citizen): string {
  if (c.sick <= 0) return ''; const q = c.caught, b = q && get(s, q.b);
  return `<p class="neg">Tiene fiebre${q ? ` desde hace ${hours((s.tick - q.t) / DAY)}` : ''}.${q ? ` ${q.why === 'near' && q.by ? `Se la pegó ${q.by}` : q.why === 'place' && b ? `La cogió en ${the(b.kind)}` : FROM[q.why]}.` : ''}${abed(s, c) ? ' Está en la clínica.' : aware(s, c) ? '' : ' Todavía no lo nota y sigue con su vida.'}</p>`;
}
