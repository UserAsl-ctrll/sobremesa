/** Paints the city: the ground piece by piece, then whatever stands on it from the back to the front, then the light. */
import { hash } from '../town/rng.ts';
import { CHUNK, FAC, GOOD, N, SERVICE, ZONE, ZONES, type Care, type Fac, type ServiceId } from '../town/data.ts';
import { ROCK, SEA, X, Y, at, get, inside, isZone, hourOf, living, net, season, staff, tiles, type City, type Draft, type Lot, type Person } from '../town/city.ts';
import { pace } from '../town/folk.ts';
import { care } from '../town/life.ts';
import type { Mayor } from '../town/mayor.ts';
import { PUFF, block } from './blocks.ts';
import { Camera, LEAST, LIFT, project } from './camera.ts';
import { PIECE_H, PIECE_W, paints, piece, pieceAt, shore, slope } from './ground.ts';
import { rock, scaffold, snag, tree, van } from './models.ts';
import { canvas, rgb, sprite, type Sprite } from './paint.ts';
import { FIG, RIDE, diamond, figure, ride, type Pose } from './sprites.ts';

export type Layer = '' | 'mood' | 'fac' | 'life' | 'rich' | 'smoke' | 'level' | Care;
export interface View { layer: Layer; draft: Draft | null; zone: string; ghost: { id: ServiceId; x: number; y: number; ok: boolean; road: number[] } | null; pick: number; who: number; zones: boolean; still: boolean }
/** From bad to good, readable without telling red from green: dark plum, orange, pale yellow, green. */
const RAMP = ['#5B2A3C', '#B8452E', '#E98A2C', '#F5D35C', '#A9CF55', '#3F9A48'];
export const ramp = (v: number) => RAMP[Math.max(0, Math.min(5, Math.floor(v * 6)))];
/** Night follows the clock, and comes sooner in winter. */
export const nightOf = (c: City) => { const h = hourOf(c), down = [19.6, 20.6, 19, 17.8][season(c)], up = [6.2, 5.6, 6.6, 7.2][season(c)]; return h < up - 1 || h > down + 1.2 ? 1 : h < up ? up - h : h > down ? (h - down) / 1.2 : 0; };
const MARK: Record<string, string[]> = {
  heart: ['.rr.rr.', 'rrrrrrr', 'rrrrrrr', '.rrrrr.', '..rrr..', '...r...'], tear: ['...b...', '...b...', '..bbb..', '..bwb..', '..bbb..', '.......'], angry: ['..rrr..', '..rrr..', '...r...', '...r...', '.......', '...r...'], idea: ['..yyy..', '.yyyyy.', '.yywyy.', '..yyy..', '..ggg..', '...g...'], note: ['...kkk.', '...k.k.', '...k.k.', '.kkk.k.', '.kkkkk.', '...kkk.'], leaf: ['....vv.', '..vvvv.', '.vvvvv.', '.vvvv..', '.gvv...', 'g......'], sleep: ['ooooo..', '...o...', '..o....', '.ooooo.', '.......', '.......'], fist: ['.kkkkk.', '.kwkwk.', '.kkkkk.', '.kkkkk.', '..kkk..', '..kkk..'],
  bolt: ['....y..', '...yy..', '..yyyy.', '...yy..', '..yy...', '..y....'], drop: ['...b...', '..bbb..', '..bbb..', '.bbbbb.', '.bbwbb.', '..bbb..'], sad: ['.ooooo.', 'ok.o.ko', 'ooooooo', 'oo...oo', 'o.ooo.o', '.ooooo.'], shut: ['r.....r', '.r...r.', '..r.r..', '..r.r..', '.r...r.', 'r.....r'], road: ['.g...g.', '.g.w.g.', '.g...g.', 'g..w..g', 'g.....g', 'g..w..g'],
};
const NIGHT = '#7D8BC0', dim = new WeakMap<HTMLCanvasElement, HTMLCanvasElement>();
/** The same drawing after dark, with its windows lit or not. Made once, so that a night costs what a day does. */
function dark(img: HTMLCanvasElement, lit: HTMLCanvasElement | null = null): HTMLCanvasElement {
  const key = lit ?? img, old = dim.get(key); if (old) return old; const v = canvas(img.width, img.height), g = v.getContext('2d')!; g.drawImage(img, 0, 0); g.globalCompositeOperation = 'multiply'; g.fillStyle = NIGHT; g.fillRect(0, 0, v.width, v.height); g.globalCompositeOperation = 'destination-in'; g.drawImage(img, 0, 0); g.globalCompositeOperation = 'source-over'; if (lit) g.drawImage(lit, 0, 0); dim.set(key, v); return v;
}
const TINT: Record<string, string> = { y: '#FFC526', b: '#3FA9D8', w: '#FFFFFF', o: '#E8823A', k: '#2A2523', r: '#C8413A', g: '#5F5A55', v: '#5FA845' };

