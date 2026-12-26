/** The land, and the outpost already living on it when you arrive. */
import { ABROAD, BASIC, DAY, KIND, N, NAMES, TOWNS, WALLS, ZONES, type Bag, type Kind, type TownKind } from './data.ts';
import { boxes } from './path.ts';
import { firstSoil } from './soil.ts';
import { firstLife } from './valley.ts';
import { hash, int, next, noise } from './rng.ts';
import { CANAL, D, FERTILE, PAVE, ROCK, RUINS, SEA, at, isWater, newBarge, register, type Building, type Citizen, type State } from './state.ts';
import { fresh } from './wild.ts';
import { wallMax } from './scars.ts';

/** The outpost sits on three terraces that step down to a quay, with a canal falling through the middle. x goes down to the sea. */
const T = { x0: 44, y0: 38, x1: 87, y1: 77 }, STREETS = [45, 58], LEVEL = [12, 8, 4, 1];
const EDGE = [56, 68, 79];
/** The cliffs step in and out, except where a street or the canal goes through. */
const SWAY = [[0, 1], [-1, 0, 1], [-1, 0]];
export const edgeAt = (k: number, y: number) => EDGE[k] + (Math.abs(y - 45) < 2 || Math.abs(y - 58) < 2 || Math.abs(y - 52) < 3 ? 0 : SWAY[k][Math.floor(hash(k, Math.floor(y / 3), 17) * SWAY[k].length)]);
/** The two gaps the wall starts with: the beach and the north. */
export const GAPS = [...[80, 81, 82, 83, 84].map((x) => at(x, 74)), ...[70, 71, 72, 73].map((x) => at(x, 40))];
const terrace = (x: number, y = 45) => LEVEL[EDGE.filter((_, k) => x >= edgeAt(k, y)).length];
/** Streets go down one step per tile instead of jumping. */
const ramp = (x: number) => { for (let k = 0; k < 3; k++) if (x >= EDGE[k] - 2 && x < EDGE[k] + 2) { const n = LEVEL[k] - LEVEL[k + 1]; return Math.max(LEVEL[k + 1], LEVEL[k] - Math.min(n, x - EDGE[k] + 3)); } return terrace(x); };

export function terrain(s: State) {
  const k = s.seed % 997;
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
    const i = at(x, y), away = Math.max(T.y0 - y, y - T.y1, 0), free = Math.min(1, away / 6), wild = (noise(y / 7, 2, k) - 0.5) * 14 * free;
    const coast = 87 + (noise(y / 9, 3, k) - 0.35) * 16 * free, sea = x - coast, cy = 52 + (x < 44 ? Math.round(Math.sin((44 - x) / 6 + k) * Math.min(6, (44 - x) * 0.35)) : 0), off = Math.abs(y - cy);
    let e = terrace(Math.round(x + wild), y), g = 0;
    // Outside, single steps instead of tall cliffs here and there, so there is always a way along the coast.
    if (x < 44 + wild * 0.4) e = Math.min(15, 15 - (noise(x / 9, y / 9, k) > 0.72 ? 1 : 0));
    const quay = y >= 44 && y <= 68;
    if (sea >= 0) { g = SEA; e = 0; }
    else if (x >= edgeAt(2, y)) { g = quay ? PAVE : sea > -5 ? 1 : 0; e = 1; }
    else if (sea > -5 && away > 0) { g = 1; e = 1; }
    if (off < 2 && x >= 24 && sea < 0) { g = CANAL; e = x >= EDGE[2] ? 0 : Math.max(0, (x < 44 ? 14 : terrace(x)) - 1); }
    else if (STREETS.includes(y) && x >= 44 && x < 87) e = ramp(x);
    if (g === 0) {
      if (noise(x / 8, y / 8, k + 5) > 0.68 && away > 2) g = FERTILE;
      else if ((x < 43 && noise(x / 5, y / 5, k + 7) > 0.62) || (noise(x / 5, y / 5, k + 7) > 0.8 && away > 2)) g = ROCK;
      if (x >= 69 && x <= 76 && y >= 62 && y <= 69) g = RUINS;
      if (away > 6 && noise(x / 7, y / 7, k + 9) > 0.82) g = RUINS;
    }
    // The camp by the southern shore.
    if (x >= 74 && x <= 84 && y >= 94 && y <= 104) { e = 1; g = x <= 78 && y >= 98 ? ROCK : 0; } else if (x > 84 && x < 98 && y >= 92 && y <= 106) { g = SEA; e = 0; }
    s.elev[i] = e; s.ground[i] = g;
    const wood = 0.05 + noise(x / 9, y / 9, k + 11) * 0.3, town = away === 0 && x >= 44;
    s.tree[i] = (g === 0 || g === FERTILE || g === ROCK) && hash(x, y, k) < (town ? 0.12 : g === ROCK ? 0.12 : wood) ? 1 + Math.floor(hash(x, y, 4) * 9) : 0;
  }
}

