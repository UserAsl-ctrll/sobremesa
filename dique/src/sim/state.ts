import type { Guide } from './guide.ts';
import { KIND, N, RES_INFO, type AskId, type Bag, type Cause, type Kind, type MemoryKind, type Res, type Topic, type TownKind } from './data.ts';

export interface Site { to: number; need: Bag; got: Bag; progress: number; work: number }
export interface Building {
  id: number; kind: Kind; x: number; y: number; w: number; h: number; turned: boolean; tier: number; hp: number; maxHp: number;
  /** What a field has sown, and since when. */
  crop?: string; sown?: number;
  /** 0 to 100: how much green has grown over it. */
  bio: number;
  /** Solar cells wear out: 0 to 100. */
  cond: number;
  stock: Bag; cash: number; prices: Bag; mode: 'on' | 'pause' | 'quarantine'; throttle: number; priority: number;
  /** What haulers may not take below. */
  floor: number;
  /** Repair this one first. */
  pin: boolean;
  /** How many people buy here. */
  folk?: number;
  /** Fever left here by the ill, 0 to 1, and until when it stays clean after a wash. */
  germ?: number; clean?: number;
  /** Since when it has spores, and how many weavers its filter will still stop. */
  spore?: number; filter?: number;
  recipe: number; cycle: number; eff: number; power: number; present: number; staff: number; why: string;
  site: Site | null;
  /** How many times it has fallen and gone up again, and the last time. */
  fell?: { n: number; t: number };
  /** What it is turning into: how far (0 to 1), since when it is, and whether you let it stay. `scrubbed`: until when nothing takes hold. */
  drift?: { id: string; k: number; t?: number; kept?: true }; scrubbed?: number;
  /** Going up again after it fell. It loses its place in the queue once it is up. */
  raised?: boolean;
  ledger: { t: number; text: string; cash: number }[];
}
/** A mark that stays. `tiles` are its stretches of wall, `n` how many (dead, tiles or attackers), `stone` where its memorial stands. */
export interface Scar { id: number; kind: 'breach' | 'dead' | 'held'; name: string; x: number; y: number; tiles: number[]; t: number; n: number; ev: number; cause?: Cause; who?: string[]; done?: 'strong' | 'stone' | 'buried'; stone?: number }
/** What one person did in an attack: how many attacks that makes, whom they stopped, what they left to come, what got them and whether they came back. `post`: they stood at the wall. */
export interface Deed { id: number; name: string; nth: number; stop: number; post?: true; left?: Kind; hurt?: string; dead?: true; /** Who taught them, who they went up for, and who they lived with, until the account is closed. */ by?: string; vow?: string; kin?: number[] }
/** Why someone will not go up to the wall: the attack, who they lost in it, how close they were, and what they ask for. `n`, for a wall, is how strong it was. */
export interface Wont { tale: number; who: string; how: 'home' | 'side' | 'pupil'; k: number; t: number; ask: 'names' | 'wall' | 'tower' | 'time'; n?: number }
/** Whoever teaches, where, when the next lesson is, and the one that is on: until when it can go on, who was called and how much of it is done. `n` counts what has been learnt. */
export interface School { id: number; name: string; i: number; next: number; until: number; who: number[]; done?: number; n: number }
/** An attack, once it is over. `i` is where, `came` how many of each kind, `left` what was left of the stretch (0 to 1), `more` how many stood there that do not fit in `who`, and `plate` the piece of wall that has their names. */
export interface Tale { id: number; name: string; t: number; side: number; i: number; came: Record<string, number>; stop: number; towers: number; breaches: number; left: number; fell: number; took: number; who: Deed[]; more: number; ev: number; plate?: number; seen?: true; /** What they brought, and how many took the bait. */ trick?: 'plates' | 'smoke'; fed?: number }
/** Whoever is in charge of those outside. `own` is what they have learnt from this city, `mood` goes from -3 to 3, and a plan carries what they saw when they made it. */
export interface Chief { name: string; face: number; mood: number; own: number[]; plan?: ChiefPlan; last?: ChiefPlan; /** What they want in exchange for not coming, or give for being left alone. A bluff is known to nobody unless their watcher is caught. */ ask?: { kind: 'toll' | 'peace' | 'ally'; bag: Bag; until: number; bluff?: true }; /** Attacks so far when they last asked, times they have been paid and times they were called on a bluff. */ asked?: number; paid?: number; bluffs?: number; peace?: number; ally?: Ally; /** When they last turned on you, whether you sold them, and how many times you have won together. */ past?: { broke?: number; sold?: number; joint?: number } }
/** An alliance: when they leave and how many of yours. `set` once they have made up their mind, and `plan` is the attack on you if they are going to turn. `known`: their watcher has told; `feign`: your people only pretend to go.
 * `by`, who went, since `t`, the first there at `near`; `fight`, since when they are at it up there, with the last attack before it (`was`) and how big theirs were (`size`). */
