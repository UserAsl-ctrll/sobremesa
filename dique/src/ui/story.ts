/** What has happened here and why, what is really known about it, and what is left written of the world before. */
import { ARCHIVE, NOTES, stories } from '../sim/chronicle.ts';
import type { State } from '../sim/state.ts';
import { esc, num, part } from './kit.ts';

/** The stories of the city, from the first cause to what came of it. */
export function story(s: State, when: (t: number) => string): string {
  const l = stories(s); if (!l.length) return '';
  return part('Por qué ha pasado', l.map((q) => `<ol class="chain">${q.map((e) => `<li><button data-a="spot" data-v="${e.x},${e.y}"><span class="${e.tone === 'bad' ? 'neg' : e.tone === 'good' ? 'pos' : ''}">${esc(e.text)}</span><em>${when(e.t)}</em></button></li>`).join('')}</ol>`).join(''));
}
/** Real things, earned by living through them here. */
export function notes(s: State, open: string): string {
  const l = NOTES.filter((n) => s.notes.includes(n.id)); if (!l.length) return '';
  return part(`Notas de campo <small>${num(l.length)} de ${NOTES.length}</small>`, `<ul class="list">${l.map((n) => `<li><button data-a="note" data-v="${n.id}" aria-expanded="${open === n.id}"><span>${n.title}</span></button>${open === n.id ? `<div class="dag"><p>${n.text}</p></div>` : ''}</li>`).join('')}</ul>`);
}
/** The world before, piece by piece. Each piece turns up when something like it happens again. */
export function archive(s: State, open: string): string {
  const l = ARCHIVE.filter((n) => s.archive.includes(n.id)); if (!l.length) return '';
  return part(`El archivo <small>${num(l.length)} de ${ARCHIVE.length}</small>`, `<ul class="list">${l.map((n) => `<li><button data-a="note" data-v="${n.id}" aria-expanded="${open === n.id}"><span>${n.title}</span><em>${n.year}</em></button>${open === n.id ? `<div class="dag"><p>${n.text}</p></div>` : ''}</li>`).join('')}</ul>`);
}