export function blank(seed: number): State {
  const n = N * N;
  return {
    v: 1, seed, rng: seed | 0, tick: Math.floor(DAY * 0.3), id: 1,
    elev: new Uint8Array(n), ground: new Uint8Array(n), tree: new Uint8Array(n), road: new Uint8Array(n), wall: new Uint8Array(n), wallHp: new Float32Array(n), gate: new Uint8Array(n), zone: new Uint8Array(n), traffic: new Float32Array(n), life: new Uint8Array(n), rich: new Uint8Array(n), foul: new Uint8Array(n), green: 0, chapter: 0, tend: true, free: false, corp: null,
    buildings: [], citizens: [], carts: [], barges: [], towns: [], skiffs: [], side: seed % 3, news: DAY * 4.6, raiders: [], prowl: DAY * 7, front: 0, harbor: false, foes: [], tales: [], omen: null, wild: fresh(), works: [], fallen: [], holes: [], scars: [], stain: {},
    treasury: 900, tax: 0.12, subsidy: 0, cap: 2, wage: 9, crew: { haul: 9, build: 3, guard: 3 },
    policy: ZONES.map(() => ({ curfew: false, ration: 0 as const, tax: 0, repair: 1 })),
    battery: 6000, grid: { supply: 0, demand: 0, solar: 0, wind: 0, burn: 0, ratio: 1 },
    canal: { level: [70, 60, 60, 60], gate: [1, 1, 1, 1], flow: [32, 32, 32, 32], broken: [] }, flood: new Float32Array(n), head: 1, surge: null, surges: 0, shut: null, spill: -9999,
    storm: 0, blackout: 0, seasonShift: 0, autoWaves: true, nextWave: DAY * 4.9, waveSize: 5, alarm: 0, wave: null,
    unrest: { stage: 0, share: 0, hold: 0, site: -1, calm: 0 }, legitimacy: 70, laws: [], bill: null, charter: 'assembly', settle: 0, trust: {}, chron: [], notes: [], archive: [], rival: null, pact: null, convoys: [], pass: 1, groups: [], quiet: {}, forced: -DAY * 9,
    made: {}, used: {}, cashIn: 900, cashOut: 0, flowIn: {}, flowOut: {}, dead: 0, born: 0, died: {},
    log: [], floats: [], done: [], lost: false,
  };
}

/** Why it cannot go there, or nothing if it can. */
export const sizeOf = (kind: Kind, turned = false) => (turned ? { w: KIND[kind].h, h: KIND[kind].w } : { w: KIND[kind].w, h: KIND[kind].h });
export function cannotPlace(s: State, kind: Kind, x: number, y: number, turned = false): string {
  const d = D(s), k = { ...KIND[kind], ...sizeOf(kind, turned) };
  if (x + k.w > ABROAD) return 'Esa isla es de otros';
  if (x < 1 || y < 1 || x + k.w >= N || y + k.h >= N) return 'Fuera del mapa';
  let lo = 99, hi = 0, near = !k.needs;
  for (let v = y - 1; v <= y + k.h; v++) for (let u = x - 1; u <= x + k.w; u++) {
    const i = at(u, v), in_ = u >= x && u < x + k.w && v >= y && v < y + k.h;
    if (k.needs === 'water' && !in_ && isWater(s, i)) near = true;
    if (k.needs === 'canal' && !in_ && s.ground[i] === CANAL && s.elev[i] > 0) near = true;
    if (!in_) continue;
    if (isWater(s, i)) return 'Aquí hay agua';
    if (d.occ[i]) return 'Ya hay un edificio';
    if (s.flood[i] > 0.1) return 'Está inundado';
    if (s.wall[i]) return 'Ya hay un muro';
    if (s.road[i]) return 'Taparía la calle';
    if (s.scars.some((q) => q.stone === i)) return 'Aquí hay un recuerdo';
    if (k.needs === 'rock' && s.ground[i] === ROCK) near = true;
    if (k.needs === 'ruins' && s.ground[i] === RUINS) near = true;
    lo = Math.min(lo, s.elev[i]); hi = Math.max(hi, s.elev[i]);
  }
  if (hi - lo > 1) return 'Demasiada pendiente';
  if (near && boxes(s, x, y, k.w, k.h)) return 'No dejaría pasar a la gente';
  return near ? '' : k.needs === 'water' ? 'Tiene que tocar el agua' : k.needs === 'canal' ? 'Tiene que tocar el canal' : k.needs === 'rock' ? 'Tiene que ir sobre roca' : 'Tiene que ir sobre ruinas';
}