export interface Ally { at: number; n: number; set?: true; plan?: ChiefPlan; known?: true; feign?: true; eye?: { i: number; by: number[] }; by?: number[]; t?: number; near?: number; fight?: number; was?: number; size?: number }
export interface ChiefPlan { side: number; how?: 'plates' | 'smoke'; sure: number; x: number[]; why?: string; /** Their watcher has told. */ known?: true }
/** A building that was lost to an attack, kept where it stood. `share` is how much of its main product it made. */
export interface Fallen { id: number; kind: Kind; x: number; y: number; w: number; h: number; turned: boolean; tier: number; t: number; share: number; times?: number }
/** What a fever comes from. */
export type Why = 'sludge' | 'place' | 'near' | 'cold' | 'rations' | 'pump' | 'flood' | 'boat' | 'chance';
export type Job = 'haul' | 'build' | 'guard' | 'work';
/** `told` is who they heard it from, if they were not there; `by` is the entry of the chronicle it comes from. */
export interface Memory { kind: MemoryKind; t: number; n: number; told?: string; by?: number }
/** A line of the chronicle. `why` is the entry that caused it, or 0. */
export interface Entry { id: number; t: number; tag: string; text: string; tone: 'info' | 'good' | 'bad'; why: number; x: number; y: number; n?: number }
export interface Task { kind: 'haul'; from: number; to: number; res: Res; n: number; got: boolean }
export interface Mover { id: number; x: number; y: number; path: number[]; face: 1 | -1; moving: boolean; carry: { res: Res; n: number } | null; task: Task | null }
export type Act = 'idle' | 'eat' | 'drink' | 'rest' | 'heal' | 'work' | 'haul' | 'build' | 'fix' | 'protest' | 'riot' | 'flee' | 'store' | 'meet' | 'drill' | 'hunt' | 'camp' | 'board';
export interface Citizen extends Mover {
  name: string; job: Job; home: number; work: number; cash: number;
  hunger: number; thirst: number; fatigue: number; exposure: number; health: number; sick: number;
  /** Until when a past fever protects them, and where the one they have now comes from. */
  immune: number; caught?: { t: number; why: Why; b: number; by?: string };
  memory: Memory[]; act: Act; target: number; until: number; wait: number; grief: number;
  /** Ticks on foot from home or work to the closest shop, what they carry on them, and when they last got ready to go far. */
  away?: number; flask?: number; snack?: number; trip?: number;
  /** The group this person stands with, or 0. */
  group: number;
  /** Attacks they have stood through at the wall, how many they stopped, and the trade they left when they were called. */
  stood?: number; stopped?: number; left?: Kind; /** Who they are at home, for those who have come from the other city to help, and what they had on them, for those who have gone. */ guest?: number; purse?: number;
  /** Lessons they have had and from whom, who they go up for, why they will not, and that they were made to. */
  drill?: number; by?: string; vow?: string; wont?: Wont; sour?: true;
  /** The barge they guard, while on board. */
  aboard?: number;
}
/** People who remember the same thing and want one thing. `n` is how much of it; `lead` speaks for them; `site` is where their flag stands and `place` where they work, when that is the matter. */
export interface Group { id: number; topic: Topic; ask: AskId; n: number; half: boolean; phase: 'ask' | 'promise' | 'pact' | 'strike'; since: number; until: number; held: number; lead: number; site: number; place?: Kind; /** The law they want gone, and their entry in the chronicle. */ law?: string; ev?: number }
export interface Cart extends Mover { charge: number; charging: boolean }
export interface Barge { id: number; x: number; y: number; path: number[]; face: 1 | -1; moving: boolean; cargo: Bag;
  /** Where it goes round, and what it picks up at each place. */
  stops: { dock: number; take: Res[] }[]; at: number;
  phase: 'sail' | 'queue' | 'dock' | 'lock'; lock: number; wait: number; on: boolean;
  /** What is still to be left at this stop, and why it does not move. */
  leave: Bag; stuck: '' | 'route' | 'way' | 'open' | 'surge' | 'dry' | 'lock' | 'full' | 'raid';
  /** Guards wanted on board, and how long it has waited for them. */
  escort: number; muster?: number;
  /** On its way back from a village. */
  out?: boolean }
