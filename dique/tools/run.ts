// Plays with nobody at the wheel and prints how it goes: npm run sim -- [seed] [days]
import { DAY, RES } from '../src/sim/data.ts';
import { foodDays, waterDays } from '../src/sim/economy.ts';
import { newWorld } from '../src/sim/world.ts';
import { step } from '../src/sim/sim.ts';
import { cashTotal, has, total } from '../src/sim/state.ts';
import { causes } from '../src/sim/society.ts';
const seed = +(process.argv[2] ?? 7), days = +(process.argv[3] ?? 6), s = newWorld(seed), t0 = performance.now();
for (let k = 0; k < days * DAY; k++) {
  step(s);
  if (k % (DAY / 2) === DAY / 2 - 1) {
    const acts: Record<string, number> = {}; for (const c of s.citizens) acts[c.act] = (acts[c.act] ?? 0) + 1;
    console.log(`d${(s.tick / DAY + 1).toFixed(1)} pop ${s.citizens.length} caja ${s.treasury | 0} legit ${s.legitimacy | 0} rev ${s.unrest.stage} com ${foodDays(s).toFixed(1)} agua ${waterDays(s).toFixed(1)} luz ${s.grid.ratio.toFixed(2)} bat ${s.battery | 0} cash ${(s.citizens.reduce((n, c) => n + c.cash, 0) / s.citizens.length) | 0} ${JSON.stringify(acts)}`);
  }
}
console.log('ms/tick', ((performance.now() - t0) / (days * DAY)).toFixed(3));
console.log(RES.map((r) => `${r} ${total(s, r) | 0} (+${has(s.flowIn, r) | 0} -${has(s.flowOut, r) | 0})`).join(' · '));
console.log(s.buildings.filter((b) => b.why).map((b) => `${b.kind}: ${b.why}`).join(' · '));
console.log(causes(s).slice(0, 5).map((c) => `${c.kind} ${c.n} ${c.w | 0}`).join(' · '), '| muertes', s.dead);
console.log(s.log.slice(0, 12).map((l) => l.text).join(' / '));
console.log('cuentas', Math.max(...RES.map((r) => Math.abs(total(s, r) - has(s.made, r) + has(s.used, r)))).toFixed(4), (cashTotal(s) - s.cashIn).toFixed(4));
