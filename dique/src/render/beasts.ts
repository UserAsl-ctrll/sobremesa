/** The five that come from outside, drawn by hand and small, with four steps each. To add one: a function here and its name in LOOK. */
import type { Trick } from '../sim/cunning.ts';
import type { View } from './camera.ts';
import { rgb, shade, type RGB } from './paint.ts';
import { Pix, keep } from './sprites.ts';
import { N } from '../sim/data.ts';
import { route } from '../sim/path.ts';
import { hash } from '../sim/rng.ts';
import { at, isWater, type Foe, type State } from '../sim/state.ts';
import { threat } from '../sim/threat.ts';
import { GLOOM, LEAD, coming, siphons, type Coming } from '../sim/wild.ts';

const mix = (a: RGB, b: RGB, k: number): RGB => [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k] as RGB;
/** A rounded lump lit from the upper left, in three tones. */
function lump(p: Pix, cx: number, cy: number, rx: number, ry: number, c: RGB, flat = 99) {
  for (let y = Math.floor(cy - ry); y <= cy + ry; y++) for (let x = Math.floor(cx - rx); x <= cx + rx; x++) {
    const u = (x - cx) / rx, v = (y - cy) / ry; if (u * u + v * v > 1.02 || y > flat) continue;
    const l = -u * 0.55 - v * 0.8; p.set(x, y, l > 0.42 ? shade(c, 1.28) : l > -0.25 ? c : shade(c, 0.68));
  }
}
const line = (p: Pix, x0: number, y0: number, x1: number, y1: number, c: RGB) => { const m = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0), 1); for (let i = 0; i <= m; i++) p.set(Math.round(x0 + ((x1 - x0) * i) / m), Math.round(y0 + ((y1 - y0) * i) / m), c); };
const ash = rgb('#7D736A'), rust = rgb('#D0703A'), tin = rgb('#C3CACD'), slab = rgb('#8C8880'), ember = rgb('#FF9A3C'), bone = rgb('#E9DDC2'), moss = rgb('#7FA84A'), spore = rgb('#D8F27A'), hull = rgb('#E8E6F2'), volt = rgb('#C3A8FF'), teal = rgb('#3E93A8'), foam = rgb('#CDEFF2'), gold = rgb('#FFD95A'), dark = rgb('#33302E');

