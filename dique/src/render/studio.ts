/**
 * El estudio: con qué se dibujan las piezas del taller.
 * Una sola luz, arriba y a la izquierda; tres tonos por material -sombra, base y brillo- y una línea de tinta fina que lo cierra todo.
 * Aquí no hay ninguna pieza: solo los materiales y las formas con las que se hacen.
 */

/** La tinta, y el suelo verde de placa sobre el que se posa todo. */
export const INK = '#15120f';
export const PLACA = { dark: '#114430', base: '#1b6147', light: '#2d8a64', pad: '#c8a44a' };

/** Un material: su sombra, su tono y su brillo. */
export interface Mat {
  dark: string;
  base: string;
  light: string;
}
export const MAT = {
  aluminio: { dark: '#6f777f', base: '#b9c0c7', light: '#eef2f5' },
  acero: { dark: '#767d84', base: '#aab1b8', light: '#e4e8ec' },
  plastico: { dark: '#17161a', base: '#2e2d2c', light: '#585552' },
  ceramica: { dark: '#a9986f', base: '#ddd0ad', light: '#f7f1df' },
  cobre: { dark: '#8a4c22', base: '#c0763c', light: '#eaa869' },
  silicio: { dark: '#2b3846', base: '#4b5e71', light: '#8296a8' },
  vidrio: { dark: '#9aa6ac', base: '#dfe8ea', light: '#ffffff' },
  azul: { dark: '#1d4e78', base: '#2f74ac', light: '#6aa6d8' },
  rojo: { dark: '#8d2a1f', base: '#c1402f', light: '#e4705f' },
  ambar: { dark: '#9a5f14', base: '#d98b2b', light: '#f0b55f' },
  oro: { dark: '#8a6a14', base: '#cfa32c', light: '#f0d87a' },
  negro: { dark: '#0e0d0c', base: '#232221', light: '#45423f' },
} satisfies Record<string, Mat>;

/** Un trozo de dibujo: lo que va en `defs` y lo que se pinta. */
export interface Art {
  defs: string;
  art: string;
}
export const join = (...l: Art[]): Art => ({ defs: l.map((q) => q.defs).join(''), art: l.map((q) => q.art).join('') });
export const raw = (art: string): Art => ({ defs: '', art });

const stops = (l: [number, string, number?][]) => l.map(([o, c, a]) => `<stop offset="${o}" stop-color="${c}"${a === undefined ? '' : ` stop-opacity="${a}"`}/>`).join('');
export const lin = (id: string, x1: number, y1: number, x2: number, y2: number, l: [number, string, number?][]) =>
  `<linearGradient id="${id}" gradientUnits="userSpaceOnUse" x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}">${stops(l)}</linearGradient>`;
export const rad = (id: string, cx: number, cy: number, r: number, l: [number, string, number?][]) =>
  `<radialGradient id="${id}" gradientUnits="userSpaceOnUse" cx="${cx}" cy="${cy}" r="${r}">${stops(l)}</radialGradient>`;

const n = (v: number) => Math.round(v * 100) / 100;
/** Toda forma lleva su contorno dicho: el juego le pone uno por defecto a cualquier SVG, por los iconos. */
export const ink = (d: string, fill: string, w = 1.5, extra = '') => `<path d="${d}" fill="${fill}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"${extra}/>`;
export const pale = (d: string, fill: string, o = 1) => `<path d="${d}" fill="${fill}" stroke="none" opacity="${o}"/>`;
export const stroke = (d: string, color: string, w: number, o = 1, dash = '') => `<path d="${d}" fill="none" stroke="${color}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" opacity="${o}"${dash ? ` stroke-dasharray="${dash}"` : ''}/>`;