type Ink = (img: HTMLCanvasElement, x: number, y: number, a?: number, lit?: HTMLCanvasElement | null) => void;
export class TownView {
  cam = new Camera(); dpr = 1; most = 3; ms = 0;
  private out: CanvasRenderingContext2D; private world = document.createElement('canvas'); private pix = this.world.getContext('2d', { alpha: false })!;
  private pieces = new Map<string, HTMLCanvasElement>(); private late = new Set<string>(); private making: { key: string; go: Generator<void, HTMLCanvasElement> } | null = null;
  private seen: City | null = null; private season = -1; private lived = true; private version = -1; private rows: number[][] = [];
  private shown: { l: Lot; s: Sprite; x: number; y: number }[] = []; private folk: { f: Person; x: number; y: number }[] = []; private me = { x: 0, y: 0 };
  constructor(public el: HTMLCanvasElement) { this.out = el.getContext('2d', { alpha: false })!; }
  resize() { this.dpr = Math.min(this.most, window.devicePixelRatio || 1); const w = Math.round(this.el.clientWidth * this.dpr), h = Math.round(this.el.clientHeight * this.dpr); if (this.el.width !== w || this.el.height !== h) { this.el.width = w; this.el.height = h; } this.cam.w = w; this.cam.h = h; this.cam.dpr = this.dpr; }

  // ---------------------------------------------------------------- The ground
  private sync(c: City) {
    const q = net(c), s = season(c);
    if (this.seen !== c) { this.pieces.clear(); this.late.clear(); this.making = null; this.seen = c; this.season = s; this.version = -1; q.dirty.clear(); }
    if (this.season !== s) { this.season = s; for (const k of this.pieces.keys()) this.late.add(k); }
    if (q.dirty.size) { for (const i of q.dirty) for (let v = -1; v < 2; v += 1) for (let u = -1; u < 2; u += 1) if (inside(X(i) + u, Y(i) + v)) { const k = `${((X(i) + u) / CHUNK) | 0},${((Y(i) + v) / CHUNK) | 0}`; if (this.pieces.has(k)) this.late.add(k); } if (this.making && this.late.has(this.making.key)) this.making = null; q.dirty.clear(); this.version = -1; }
    this.grow(c); if (this.version === q.version) return; this.version = q.version;
    const r: number[][] = Array.from({ length: N * 4 }, () => []); for (let i = 0; i < N * N; i++) if (c.tree[i] && !c.road[i] && !q.occ[i]) r[(X(i) + Y(i)) * 2].push(i); else if (c.ground[i] === ROCK && hash(X(i), Y(i), 5) < 0.12) r[(X(i) + Y(i)) * 2].push(i);
    for (const l of c.lots) r[(l.x + l.y) * 2 + l.w + l.h - 2].push(-l.id); this.rows = r;
  }
  /** A little per frame, so that nobody waits: first what is missing on screen, then what has changed. */
  private grow(c: City) {
    const ask = this.near(this.cam.zoom), t = performance.now(); if (!ask.some((k) => this.pieces.has(k))) for (const k of ask) { const [x, y] = k.split(',').map(Number); this.pieces.set(k, piece(c, x, y, this.season)); }
    const gone = ask.filter((k) => !this.pieces.has(k)), most = gone.length ? 9 : 3.5; if (gone.length && this.making && !gone.includes(this.making.key)) this.making = null;
    do {
      if (!this.making) { const key = gone.find((k) => !this.pieces.has(k)) ?? ask.find((k) => this.late.has(k)) ?? this.near(LEAST * this.dpr).find((k) => !this.pieces.has(k) || this.late.has(k)); if (!key) break; this.late.delete(key); const [x, y] = key.split(',').map(Number); this.making = { key, go: paints(c, x, y, this.season) }; }
      const m = this.making.go.next(); if (m.done) { this.pieces.set(this.making.key, m.value); this.making = null; }
    } while (performance.now() - t < most);
  }
  private near(zoom: number): string[] {
    const [mx, my] = project(this.cam.x, this.cam.y), a = this.cam.w / zoom / 2, b = this.cam.h / zoom / 2 + 14, l: [number, string][] = [];
    for (let y = 0; y < N / CHUNK; y++) for (let x = 0; x < N / CHUNK; x++) { const [u, v] = pieceAt(x, y); if (u < mx + a && u + PIECE_W > mx - a && v < my + b && v + PIECE_H > my - b) l.push([Math.abs(u + PIECE_W / 2 - mx) + Math.abs(v + PIECE_H / 2 - my), `${x},${y}`]); }
    return l.sort((p, q) => p[0] - q[0]).map((q) => q[1]);
  }
  private z(c: City, x: number, y: number) { const u = Math.max(0, Math.min(N - 1, Math.round(x))), v = Math.max(0, Math.min(N - 1, Math.round(y))); return slope(c, u, v, x - u, y - v); }

