/** Who is in charge of those outside: their face, for when they speak, and how they stand on the map. What they wear comes from one number. */
import { rgb, shade, type RGB } from './paint.ts';
import { Pix, keep } from './sprites.ts';

const CLOTH = ['#A9402E', '#5E7F4A', '#3F6F87', '#B07A2B', '#7A5470', '#8A8F3C'], SKIN = ['#8D5A3C', '#C98F63', '#6B4430', '#E0B088', '#A8714A'], HAIR = ['#2B2522', '#6E5A48', '#C9C3B6', '#8C3B22'];
const wear = (n: number) => ({ cloth: rgb(CLOTH[n % 6]), skin: rgb(SKIN[(n >> 2) % 5]), hair: rgb(HAIR[(n >> 4) % 4]), mask: n % 3, scar: n % 4 === 1 }), dark = rgb('#2A2624'), bone = rgb('#E9DDC2'), tin = rgb('#9AA3A8'), rust = rgb('#C2683A');
const oval = (p: Pix, cx: number, cy: number, rx: number, ry: number, c: RGB) => { for (let y = Math.ceil(cy - ry); y <= cy + ry; y++) for (let x = Math.ceil(cx - rx); x <= cx + rx; x++) { const u = (x - cx) / rx, v = (y - cy) / ry; if (u * u + v * v <= 1.03) p.set(x, y, u + v < -0.75 ? shade(c, 1.18) : u + v > 0.7 ? shade(c, 0.74) : c); } };
export const FACE = { w: 40, h: 40 };
/** `mood` is -1 when angry, 1 when at ease. */
export const visage = (n: number, mood: -1 | 0 | 1) => keep(`v|${n}|${mood}`, () => {
  const p = new Pix(FACE.w, FACE.h, 0, 0), q = wear(n);
  // Shoulders, a hood round the head and what shows of the face.
  oval(p, 20, 39, 16, 10, shade(q.cloth, 0.72)); for (let k = 0; k < 5; k++) p.rect(8 + k * 5, 35 + (k % 2), 3, 2, k % 2 ? tin : rust);
  oval(p, 20, 18, 14, 15, q.cloth); p.rect(18, 2, 4, 2, shade(q.cloth, 1.2)); oval(p, 20, 20, 10, 11.5, shade(q.cloth, 0.45)); oval(p, 20, 20.5, 9, 10.5, q.skin);
  for (let x = 12; x < 28; x++) p.rect(x, 11, 1, 2 + ((x * 7 + n) % 3), q.hair);
  // The eyes say how things are.
  for (const [x, d] of [[14, 1], [23, -1]] as const) { p.rect(x, 18, 4, 3, bone); p.rect(x + 1 + (d > 0 ? 1 : 0), 18, 2, 3, dark); if (mood < 0) { p.rect(x, 18, 4, 1, shade(q.skin, 0.7)); p.rect(d > 0 ? x : x + 2, 16, 2, 1, dark); p.rect(d > 0 ? x + 2 : x, 17, 2, 1, dark); } else p.rect(x, mood > 0 ? 15 : 16, 4, 1, dark); }
  if (q.scar) for (let k = 0; k < 6; k++) p.set(25 + (k >> 1), 14 + k * 2, shade(q.skin, 1.35));
  // A mask made of what was lying about, a scarf, or paint and a mouth.
  if (q.mask === 0) { p.rect(12, 23, 16, 7, tin); p.rect(12, 23, 16, 1, shade(tin, 1.3)); p.rect(14, 30, 12, 1, shade(tin, 0.6)); for (let x = 14; x < 27; x += 3) p.rect(x, 25, 1, 4, dark); p.set(13, 24, rust); p.set(26, 24, rust); }
  else if (q.mask === 1) { p.rect(11, 23, 18, 8, shade(q.cloth, 1.25)); p.rect(11, 23, 18, 1, shade(q.cloth, 1.5)); for (let x = 12; x < 28; x += 4) p.rect(x, 26, 2, 2, bone); p.rect(26, 29, 4, 7, shade(q.cloth, 1.1)); }
  else { p.rect(13, 22, 4, 1, bone); p.rect(23, 22, 4, 1, bone); p.rect(13, 24, 3, 1, bone); p.rect(24, 24, 3, 1, bone); p.rect(19, 21, 2, 4, shade(q.skin, 0.75)); p.rect(16, mood > 0 ? 27 : 28, 8, 1, dark); if (mood < 0) { p.set(15, 29, dark); p.set(24, 29, dark); } if (mood > 0) { p.set(15, 26, dark); p.set(24, 26, dark); } }
  p.outline(); return p.done();
});
export const STAND = { w: 26, h: 34, ox: 12, oy: 29 };
/** Taller than anybody else there, with a cape and a staff with their colours. */
export const standing = (n: number, t: number) => keep(`j|${n}|${t}`, () => {
  const p = new Pix(STAND.w, STAND.h, STAND.ox, STAND.oy), q = wear(n), b = t & 1;
  p.rect(-3, -4, 2, 5, dark); p.rect(1, -4, 2, 5, dark); for (let y = 0; y < 13; y++) { const w = 3 + Math.round(y * 0.32); p.rect(-w, -16 + y + b, w * 2 + 1, 1, y > 10 && (y + n) % 2 ? shade(q.cloth, 0.6) : q.cloth); p.rect(-w, -16 + y + b, 2, 1, shade(q.cloth, 1.25)); p.rect(w - 1, -16 + y + b, 2, 1, shade(q.cloth, 0.66)); }
  p.rect(-4, -17 + b, 9, 2, tin); p.rect(-4, -17 + b, 2, 1, rust); oval(p, 0, -20 + b, 4.4, 4.6, q.cloth); p.rect(-2, -21 + b, 6, 3, q.skin); p.set(0, -20 + b, dark); p.set(3, -20 + b, dark); p.rect(-1, -18 + b, 5, 1, q.mask ? shade(q.cloth, 1.4) : tin);
  p.rect(8, -26, 1, 27, rgb('#5C4030')); p.rect(9, -26, 4, 5, q.cloth); p.rect(9, -26, 4, 1, shade(q.cloth, 1.3)); p.rect(7, -28, 3, 2, bone); p.outline(); return p.done();
});
export function boss(g: CanvasRenderingContext2D, n: number, x: number, y: number, iso: boolean, now: number, still: boolean) { if (iso) { g.globalAlpha = 0.3; g.fillStyle = '#1C1F24'; g.beginPath(); g.ellipse(x, y, 7, 3, 0, 0, 7); g.fill(); g.globalAlpha = 1; } g.drawImage(standing(n, still ? 0 : Math.floor(now / 900) % 2), x - STAND.ox, y - STAND.oy); }