export { ABROAD };
/** Raises the islands and puts a village on each. Also for games saved before there were any. */
export function isles(s: State) {
  for (const kind of Object.keys(TOWNS) as TownKind[]) {
    const { x, y } = TOWNS[kind], { w, h } = KIND[kind], cx = x + w / 2 - 0.5, cy = y + h / 2 - 1.2;
    for (let v = y - 8; v < y + h + 6; v++) for (let u = x - 6; u < x + w + 6; u++) {
      const i = at(u, v), d = Math.hypot((u - cx) / (w / 2 + 2.6), (v - cy) / (h / 2 + 2.6)) + (noise(u / 3, v / 3, s.seed % 997 + 31) - 0.5) * 0.55, own = u >= x && u < x + w && v >= y && v < y + h;
      // In front there is always water deep enough to tie up a barge.
      const quay = v >= y + h && u >= x - 1 && u <= x + w, land = own || (d < 1 && !quay), e = !land ? 0 : own ? 1 : kind === 'lighthouse' && d < 0.72 && v < y ? 3 : 1;
      s.ground[i] = !land ? SEA : own ? 1 : e > 1 || (kind === 'lighthouse' && d < 0.85) ? ROCK : kind === 'wreck' ? (noise(u / 2, v / 2, 41) > 0.66 ? ROCK : 1) : d < 0.62 ? 0 : 1; s.elev[i] = e; s.road[i] = s.wall[i] = 0;
      // Nothing grows in front of the houses.
      s.tree[i] = land && !own && s.ground[i] !== 1 && (u < x || v < y || s.ground[i] === ROCK) && hash(u, v, 23) < 0.45 ? 1 + Math.floor(hash(u, v, 4) * 9) : 0;
    }
    const b = place(s, kind, x, y, 2);
    s.towns.push({ id: b.id, kind, trust: 40, folk: 14, owed: 0, stock: Object.fromEntries(Object.entries(TOWNS[kind].gives).map(([r, n]) => [r, n * 1.5])), want: { ...TOWNS[kind].wants }, ask: null, helped: -9999, traded: 0 });
  }
}

/** Where the company's platform stands, out at sea. Also for games saved before anyone had seen it. */
export const RIG = { x: 106, y: 15 };
export function rig(s: State) {
  const k = KIND.platform; for (let y = RIG.y; y < RIG.y + k.h; y++) for (let x = RIG.x; x < RIG.x + k.w; x++) { const i = at(x, y); s.ground[i] = 1; s.elev[i] = 1; s.tree[i] = 0; }
  place(s, 'platform', RIG.x, RIG.y, 2);
}
export function place(s: State, kind: Kind, x: number, y: number, tier = 0, turned = false): Building {
  const k = { ...KIND[kind], ...sizeOf(kind, turned) }, hp = 80 + k.w * k.h * 30;
  const b: Building = {
    id: s.id++, kind, x, y, w: k.w, h: k.h, turned, tier, hp, maxHp: hp, bio: tier === 4 ? 85 : tier === 3 ? 30 : 0, cond: 100, stock: {}, cash: k.business ? 60 : 0, prices: {}, mode: 'on', throttle: 1, priority: 1, floor: 0, pin: false,
    recipe: 0, cycle: 0, eff: 0, power: 1, present: 0, staff: 0, why: '', site: tier ? null : { to: 1, need: { ...k.cost }, got: {}, progress: 0, work: 60 + k.w * k.h * 25 }, ledger: [],
  };
  if (b.cash && s.tick > DAY * 0.31) { b.cash = Math.min(60, Math.max(0, s.treasury)); s.treasury -= b.cash; } else s.cashIn += b.cash;
  for (let v = y; v < y + k.h; v++) for (let u = x; u < x + k.w; u++) { s.tree[at(u, v)] = 0; s.road[at(u, v)] = 0; }
  if (kind !== 'pile') s.fallen = s.fallen.filter((f) => f.x >= x + k.w || f.x + f.w <= x || f.y >= y + k.h || f.y + f.h <= y);
  s.buildings.push(b);
  register(s, b);
  return b;
}
/** One that nobody else here has, while there are any left. */
function newName(s: State, k: number): string { for (let n = 0; n < NAMES.length; n++) { const q = NAMES[(k + n) % NAMES.length]; if (!s.citizens.some((c) => c.name === q)) return q; } return NAMES[k]; }
export function person(s: State, x: number, y: number): Citizen {
  const c: Citizen = {
    id: s.id++, x, y, path: [], face: 1, moving: false, carry: null, task: null, name: newName(s, int(s, NAMES.length)), job: 'work', home: 0, work: 0, cash: 40,
    hunger: next(s) * 40, thirst: next(s) * 40, fatigue: next(s) * 30, exposure: 0, health: 100, sick: 0, immune: 0, memory: [], act: 'idle', target: 0, until: 0, wait: 0, grief: 0, group: 0,
  };
  s.cashIn += c.cash; s.citizens.push(c); s.born++;
  return c;
}

