/** Paints the world. It reads the simulation and never writes to it. */
import { scars, seam, wallMax } from '../sim/scars.ts';
import { up } from '../sim/tales.ts';
import { cropOf, foulOf, isField, richOf } from '../sim/soil.ts';
import { FAR, LOW, districts, left, plate } from '../sim/supply.ts';
import { holds } from '../sim/thirst.ts';
import { driftOf, turned as turned_, turning } from '../sim/drift.ts';
import { BRASS, TINT, camp, dummy, plates, shadeOf, stele, type Plate } from './scars.ts';
import { covers } from '../sim/repair.ts';
import { ABROAD, CHUNK, DAY, KIND, N, RES_INFO, TOPICS, WALLS, ZONES, type Kind, type Res } from '../sim/data.ts';
import { hash } from '../sim/rng.ts';
import { CANAL, D, PAVE, ROCK, SEA, X, Y, at, get, has, inside, type Building, type Mover, type State } from '../sim/state.ts';
import { angry } from '../sim/society.ts';
import { BACK, DIRTY, abed, hot, leaking, reek, scrubbing } from '../sim/fever.ts';
import { hours, seasonOf, sunOf } from '../sim/time.ts';
import { LOCK, berth, docks, waiting } from '../sim/boats.ts';
import { REACH, millOf, outlook, reachOf } from '../sim/hydro.ts';
import { route } from '../sim/path.ts';
import { impacts, shots } from '../sim/threat.ts';
import { pressure, windOf } from '../sim/economy.ts';
import { Camera, LEAST, LIFT, project } from './camera.ts';
import { PIECE_H, PIECE_W, paints, piece, pieceAt, sheet, shore, slope } from './ground.ts';
import { friend, nameOf } from '../sim/trade.ts';
import { LIVE, ROOF_MILL, barge, building, cart, fence, raider, rock, rubble, scaffold, skiff, sluice, snag, stairs, tree, turned, wall } from './models.ts';
import { rgb, sprite, type Painter, type RGB, type Sprite } from './paint.ts';
import { dockers } from '../sim/monsters.ts';
import { coming, type Coming } from '../sim/wild.ts';
import { breachAt } from '../sim/breach.ts';
import { verdict } from '../sim/defence.ts';
import { HUE, SAYS } from '../ui/defence.ts';
import { boss } from './chief.ts';
import { clears, inFront, keepers } from '../sim/camp.ts';
import { spied } from '../sim/cunning.ts';
import { ROAD } from '../sim/rival.ts';
import { GUARDS, TALL, foe, front, haze, keeper, marks, mould, smoke, watcher } from './beasts.ts';
import { FIG, crown, diamond, figure, type Pose } from './sprites.ts';

export type Overlay = 'none' | 'zones' | 'power' | 'water' | 'traffic' | 'unrest' | 'defense' | 'flood' | 'memory' | 'drift' | 'soil' | 'reach' | 'fever';
export type Pick = { type: 'building' | 'citizen' | 'cart' | 'barge' | 'raider' | 'fallen' | 'tile' | 'group' | 'sluice' | 'foe' | 'omen' | 'scar' | 'tale' | 'camp'; id: number } | null;
export interface Look { overlay: Overlay; pick: Pick; /** What is about to be placed. */ ghost: { kind: Kind | null; turned: boolean; tiles: number[]; ok: boolean } | null; /** Tiles that ask to be touched. */ glow: number[]; still: boolean; /** Whoever is not in the simulation of the city, painted among the rest and in order. */ cast?: { x: number; y: number; z?: number; paint: (g: CanvasRenderingContext2D, x: number, y: number) => void }[]; /** Over the light of the hour, still in the pixels of the world. */ over?: (g: CanvasRenderingContext2D) => void }

const TIP: Record<string, string> = { good: '#CFF2B0', bad: '#FFB39A', info: '#F5F3EA' };
const spin = [0, 1, 2];

export class Renderer {
  cam = new Camera();
  /** Where it is being painted: first the world, pixel by pixel, and then the screen. */
  ctx: CanvasRenderingContext2D;
  private out: CanvasRenderingContext2D; private world = document.createElement('canvas'); private pix = this.world.getContext('2d', { alpha: false })!;
  dpr = 1; most = 3;
  private pieces = new Map<string, HTMLCanvasElement>();
  private roads: Uint8Array | null = null; private soils: Uint8Array | null = null; private stains: Record<number, number> = {};
  private rows: { iso: number[][]; top: number[][] } = { iso: [], top: [] };
  private seen: State | null = null;
  private version = -1; private season = -1;
  private was = new Map<number, [number, number]>();
  private old: HTMLCanvasElement | null = null; private turned = -1e9;
  /** For tests and for the curious: how long the last frame took. */
  ms = 0;
  private lives: Uint8Array | null = null; private looked = 0; private late = new Set<string>(); private making: { key: string; go: Generator<void, HTMLCanvasElement> } | null = null;
  constructor(public el: HTMLCanvasElement) { this.out = this.ctx = el.getContext('2d', { alpha: false })!; }

  resize() {
    this.dpr = Math.min(this.most, window.devicePixelRatio || 1);
    const w = Math.round(this.el.clientWidth * this.dpr), h = Math.round(this.el.clientHeight * this.dpr);
    if (this.el.width !== w || this.el.height !== h) { this.el.width = w; this.el.height = h; }
    this.cam.w = w; this.cam.h = h; this.cam.dpr = this.dpr;
  }
  /** Turns between the two cameras, fading from the old picture so the eye does not lose its place. */
  turn(now: number, still: boolean) {
    if (!still) { const c = document.createElement('canvas'); c.width = this.el.width; c.height = this.el.height; c.getContext('2d')!.drawImage(this.el, 0, 0); this.old = c; this.turned = now; }
    this.cam.view = this.cam.view === 'iso' ? 'top' : 'iso';
  }
  /** Remembers where everyone was, to move them smoothly between two steps. */
  mark(s: State) { this.was.clear(); for (const l of [s.citizens, s.carts, s.barges, s.skiffs, s.raiders, s.foes, s.convoys]) for (const m of l) this.was.set(m.id, [m.x, m.y]); }