type Draw = (p: Pix, t: number, top: boolean) => void;
const LOOK: Record<string, Draw> = {
  // Thin, low and quick, with somebody's roof on its back.
  scav(p, t, top) {
    if (top) { lump(p, 0, 0, 7, 3, ash); p.rect(-4, -2, 4, 4, rust); p.rect(1, -2, 3, 4, tin); lump(p, 7, 0, 2, 2, ash); p.set(8, -1, ember); p.set(8, 1, ember); return; }
    const a = [0, 1, 0, -1][t], b = -a; for (const [x, k] of [[-6, a], [-3, b], [3, b], [6, a]] as const) line(p, x, -4, x + k, 0, dark);
    lump(p, -1, -6, 7, 2.6, ash); line(p, -8, -7, -11, -9 + (t & 1), ash);
    p.rect(-6, -10, 5, 3, rust); p.rect(-6, -10, 5, 1, shade(rust, 1.35)); p.rect(0, -10, 4, 3, tin); p.rect(0, -10, 4, 1, shade(tin, 1.3)); p.set(-4, -8, dark); p.set(2, -8, dark);
    lump(p, 8, -8, 3, 2.4, ash); p.rect(10, -7, 3, 2, shade(ash, 0.75)); p.set(8, -9, ember); p.set(9, -9, ember); p.set(7, -11, ash); p.set(11, -5, bone); p.set(12, -5, bone);
  },
  // A quarry that walks: melted concrete over something hot.
  ram(p, t, top) {
    if (top) { lump(p, 0, 0, 13, 8, slab); for (const [x, y] of [[-7, -2], [-2, 2], [4, -3], [6, 3]]) p.rect(x, y, 4, 2, shade(slab, 0.7)); line(p, -8, 1, -1, -1, ember); line(p, 1, 3, 7, 0, ember); p.rect(11, -4, 4, 8, shade(slab, 1.2)); return; }
    const a = [0, 1, 0, -1][t]; for (const [x, k] of [[-9, a], [-3, -a], [4, a], [9, -a]] as const) { p.rect(x - 1 + k, -5, 4, 5, shade(slab, 0.5)); p.rect(x - 1 + k, -1, 4, 1, dark); }
    lump(p, 0, -11 + (t & 1), 13, 9, slab, -4); const y = t & 1;
    // Plates of old wall, rods sticking out and what glows under them.
    for (const [u, v, w, h] of [[-8, -15, 6, 4], [-1, -19, 7, 4], [5, -13, 5, 4], [-11, -9, 5, 3]]) { p.rect(u, v + y, w, h, shade(slab, 1.12)); p.rect(u, v + y, w, 1, shade(slab, 1.4)); p.rect(u, v + h - 1 + y, w, 1, shade(slab, 0.6)); }
    line(p, -6, -10 + y, -1, -12 + y, ember); line(p, -1, -12 + y, 2, -8 + y, ember); line(p, 6, -8 + y, 9, -9 + y, ember); p.set(0, -14 + y, ember); p.set(-3, -7 + y, shade(ember, 1.2));
    line(p, -4, -19 + y, -6, -23 + y, rust); line(p, 3, -20 + y, 4, -24 + y, rust);
    p.rect(12, -13 + y, 4, 10, shade(slab, 1.05)); p.rect(12, -13 + y, 4, 1, shade(slab, 1.4)); p.rect(15, -12 + y, 1, 9, shade(slab, 0.6)); p.rect(10, -8 + y, 2, 2, gold);
  },
  // A cap on many threads; it leans as it climbs.
  weaver(p, t, top) {
    const s = [0, 1, 0, -1][t]; if (top) { for (let k = 0; k < 6; k++) { const a = (k / 6) * 6.28 + t * 0.12; line(p, 0, 0, Math.cos(a) * 9, Math.sin(a) * 6, shade(moss, 0.7)); } lump(p, 0, 0, 6, 5, moss); for (const [x, y] of [[-3, -1], [1, -2], [2, 2], [-1, 2]]) p.set(x, y, spore); return; }
    for (const [x, k] of [[-7, s], [-4, -s], [0, s], [4, -s], [7, s]] as const) { line(p, x * 0.4, -7, x + k, -2, shade(moss, 0.62)); p.set(x + k, -1, shade(moss, 0.85)); }
    p.rect(-2, -9, 5, 4, bone); p.rect(1, -9, 2, 4, shade(bone, 0.75)); p.set(-1, -7, dark); p.set(1, -7, dark);
    lump(p, 0 + s * 0.4, -11, 8, 5, moss, -9); p.rect(-7, -9, 15, 1, shade(moss, 0.55));
    for (const [x, y] of [[-4, -12], [0, -14], [3, -11], [5, -12], [-1, -11]]) { p.set(x, y, spore); p.set(x + 1, y, spore); }
    for (const [x, y] of [[-9, -14 - t], [8, -17 + t], [2, -20 + ((t * 2) % 4)]]) p.set(x, y, spore);
  },
  // White plating of the company over something alive that hangs from it.
  siphon(p, t, top) {
    const s = [0, 1, 0, -1][t]; if (top) { for (let k = 0; k < 5; k++) { const a = (k / 5) * 6.28 + t * 0.2; line(p, 0, 0, Math.cos(a) * 8, Math.sin(a) * 6, shade(volt, 0.7)); } lump(p, 0, 0, 5, 4, hull); p.rect(-1, -1, 3, 3, volt); return; }
    for (const [x, k] of [[-4, s], [-1, -s], [2, s], [5, -s]] as const) { line(p, x * 0.7, -9, x + k, -4, shade(volt, 0.75)); line(p, x + k, -4, x - k, 0, shade(volt, 0.55)); }
    lump(p, 0, -12, 5, 4.6, mix(volt, dark, 0.15)); p.rect(-1, -13, 3, 3, t & 1 ? gold : hull);
    lump(p, 0, -17, 6, 4, hull, -15); p.rect(-6, -15, 13, 1, shade(hull, 0.6)); p.rect(-3, -19, 2, 1, volt); p.rect(2, -18, 2, 1, volt);
    line(p, 0, -21, 0, -26, shade(hull, 0.75)); line(p, -2, -24, 2, -24, shade(hull, 0.9)); p.rect(-1, -27, 2, 2, t & 1 ? gold : volt);
    if (t & 1) { line(p, 6, -12, 9, -14, gold); line(p, 9, -14, 8, -10, gold); } else { line(p, -6, -13, -9, -11, gold); line(p, -9, -11, -8, -16, gold); }
  },
  // Long and wet, at home on both sides of the shore.
  tide(p, t, top) {
    const s = [0, 1, 0, -1][t]; if (top) { lump(p, 0, 0, 8, 3, teal); line(p, -8, 0, -12, s * 2, shade(teal, 0.8)); p.rect(-4, 0, 9, 1, foam); lump(p, 7, 0, 3, 3, teal); p.set(8, -2, gold); p.set(8, 2, gold); return; }
    line(p, -8, -4, -11, -5 - s, teal); line(p, -11, -5 - s, -14, -8 + s, shade(teal, 1.2)); line(p, -11, -4 - s, -14, -6 + s, teal);
    for (const [x, k] of [[-5, s], [5, -s]] as const) { line(p, x, -3, x + k, 0, shade(teal, 0.6)); p.rect(x - 1 + k, 0, 4, 1, shade(teal, 0.8)); }
    lump(p, -1, -5, 8, 3.4, teal); p.rect(-6, -3, 11, 1, foam); for (let k = 0; k < 5; k++) line(p, -5 + k * 2, -8, -6 + k * 2, -11 + Math.abs(k - 2), shade(teal, 1.35));
    lump(p, 7, -8, 4, 3.4, teal); p.rect(7, -6, 5, 1, foam); p.rect(8, -10, 2, 2, gold); p.set(9, -9, dark); p.set(-3, -6, bone); p.set(1, -5, bone); p.set(-1, -7, bone); p.set(12, -7, dark);
  },
};
export const BEAST = { w: 40, h: 34, ox: 20, oy: 29 };
export const sprite = (kind: string, t: number, face: 1 | -1, view: View) => keep(`b|${kind}|${t}|${face}|${view}`, () => {
  const p = new Pix(BEAST.w, BEAST.h, BEAST.ox, view === 'iso' ? BEAST.oy : 17); (LOOK[kind] ?? LOOK.scav)(p, t, view !== 'iso'); if (face < 0) p.flip(); p.outline(); return p.done();
});
/** How high it stands, for whatever goes over its head. */
export const TALL: Record<string, number> = { scav: 14, ram: 25, weaver: 21, siphon: 29, tide: 14 };

