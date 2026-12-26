/** The people of «Las siete noches»: how they stand on the map, their faces when they speak, and the small pictures of its buttons. All by hand, pixel by pixel. */
import type { Side } from '../sim/sagadata.ts';
import { rgb, shade, type RGB } from './paint.ts';
import { Pix, keep } from './sprites.ts';

type Tool = 'sword' | 'spear' | 'bow' | 'coil' | 'staff' | 'club';
interface Wear { cloth: string; cape?: string; skin: string; hair: string; hat: 'none' | 'band' | 'hood' | 'goggles' | 'helm' | 'mask'; tool: Tool; long?: true; shield?: true }
export const WEAR: Record<string, Wear> = {
  you: { cloth: '#F4B223', cape: '#C8412B', skin: '#C98F63', hair: '#3A2A24', hat: 'none', tool: 'sword' },
  wall: { cloth: '#E2572B', cape: '#8E2F18', skin: '#8D5A3C', hair: '#241C1A', hat: 'band', tool: 'spear', shield: true },
  green: { cloth: '#5FA53C', cape: '#35682A', skin: '#E0B088', hair: '#C9C3B6', hat: 'hood', tool: 'bow', long: true },
  motor: { cloth: '#2F86C9', skin: '#E3B48C', hair: '#A8552B', hat: 'goggles', tool: 'coil' },
  chief: { cloth: '#6E4A8C', cape: '#3E2A52', skin: '#A8714A', hair: '#8C8A80', hat: 'mask', tool: 'staff', long: true },
  spear: { cloth: '#D9D4C6', skin: '#C98F63', hair: '#4A3428', hat: 'helm', tool: 'spear' },
  bow: { cloth: '#B9C98F', skin: '#E0B088', hair: '#8C3B22', hat: 'none', tool: 'bow' },
  guest: { cloth: '#8E78A6', skin: '#A8714A', hair: '#2B2522', hat: 'mask', tool: 'club' },
  raider: { cloth: '#5A4E62', skin: '#A8714A', hair: '#2B2522', hat: 'mask', tool: 'club' },
};
const INK2 = rgb('#262426'), IRON = rgb('#D5DDE0'), WOOD = rgb('#7A5232'), GOLD = rgb('#FFD45A'), BOOT = rgb('#3F3A3C');
export type Step = 0 | 1 | 2 | 3;
export const BODY = { w: 34, h: 38, ox: 15, oy: 34 };
/** `step` is the stride; `act` is 0 at rest and 1 or 2 through a blow. */
export const body = (who: string, step: Step, act: 0 | 1 | 2, face: 1 | -1, hurt: boolean) => keep(`c|${who}|${step}|${act}|${face}|${hurt}`, () => {
  const w = WEAR[who], p = new Pix(BODY.w, BODY.h, BODY.ox, BODY.oy), c = rgb(w.cloth), skin = rgb(w.skin), hair = rgb(w.hair), up = step % 2 ? -1 : 0, lean = act === 2 ? 1 : 0;
  // Legs, one ahead of the other.
  const l = [[-3, 1], [-4, 3], [-3, 1], [-1, 0]][step]; p.rect(l[0], -5, 3, 4, shade(c, 0.55)); p.rect(l[1], -5, 3, 4, shade(c, 0.45)); p.rect(l[0], -1 - +(step === 3), 4, 2, BOOT); p.rect(l[1], -1 - +(step === 1), 4, 2, BOOT);
  // A cape that trails behind.
  if (w.cape) { const k = rgb(w.cape); for (let y = 0; y < 11; y++) p.rect(-5 - Math.floor(y / (step ? 3 : 5)), -15 + y + up, 4, 1, y > 8 && (y + step) % 2 ? shade(k, 0.7) : k); }
  // The trunk, lit from the left and with a belt.
  p.rect(-4 + lean, -15 + up, 8, 11, c); p.rect(-4 + lean, -15 + up, 2, 10, shade(c, 1.3)); p.rect(3 + lean, -14 + up, 1, 10, shade(c, 0.7)); p.rect(-4 + lean, -7 + up, 8, 2, shade(c, 0.5)); p.rect(0 + lean, -7 + up, 2, 2, GOLD); if (w.long) p.rect(-4 + lean, -5 + up, 8, 3, shade(c, 0.82));
  // The head
  const hx = -4 + lean, hy = -24 + up; p.rect(hx + 1, hy, 7, 1, hair); p.rect(hx, hy + 1, 8, 8, skin); p.rect(hx, hy + 1, 8, 3, hair); p.rect(hx, hy + 1, 2, 7, hair); p.rect(hx + 4, hy + 5, 1, 2, INK2); p.rect(hx + 7, hy + 5, 1, 2, INK2); p.rect(hx + 2, hy + 8, 6, 1, shade(skin, 0.75));
  if (w.hat === 'band') { p.rect(hx, hy + 3, 8, 1, c); p.rect(hx - 2, hy + 3 + (step & 1), 2, 1, c); } else if (w.hat === 'goggles') { p.rect(hx, hy + 1, 8, 1, BOOT); p.rect(hx + 3, hy + 1, 2, 2, rgb('#8FE0F0')); p.rect(hx + 6, hy + 1, 2, 2, rgb('#8FE0F0')); p.rect(hx + 3, hy + 7, 5, 1, hair); }
  else if (w.hat === 'hood') { p.rect(hx - 1, hy - 1, 9, 3, c); p.rect(hx - 1, hy, 3, 10, c); p.rect(hx, hy - 1, 5, 1, shade(c, 1.3)); } else if (w.hat === 'helm') { p.rect(hx, hy - 1, 8, 4, IRON); p.rect(hx, hy - 1, 3, 2, shade(IRON, 1.4)); p.rect(hx - 1, hy + 3, 10, 1, shade(IRON, 0.6)); } else if (w.hat === 'mask') { p.rect(hx - 1, hy - 1, 9, 3, c); p.rect(hx - 1, hy, 2, 9, c); p.rect(hx + 3, hy + 6, 5, 3, IRON); p.set(hx + 5, hy + 7, INK2); p.set(hx + 7, hy + 7, INK2); }
  // Arms and what they carry.
  const ax = 3 + lean, ay = -13 + up; const arm = (x: number, y: number, a: number, b: number) => { p.rect(x, y, a, b, shade(c, 0.85)); };
  if (w.tool === 'sword') { if (act === 1) { arm(ax - 1, ay - 3, 2, 4); for (let k = 0; k < 10; k++) p.rect(ax - k + 1, ay - 4 - Math.round(k * 0.9), 2, 2, k < 2 ? GOLD : IRON); } else if (act === 2) { arm(ax, ay + 2, 5, 2); for (let k = 0; k < 11; k++) p.rect(ax + 4 + k, ay + 2 + Math.round(k * 0.35), 2, 2, k < 2 ? GOLD : IRON); } else { arm(ax, ay, 2, 6); for (let k = 0; k < 10; k++) p.rect(ax + 1 + Math.round(k * 0.5), ay + 5 - k, 2, 1, k < 2 ? GOLD : IRON); } }
  else if (w.tool === 'spear') { const r = act === 2 ? 6 : act ? -3 : 0; arm(ax, ay + 1, 3, 3); if (act) { p.rect(ax - 6 + r, ay + 3, 16, 1, WOOD); p.rect(ax + 10 + r, ay + 2, 3, 3, IRON); } else { p.rect(ax + 3, ay - 10, 1, 22, WOOD); p.rect(ax + 2, ay - 13, 3, 4, IRON); } }
  else if (w.tool === 'bow') { arm(ax, ay + 1, 4, 2); for (let k = -6; k <= 6; k++) p.set(ax + 6 - Math.round((k * k) / 12), ay + 2 + k, WOOD); if (act) p.rect(ax - 1, ay + 2, 9, 1, IRON); for (let k = -5; k <= 5; k++) p.set(ax + 3 - (act ? Math.max(0, 3 - Math.abs(k)) : 0), ay + 2 + k, rgb('#EFE9DA')); }
  else if (w.tool === 'coil') { arm(ax, ay + 1, 3, 3); p.rect(ax + 2, ay, 7, 5, BOOT); p.rect(ax + 3, ay + 1, 5, 1, rgb('#F2A900')); p.rect(ax + 9, ay + 1, 2, 3, act ? rgb('#E8FBFF') : rgb('#8FE0F0')); p.rect(-8, -16 + up, 4, 9, BOOT); p.rect(-7, -15 + up, 2, 3, rgb(act ? '#E8FBFF' : '#8FE0F0')); }
  else if (w.tool === 'staff') { const h = act === 1 ? -9 : 0; arm(ax, ay + 1 + h / 3, 3, 3); p.rect(ax + 3, ay - 12 + h, 2, 24, WOOD); p.rect(ax + 1, ay - 16 + h, 6, 5, rgb('#B98BE0')); p.rect(ax + 2, ay - 15 + h, 2, 2, rgb('#F1DDFF')); }
  else { const h = act === 1 ? -5 : act ? 3 : 0; arm(ax, ay + 1, 3, 3); p.rect(ax + 2, ay - 4 + h, 2, 8, WOOD); p.rect(ax + 1, ay - 8 + h, 4, 5, IRON); p.set(ax, ay - 6 + h, IRON); p.set(ax + 5, ay - 6 + h, IRON); }
  if (w.shield && act !== 2) { p.rect(-1 + lean, ay + 1, 6, 9, IRON); p.rect(0 + lean, ay + 2, 4, 7, c); p.rect(1 + lean, ay + 4, 2, 3, GOLD); }
  if (face < 0) p.flip(); p.outline(); if (hurt) for (let i = 0; i < p.d.length; i += 4) if (p.d[i + 3]) { p.d[i] = 255; p.d[i + 1] = 240; p.d[i + 2] = 225; } return p.done();
});

