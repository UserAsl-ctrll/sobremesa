/** An attack, told by what each one did in it. Every sentence comes from something that was written down while it happened. */
import { DAY, the } from '../sim/data.ts';
import { GRIT, PLATE, cannotCarve, fallen, grit, hero, up, veterans, word } from '../sim/tales.ts';
import { SIDES } from '../sim/threat.ts';
import { BRINGS } from './cunning.ts';
import { taught } from './ties.ts';
import { BEASTS, roll } from '../sim/wild.ts';
import type { Citizen, Deed, State, Tale } from '../sim/state.ts';
import { hours } from '../sim/time.ts';
import { BRASS } from '../render/scars.ts';
import { bag, button, esc, head, part, pct } from './kit.ts';

const ago = (s: State, t: number) => { const d = (s.tick - t) / DAY; return d < 0.04 ? 'ahora' : `hace ${hours(d)}`; };
const ORD = ['', 'primer', 'segundo', 'tercer', 'cuarto', 'quinto', 'sexto', 'séptimo', 'octavo', 'noveno', 'décimo'];
const nth = (n: number) => (ORD[n] ? `${ORD[n]} ataque` : `ataque número ${n}`);
const some = (n: number) => (n === 1 ? 'Un ataque' : `${n} ataques`);
const and = (l: string[]) => (l.length > 1 ? `${l.slice(0, -1).join(', ')} y ${l.at(-1)}` : l[0] ?? '');
const kind = (id: string) => { const b = BEASTS.find((q) => q.id === id); return b ? `${id === 'tide' ? 'una' : 'un'} ${b.one}` : 'algo de fuera'; };
const roll_ = (t: Tale) => roll(Object.entries(t.came).flatMap(([id, n]) => Array<string>(n).fill(id)));

/** What happened, in the order it is told: what came and how it went, who stood there, and who is missing. */
export function telling(t: Tale): string[] {
  const post = t.who.filter((d) => d.post), n = post.length + t.more, h = hero(t), dead = fallen(t), came = Object.values(t.came).reduce((a, b) => a + b, 0), went: string[] = [], stood: string[] = [], gone: string[] = [];
  went.push(`${came === 1 ? 'Vino' : 'Vinieron'} ${roll_(t)} por el ${SIDES[t.side]}${t.trick ? `, con ${BRINGS[t.trick]} contra ${t.trick === 'plates' ? 'las torres' : 'la guardia'}` : ''}.`);
  if (!t.breaches) went.push(t.left > 0.95 ? 'Al muro ni lo tocaron.' : t.left < 0.3 ? `Al muro le quedaba un ${pct(t.left)}.` : `El muro quedó al ${pct(t.left)}.`);
  else went.push(`Abrieron ${t.breaches === 1 ? 'una brecha' : `${t.breaches} brechas`}${t.fell ? ` y ${t.fell === 1 ? 'cayó un edificio' : `cayeron ${t.fell} edificios`}` : ''}${t.took ? `. Se llevaron ${t.took} de comida` : ''}.`);
  stood.push(n > 1 ? `Había ${n} personas en el muro.` : n ? `En el muro solo estaba ${post[0].name}.` : t.towers ? 'No llegó nadie al muro. Dispararon las torres.' : 'No había nadie en el muro.');
  // Whoever left their trade to be there goes first: nobody was paying them for that.
  const called = post.filter((d) => d.left), d = called.find((q) => q.stop > 0) ?? called[0];
  if (d) stood.push(`${d.name} dejó ${the(d.left!)} para estar allí${d.stop ? `, y paró a ${word(d.stop)}` : ''}.`);
  if (h && h !== d) stood.push(`${h.name} paró a ${word(h.stop)}${h.nth === 1 ? ' en su primer ataque' : h.nth > 2 ? `. Era su ${nth(h.nth)}` : ''}.`);
  // Why some of them were there at all.
  const for_ = post.find((q) => q.vow), new_ = post.find((q) => q.by && q.nth === 1); if (for_) stood.push(`${for_.name} subió por ${for_.vow}.`); else if (new_) stood.push(`${new_.name} había aprendido de ${new_.by}.`);
  if (n && t.towers > 1) stood.push(`Las torres, a ${word(t.towers)}.`);
  for (const q of dead.slice(0, 3)) gone.push(`${q.name} no volvió${q.post ? (q.nth > 1 ? `. Era su ${nth(q.nth)}` : '. Era la primera vez') : '. No estaba de guardia'}${q.hurt ? `, y le alcanzó ${kind(q.hurt)}` : ''}.`);
  if (dead.length > 3) gone.push(`Tampoco ${and(dead.slice(3).map((q) => q.name))}.`); else if (!dead.length && n > 1) gone.push('Volvieron todos.');
  return [went, stood, gone].filter((q) => q.length).map((q) => q.join(' '));
}
/** How it ended, in three or four words. */
const end = (t: Tale) => { const d = fallen(t).length; return `${t.breaches ? 'Entraron' : 'El muro aguantó'}${d ? `. ${d === 1 ? 'Alguien no volvió' : `${d} no volvieron`}` : ''}`; };
export const row = (s: State, t: Tale) => `<li><button data-a="tale" data-v="${t.id}"><i class="dot" style="background:${up(s, t) ? BRASS : '#8C8A80'}"></i><span>${esc(t.name)}<small>${end(t)}</small></span><em>${ago(s, t.t)}</em></button></li>`;