/** Una sombra blanda debajo de la pieza, que es lo que la posa en el suelo. */
export function sombra(u: (k: string) => string, cx: number, cy: number, rx: number, ry = rx * 0.3): Art {
  const id = u('sh');
  return {
    defs: rad(id, cx, cy, rx, [[0, '#0b1a12', 0.5], [0.55, '#0b1a12', 0.28], [1, '#0b1a12', 0]]),
    art: `<ellipse cx="${cx}" cy="${cy}" rx="${rx}" ry="${ry}" fill="url(#${id})" stroke="none"/>`,
  };
}

/** Un trozo de placa verde: el suelo de taller. Con sus pistas y sus islas, flojas, que no compitan con la pieza. */
export function placa(u: (k: string) => string, x: number, y: number, w: number, h: number): Art {
  const id = u('pl');
  const pistas = [0.22, 0.45, 0.7].map((f, i) => stroke(`M${x + 6} ${y + h * f}h${w * (0.3 + i * 0.2)}q6 0 10 ${i % 2 ? 7 : -7}h${w * 0.3}`, PLACA.light, 1.6, 0.5)).join('');
  const islas = [0.18, 0.38, 0.62, 0.84].map((f, i) => `<circle cx="${n(x + w * f)}" cy="${n(y + h * (i % 2 ? 0.72 : 0.3))}" r="2.6" fill="${PLACA.pad}" stroke="${PLACA.dark}" stroke-width="1" opacity="0.75"/>`).join('');
  return {
    defs: lin(id, x, y, x, y + h, [[0, PLACA.light], [0.35, PLACA.base], [1, PLACA.dark]]),
    art: `${ink(`M${x} ${y + 5}q0-5 5-5h${w - 10}q5 0 5 5v${h - 10}q0 5-5 5H${x + 5}q-5 0-5-5z`, `url(#${id})`, 1.4)}${pistas}${islas}`,
  };
}

/** Un cuerpo cilíndrico tumbado: una resistencia, un diodo, un fusible. */
export function tumbado(u: (k: string) => string, k: string, x: number, y: number, w: number, h: number, m: Mat, redondo = 0.42): Art {
  const id = u(k);
  return {
    defs: lin(id, x, y, x, y + h, [[0, m.base], [0.18, m.light], [0.52, m.base], [1, m.dark]]),
    art: `${ink(`M${x} ${y + h / 2}q0-${h / 2} ${h * redondo}-${h / 2}h${w - h * redondo * 2}q${h * redondo} 0 ${h * redondo} ${h / 2}q0 ${h / 2}-${h * redondo} ${h / 2}H${x + h * redondo}q-${h * redondo} 0-${h * redondo}-${h / 2}z`, `url(#${id})`, 1.5)}
${pale(`M${x + h * 0.5} ${y + h * 0.2}h${w - h}q3 0 3 2.2t-3 2.2H${x + h * 0.5}q-3 0-3-2.2t3-2.2z`, '#ffffff', 0.32)}`,
  };
}

/** Un bote de pie, visto de tres cuartos: la tapa es una elipse y el cuerpo se curva con la luz. */
export function bote(u: (k: string) => string, k: string, cx: number, top: number, w: number, h: number, m: Mat): Art {
  const id = u(k), tapa = u(`${k}t`), ry = w * 0.17, x = cx - w / 2;
  return {
    defs: lin(id, x, 0, x + w, 0, [[0, m.dark], [0.16, m.light], [0.42, m.base], [0.78, m.base], [1, m.dark]]) + lin(tapa, x, top - ry, x + w, top + ry, [[0, m.light], [0.6, m.base], [1, m.dark]]),
    art: `${ink(`M${x} ${top}v${h}a${w / 2} ${ry} 0 0 0 ${w} 0V${top}z`, `url(#${id})`, 1.5)}
<ellipse cx="${cx}" cy="${top}" rx="${w / 2}" ry="${ry}" fill="url(#${tapa})" stroke="${INK}" stroke-width="1.5"/>
${pale(`M${x + w * 0.14} ${top + 3}h${w * 0.1}v${h - 6}h-${w * 0.1}z`, '#ffffff', 0.3)}`,
  };
}

/** Una caja vista de tres cuartos: cara de frente, tapa arriba y costado a la derecha. */
export function caja(u: (k: string) => string, k: string, x: number, y: number, w: number, h: number, d: number, m: Mat): Art {
  const id = u(k), dx = d * 0.62, dy = -d * 0.48;
  return {
    defs: lin(id, x, y, x, y + h, [[0, m.base], [0.5, m.base], [1, m.dark]]),
    art: `${ink(`M${n(x + w)} ${y}l${n(dx)} ${n(dy)}v${h}l-${n(dx)} ${n(-dy)}z`, m.dark, 1.4)}
${ink(`M${x} ${y}l${n(dx)} ${n(dy)}h${w}l${n(-dx)} ${n(-dy)}z`, m.light, 1.4)}
${ink(`M${x} ${y}h${w}v${h}H${x}z`, `url(#${id})`, 1.5)}
${pale(`M${x + 3} ${y + 3}h${w - 6}v3H${x + 3}z`, '#ffffff', 0.16)}`,
  };
}

/** Una patilla de metal, con su brillo y su sombra. */
export function pata(u: (k: string) => string, k: string, x: number, y: number, w: number, h: number, m: Mat = MAT.acero, r = 1.2): Art {
  const id = u(k);
  return {
    defs: lin(id, x, 0, x + w, 0, [[0, m.dark], [0.3, m.light], [0.7, m.base], [1, m.dark]]),
    art: `<rect x="${n(x)}" y="${n(y)}" width="${n(w)}" height="${n(h)}" rx="${r}" fill="url(#${id})" stroke="${INK}" stroke-width="1.2"/>`,
  };
}

/** Lo que lleva escrito encima, como va escrito: en la pieza, no al lado. */
export const marca = (x: number, y: number, t: string, fill = '#f2efe8', size = 7.5, anchor = 'middle', o = 0.92) =>
  `<text x="${n(x)}" y="${n(y)}" text-anchor="${anchor}" class="mk" stroke="none" fill="${fill}" opacity="${o}" style="font-size:${size}px">${t}</text>`;

/** El rayado de un corte: lo que está partido por la mitad se raya, como en cualquier plano. */
export function rayado(u: (k: string) => string, k: string, color: string, paso = 4): Art {
  const id = u(k);
  return {
    defs: `<pattern id="${id}" width="${paso}" height="${paso}" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><line x1="0" y1="0" x2="0" y2="${paso}" stroke="${color}" stroke-width="1.1" opacity="0.55"/></pattern>`,
    art: '',
  };
}

/**
 * Las cuatro esquinas donde puede ir una palabra. Siempre sobre el fondo claro, nunca encima de la placa ni de la pieza,
 * que es lo que hacía que no se leyeran.
 */
export const SITIO = { ti: [11, 17, 'start'], td: [189, 17, 'end'], ti2: [11, 33, 'start'], td2: [189, 33, 'end'], mi: [11, 102, 'start'], md: [189, 102, 'end'] } as const;
export type Sitio = keyof typeof SITIO;

/** Una palabra que señala algo del dibujo: un punto en la pieza, una raya fina y el texto en su esquina. */
export function nota(x: number, y: number, sitio: Sitio, t: string): string {
  const [tx, ty, anchor] = SITIO[sitio];
  const ex = tx + (anchor === 'end' ? -6 : 6), ey = ty < 70 ? ty + 7 : ty - 7;
  return `<g class="nt"><circle cx="${n(x)}" cy="${n(y)}" r="1.9" fill="${INK}" stroke="none"/>${stroke(`M${n(x)} ${n(y)}L${n(ex)} ${n(ey)}`, INK, 1.1, 0.8)}<text x="${n(tx + (anchor === 'end' ? -2 : 2))}" y="${n(ty + 3)}" text-anchor="${anchor}" stroke="none" class="pn">${t}</text></g>`;
}

/** El marco de una lámina: el suelo, y de ahí para arriba la pieza. */
export const LAMINA = { w: 200, h: 150, suelo: 118 };