// ---------------------------------------------------------------- Faces
export const MUG = 48;
const oval = (p: Pix, cx: number, cy: number, rx: number, ry: number, c: RGB) => { for (let y = Math.ceil(cy - ry); y <= cy + ry; y++) for (let x = Math.ceil(cx - rx); x <= cx + rx; x++) { const u = (x - cx) / rx, v = (y - cy) / ry; if (u * u + v * v <= 1) p.set(x, y, u + v < -0.75 ? shade(c, 1.22) : u + v > 0.85 ? shade(c, 0.8) : c); } };
/** `mood`: -1 fed up, 0 as usual, 1 on your side. */
export const mug = (who: string, mood: -1 | 0 | 1) => keep(`m|${who}|${mood}`, () => {
  const w = WEAR[who], p = new Pix(MUG, MUG, 0, 0), c = rgb(w.cloth), skin = rgb(w.skin), hair = rgb(w.hair), dk = rgb('#2A2426');
  for (let y = 0; y < MUG; y++) p.rect(0, y, MUG, 1, shade(c, y < 30 ? 0.5 : 0.42)); for (let k = 0; k < 6; k++) p.rect(k * 9 - 2, 4 + ((k * 13) % 17), 5, 2, shade(c, 0.6));
  // Behind the head: hair or hood.
  if (w.hat === 'hood') { oval(p, 24, 22, 17, 19, shade(c, 0.85)); oval(p, 24, 24, 13, 16, hair); } else if (w.hat === 'mask') oval(p, 24, 22, 17, 19, c); else oval(p, 24, 19, 13, 13, hair);
  // Shoulders
  oval(p, 24, 50, 21, 13, c); if (who === 'wall') { oval(p, 7, 44, 7, 6, IRON); oval(p, 41, 44, 7, 6, IRON); } if (who === 'motor') { p.rect(14, 38, 4, 10, shade(c, 0.6)); p.rect(30, 38, 4, 10, shade(c, 0.6)); p.rect(15, 41, 2, 2, GOLD); p.rect(31, 41, 2, 2, GOLD); } if (who === 'green') for (const [x, y] of [[12, 40], [18, 43], [30, 43], [36, 40]]) p.rect(x, y, 3, 2, rgb('#A7D86B')); if (who === 'chief') for (let k = 0; k < 7; k++) p.rect(8 + k * 5, 40 + (k % 2) * 2, 3, 4, k % 2 ? hair : shade(c, 0.6));
  p.rect(20, 32, 8, 7, shade(skin, 0.78)); oval(p, 24, 23, 10.5, 12, skin); p.rect(12, 22, 2, 5, shade(skin, 0.85)); p.rect(34, 22, 2, 5, shade(skin, 0.85));
  // Hair over the brow
  if (who === 'wall') { for (let x = 14; x < 35; x++) p.rect(x, 9 + Math.abs(x - 24) / 3 | 0, 1, 5, hair); p.rect(13, 14, 22, 3, c); p.rect(13, 14, 22, 1, shade(c, 1.35)); p.rect(35, 15, 6, 2, c); p.rect(38, 17, 3, 5, shade(c, 0.8)); } else if (who === 'green') { for (let x = 14; x < 35; x++) p.rect(x, 11, 1, 3 + ((x * 5) % 4), hair); p.rect(12, 14, 3, 18, hair); p.rect(33, 14, 3, 18, hair); p.rect(33, 30, 3, 6, shade(hair, 0.8)); p.rect(29, 7, 5, 3, rgb('#A7D86B')); p.rect(32, 5, 4, 3, rgb('#7FC04A')); }
  else if (who === 'motor') { for (let x = 13; x < 36; x++) p.rect(x, 7 + ((x * 7) % 4), 1, 5, hair); p.rect(12, 11, 24, 3, dk); for (const x of [15, 26]) { p.rect(x, 9, 8, 7, rgb('#C98A3A')); p.rect(x + 1, 10, 6, 5, rgb('#8FE0F0')); p.rect(x + 1, 10, 3, 2, rgb('#E8FBFF')); } } else if (who === 'chief') { for (let x = 15; x < 34; x++) p.rect(x, 10, 1, 3 + ((x * 3) % 3), hair); } else for (let x = 14; x < 35; x++) p.rect(x, 8, 1, 5 + ((x * 7) % 3), hair);
  // The eyes and the brows say how things are.
  for (const [x, d] of [[17, 1], [27, -1]] as const) { p.rect(x, 21, 5, 4, rgb('#F6F1E4')); p.rect(x + (d > 0 ? 2 : 1), 21, 2, 4, dk); if (mood < 0) p.rect(x, 21, 5, 1, shade(skin, 0.7)); const b = mood < 0 ? [d > 0 ? 0 : 2, d > 0 ? 2 : 0] : mood > 0 ? [0, 0] : [1, 1]; p.rect(d > 0 ? x : x + 2, 17 + b[0], 3, 2, shade(hair, 0.8)); p.rect(d > 0 ? x + 3 : x, 17 + b[1], 2, 2, shade(hair, 0.8)); }
  p.rect(23, 24, 3, 5, shade(skin, 0.82)); p.rect(23, 24, 1, 4, shade(skin, 1.15));
  if (who === 'motor') { p.rect(18, 29, 12, 2, hair); p.rect(17, 30, 3, 2, hair); p.rect(28, 30, 3, 2, hair); } if (who === 'wall') for (let k = 0; k < 6; k++) p.set(31 + (k >> 1), 25 + k, shade(skin, 1.4)); if (who === 'green') for (const x of [17, 19, 29, 31]) p.set(x, 27, shade(skin, 0.7));
  if (who === 'chief') { p.rect(14, 27, 20, 9, IRON); p.rect(14, 27, 20, 1, shade(IRON, 1.4)); for (let x = 17; x < 32; x += 4) p.rect(x, 30, 2, 4, dk); p.rect(38, 42, 6, 5, GOLD); } else { p.rect(20, mood > 0 ? 32 : 33, 8, 1, dk); if (mood > 0) { p.set(19, 31, dk); p.set(28, 31, dk); } if (mood < 0) { p.set(19, 34, dk); p.set(28, 34, dk); } }
  return p.done();
});

