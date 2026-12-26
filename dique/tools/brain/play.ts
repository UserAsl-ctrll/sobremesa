// Attacks to learn from: node --experimental-strip-types tools/brain/play.ts <first seed> <how many> > attacks.jsonl
// Before each attack the game is saved and the nine plans are played from there, one by one, so that they can be compared with each other.
// With `upriver` as fourth argument, the attacks are on the other city: whoever proposes an alliance has to know how strong it is.
// Every city defends itself in its own way: a network that has only seen one kind of player only knows how to beat that one.
import { lead, ONLY } from '../../src/sim/bot.ts';
import { LESS, PLANS, look } from '../../src/sim/brain.ts';
import { HAND } from '../../src/sim/chief.ts';
import { DAY } from '../../src/sim/data.ts';
import { take, type Step } from '../../src/sim/defence.ts';
import { found } from '../../src/sim/rival.ts';
import { load, save, step } from '../../src/sim/sim.ts';
import type { State } from '../../src/sim/state.ts';
import { launch } from '../../src/sim/threat.ts';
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
/** How it ended for those who came, or how it stands if they are already in. */
const result = (u: State, was: number) => { const t = u.tales.length > was ? u.tales.at(-1)! : null; return inside(u) ? [u.wave!.breaches, u.wave!.fell ?? 0, Math.round(u.wave!.took ?? 0), 0, 0] : t ? [t.breaches, t.fell, t.took, Math.round(t.left * 100) / 100, t.who.filter((d) => d.dead).length] : [0, 0, 0, 1, 0]; };
if (process.argv[1]?.endsWith('play.ts') && process.argv[5] === 'upriver') {
  const from = +process.argv[2], n = +process.argv[3], days = +process.argv[4]; let r = from * 7919; const roll = (k: number) => { r = Math.imul(r ^ (r >>> 13), 1274126177) + 77; return ((r >>> 8) % k + k) % k; };
  for (let seed = from; seed < from + n; seed++) {
    const s = newWorld(seed); found(s); let day = 7;
    while (s.tick < DAY * days && s.rival && s.rival.citizens.length > 4) {
      step(s); lead(s); const c = s.rival; if (!c || c.foes.length || s.tick < DAY * day) continue; day += 2.5;
      const text = save(c), size = 8 + roll(32), x = look(c, () => size), out = PLANS.map((p) => { const u = load(text), was = u.tales.length; u.autoWaves = false; launch(u, Math.max(1, Math.round(size * (p.how ? LESS : 1))), p.side, undefined, undefined, p.how); for (let k = 0; k < DAY * 1.1 && u.tales.length === was && !inside(u); k++) { step(u); lead(u); } return result(u, was); });
      console.log(JSON.stringify({ seed: seed + 1000, style: 'Cabecera', n: c.tales.length, x, out }));
    }
  }
} else if (process.argv[1]?.endsWith('play.ts')) {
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
        out.push(result(u, was));
      }
      console.log(JSON.stringify({ seed, style: q.name, n: s.tales.length, x, out }));
    }
  }
}
