/** What is said in the first ten minutes: a line, a reason and a button. And, at the end, what came out of what was decided. */
import { DAY, the } from '../sim/data.ts';
import { foodDays } from '../sim/economy.ts';
import { BEACH, GUIDE, cannotChoose, landed, somebody, type How } from '../sim/guide.ts';
import { costOf } from '../sim/monsters.ts';
import { get, type Citizen, type State } from '../sim/state.ts';
import { word } from '../sim/tales.ts';
import { SIDES } from '../sim/threat.ts';
import { hours } from '../sim/time.ts';
import { button, esc } from './kit.ts';

const list = (l: string[]) => (l.length > 1 ? `${l.slice(0, -1).join(', ')} y ${l.at(-1)}` : l[0] ?? '');
const card = (name: string, text: string, does = '', hot = false) => `<div class="card guide ${hot ? 'hot' : ''}"><p><b>${name}</b>${text}</p>${does ? `<div>${does}</div>` : ''}${button('unguide', '✕', { title: 'Jugar sin guía' })}</div>`;
const go = (act: string, name: string) => button(act, name, { kind: 'main' });
const option = (act: string, v: string, name: string, text: string, no = '') => `<button data-a="${act}" data-v="${v}" ${no ? 'disabled' : ''}><b>${name}</b><small>${no || text}</small></button>`;
const on = (s: State) => s.citizens.filter((c) => c.job === 'guard').map((c) => esc(c.name));

/** `stuck`: they have been looking at it for a while, so it can also be done from here. */
export function guided(s: State, stuck: boolean): string {
  const g = s.guide!, n = s.citizens.length, boat = s.skiffs.find((q) => q.id === g.boat);
  if (g.at === 'wall') return card('Aquí falta muro', 'Por este hueco entrarían. Toca lo que brilla y lo cierran.', stuck ? go('touch', 'Cerrarlo') : '');
  if (g.at === 'boat') return card(`Llega una barca con ${boat?.people ?? GUIDE.folk}`, `Huyen del hambre. Aquí queda comida para ${hours(foodDays(s))}.`,
    option('aboard', 'yes', 'Que entren', 'Más manos y más bocas') + option('aboard', 'no', 'No caben', 'Se irán, y aquí se recordará'));
  if (g.at === 'cook') return card(g.yes ? `Pronto seréis ${n + (g.who ? 0 : GUIDE.folk)} y hay una cocina` : `Sois ${n} y hay una cocina`, 'No da para todos: estáis tirando de reservas.', go('plot', 'Poner otra cocina'));
  if (g.at === 'folk') { const c = somebody(s), new_ = landed(s).includes(c); return card(new_ ? `${esc(c.name)} acaba de bajar de la barca` : `${esc(c.name)} trabaja en el muro`, new_ ? 'Se acordará de que le abristeis la puerta.' : 'Aquí cada persona tiene nombre, casa y memoria.', go('greet', `Conocer a ${esc(c.name)}`)); }
  if (g.at === 'plant') return card('Para esto estáis aquí', 'Fuera del muro todo es ceniza. Toca lo que brilla y lo plantan. Con el 80 % en verde, el valle es vuestro.', stuck ? go('touch', 'Plantar') : '');
  if (g.at === 'watch') { const k = BEACH.filter((i) => s.wall[i]).length; return card(`Muro de la playa: ${k} de ${BEACH.length}`, 'Lo levantan con lo que sacan del desguace.', button('hurry', 'Adelantar')); }
  if (g.at === 'signs') {
    const o = s.omen; if (!o) return ''; const when = hours((o.at - s.tick) / DAY);
    if (g.how) return card(g.how === 'levy' ? 'Tres vecinos van al muro' : 'La comida ya está fuera', `Llegan en ${when}.`, button('hurry', 'Adelantar'));
    const how = (k: How, name: string, text: string) => option('prepare', k, name, text, cannotChoose(s, k));
    return card(`Vienen ${o.list.length} en ${when.replace(' ', '\u00a0')}`, `Por el ${SIDES[o.side]}. Hay ${word(Math.max(1, on(s).length))} de guardia.`, how('levy', 'Llamar a tres', 'Se la juegan y aprenden') + how('bait', 'Dejarles comida', `Seis se van. ${costOf(s, 'scav').biomass} de biomasa`), true);
  }
  if (g.at === 'fight') return s.gate.some((q) => q > 0 && q < 3) ? card('Ya están aquí', 'Las puertas siguen abiertas.', go('doors', 'Cerrar las puertas'), true) : card('Aguantad', `En el muro: ${list(on(s))}.`, '', true);
  return '';
}

const at = (s: State, c: Citizen) => { const b = get(s, c.work); return c.job === 'guard' ? 'está de guardia' : c.job === 'build' ? 'levanta el muro' : c.job === 'haul' ? 'reparte por la ciudad' : b ? `trabaja en ${the(b.kind)}` : 'busca dónde ayudar'; };
/** Told with what really happened: who stood there, what came in and what became of those in the boat. */
export function firstTale(s: State): string {
  const g = s.guide!, t = s.tales.find((q) => q.id === g.tale), new_ = landed(s), stood = t ? t.who.filter((d) => d.post) : [], hero = stood.filter((d) => d.stop).sort((a, b) => b.stop - a.stop)[0], dead = t ? t.who.filter((d) => d.dead) : [];
  const came = stood.filter((d) => new_.some((c) => c.id === d.id)), l: string[] = [];
  l.push(!t ? 'Encontraron la comida y se fueron. Nadie tuvo que luchar.' : `${t.breaches ? `Abrieron una brecha${t.took ? ` y se llevaron ${t.took} de comida` : ''}, pero ya no queda ninguno.` : `El muro aguantó. ${t.fed ? `${word(t.fed)[0].toUpperCase()}${word(t.fed).slice(1)} se fueron con la comida, y el resto no pasó.` : 'No entró ninguno.'}`}${hero ? ` ${esc(hero.name)} paró a ${word(hero.stop)}.` : ''}`);
  if (dead.length) l.push(`${list(dead.map((d) => esc(d.name)))} no ${dead.length > 1 ? 'han' : 'ha'} vuelto.`);
  if (came.length) l.push(`${list(came.map((d) => esc(d.name)))} ${came.length > 1 ? 'estaban' : 'estaba'} en el muro. ${came.length > 1 ? 'Bajaron' : 'Bajó'} de la barca que dejasteis entrar.`);
  else if (new_.length) l.push(`${esc(new_[0].name)}, de la barca, ${at(s, new_[0])}.`);
  else l.push('De la barca que se fue no habéis vuelto a saber nada.');
  if (g.how === 'levy' && stood.length) l.push('Quien ha aguantado hoy golpeará más fuerte la próxima vez.');
  l.push(`Volverán en ${hours(GUIDE.next / DAY)}, y serán más.`);
  return `<div class="story end" role="dialog" aria-label="El primer ataque"><h2>${t?.breaches ? 'Entraron, y seguís aquí' : 'Vuestro primer ataque'}</h2>${l.map((q) => `<p>${q}</p>`).join('')}<footer><span></span>${button('unguide', 'Ahora mandas tú', { kind: 'main', v: 'end' })}</footer></div>`;
}
