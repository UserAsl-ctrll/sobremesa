/**
 * What each person remembers, and what it does to them. A memory is four numbers: kind, day, who or what, and weight. It fades on its own,
 * the weakest makes room for the next one, and a few stay for life. How they feel, what they think of you and which side they are on
 * all come out of here: nothing else decides it. To add a memory: one entry in KIND.
 */
import { FAC, FACS, LAWS, LAW_IDS, SERVICES, one, type Fac } from './data.ts';
import { dayOf, say, who, type City, type Memory, type Person } from './city.ts';

/** `half`: days until it weighs half. `you`: how much of it is put down to the mayor. `side`: where it pushes them. `core`: it can stay for life. */
interface Kind { text: string; mood: number; half: number; you?: number; side?: [number, number, number, number]; core?: true; sign?: string }
export const KIND: Record<string, Kind> = {
  came: { text: 'Llegué al valle con lo puesto', mood: 10, half: 20, core: true, sign: 'idea' },
  home: { text: 'Dormí por fin bajo techo', mood: 22, half: 12, you: 8, side: [1, 1, 0, 1], core: true, sign: 'heart' }, street: { text: 'Dormí en el suelo de la Casa común', mood: -10, half: 4, you: -4, side: [2, 2, -2, 1] }, better: { text: 'Mejoramos la casa', mood: 14, half: 12, you: 3, side: [0, 1, -1, 2], core: true, sign: 'heart' },
  hungry: { text: 'Me fui a la cama sin cenar', mood: -18, half: 6, you: -10, side: [4, 1, -1, 1], sign: 'tear' }, fed: { text: 'Cené en el comedor con todos', mood: 5, half: 3, you: 1, side: [1, 0, 0, 0] },
  dark: { text: 'Pasé la noche a oscuras', mood: -7, half: 4, you: -4, side: [-1, 1, -2, 4], sign: 'bolt' }, dry: { text: 'Del grifo no salió nada', mood: -10, half: 5, you: -5, side: [1, 0, 2, 2], sign: 'drop' },
  job: { text: 'Empecé a trabajar en %l', mood: 9, half: 9, you: 2, side: [0, 1, 0, 1] }, idle: { text: 'Todo el día sin nada que hacer', mood: -5, half: 5, you: -3, side: [1, 2, -1, 1] }, tired: { text: 'Diez horas seguidas. No puedo más', mood: -5, half: 4, you: -3, side: [3, -1, 1, 0] },
  love: { text: 'Me enamoré de %p', mood: 28, half: 14, core: true, sign: 'heart' }, birth: { text: 'Nació %p', mood: 30, half: 16, core: true, sign: 'heart' }, friend: { text: '%p y yo nos hicimos amigos', mood: 9, half: 10, sign: 'note' }, chat: { text: 'Buena charla con %p', mood: 3, half: 3 },
  row: { text: 'Discutí con %p, %f', mood: -6, half: 4, sign: 'angry' }, won: { text: '%p me hizo ver las cosas de otra manera', mood: 2, half: 10, sign: 'idea' }, help: { text: '%p me echó una mano', mood: 7, half: 8, side: [2, 0, 0, 0], sign: 'heart' },
  death: { text: 'Se murió %p', mood: -34, half: 16, core: true, sign: 'tear' }, away: { text: 'Se fue %p', mood: -12, half: 8, sign: 'tear' }, sick: { text: 'Estuve en cama, con fiebre', mood: -9, half: 6, side: [1, 0, 1, 2] }, cured: { text: 'Me curaron en el consultorio', mood: 10, half: 8, you: 4, side: [1, 0, 0, 2] },
  near: { text: 'Abrieron %b en el barrio', mood: 7, half: 9, you: 4 }, razed: { text: 'Derribaron %b, al lado de casa', mood: -8, half: 9, you: -7, side: [1, -1, 1, 0], sign: 'angry' }, lost: { text: 'Derribaron mi casa', mood: -26, half: 14, you: -26, core: true, sign: 'angry' },
  yeslaw: { text: 'Salió «%w», como yo quería', mood: 8, half: 10, you: 6 }, nolaw: { text: 'Salió «%w», y yo no la quería', mood: -7, half: 10, you: -6, sign: 'angry' }, kept: { text: 'Prometiste algo a los míos y cumpliste', mood: 9, half: 16, you: 16, core: true, sign: 'heart' }, broken: { text: 'Prometiste algo a los míos y no cumpliste', mood: -8, half: 20, you: -24, core: true, sign: 'angry' },
  agreed: { text: 'Dijiste que sí a lo que pedimos', mood: 6, half: 9, you: 9 }, refused: { text: 'Dijiste que no a lo que pedimos', mood: -5, half: 8, you: -8 }, strike: { text: 'Salí a la plaza a protestar', mood: 3, half: 7, side: [1, 1, 1, 1] },
  heard: { text: 'Viniste a escucharme', mood: 7, half: 8, you: 9, sign: 'heart' },
  feast: { text: 'Bailamos hasta tarde', mood: 12, half: 7, you: 4, side: [2, 0, 0, 0], sign: 'note' }, felled: { text: 'Cortaron un árbol vivo', mood: -3, half: 6, you: -3, side: [0, -1, 4, 0] }, alive: { text: 'Planté algo donde no crecía nada', mood: 7, half: 9, side: [1, -1, 4, 0], sign: 'leaf' }, smoke: { text: 'El humo entró en casa', mood: -6, half: 5, you: -3, side: [1, -3, 3, 1] },
  learnt: { text: 'Aprendí algo que me servirá toda la vida', mood: 8, half: 14, side: [0, 0, 0, 3], core: true, sign: 'idea' }, built: { text: 'Levanté %b con mis manos', mood: 8, half: 14, side: [0, 2, 0, 1], core: true, sign: 'idea' }, turned: { text: 'Me pasé a %f', mood: 4, half: 20, core: true, sign: 'idea' }, robbed: { text: 'Pagué demasiado a la caja común', mood: -4, half: 4, you: -5, side: [-3, 3, 0, -1] }, poor: { text: 'No me llegó para comida', mood: -6, half: 5, you: -5, side: [3, 0, 0, 1] }, unpaid: { text: 'Trabajé y la caja no tenía con qué pagarme', mood: -9, half: 6, you: -10, sign: 'angry' }, turnedout: { text: 'Cerramos la puerta a gente que pedía ayuda', mood: -5, half: 12, you: -5, side: [3, 0, -2, 0] },
};
export const TRAITS = [
  { name: 'Mucho genio', mood: -2 }, { name: 'Buen humor', mood: 6 }, { name: 'Queja fácil', mood: -6 }, { name: 'Curiosidad', mood: 0 }, { name: 'Corazón grande', mood: 2 }, { name: 'Prudencia', mood: 0 }, { name: 'Cabeza en las nubes', mood: 3 }, { name: 'Madruga siempre', mood: 0 }, { name: 'De ideas fijas', mood: 0 },
];
/** How much it weighs today. */
export const weight = (m: Memory, day: number) => m[3] * 0.5 ** ((day - m[1]) / (KIND[m[0]]?.half ?? 5));

