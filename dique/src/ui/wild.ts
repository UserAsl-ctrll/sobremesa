/** What lives outside: what is coming, what can be done about it, what draws them and what is known of each. */
import { DAY, KIND, RES_INFO, type Res } from '../sim/data.ts';
import { SIDES } from '../sim/threat.ts';
import { get, type Building, type Foe, type State } from '../sim/state.ts';
import { cannotReady, costOf, isReady } from '../sim/monsters.ts';
import { currentOf } from '../sim/rules.ts';
import { hours } from '../sim/time.ts';
import { BEASTS, ORIGIN, beast, bio, coming, mouldy, net, roll, trail, type Beast } from '../sim/wild.ts';
import { nearby } from './camp.ts';
import { rules } from './chief.ts';
import { learnt } from './cunning.ts';
import { entrance } from './defence.ts';
import { bag, bar, button, head, num, part } from './kit.ts';

const by = (side: number) => (side === 3 ? 'por el mar' : `por el ${SIDES[side]}`);
/** «Los Cimentadores +5». What each one thinks of it, before doing it. */
const likes = (b: Beast) => Object.keys(b.counter.likes).map((k) => `<span class="${b.counter.likes[k] > 0 ? 'pos' : 'neg'}">${currentOf(k).name} ${b.counter.likes[k] > 0 ? '+' : '−'}${Math.abs(b.counter.likes[k])}</span>`).join(' ');
function card(s: State, b: Beast, n: number): string {
  const no = cannotReady(s, b.id), on = isReady(s, b.id), c = costOf(s, b.id);
  return `<div class="serve beast ${on ? 'mine' : ''}" style="--tone:${b.color}"><h4><canvas class="mug" data-beast="${b.id}" width="40" height="34"></canvas><b>${b.many}</b><span>${n}</span></h4><p>${b.stop}.</p><div class="opt">${button('ready', on ? 'Preparado' : b.counter.name, { v: b.id, off: !!no, kind: no ? undefined : 'main' })}<small>${on ? b.counter.text : `${b.counter.text}. ${Object.keys(c).length ? bag(c) : 'No gasta nada'} ${likes(b)}${no ? `<br><span class="neg">${no}</span>` : ''}`}</small></div></div>`;
}
export function wild(s: State): string {
  const l = coming(s), here = s.foes.filter((f) => !f.away), ill = mouldy(s), all = [...here.map((f) => f.profile), ...l.flatMap((c) => c.list)];
  const when = here.length ? `Ya están aquí: ${roll(here.map((f) => f.profile))}` : l[0] ? `${roll(l[0].list)} ${by(l[0].side)}, en ${hours((l[0].at - s.tick) / DAY)}` : s.autoWaves && s.nextWave > s.tick ? `Nada a la vista. Vendrán en ${hours((s.nextWave - s.tick) / DAY)}` : 'Nada a la vista';
  return head('Lo de fuera', when)
    + (ill.length ? part('Esporas', `<p>${ill.length === 1 ? 'Hay un edificio parado' : `Hay ${ill.length} edificios parados`}: ${ill.map((b) => KIND[b.kind].name.toLowerCase()).join(', ')}.</p>${cut(ill.length > 1, 0)}`) : '')
    + (here.length ? '' : entrance(s)) + rules(s) + nearby(s) + learnt(s)
    + (all.length ? part('Con cada uno', BEASTS.filter((b) => all.includes(b.id)).map((b) => card(s, b, all.filter((p) => p === b.id).length)).join('')) : '')
    + part('Qué los atrae', bar('El verde y el agua', bio(s), bio(s) > 0.66) + '<p class="dim">Trae tejedores y arietes, y hace los ataques más grandes.</p>' + bar('La luz y el ruido', net(s), net(s) > 0.5) + '<p class="dim">Trae sifones. Las antenas que alquila Meridiano les sirven de baliza.</p>' + bar('La semilla alquilada', Math.min(1, trail(s)), trail(s) > 0.5) + `<p class="dim">Trae carroñeros y tejedores. ${s.corp?.miss ? 'La debes, y se nota mucho más.' : 'Si la debes, mucho más.'}</p>`)
    + part('Lo que sueltan', `<ul class="list">${(['tainted', 'scrap', 'conductors', 'cores'] as Res[]).map((r) => `<li class="flat"><i class="dot" style="background:${RES_INFO[r].color}"></i><span>${RES_INFO[r].name}<small>${{ tainted: 'Un digestor la limpia', scrap: 'La que más, los arietes', conductors: 'De los sifones', cores: 'Con tres, la semilla de Meridiano es vuestra' }[r as 'cores']}</small></span></li>`).join('')}</ul><p class="dim">Se recoge cuando acaba el ataque.</p>`);
}
const cut = (many: boolean, id: number) => `<div class="opt">${button('prune', many ? 'Podar todos' : 'Podar', { v: id, kind: 'main' })}<small>Vuelve ya, pero pierde la cosecha, el verde y parte de las placas. <span class="neg">Coro Verde −3</span></small></div><p class="dim">Si esperas, se seca en tres días. Mientras tanto puede pasar al de al lado.</p>`;
export const spores = (b: Building): string => (b.spore ? part('Esporas', `<p>Está parado.</p>${cut(false, b.id)}`) : b.filter ? part('Biofiltro', `<p>Aguanta ${b.filter === 1 ? 'un tejedor' : `${b.filter} tejedores`} más.</p>`) : '');

export function creature(s: State, f: Foe): string {
  const b = beast(f.profile); if (!b) return head('Intruso');
  const g = get(s, f.goal), does = f.away ? (f.bag ? 'Huye con lo que ha cogido' : 'Se vuelve por donde vino') : f.latched ? 'Se está bebiendo la luz' : f.goal < 0 ? 'Va a por una compuerta' : g ? `Va a por: ${KIND[g.kind].name.toLowerCase()}` : f.via !== undefined ? 'Va a romper el muro' : 'Busca por dónde entrar';
  return head(b.name, does) + `<section><canvas class="mug big" data-beast="${b.id}" width="40" height="34"></canvas>${bar('Aguante', f.hp / f.maxHp, true)}<p>${b.text}.</p><p><b>Cómo se para.</b> ${b.stop}.</p>${f.bag ? `<p>Lleva ${bag(f.bag)}</p>` : ''}${button('panel', 'Prepararse', { v: 'wild', kind: 'main' })}</section>`;
}
/** Their pages in the book: only the ones already met. */
export const bestiary = (s: State, open: string): string => part(`Lo que vive fuera <small>${s.wild.met.length} de ${BEASTS.length}</small>`, `<p>${ORIGIN}</p><ul class="list">${BEASTS.map((b) => { const on = s.wild.met.includes(b.id), v = `b-${b.id}`; return `<li><button data-a="note" data-v="${v}" ${on ? `aria-expanded="${open === v}"` : 'disabled'}>${on ? `<canvas class="mug" data-beast="${b.id}" width="40" height="34"></canvas>` : '<i class="dot"></i>'}<span>${on ? b.many : 'Aún no los habéis visto'}</span>${on ? `<em>${currentOf(b.faction).name}</em>` : ''}</button>${on && open === v ? `<div class="dag"><p>${b.text}.</p><p><b>Cómo se paran.</b> ${b.stop}.</p><p class="dim">Quien más lo sufre: ${currentOf(b.faction).name}. Aguanta ${num(b.profile.hp)}. Suelta ${bag(b.loot)}</p></div>` : ''}</li>`; }).join('')}</ul>`);