export const newBarge = (id: number, x: number, y: number, stops: Barge['stops']): Barge => ({ id, x, y, path: [], face: 1, moving: false, cargo: {}, stops, at: 0, phase: 'sail', lock: 0, wait: 0, leave: {}, stuck: '', on: true, escort: 0 });
/** A village: `id` is its building. `owed` is what it owes you, `stock` what it can give now and `want` what it would still take. */
export interface Town { id: number; kind: TownKind; trust: number; folk: number; owed: number; stock: Bag; want: Bag; ask: { k: number; got: number; until: number; yes: boolean; sent?: number } | null; helped: number; traded: number }
/** A small boat from a village, with people who flee or with a gift. */
export interface Skiff { id: number; x: number; y: number; path: number[]; face: 1 | -1; moving: boolean; town: number; dock: number; people: number; sick: boolean; from: string; bag: Bag; phase: 'come' | 'wait' | 'back'; until: number; yes: boolean }
/** People who live off what others carry. They watch from the edge until `until`, go after `prey` (a barge or a village) and leave with what is in `hold`. `sent` is the barge that goes against them and `town` the village it was added for. */
export interface Raider { id: number; x: number; y: number; path: number[]; face: 1 | -1; moving: boolean; crew: number; hp: number; maxHp: number; prey: number; phase: 'look' | 'come' | 'away'; until: number; hold: Bag; told: boolean; sent: number; town: number; from: number; hit: number }
/** `home` is where it came in. `lost`: it finds no way; `away`: it goes back; `gone`: it is no longer here, and nobody killed it; `latched`: it has hold of something; `bag`: what it has taken. */
export interface Foe { id: number; x: number; y: number; hp: number; maxHp: number; profile: string; path: number[]; repath: number; hit: number; born: number; goal: number; home: number; face?: 1 | -1; lost?: boolean; away?: boolean; gone?: boolean; latched?: boolean; bag?: Bag; /** The stretch of wall it goes for, until it breaks. */ via?: number }
/** Where they mean to come in: the tile, the ones that will take blows, the last one outside, where to wait for them, and the way there. */
export interface Way { i: number; l: number[]; out: number; in: number; path: number[] }
/** Work on a tile: a road, a wall, a gate or a repair. */
export interface Work { id: number; what: 'road' | 'wall' | 'gate' | 'raze' | 'plant' | 'scrub'; i: number; tier: number; by: number }
export interface Float { x: number; y: number; text: string; t: number; tone: 'good' | 'bad' | 'info' }
export interface LogLine { t: number; text: string; tone: 'good' | 'bad' | 'info'; x: number; y: number }

