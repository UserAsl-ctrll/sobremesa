/** The first screen, the story told before playing, and the two ways it can end. */
import { names } from './scars.ts';
import { GOAL, PROLOGUE } from '../sim/valley.ts';
import { dayOf, yearOf } from '../sim/time.ts';
import type { State } from '../sim/state.ts';
import { button, esc, icon, pct } from './kit.ts';

export const NAME = ['Verdant', 'Covenant'];
/** `nights` is how far the story has gone, or -1 if it has not been begun. */
export const title = (s: State, saved: boolean, app: boolean, nights = -1): string => `<div class="title">${app ? `<button data-a="exit" class="out" aria-label="Salir a la portada">${icon('back')}</button>` : ''}<h1 aria-label="${NAME.join(' ')}">${NAME.join('<br>').toUpperCase()}</h1><div class="go"><p>${nights > 0 ? `Vas por el día ${nights} de 7` : 'Aguanta siete noches'}</p>${button('saga', nights >= 0 ? 'CONTINUAR' : 'JUGAR', { kind: 'main' })}${button('start', saved ? `Ciudad libre · día ${dayOf(s)}` : 'Ciudad libre')}</div></div>`;
export function prologue(page: number): string {
  const p = PROLOGUE[page], last = page === PROLOGUE.length - 1;
  return `<div class="story" role="dialog" aria-label="${esc(p.title)}"><h2>${p.title}</h2><p>${p.text}</p><footer>${PROLOGUE.map((_, i) => `<i class="${i === page ? 'on' : ''}"></i>`).join('')}<span></span>${last ? '' : button('skip', 'Saltar')}${button('page', last ? 'Empezar' : 'Seguir', { kind: 'main' })}</footer></div>`;
}
const nums = (l: [string, string | number][]) => `<div class="nums">${l.map(([n, v]) => `<div><b>${v}</b><small>${n}</small></div>`).join('')}</div>`;
const sums = (s: State) => nums([['Días', dayOf(s) - 1], ['Verde', pct(s.green)], ['Nacidos y llegados', Math.max(0, s.born - 28)]]);
export const won = (s: State): string => `<div class="story end" role="dialog" aria-label="El pacto verde"><h2>El pacto verde</h2><p>Año ${yearOf(s)}. ${pct(GOAL)} del valle vuelve a estar vivo, y es vuestro. ${s.citizens.length} personas lo riegan cada mañana.</p><p class="quote">No heredamos un mundo muerto. Heredamos uno al que habíamos enseñado a vivir sin nosotros. Le hemos enseñado otra cosa.</p>${names(s)}${sums(s)}<footer><span></span>${button('stay', 'Seguir en Dique', { kind: 'main' })}</footer></div>`;
export const lost = (s: State): string => `<div class="story end" role="dialog" aria-label="Fin"><h2>No queda nadie</h2><p>Aguantasteis ${dayOf(s) - 1} días. ${esc(s.log.find((l) => l.tone === 'bad' && l.text !== 'No queda nadie' && !l.text.startsWith('Muere'))?.text ?? '')}.</p>${names(s)}${sums(s)}<footer><span></span>${button('fresh', 'Otro mundo', { kind: 'main' })}</footer></div>`;
