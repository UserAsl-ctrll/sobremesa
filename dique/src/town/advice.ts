/** One thing at a time: what the city needs most, in a sentence, and which menu fixes it. */
import { GOOD, RANKS, SERVICE, type ServiceId, type Zone } from './data.ts';
import { meals, net, people, sites, type City, owed, big } from './city.ts';
import { hands } from './folk.ts';
import { demand, idle } from './growth.ts';
import { drought, has } from './life.ts';

export interface Tip { text: string; act: string; v: string; hot: boolean }
const tip = (text: string, act = '', v = '', hot = false): Tip => ({ text, act, v, hot });
const CALL: Record<Zone, string> = { home: 'Falta sitio para vivir: marca Viviendas', farm: 'Se come más de lo que se cultiva: marca Huertas', work: 'Hay manos libres: marca Talleres', shop: 'La Casa común no da abasto: marca Mercado' };
export function advice(c: City): Tip {
  const q = net(c), n = people(c), soon = (...l: ServiceId[]) => c.lots.some((s) => l.includes(s.kind as ServiceId) && !s.lv), h = hands(c), o = owed(c), d = demand(c), days = meals(c);
  if (c.cash < 40) return tip('La caja está vacía y nadie cobra', 'panel', 'store', true);
  if (days < 1.5) {
    const left = `Queda comida para ${days < 1 ? 'hoy' : 'un día'}`, site = c.lots.some((l) => l.kind === 'farm' && !l.lv); if (d.farm > 0 && q.free.farm.length < 4 && !site) return tip(CALL.farm, 'zone', 'farm', true);
    return h.food.now < h.food.posts ? tip(`${left}: pon más gente en las huertas`, 'panel', 'work', true) : site ? tip(`${left} y hay huertas a medio hacer: pon manos en Obras`, 'panel', 'work', true) : tip(`${left}: sube lo que se guarda y la traerá la caravana`, 'panel', 'store', true);
  }
  if (!c.auto) {
    const z = (['farm', 'home', 'work', 'shop'] as Zone[]).filter((k) => d[k] > 0.2 && q.free[k].length < 4).sort((a, b) => d[b] - d[a])[0]; if (z) return tip(CALL[z], 'zone', z);
    // Que ya haya una obra en marcha calla el aviso, pero solo mientras lo que falta no sea grave: nadie se queda a oscuras ni con sed esperando.
    if (c.light.used > 1 && c.light.home < 0.8 && (c.light.home < 0.5 || !soon('turbine', 'solar', 'battery', 'wheel'))) return tip('Hay cortes de luz', 'group', 'Energía', c.light.home < 0.5);
    if (c.water.used > c.water.made * 0.98 && c.water.home + c.water.farm < 1.8 && (c.water.farm < 0.5 || c.water.home < 0.8 || !soon('pump', 'cistern'))) return tip(drought(c) ? 'La sequía deja los campos secos' : 'No llega el agua a todos', 'group', 'Agua', c.water.home < 0.75);
  }
  const s = sites(c), low = (['wood', 'scrap', 'parts'] as const).find((g) => o[g] > 0 && c.pile[g] < 1); if (s.length && low) return tip(`Las obras esperan ${GOOD[low].one}`, 'panel', low === 'parts' ? 'store' : 'work'); if (s.length && !h.build.want) return tip('Hay obras y nadie construye', 'panel', 'work');
  if (!c.auto) { if (idle(c) > 3 && !s.length) return tip(`${idle(c)} personas sin tarea`, 'panel', 'work'); if (n > 26 && !has(c, 'square') && !soon('square')) return tip('No hay dónde juntarse al salir del trabajo', 'group', 'Encuentro'); if (c.rank && !has(c, 'clinic') && !soon('clinic')) return tip('No hay quien cure a nadie', 'group', 'Cuidar'); if (c.rank && !has(c, 'school') && !soon('school')) return tip('Los niños no tienen escuela', 'group', 'Cuidar'); if (h.land.want < 1 && n > 30) return tip('Nadie cura la tierra: pon manos en Tierra', 'panel', 'work'); }
  if (c.cash > 1500 + n * 12 && c.tax > 4) return tip('Sobra dinero en la caja: baja la aportación o construye', 'panel', 'store');
  const r = RANKS[c.rank + 1]; return r ? tip(`${r.name}: ${big(n)} de ${big(r.people)} vecinos`, 'panel', 'city') : tip(has(c, 'mother') ? 'El valle vive' : `Queda una cosa por hacer: ${SERVICE.mother.name}`, has(c, 'mother') ? 'panel' : 'group', has(c, 'mother') ? 'city' : 'Tierra');
}
