/** What is waiting: the next step of the city, what has to be decided and what could be better, the most pressing first. */
import type { Goal, Tip } from '../sim/advisor.ts';
import { asks } from './calm.ts';
import { button, head, line, part } from './kit.ts';

/** How many fit without having to look for the one that matters. */
const FEW = 5;
const row = (t: Tip) => `<li><p>${line(t.text)}</p>${t.do ? button('tip', t.do, { v: t.id }) : ''}</li>`;
export function todo(l: Tip[], g?: Goal): string {
  const now = l.filter(asks), later = l.filter((t) => !asks(t)), more = later.length - FEW;
  return head('Pendiente', l.length ? 'Lo urgente avisa solo' : 'Todo al día')
    + (g ? part('Siguiente paso', `<ul class="todo"><li><p><b>${g.text}</b><br>${line(g.why)}</p>${g.build || g.panel || g.see || g.x !== undefined ? button('goal', 'Vamos', { v: g.id, kind: 'main' }) : ''}</li></ul>`) : '')
    + (now.length ? part('Por decidir', `<ul class="todo">${now.map(row).join('')}</ul>`) : '')
    + (later.length ? part('Para mejorar', `<ul class="todo">${later.slice(0, FEW).map(row).join('')}</ul>${more > 0 ? `<p class="dim">Y ${more} más, menos importante${more > 1 ? 's' : ''}.</p>` : ''}`) : '');
}