/** It happened to them. The same thing again makes it stronger, but less each time. Lo que acaba de pasar hace sitio: nunca se tira el recuerdo recién puesto. */
export function remember(c: City, p: Person, kind: string, what = 0, k = 1) {
  const d = KIND[kind], day = dayOf(c), v = d.mood * k, old = p.mem.find((m) => m[0] === kind && (m[2] === what || !what));
  if (old) { old[3] = weight(old, day) * 0.6 + v; old[1] = day; old[2] = what; } else { p.mem.push([kind, day, what, v]); if (p.mem.length > 8) { let low = 0; p.mem.slice(0, -1).forEach((m, i) => { if (Math.abs(weight(m, day)) < Math.abs(weight(p.mem[low], day))) low = i; }); p.mem.splice(low, 1); } }
  if (d.core && !p.core.some((m) => m[0] === kind && m[2] === what)) { p.core.push([kind, day, what, v]); if (p.core.length > 6) { let low = 0; p.core.forEach((m, i) => { if (Math.abs(m[3]) < Math.abs(p.core[low][3])) low = i; }); p.core.splice(low, 1); } }
  if (d.side) lean(c, p, d.side); if (d.sign) show(c, p, d.sign);
}
export const show = (c: City, p: Person, sign: string, ticks = 130) => { p.sign = sign; p.till = c.tick + ticks; };
/** What happens to somebody moves them a little. Those with fixed ideas, half as much. */
export function lean(_c: City, p: Person, side: ArrayLike<number>, k = 1) { for (const f of FACS) p.aff[f] = Math.max(0, Math.min(100, p.aff[f] + side[f] * k * (p.trait === 8 ? 0.4 : 0.8))); }

/** Whoever is thinking of it, said by them. */
export function tell(c: City, m: Memory): string {
  const n = m[2], other = who(c, n), name = other ? other.name : c.lost[n] ?? 'alguien';
  return KIND[m[0]].text.replace('%p', name).replace('%f', m[0] === 'turned' ? FAC[n]?.name ?? '' : other ? FAC[other.fac].of : 'de otra idea').replace('%b', n < 0 ? one(SERVICES[-n - 1]) : ['casas', 'una huerta', 'un taller', 'un puesto'][n] ?? 'algo').replace('%w', LAWS[LAW_IDS[n]]?.name ?? 'una ley').replace('%l', ['', 'las huertas', 'la recogida', 'las obras', 'los talleres', 'el mercado', 'los cuidados', 'la tierra'][n] ?? 'algo');
}
/** Their thoughts of you: where they start from, and every memory that is put down to the mayor. */
export function opinion(c: City, p: Person): [string, number][] { const day = dayOf(c), l: [string, number][] = []; for (const m of [...p.mem, ...p.core.filter((q) => !p.mem.some((r) => r[0] === q[0]))]) { const d = KIND[m[0]]; if (!d.you) continue; const v = d.you * 0.5 ** ((day - m[1]) / d.half); if (Math.abs(v) >= 1) l.push([tell(c, m), Math.round(v)]); } return l.sort((a, b) => Math.abs(b[1]) - Math.abs(a[1])); }

/** Once a day everybody goes over what they have lived: what they think of you, and whether they are still on the same side. When few are left, they hold together. */
export function reflect(c: City, p: Person) {
  p.opin = Math.max(0, Math.min(100, 50 + opinion(c, p).reduce((n, q) => n + q[1], 0)));
  for (const f of FACS) p.aff[f] += ((f === p.fac ? 58 : 34) - p.aff[f]) * 0.02; if (p.age < 14) return;
  const n = c.folk.filter((q) => q.fac === p.fac).length, few = n < c.folk.length * 0.14 ? 20 : 0; let top: Fac = p.fac; for (const f of FACS) if (p.aff[f] > p.aff[top]) top = f; if (top === p.fac || p.aff[top] < p.aff[p.fac] + 15 + few) return;
  const was = p.fac; p.fac = top; p.aff[top] = Math.min(100, p.aff[top] + 6); p.aff[was] -= 6; remember(c, p, 'turned', top); if (c.lead[was] === p.id) { c.lead[was] = 0; say(c, `${p.name} ${p.fam} deja ${FAC[was].name} y se pasa a ${FAC[top].name}`, 'info', p); }
}
