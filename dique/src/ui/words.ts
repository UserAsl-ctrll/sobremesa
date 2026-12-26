/** The city said in plain Spanish: places, what each person is about, and what a thing costs. */
import { FAC, FACS, GOOD, GOODS, NAMES, SERVICE, type Pile, type Views } from '../town/data.ts';
import { get, isZone, type City, type Lot, type Person } from '../town/city.ts';

const LA = new Set(['Casa común', 'Bomba del río', 'Noria', 'Escuela', 'Casa de arreglos', 'Plaza', 'Cabaña', 'Casa', 'Torre jardín', 'Tienda', 'Galería', 'Huerta', 'Granja vertical']), LAS = new Set(['Placas solares', 'Baterías']);
export const nameOf = (l: Pick<Lot, 'kind' | 'lv'>) => (isZone(l.kind) ? NAMES[l.kind][Math.max(1, l.lv)] : SERVICE[l.kind].name);
export const the = (l: Pick<Lot, 'kind' | 'lv'>) => { const n = nameOf(l); return `${LA.has(n) ? 'la' : LAS.has(n) ? 'las' : 'el'} ${l.kind === 'hall' ? n : n.toLowerCase()}`; };
const to = (l: Lot) => `a ${the(l)}`.replace(/^a el /, 'al ');
export const full = (p: Person) => `${p.name} ${p.fam}`;
/** What somebody is doing right now. */
export function doing(c: City, p: Person): string {
  const l = p.to ? get(c, p.to) : undefined, go = p.path.length > 0, wood = p.load === 'wood';
  switch (p.act) {
    case 'sleep': return go ? 'Se va a dormir' : p.inn ? 'Duerme' : 'Duerme en el suelo';
    case 'work': return l ? (go ? `Va a trabajar ${to(l)}` : `Trabaja en ${the(l)}`) : 'Trabaja';
    case 'fetch': return 'Va al almacén a por material';
    case 'haul': return p.load && p.n < 0.1 ? 'Va al almacén a por chatarra' : p.load ? `Lleva ${Math.max(1, Math.round(p.n))} de ${GOOD[p.load].one}${l ? ` ${to(l)}` : ''}` : 'Lleva material';
    case 'gather': return go ? `Va a por ${wood ? 'madera seca' : 'chatarra'}` : wood ? 'Corta árboles muertos' : 'Rebusca en las ruinas';
    case 'build': return go ? 'Va a la obra' : l && l.left > 0 ? `Levanta ${the({ kind: l.kind, lv: l.next })}` : 'Trabaja en una obra';
    case 'land': return go ? 'Va a curar tierra muerta' : 'Cura la tierra'; case 'plant': return go ? 'Lleva un plantón' : 'Planta en su rato libre';
    case 'shop': return go ? 'Va a comprar comida' : 'Compra comida'; case 'learn': return go ? 'Va a la escuela' : 'Está en clase';
    case 'rest': return go ? 'Vuelve a casa' : 'Descansa en casa'; case 'talk': return go ? 'Va a ver a los suyos' : 'Charla un rato';
    case 'strike': return 'Protesta ante la Casa común'; case 'come': return 'Llega al valle con lo puesto'; case 'leave': return 'Se va del valle'; default: return 'Mira qué hace';
  }
}
const svg = (t: string) => `<svg viewBox="0 0 24 24" aria-hidden="true">${t}</svg>`;
export const GLYPH: Record<string, string> = {
  food: svg('<path fill="#8CC152" d="M12 21C5 19 4 11 6 5c5 0 9 3 9 8 2-3 4-3 6-3 0 6-3 10-9 11z"/><path fill="none" d="M8 9c2 3 3 6 4 11"/>'), wood: svg('<path fill="#B07A3A" d="M3 9l12-4 6 5v7l-12 4-6-5z"/><circle cx="7" cy="14.500" r="2.600" fill="#E3BC85"/>'), scrap: svg('<path fill="#B9836D" d="M10 3h4l.6 2.600 2.500-.9 2.600 3.500-1.800 2 1.800 2.200-2.600 3.600-2.500-1L14 18h-4l-.6-2.900-2.500.9-2.600-3.500 1.800-2.200-1.800-2L6.900 4.700l2.500.9z"/><circle cx="12" cy="10.500" r="2.600" fill="#F7ECD3"/>'), parts: svg('<path fill="#5FA9B8" d="M12 3l8 4.500v9L12 21l-8-4.500v-9z"/><path fill="none" d="M4 7.500l8 4.500 8-4.500M12 12v9"/>'),
  zones: svg('<path fill="#5FA845" d="M3 3h8v8H3z"/><path fill="#D9B92B" d="M13 3h8v8h-8z"/><path fill="#DB6E2B" d="M3 13h8v8H3z"/><path fill="#3F8FC4" d="M13 13h8v8h-8z"/>'), things: svg('<path fill="#F7F2E4" d="M4 10h16v11H4z"/><path fill="#5FA845" d="M2.500 10.500L12 3l9.500 7.500z"/><path fill="#7CC4D8" d="M9.500 14h5v7h-5z"/>'), work: svg('<path fill="#9C6B41" d="M10.500 9h3v12h-3z"/><path fill="#A7A9A6" d="M4 4h13l3 3-3 3H4z"/>'), store: svg('<path fill="#D09A55" d="M3 8h18v13H3z"/><path fill="#B07A3A" d="M2 4h20v5H2z"/><path fill="none" d="M9.500 13h5"/>'),
  sides: svg('<circle cx="8" cy="8" r="4.500" fill="#7DB93A"/><circle cx="16" cy="8" r="4.500" fill="#EE7A28"/><circle cx="8" cy="16" r="4.500" fill="#C2456B"/><circle cx="16" cy="16" r="4.500" fill="#4F86E0"/>'), city: svg('<path fill="#A9CF55" d="M2 21c2-9 6-13 10-13s8 4 10 13z"/><path fill="#9C6B41" d="M11 9h2v8h-2z"/><circle cx="12" cy="7" r="4.800" fill="#5FA845"/>'),
  roads: svg('<path fill="#B9B3A6" d="M8 3h8l5 18H3z"/><path fill="none" stroke="#F7ECD3" d="M12 5v3M12 11v3M12 17v3"/>'), avenue: svg('<path fill="#B9B3A6" d="M6 3h12l4 18H2z"/><path fill="#7FA24A" d="M11 3h2l1 18h-4z"/>'), wipe: svg('<path fill="#C8413A" d="M4 8l5-5 6 6-5 5z"/><path fill="#9C6B41" d="M12.500 11.500l2-2 7 7-2.500 2.500z"/><path fill="none" d="M3 21h9"/>'),
  sun: svg('<circle cx="12" cy="12" r="5" fill="#FFC526"/><path fill="none" d="M12 2v2.500M12 19.500V22M2 12h2.500M19.500 12H22M5 5l1.700 1.700M17.300 17.300L19 19M19 5l-1.700 1.700M6.700 17.300L5 19"/>'), moon: svg('<path fill="#E9E3C8" d="M15 3a9 9 0 1 0 6 13A8 8 0 0 1 15 3z"/>'), cloud: svg('<path fill="#F7F2E4" d="M7 18a4.500 4.500 0 0 1 0-9 6 6 0 0 1 11.500 1.500A3.800 3.800 0 0 1 18 18z"/>'), rain: svg('<path fill="#DCE6EA" d="M7 14a4 4 0 0 1 0-8 6 6 0 0 1 11.500 1.500A3.300 3.300 0 0 1 18 14z"/><path fill="none" stroke="#2F7FB0" d="M8 17l-1 3M12.500 17l-1 3M17 17l-1 3"/>'), storm: svg('<path fill="#9FB0BA" d="M7 13a4 4 0 0 1 0-8 6 6 0 0 1 11.500 1.500A3.300 3.300 0 0 1 18 13z"/><path fill="#FFC526" d="M13 12l-4 5h3l-1.500 5 5.500-6.500h-3z"/>'), heat: svg('<circle cx="12" cy="12" r="6.500" fill="#F08A2A"/><path fill="none" d="M12 1.500v2M12 20.500v2M1.500 12h2M20.500 12h2"/>'),
};
export const dot = (f: number) => `<i class="dot" style="background:${FAC[f as 0].color}"></i>`;
/** Who would be glad of it and who would not, with their name for whoever does not see the colour. */
export const views = (v: Views) => { const up = FACS.filter((f) => v[f] > 0), no = FACS.filter((f) => v[f] < 0), l = (a: typeof up) => a.map((f) => dot(f) + FAC[f].name.replace('La ', '')).join(' '); return up.length || no.length ? `<span class="vw">${up.length ? `<span>＋ ${l(up)}</span>` : ''}${no.length ? `<span>− ${l(no)}</span>` : ''}</span>` : ''; };
/** What it takes, in red what is not there yet. */
export const costs = (need: Pile, have?: Pile) => GOODS.filter((g) => need[g] > 0).map((g) => `<span class="gd${have && have[g] < need[g] ? ' neg' : ''}" title="${GOOD[g].name}">${GLYPH[g]}${Math.ceil(need[g])}</span>`).join('');
