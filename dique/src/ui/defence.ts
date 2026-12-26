/** Where the next ones come in, whether it will hold, and the three things that can be done about it, each with how it would leave things. */
import { KIND, the } from '../sim/data.ts';
import { towersAt } from '../sim/breach.ts';
import { LEVY, best, cannotFortify, cannotLevy, cannotTower, fortCost, lit, odds, verdict, type Odds, type Step } from '../sim/defence.ts';
import { SIDES } from '../sim/threat.ts';
import { X, Y, has, type State, type Way } from '../sim/state.ts';
import { bag, bar, button, part } from './kit.ts';

export const SAYS: Record<Odds['state'], string> = { hold: 'Aguanta', tight: 'Va justo', fall: 'No aguanta', open: 'Está abierto' };
export const HUE: Record<Odds['state'], string> = { hold: '#A5D96F', tight: '#F6C95B', fall: '#FF7A5C', open: '#FF7A5C' };
const beside = (s: State, w: Way) => s.buildings.filter((b) => b.tier > 0 && b.kind !== 'pile' && !KIND[b.kind].away).sort((a, b) => Math.hypot(a.x - X(w.i), a.y - Y(w.i)) - Math.hypot(b.x - X(w.i), b.y - Y(w.i)))[0];
const count = (n: number, one: string, many: string) => (n === 1 ? `una ${one}` : n ? `${n} ${many}` : `ninguna ${one}`);
export function entrance(s: State): string {
  const o = s.omen, w = o?.way, v = verdict(s); if (!o || !w || !v) return '';
  const { now, plan } = v, b = beside(s, w), k = best(s, w, o.list), mute = towersAt(s, w).filter((t) => t.tier && (!lit(s, t) || has(t.stock, 'ammo') < 1)), busy = plan.state !== now.state || plan.wall > now.wall + 1 || plan.towers > now.towers;
  const how: [Step, string, string, string][] = [
    ['tower', 'Levantar una torre', `Dispara a siete casillas. ${bag({ concrete: 8, parts: 2 })}`, cannotTower(s, w)],
    ['fort', now.state === 'open' ? 'Cerrar el hueco' : 'Reforzar el muro', `${now.state === 'open' ? 'Muro de hormigón' : 'Un nivel más'} en ${w.l.length === 1 ? 'ese tramo' : `${w.l.length} tramos`}. ${bag(fortCost(s, w))}`, cannotFortify(s, w)],
    ['levy', `Llamar a ${LEVY} voluntarios`, 'Dejan su trabajo y vuelven cuando acabe', cannotLevy(s)],
  ];
  const one = ([id, name, text, no]: typeof how[number]) => { const q = no ? null : odds(s, w, o.list, id); return `<div class="opt">${button('brace', name, { v: id, off: !!no, kind: id === k ? 'main' : undefined })}<small>${no ? `<span class="dim">${no}</span>` : `${text}<br><b style="color:${HUE[q!.state]}">Así ${q!.state === 'tight' ? 'iría justo' : q!.state === 'hold' ? 'aguantaría' : 'aún no aguanta'}</b>`}</small></div>`; };
  return part('Por dónde entran', `<p>Por el ${SIDES[o.side]}${b ? `, junto a ${the(b.kind)}` : ''}. Ya lo han elegido.</p><div style="--tone:${HUE[now.state]}">${bar('Lo que quedará del muro', now.state === 'open' ? 0 : Math.max(0, 1 - now.share), now.state !== 'hold', SAYS[now.state])}</div>`
    + `<p class="dim">Hay ${count(now.towers, 'torre lista', 'torres listas')} y ${count(now.guards, 'persona de guardia', 'personas de guardia')}.${plan.state !== now.state ? ` Cuando acabe lo que está en obra: ${SAYS[plan.state].toLowerCase()}.` : busy ? ' Y hay más en obra.' : ''}</p>`
    + (mute.length ? `<p class="neg">${mute.length === 1 ? 'Una torre no puede disparar' : `${mute.length} torres no pueden disparar`}: ${mute.some((t) => has(t.stock, 'ammo') < 1) ? 'sin munición' : 'sin luz'}.</p>` : '')
    + (plan.state === 'hold' ? '' : how.sort((a, c) => +(c[0] === k) - +(a[0] === k)).map(one).join('')) + `<div class="opt">${button('entry', 'Ver el sitio')}</div>`);
}