  private sync(s: State) {
    const d = D(s), season = seasonOf(s);
    if (this.seen === s && this.season !== season) { this.season = season; this.making = null; for (const k of [...this.pieces.keys()]) this.again(k); }
    if (this.seen !== s) { this.pieces.clear(); this.late.clear(); this.making = null; this.lives = null; this.seen = s; this.season = season; this.roads = s.road.slice(); this.soils = s.ground.slice(); this.stains = { ...s.stain }; this.version = -1; d.dirty.clear(); }
    if (d.dirty.size) {
      for (const i of d.dirty) {
        if (this.roads![i] === s.road[i] && this.soils![i] === s.ground[i] && this.stains[i] === s.stain[i]) continue;
        this.roads![i] = s.road[i]; this.soils![i] = s.ground[i]; this.stains[i] = s.stain[i];
        for (let v = -1; v <= 1; v++) for (let u = -1; u <= 1; u++) { const x = X(i) + u, y = Y(i) + v; if (inside(x, y)) for (const w of ['iso', 'top']) this.again(`${w}${(x / CHUNK) | 0},${(y / CHUNK) | 0}`); }
      }
      if (this.making && this.late.has(this.making.key)) this.making = null;
      d.dirty.clear(); this.version = -1;
    }
    this.sprout(s);
    if (this.version === d.version) return;
    this.version = d.version;
    const iso: number[][] = Array.from({ length: N * 4 }, () => []), top: number[][] = Array.from({ length: N * 4 }, () => []);
    for (let i = 0; i < N * N; i++) if (s.wall[i] || s.road[i] === 5 || (s.tree[i] && !s.road[i] && !d.occ[i]) || this.edge(s, i)) { iso[(X(i) + Y(i)) * 2].push(i); top[Y(i) * 2].push(i); }
    // Buildings go in as negative ids.
    for (const b of s.buildings) { iso[(b.x + b.y) * 2 + b.w + b.h - 2].push(-b.id); top[(b.y + b.h - 1) * 2].push(-b.id); }
    this.rows = { iso, top };
  }
  /** What has changed is painted again when there is time, and what is not being looked at is forgotten. */
  private again(key: string) { if (!this.pieces.has(key)) return; if (key.startsWith(this.cam.view)) this.late.add(key); else this.pieces.delete(key); }
  /**
   * The ground is painted a little per frame, so that nobody waits for it: first what is missing on screen, then what has changed, whose old picture stays until the new one is whole,
   * and then whatever zooming out would show. Land comes back all the time, so a few times a day the pieces it touches are painted again.
   */
  private sprout(s: State) {
    if (s.tick - this.looked > 240 || !this.lives || this.lives.length !== s.life.length || s.tick < this.looked) {
      const old = this.lives; this.lives = s.life.slice(); this.looked = s.tick;
      if (old) for (let i = 0; i < N * N; i++) if ((old[i] & 7) !== (s.life[i] & 7)) for (const w of ['iso', 'top']) this.again(`${w}${(X(i) / CHUNK) | 0},${(Y(i) / CHUNK) | 0}`);
    }
    const v = this.cam.view, t0 = performance.now(), ask = this.near(this.cam.zoom);
    // A city that has just been opened is shown whole.
    if (!ask.some((k) => this.pieces.has(k))) for (const k of ask) { const [cx, cy] = k.slice(3).split(',').map(Number); this.pieces.set(k, piece(s, v, cx, cy, this.season)); }
    const gone = ask.filter((k) => !this.pieces.has(k)), most = gone.length ? 9 : 4;
    if (gone.length && this.making && !gone.includes(this.making.key)) { if (this.pieces.has(this.making.key)) this.late.add(this.making.key); this.making = null; }
    do {
      if (!this.making) {
        const key = gone.find((k) => !this.pieces.has(k)) ?? [...this.late].find((k) => k.startsWith(v)) ?? this.near(LEAST * this.dpr).find((k) => !this.pieces.has(k)); if (!key) break;
        this.late.delete(key); const [cx, cy] = key.slice(3).split(',').map(Number); this.making = { key, go: paints(s, v, cx, cy, this.season) };
      }
      const m = this.making.go.next(); if (m.done) { this.pieces.set(this.making.key, m.value); this.making = null; }
    } while (performance.now() - t0 < most);
  }
  /** The pieces of ground that are seen at a scale, from the middle outwards. */
  private near(zoom: number): string[] {
    const v = this.cam.view, iso = v === 'iso', w = iso ? PIECE_W : 256, h = iso ? PIECE_H : 256, [mx, my] = project(v, this.cam.x, this.cam.y), a = this.cam.w / zoom / 2, b = this.cam.h / zoom / 2 + 14, l: [number, string][] = [];
    for (let cy = 0; cy < N / CHUNK; cy++) for (let cx = 0; cx < N / CHUNK; cx++) { const [x, y] = pieceAt(v, cx, cy); if (x < mx + a && x + w > mx - a && y < my + b && y + h > my - b) l.push([Math.abs(x + w / 2 - mx) + Math.abs(y + h / 2 - my), `${v}${cx},${cy}`]); }
    return l.sort((p, q) => p[0] - q[0]).map((q) => q[1]);
  }
  /** A drop inside the walls that asks for a fence: 1 to the east, 2 to the south. */
  private edge(s: State, i: number): number {
    const x = X(i), y = Y(i); if (x < 44 || x > 86 || y < 41 || y > 73 || s.ground[i] >= PAVE || s.road[i] || D(s).occ[i] || s.wall[i]) return 0;
    const low = (j: number) => s.elev[i] - s.elev[j] > 2 && s.road[j] !== 5 && s.ground[j] !== CANAL; return low(i + 1) ? 1 : low(i + N) ? 2 : 0;
  }
  spriteOf(s: State, b: Building): Sprite {
    const v = this.cam.view, k = KIND[b.kind];
    if (b.tier === 0) { const q = Math.round((b.site!.progress / b.site!.work) * 4) / 4; return sprite(`site${b.w}${b.h}${q}`, v, b.w, b.h, 60, (p) => scaffold(p, b.w, b.h, q)); }
    const bio = b.tier >= 3 ? Math.round(b.bio / 25) * 25 : 0, up = !!b.site, st = turned_(b) ? 2 : turning(b) ? 1 : 0, dr = st ? b.drift!.id : '', crop = b.kind === 'greenhouse' ? cropOf(b).id : '', full = crop ? Math.round(Math.min(1, richOf(s, b) / 80) * 3) / 3 : b.kind === 'cistern' ? Math.round(Math.min(1, has(b.stock, 'water') / holds(b)) * 5) / 5 : 0, foul = !!crop && foulOf(s, b) > 35;
    return sprite(`${b.kind}${b.tier}${bio}${up}${b.turned}${dr}${st}${full}${crop}${foul}`, v, b.w + (b.kind === 'dock' ? 1 : 0), b.h, k.away ? 100 : 72, (p) => { building(b.turned ? turned(p) : p, b.kind, b.tier, bio, k.w, k.h, v === 'iso', dr, st, { full, crop, foul }); if (up) scaffold(p, b.w, b.h, 0.5, false); });
  }
  private diamond(color: string, line = false) { return diamond(this.cam.view, color, line); }
  /** Height under a point: flat on its tile, sloping on ramps and steps. */
  z(s: State, x: number, y: number) {
    if (this.cam.view === 'top') return 0;
    const u = Math.max(0, Math.min(N - 1, Math.round(x))), v = Math.max(0, Math.min(N - 1, Math.round(y))), i = at(u, v), e = s.elev[i], up = (j: number) => s.elev[j] - e;
    if (s.road[i] === 5) { if (up(i - 1) > 1) return e + up(i - 1) * Math.max(0, Math.min(1, 0.5 - (x - u))); if (up(i - N) > 1) return e + up(i - N) * Math.max(0, Math.min(1, 0.5 - (y - v))); }
    return slope(s, u, v, x - u, y - v);
  }
  private place(s: State, m: { id: number; x: number; y: number }, k: number): [number, number] { const o = this.was.get(m.id); return o && Math.abs(o[0] - m.x) + Math.abs(o[1] - m.y) < 2 ? [o[0] + (m.x - o[0]) * k, o[1] + (m.y - o[1]) * k] : [m.x, m.y]; }