/** What is swapped every day with the city upriver: they give, you give. The river itself can be what they give. */
export interface Deal { give: Res | 'river'; n: number; take: Res; m: number; next: number; miss: number }
/** Someone on the road between the two cities: goods, help, people who move, or thieves. `back` is heading north. */
export interface Convoy extends Mover { kind: 'envoy' | 'goods' | 'aid' | 'folk' | 'thief' | 'raid' | 'loot'; back: boolean; bag: Bag; want: { res: Res; n: number } | null; folk: Pick<Citizen, 'name' | 'hunger' | 'thirst' | 'sick' | 'memory' | 'stood' | 'stopped'>[]; until: number; goal?: number; ev?: number; deal?: string }
/** How things stand with them. `rest` says until when each thing will not happen again. */
export interface Pact { met: number; trust: number; deals: Deal[]; ask: { res: Res; n: number; until: number; ev: number } | null; held: boolean; gone: boolean; rest: Record<string, number>;
  /** What they remember of you, and how many times they have paid you back. */ past?: { sacked?: number; warned?: number; aided?: number; left?: number; repaid?: number };
  /** They are the ones being attacked, at `at`, with that plan: that you will not go, who is on the road, how many have got there; and the last attack before it (`was`) and how big theirs were (`size`). `told`, that yours have said which way it comes; `on`, since when they are at it. */
  call?: { at: number; list: string[]; way: Way | null; plan: ChiefPlan; ev: number; was: number; size: number; no?: true; by?: number[]; t?: number; up?: number; told?: true; on?: number };
  /** How many more are coming for you with their money. */ plot?: number; /** Theirs are at your wall until this attack is over, and since when they have been leaving. */ guests?: number; leave?: number }