  look(c: City, l: Pick<Lot, 'kind' | 'lv' | 'look' | 'w' | 'h' | 'x' | 'y'> & Partial<Lot>): Sprite {
    if (!l.lv) { const q = Math.round((1 - (l.left ?? 0) / Math.max(1, l.total ?? 1)) * 4) / 4; return sprite(`site${l.w}${l.h}${q}`, l.w, l.h, 60, (p) => scaffold(p, l.w, l.h, q)); }
    const zone = isZone(l.kind), look = zone ? l.look : 0, rich = l.kind === 'farm' && l.lv === 1 ? Math.round(Math.min(1, c.rich[at(l.x, l.y)] / 80) * 3) / 3 : 0, grey = l.id !== undefined && !l.left && l.kind === 'home' && !this.lived;
    return sprite(`${l.kind}${l.lv}${l.w}${look}${rich}${grey ? 'x' : ''}${l.left ? 'o' : ''}`, l.w, l.h, 130, (p) => { const add = p.add.bind(p), r = Math.round; p.add = (s) => add({ ...s, u: r(s.u), v: r(s.v), z: r(s.z), w: r(s.w), d: r(s.d), h: r(s.h) }); block(p, l, rich); if (grey) p.stain(() => 0.75, rgb('#6B655E')); if (l.left) scaffold(p, l.w, l.h, 0.5, false); });
  }

