// Attacks to learn from: node --experimental-strip-types tools/brain/play.ts <first seed> <how many> > attacks.jsonl
// Before each attack the game is saved and the nine plans are played from there, one by one, so that they can be compared with each other.
// Every city defends itself in its own way: a network that has only seen one kind of player only knows how to beat that one.
import { lead, ONLY } from '../../src/sim/bot.ts';
import { PLANS } from '../../src/sim/brain.ts';
import { HAND } from '../../src/sim/chief.ts';
import { DAY } from '../../src/sim/data.ts';
import { take, type Step } from '../../src/sim/defence.ts';
import { load, save, step } from '../../src/sim/sim.ts';
import type { State } from '../../src/sim/state.ts';
import { LEAD } from '../../src/sim/wild.ts';
import { newWorld } from '../../src/sim/world.ts';

export const STYLES: { name: string; brace?: Step[]; guard: number; hunts: boolean }[] = [
  { name: 'todo', guard: 3, hunts: true }, { name: 'nada', brace: [], guard: 3, hunts: false }, { name: 'torres', brace: ['tower'], guard: 1, hunts: false }, { name: 'gente', brace: ['levy'], guard: 8, hunts: true },
  { name: 'muro', brace: ['fort'], guard: 4, hunts: false }, { name: 'todo sin cazar', guard: 5, hunts: false }, { name: 'solo gente', brace: [], guard: 10, hunts: false }, { name: 'torres y muro', brace: ['tower', 'fort'], guard: 2, hunts: true },
];
export function turn(s: State, q: (typeof STYLES)[number]) {
  (globalThis as { calm?: boolean }).calm = !q.hunts; s.crew.guard = Math.max(q.guard, 1); const w = s.omen?.way;
  if (q.brace && s.omen) { s.omen.way = null; lead(s); if (s.omen) s.omen.way = w; if (w && s.tick % 120 === 0) for (const k of q.brace) take(s, w, k); } else lead(s);
}
/** Nothing else is needed: they are in. */
const inside = (s: State) => !!s.wave && (s.wave.breaches > 0 || !!s.wave.fell || !!s.wave.took);
if (process.argv[1]?.endsWith('play.ts')) {
  const from = +process.argv[2], n = +(process.argv[3] ?? 1), days = +(process.argv[4] ?? 26); ONLY.push('none'); let seen: number[][] | null = null, r = 1;
  // The city goes on with any of the plans, so that there is a bit of everything behind it.
  HAND.plan = (_s, x) => { seen = x; r = Math.imul(r ^ (r >>> 13), 1274126177) + 77; return ((r >>> 8) % 9 + 9) % 9; };
  for (let seed = from; seed < from + n; seed++) {
    const s = newWorld(seed), q = STYLES[seed % STYLES.length]; r = seed * 7919;
    while (s.tick < DAY * days && s.citizens.length > 4) {
      step(s); turn(s, q);
      if (!seen || s.omen || !s.chief?.plan || s.nextWave - s.tick > LEAD + 1 || s.foes.length) continue;
      const x: number[][] = seen, text = save(s), out: number[][] = []; seen = null;
      for (const p of PLANS) {
        const u = load(text), was = u.tales.length; u.chief!.plan = { ...p, sure: 0, x: x[0] }; u.side = p.side; let k = 0;
        for (; k < LEAD + DAY * 1.1 && u.tales.length === was && !inside(u); k++) { step(u); turn(u, q); if (u.omen && u.omen.eye && !q.hunts) delete u.omen.eye; }
        const t = u.tales.length > was ? u.tales.at(-1)! : null; out.push(inside(u) ? [u.wave!.breaches, u.wave!.fell ?? 0, Math.round(u.wave!.took ?? 0), 0, 0] : t ? [t.breaches, t.fell, t.took, Math.round(t.left * 100) / 100, t.who.filter((d) => d.dead).length] : [0, 0, 0, 1, 0]);
      }
      console.log(JSON.stringify({ seed, style: q.name, n: s.tales.length, x, out }));
    }
  }
}