  draw(s: State, k: number, now: number, look: Look) {
    const t0 = performance.now(), cam = this.cam, v = cam.view, iso = v === 'iso', Z = cam.zoom, L = Math.floor(cam.left), T = Math.floor(cam.top), W = Math.ceil(cam.w / Z) + 2, H = Math.ceil(cam.h / Z) + 2;
    // A little larger than needed and never made again for a pixel: while zooming this changes at every frame.
    if (this.world.width < W || this.world.height < H || this.world.width > W * 2.5 + 512) { this.world.width = Math.ceil(W / 128 + 0.5) * 128; this.world.height = Math.ceil(H / 128 + 0.5) * 128; }
    let g = (this.ctx = this.pix); this.sync(s);
    g.imageSmoothingEnabled = false;
    g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; g.globalCompositeOperation = 'source-over';
    g.fillStyle = '#1B6D8A'; g.fillRect(0, 0, W, H);
    g.setTransform(1, 0, 0, 1, -L, -T);
    const R = L + W, B = T + H, on = (x: number, y: number, m = 40) => x > L - m && x < R + m && y > T - m && y < B + m + (iso ? 60 : 0);
    // ---- Ground
    const pw = iso ? PIECE_W : 256, ph = iso ? PIECE_H : 256, C8 = N / CHUNK;
    for (let d = 0; d < C8 * 2; d++) for (let cx = 0; cx < C8; cx++) {
      const cy = d - cx; if (cy < 0 || cy >= C8) continue;
      const [x, y] = pieceAt(v, cx, cy); if (x > R || y > B || x + pw < L || y + ph < T) continue;
      const p = this.pieces.get(`${v}${cx},${cy}`); if (p) { g.drawImage(p, x, y); continue; }
      // Not painted yet: its tone, for the moment it takes.
      const i = at(cx * CHUNK + CHUNK / 2, cy * CHUNK + CHUNK / 2), [a, b] = project(v, cx * CHUNK, cy * CHUNK, s.elev[i]); g.fillStyle = s.ground[i] >= CANAL ? '#20809A' : (s.life[i] & 7) > 1 ? '#8AA54C' : '#7D756B'; if (iso) { g.beginPath(); g.moveTo(a, b - 8); g.lineTo(a + 256, b + 120); g.lineTo(a, b + 248); g.lineTo(a - 256, b + 120); g.fill(); } else g.fillRect(x, y, pw, ph);
    }
    // ---- Visible tiles: water that moves, and whatever the overlay says
    const [cxt, cyt] = [Math.round(cam.x), Math.round(cam.y)], span = iso ? Math.ceil(Math.max(cam.w / Z / 32 + cam.h / Z / 16, 4)) + 8 : Math.ceil(Math.max(cam.w, cam.h) / Z / 32) + 3, beat = Math.floor(now / 420);
    const each = (f: (i: number, x: number, y: number) => void) => { for (let y = Math.max(0, cyt - span); y <= Math.min(N - 1, cyt + span); y++) for (let x = Math.max(0, cxt - span); x <= Math.min(N - 1, cxt + span); x++) { const i = at(x, y), p = project(v, x, y, s.elev[i]); if (on(p[0], p[1], 20)) f(i, p[0], p[1]); } };
    const tile = (x: number, y: number, c: string, a: number, line = false) => { g.globalAlpha = a; g.drawImage(this.diamond(c, line), x - 17, y - 9); g.globalAlpha = 1; };
    const flow = look.still ? 0 : now / 1000, deep = shore(s), white = ['#7FD4DC', '#F2FCFB', '#CFF1F0'];
    /** Water going over an edge: `n` threads from `top` down to `drop`, on the right face or the left one. */
    const pour = (i: number, x: number, y: number, n: number, top: number, drop: number, right: boolean) => {
      if (n > 3 && right) { g.fillStyle = '#5CC6D2'; g.globalAlpha = Math.min(0.9, n / 9); for (let b = 0; b < 16; b++) g.fillRect(Math.round(x + 15 - b), Math.round(y + b / 2) - top, 1, drop + top); g.globalAlpha = 1; }
      for (let k = 0; k < n; k++) { const b = (k * 16) / n, px = Math.round(right ? x + 15 - b : x - 16 + b), py = Math.round(y + (right ? b / 2 : b / 2)) - top; g.fillStyle = white[(k * 7 + i) % 3]; g.globalAlpha = 0.45; g.fillRect(px, py, 1 + (k % 2), drop + top); g.globalAlpha = 1; g.fillStyle = '#F2FCFB'; for (const o of [0, 0.5]) g.fillRect(px, Math.round(py + ((flow * 1.7 + hash(k, i, 3) + o) % 1) * Math.max(1, drop + top - 5)), 2, 5); if (k % 2) g.fillRect(Math.round(px - 1 + Math.sin(flow * 9 + k) * 2), py + drop + top - 1 + (k % 3), 4, 2); }
    };
    const basin = (i: number, x: number, y: number, r: number, h: number) => {
      const L = Math.min(1.5, s.canal.level[r] / 100), up = Math.round(L * LIFT), bank = +(s.ground[i - N] < CANAL) | (+(s.ground[i + 1] < CANAL) << 1) | (+(s.ground[i + N] < CANAL) << 2), under = s.road[i] === 4 && L < 1.12;
      if (!under && up > 0) { g.globalAlpha = iso ? 1 : 0.35 + 0.65 * Math.min(1, L); g.drawImage(sheet(v, X(i), Y(i), up, bank, false), x - (iso ? 16 : 8), y - 8 - (iso ? up : 0)); g.globalAlpha = 1; }
      if (!iso) { if (!under && L > 0.1) { g.fillStyle = '#C9F1F0'; g.fillRect(Math.round(x - 8 + ((flow * 14 * (0.3 + s.canal.flow[r] / 90) + h * 16) % 13)), Math.round(y - 6 + h * 11), 3, 1); } return; }
      if (!under && up > 1) { const run = 0.25 + s.canal.flow[r] / 60; g.fillStyle = '#C9F1F0'; for (let k = 0; k < 2; k++) { const t = (flow * run + h + k / 2) % 1, a = (t - 0.5) * 16, b = ((h * 29 + k * 7) % 9) - 6; g.fillRect(Math.round(x + a - b), Math.round(y - up + (a + b) / 2), 3, 1); } }
      const drop = (s.elev[i] - s.elev[i + 1]) * LIFT; if (drop > 6 && s.ground[i + 1] >= CANAL) { const n = Math.min(16, Math.round(s.canal.flow[r] / 7)), q = reachOf(s, i + 1); if (n) pour(i, x, y, n, Math.min(up, 3), drop - (q >= 0 ? Math.round(Math.min(1.5, s.canal.level[q] / 100) * LIFT) : 0), true); }
    };
    /** What has spilled: thin and muddy, running down whatever step it finds. */
    const loose = (i: number, x: number, y: number) => {
      const d = s.flood[i], up = iso ? Math.max(1, Math.round(d * LIFT)) : 0; g.globalAlpha = Math.min(0.9, 0.5 + d * 2); g.drawImage(sheet(v, X(i), Y(i), LIFT, 0, true), x - (iso ? 16 : 8), y - 8 - up); g.globalAlpha = 1;
      if (iso && d > 0.05) for (const [j, right] of [[i + 1, true], [i + N, false]] as const) { const drop = (s.elev[i] - s.elev[j]) * LIFT; if (drop > 6 && !s.wall[j] && !D(s).occ[j]) pour(i, x, y, Math.min(10, 2 + Math.round(d * 20)), 0, drop, right); }
      if (!look.still && (X(i) * 5 + Y(i) * 3 + beat) % 11 === 0) { g.fillStyle = '#DCEBDD'; g.fillRect(Math.round(x - 4), Math.round(y - up - 1), 5, 1); }
    };
    each((i, x, y) => {
      if (s.ground[i] < CANAL) { if (s.flood[i] > 0.02) loose(i, x, y); return; }
      const r = reachOf(s, i), h = hash(X(i), Y(i), 21); if (r >= 0) { basin(i, x, y, r, h); return; } if (s.road[i] === 4) return;
      if (s.ground[i] === SEA) {
        const f = (beat * (look.still ? 0 : 1) + Math.floor(h * 13)) % 13; if (f > 5) return; const w = [4, 8, 11, 11, 8, 4][f], px = Math.round(x - 8 + h * 10), py = Math.round(y - 4 + ((h * 37) % 7));
        g.fillStyle = deep[i] < 3 ? '#A5E6DF' : '#58B6C4'; g.fillRect(px, py, w, 1); g.fillRect(px - 2, py + 1, 2, 1); g.fillRect(px + w, py + 1, 3, 1);
      }
      else if (iso) { g.fillStyle = '#C9F1F0'; for (let k = 0; k < 2; k++) { const t = (flow * 1.4 + h + k / 2) % 1, a = (t - 0.5) * 16, b = ((h * 29 + k * 7) % 12) - 6; g.fillRect(Math.round(x + a - b), Math.round(y + (a + b) / 2), 3, 1); } }
    });
    if (look.overlay === 'zones') each((i, x, y) => { if (s.zone[i]) tile(x, y, ZONES[s.zone[i]].color, 0.42); });
    if (look.overlay === 'traffic') each((i, x, y) => { const q = s.traffic[i]; if (q > 0.6) tile(x, y, q > 16 ? '#E8442A' : q > 7 ? '#F2A900' : '#7CC4D8', Math.min(0.75, 0.25 + q / 30)); });
    if (look.overlay === 'unrest') for (const c of s.citizens) { const h = get(s, c.home) ?? c, p = project(v, Math.round(c.x), Math.round(c.y), s.elev[at(Math.round(c.x), Math.round(c.y))]); tile(p[0], p[1], c.grief > 24 ? '#E8442A' : c.grief > 10 ? '#F2A900' : '#9ED27A', 0.5); void h; }
    if (look.overlay === 'defense') { for (const b of s.buildings) if (b.kind === 'tower' && b.tier) each((i, x, y) => { if (Math.hypot(X(i) - b.x, Y(i) - b.y) < 7.5) tile(x, y, has(b.stock, 'ammo') >= 1 ? '#7CC4D8' : '#E8442A', 0.16); }); }
    if (look.overlay === 'flood') { const o = outlook(s); each((i, x, y) => { const d = o.depth[i]; if (d > 0.04) { tile(x, y, d > 0.3 ? '#E8442A' : d > 0.12 ? '#F2A900' : '#7CC4D8', 0.55); } }); }
    if (look.overlay === 'drift') for (const b of s.buildings) { const d = b.drift && b.drift.k > 0.2 ? driftOf(b.drift.id) : undefined; if (d) for (let y = b.y - 1; y <= b.y + b.h; y++) for (let x = b.x - 1; x <= b.x + b.w; x++) { const i = at(x, y), p = project(v, x, y, s.elev[i]); if (on(p[0], p[1], 20)) tile(p[0], p[1], d.color, 0.15 + b.drift!.k * 0.45); } }
    if (look.overlay === 'reach') { const t = districts(s).t; each((i, x, y) => {
      if (s.ground[i] >= CANAL && !s.road[i] || s.ground[i] === ROCK || X(i) >= ABROAD) return; const v = t[i] / DAY;
      tile(x, y, v < 0 ? '#5B2A3C' : v < 0.1 ? '#3FA34D' : v < FAR / DAY ? '#A8C94A' : v < 0.45 ? '#F0A040' : '#D9502E', v < 0 ? 0.6 : 0.5);
    }); }
    if (look.overlay === 'fever') {
      // Green, the reach of the spill; red, places that carry it, the redder the worse; a dot, each person who caught it, where they did.
      each((i, x, y) => { const v = reek(s, X(i), Y(i)); if (v > 0.03 && s.ground[i] < CANAL && X(i) < ABROAD) tile(x, y, '#9DBF2F', 0.15 + v * 0.45); });
      for (const b of s.buildings) if ((b.germ ?? 0) >= DIRTY || (b.clean ?? 0) > s.tick) for (let y = b.y - 1; y <= b.y + b.h; y++) for (let x = b.x - 1; x <= b.x + b.w; x++) { const i = at(x, y), p = project(v, x, y, s.elev[i]); if (on(p[0], p[1], 20)) tile(p[0], p[1], (b.germ ?? 0) >= DIRTY ? '#E8442A' : '#7CC4D8', (b.germ ?? 0) >= DIRTY ? 0.35 + b.germ! * 0.45 : 0.4); }
      for (const q of s.cases ?? []) if (s.tick - q.t < BACK) { const p = project(v, X(q.i), Y(q.i), s.elev[q.i]); if (on(p[0], p[1], 20)) { g.fillStyle = '#1C1F24'; g.fillRect(p[0] - 4, p[1] - 4, 9, 8); g.fillStyle = '#FFD9CE'; g.fillRect(p[0] - 3, p[1] - 3, 7, 6); g.fillStyle = '#E8442A'; g.fillRect(p[0] - 1, p[1] - 1, 3, 2); } }
    }
    if (look.overlay === 'soil') each((i, x, y) => {
      if (s.ground[i] >= CANAL || s.ground[i] === ROCK || X(i) >= ABROAD) return; const r = s.rich[i], f = s.foul[i];
      if (f > 15) tile(x, y, '#A83FC4', 0.35 + f / 200); else tile(x, y, r < 35 ? '#D9502E' : r < 50 ? '#F0A040' : r < 66 ? '#D8D36A' : '#3FA34D', r < 50 || r >= 66 ? 0.62 : 0.42);
    });
    if (look.overlay === 'memory') each((i, x, y) => { const q = shadeOf(s, i); if (q) tile(x, y, q[0], q[1]); });
    // Trodden ground where they practise.
    if (s.school) for (let k = 0; k < 9; k++) { const x = X(s.school.i) - 1 + (k % 3), y = Y(s.school.i) + Math.floor(k / 3), p = project(v, x, y, s.elev[at(x, y)]); if (on(p[0], p[1])) tile(p[0], p[1], '#C9A06A', 0.75); }
    // Work waiting for hands
    for (const w of s.works) { const p = project(v, X(w.i), Y(w.i), s.elev[w.i]); if (on(p[0], p[1])) { const c = w.what === 'raze' ? '#E8442A' : w.what === 'plant' ? '#9BE06A' : w.what === 'scrub' ? '#5CC6E0' : '#F2A900'; tile(p[0], p[1], c, 0.3 + 0.12 * Math.sin(now / 300)); tile(p[0], p[1], c, 0.9, true); } }
    for (const i of look.glow) { const p = project(v, X(i), Y(i), s.elev[i]), a = look.still ? 0.6 : 0.5 + 0.35 * Math.sin(now / 260); tile(p[0], p[1], '#FFD45A', a); tile(p[0], p[1], '#FFF3C4', 1, true); }
    if (look.ghost && !look.ghost.kind) for (const i of look.ghost.tiles) { const p = project(v, X(i), Y(i), s.elev[i]); tile(p[0], p[1], look.ghost.ok ? '#EAEAE6' : '#E8442A', 0.5); tile(p[0], p[1], look.ghost.ok ? '#EAEAE6' : '#E8442A', 1, true); }
    marks(g, s, (i) => project(v, X(i), Y(i), s.elev[i]), tile, now, look.still);
    this.foot(s, look, tile);

    // ---- Everything that stands, from back to front
    const rows = iso ? this.rows.iso : this.rows.top, move: { r: number; f: () => void }[] = [], lights: [HTMLCanvasElement, number, number][] = [], row = (x: number, y: number) => Math.round((iso ? x + y : y) * 2);
    const night = 1 - Math.min(1, sunOf(s) * 2.2), D0 = D(s);
    const stand = (q: Sprite, x: number, y: number) => { g.drawImage(q.img, x - q.ox, y - q.oy); if (q.lit && night > 0.25) lights.push([q.lit, x - q.ox, y - q.oy]); };
    const lord = (x: number, y: number) => { const p = project(v, x, y, s.elev[at(Math.round(x), Math.round(y))]); if (s.chief && on(p[0], p[1])) move.push({ r: row(x, y), f: () => boss(g, s.chief!.face, Math.round(p[0]), Math.round(p[1]), iso, now, look.still) }); };
    for (const c of s.citizens) {
      if (c.aboard) continue;
      const [x, y] = this.place(s, c, k), p = project(v, x, y, this.z(s, x, y));
      if (!on(p[0], p[1], 16)) continue;
      const b = get(s, c.target);
      if (!c.path.length && b && (c.act === 'rest' || abed(s, c) || (c.act === 'work' && !['quarry', 'scrapyard', 'greenhouse', 'dock'].includes(b.kind)))) continue;
      const drills = c.act === 'drill' && !c.path.length, suit = s.school?.id === c.id && c.act === 'drill' ? 'guard' : c.guest !== undefined ? 'guest' : angry(c) ? 'angry' : c.job === 'work' ? 'work' : c.job, load = c.carry ? RES_INFO[c.carry.res].color : null, step = Math.floor(now / 130 + c.id) % 4;
      const busy = (c.act === 'work' || c.act === 'build' || c.act === 'fix') && !c.path.length;
      const pose: Pose = c.moving && !look.still ? (['a', 'b', 'c', 'b'] as const)[step] : busy || (drills && (s.school?.done ?? 0) > 0 && s.school!.id !== c.id) ? (step < 2 ? 'work1' : 'work2') : c.act === 'rest' ? 'sit' : 'a';
      move.push({ r: row(x, y), f: () => {
        const px = Math.round(p[0]), py = Math.round(p[1]);
        if (iso) { g.globalAlpha = 0.25; g.fillStyle = '#1C1F24'; g.fillRect(px - 5, py - 1, 10, 3); g.globalAlpha = 1; g.drawImage(figure(suit, pose, c.face, load, c.sick > 0), px - FIG.ox, py - FIG.oy); } else g.drawImage(crown(suit, c.face, load), px - 8, py - 6);
        if ((c.act === 'protest' || c.act === 'riot') && iso) { g.fillStyle = '#1C1F24'; g.fillRect(px + 5, py - 26, 1, 16); g.fillRect(px, py - 28, 12, 7); g.fillStyle = c.act === 'riot' ? '#E85D1A' : '#EAEAE6'; g.fillRect(px + 1, py - 27, 10, 5); }
        if (c.act === 'meet' && c.id % 2 === 0 && iso) { const q = s.groups.find((z) => z.id === c.group); if (q) this.flag(px + 6, py - 8, TOPICS[q.topic].color, look.still ? 0 : now / 260 + c.id, 18, 8); }
        if (look.pick?.type === 'citizen' && look.pick.id === c.id) { g.fillStyle = '#F2A900'; const o = Math.round(Math.sin(now / 180)); g.fillRect(px - 2, py - 25 + o, 5, 2); g.fillRect(px - 1, py - 23 + o, 3, 1); g.fillRect(px, py - 22 + o, 1, 1); }
      } });
    }
    const vehicle = (m: Mover | State['barges'][number] | State['skiffs'][number] | State['raiders'][number], make: (p: Painter, l: RGB | null) => void, name: string, load: Res | undefined, dx: number, dy: number, lift = 0) => {
      const [x, y] = this.place(s, m, k), e = m.path.length ? Math.abs(X(m.path[0]) - m.x) >= Math.abs(Y(m.path[0]) - m.y) : true, q = sprite(`${name}${e}${load}`, v, 3, 3, 30, (P) => make(e ? P : turned(P), load ? rgb(RES_INFO[load].color) : null)), p = project(v, x - (e ? dx : dy) / 16, y - (e ? dy : dx) / 16, this.z(s, x, y) + lift);
      if (on(p[0], p[1])) move.push({ r: row(x, y), f: () => stand(q, Math.round(p[0]), Math.round(p[1]) + (name !== 'cart' && !look.still ? Math.round(Math.sin(now / 700)) : 0)) });
    };
    const walkers = (m: Mover, suit: 'work' | 'guard', n: number) => { const [x, y] = this.place(s, m, k); for (let i = 0; i < n; i++) { const u = x + (i % 2) * 0.7 - 0.3, w = y + Math.floor(i / 2) * 0.7 - (i % 2) * 0.4, p = project(v, u, w, this.z(s, x, y)); if (!on(p[0], p[1], 16)) continue; const pose: Pose = m.moving && !look.still ? (['a', 'b', 'c', 'b'] as const)[Math.floor(now / 130 + i * 2) % 4] : 'a', load = 'bag' in m && Object.keys((m as State['convoys'][number]).bag).length ? '#E0A85A' : null; move.push({ r: row(u, w), f: () => { if (iso) g.drawImage(figure(suit, pose, m.face, load, false), Math.round(p[0]) - FIG.ox, Math.round(p[1]) - FIG.oy); else g.drawImage(crown(suit, m.face, load), Math.round(p[0]) - 8, Math.round(p[1]) - 6); } }); } };
    for (const c of s.carts) vehicle(c, cart, 'cart', c.carry?.res, 8, 8);
    // From upriver: a cart with goods, or people on foot. Thieves carry no light.
    for (const c of s.convoys) if (['goods', 'aid', 'envoy', 'loot'].includes(c.kind)) vehicle(c, cart, 'cart', (Object.keys(c.bag) as Res[])[0], 8, 8); else walkers(c, c.kind === 'folk' ? 'work' : 'guard', c.kind === 'folk' ? Math.min(3, c.folk.length) : 2);
    // In a lock the barge goes up or down with the water.
    for (const c of s.barges) { const crew = s.citizens.filter((q) => q.aboard === c.id).length; vehicle(c, (P, l) => barge(P, l, crew), `barge${crew}`, (Object.keys(c.cargo) as Res[])[0], 22, 8, c.phase === 'lock' && c.path.length && v === 'iso' ? (s.elev[c.path[0]] - s.elev[at(Math.round(c.x), Math.round(c.y))]) * (1 - c.wait / LOCK) : 0); }
    for (const c of s.raiders) vehicle(c, raider, 'raider', (Object.keys(c.hold) as Res[])[0], 15, 6);
    for (const c of s.skiffs) vehicle(c, skiff, 'skiff', (Object.keys(c.bag) as Res[])[0], 13, 5);
    for (const f of s.foes) { const [x, y] = this.place(s, f, k), p = project(v, x, y, this.z(s, x, y)); if (on(p[0], p[1])) move.push({ r: row(x, y), f: () => foe(g, f, Math.round(p[0]), Math.round(p[1]), v, now, look.still, s.wave?.trick) }); }
    if (s.camp) { const i = s.camp.i, p = project(v, X(i) - 1.5, Y(i) - 1.5, s.elev[i]); if (on(p[0], p[1], 90)) { move.push({ r: row(X(i), Y(i)), f: () => stand(sprite('camp', v, 3, 3, 50, camp), p[0], p[1]) }); for (let k = 0; k < keepers(s); k++) { const [a, b] = GUARDS[k % GUARDS.length], q = project(v, X(i) + a, Y(i) + b, s.elev[i]); move.push({ r: row(X(i) + a, Y(i) + b), f: () => keeper(g, k, Math.round(q[0]), Math.round(q[1]), v, now, look.still) }); } if (!s.wave && !s.chief?.ally?.by) lord(X(i) + 2.1, Y(i) + 2.3); } }
    // During an attack they watch from where theirs came in.
    if (s.wave?.from !== undefined && s.chief && s.wave.side !== 3) lord(X(s.wave.from), Y(s.wave.from));
    // Waiting for yours by the road north. If nobody is there, it is a bad sign.
    if (s.chief?.ally?.by && !s.chief.ally.plan) lord(ROAD[0], ROAD[1]);
    const eye = spied(s)?.eye?.i; if (eye !== undefined) { const p = project(v, X(eye), Y(eye), s.elev[eye]); if (on(p[0], p[1])) move.push({ r: row(X(eye), Y(eye)), f: () => watcher(g, Math.round(p[0]), Math.round(p[1]), v, now, look.still) }); }
    REACH.forEach((q, r) => { const x = q.edge, y = 52, p = project(v, x - 0.5, y - 1.5, q.e); if (on(p[0], p[1], 70)) move.push({ r: row(x, y + 1), f: () => stand(sprite(`sluice${s.canal.gate[r]}`, v, 1, 3, 60, (P) => sluice(P, s.canal.gate[r])), p[0], p[1]) }); });
    for (const c of coming(s)) { const i = c.side === 3 ? -1 : front(s, c); if (i >= 0) { const p = project(v, X(i), Y(i), s.elev[i]); if (on(p[0], p[1], 90)) move.push({ r: row(X(i), Y(i)) + 3, f: () => haze(g, c, p[0], p[1], now, look.still) }); } }
    for (const q of s.fallen) { const p = project(v, q.x - 0.5, q.y - 0.5, s.elev[at(q.x, q.y)]); if (on(p[0], p[1], 90)) move.push({ r: row(q.x, q.y), f: () => stand(sprite(`rubble${q.w}${q.h}`, v, q.w, q.h, 24, (P) => rubble(P, q.w, q.h)), p[0], p[1]) }); }
    for (const q of s.scars) if (q.stone !== undefined) { const i = q.stone, p = project(v, X(i) - 0.5, Y(i) - 0.5, s.elev[i]); if (on(p[0], p[1], 40)) move.push({ r: row(X(i), Y(i)), f: () => stand(sprite('stele', v, 1, 1, 40, stele), p[0], p[1]) }); }
    if (s.school) { const i = s.school.i, p = project(v, X(i) - 0.5, Y(i) - 0.5, s.elev[i]); if (on(p[0], p[1], 40)) move.push({ r: row(X(i), Y(i)), f: () => stand(sprite('dummy', v, 1, 1, 40, dummy), p[0], p[1]) }); }
    // A group plants its flag beside what it complains about.
    for (const q of s.groups) { const x = X(q.site), y = Y(q.site), p = project(v, x, y, s.elev[q.site]); if (on(p[0], p[1], 40)) move.push({ r: row(x, y), f: () => this.flag(Math.round(p[0]), Math.round(p[1]), TOPICS[q.topic].color, look.still ? 0 : now / 260, 34, 18) }); }
    for (const c of look.cast ?? []) { const p = project(v, c.x, c.y, c.z ?? this.z(s, c.x, c.y)); if (on(p[0], p[1], 90)) move.push({ r: row(c.x, c.y), f: () => c.paint(g, Math.round(p[0]), Math.round(p[1])) }); }
    move.sort((a, b) => a.r - b.r);
    let m = 0;
    const flash = new Map(impacts.filter((q) => s.tick - q.t < 4).map((q) => [q.i, 1])), sway = look.still ? 0 : now / 1000;
    const mid = row(cam.x, cam.y), reach = iso ? Math.ceil(cam.h / Z / 8) * 2 + 70 : Math.ceil(cam.h / Z / 16) * 2 + 12;
    for (let r = Math.max(0, mid - reach); r <= Math.min(rows.length - 1, mid + reach); r++) {
      for (const i of rows[r]) {
        if (i < 0) {
          const b = get(s, -i); if (!b) continue;
          const p = project(v, b.x - 0.5, b.y - 0.5, s.elev[at(b.x, b.y)]); if (!on(p[0], p[1], 90)) continue;
          const q = this.spriteOf(s, b); stand(q, p[0], p[1]); this.alive(s, b, p[0], p[1], sway, look);
          if (b.spore) { mould(g, p[0] + (iso ? (b.w - b.h) * 8 : b.w * 8), p[1] + (iso ? (b.w + b.h) * 4 : b.h * 8), (b.w + b.h) / 2, b.id, look.still ? 0 : now / 1000); if (b.kind !== 'greenhouse' && Math.floor(now / 600) % 3) this.badge(p[0] + (iso ? (b.w - b.h) * 8 : b.w * 8), p[1] - (iso ? 34 : -4), '#B7E36A'); }
          if (look.overlay === 'water' && b.tier && (KIND[b.kind].recipes || b.kind === 'habitat')) { const h = pressure(s, b); this.badge(p[0] + (iso ? (b.w - b.h) * 8 : b.w * 8), p[1], h > 0.7 ? '#5CC6D2' : h > 0.4 ? '#F2A900' : '#E8442A'); }
          else if (look.overlay === 'power' && KIND[b.kind].power + (KIND[b.kind].gen ?? 0) > 0 && b.tier) this.badge(p[0] + (iso ? (b.w - b.h) * 8 : b.w * 8), p[1] + (iso ? 0 : b.h * 8 - 4), KIND[b.kind].gen ? '#CFF2B0' : b.power > 0.9 ? '#7CC4D8' : b.power > 0.3 ? '#F2A900' : '#E8442A');
          else if (look.overlay === 'flood' && b.tier) { if (outlook(s).hit.includes(b.id)) this.badge(p[0] + (iso ? (b.w - b.h) * 8 : b.w * 8), p[1] - (iso ? 10 : 0), '#E8442A'); }
          else if (b.why && b.why !== 'En pausa' && !b.why.startsWith('Lleno') && Math.floor(now / 600) % 3 && !look.ghost) this.badge(p[0] + (iso ? (b.w - b.h) * 8 : b.w * 8), p[1] - (iso ? 34 : -4), '#E85D1A');
        } else {
          const x = X(i), y = Y(i), p = project(v, x - 0.5, y - 0.5, s.elev[i]); if (!on(p[0], p[1])) continue;
          if (s.wall[i]) {
            const j = +(y > 0 && s.wall[i - N] > 0) | (+(s.wall[i + 1] > 0) << 1) | (+(s.wall[i + N] > 0) << 2) | (+(s.wall[i - 1] > 0) << 3), hp = s.wallHp[i] / wallMax(s, i), hurt = hp < 0.3 ? 2 : hp < 0.65 ? 1 : 0, gt = s.gate[i], z = s.scars.length ? seam(s, i) : undefined, plate = s.tales.length > 0 && s.tales.some((t) => t.plate === i), past = !z ? 0 : z.kind === 'breach' ? (z.done ? 2 : 1) : z.tiles[0] === i ? 3 : 0;
            const q = sprite(`wall${s.wall[i]}${j}${gt}${hurt}${past}${plate}`, v, 1, 1, past === 3 ? 64 : 40, (P) => wall(P, s.wall[i], j, gt, hurt, past, plate)); stand(q, p[0], p[1]);
            if (flash.has(i)) { g.globalCompositeOperation = 'lighter'; g.globalAlpha = 0.8; g.drawImage(q.img, p[0] - q.ox, p[1] - q.oy); g.globalAlpha = 1; g.globalCompositeOperation = 'source-over'; }
            if (look.overlay === 'defense' || flash.has(i)) { g.fillStyle = '#1C1F24'; g.fillRect(p[0] - (iso ? 5 : -3), p[1] - (iso ? 22 : -7), 10, 3); g.fillStyle = hp > 0.65 ? '#CFF2B0' : hp > 0.3 ? '#F2A900' : '#E8442A'; g.fillRect(p[0] - (iso ? 4 : -4), p[1] - (iso ? 21 : -8), Math.round(8 * hp), 1); }
          } else if (s.road[i] === 5) { const west = s.elev[i - 1] - s.elev[i] > 1, up = Math.max(0, (west ? s.elev[i - 1] : s.elev[i - N]) - s.elev[i]) * LIFT, q = sprite(`steps${west}${up}`, v, 1, 1, 70, (P) => stairs(P, west, up)); g.drawImage(q.img, p[0] - q.ox, p[1] - q.oy); }
          else {
            if (s.tree[i] && !(s.camp && clears(s.camp.i, i)) && !(s.wave?.from !== undefined && s.chief && inFront(s.wave.from, i)) && !(s.chief?.ally?.by && inFront(at(...ROAD), i))) { const n = s.ground[i] === ROCK ? 7 + (Math.floor(hash(x, y, 8) * 3)) : Math.floor(hash(x, y, 8) * 9), dry = n < 7 && X(i) < ABROAD && (s.life[i] & 7) < 2, q = sprite(`tree${n}${dry ? 'x' : this.season}`, v, 1, 1, 60, (P) => (n > 6 ? rock(P, n) : dry ? snag(P, n) : tree(P, n, this.season))); g.drawImage(q.img, p[0] - q.ox + (n % 3) * 2 - 2, p[1] - q.oy + (n % 2)); }
            const f = this.edge(s, i); if (f) { const q = sprite(`fence${f}`, v, 1, 1, 14, (P) => fence(P, f === 1)); g.drawImage(q.img, p[0] - q.ox, p[1] - q.oy); }
          }
        }
      }
      while (m < move.length && move[m].r <= r) move[m++].f();
    }
    if (s.wave?.trick === 'smoke' && s.wave.way && s.foes.some((f) => f.via !== undefined)) { const i = s.wave.way.out, p = project(v, X(i), Y(i), s.elev[i]); if (on(p[0], p[1], 90)) smoke(g, p[0], p[1], now, look.still); }
    // Something is left unsaid, and it shows over the trees.
    for (const c of s.citizens) if (c.wont && !c.aboard) { const [x, y] = this.place(s, c, k), p = project(v, x, y, this.z(s, x, y)); if (!on(p[0], p[1], 16)) continue; const u = Math.round(p[0]) + 4, w = Math.round(p[1]) - (iso ? 27 : 14); g.fillStyle = '#1C1F24'; g.fillRect(u - 1, w - 1, 13, 8); g.fillRect(u + 1, w + 6, 3, 3); g.fillStyle = '#F6F1E2'; g.fillRect(u, w, 11, 6); g.fillRect(u + 1, w + 5, 2, 2); g.fillStyle = '#C2412A'; for (const q of [1, 4, 7]) g.fillRect(u + q, w + 2, 2, 2); }
    if (look.ghost?.kind) { const i = look.ghost.tiles[0], kd = KIND[look.ghost.kind], q = sprite(`${look.ghost.kind}20false${look.ghost.turned}`, v, 4, 4, 72, (P) => building(look.ghost!.turned ? turned(P) : P, look.ghost!.kind!, 2, 0, kd.w, kd.h, false)), p = project(v, X(i) - 0.5, Y(i) - 0.5, s.elev[i]); g.globalAlpha = 0.6; g.drawImage(q.img, p[0] - q.ox, p[1] - q.oy); g.globalAlpha = 1; }
    for (const q of [...shots, ...dockers.map((z) => ({ ...z, low: true }))]) if (s.tick - q.t < 3) { const a = project(v, q.x, q.y, this.z(s, q.x, q.y)), b = project(v, q.u, q.v, this.z(s, q.u, q.v)), l = Math.max(Math.abs(a[0] - b[0]), Math.abs(a[1] - b[1])); g.fillStyle = '#FFE7A0'; for (let i = 0; i < l; i += 3) g.fillRect(Math.round(a[0] + ((b[0] - a[0]) * i) / l), Math.round(a[1] - (iso ? (q.low ? 14 : 38) : 0) + ((b[1] - a[1] + (iso ? (q.low ? 4 : 32) : 0)) * i) / l), 2, 1); }

    // ---- Light and weather
    if (night > 0 || s.storm > 0) {
      g.globalCompositeOperation = 'multiply'; g.fillStyle = s.storm > 0 && night < 0.6 ? '#9FB0C0' : '#5B6CA6'; g.globalAlpha = s.storm > 0 ? Math.max(0.7, night * 0.8) : night * 0.8; g.fillRect(L, T, W, H); g.globalAlpha = 1; g.globalCompositeOperation = 'source-over';
      const live = !s.blackout && s.grid.ratio > 0.25;
      if (live) for (const [i, x, y] of lights) g.drawImage(i, x, y);
      // Lamps along the roads
      if (live && night > 0.3) each((i, x, y) => { if (s.road[i] >= 2 && (X(i) * 3 + Y(i) * 5) % 13 === 0 && !D0.occ[i]) { tile(x, y, '#FFD98A', 0.22); g.fillStyle = '#FFE9B8'; g.fillRect(x - 1, y - (iso ? 9 : 1), 2, 2); } });
    }
    if ((s.storm > 0 || (this.season === 3 && !look.still)) && !look.still) {
      const snow = this.season === 3 && s.storm <= 0; g.fillStyle = snow ? '#FFFFFF' : '#C9DCE6'; g.globalAlpha = snow ? 0.8 : 0.5;
      for (let i = 0; i < (snow ? 60 : 150); i++) { const w = cam.w / Z, h = cam.h / Z, sp = snow ? 14 : 260, x = (hash(i, 1, 5) * w + (snow ? Math.sin(now / 900 + i) * 6 : -now / 9)) % w, y = (hash(i, 2, 5) * h + (now / 1000) * sp) % h; g.fillRect(Math.round(L + (x < 0 ? x + w : x)), Math.round(T + y), 1, snow ? 1 : 5); }
      g.globalAlpha = 1;
    }
    look.over?.(g);
    // ---- The world to the screen, and on top of it everything that is read
    g = this.ctx = this.out; g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; g.globalCompositeOperation = 'source-over'; g.imageSmoothingEnabled = Z < 2 && Z % 1 > 0; g.drawImage(this.world, 0, 0, W, H, (L - cam.left) * Z, (T - cam.top) * Z, W * Z, H * Z); g.imageSmoothingEnabled = false;
    this.words(s, k); this.counts(s, look.pick);
    if (look.overlay === 'memory' || look.overlay === 'drift' || look.overlay === 'soil' || look.overlay === 'reach' || look.overlay === 'fever') { g.setTransform(1, 0, 0, 1, 0, 0); g.font = `700 ${14 * this.dpr}px ui-sans-serif, system-ui, sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle'; this.named = plates(g, look.overlay === 'fever' ? this.sick(s) : look.overlay === 'reach' ? districts(s).list.map((d) => ({ name: plate(d), color: d.n && left(d) < LOW ? '#FF9A73' : '#A5D96F', at: this.banner(s, at(d.b.x, d.b.y)), type: 'building' as const, id: d.b.id })) : look.overlay === 'soil' ? s.buildings.filter(isField).map((b) => { const c = cropOf(b), f = foulOf(s, b); return { name: f > 35 ? `${c.name}, sucia` : `${c.name} ${Math.round(richOf(s, b))} %`, color: f > 35 ? '#E2A5F2' : c.color, at: this.banner(s, at(b.x, b.y)), type: 'building' as const, id: b.id }; }) : look.overlay === 'memory' ? s.tales.filter((t) => up(s, t)).map((t) => ({ name: t.name, color: BRASS, at: this.banner(s, t.plate!), type: 'tale' as Plate['type'], id: t.id })).concat(scars(s).map((q) => ({ name: q.name, color: TINT[q.kind], at: this.banner(s, q.stone ?? at(Math.round(q.x), Math.round(q.y))), type: 'scar', id: q.id }))) : s.buildings.filter((b) => turned_(b) || turning(b)).sort((a, b) => +!!turned_(b) - +!!turned_(a)).map((b) => { const d = driftOf(b.drift!.id); return { name: turned_(b) ? d.name : `${d.name} ${Math.round(b.drift!.k * 100)} %`, color: d.color, at: this.banner(s, at(b.x, b.y)), type: 'building', id: b.id }; }), this.dpr); g.textBaseline = 'alphabetic'; } else this.named = [];
    if (s.tick - s.alarm < 40 && s.alarm && s.foes.length) { g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 0.5 * (0.5 + 0.5 * Math.sin(now / 120)); g.strokeStyle = '#E8442A'; g.lineWidth = 8 * this.dpr; g.strokeRect(0, 0, cam.w, cam.h); g.globalAlpha = 1; }
    if (this.old && now - this.turned < 260) { g.setTransform(1, 0, 0, 1, 0, 0); const a = (now - this.turned) / 260; g.globalAlpha = 1 - a; const y = cam.h * 0.5 * a * 0.25; g.drawImage(this.old, 0, -y, cam.w, cam.h + y * 2); g.globalAlpha = 1; } else this.old = null;
    this.ms = performance.now() - t0;
  }
  /** What each place that spreads fever wears on the map. */
  private sick(s: State) {
    const leak = leaking(s), l = hot(s).filter((q) => q.b !== leak).map((q) => ({ b: q.b, name: scrubbing(s, q.b) ? 'Van a limpiar' : `${KIND[q.b.kind].name}: ${q.n}` }));
    return [...(leak ? [{ b: leak, name: scrubbing(s, leak) ? 'Van a limpiar' : 'Lodo en la calle' }] : []), ...l].map((q) => ({ name: q.name, color: scrubbing(s, q.b) ? '#9ADCF0' : '#FF9A73', at: this.banner(s, at(q.b.x, q.b.y)), type: 'building' as const, id: q.b.id }));
  }
  /** Corners around what is selected, and the way it is going. */
  private foot(s: State, look: Look, tile: (x: number, y: number, c: string, a: number, line?: boolean) => void) {
    const q = look.pick, v = this.cam.view; if (!q) return;
    const put = (x: number, y: number, c = '#F2A900', a = 0.9) => { const p = project(v, x, y, s.elev[at(x, y)]); tile(p[0], p[1], c, a * 0.4); tile(p[0], p[1], c, a, true); };
    if (q.type === 'building') { const b = get(s, q.id); if (b) for (let y = b.y; y < b.y + b.h; y++) for (let x = b.x; x < b.x + b.w; x++) put(x, y); }
    else if (q.type === 'scar') { const z = s.scars.find((c) => c.id === q.id); if (z) for (const i of z.stone !== undefined ? [z.stone] : z.tiles.length ? z.tiles : [at(Math.round(z.x), Math.round(z.y))]) put(X(i), Y(i)); }
    else if (q.type === 'tale') { const z = s.tales.find((c) => c.id === q.id); if (z) put(X(z.plate ?? z.i), Y(z.plate ?? z.i)); }
    else if (q.type === 'tile') put(X(q.id), Y(q.id));
    else { const m = [...s.citizens, ...s.carts, ...s.barges, ...s.foes].find((c) => c.id === q.id); if (m) { for (const i of m.path) { const p = project(v, X(i), Y(i), s.elev[i]); this.ctx.fillStyle = '#F2A900'; this.ctx.fillRect(p[0] - 1, p[1] - 1, 3, 2); } if (q.type !== 'citizen') put(Math.round(m.x), Math.round(m.y)); if ('stops' in m) this.round(s, m); } }
  }
  /** The whole round of a barge: a dotted line through its docks. */
  private round(s: State, b: State['barges'][number]) {
    const v = this.cam.view, key = b.stops.map((t) => t.dock).join() + D(s).version, l = b.stops.map((t) => get(s, t.dock)).filter((q): q is Building => !!q);
    if (this.way.key !== key) {
      const path: number[] = [];
      l.forEach((a, i) => { const z = l[(i + 1) % l.length], from = berth(s, a); if (from >= 0 && z !== a) path.push(...(route(s, X(from), Y(from), z.x, z.y, z.w, z.h, 'boat') ?? [])); });
      this.way = { key, path };
    }
    this.way.path.forEach((i, k) => { const p = project(v, X(i), Y(i), s.elev[i]); this.ctx.fillStyle = '#1C1F24'; this.ctx.fillRect(p[0] - 2, p[1] - 2, 5, 4); this.ctx.fillStyle = '#F6F3EA'; this.ctx.fillRect(p[0] - 1, p[1] - 1, 3, 2); });
  }
  private way: { key: string; path: number[] } = { key: '', path: [] };
  private badge(x: number, y: number, c: string) { const g = this.ctx; g.fillStyle = '#1C1F24'; g.fillRect(x - 4, y - 5, 8, 9); g.fillStyle = c; g.fillRect(x - 3, y - 4, 6, 7); g.fillStyle = '#1C1F24'; g.fillRect(x - 1, y - 3, 2, 3); g.fillRect(x - 1, y + 1, 2, 1); }
  /** Smoke, blades and sparks: small proof that something is running. */
  private alive(s: State, b: Building, x: number, y: number, t: number, look: Look) {
    const g = this.ctx, iso = this.cam.view === 'iso', u = (q: number[]): [number, number] => { const a = b.turned ? q[1] : q[0], c = b.turned ? q[0] : q[1]; return iso ? [x + a - c, y + (a + c) / 2 - q[2]] : [x + a, y + c]; }, l = LIVE[b.kind], roof = ROOF_MILL[b.kind];
    if (b.tier) for (const q of [...(l?.spin ?? []), ...(roof && b.tier >= 3 ? [roof] : [])]) {
      const [cx, cy] = u(q), big = b.kind === 'turbine' ? 13 : 8, w = look.still ? b.id : t * windOf(s) * 5 + b.id;
      for (const c of ['#3A3B3E', '#F6F3EA']) { g.fillStyle = c; for (const i of spin) for (let r = 1; r < big; r++) { const a = w + (i * Math.PI * 2) / 3, o = c === '#3A3B3E' ? 1 : 0; g.fillRect(Math.round(cx + Math.cos(a) * r * (iso ? 0.8 : 1)) - o, Math.round(cy + Math.sin(a) * r) - o, 2 + o * 2 - +(r > big * 0.6), 2 + o * 2 - +(r > big * 0.6)); } }
    }
    if (b.kind === 'mill' && b.tier) {
      const [cx, cy] = u([8, 12, 20]), w = look.still ? b.id : t * (0.3 + millOf(s, b) * 3), R = iso ? 13 : 7;
      for (const [c, o] of [['#3A3B3E', 1], ['#B5814E', 0]] as const) { g.fillStyle = c; for (let i = 0; i < 40; i++) { const a = (i / 40) * Math.PI * 2; g.fillRect(Math.round(cx + Math.cos(a) * R * 0.7) - o, Math.round(cy + Math.sin(a) * R) - o, 2 + o * 2, 2 + o * 2); } for (let i = 0; i < 8; i++) { const a = w + (i / 8) * Math.PI * 2; for (let q = 1; q < R + 3; q++) g.fillRect(Math.round(cx + Math.cos(a) * q * 0.7) - o, Math.round(cy + Math.sin(a) * q) - o, (q > R - 2 ? 3 : 1) + o * 2, (q > R - 2 ? 3 : 1) + o * 2); } }
      return;
    }
    if (look.still || b.eff <= 0.05 || !b.tier) return;
    for (const q of l?.smoke ?? []) { const from = u(q); for (let i = 0; i < 4; i++) { const a = (t * 0.35 + i / 4 + (b.id % 7) / 7) % 1, r = 2 + Math.round(a * 4); g.globalAlpha = 0.6 * (1 - a); g.fillStyle = b.kind === 'generator' ? '#4A4E54' : '#F1EDE2'; g.fillRect(Math.round(from[0] + Math.sin(a * 5 + i) * 2 + a * 9 - r / 2), Math.round(from[1] - a * 24), r, r - 1); } }
    g.globalAlpha = 1;
  }
  /** A pole and a cloth that waves. */
  private flag(x: number, y: number, c: string, t: number, h: number, w: number) {
    const g = this.ctx, deep = w >> 1; g.fillStyle = '#1C1F24'; g.fillRect(x - 1, y - h - 1, 3, h + 2); g.fillStyle = '#D9D4C6'; g.fillRect(x, y - h, 1, h);
    for (let i = 0; i < w; i++) { const d = Math.round(Math.sin(t - i * 0.55) * (i / w) * 2.2), e = i > w - 4 ? Math.abs(i - w + 2) + 1 : 0; g.fillStyle = '#1C1F24'; g.fillRect(x + 1 + i, y - h + d - 1, 2, deep + 2 - e); g.fillStyle = c; g.fillRect(x + 1 + i, y - h + d, 1, deep - e); }
  }
  /** How many stand under each flag. */
  private counts(s: State, pick: Pick) {
    const g = this.ctx, d = this.dpr; g.setTransform(1, 0, 0, 1, 0, 0); g.font = `700 ${14 * d}px ui-sans-serif, system-ui, sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle';
    for (const q of s.groups) {
      const [x, y] = this.banner(s, q.site), n = String(s.citizens.filter((c) => c.group === q.id).length), w = (n.length * 9 + 14) * d, c = TOPICS[q.topic].color;
      g.fillStyle = '#1C1F24'; g.fillRect(x - w / 2 - 2 * d, y - 13 * d, w + 4 * d, 26 * d); g.fillStyle = c; g.fillRect(x - w / 2, y - 11 * d, w, 22 * d); g.fillStyle = '#1C1F24'; g.fillText(n, x, y + d);
      if (q.phase === 'strike' || q.phase === 'ask') { g.fillStyle = q.phase === 'strike' ? '#E8442A' : '#F2A900'; g.fillRect(x + w / 2 - 3 * d, y - 16 * d, 8 * d, 8 * d); }
    }
    // The stops of the barge that is open, in order.
    const chosen = pick?.type === 'barge' ? s.barges.find((c) => c.id === pick.id) : undefined;
    chosen?.stops.forEach((t, i) => { const b = get(s, t.dock); if (!b || chosen.stops.findIndex((q) => q.dock === t.dock) !== i) return; const n = chosen.stops.map((q, k) => (q.dock === t.dock ? k + 1 : 0)).filter(Boolean).join(' · '), [x, top] = this.banner(s, at(b.x, b.y)), y = top + (waiting(s, b) ? 0 : 36 * d), w = (n.length * 8 + 18) * d; g.fillStyle = '#1C1F24'; g.fillRect(x - w / 2 - 2 * d, y - 43 * d, w + 4 * d, 28 * d); g.fillStyle = '#F6F3EA'; g.fillRect(x - w / 2, y - 41 * d, w, 24 * d); g.fillStyle = '#1C1F24'; g.fillText(n, x, y - 28 * d); });
    // The villages by name, and which ones wait for an answer.
    const rig = s.buildings.find((b) => b.kind === 'platform'), signs = s.towns.map((t) => ({ id: t.id, n: nameOf(t), call: t.ask ? !t.ask.yes : s.skiffs.some((g) => g.town === t.id && g.people > 0 && !g.yes) }));
    if (rig) signs.push({ id: rig.id, n: KIND.platform.name, call: !!s.corp?.offer });
    for (const { id, n, call } of signs) {
      const b = get(s, id)!, q = this.spriteOf(s, b), v = this.cam.view, p = project(v, b.x - 0.5, b.y - 0.5, s.elev[at(b.x, b.y)]), x = (p[0] - q.ox + q.img.width / 2 - this.cam.left) * this.cam.zoom, y = (p[1] - q.oy - this.cam.top) * this.cam.zoom - (chosen ? 52 : 16) * d, w = (n.length * 8 + 16) * d;
      g.fillStyle = call ? '#F4A81D' : '#F7ECD3'; g.strokeStyle = '#2A2523'; g.lineWidth = 2.5 * d; g.beginPath(); g.roundRect(x - w / 2 - 3 * d, y - 13 * d, w + 6 * d, 26 * d, 13 * d); g.fill(); g.stroke(); g.fillStyle = '#2A2523'; g.fillText(n, x, y + d);
    }
    for (const r of s.raiders) if (r.phase !== 'away') {
      const p = this.cam.screen(r.x, r.y, 0), y = p[1] - 46 * this.cam.zoom - 12 * d, w = 104 * d;
      g.fillStyle = '#1C1F24'; g.fillRect(p[0] - w / 2 - 2 * d, y - 12 * d, w + 4 * d, 28 * d); g.fillStyle = '#E8442A'; g.fillRect(p[0] - w / 2, y - 10 * d, w, 20 * d); g.fillStyle = '#FFFFFF'; g.fillText('Saqueadores', p[0], y + d); g.fillStyle = '#FF9A8A'; g.fillRect(p[0] - w / 2, y + 11 * d, w * Math.max(0, r.hp / r.maxHp), 3 * d);
    }
    // The stretch they have chosen, in the colour of its odds, over trees and all.
    const way = breachAt(s); if (way) {
      const up = this.cam.view === 'iso' ? 26 * this.cam.zoom : 0, p = way.l.map((i) => this.cam.screen(X(i), Y(i), s.elev[i])), [a, b] = [p[0], p[p.length - 1]], e = way.l.length > 1 ? 0.5 / (way.l.length - 1) : 0, dx = e ? (b[0] - a[0]) * e : 10 * d, dy = (b[1] - a[1]) * e;
      const line = (c: string, w: number) => { g.strokeStyle = c; g.lineWidth = w * d; g.beginPath(); g.moveTo(a[0] - dx, a[1] - dy - up); g.lineTo(b[0] + dx, b[1] + dy - up); g.stroke(); };
      g.lineCap = 'round'; line('#1C1F24', 9); line(HUE[verdict(s)?.now.state ?? 'fall'], 5); g.lineCap = 'butt';
    }
    // When they come, over the last print.
    for (const q of coming(s)) { const [x, y] = this.omen(s, q), o = q === s.omen ? verdict(s) : null, n = `En ${hours((q.at - s.tick) / DAY)}${o ? `: ${SAYS[o.now.state].toLowerCase()}` : ''}`, w = (n.length * 7.6 + 22) * d; g.fillStyle = o?.now.state === 'hold' ? '#24401FE6' : '#5B1F16E6'; g.strokeStyle = o ? HUE[o.now.state] : '#FFB39A'; g.lineWidth = 1.5 * d; g.beginPath(); g.roundRect(x - w / 2, y - 14 * d, w, 28 * d, 14 * d); g.fill(); g.stroke(); g.fillStyle = '#FFE3D6'; g.fillText(n, x, y + d); }
    // How many barges wait at a dock.
    for (const b of docks(s)) { const n = waiting(s, b); if (!n) continue; const [x, y] = this.banner(s, at(b.x, b.y)); g.fillStyle = '#1C1F24'; g.fillRect(x - 32 * d, y - 13 * d, 64 * d, 26 * d); g.fillStyle = '#F2A900'; g.fillRect(x - 30 * d, y - 11 * d, 60 * d, 22 * d); g.fillStyle = '#1C1F24'; g.fillText(`cola ${n}`, x, y + d); }
    g.textBaseline = 'alphabetic';
  }
  /** The names on the map right now: middle, width and whose they are, to be able to touch them. */
  private named: [number, number, number, Plate][] = [];
  private omen(s: State, q: Coming): [number, number] { const i = q.side === 3 ? at(95, 62) : q.way?.i ?? front(s, q); return i < 0 ? [-999, -999] : this.banner(s, i); }
  private banner(s: State, i: number): [number, number] { const p = this.cam.screen(X(i), Y(i), s.elev[i]), iso = this.cam.view === 'iso'; return [p[0], p[1] - (iso ? 36 : 12) * this.cam.zoom - 16 * this.dpr]; }
  /** Little words that say what has just happened, where it happened. */
  private words(s: State, k: number) {
    const g = this.ctx, d = this.dpr; g.setTransform(1, 0, 0, 1, 0, 0); g.font = `600 ${13 * d}px ui-sans-serif, system-ui, sans-serif`; g.textAlign = 'center'; g.lineJoin = 'round';
    const used: number[][] = [];
    for (const f of s.floats.slice(-14)) {
      const a = (s.tick - f.t + k) / 26; if (a >= 1) continue;
      const p = this.cam.screen(f.x, f.y, this.z(s, Math.max(0, f.x), Math.max(0, f.y))); let y = p[1] - (24 + a * 26) * d;
      while (used.some((q) => Math.abs(q[0] - p[0]) < 80 * d && Math.abs(q[1] - y) < 15 * d)) y -= 15 * d;
      used.push([p[0], y]);
      g.globalAlpha = a > 0.7 ? (1 - a) / 0.3 : 1; g.lineWidth = 4 * d; g.strokeStyle = '#1C1F24'; g.strokeText(f.text, p[0], y); g.fillStyle = TIP[f.tone]; g.fillText(f.text, p[0], y);
    }
    g.globalAlpha = 1;
  }
  /** What is under the finger: people and vehicles first, then buildings by their real shape, then the ground. */
  hit(s: State, sx: number, sy: number): Pick {
    const v = this.cam.view, px = sx / this.cam.zoom + this.cam.left, py = sy / this.cam.zoom + this.cam.top, slack = Math.max(8, (18 * this.dpr) / this.cam.zoom);
    for (const q of s.groups) { const p = this.banner(s, q.site); if (Math.abs(p[0] - sx) < 24 * this.dpr && sy > p[1] - 22 * this.dpr && sy < p[1] + Math.max(24 * this.dpr, 24 * this.cam.zoom)) return { type: 'group', id: q.id }; }
    for (const q of coming(s)) { const p = this.omen(s, q); if (Math.abs(p[0] - sx) < 76 * this.dpr && Math.abs(p[1] - sy) < 24 * this.dpr) return { type: 'omen', id: q.side }; }
    for (const q of this.named) if (Math.abs(q[0] - sx) < q[2] / 2 && Math.abs(q[1] - sy) < 22 * this.dpr) return { type: q[3].type, id: q[3].id };
    if (s.camp) { const i = s.camp.i, p = project(v, X(i), Y(i), s.elev[i]); if (Math.hypot(p[0] - px, (p[1] - 8 - py) * 1.4) < Math.max(26, slack)) return { type: 'camp', id: i }; }
    const eye = spied(s)?.eye?.i; if (eye !== undefined) { const p = project(v, X(eye), Y(eye), s.elev[eye]); if (Math.hypot(p[0] - px, p[1] - 8 - py) < slack) return { type: 'omen', id: 3 }; }
    let best: Pick = null, d = slack;
    const try_ = (type: 'citizen' | 'cart' | 'barge' | 'raider' | 'foe', m: { id: number; x: number; y: number }, up: number) => { const p = project(v, m.x, m.y, this.z(s, m.x, m.y)), e = Math.hypot(p[0] - px, p[1] - (v === 'iso' ? up : 0) - py); if (e < d) { d = e; best = { type, id: m.id }; } };
    for (const c of s.citizens) { const b = get(s, c.target); if (c.aboard) continue; if (!c.path.length && b && (c.act === 'rest' || c.act === 'work' || abed(s, c))) continue; try_('citizen', c, 8); }
    for (const c of s.carts) try_('cart', c, 4);
    for (const c of s.barges) try_('barge', c, 4);
    for (const c of s.raiders) try_('raider', c, 12);
    for (const c of s.foes) try_('foe', c, (TALL[c.profile] ?? 14) / 2);
    for (const c of s.skiffs) { const p = project(v, c.x, c.y, 0); if (Math.hypot(p[0] - px, p[1] - 8 - py) < Math.min(d, 14)) return { type: 'building', id: c.town }; }
    if (best && d < 9) return best;
    const l = [...s.buildings].sort((a, b) => b.x + b.y + (b.w + b.h) / 2 - a.x - a.y - (a.w + a.h) / 2);
    for (const b of l) { const p = project(v, b.x - 0.5, b.y - 0.5, s.elev[at(b.x, b.y)]), q = this.spriteOf(s, b), x = Math.floor(px - p[0] + q.ox), y = Math.floor(py - p[1] + q.oy); if (x >= 0 && y >= 0 && x < q.img.width && y < q.img.height && q.mask[y * q.img.width + x]) return { type: 'building', id: b.id }; }
    if (best) return best;
    for (let r = 0; r < REACH.length; r++) { const q = this.cam.screen(REACH[r].edge + 0.3, 52, REACH[r].e + (v === 'iso' ? 2 : 0)), w = Math.max(22 * this.dpr, 20 * this.cam.zoom); if (Math.abs(q[0] - sx) < w && Math.abs(q[1] - sy) < w) return { type: 'sluice', id: r }; }
    const i = this.cam.pick(s, sx, sy); if (i < 0) return null;
    if (s.school && s.citizens.some((c) => c.id === s.school!.id) && (i === s.school.i || (v === 'iso' && (i === s.school.i + 1 || i === s.school.i + N)))) return { type: 'citizen', id: s.school.id };
    const stone = s.scars.find((q) => q.stone !== undefined && (q.stone === i || (v === 'iso' && (q.stone === i - 1 || q.stone === i - N)))); if (stone && !D(s).occ[i] && !s.wall[i]) return { type: 'scar', id: stone.id };
    const o = D(s).occ[i], f = !o && s.fallen.find((q) => covers(q, X(i), Y(i))); if (f) return { type: 'fallen', id: f.id };
    return o ? { type: 'building', id: o } : { type: 'tile', id: i };
  }
}
