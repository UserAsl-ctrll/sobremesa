import { DAY, SEASON_DAYS } from './data.ts';
import type { State } from './state.ts';

export const dayOf = (s: State) => Math.floor(s.tick / DAY) + 1;
export const hourOf = (s: State) => ((s.tick % DAY) / DAY) * 24;
export const seasonOf = (s: State) => Math.floor(s.tick / DAY / SEASON_DAYS + s.seasonShift) % 4;
/** 0 at night, 1 at noon. */
export const sunOf = (s: State) => Math.max(0, Math.sin(((hourOf(s) - 6) / 14) * Math.PI));
export const nightOf = (s: State) => hourOf(s) >= 22 || hourOf(s) < 6;
export const hours = (d: number) => (d < 1 ? `${Math.max(1, Math.round(d * 24))} h` : d.toFixed(1) === '1.0' ? '1 día' : `${d.toFixed(1).replace('.0', '').replace('.', ',')} días`);
/** The first spring of a game is that of 2091. */
export const yearOf = (s: State) => 2091 + Math.floor((dayOf(s) - 1) / 24);