const did = (d: Deed) => (d.dead ? (d.post ? `No volvió. ${d.stop ? `Paró a ${word(d.stop)}` : `Era su ${nth(d.nth)}`}` : 'No estaba de guardia') : `${d.stop ? `Paró a ${word(d.stop)}` : 'Estuvo ahí'}${d.left ? `, venía de ${the(d.left).replace(/^el /, 'l ')}`.replace('de l ', 'del ') : ''}`);
export function tale(s: State, t: Tale): string {
  const no = cannotCarve(s, t), set = up(s, t);
  return head(esc(t.name), ago(s, t.t)) + telling(t).map((q) => `<p class="lead">${esc(q)}</p>`).join('')
    + (set ? part('Sus nombres', `<p class="pos">Están en el muro. Quien defienda ese tramo pega un ${pct(GRIT.names)} más.</p>`)
      : t.who.length ? part('Sus nombres', `<div class="opt">${button('carve', 'Ponerlos en el muro', { v: t.id, off: !!no, kind: 'main' })}<small>${no ? `<span class="dim">${no}</span>` : `Quien defienda ese tramo pegará un ${pct(GRIT.names)} más. Si el muro cae ahí, la placa se pierde. ${bag(PLATE)}`}</small></div>`) : '')
    + (t.who.length ? part('Quién estuvo', `<ul class="list">${t.who.map((d) => { const c = s.citizens.find((q) => q.id === d.id), in_ = `<span>${esc(d.name)}<small>${did(d)}</small></span>`; return c ? `<li><button data-a="who" data-v="${d.id}">${in_}</button></li>` : `<li class="flat">${in_}</li>`; }).join('')}</ul>${t.more ? `<p class="dim">Y ${t.more} más.</p>` : ''}`) : '')
    + `<section>${button('ground', 'Ver el sitio', { v: t.id })}</section>`;
}
/** For the page of what is remembered: the attacks, and those who have stood through most of them. */
export function attacks(s: State): string {
  const l = [...s.tales].reverse(), v = veterans(s).slice(0, 5);
  return (l.length ? part('Los ataques', `<ul class="list">${l.slice(0, 5).map((t) => row(s, t)).join('')}</ul>`) : '')
    + (v.length ? part('Quien más ha aguantado', `<ul class="list">${v.map((c) => `<li><button data-a="who" data-v="${c.id}"><span>${esc(c.name)}<small>${some(c.stood!)}${c.stopped ? `. Paró a ${word(c.stopped)}` : ''}</small></span></button></li>`).join('')}</ul>`) : '');
}
/** In someone's own card. */
export function served(s: State, c: Citizen): string {
  const more = taught(s, c); if (s.school?.id === c.id) return more; if (!c.stood) return more && part('En el muro', more); const l = s.tales.filter((t) => t.who.some((d) => d.id === c.id)).reverse().slice(0, 3);
  return part('En el muro', `<p>${some(c.stood)}${c.stopped ? `. Ha parado a ${word(c.stopped)}` : ''}. <span class="pos">Pega un ${pct(Math.abs(grit(c) - 1))} ${grit(c) < 1 ? 'más flojo' : 'más fuerte'}.</span></p>${more}${l.length ? `<ul class="list">${l.map((t) => row(s, t)).join('')}</ul>` : ''}`);
}
/** What a stretch of wall has written on it. */
export const written = (s: State, i: number): string => { const t = s.tales.find((q) => q.plate === i); return t ? part('En la placa', `<p class="lead">${and(t.who.map((d) => esc(d.name)))}</p><ul class="list">${row(s, t)}</ul>`) : ''; };
/** For the last page. */
export const longest = (s: State): string => { const c = veterans(s)[0]; return c ? `<p><b>Quien más aguantó.</b> ${esc(c.name)}, ${some(c.stood!).toLowerCase()}</p>` : ''; };