/** What is seen of them before they are: prints that come closer as the time runs out, and whatever each kind stirs up. */
const paths = new WeakMap<Coming, number[]>();
export function trailOf(s: State, c: Coming): number[] {
  if (c.way) return c.way.path; let l = paths.get(c); if (l) return l;
  const o = c.side < 3 ? threat().spawnVectors(s, 'scav')[c.side] : null, w = o ? route(s, o.x, o.y, 60, 56, 5, 5, 'foe') ?? [] : [], stop = w.findIndex((i) => s.wall[i] > 0);
  l = stop > 0 ? w.slice(0, stop) : w.slice(0, 22); paths.set(c, l); return l;
}
/** Where the last print is. */
export function front(s: State, c: Coming): number { const l = trailOf(s, c), k = 1 - Math.max(0, Math.min(1, (c.at - s.tick) / LEAD)); return l.length ? l[Math.min(l.length - 1, Math.floor(2 + k * (l.length - 3) * 0.8))] : -1; }
type Put = (i: number) => [number, number];
export function marks(g: CanvasRenderingContext2D, s: State, put: Put, tile: (x: number, y: number, c: string, a: number, line?: boolean) => void, now: number, still: boolean) {
  const t = still ? 0 : now / 1000;
  for (const q of s.wild.slag) for (let v = -1; v <= 1; v++) for (let u = -1; u <= 1; u++) { const i = q.i + v * N + u; if (isWater(s, i) || Math.abs(u) + Math.abs(v) > 1) continue; const [x, y] = put(i); tile(x, y, '#3A2A18', 0.75); tile(x, y, '#FF8A2A', 0.14 + 0.1 * Math.sin(t * 2 + i)); g.fillStyle = '#FFB45A'; const b = (t * 0.8 + hash(i, 1, 9)) % 1; if (b < 0.5) g.fillRect(Math.round(x + hash(i, 2, 9) * 12 - 6), Math.round(y - b * 6), 2, 2); }
  for (const f of siphons(s)) { const [x, y] = put(at(Math.round(f.x), Math.round(f.y))), a = GLOOM * 23, q = g.createRadialGradient(0, 0, a * 0.35, 0, 0, a); q.addColorStop(0, '#120A2CB8'); q.addColorStop(1, '#120A2C00'); g.save(); g.translate(x, y); g.scale(1, 0.55); g.fillStyle = q; g.fillRect(-a, -a, a * 2, a * 2); g.restore(); }
  for (const c of coming(s)) {
    if (c.side === 3) { for (let k = 0; k < 26; k++) { const b = (t * 0.5 + hash(k, 5, 9)) % 1, [x, y] = put(at(91 + Math.floor(hash(k, 3, 9) * 8), 52 + Math.floor(hash(k, 4, 9) * 24))); g.globalAlpha = 1 - b; g.fillStyle = '#D5F6F4'; const w = 2 + Math.round(b * 7); g.fillRect(Math.round(x - w / 2), Math.round(y), w, 1); g.globalAlpha = 1; } continue; }
    const l = trailOf(s, c), end = l.indexOf(front(s, c)); if (end < 0) continue;
    for (let k = 0; k <= end; k++) { const [x, y] = put(l[k]), side = k & 1 ? 3 : -4; tile(x, y, '#E8442A', 0.1 + 0.16 * (k / (end + 1))); g.globalAlpha = 0.45 + 0.45 * (k / (end + 1)); g.fillStyle = '#1B1210'; g.fillRect(Math.round(x + side), Math.round(y - 1 + (k & 1)), 4, 3); g.fillRect(Math.round(x + side + 5), Math.round(y - 3), 2, 2); g.fillRect(Math.round(x + side + 5), Math.round(y + 2), 2, 1); }
    if (c.list.includes('ram')) { const [x, y] = put(l[end]); for (let k = 0; k < 3; k++) { const r = (t * 0.6 + k / 3) % 1; g.globalAlpha = 1 - r; g.strokeStyle = '#FFB27A'; g.lineWidth = 2; g.beginPath(); g.ellipse(x, y, 8 + r * 40, 4 + r * 20, 0, 0, 7); g.stroke(); } }
    g.globalAlpha = 1;
  }
}
/** What hangs in the air over them: ash, spores or sparks. It goes over the trees. */
export function haze(g: CanvasRenderingContext2D, c: Coming, x: number, y: number, now: number, still: boolean) {
  const t = still ? 0 : now / 1000, has = (id: string) => c.list.includes(id);
  for (let k = 0; k < 34; k++) { const b = (t * 0.16 + hash(k, 7, 9)) % 1, d = hash(k, 8, 9) * 26 - 13, w = 4 + Math.round(b * 11); g.globalAlpha = (1 - b) * 0.8; g.fillStyle = k % 3 ? '#2B2623' : '#B0A69C'; g.fillRect(Math.round(x + d * (1 - b * 0.4) + b * b * 34), Math.round(y - 3 - b * 84), w, w - 2); }
  if (has('weaver')) for (let k = 0; k < 26; k++) { const b = (t * 0.22 + hash(k, 9, 9)) % 1; g.globalAlpha = Math.min(1, (1 - b) * 1.6); g.fillStyle = k % 2 ? '#D8F27A' : '#A9CF56'; g.fillRect(Math.round(x + hash(k, 10, 9) * 74 - 37 + Math.sin(t + k) * 5 + b * 30), Math.round(y - b * 74), 2, 2); }
  if (has('siphon') && Math.floor(t * 5) % 6 < 2) { g.globalAlpha = 1; g.fillStyle = '#D8C6FF'; let a = x - 14, h = y - 58; for (let k = 0; k < 13; k++) { g.fillRect(Math.round(a), Math.round(h), 2, 5); a += hash(k, Math.floor(t * 5), 9) * 8 - 2; h += 4.2; } }
  g.globalAlpha = 1;
}
/** The one who watches from outside: crouched, with a glass that catches the light now and then. */
export function watcher(g: CanvasRenderingContext2D, x: number, y: number, view: View, now: number, still: boolean) {
  const t = still ? 0 : now / 1000, iso = view === 'iso', s = sprite('scav', 0, 1, view); if (iso) { g.globalAlpha = 0.28; g.fillStyle = '#1C1F24'; g.beginPath(); g.ellipse(x, y, 8, 3.4, 0, 0, 7); g.fill(); g.globalAlpha = 1; }
  g.drawImage(s, x - BEAST.ox, y - (iso ? BEAST.oy : 17)); const e = y - (iso ? 12 : 4); g.fillStyle = '#1C1F24'; g.fillRect(x + 6, e - 2, 11, 5); g.fillStyle = '#B98A3C'; g.fillRect(x + 7, e - 1, 7, 3); g.fillStyle = '#BFF3FF'; g.fillRect(x + 14, e - 1, 2, 3);
  if (t % 2.4 < 0.5) { g.fillStyle = '#FFFFFF'; g.fillRect(x + 16, e - 6, 1, 11); g.fillRect(x + 11, e, 11, 1); }
}
/** Where the ones who keep the camp hang about, and each of them, looking one way and then the other. */
export const GUARDS: [number, number][] = [[1.5, 0.4], [-1.6, 0.6], [0.4, 1.4], [1.9, -1], [-1.8, -1], [0, -2], [1.4, 1.6], [-1.2, 1.6], [2.2, 0.8]];
export function keeper(g: CanvasRenderingContext2D, k: number, x: number, y: number, view: View, now: number, still: boolean) {
  const t = still ? 0 : now / 1000; if (view === 'iso') { g.globalAlpha = 0.28; g.fillStyle = '#1C1F24'; g.beginPath(); g.ellipse(x, y, 7, 3, 0, 0, 7); g.fill(); g.globalAlpha = 1; }
  g.drawImage(sprite('scav', 0, Math.floor(t / 2.7 + k * 0.6) % 2 ? 1 : -1, view), x - BEAST.ox, y - (view === 'iso' ? BEAST.oy : 17));
}
/** What they bring against whoever is on the wall, low and thick at the foot of it. */
export function smoke(g: CanvasRenderingContext2D, x: number, y: number, now: number, still: boolean) {
  const t = still ? 0 : now / 1000; for (let k = 0; k < 46; k++) { const b = (t * 0.22 + hash(k, 13, 9)) % 1, w = 9 + Math.round(b * 20); g.globalAlpha = Math.min(1, (1 - b) * 1.5) * 0.7; g.fillStyle = k % 3 ? '#D8D3C8' : '#A79F94'; g.fillRect(Math.round(x + hash(k, 14, 9) * 130 - 65 + b * 12 - w / 2), Math.round(y + hash(k, 15, 9) * 44 - 22 - b * 30), w, Math.round(w * 0.6)); } g.globalAlpha = 1;
}
/** Green tufts and dust over whatever has been taken. */
export function mould(g: CanvasRenderingContext2D, x: number, y: number, w: number, id: number, t: number) {
  for (let k = 0; k < 14 + w * 6; k++) { const a = hash(id, k, 11) * 2 - 1, d = (hash(id, k, 12) * 2 - 1) * (1 - Math.abs(a)), px = Math.round(x + a * w * 16), py = Math.round(y + d * w * 8 - 7), r = 3 + (k % 3); g.fillStyle = '#3F5A22'; g.fillRect(px, py, r + 2, r); g.fillStyle = k % 3 ? '#86B23F' : '#B7DB5C'; g.fillRect(px, py - 1, r + 1, r - 1); g.fillStyle = '#E6FA9A'; g.fillRect(px + 1, py - 1, 1, 1); if (k % 3 === 0) g.fillRect(px, py - 4 - ((t * 7 + k * 5) % 22), 2, 2); }
}
export function foe(g: CanvasRenderingContext2D, f: Foe, x: number, y: number, view: View, now: number, still: boolean, trick?: Trick): [HTMLCanvasElement, number, number] {
  const iso = view === 'iso', t = still ? 0 : Math.floor(now / (f.profile === 'ram' ? 210 : 110) + f.id) % 4, up = f.profile === 'siphon' && iso ? 3 + Math.round(Math.sin(now / 300 + f.id) * 2) : 0, high = iso ? TALL[f.profile] ?? 14 : 11;
  if (iso) { const w = f.profile === 'ram' ? 14 : 7; g.globalAlpha = 0.28; g.fillStyle = '#1C1F24'; g.beginPath(); g.ellipse(x, y, w, w / 2.4, 0, 0, 7); g.fill(); g.globalAlpha = 1; }
  const im = sprite(f.profile, t, f.face ?? 1, view), top = y - up - (iso ? BEAST.oy : 17); g.drawImage(im, x - BEAST.ox, top);
  if (trick === 'plates' && f.profile !== 'tide') { const s = f.face === -1 ? -1 : 1, X = x + (iso ? s * 7 : 0) - 4, Y = y - up - (iso ? Math.round(high * 0.62) : 8) - 5, h = f.profile === 'ram' ? 17 : 13; g.fillStyle = '#1C1F24'; g.fillRect(X - 1, Y - 1, 10, h + 2); g.fillStyle = '#8FA0AB'; g.fillRect(X, Y, 8, h); g.fillStyle = '#C9D6DD'; g.fillRect(X, Y, 8, 2); g.fillRect(X, Y, 2, h); g.fillStyle = '#B4552D'; g.fillRect(X + 4, Y + 6, 3, 3); g.fillStyle = '#1C1F24'; g.fillRect(X + 1, Y + h - 3, 2, 2); g.fillRect(X + 5, Y + h - 3, 2, 2); }
  if (f.bag) { g.fillStyle = '#1C1F24'; g.fillRect(x - 6, y - high - 2, 9, 7); g.fillStyle = '#E0A85A'; g.fillRect(x - 5, y - high - 1, 7, 5); }
  if (f.hp < f.maxHp) { g.fillStyle = '#1C1F24'; g.fillRect(x - 9, y - high - 7 - up, 18, 4); g.fillStyle = '#FF5A4E'; g.fillRect(x - 8, y - high - 6 - up, Math.round(16 * Math.max(0, f.hp / f.maxHp)), 2); }
  return [im, x - BEAST.ox, top];
}
