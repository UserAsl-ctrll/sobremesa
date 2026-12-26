/**
 * What those outside bring against the city, and the one they send ahead to watch. Whoever is in charge of them chooses it (chief.ts).
 * They only bring one thing at a time, it shows before they come, and there is always another way of stopping them.
 */
import { dist } from './breach.ts';
import { found } from './camp.ts';
import { TEMPER, feel } from './chief.ts';
import { lately, mark } from './chronicle.ts';
import { DAY } from './data.ts';
import { route } from './path.ts';
import { D, X, Y, float, say, type Citizen, type State, type Tale } from './state.ts';
import { skill } from './tales.ts';
import { willing } from './ties.ts';
import { EARLY } from './wild.ts';

export type Trick = 'plates' | 'smoke';
/** How many attacks they look back on, what is left of each blow, and what it costs whoever goes out. */
export const CUNNING = { back: 2, blunt: 0.6, hunters: 2, hurt: 20, far: 9, shy: 0.13, most: 3 };

/** The attacks by land: those from the sea never get near the wall. */
export const raids = (s: State) => s.tales.filter((t) => t.side < 3 && !(t.came.tide && Object.keys(t.came).length < 2));
/** Who has been stopping them of late: how many the towers and how many the people. */
export function habit(s: State): { towers: number; people: number; share: number; n: number } {
  const l = raids(s).slice(-CUNNING.back), n = l.reduce((k, t) => k + t.stop, 0), towers = Math.min(n, l.reduce((k, t) => k + t.towers, 0)); return { towers, people: n - towers, share: n ? towers / n : 0.5, n: l.length };
}
/** What they bring this time: what is seen before is what comes. */
export const trickOf = (s: State): Trick | undefined => (s.wave ? s.wave.trick : s.omen?.trick);
/** What is left of a blow from a tower, or from somebody, against what they bring. */
export const blunt = (t: Trick | undefined, by: 'tower' | 'guard') => (t === (by === 'tower' ? 'plates' : 'smoke') ? CUNNING.blunt : 1);
/** After taking the bait twice running, they do not fall for it again until they have come once without it. */
export const wary = (s: State) => { const l = raids(s).slice(-2); return l.length > 1 && l.every((t) => t.fed); };

/** The last time they came this way, if they got what they wanted. */
export function luck(s: State, side: number): Tale | undefined { const t = raids(s).filter((q) => q.side === side).at(-1); return t && (t.breaches || t.took) ? t : undefined; }

// ---------------------------------------------------------------- The one who watches

/** Out of reach, on the way they will take, where somebody on foot could get to. */
export function peek(s: State, way = s.omen?.way): number {
  const p = way?.path, b = s.buildings.find((q) => q.kind === 'command'); if (!p || !b) return -1;
  for (let k = p.length - CUNNING.far; k > Math.max(0, p.length - 22); k--) if (!D(s).occ[p[k]] && route(s, b.x - 1, b.y + b.h, X(p[k]), Y(p[k]), 1, 1)) return p[k];
  return -1;
}
/** Whatever they have come to look at: the wall before an attack, or yours before leaving together. */
export const spied = (s: State) => (s.omen?.eye ? s.omen : s.chief?.ally?.eye ? s.chief.ally : undefined);
/** Two of those who know best, and whoever is on guard first. */
const hunters = (s: State) => s.citizens.filter((c) => willing(s, c) && !c.aboard && c.sick <= 0 && c.health > 50 && c.thirst < 70 && c.hunger < 75 && c.fatigue < 85).sort((a, b) => +(b.job === 'guard') - +(a.job === 'guard') || skill(b) - skill(a) || a.id - b.id).slice(0, CUNNING.hunters);
/** How long the watcher will stay. After losing one, the next leaves sooner; once one gets away, they grow bold again. */
export const stays = (s: State): number => { const o = s.omen ?? s.chief?.ally; return o ? o.at - s.tick - EARLY - DAY * CUNNING.shy * Math.min(CUNNING.most, s.wild.shy ?? 0) : 0; };
export function cannotHunt(s: State): string {
  const e = spied(s)?.eye; if (!e) return 'Ya no hay nadie mirando'; if (e.by.length) return 'Ya van a por él';
  if (stays(s) < DAY * 0.1) return 'Ya no da tiempo'; if (s.shut) return 'Con las puertas cerradas no se puede salir';
  return hunters(s).length < CUNNING.hunters ? 'No hay dos personas en condiciones' : '';
}
export function hunt(s: State): string {
  const no = cannotHunt(s); if (no) return no; const l = hunters(s); spied(s)!.eye!.by = l.map((c) => c.id);
  for (const c of l) { c.act = 'hunt'; c.path = []; c.task = null; c.wait = 0; } return '';
}
/** Sent out after the one who watches. */
export const sent = (s: State, c: Citizen): number => { const e = spied(s)?.eye; return e?.by.includes(c.id) && c.thirst < 82 && c.hunger < 88 ? e.i : -1; };
/** Every ten ticks: whether somebody has reached them, or it is time to go and tell. */
export function spy(s: State) {
  const o = spied(s), e = o?.eye; if (!o || !e) return;
  const c = s.citizens.find((q) => e.by.includes(q.id) && dist(e.i, q.x, q.y) < 1.8);
  if (c) {
    c.health -= CUNNING.hurt; float(s, c.x, c.y, 'Fuera de aquí', 'good'); feel(s, TEMPER.caught); s.wild.shy = Math.min(CUNNING.most, (s.wild.shy ?? 0) + 1);
    if (o !== s.omen) { const a = s.chief!.ally!, trap = !!a.plan; a.known = true; if (a.plan) { delete a.plan.how; a.plan.x[9] = a.plan.x[10] = 0; } const t = trap ? `${s.chief!.name} prepara una trampa` : `${s.chief!.name} va en serio`; mark(s, 'eye', `${c.name} pilla al ojeador: ${t}`, trap ? 'bad' : 'good', lately(s, ['ally'], 4), X(e.i), Y(e.i)); say(s, `${c.name} pilla al ojeador. ${t}`, trap ? 'bad' : 'good', X(e.i), Y(e.i)); back(s, e.by); delete o.eye; return; }
    delete s.omen!.trick; if (s.chief?.plan) s.chief.plan.known = true;
    const ev = mark(s, 'eye', `${c.name} echa al ojeador`, 'good', lately(s, ['wave'], 6), X(e.i), Y(e.i)); say(s, `${c.name} echa al ojeador. Vendrán a ciegas`, 'good', X(e.i), Y(e.i)); found(s, s.omen!.side, ev);
  } else if (stays(s) > 0) return;
  else { s.wild.shy = 0; if (e.by.length) say(s, 'El ojeador se ha ido antes de que llegaran', 'bad', X(e.i), Y(e.i)); }
  back(s, e.by); delete o.eye;
}
const back = (s: State, l: number[]) => { for (const q of s.citizens) if (l.includes(q.id) && q.act === 'hunt') { q.act = 'idle'; q.path = []; q.wait = 0; } };
