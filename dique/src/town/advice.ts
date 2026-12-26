/** One thing at a time: what the city needs most, in a sentence, and which menu fixes it. */
import { RANKS, SERVICE, type Care, type ServiceId, type Zone } from './data.ts';
import { net, people, type City } from './city.ts';
import { care, tally } from './life.ts';

export interface Tip { text: string; act: string; v: string; hot: boolean }
const tip = (text: string, act = '', v = '', hot = false): Tip => ({ text, act, v, hot });
const CALL: Record<Zone, string> = { home: 'Hay gente que quiere venir: pinta viviendas', work: 'Falta trabajo: pinta talleres cerca de las ruinas', farm: 'La comida viene de fuera: pinta huertas', shop: 'No hay dónde comprar: pinta tiendas junto a las casas' };
export function advice(c: City): Tip {
  const q = net(c), folk = people(c), soon = (id: ServiceId) => c.lots.some((l) => l.kind === id && !l.lv), my = !c.auto;
  if (c.red) return tip('Números rojos: sube impuestos, recorta o pide un préstamo', 'panel', 'money', true);
  if (my) {
    if (c.power.used > c.power.made * 0.94 && !soon('turbine') && !soon('solar') && !soon('generator')) return tip(c.power.used > c.power.made ? 'Falta luz: pon aerogeneradores, placas o un generador' : 'La luz va justa', 'group', 'Luz y agua', c.power.used > c.power.made);
    if (c.water.used > c.water.made * 0.94 && !soon('pump')) return tip(c.water.used > c.water.made ? 'Falta agua: pon una bomba junto al río' : 'El agua va justa', 'group', 'Luz y agua', c.water.used > c.water.made);
    const z = (['home', 'work', 'farm', 'shop'] as Zone[]).filter((k) => c.want[k] > 0.25 && q.free[k].length < 6).sort((a, b) => c.want[b] - c.want[a])[0]; if (z) return tip(CALL[z], 'zone', z);
    if (c.rank) {
      if (c.waste > folk * 1.5 && !soon('recycler')) return tip('La basura se queda en la calle: hace falta una recicladora', 'group', 'Luz y agua');
      const homes = c.lots.filter((l) => l.n); for (const [id, k, t] of [['clinic', 'health', 'Hay barrios sin médico'], ['school', 'school', 'Hay barrios sin escuela: nadie pasa de peón'], ['fire', 'fire', 'Hay barrios sin bomberos'], ['guard', 'safe', 'Hay barrios sin guardia']] as [ServiceId, Care, string][]) { if (c.rank < SERVICE[id].rank || soon(id)) continue; const bare = homes.reduce((n, l) => n + (care(c, l, k) < 0.25 ? l.n : 0), 0); if (bare > 60 && bare > folk * 0.35 && c.cash > SERVICE[id].cost) return tip(t, 'group', 'Cuidar'); }
    }
  }
  const t = tally(c), idle = t.hands.reduce((a, b) => a + b, 0) - t.work; if (folk > 80 && idle > t.work * 0.35) return tip(`${idle} personas sin trabajo`, my ? 'zone' : 'panel', my ? 'work' : 'rule');
  const r = RANKS[c.rank + 1]; return r ? tip(`${r.name}: ${folk.toLocaleString('es')} de ${r.people.toLocaleString('es')} vecinos`, 'panel', 'rule') : tip('Capital del valle', 'panel', 'rule');
}
