// Trains the network of src/sim/brain.ts: node --experimental-strip-types tools/brain/train.ts <folder with .jsonl> [--write]
// It is always measured with cities, or with ways of defending, that were kept apart. With --write, one trained with all of them goes to src/data/brain.json.
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { LEARN, NET, PLANS, SEES, chance, guess, learn, went, type Net } from '../../src/sim/brain.ts';

interface Fight { seed: number; style: string; n: number; x: number[][]; y: number[] }
const dir = process.argv[2], all: Fight[] = [];
for (const f of readdirSync(dir).filter((q) => q.endsWith('.jsonl'))) for (const l of readFileSync(`${dir}/${f}`, 'utf8').split('\n')) if (l.endsWith('}')) {
  const q = JSON.parse(l); all.push({ ...q, y: q.out.map((o: number[]) => went({ breaches: o[0], fell: o[1], took: o[2], left: o[3], who: [] })) });
}
let seen: Fight[] = all, test: Fight[] = []; const I = SEES.length;
let r = 12345; const rnd = () => { r = (Math.imul(r, 1103515245) + 12345) & 0x7fffffff; return r / 0x7fffffff; };

/** Adam over the cross entropy, with the same bends as in the game. */
function train(H: number, turns: number, decay: number): Net {
  const P = I * H + H + H + 1, w = Array.from({ length: P }, () => (rnd() - 0.5) * 0.8), m = Array(P).fill(0), v = Array(P).fill(0), rows = seen.flatMap((q) => q.x.map((x, k) => ({ x, y: q.y[k] })));
  let t = 0; w[P - 1] = 0;
  for (let e = 0; e < turns; e++) {
    for (let k = rows.length - 1; k > 0; k--) { const j = Math.floor(rnd() * (k + 1)); [rows[k], rows[j]] = [rows[j], rows[k]]; }
    const rate = 0.01 * (1 - e / turns) + 0.0005;
    for (let b = 0; b < rows.length; b += 32) {
      const g = Array(P).fill(0), l = rows.slice(b, b + 32);
      for (const { x, y } of l) {
        const s: number[] = [], h: number[] = []; let o = w[P - 1]; for (let j = 0; j < H; j++) { let q = w[I * H + j]; for (let i = 0; i < I; i++) q += w[j * I + i] * x[i]; s.push(q); h.push(q / (1 + Math.abs(q))); o += w[I * H + H + j] * h[j]; }
        const p = 0.5 + o / (2 * (1 + Math.abs(o))), d = ((p - y) / Math.max(1e-3, p * (1 - p))) / (2 * (1 + Math.abs(o)) ** 2);
        g[P - 1] += d; for (let j = 0; j < H; j++) { g[I * H + H + j] += d * h[j]; const z = (d * w[I * H + H + j]) / (1 + Math.abs(s[j])) ** 2; g[I * H + j] += z; for (let i = 0; i < I; i++) g[j * I + i] += z * x[i]; }
      }
      t++; for (let k = 0; k < P; k++) { const q = g[k] / l.length + decay * w[k]; m[k] = 0.9 * m[k] + 0.1 * q; v[k] = 0.999 * v[k] + 0.001 * q * q; w[k] -= (rate * (m[k] / (1 - 0.9 ** t))) / (Math.sqrt(v[k] / (1 - 0.999 ** t)) + 1e-8); }
    }
  }
  const R = (q: number) => Math.round(q * 1e3) / 1e3; return { n: H, a: w.slice(0, I * H).map(R), b: w.slice(I * H, I * H + H).map(R), c: w.slice(I * H + H, P - 1).map(R), d: R(w[P - 1]) };
}

