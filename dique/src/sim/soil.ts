/**
 * The ground remembers. Each tile has strength (s.rich) and dirt (s.foul), 0 to 100, and both move with what grows there and
 * what stands around it. `around` is the only place that says how much: the simulation applies it and the panel shows it.
 * Crops are data (src/data/crops.json). To add one: one more entry there and its leaves in render/models.ts.
 */
import DATA from '../data/crops.json' with { type: 'json' };
import { ABROAD, DAY, KIND, N, type Kind } from './data.ts';
import { lately, mark } from './chronicle.ts';
import { hash } from './rng.ts';
import { active } from './rules.ts';
import { D, FERTILE, X, Y, at, float, inside, isWater, type Building, type State } from './state.ts';

export interface Crop { id: string; name: string; text: string; /** Harvest, 1 is the usual. */ gives: number; /** What it does to the ground in a day. */ rich: number; foul: number; color: string }
export const CROPS = DATA as Crop[];
export const cropOf = (b: Building) => CROPS.find((c) => c.id === b.crop) ?? CROPS[0];
export const isField = (b: Building) => b.kind === 'greenhouse' && b.tier > 0;

/** Ordinary ground, and what a flood leaves behind. Past `DIRTY` what comes out is not fit to eat. */
export const PLAIN = 55, SILT = 90, DIRTY = 50, WEAK = 35;
export const SMOKY: Kind[] = ['generator', 'foundry', 'mixer', 'quarry', 'scrapyard', 'cellfab', 'armory'];
const REACHES = 8, FEEDS = 10, SPROUT = 0.3;

/** For new games and for those saved before the ground had memory. */
export function firstSoil(s: State) { s.rich = new Uint8Array(N * N); s.foul = new Uint8Array(N * N); for (let i = 0; i < N * N; i++) { s.rich[i] = s.ground[i] === FERTILE ? SILT : PLAIN; if (s.stain[i] === 1) s.foul[i] = 60; } }

type Box = { x: number; y: number; w: number; h: number };
const mean = (a: Uint8Array, q: Box) => { let n = 0; for (let y = q.y; y < q.y + q.h; y++) for (let x = q.x; x < q.x + q.w; x++) if (inside(x, y)) n += a[at(x, y)]; return n / (q.w * q.h); };
export const richOf = (s: State, q: Box) => mean(s.rich, q), foulOf = (s: State, q: Box) => mean(s.foul, q);
/** What the ground alone makes of a harvest: 1 on ordinary clean soil. */
export const ground = (s: State, q: Box) => (0.2 + (0.8 * richOf(s, q)) / PLAIN) * (1 - foulOf(s, q) / 200);
export const sprouting = (s: State, b: Building) => b.sown !== undefined && s.tick - b.sown < DAY * SPROUT;
export const harvest = (s: State, b: Building) => cropOf(b).gives * ground(s, b) * (sprouting(s, b) ? 0.4 : 1);
export const tainted = (s: State, b: Building) => isField(b) && foulOf(s, b) > DIRTY;

const gap = (a: Box, b: Box) => Math.max(a.x - b.x - b.w + 1, b.x - a.x - a.w + 1, a.y - b.y - b.h + 1, b.y - a.y - a.h + 1, 0);
/** Dirt a chimney drops in a day at a distance. The newest ones filter most of it. */
const fumes = (q: Building, d: number) => (d > REACHES || !q.tier || !(q.eff > 0) ? 0 : 9 * (1 - d / (REACHES + 1)) * Math.min(1, q.eff) * (q.tier >= 3 ? 0.4 : 1));
export interface Force { text: string; rich: number; foul: number; see?: number }
/** Everything that moves a field, in points a day. */
export function around(s: State, b: Building, crop = cropOf(b)): Force[] {
  const l: Force[] = [{ text: crop.name, rich: b.eff > 0 || crop.rich > 0 ? crop.rich : 0, foul: crop.foul }];
  let live = 0, n = 0; for (let y = b.y - 3; y < b.y + b.h + 3; y++) for (let x = b.x - 3; x < b.x + b.w + 3; x++) if (inside(x, y)) { const i = at(x, y); if (D(s).occ[i] === b.id) continue; n++; if ((s.life[i] & 7) >= 3 && !D(s).occ[i] && !s.road[i]) live++; }
  const k = live / Math.max(1, n); if (k > 0.08) l.push({ text: 'Tierra viva alrededor', rich: 4 * k, foul: -4 * k });
  for (const q of s.buildings) {
    if (q.kind === 'digester' && q.tier && q.eff > 0 && gap(q, b) <= FEEDS) { if (!l.some((f) => f.text === 'Abono del digestor')) l.push({ text: 'Abono del digestor', rich: 4, foul: 0, see: q.id }); }
    else if (SMOKY.includes(q.kind)) { const f = fumes(q, gap(q, b)); if (f > 0.2) l.push({ text: `Humo: ${KIND[q.kind].name.toLowerCase()}`, rich: 0, foul: f, see: q.id }); }
  }
  l.push({ text: 'Descanso natural', rich: richOf(s, b) < PLAIN ? 2 : 0, foul: foulOf(s, b) > 0 ? -2 : 0 });
  return l.filter((f) => Math.abs(f.rich) + Math.abs(f.foul) > 0.05);
}
export const drift = (l: Force[]) => ({ rich: l.reduce((n, f) => n + f.rich, 0), foul: l.reduce((n, f) => n + f.foul, 0) });