export interface State {
  v: 1; seed: number; rng: number; tick: number; id: number;
  elev: Uint8Array; ground: Uint8Array; tree: Uint8Array; road: Uint8Array; wall: Uint8Array; wallHp: Float32Array; gate: Uint8Array; zone: Uint8Array; traffic: Float32Array;
  /** How alive each tile is, 0 (ash) to 4, plus 8 when it grew from rented seed; what share of the land is green; the chapter; whether they plant on their own; and whether the seed is theirs. */
  /** Strength and dirt of the ground, 0 to 100. */
  rich: Uint8Array; foul: Uint8Array;
  life: Uint8Array; green: number; chapter: number; tend: boolean; free: boolean;
  /** The company at sea: what is rented, until when it will not talk, and until when its offer stands. */
  corp: { met: number; deals: { id: 'seed' | 'grid' | 'watch'; since: number }[]; sour: number; miss: number; offer: number; asked: boolean } | null;
  buildings: Building[]; citizens: Citizen[]; carts: Cart[]; barges: Barge[]; towns: Town[]; skiffs: Skiff[]; raiders: Raider[]; foes: Foe[]; works: Work[];
  /** What attacks have left: buildings lost, and stretches of wall broken with what they were. */
  fallen: Fallen[]; holes: { i: number; tier: number; gate: boolean }[];
  /** What will not go away: named marks on walls and streets, and stained ground. */
  scars: Scar[]; stain: Record<number, 1 | 2>;
  treasury: number; tax: number; subsidy: number; cap: number; wage: number;
  crew: { haul: number; build: number; guard: number };
  /** One set of rules per district, in the order of ZONES. */
  policy: { curfew: boolean; ration: 0 | 1 | 2; tax: number; repair: number }[];
  battery: number; grid: { supply: number; demand: number; solar: number; wind: number; burn: number; ratio: number };
  /** The four basins from the dam to the sea: how full (100 is the brim), how far their sluice is open and what runs out a day; and the tiles of lost bridges. */
  canal: { level: number[]; gate: (0 | 1 | 2)[]; flow: number[]; broken: number[] };
  /** Water loose on the ground, in steps of height, and the pressure in the pipes, 0 to 1. */
  flood: Float32Array; head: number;
  /** Gates as they were before they were shut in a hurry. They go back on their own. */
  shut: [number, number][] | null;
  /** When sludge last reached the street. */
  spill: number;
  /** Where the last sludge ran out, and the fevers of the last two days: when, from what, on which tile and in which building. */
  leak?: { x: number; y: number }; cases?: { t: number; why: Why; i: number; b: number }[];
  surge: { from: number; until: number; size: number } | null; surges: number;
  /** Which side the next raid comes from, and when a village may have news again. */
  side: number; news: number;
  /** When raiders may come again, when a storm seen coming will break (0 if none), and whether the barges keep to the coast. */
  prowl: number; front: number; harbor: boolean;
  /** The shop that haulers serve before any other, or 0. */
  first?: number;
  storm: number; blackout: number; seasonShift: number; autoWaves: boolean; nextWave: number; waveSize: number; alarm: number; wave: { killed: number; breaches: number; total: number; fell?: number; took?: number; fed?: number; ev?: number; /** Where the wall was last hit. */ at?: number; way?: Way | null; /** Who is doing what, what came and from where, and how many the towers have stopped. */ by?: Deed[]; came?: Record<string, number>; side?: number; from?: number; towers?: number; trick?: 'plates' | 'smoke' } | null;
  /** The attacks that are remembered, oldest first. */
  tales: Tale[];
  /** Who teaches the others to hold the wall, if anybody does. */
  school?: School | null;
  /** Where those outside live, once somebody has found it, and who has gone there: for what, since when, how many they counted, since when the first is there and when it began. */
  camp?: { i: number; side: number; until: number; go?: { how: 'raid' | 'steal' | 'deal'; by: number[]; t: number; n: number; near?: number; at?: number } } | null;
  /** Who is in charge of those outside: what they mean to do next, what they did last, and what they have learnt here. */
  chief?: Chief;
  /** The first ten minutes, while they last. */
  guide?: Guide;
  /** The next raid, once the signs show: what comes, from where and when. */
  omen: { at: number; side: number; list: string[]; way?: Way | null; /** What they have learnt to bring, and who watches from outside, with those sent after them. */ trick?: 'plates' | 'smoke'; eye?: { i: number; by: number[] } } | null;
  /** How many have left what they were doing to stand on the wall until it is over. */
  levy?: number;
  /** What lives outside: raids so far, kinds met, what is ready for them, sluices jammed until when, toxic ground, what they dropped, the harm done this time by kind, and whether the sea has already sent its own this storm. */
  wild: { n: number; met: string[]; ready: Record<string, number>; jam: number[]; slag: { i: number; until: number }[]; loot: { x: number; y: number; bag: Bag }[]; harm: Record<string, number>; /** How many watchers they have lost in a row. */ shy?: number; /** The next one does not come, or comes with fewer, and how many times each thing has been tried at their camp. */ truce?: number; thin?: number; gone?: Partial<Record<'raid' | 'steal' | 'deal', number>>; sea: boolean };
  unrest: { stage: number; share: number; hold: number; site: number; calm: number };
  legitimacy: number;
  /** Laws in force (`ev` is their entry in the chronicle), the one being voted on, who decides, until when nothing can be changed, and what each current thinks of you. */
  laws: { id: string; since: number; ev: number }[]; bill: { id: string; at: number } | null; charter: string; settle: number; trust: Record<string, number>;
  /** What happened and why, and the field notes it has earned. */
  chron: Entry[]; notes: string[]; archive: string[];
  /** The city upriver, whole, with nobody upriver of it; what there is between you, who is on the road, and how much of the river gets here. */
  rival: State | null; pact: Pact | null; /** Whoever is fighting for the other city, as they left. */ lent?: Citizen[]; convoys: Convoy[]; pass: number;
  /** Groups, when each topic may gather again, and when force was last used. */
  groups: Group[]; quiet: Partial<Record<Topic | 'school', number>>; forced: number;
  /** Everything ever made and ever used up, so the books can be checked. */
  made: Bag; used: Bag; cashIn: number; cashOut: number;
  flowIn: Bag; flowOut: Bag; dead: number; born: number; died: Partial<Record<Cause, number>>;
  log: LogLine[]; floats: Float[]; done: string[]; lost: boolean;
}

export const at = (x: number, y: number) => y * N + x;
export const X = (i: number) => i % N;
export const Y = (i: number) => (i / N) | 0;
export const inside = (x: number, y: number) => x >= 0 && y >= 0 && x < N && y < N;
export const ROCK = 2, FERTILE = 3, RUINS = 4, PAVE = 5, CANAL = 6, SEA = 7;
export const isWater = (s: State, i: number) => s.ground[i] >= CANAL;