const mean = (l: number[]) => l.reduce((n, v) => n + v, 0) / Math.max(1, l.length), top = (l: number[]) => l.indexOf(Math.max(...l)), S = Object.fromEntries(SEES.map((k, i) => [k, i])) as Record<string, number>;
/** How often the plans it picks go well. */
const picks = (q: Net, l: Fight[]) => mean(l.map((f) => f.y[top(f.x.map((x) => chance(x, q)))]));
/** The same, learning from each city as it goes. */
function lives(q: Net, l: Fight[], rate = LEARN.rate): number {
  const was = LEARN.rate, net = { ...NET }, got: number[] = []; LEARN.rate = rate; Object.assign(NET, q); for (const seed of new Set(l.map((f) => f.seed))) { let own: number[] = []; for (const f of l.filter((z) => z.seed === seed).sort((a, b) => a.n - b.n)) { const k = top(f.x.map((x, j) => guess(PLANS[j], x, own))); got.push(f.y[k]); own = learn(own, PLANS[k], f.x[k], f.y[k]); } } LEARN.rate = was; Object.assign(NET, net); return mean(got);
}
/** What they went by before there was a network: back to where it went well, and a trick against whoever stops most of them. */
const rule = (l: Fight[]) => mean(l.map((f) => { const w = [0, 1, 2].map((side) => { const x = f.x[side * 3]; return x[S.luck] === 1 ? 4 : 1 / (1 + x[S.tired] * 4); }), t = w[0] + w[1] + w[2], h = f.x[0][S.share], k = f.n < 2 ? 0 : h >= 0.65 ? 1 : h <= 0.35 ? 2 : 0; return w.reduce((n, v, side) => n + (v / t) * f.y[side * 3 + k], 0); }));
const loss = (q: Net, l: Fight[]) => mean(l.flatMap((f) => f.x.map((x, k) => { const p = Math.min(0.999, Math.max(0.001, chance(x, q))); return -(f.y[k] * Math.log(p) + (1 - f.y[k]) * Math.log(1 - p)); })));

/** In turns: trains without some of the cities and asks only about those. */
function turns(name: string, groups: string[], of: (q: Fight) => string) {
  const l: number[][] = []; for (const g of groups) { test = all.filter((q) => of(q) === g); seen = all.filter((q) => of(q) !== g); if (!test.length) continue; const q = train(H, TURNS, 0.001); l.push([mean(test.flatMap((f) => f.y)), rule(test), picks(q, test), lives(q, test), mean(test.map((f) => Math.max(...f.y))), loss(q, test)].map((v) => v * test.length)); if (name.startsWith('d')) console.log(`  ${g}: regla ${(l.at(-1)![1] / test.length).toFixed(2)}, red ${(l.at(-1)![2] / test.length).toFixed(2)}, aprendiendo ${(l.at(-1)![3] / test.length).toFixed(2)}`); else said.push(...test.flatMap((f) => f.x.map((x, k): [number, number] => [chance(x, q), f.y[k]]))); }
  const [any, was, net, own, most, miss] = l[0].map((_, k) => l.reduce((n, v) => n + v[k], 0) / all.length); console.log(`${name}: al azar ${any.toFixed(3)}  regla de antes ${was.toFixed(3)}  red ${net.toFixed(3)}  aprendiendo ${own.toFixed(3)}  lo mejor posible ${most.toFixed(3)}  error ${miss.toFixed(3)}`);
}
const H = 8, TURNS = 60, said: [number, number][] = [];
console.log(`${all.length} ataques, ${all.length * 9} planes, ${new Set(all.map((q) => q.seed)).size} ciudades. Cada número: cuántas veces entra el plan que elige`);
turns('ciudades que no ha visto', ['0', '1', '2', '3', '4'], (q) => String((Math.imul(q.seed, 7919) + 3) % 5));
const cut = [0, 0.15, 0.3, 0.45, 0.6, 1.01]; console.log(`  ${cut.slice(1).map((v, k) => { const l = said.filter((z) => z[0] >= cut[k] && z[0] < v); return `dice ${cut[k]}-${v}: ${mean(l.map((z) => z[1])).toFixed(2)} (${l.length})`; }).join('  ')}`);
turns('defensas que no ha visto', [...new Set(all.map((q) => q.style))], (q) => q.style);
if (process.argv.includes('--write')) { seen = all; writeFileSync(new URL('../../src/data/brain.json', import.meta.url), `${JSON.stringify(train(H, TURNS, 0.001))}\n`); }
