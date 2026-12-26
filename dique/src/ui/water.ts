/** The water that is coming, what can be done about it, and the card of a cistern. */
import { KIND } from '../sim/data.ts';
import { sluiceText } from '../sim/advisor.ts';
import { active } from '../sim/rules.ts';
import { drying } from '../sim/rival.ts';
import { AHEAD, LEND, SIP, cutOff, dryside, forecast, holds, isCistern, larder, rain, sluices } from '../sim/thirst.ts';
import { get, has, type Building, type State } from '../sim/state.ts';
import { hours } from '../sim/time.ts';
import { bar, button, num, part } from './kit.ts';

/** One column for each day: how long what is left would last by then. */
function columns(line: number[]): string {
  const l = line.filter((_, k) => k % 2 === 0), top = Math.max(2, ...l), W = 326 / l.length;
  return `<svg class="ahead" viewBox="0 0 326 104" role="img" aria-label="${l.map((v, k) => `${k ? `En ${k} días` : 'Hoy'}: ${hours(v)}`).join('; ')}">${l.map((v, k) => {
    const h = Math.max(3, (v / top) * 58), x = k * W + 4, dry = v < 0.6;
    return `<rect x="${x}" y="${78 - h}" width="${W - 8}" height="${h}" rx="3" fill="${dry ? '#E2572B' : '#3FA9CF'}"/><text x="${x + W / 2 - 4}" y="${72 - h}" text-anchor="middle" fill="${dry ? '#A5311A' : '#2A2523'}" font-size="13">${v < 0.05 ? '0' : num(v, 1)}</text><text x="${x + W / 2 - 4}" y="98" text-anchor="middle" fill="#5F5247" font-size="13">${k ? `+${k}` : 'Hoy'}</text>`;
  }).join('')}</svg>`;
}
export function coming(s: State): string {
  const a = forecast(s), g = sluices(s), low = a.days <= AHEAD, side = dryside(s), n = s.buildings.filter(isCistern).length, opt = (b: string, t: string) => `<div class="opt">${b}<small>${t}</small></div>`;
  const what = s.tick < 900 ? '' : `Se limpian ${num(a.make)} al día y se gastan ${num(a.use)}${a.canal ? '. El canal baja y las bombas sacan menos' : ''}`;
  const todo = (g ? opt(button('gates', 'Mover las compuertas', { v: g.join(''), kind: low ? 'main' : undefined }), `${sluiceText(s, g)}. Es lo que más agua da a las bombas estos días`) : '')
    + (side ? opt(button('tankat', 'Depósito fuera del muro', { v: side.home.id }), `${side.n === 1 ? 'Una persona se queda' : `${side.n} personas se quedan`} sin beber ni comer si cierras las puertas`) : '')
    + (low || !n ? opt(button('tool', KIND.cistern.name, { v: 'cistern' }), 'Guarda lo que sobra y recoge la lluvia') : '')
    + (low && !active(s, 'quota') ? opt(button('panel', 'Cupo de agua', { v: 'laws' }), 'Una ley: la industria bebe lo justo') : '')
    + (drying(s) ? opt(button('panel', 'Pactar el río', { v: 'rival' }), 'Sin pacto, en verano llega la mitad') : '');
  return part('Agua para los próximos días', `<p class="${low ? 'neg' : 'pos'}">${low ? `A este ritmo, sin agua en ${hours(a.days)}` : `Llega tanta como se gasta. En ${AHEAD} días no se acaba`}.</p>${columns(a.line)}${what ? `<p class="dim">${what}.</p>` : ''}`) + (todo ? part('Qué puedes hacer', todo) : '');
}
export function tank(s: State, b: Building): string {
  if (!isCistern(b)) return '';
  const v = has(b.stock, 'water'), homes = s.buildings.filter((q) => KIND[q.kind].beds && Math.abs(q.x - b.x) + Math.abs(q.y - b.y) < LEND), n = s.citizens.filter((c) => homes.some((q) => q.id === c.home)).length, out = cutOff(s).some((id) => homes.includes(get(s, id)!)), r = rain(s), food = larder(s, b);
  return part('Agua guardada', bar('Nivel', v / holds(b), v < holds(b) * 0.15, `${num(v)} de ${holds(b)}`)
    + `<p>${n ? `Cerca ${n === 1 ? 'vive una persona' : `viven ${n} personas`}: tienen agua para ${hours(v / (n * SIP))}${out ? ', aunque cierres las puertas' : ''}` : 'Nadie vive cerca. Surte a las tiendas y cocinas de alrededor'}.</p>${food ? `<p>Y ${num(has(b.stock, 'meals'))} de ${food} comidas, por si cierras las puertas.</p>` : ''}<p class="dim">${r ? `Con esta lluvia recoge ${num(r)} al día` : 'En verano no llueve: solo se llena si alguien trae agua'}. Aquí se bebe${food ? ' y se come' : ''} gratis.</p>`);
}