/** Things worked out from the state. They are rebuilt when needed and never saved. */
export interface Derived { occ: Int32Array; byId: Map<number, Building>; dirty: Set<number>; crowd: Uint8Array; block: Uint8Array; version: number }
const derived = new WeakMap<State, Derived>();
export function D(s: State): Derived {
  let d = derived.get(s);
  if (!d) {
    d = { occ: new Int32Array(N * N), byId: new Map(), dirty: new Set(), crowd: new Uint8Array(N * N), block: new Uint8Array(N * N), version: 0 };
    derived.set(s, d);
    for (const b of s.buildings) register(s, b);
  }
  return d;
}
export function register(s: State, b: Building) {
  const d = derived.get(s) ?? D(s);
  d.byId.set(b.id, b);
  for (let y = b.y; y < b.y + b.h; y++) for (let x = b.x; x < b.x + b.w; x++) { d.occ[at(x, y)] = b.id; d.dirty.add(at(x, y)); }
  d.version++;
}
export function unregister(s: State, b: Building) {
  const d = D(s);
  d.byId.delete(b.id);
  for (let y = b.y; y < b.y + b.h; y++) for (let x = b.x; x < b.x + b.w; x++) { d.occ[at(x, y)] = 0; d.dirty.add(at(x, y)); }
  d.version++;
}
export const get = (s: State, id: number) => D(s).byId.get(id);

// ---- The books. Goods are only made, used up or moved; nothing appears or vanishes anywhere else.
export const has = (b: Bag, r: Res) => b[r] ?? 0;
export function add(b: Bag, r: Res, n: number) { const v = has(b, r) + n; if (v < 1e-9) delete b[r]; else b[r] = v; }
export function make(s: State, b: Bag, r: Res, n: number) { add(b, r, n); add(s.made, r, n); add(s.flowIn, r, n); }
export function use(s: State, b: Bag, r: Res, n: number) { const k = Math.min(n, has(b, r)); add(b, r, -k); spend(s, r, k); add(s.flowOut, r, k); return k; }
export function move(from: Bag, to: Bag, r: Res, n: number) { const k = Math.min(n, has(from, r)); add(from, r, -k); add(to, r, k); return k; }
/** What is missing to pay for something out of the stores, or nothing. */
export function afford(s: State, c: Bag): string { const r = (Object.keys(c) as Res[]).find((q) => s.buildings.reduce((n, b) => n + (KIND[b.kind].away ? 0 : has(b.stock, q)), 0) < c[q]!); return r ? `Falta ${RES_INFO[r].name.toLowerCase()}` : ''; }
export function pay(s: State, c: Bag) { for (const r of Object.keys(c) as Res[]) { let n = c[r]!; for (const q of s.buildings) if (n > 0 && !KIND[q.kind].away) n -= use(s, q.stock, r, n); } }
/** Goods that leave the map for good. Salvage gives some back, so this may go below zero. */
export const spend = (s: State, r: Res, n: number) => { s.used[r] = (s.used[r] ?? 0) + n; };
export function total(s: State, r: Res): number {
  let n = 0;
  for (const b of s.buildings) n += has(b.stock, r) + (b.site ? has(b.site.got, r) : 0);
  for (const c of [...s.citizens, ...s.carts]) if (c.carry?.res === r) n += c.carry.n;
  for (const g of s.barges) n += has(g.cargo, r);
  return n;
}
export const cashTotal = (s: State) => s.treasury + s.buildings.reduce((n, b) => n + b.cash, 0) + s.citizens.reduce((n, c) => n + c.cash, 0);

export function say(s: State, text: string, tone: LogLine['tone'] = 'info', x = -1, y = -1) {
  const last = s.log[0];
  if (last && last.text === text && s.tick - last.t < 600) { last.t = s.tick; return; }
  s.log.unshift({ t: s.tick, text, tone, x, y });
  if (s.log.length > 60) s.log.pop();
}
export function float(s: State, x: number, y: number, text: string, tone: Float['tone'] = 'info') {
  if (s.floats.some((f) => f.text === text && s.tick - f.t < 25 && Math.abs(f.x - x) + Math.abs(f.y - y) < 3)) return;
  s.floats.push({ x, y, text, t: s.tick, tone });
  if (s.floats.length > 24) s.floats.shift();
}
export function note(s: State, b: Building, text: string, cash = 0) {
  const l = b.ledger[0];
  if (l && l.text === text && s.tick - l.t < 1200) { l.cash += cash; l.t = s.tick; return; }
  b.ledger.unshift({ t: s.tick, text, cash });
  if (b.ledger.length > 14) b.ledger.pop();
}
