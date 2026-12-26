/** Who buys where: the list of shops with their people, and what each one says about its district. */
import { DAY } from '../sim/data.ts';
import { FAR, LOW, brief, districts, isOutlet, left } from '../sim/supply.ts';
import { get, type Building, type Citizen, type State } from '../sim/state.ts';
import { hours } from '../sim/time.ts';
import { bar, button, part } from './kit.ts';

type Name = (b: Building) => string;
const lasts = (d: number) => (d < 0.04 ? 'nada' : d > 9 ? 'de sobra' : hours(d)), folk = (n: number) => (n === 1 ? 'Una persona' : `${n} personas`);
export function supply(s: State, name: Name): string {
  const r = districts(s), l = r.list, bad = l.find((d) => d.n && left(d) < LOW), first = s.first ? get(s, s.first) : undefined, lone = r.lone.reduce((n, h) => n + h.n, 0);
  const now = first ? `<p class="pos">Lo primero, ${name(first)}.</p>${button('first', 'Repartir como siempre', { v: first.id })}` : bad ? `<div class="opt">${button('first', `Llevar primero a ${name(bad.b)}`, { v: bad.b.id, kind: 'main' })}<small>${folk(bad.n)} ${bad.n === 1 ? 'compra' : 'compran'} allí. ${left(bad) < 0.04 ? 'No queda nada' : `Queda para ${lasts(left(bad))}`}</small></div>` : '';
  return part('Dónde compra la gente', `<ul class="list">${l.map((d) => `<li><button data-a="see" data-v="${d.b.id}"><span>${name(d.b)}<small>${d.n ? `${folk(d.n)}, hasta ${hours(d.walk / DAY)} andando` : 'Todos tienen otra más cerca'}</small></span><em class="${d.n && left(d) < LOW ? 'neg' : ''}">${brief(d)}</em></button></li>`).join('')}</ul>${lone ? `<p class="neg">${folk(lone)} no ${lone === 1 ? 'puede' : 'pueden'} llegar a ninguna tienda.</p>` : ''}${now}<div class="opt">${button('overlay', 'Ver las distancias en el mapa', { v: 'reach' })}<small>Verde, cerca. Rojo, demasiado lejos para ir con sed</small></div>`);
}
export function district(s: State, b: Building): string {
  if (!isOutlet(s, b)) return ''; const d = districts(s).list.find((q) => q.b === b); if (!d) return '';
  const on = s.first === b.id, scale = (v: number) => Math.min(1, v / 1.5);
  return part('Su gente', (d.n ? `<p>${folk(d.n)} ${d.n === 1 ? 'tiene' : 'tienen'} aquí su tienda más cercana. ${d.n === 1 ? 'Tarda' : 'Quien vive más lejos tarda'} ${hours(d.walk / DAY)} andando.</p>${bar('Agua', scale(d.water), d.water < LOW, lasts(d.water))}${d.food >= 0 ? bar('Comida', scale(d.food), d.food < LOW, lasts(d.food)) : ''}` : '<p class="dim">Todos tienen otra más cerca.</p>') + (d.coming ? `<p class="pos">Vienen de camino ${Math.round(d.coming)} de agua y comida.</p>` : '')
    + `<div class="opt">${button('first', on ? 'Aquí va lo primero' : 'Llevar aquí primero', { v: b.id, on })}<small>${on ? 'Se quita solo cuando esté llena' : 'Los repartidores la llenan antes que a ninguna otra'}</small></div>`);
}
/** What someone carries for the road, and how far their shop is. */
export function pocket(c: Citizen): string {
  const w = c.flask ?? 0, m = c.snack ?? 0, t = c.away ?? 0; if (!w && !m && t <= FAR) return '';
  const has = [w ? `${w === 1 ? 'una cantimplora' : `${w} cantimploras`}` : '', m ? `${m === 1 ? 'una comida' : `${m} comidas`}` : ''].filter(Boolean).join(' y ');
  return `<p class="${t > DAY / 3 && !has ? 'neg' : ''}">${t > FAR ? `Su tienda queda a ${hours(t / DAY)} andando. ` : ''}${has ? `Lleva ${has}.` : 'No lleva nada para el camino.'}</p>`;
}