  draw(c: City, me: Mayor, k: number, now: number, o: View) {
    const t0 = performance.now(), cam = this.cam, Z = cam.zoom, L = Math.floor(cam.left), T = Math.floor(cam.top), W = Math.ceil(cam.w / Z) + 2, H = Math.ceil(cam.h / Z) + 2;
    if (this.world.width < W || this.world.height < H || this.world.width > W * 2.5 + 512) { this.world.width = Math.ceil(W / 128 + 0.5) * 128; this.world.height = Math.ceil(H / 128 + 0.5) * 128; }
    this.sync(c); const g = this.pix, q = net(c), R = L + W, B = T + H; g.imageSmoothingEnabled = false; g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; g.globalCompositeOperation = 'source-over'; g.fillStyle = '#1B6D8A'; g.fillRect(0, 0, W, H); g.setTransform(1, 0, 0, 1, -L, -T);
    const on = (x: number, y: number, m = 40) => x > L - m && x < R + m && y > T - m && y < B + m + 60, n = N / CHUNK;
    for (let d = 0; d < n * 2; d++) for (let cx = 0; cx < n; cx++) { const cy = d - cx; if (cy < 0 || cy >= n) continue; const [x, y] = pieceAt(cx, cy); if (x > R || y > B || x + PIECE_W < L || y + PIECE_H < T) continue; const p = this.pieces.get(`${cx},${cy}`); if (p) g.drawImage(p, x, y); }
    // ---- What lies on the ground: glints on the water, plots that wait, whatever the map is asked to show
    const mx = Math.round(cam.x), my = Math.round(cam.y), span = Math.ceil(Math.max(cam.w / Z / 32 + cam.h / Z / 16, 4)) + 4, beat = o.still ? 0 : Math.floor(now / 420), deep = shore(c), night = nightOf(c);
    const tile = (x: number, y: number, col: string, a: number, line = false) => { g.globalAlpha = a; g.drawImage(diamond(col, line), x - 17, y - 9); g.globalAlpha = 1; }, each = (f: (i: number, x: number, y: number) => void) => { for (let y = Math.max(0, my - span); y <= Math.min(N - 1, my + span); y++) for (let x = Math.max(0, mx - span); x <= Math.min(N - 1, mx + span); x++) { const i = at(x, y), p = project(x, y, c.elev[i]); if (on(p[0], p[1], 20)) f(i, p[0], p[1]); } };
    const spot = (i: number, col: string, a: number, line = false) => { const p = project(X(i), Y(i), c.elev[i]); if (on(p[0], p[1], 20)) tile(p[0], p[1], col, a, line); };
    if (Z > 0.7) each((i, x, y) => { if (c.ground[i] === SEA && c.road[i] !== 4) { const h = hash(X(i), Y(i), 21), f = (beat + Math.floor(h * 13)) % 13; if (f > 5) return; const m = [4, 8, 11, 11, 8, 4][f], px = Math.round(x - 8 + h * 10), py = Math.round(y - 4 + ((h * 37) % 7)); g.fillStyle = deep[i] < 3 ? '#A5E6DF' : '#58B6C4'; g.fillRect(px, py, m, 1); g.fillRect(px - 2, py + 1, 2, 1); } });
    if (!o.layer) each((i, x, y) => { if (c.zone[i] && !c.road[i] && (o.zones || !q.occ[i])) tile(x, y, ZONE[ZONES[c.zone[i] - 1]].color, o.zones ? 0.5 : 0.3); });
    const lift = o.layer ? 0.2 : 1; if (o.layer) each((i, x, y) => { const v = this.layer(c, o.layer, i); if (v !== null) tile(x, y, o.layer === 'fac' ? FAC[Math.round(v * 4) as Fac].color : ramp(v), 0.72); });
    if (o.draft) { for (const [i] of o.draft.zone) spot(i, o.zone, 0.62); for (const [i] of o.draft.road) spot(i, '#F7ECD3', 0.85); for (const i of o.draft.wipe) spot(i, '#E8442A', 0.55); }
    if (o.ghost) { const s = SERVICE[o.ghost.id]; for (const i of o.ghost.road) spot(i, '#F7ECD3', 0.85); for (const i of tiles({ x: o.ghost.x, y: o.ghost.y, w: s.w, h: s.h })) if (i >= 0 && i < N * N) spot(i, o.ghost.ok ? '#8FCF55' : '#E8442A', 0.7); if (s.reach) for (const l of c.lots) if (l.kind === 'home' && Math.hypot(l.x - o.ghost.x, l.y - o.ghost.y) < s.reach * 1.1) for (const i of tiles(l)) spot(i, '#FFC526', 0.6); }
    const pick = o.pick ? get(c, o.pick) : undefined; if (pick) { for (const i of tiles(pick)) spot(i, '#FFFFFF', 0.55); if (pick.kind === 'home') for (const p of living(c, pick)) { const l = p.work ? get(c, p.work) : undefined; if (l && l.kind !== 'hall') for (const i of tiles(l)) spot(i, '#FFC526', 0.6); } }
    // ---- Night falls on the ground first, and the street lamps are lit
    const live = c.light.home; if (night > 0) { g.globalCompositeOperation = 'multiply'; g.fillStyle = NIGHT; g.globalAlpha = night; g.fillRect(L, T, W, H); g.globalAlpha = 1; g.globalCompositeOperation = 'source-over'; if (night > 0.3 && live > 0.4) each((i, x, y) => { if (c.road[i] && (X(i) * 3 + Y(i) * 5) % 7 === 0) { tile(x, y, '#FFD98A', 0.17 * night); g.fillStyle = '#FFE9B8'; g.fillRect(x - 1, y - 9, 2, 2); } }); }
    // ---- Everything that stands, from the back to the front, each with its own night
    this.shown = []; this.folk = []; const ink = (img: HTMLCanvasElement, x: number, y: number, a = 1, lit: HTMLCanvasElement | null = null) => { if (night < 1) { g.globalAlpha = a; g.drawImage(img, x, y); } if (night > 0) { g.globalAlpha = a * night; g.drawImage(dark(img, lit), x, y); } g.globalAlpha = 1; };
    const on1 = (p: Person) => { if (!p.path.length) return [p.x, p.y]; const t = Math.min(p.path.length - 1.001, p.k + pace(c, p) * k), a = p.path[Math.floor(t)], b = p.path[Math.floor(t) + 1]; return [X(a) + (X(b) - X(a)) * (t % 1), Y(a) + (Y(b) - Y(a)) * (t % 1)]; };
    const people = c.folk.filter((p) => !p.inn).map((f) => { const [a, b] = on1(f), e = f.path.length ? 0.1 : 0.32, x = a + (((f.id * 7) % 5) - 2) * e * 0.5, y = b + (((f.id * 3) % 5) - 2) * e * 0.5; return { f: f as Person | null, x, y, r: (x + y) * 2 + 1 }; }); people.push({ f: null, x: me.x, y: me.y, r: (me.x + me.y) * 2 + 1 }); people.sort((a, b) => a.r - b.r); let m = 0; const car = c.van;
    for (let r = 0; r < this.rows.length; r++) {
      const top = (r / 2) * 8 - 6 * LIFT; if (top - 140 > B + 60) break;
      if (top + 160 > T) for (const i of this.rows[r]) if (i < 0) this.lot(c, g, -i, on, ink, lift, live, now, o); else {
        const x = X(i), y = Y(i), p = project(x - 0.5, y - 0.5, c.elev[i]); if (!on(p[0], p[1])) continue; const v = c.tree[i] - 1, n2 = c.ground[i] === ROCK ? 7 + (i % 3) : v, dry = n2 < 7 && c.life[i] < 2, s = sprite(`tree${n2}${dry ? 'x' : this.season}`, 1, 1, 60, (P) => (n2 > 6 ? rock(P, n2) : dry ? snag(P, n2) : tree(P, n2, this.season))); ink(s.img, p[0] - s.ox + (n2 % 3) * 2 - 2, p[1] - s.oy + (n2 % 2), lift < 1 ? 0.4 : 1);
      }
      while (m < people.length && people[m].r <= r) this.person(c, g, people[m++], me, on, ink, now, o); if (car && Math.floor((car.x + car.y) * 2 + 1) === r) this.car(c, g, car, on, ink);
    }
    const wet = c.sky === 'rain' || c.sky === 'storm'; if (wet) { g.globalCompositeOperation = 'multiply'; g.fillStyle = c.sky === 'rain' ? '#C9D3DC' : '#97A5B8'; g.fillRect(L, T, W, H); g.globalCompositeOperation = 'source-over'; if (!o.still && this.season !== 3) { g.fillStyle = '#DCEBF2'; g.globalAlpha = 0.5; for (let i = 0; i < W * H / (c.sky === 'rain' ? 900 : 420); i++) g.fillRect(Math.round(L + ((hash(i, 1, 9) * W + now / 14) % W)), Math.round(T + ((hash(i, 2, 9) * H + now / 3.5) % H)), 1, 4); g.globalAlpha = 1; } }
    if (this.season === 3 && wet && !o.still) { g.fillStyle = '#FFFFFF'; g.globalAlpha = 0.75; for (let i = 0; i < 160; i++) g.fillRect(Math.round(L + ((hash(i, 1, 5) * W + Math.sin(now / 900 + i) * 6 + W) % W)), Math.round(T + ((hash(i, 2, 5) * H + now / 70) % H)), 1, 1); g.globalAlpha = 1; }
    // ---- What is wrong, over each roof
    if (!o.layer && Z > 0.6) for (const e of this.shown) { const l = e.l, bad = l.door < 0 && l.kind !== 'hall' ? 'road' : !l.lv ? '' : l.kind === 'home' ? (c.water.home < 0.6 && l.id % 3 === beat % 3 ? 'drop' : c.light.home < 0.6 && l.id % 3 === beat % 3 ? 'bolt' : '') : ''; if (bad) this.mark(g, bad, e.x + (e.s.img.width >> 1), e.y - 6 - (o.still ? 0 : Math.round(Math.sin(now / 300 + l.id)))); }
    if (!o.layer && Z > 1) for (const q of this.folk) { const f = q.f, s = c.tick < f.till ? f.sign : f.act === 'strike' && !f.path.length ? 'fist' : f.act === 'sleep' && !f.path.length && f.id % 2 ? 'sleep' : ''; if (s) this.sign(g, s, q.x, q.y - 20 - (o.still ? 0 : Math.round(Math.sin(now / 260 + f.id)))); }
    const at0 = pick && this.shown.find((e) => e.l === pick); if (at0) { const x = Math.round(at0.x + at0.s.img.width / 2), y = Math.round(at0.y - 7 + (o.still ? 0 : Math.sin(now / 220) * 2)); for (const [k, col] of [[7, '#2A2523'], [5, '#FFC526']] as [number, string][]) { g.fillStyle = col; for (let i = 0; i < k; i++) g.fillRect(x - k + i, y - k + i + (7 - k) / 2, (k - i) * 2, 1); } }
    const u = this.out; u.setTransform(1, 0, 0, 1, 0, 0); u.globalAlpha = 1; u.globalCompositeOperation = 'source-over'; u.imageSmoothingEnabled = Z < 2 && Z % 1 > 0; u.drawImage(this.world, 0, 0, W, H, (L - cam.left) * Z, (T - cam.top) * Z, W * Z, H * Z); this.ms = performance.now() - t0;
  }
  private lot(c: City, g: CanvasRenderingContext2D, id: number, on: (x: number, y: number, m?: number) => boolean, ink: Ink, lift: number, live: number, now: number, o: View) {
    const l = get(c, id); if (!l) return; const p = project(l.x - 0.5, l.y - 0.5, c.elev[at(l.x, l.y)]); if (!on(p[0], p[1], 130)) return; const folk = l.kind === 'home' ? living(c, l) : []; this.lived = l.kind !== 'home' || folk.length > 0; const s = this.look(c, l), h = hourOf(c), awake = l.kind === 'home' ? h > 5 && h < 22.5 && folk.some((q) => q.inn === l.id) : l.kind === 'hall' || (h > 5 && h < 21.5), on2 = !!l.lv && awake && (live > 0.97 || hash(l.id, Math.floor(now / 900), 3) < live); ink(s.img, p[0] - s.ox, p[1] - s.oy, lift, on2 ? s.lit : null); this.shown.push({ l, s, x: p[0] - s.ox, y: p[1] - s.oy }); if (o.layer) return;
    const t = o.still ? 0 : now / 1000, u = (q: number[]) => [p[0] + q[0] - q[1], p[1] + (q[0] + q[1]) / 2 - q[2]];
    if (l.kind === 'turbine' && l.lv) { const [cx, cy] = u([8, 9, 40]), a0 = t * (c.sky === 'storm' ? 9 : c.sky === 'heat' ? 1 : 3.2) + l.id; for (const [col, f] of [['#3A3B3E', 1], ['#F6F3EA', 0]] as [string, number][]) { g.fillStyle = col; for (let i = 0; i < 3; i++) for (let r = 1; r < 14; r++) { const a = a0 + (i * Math.PI * 2) / 3; g.fillRect(Math.round(cx + Math.cos(a) * r * 0.8) - f, Math.round(cy + Math.sin(a) * r) - f, 2 + f * 2, 2 + f * 2); } } }
    const from = PUFF[`${l.kind}${l.lv > 0 ? (isZone(l.kind) ? l.lv : 1) : ''}${l.w}`]; if (from?.length && l.lv && (l.kind === 'work' ? staff(c, l).some((q) => q.inn === l.id) : (hourOf(c) > 11 && hourOf(c) < 14) || hourOf(c) > 18)) { const [cx, cy] = u(from); for (let i = 0; i < 4; i++) { const a = (t * 0.3 + i / 4 + (l.id % 7) / 7) % 1, r = 2 + Math.round(a * 4); g.globalAlpha = 0.55 * (1 - a); g.fillStyle = l.lv === 1 ? '#5A5550' : '#CFC8BC'; g.fillRect(Math.round(cx + Math.sin(a * 5 + l.id) * 3 + a * 7), Math.round(cy - a * 22), r, r); } g.globalAlpha = 1; }
  }
  private person(c: City, g: CanvasRenderingContext2D, q: { f: Person | null; x: number; y: number }, m: Mayor, on: (x: number, y: number, m?: number) => boolean, ink: Ink, now: number, o: View) {
    const p = project(q.x, q.y, this.z(c, q.x, q.y)), x = Math.round(p[0]), y = Math.round(p[1]), f = q.f; if (!f) this.me = { x, y }; if (!on(x, y, 20) || o.layer) return; if (f) this.folk.push({ f, x, y }); const go = f ? f.path.length > 0 : m.path.length > 0, face = f ? f.face : m.face, step = Math.floor(now / 130 + (f?.id ?? 0)) % 4;
    if (!f || f.id === o.who) { g.fillStyle = f ? '#FFFFFF' : '#FFC526'; g.globalAlpha = 0.9; g.fillRect(x - 7, y - 1, 15, 1); g.fillRect(x - 5, y + 1, 11, 1); g.fillRect(x - 8, y, 2, 1); g.fillRect(x + 7, y, 2, 1); g.globalAlpha = 1; }
    const load = f?.load && f.n > 0 ? GOOD[f.load].color : null, toil = f && !go && (f.act === 'build' || f.act === 'land' || f.act === 'gather' || f.act === 'plant' || (f.act === 'work' && !f.inn)), rest = f && !go && (f.act === 'sleep' || (f.act !== 'work' && f.id % 3 === 0)), pose: Pose = toil ? (Math.floor(now / 420 + f.id) % 2 ? 'work1' : 'work2') : rest ? 'sit' : go && !(f?.ride === 'bike') ? (['a', 'c', 'b', 'c'] as Pose[])[step] : 'c';
    if (f?.ride && go) { const back = f.ride === 'bike' ? -4 : 0; if (f.ride === 'bike') ink(figure(`f${f.fac}`, 'c', face, null, false), x - FIG.ox + (face > 0 ? back : -back), y - FIG.oy - 3); else ink(figure(`f${f.fac}`, pose, face, null, false), x - FIG.ox - face * 5, y - FIG.oy); ink(ride(f.ride, face, load, step % 2 === 0), x - RIDE.ox + (face > 0 ? -5 : 9) - (f.ride === 'bike' ? 0 : face * 2), y - RIDE.oy); return; }
    ink(figure(f ? `f${f.fac}` : 'mayor', pose, face, load, !!f?.sick, !!f && f.age < 14), x - FIG.ox, y - FIG.oy);
    if (!f) { g.fillStyle = '#2A2523'; g.fillRect(x - 1, y - 27, 1, 11); g.fillStyle = '#FFC526'; g.fillRect(x, y - 27, 7, 4); g.fillRect(x, y - 23, 4, 1); } else if (c.lead[f.fac] === f.id) { g.fillStyle = '#2A2523'; g.fillRect(x - 4, y - 20, 9, 5); g.fillStyle = '#FFD23C'; g.fillRect(x - 3, y - 17, 7, 1); for (const u of [-3, 0, 3]) g.fillRect(x + u, y - 19, 1, 2); }
  }
  private car(c: City, g: CanvasRenderingContext2D, v: NonNullable<City['van']>, on: (x: number, y: number, m?: number) => boolean, ink: Ink) { const p = project(v.x, v.y, this.z(c, v.x, v.y)), x = Math.round(p[0]), y = Math.round(p[1]); if (!on(x, y, 40)) return; const s = sprite(`van${v.load}`, 2, 1, 34, (P) => van(P, v.load ? rgb(GOOD[v.load].color) : null)), a = v.path[Math.min(v.path.length - 1, Math.floor(v.k) + 1)] - v.path[Math.floor(Math.min(v.k, v.path.length - 1))], flip = Math.abs(a) > 1; g.save(); g.translate(x, y); if (flip) g.scale(-1, 1); ink(s.img, -s.ox - 9, -s.oy - 10); g.restore(); }
  private sign(g: CanvasRenderingContext2D, k: string, x: number, y: number) { x = Math.round(x) - 4; y = Math.round(y) - 7; MARK[k].forEach((r, j) => [...r].forEach((q, i) => { if (q !== '.') { g.fillStyle = '#2A2523'; g.fillRect(x + i - 1, y + j - 1, 3, 3); } })); MARK[k].forEach((r, j) => [...r].forEach((q, i) => { if (TINT[q]) { g.fillStyle = q === 'k' ? '#FFFFFF' : TINT[q]; g.fillRect(x + i, y + j, 1, 1); } })); }
  private mark(g: CanvasRenderingContext2D, k: string, x: number, y: number) { x = Math.round(x) - 6; y = Math.round(y) - 6; g.fillStyle = '#2A2523'; g.fillRect(x - 1, y - 2, 13, 12); g.fillRect(x + 4, y + 10, 3, 2); g.fillStyle = '#F7ECD3'; g.fillRect(x, y - 1, 11, 10); MARK[k].forEach((r, j) => [...r].forEach((q, i) => { if (TINT[q]) { g.fillStyle = TINT[q]; g.fillRect(x + 2 + i, y + 1 + j, 1, 1); } })); }
  /** From 0, bad, to 1, good; or nothing to show. */
  layer(c: City, k: Layer, i: number): number | null {
    const q = net(c); if (c.ground[i] === SEA && !c.road[i]) return null; if (k === 'life') return c.life[i] / 4; if (k === 'rich') return c.ground[i] === ROCK ? null : c.rich[i] / 90; if (k === 'smoke') return c.smoke[i] < 0.1 ? null : 1 - Math.min(1, c.smoke[i] / 4);
    const l = q.occ[i] ? get(c, q.occ[i]) : undefined; if (!l || !l.lv) return null; if (!k) return null; if (k === 'level') return isZone(l.kind) ? [0, 0.25, 0.6, 0.95][l.lv] : null; if (l.kind !== 'home') return k !== 'mood' && k !== 'fac' && !isZone(l.kind) && SERVICE[l.kind].care === k ? 1 : null; const f = living(c, l); return !f.length ? null : k === 'mood' ? f.reduce((n, p) => n + p.mood, 0) / f.length / 100 : k === 'fac' ? f[0].fac / 4 : care(c, l, k);
  }
  /** Who or what is under a finger: people first, then the front building. */
  hit(sx: number, sy: number): { f?: Person; l?: Lot; me?: true } | null {
    const x = sx / this.cam.zoom + this.cam.left, y = sy / this.cam.zoom + this.cam.top; let best: Person | null = null, far = 13; if (Math.hypot(this.me.x - x, this.me.y - 12 - y) < 9) return { me: true }; for (const q of this.folk) { const d = Math.hypot(q.x - x, q.y - 7 - y); if (d < far) { far = d; best = q.f; } } if (best) return { f: best };
    for (let i = this.shown.length - 1; i >= 0; i--) { const e = this.shown[i], u = Math.floor(x - e.x), v = Math.floor(y - e.y); if (u >= 0 && v >= 0 && u < e.s.img.width && v < e.s.img.height && e.s.mask[v * e.s.img.width + u]) return { l: e.l }; } return null;
  }
  where(f: Person): [number, number] | null { const q = this.folk.find((e) => e.f === f); return q ? [(q.x - this.cam.left) * this.cam.zoom, (q.y - 20 - this.cam.top) * this.cam.zoom] : null; }
}
