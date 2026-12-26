/** The ground: a field's card, all the fields together and what a tile is like. */
import { ABROAD } from '../sim/data.ts';
import { CROPS, DIRTY, WEAK, around, asking, cropOf, drift, foulOf, harvest, isField, richOf, sprouting, suits } from '../sim/soil.ts';
import { active } from '../sim/rules.ts';
import { ROCK, X, isWater, type Building, type State } from '../sim/state.ts';
import { hours } from '../sim/time.ts';
import { bar, button, num, part, pct } from './kit.ts';

const sign = (n: number) => `${n > 0 ? '+' : '−'}${num(Math.abs(n), Math.abs(n) < 9.5 ? 1 : 0)}`;
/** Where it is heading, in days and not in points. */
function heading(r: number, d: number): string {
  if (d < -0.6 && r > WEAK) return `Se cansa: en ${hours((r - WEAK) / -d)} estará agotada`;
  if (d < -0.6) return 'Está agotada y sigue bajando';
  if (d > 0.6 && r < 65) return `Se recupera: en ${hours((65 - r) / d)} estará fuerte`;
  return d > 0.6 ? 'Va a más' : 'Se mantiene así';
}
export function field(s: State, b: Building): string {
  if (!isField(b)) return '';
  const now = cropOf(b), r = richOf(s, b), f = foulOf(s, b), l = around(s, b), d = drift(l), law = active(s, 'fallow'), want = suits(s, b);
  const list = CROPS.map((c) => { const e = drift(around(s, b, c)); return `<button data-a="sow" data-v="${b.id}:${c.id}" class="crop ${c === now ? 'on' : ''}" aria-pressed="${c === now}" ${law ? 'disabled' : ''}><i class="dot" style="background:${c.color}"></i><span><b>${c.name}</b><small>${c.text}</small></span><em>${pct(c.gives)}<small class="${c.foul < 0 || e.rich >= -0.6 ? 'pos' : 'neg'}">${c.foul < 0 ? 'limpia' : e.rich < -0.6 ? 'cansa' : 'repone'}</small></em></button>`; }).join('');
  return part('La tierra', bar('Fuerza', r / 100, r < WEAK) + (f >= 3 ? bar('Suciedad', f / 100, f > WEAK) : '') + `<p>${heading(r, d.rich)}. Cosecha al ${pct(harvest(s, b))}${sprouting(s, b) ? ': está brotando' : ''}.</p>${f > DIRTY ? '<p class="neg">Lo que sale está contaminado. Hay que pasarlo por el digestor.</p>' : f > 10 && d.foul > 0.6 ? `<p class="neg">Se ensucia: en ${hours((DIRTY - f) / d.foul)} no se podrá comer.</p>` : ''}`)
    + part('Qué se siembra', `${law ? '<p class="dim">Con la ley del descanso, eligen solos lo que pide la tierra.</p>' : want !== now ? `<p>La tierra pide <b>${want.name.toLowerCase()}</b>.</p>` : ''}<div class="crops">${list}</div><p class="dim">Al cambiar, tarda unas 7 horas en brotar.</p>`)
    + part('Qué le afecta <small>puntos al día</small>', `<ul class="list">${l.map((q) => `<li class="${q.see ? '' : 'flat'}">${q.see ? `<button data-a="see" data-v="${q.see}">` : ''}<span>${q.text}</span><b>${Math.abs(q.rich) > 0.05 ? `<span class="${q.rich > 0 ? 'pos' : 'neg'}">${sign(q.rich)} fuerza</span>` : ''}${Math.abs(q.rich) > 0.05 && Math.abs(q.foul) > 0.05 ? '<br>' : ''}${Math.abs(q.foul) > 0.05 ? `<span class="${q.foul < 0 ? 'pos' : 'neg'}">${sign(q.foul)} suciedad</span>` : ''}</b>${q.see ? '</button>' : ''}</li>`).join('')}</ul>`);
}
export function fields(s: State, name: (b: Building) => string): string {
  const l = s.buildings.filter(isField), ask = asking(s).length; if (!l.length) return '';
  return part('Los campos', `<ul class="list">${l.map((b) => { const c = cropOf(b), r = richOf(s, b), f = foulOf(s, b); return `<li><button data-a="see" data-v="${b.id}"><i class="dot" style="background:${c.color}"></i><span>${c.name}<small>${name(b)}</small></span><em class="${f > WEAK || r < WEAK ? 'neg' : ''}">${f > WEAK ? `Sucia ${pct(f / 100)}` : `Fuerza ${pct(r / 100)}`}</em></button></li>`; }).join('')}</ul><div class="opt">${button('sowall', ask ? `Sembrar lo que toca en ${ask} ${ask > 1 ? 'campos' : 'campo'}` : 'Cada uno tiene lo que toca', { off: !ask, kind: ask ? 'main' : undefined })}<small>Legumbres donde la tierra está cansada, girasoles donde está sucia</small></div><div class="opt">${button('overlay', 'Ver la tierra en el mapa', { v: 'soil' })}<small>Verde, fuerte. Naranja y rojo, cansada. Morado, sucia</small></div>`);
}
/** In a tile's card, and while choosing where to build. */
export const land = (s: State, i: number) => (isWater(s, i) || s.ground[i] === ROCK || X(i) >= ABROAD ? '' : `<p>Tierra al ${s.rich[i]} %${s.foul[i] > 5 ? `, <span class="${s.foul[i] > WEAK ? 'neg' : ''}">sucia al ${s.foul[i]} %</span>` : ', limpia'}</p>`);
export function plot(s: State, q: { x: number; y: number; w: number; h: number }): string { const r = richOf(s, q), f = foulOf(s, q); return `${r > 75 ? 'Tierra muy buena' : r > 45 ? 'Tierra normal' : 'Tierra cansada'}${f > DIRTY ? ', muy sucia' : f > 15 ? ', algo sucia' : ''}`; }