export function newWorld(seed: number): State {
  const s = blank(seed);
  terrain(s);
  const road = (x0: number, y0: number, x1: number, y1: number, t = 1) => { for (let y = Math.min(y0, y1); y <= Math.max(y0, y1); y++) for (let x = Math.min(x0, x1); x <= Math.max(x0, x1); x++) { const i = at(x, y); if (s.ground[i] !== SEA) s.road[i] = isWater(s, i) ? 4 : Math.max(s.road[i], t); s.tree[i] = 0; } };
  const land = (x: number, y: number, e: number) => { const i = at(x, y); if (!isWater(s, i)) s.elev[i] = e; };
  // Streets and bridges, then the path outside to the camp, levelled where the ground is broken.
  road(46, 58, 84, 58); road(46, 45, 84, 45); road(62, 30, 62, 84); road(74, 45, 74, 58); road(84, 46, 84, 66); road(51, 58, 51, 72); road(73, 58, 73, 61);
  for (let y = 75; y <= 84; y++) for (let x = 60; x <= 64; x++) land(x, y, 8);
  for (let y = 22; y < 40; y++) for (let x = 60; x <= 64; x++) land(x, y, 8);
  for (let x = 62; x <= 80; x++) for (let y = 83; y <= 86; y++) if (y === 84 || Math.abs(s.elev[at(x, y)] - s.elev[at(x, 84)]) < 9) land(x, y, Math.max(1, x < 66 ? 8 : 8 - Math.floor((x - 64) / 2)));
  for (let y = 84; y <= 95; y++) for (let x = 78; x <= 83; x++) { land(x, y, 1); if (s.ground[at(x, y)] !== SEA) s.tree[at(x, y)] = 0; }
  for (let y = 75; y <= 84; y++) for (let x = 80; x <= 84; x++) { if (s.ground[at(x, y)] === SEA) s.ground[at(x, y)] = 1; land(x, y, 1); }
  road(62, 84, 80, 84); road(80, 84, 80, 98); road(80, 98, 82, 98);
  for (const [x, y] of [[edgeAt(0, 66), 66], [edgeAt(1, 48), 48], [edgeAt(1, 71), 71], [edgeAt(2, 63), 63]]) { s.road[at(x, y)] = 5; s.tree[at(x, y)] = 0; }
  const put = (k: Kind, x: number, y: number, tier: number, stock: Bag = {}, turned = false) => { const why = cannotPlace(s, k, x, y, turned); if (why) throw new Error(`${k} ${x},${y}: ${why}`); const b = place(s, k, x, y, tier, turned); for (const [r, n] of Object.entries(stock)) { b.stock[r as keyof Bag] = n; s.made[r as keyof Bag] = (s.made[r as keyof Bag] ?? 0) + (n as number); } return b; };
  put('command', 58, 54, 3, { concrete: 46, scrap: 24, parts: 14, rations: 20, cells: 2 });
  put('pump', 47, 54, 3, { rawWater: 16 }); put('purifier', 52, 54, 2, { water: 14 }); put('depot', 64, 54, 2, { water: 24 });
  const d1 = put('dock', 85, 60, 2, { stone: 12 }), d2 = put('dock', 83, 99, 1, { stone: 20 });
  put('habitat', 49, 47, 3); put('habitat', 53, 47, 4); put('habitat', 47, 60, 2); put('habitat', 53, 61, 3); put('habitat', 58, 47, 2);
  put('bakery', 64, 60, 2, { meals: 26, biomass: 20, water: 10 }); put('market', 58, 60, 2, { meals: 12, water: 12 }); put('clinic', 65, 47, 3, { medkits: 4, biomass: 6 });
  put('warehouse', 80, 60, 2, { scrap: 30, stone: 24, biomass: 16 }); put('mixer', 70, 55, 2, { scrap: 6, stone: 6 }); put('foundry', 76, 55, 2, { scrap: 6, ore: 4 }); put('scrapyard', 71, 63, 2, { scrap: 10 });
  put('habitat', 81, 47, 3);
  for (const [x, y] of [[47, 64], [47, 67], [47, 70], [53, 69], [58, 68], [58, 71]]) put('solar', x, y, 2).cond = 70 + int(s, 30);
  for (const [x, y] of [[45, 47], [54, 66], [77, 48]]) put('turbine', x, y, 2);
  put('battery', 60, 65, 2); put('battery', 60, 66, 2);
  put('greenhouse', 64, 64, 3, { biomass: 12, rawWater: 4 }); put('greenhouse', 64, 68, 3, { biomass: 8, rawWater: 4 });
  put('quarry', 77, 100, 1, { stone: 8, ore: 4 }); put('habitat', 76, 95, 1);
  put('tower', 63, 41, 2, { ammo: 14 }); put('tower', 60, 73, 2, { ammo: 14 });
  // No tree stands right in front of a house.
  for (let y = 41; y < 74; y++) for (let x = 44; x < 87; x++) if (s.tree[at(x, y)] && Math.floor(hash(x, y, 8) * 9) < 5) for (let k = 1; k < 5; k++) if (D(s).occ[at(x - k, y - k)] || D(s).occ[at(x - k + 1, y - k)] || D(s).occ[at(x - k, y - k + 1)]) s.tree[at(x, y)] = 0;
  // The wall is half built: whoever began it ran out of concrete.
  const wall = (x: number, y: number, t: number) => { const i = at(x, y); if (isWater(s, i) || D(s).occ[i] || GAPS.includes(i)) return; s.wall[i] = t; s.wallHp[i] = WALLS[t].hp * (0.55 + next(s) * 0.45); s.tree[i] = 0; };
  for (let x = 44; x <= 87; x++) { wall(x, 74, x > 54 && x < 72 ? 2 : 1); wall(x, 40, x > 52 && x < 70 ? 2 : 1); }
  for (const i of [at(62, 74), at(62, 40)]) { s.wall[i] = 2; s.wallHp[i] = WALLS[2].hp; s.gate[i] = 1; }
  const paint = (x0: number, y0: number, x1: number, y1: number, z: number) => { for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) if (!isWater(s, at(x, y))) s.zone[at(x, y)] = z; };
  paint(45, 41, 67, 50, 1); paint(45, 59, 55, 73, 1); paint(56, 54, 67, 62, 4); paint(64, 63, 67, 70, 3); paint(68, 41, 78, 73, 2); paint(79, 44, 86, 68, 5); paint(44, 74, 87, 74, 7); paint(44, 40, 87, 40, 7);
  s.barges.push(newBarge(s.id++, 86, 101, [{ dock: d2.id, take: [...BASIC] }, { dock: d1.id, take: [] }]));
  isles(s);
  for (let k = 0; k < 28; k++) { let x = 0, y = 0; do { x = 47 + int(s, 30); y = 44 + int(s, 20); } while (D(s).occ[at(x, y)] || s.wall[at(x, y)] || isWater(s, at(x, y))); person(s, x, y); }
  for (const [x, y] of [[63, 58], [76, 58]]) s.carts.push({ id: s.id++, x, y, path: [], face: 1, moving: false, carry: null, task: null, charge: 70 + int(s, 30), charging: false });
  rig(s); firstLife(s); firstSoil(s);
  return s;
}

export const gaps = (s: State) => GAPS.filter((i) => !s.wall[i]).length;
/** How whole the wall is, 0 to 1. */
export const wallShare = (s: State) => { let a = 0, b = 0; for (let i = 0; i < s.wall.length; i++) if (s.wall[i]) { a += s.wallHp[i]; b += wallMax(s, i); } return b ? a / b : 1; };