const PER = 150;
/** Points are whole: the rest is left to a chance that is always the same for the same tile and moment. */
const move = (a: Uint8Array, i: number, day: number, h: number, top = 100) => { if (day > 0 && a[i] >= top) return; a[i] = Math.max(0, Math.min(Math.max(top, a[i]), a[i] + Math.floor((day * PER) / DAY + h))); };
/** Called every 150 ticks. */
export function soils(s: State) {
  const beat = Math.floor(s.tick / PER), occ = D(s).occ, fields = new Set<number>();
  for (const b of s.buildings) if (isField(b)) {
    const f = drift(around(s, b)), was = richOf(s, b); fields.add(b.id); for (let y = b.y; y < b.y + b.h; y++) for (let x = b.x; x < b.x + b.w; x++) { const i = at(x, y); move(s.rich, i, f.rich, hash(i, beat, 81)); move(s.foul, i, f.foul, hash(i, beat, 82)); }
    if (was >= 15 && richOf(s, b) < 15 && !lately(s, ['worn'], 3)) mark(s, 'worn', 'Un campo se agota', 'bad', 0, b.x, b.y);
  }
  // Out in the open: smoke settles, living land cleans and gathers strength up to a point.
  for (const q of s.buildings) if (SMOKY.includes(q.kind) && fumes(q, 1) > 0) for (let y = q.y - REACHES; y < q.y + q.h + REACHES; y++) for (let x = q.x - REACHES; x < q.x + q.w + REACHES; x++) if (inside(x, y)) { const i = at(x, y); if (!isWater(s, i) && !fields.has(occ[i])) move(s.foul, i, fumes(q, gap(q, { x, y, w: 1, h: 1 })), hash(i, beat + q.id, 83)); }
  for (let i = 0; i < N * N; i++) {
    if (X(i) >= ABROAD || isWater(s, i)) continue;
    if (!fields.has(occ[i])) { const live = (s.life[i] & 7) >= 3; if (s.foul[i]) move(s.foul, i, live ? -5 : -2, hash(i, beat, 84)); if (live && s.rich[i] < 70) move(s.rich, i, 1.5, hash(i, beat, 85), 70); }
    show(s, i);
  }
  // With the law in force nobody has to say what goes where. Upriver they always knew.
  if (active(s, 'fallow') && s.tick % (PER * 2) === 0) for (const b of s.buildings) if (isField(b) && suits(s, b) !== cropOf(b)) sow(s, b, suits(s, b).id);
}
/** Very good ground is seen from afar. */
function show(s: State, i: number) { const g = s.ground[i]; if (g === 0 && s.rich[i] >= 78 && !s.road[i]) s.ground[i] = FERTILE; else if (g === FERTILE && s.rich[i] < 62) s.ground[i] = 0; else return; D(s).dirty.add(i); }
/** What a flood leaves: mud where everything grows, or the sludge it found on its way. */
export function silt(s: State, i: number) { s.rich[i] = Math.max(s.rich[i], SILT); if (s.tick - s.spill < DAY) s.foul[i] = Math.min(100, s.foul[i] + 25); show(s, i); }
/** Something toxic falls on the ground. */
export function spoil(s: State, b: Box, r: number, n: number) { for (let y = b.y - r; y < b.y + b.h + r; y++) for (let x = b.x - r; x < b.x + b.w + r; x++) if (inside(x, y) && !isWater(s, at(x, y))) s.foul[at(x, y)] = Math.min(100, s.foul[at(x, y)] + n); }

// ---------------------------------------------------------------- What to sow

/** What the ground is asking for. It keeps to what there is until it has done its job, so nobody sows every day. */
export function suits(s: State, b: Building): Crop {
  const now = cropOf(b), r = richOf(s, b), f = foulOf(s, b), c = (id: string) => CROPS.find((q) => q.id === id)!;
  if (b.sown !== undefined && s.tick - b.sown < DAY * 2) return now;
  if (f > WEAK || (now.foul < 0 && f > 10)) return c('sunflower');
  if (r < WEAK || (now.rich > 0 && r < 65)) return c('beans');
  if (r > 82 || (now.id === 'potato' && r > 58)) return c('potato');
  return CROPS[0];
}
export function sow(s: State, b: Building, id: string) {
  if (!isField(b) || cropOf(b).id === id || !CROPS.some((c) => c.id === id)) return;
  b.crop = id; b.sown = s.tick; b.cycle = 0; float(s, b.x + b.w / 2, b.y, cropOf(b).name, 'good'); mark(s, `crop:${id}`, `Se siembran ${cropOf(b).name.toLowerCase()}`, 'good', 0, b.x, b.y);
}
/** Fields that ask for something else than what they have. */
export const asking = (s: State) => s.buildings.filter((b) => isField(b) && b.mode === 'on' && suits(s, b) !== cropOf(b));
export function sowAll(s: State) { const l = asking(s); for (const b of l) sow(s, b, suits(s, b).id); return l.length; }

/** What is wrong with the data, in plain words. The build stops if there is anything. */
export function badCrops(l: Crop[] = CROPS): string[] {
  const o: string[] = []; for (const c of l) { if (!c.id || !c.name || !c.text) o.push(`cultivo ${c.id}: le falta el nombre o el texto`); if (!(c.gives > 0 && c.gives <= 2)) o.push(`cultivo ${c.id}: cosecha rara`); if (![c.rich, c.foul].every((n) => typeof n === 'number' && Math.abs(n) <= 40)) o.push(`cultivo ${c.id}: cambia la tierra demasiado`); if (!/^#[0-9A-Fa-f]{6}$/.test(c.color)) o.push(`cultivo ${c.id}: color raro`); }
  for (const id of ['greens', 'potato', 'beans', 'sunflower']) if (!l.some((c) => c.id === id)) o.push(`falta el cultivo ${id}`); return o;
}
