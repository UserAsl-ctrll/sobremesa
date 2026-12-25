/** Bare test dummies, so walls and towers can be measured without depending on the story. */
import { KIND } from '../src/sim/data.ts';
import type { ThreatAdapter } from '../src/sim/threat.ts';
export const synthetic: ThreatAdapter = {
  id: 'synthetic',
  profiles: { WallBreaker: { hp: 70, speed: 0.07, reach: 1, damage: 14, every: 12 }, Swarm: { hp: 24, speed: 0.13, reach: 1, damage: 4, every: 8 }, Siege: { hp: 90, speed: 0.05, reach: 5, damage: 22, every: 40 } },
  spawnVectors: () => [{ x: 62, y: 92 }, { x: 62, y: 22 }, { x: 82, y: 92 }],
  attraction: (_s, b) => KIND[b.kind].signal * (0.5 + b.eff) + (b.tier >= 3 ? b.bio / 60 : 0),
  compose: (n) => Array.from({ length: n }, (_, k) => (k % 5 === 4 ? 'Siege' : k % 3 === 0 ? 'WallBreaker' : 'Swarm')),
};