// ---------------------------------------------------------------- Small pictures, twelve by twelve
const PIC: Record<string, string[]> = {
  coin: ['....oooo....', '..oogggwoo..', '.ogggggwwgo.', '.oggoooggwo.', 'oggoggggoggo', 'oggoggggoggo', 'oggoggggoggo', 'oggoggggoggo', '.oggooogggo.', '.ogggggggdo.', '..oogggdoo..', '....oooo....'],
  dam: ['oooooooooooo', 'otttotttotto', 'otttotttotto', 'oooooooooooo', 'obbowwwwobbo', 'obbowbbwobbo', 'obbowbbwobbo', 'obbowwwwobbo', 'obbobwbwobbo', 'obbowbwbobbo', 'obbobwbwobbo', 'oooooooooooo'],
  strike: ['.........ooo', '........owwo', '.......owwao', '......owwao.', '.....owwao..', '.o..owwao...', 'ogoowwao....', '.ogowao.....', '..oggo......', '.ordogo.....', 'ordo.oo.....', 'ooo.........'],
  follow: ['..o.........', '.oro........', '.orrooo.....', '.orrrrrooo..', '.orrrrrrrro.', '.orrrrrooo..', '.orrooo.....', '.ooo........', '.oo.........', '.oo.........', '.oo.........', '.oo.........'],
  stay: ['oooooooooooo', 'obbbbwwaaaao', 'obbbbwwaaaao', 'obbbbwwaaaao', 'owwwwwwwwwwo', 'owwwwwwwwwwo', 'oaaaawwbbbbo', '.oaaawwbbbo.', '.oaaawwbbbo.', '..oaawwbbo..', '...ooaaoo...', '.....oo.....'],
  moon: ['....oooo....', '..oowwoo....', '.owwwo......', '.owwo.......', 'owwwo.......', 'owwwo.......', 'owwwwo......', 'owwwwwo...oo', '.owwwwwoooao', '.oawwwwwwao.', '..ooaaaaoo..', '....oooo....'],
  sun: ['.....oo.....', '.oo.oggo.oo.', '.ogoogggogo.', '..oggggggo..', '.oggwwwggooo', 'oggwwggggggo', 'oggwggggggo.', 'ooogggggggo.', '..oggggggo..', '.ogoogggogo.', '.oo.oggo.oo.', '.....oo.....'],
  horn: ['.........ooo', '.......oogwo', '.....ooggggo', '...ooggggwgo', '.ooggggggwgo', 'odggggggggwo', 'odggggggggwo', '.oodgggggwgo', '...ooddggwgo', '.....ooddggo', '.......oodgo', '.........ooo'],
  wall: ['oo.oooo.oooo', 'oroorroorrro', 'orrrrrrrrrro', 'oooooooooooo', 'orrorrrrorro', 'orrorrrrorro', 'oooooooooooo', 'orrrrorrrrro', 'orrrrorrrrro', 'oooooooooooo', 'orrorrrrorro', 'oooooooooooo'],
  green: ['.......oooo.', '.....oolllvo', '....ollllvvo', '...olllovvvo', '..ollllovvo.', '..olllovvvo.', '..ollolvvo..', '..olovvvo...', '...ovvoo....', '..oooo......', '.oo.........', 'oo..........'],
  motor: ['......oooo..', '.....occco..', '....occco...', '...occco....', '..occcoooo..', '.occcccccco.', '.oooocccco..', '...occcoo...', '..occco.....', '..occo......', '.occo.......', '.ooo........'],
  gone: ['oooooooo....', 'odddddoo....', 'oddddddo..o.', 'oddddddo.owo', 'oddddwdooowo', 'oddddwdwwwwo', 'oddddwdwwwwo', 'oddddwdooowo', 'oddddddo.owo', 'oddddddo..o.', 'odddddoo....', 'oooooooo....'],
  pause: ['............', '.oooo..oooo.', '.owwo..owwo.', '.owwo..owwo.', '.owwo..owwo.', '.owwo..owwo.', '.owwo..owwo.', '.owwo..owwo.', '.owwo..owwo.', '.owao..owao.', '.oooo..oooo.', '............'],
};
const INKS: Record<string, string> = { o: '#262426', g: '#FFC93C', w: '#FFF6DD', d: '#C97F1E', t: '#E8823A', b: '#4FB4D8', a: '#A9B4B8', r: '#E2572B', l: '#A7D86B', v: '#5FA53C', c: '#5FD0F2' };
export const picture = (k: string) => keep(`q|${k}`, () => { const p = new Pix(12, 12, 0, 0); (PIC[k] ?? PIC.coin).forEach((r, y) => [...r].forEach((q, x) => { if (INKS[q]) p.set(x, y, rgb(INKS[q])); })); return p.done(); });
const urls = new Map<string, string>();
export const url = (k: string, c: () => HTMLCanvasElement) => { let u = urls.get(k); if (!u) { u = c().toDataURL(); urls.set(k, u); } return u; };
export const pic = (k: string, css = '') => `<img class="px ${css}" alt="" src="${url(`q${k}`, () => picture(k))}">`;
export const faceOf = (who: string, mood: -1 | 0 | 1, css = '') => `<img class="px mugshot ${css}" alt="" src="${url(`m${who}${mood}`, () => mug(who, mood))}">`;
export const EMBLEM: Record<Side, string> = { wall: 'wall', green: 'green', motor: 'motor' };
