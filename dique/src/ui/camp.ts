/** Their camp: three ways of dealing with it, each with who goes, what it costs and what comes of it, said before anybody leaves. */
import { CAMP, WAYS, cannotGo, force, keepers, luckOf, party, spoils, toll, wounds, type Way3 } from '../sim/camp.ts';
import { DAY } from '../sim/data.ts';
import { SIDES } from '../sim/threat.ts';
import type { Citizen, State } from '../sim/state.ts';
import { hours } from '../sim/time.ts';
import { bag, button, esc, head, part, pct } from './kit.ts';

const NAME: Record<Way3, string> = { raid: 'Asaltarlo', steal: 'Robarles', deal: 'Pagarles' };
const GOING: Record<Way3, string> = { raid: 'a asaltarlo', steal: 'a robarles', deal: 'a cerrar un trato' };
const list = (l: Citizen[]) => (l.length > 1 ? `${l.slice(0, -1).map((c) => esc(c.name)).join(', ')} y ${esc(l.at(-1)!.name)}` : esc(l[0]?.name ?? ''));
const good = (t: string) => `<b class="pos">${t}</b>`, bad = (t: string) => `<b class="neg">${t}</b>`;
/** What will come of it. It is worked out with the same numbers that decide it. */
function comes(s: State, k: Way3, l: Citizen[]): string {
  if (k === 'deal') return `${good('El próximo ataque no viene')}. ${bad('Los Cimentadores −6')}`;
  if (k === 'raid') { const f = force(s, l), n = `${wounds(f)} de salud menos cada persona`; return f >= 1 ? `${good('Ganan')}, con ${n}. Traen ${bag(spoils(s, k))} y el próximo ataque será ${good('la mitad')}` : `${bad('Pierden')}: son demasiados. ${n[0].toUpperCase()}${n.slice(1)}, y nada a cambio`; }
  return `${good(`${Math.round(luckOf(s, l) * 10)} de cada 10 veces`)} no los ven: traen ${bag(spoils(s, k))} y el próximo ataque será un ${pct(1 - CAMP.thin.steal)} menor. Si los ven, ${bad(`−${CAMP.hurt} de salud`)} y nada`;
}
/** The one that makes most sense now. */
function best(s: State): Way3 | undefined { const l = WAYS.filter((k) => !cannotGo(s, k)); return l.includes('raid') && force(s, party(s, 'raid')) >= 1.2 ? 'raid' : s.omen && l.includes('deal') ? 'deal' : l.find((k) => k === 'steal') ?? l.find((k) => k === 'deal') ?? undefined; }
function option(s: State, k: Way3, main: boolean): string {
  const no = cannotGo(s, k), l = party(s, k), again = s.wild.gone?.[k] ?? 0;
  return `<div class="opt">${button('camp', NAME[k], { v: k, off: !!no, kind: main ? 'main' : undefined })}<small>${no ? `<span class="dim">${no}</span>` : `${l.length === 1 ? 'Va' : 'Van'} ${list(l)}${k === 'deal' ? `. Se lleva ${bag(toll(s, k))}` : '.'}<br>${comes(s, k, l)}.${again ? `<br><span class="dim">${{ raid: 'Tras el último asalto lo guardan mejor', steal: 'Desde el último robo vigilan más', deal: 'Cada trato sale más caro' }[k]}</span>` : ''}`}</small></div>`;
}
export function camp(s: State): string {
  const q = s.camp; if (!q) return head('Su campamento', 'Ya no están ahí') + part('Qué ha pasado', '<p>Han recogido y se han ido. Si pilláis a otro ojeador, sus huellas os llevarán al siguiente.</p>');
  const n = keepers(s), where = `Lo ${n === 1 ? 'guarda uno' : `guardan ${n}`}, por el ${SIDES[q.side]}`;
  if (q.go) {
    const l = s.citizens.filter((c) => q.go!.by.includes(c.id));
    return head('Su campamento', where) + part('Tu gente', `<p>${list(l)} ${l.length === 1 ? 'ha ido' : 'han ido'} ${GOING[q.go.how]}. ${q.go.at ? 'Ya están allí.' : q.go.near ? 'Esperan a que lleguen todos.' : 'Van de camino.'}</p>${l[0] ? button('follow', 'Seguirlos', { v: l[0].id }) : ''}`);
  }
  const m = best(s), left = WAYS.filter((k) => !cannotGo(s, k)), few = s.foes.length && n < 4;
  return head('Su campamento', where) + part('Qué hacer', `<p>De aquí salen los que os atacan. Se irán en ${hours(Math.max(0, q.until - s.tick) / DAY)}. Solo da tiempo a una cosa.</p>`
    + (few ? '<p class="pos">Los demás están en tu muro: casi no queda nadie guardándolo.</p>' : '')
    + (s.omen && left.length ? `<p class="neg">Vienen en ${hours((s.omen.at - s.tick) / DAY)}. Quien vaya quizá no llegue a tiempo al muro.</p>` : '')
    + [...WAYS].sort((a, b) => +(b === m) - +(a === m)).map((k) => option(s, k, k === m)).join(''));
}
/** The way in from the page of what lives outside. */
export const nearby = (s: State) => (s.camp ? part('Su campamento', `<p>${s.camp.go ? 'Hay gente tuya de camino.' : 'Sabéis dónde está, y aún no saben que lo sabéis.'}</p>${button('panel', s.camp.go ? 'Ver cómo van' : 'Decidir qué hacer', { v: 'camp', kind: 'main' })}`) : '');
