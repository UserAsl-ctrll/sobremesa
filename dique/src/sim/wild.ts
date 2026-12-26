/** What is known about what lives outside (src/data/monsters.json), what draws it, and the marks it leaves. Nothing here changes anything. */
import DATA from '../data/monsters.json' with { type: 'json' };
import { DAY, VITAL, type Bag } from './data.ts';
import type { ThreatAdapter } from './threat.ts';
import { X, Y, type Building, type Foe, type State, type Way } from './state.ts';
import { GOAL, rents } from './valley.ts';

export type BeastId = 'scav' | 'ram' | 'weaver' | 'siphon' | 'tide';
export interface Beast {
  id: BeastId; name: string; many: string; short: string; one: string; color: string; /** The current it hurts most. */ faction: string; /** Raids that go by before it shows up. */ from: number;
  profile: { hp: number; speed: number; reach: number; damage: number; every: number; way?: 'climb' | 'wade' }; loot: Bag;
  sign: string; text: string; stop: string; counter: { name: string; text: string; cost: Bag; likes: Record<string, number> };
}
export const BEASTS = DATA.beasts as unknown as Beast[], ORIGIN = DATA.origin;
export const beast = (id: string) => BEASTS.find((b) => b.id === id);
export const named = (b: Beast, n: number) => `${n} ${n === 1 ? b.one : b.short}`;
/** «6 carroñeros y 2 arietes». */
export function roll(l: string[]): string {
  const t = BEASTS.map((b) => [b, l.filter((p) => p === b.id).length] as const).filter((q) => q[1]).map(([b, n]) => named(b, n));
  return t.length > 1 ? `${t.slice(0, -1).join(', ')} y ${t.at(-1)}` : t[0] ?? `${l.length} intrusos`;
}

// ---------------------------------------------------------------- What draws them, from 0 to 1

/** Living land, greenhouses and a wet canal. */
export const bio = (s: State) => Math.min(1, (s.green / GOAL) * 0.65 + Math.min(0.2, s.buildings.filter((b) => b.kind === 'greenhouse' && b.tier > 0).length * 0.04) + (s.canal.level.reduce((n, v) => n + Math.min(100, v), 0) / 400) * 0.15);
/** Everything that hums. Whatever the company rents you is also a beacon. */
export const net = (s: State) => Math.min(1, (quiet(s) ? 0 : (s.grid.supply + s.grid.burn) / 130) + (rents(s, 'grid') ? 0.2 : 0) + (rents(s, 'watch') ? 0.2 : 0));
/** Rented seed, more so when it is owed. */
export const trail = (s: State) => (rents(s, 'seed') ? 0.35 : 0) + (s.corp?.miss ? 0.5 : 0);

// ---------------------------------------------------------------- What they leave

/** Everything that hums is switched off until they go. */
export const quiet = (s: State) => !!s.wild.ready.siphon;
/** What a siphon leaves without light around it. */
export const GLOOM = 5;
export const siphons = (s: State): Foe[] => s.foes.filter((f) => f.profile === 'siphon' && f.latched);
export const dim = (s: State, b: Building, l = siphons(s)) => (quiet(s) && !VITAL.includes(b.kind) && b.kind !== 'habitat' && b.kind !== 'tower') || l.some((f) => Math.abs(f.x - b.x - b.w / 2) + Math.abs(f.y - b.y - b.h / 2) < GLOOM + 1);
export const jammed = (s: State, r: number) => s.wild.jam[r] > s.tick;
export const slagged = (s: State, i: number) => s.wild.slag.some((q) => Math.abs(X(q.i) - X(i)) < 3 && Math.abs(Y(q.i) - Y(i)) < 3);
/** What spores can take hold of. */
export const soft = (b: Building) => b.tier > 0 && (b.kind === 'solar' || b.kind === 'greenhouse' || b.tier === 4);
export const mouldy = (s: State) => s.buildings.filter((b) => b.spore);
/** What is on its way, soonest first. The sea only sends its own with a storm. */
export interface Coming { at: number; side: number; list: string[]; way?: Way | null }
export function coming(s: State): Coming[] {
  const l: Coming[] = []; if (s.omen) l.push(s.omen);
  if (s.front && s.autoWaves && s.wild.n >= beast('tide')!.from) l.push({ at: s.front, side: 3, list: Array(surf(s)).fill('tide') });
  return l.sort((a, b) => a.at - b.at);
}
export const surf = (s: State) => Math.min(9, 2 + Math.floor(s.wild.n / 2));
export const fresh = () => ({ n: 0, met: [] as string[], ready: {} as Record<string, number>, jam: [0, 0, 0, 0], slag: [] as { i: number; until: number }[], loot: [] as { x: number; y: number; bag: Bag }[], harm: {} as Record<string, number>, sea: false });
/** Who decides what attacks. It lives here, away from everything, so any file can be loaded first. */
export const den: { is?: ThreatAdapter } = {};
/** How long before they arrive the signs show. */
export const LEAD = DAY * 0.8;
/** How long before, the guard goes to its place and the towers get light before anything else. */
export const EARLY = DAY * 0.2;
