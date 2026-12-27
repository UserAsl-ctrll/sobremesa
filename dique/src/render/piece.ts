/**
 * Cómo es cada pieza por fuera y por dentro, dibujado.
 * Dos láminas por pieza en una cuadrícula de 120 × 80: la de fuera, para reconocerla en la mano, y la de dentro, para entender por qué hace lo que hace.
 * Todo es dibujo vectorial hecho aquí: no pesa, no se pixela y no hace falta internet para verlo.
 */

/** La tinta y los colores con los que se dibuja todo, los mismos del juego. */
const K = '#2a2523', COBRE = '#b87333', PLATA = '#c9cdd2', SILICIO = '#54657a', VERDE = '#5fa845', CREMA = '#e8dcc0', NEGRO = '#3a3632', ROJO = '#c0392b', AZUL = '#3f8fc4';

const g = (fill: string, d: string, w = 2.4) => `<path d="${d}" fill="${fill}" stroke="${K}" stroke-width="${w}" stroke-linejoin="round"/>`;
const line = (d: string, color = K, w = 2.4, dash = '') => `<path d="${d}" fill="none" stroke="${color}" stroke-width="${w}" stroke-linecap="round"${dash ? ` stroke-dasharray="${dash}"` : ''}/>`;
const box = (x: number, y: number, w: number, h: number, fill: string, r = 0) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}" stroke="${K}" stroke-width="2.4"/>`;
// El juego le pone contorno a todo lo que sea SVG, por los iconos: lo que aquí no lleva contorno hay que decirlo.
const plain = (x: number, y: number, w: number, h: number, fill: string, r = 0) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}" stroke="none"/>`;
const dot = (x: number, y: number, r: number, fill: string) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${K}" stroke-width="2"/>`;
/** Una nota dentro del dibujo: una raya que señala y una palabra. */
const nota = (x: number, y: number, tx: number, ty: number, t: string, anchor = 'start') => {
  // La raya llega hasta debajo de la palabra, no hasta dentro de ella: así nunca la tacha.
  const ex = tx + (anchor === 'end' ? -8 : 8), ey = ty < 40 ? ty + 9 : ty - 9;
  return `<g class="nt">${line(`M${x} ${y}L${ex} ${ey}`, K, 1.4)}<text x="${tx + (anchor === 'start' ? 3 : anchor === 'end' ? -3 : 0)}" y="${ty + 3}" text-anchor="${anchor}" stroke="none" class="pn">${t}</text></g>`;
};

export interface Piece {
  name: string;
  /** Cómo se ve en la mano. */
  real: string;
  /** Cómo es por dentro, y por qué hace lo que hace. */
  dentro: string;
}

/** Las bandas de colores de una resistencia, de verdad: cada cifra tiene su color. */
export const BANDA = ['#2a2523', '#8a5a2b', '#c0392b', '#e08a2e', '#e3c84b', '#5fa845', '#3f8fc4', '#8e5fb8', '#9aa0a6', '#f2f0ea'];

export const PIECE: Record<string, Piece> = {
  resistencia: {
    name: 'Resistencia',
    real: [
      line('M2 40h26M92 40h26', K, 3),
      g(CREMA, 'M28 26h64a10 14 0 0 1 0 28H28a10 14 0 0 1 0-28z'),
      plain(38, 27, 7, 26, BANDA[1]), plain(50, 27, 7, 26, BANDA[0]), plain(62, 27, 7, 26, BANDA[2]), plain(78, 27, 5, 26, '#d4af37'),
      nota(41, 24, -26, -4, 'bandas', 'start'),
      nota(100, 40, 146, -4, 'patillas', 'end'),
    ].join(''),
    dentro: [
      line('M2 40h22M96 40h22', K, 3),
      g(PLATA, 'M24 28h10v24H24z'), g(PLATA, 'M86 28h10v24H86z'),
      g('#efe7d2', 'M34 28h52v24H34z'),
      plain(34, 28, 52, 24, '#6b5a4e'),
      line('M38 52l8-24M48 52l8-24M58 52l8-24M68 52l8-24M78 52l6-18', '#efe7d2', 3),
      `<rect x="34" y="28" width="52" height="24" fill="none" stroke="${K}" stroke-width="2.4"/>`,
      nota(60, 30, -26, 94, 'capa de carbono', 'start'),
      nota(44, 50, 146, 94, 'surco en espiral', 'end'),
    ].join(''),
  },
  electrolitico: {
    name: 'Condensador electrolítico',
    real: [
      line('M46 66v12M74 66v16', K, 3),
      g(NEGRO, 'M38 14h44v52H38z'),
      `<ellipse cx="60" cy="14" rx="22" ry="7" fill="#4a4641" stroke="${K}" stroke-width="2.4"/>`,
      line('M50 11l10 6M70 11l-10 6M60 17v-9', '#8e8a84', 2),
      plain(40, 20, 9, 44, '#d8d4cc'),
      `<text x="44.5" y="36" text-anchor="middle" class="pn" stroke="none" fill="${K}">−</text><text x="44.5" y="50" text-anchor="middle" class="pn" stroke="none" fill="${K}">−</text>`,
      `<text x="68" y="40" text-anchor="middle" class="pv" stroke="none">470</text><text x="68" y="54" text-anchor="middle" class="pv" stroke="none">25V</text>`,
      nota(44, 24, -26, -4, 'la raya: el −', 'start'),
      nota(74, 72, 146, 94, 'pata larga: +', 'end'),
    ].join(''),
    dentro: [
      g('#4a4641', 'M20 16h80v48H20z'),
      ...[0, 1, 2, 3].map((i) => `<ellipse cx="60" cy="40" rx="${36 - i * 8}" ry="${22 - i * 5}" fill="none" stroke="${i % 2 ? '#d8d4cc' : COBRE}" stroke-width="3.4"/>`),
      `<rect x="20" y="16" width="80" height="48" fill="none" stroke="${K}" stroke-width="2.4"/>`,
      nota(44, 30, -26, 94, 'dos láminas de aluminio', 'start'),
      nota(52, 52, 146, -4, 'papel con electrolito', 'end'),
    ].join(''),
  },
  ceramico: {
    name: 'Condensador cerámico',
    real: [
      line('M50 56v22M70 56v22', K, 3),
      g('#d98b2b', 'M60 12a26 24 0 0 1 0 46a26 24 0 0 1 0-46z'),
      `<text x="60" y="40" text-anchor="middle" class="pv" stroke="none" fill="${K}">104</text>`,
      nota(72, 24, 146, -4, 'su código', 'end'),
    ].join(''),
    dentro: [
      g('#efe7d2', 'M26 18h68v44H26z'),
      ...[0, 1, 2, 3].map((i) => plain(32, 24 + i * 10, 44, 5, i % 2 ? COBRE : PLATA)),
      g(PLATA, 'M26 18h6v44h-6z'), g(PLATA, 'M88 18h6v44h-6z'),
      `<rect x="26" y="18" width="68" height="44" fill="none" stroke="${K}" stroke-width="2.4"/>`,
      nota(54, 26, -26, -4, 'muchas placas', 'start'),
      nota(40, 44, -26, 94, 'cerámica en medio', 'start'),
    ].join(''),
  },
  diodo: {
    name: 'Diodo',
    real: [
      line('M2 40h26M92 40h26', K, 3),
      g(NEGRO, 'M28 28h64v24H28z'),
      plain(82, 29, 7, 22, '#f0ede4'),
      nota(85, 28, 146, -4, 'la raya: el −', 'end'),
    ].join(''),
    dentro: [
      line('M2 40h22M96 40h22', K, 3),
      g(PLATA, 'M24 32h28v16H24z'), g(PLATA, 'M68 32h28v16H68z'),
      g('#8e5fb8', 'M52 26h8v28h-8z'), g(SILICIO, 'M60 26h8v28h-8z'),
      nota(56, 26, -26, -4, 'lado P', 'start'),
      nota(64, 54, 146, 94, 'lado N', 'end'),
      line('M60 20v-6', ROJO, 2),
    ].join(''),
  },
  led: {
    name: 'LED',
    real: [
      line('M48 54v24M70 54v16', K, 3),
      g('#e3524b', 'M40 30a20 20 0 0 1 40 0v24H40z'),
      line('M40 48h40', K, 2),
      g(PLATA, 'M44 40h10v12H44z'),
      nota(49, 44, -26, -4, 'copa reflectora', 'start'),
      nota(48, 74, -26, 94, 'pata larga: +', 'start'),
    ].join(''),
    dentro: [
      line('M44 58v20M76 58v20', K, 3),
      g(PLATA, 'M34 34l10-12h14l-6 12z'), g(PLATA, 'M70 22h8v36h-8z'),
      g('#e3524b', 'M44 26h8v6h-8z'),
      line('M48 26q14-16 26-4', K, 2),
      ...[0, 1, 2].map((i) => line(`M${36 - i * 6} ${18 - i * 4}l-8-6`, '#e3c84b', 2)),
      nota(48, 30, 146, -4, 'el chip da la luz', 'end'),
      nota(60, 18, 146, 94, 'hilo de oro', 'end'),
    ].join(''),
  },
  mosfet: {
    name: 'MOSFET',
    real: [
      g(PLATA, 'M34 8h52v18H34z'), dot(60, 17, 5, '#f0ede4'),
      g(NEGRO, 'M34 26h52v34H34z'),
      line('M42 60v18M60 60v18M78 60v18', K, 3),
      `<text x="60" y="47" text-anchor="middle" class="pv" stroke="none">IRLZ44</text>`,
      nota(72, 14, 146, -4, 'chapa = drenador', 'end'),
      nota(42, 74, -26, 94, 'puerta, drenador, fuente', 'start'),
    ].join(''),
    dentro: [
      g(PLATA, 'M18 50h84v12H18z'),
      g(SILICIO, 'M26 24h68v26H26z'),
      g('#8e5fb8', 'M34 24h14v10H34z'), g('#8e5fb8', 'M72 24h14v10H72z'),
      g('#e3c84b', 'M54 18h12v8H54z'),
      line('M60 26v10', K, 2),
      nota(60, 18, -26, -4, 'puerta: solo manda', 'start'),
      nota(40, 28, 146, 94, 'fuente', 'end'),
      nota(60, 56, -26, 94, 'por la chapa sale el calor', 'start'),
    ].join(''),
  },
  fusible: {
    name: 'Fusible',
    real: [
      line('M2 40h18M100 40h18', K, 3),
      g(PLATA, 'M20 28h14v24H20z'), g(PLATA, 'M86 28h14v24H86z'),
      g('#f6f3ec', 'M34 28h52v24H34z'),
      line('M34 40h52', '#8e8a84', 2),
      nota(60, 38, -26, -4, 'un hilo muy fino', 'start'),
    ].join(''),
    dentro: [
      g('#f6f3ec', 'M14 24h92v32H14z'),
      line('M14 40h32M74 40h32', PLATA, 3),
      line('M46 40q7-9 14 0q7 9 14 0', ROJO, 3),
      ...[0, 1, 2].map((i) => line(`M${54 + i * 5} 32v-8`, ROJO, 2)),
      nota(60, 48, -26, 94, 'aquí se funde primero', 'start'),
    ].join(''),
  },
  rele: {
    name: 'Relé',
    real: [
      g('#f0ede4', 'M24 16h72v44H24z'),
      line('M36 60v18M52 60v18M70 60v18M86 60v18', K, 3),
      `<text x="60" y="42" text-anchor="middle" class="pv" stroke="none">12V 10A</text>`,
      nota(40, 60, -26, 94, 'bobina', 'start'),
      nota(78, 60, 146, 94, 'contactos', 'end'),
    ].join(''),
    dentro: [
      g(COBRE, 'M20 30h26v30H20z'),
      ...[0, 1, 2, 3].map((i) => line(`M20 ${34 + i * 7}h26`, '#8a5a2b', 2)),
      g(PLATA, 'M30 24h6v40h-6z'),
      line('M33 24h44', K, 3),
      line('M77 24l18 10', K, 3),
      dot(95, 34, 4, PLATA), dot(95, 50, 4, PLATA),
      nota(33, 46, -26, -4, 'imán que tira', 'start'),
      nota(84, 28, 146, -4, 'la lámina salta', 'end'),
    ].join(''),
  },
  bobina: {
    name: 'Bobina',
    real: [
      line('M2 40h16M102 40h16', K, 3),
      g('#5a4a3a', 'M18 22h84v36H18z'),
      ...[0, 1, 2, 3, 4].map((i) => line(`M${26 + i * 16} 22v36`, COBRE, 5)),
      nota(42, 20, -26, -4, 'hilo de cobre', 'start'),
    ].join(''),
    dentro: [
      g('#5a4a3a', 'M30 26h60v28H30z'),
      ...[0, 1, 2, 3].map((i) => line(`M${38 + i * 14} 26v28`, COBRE, 5)),
      line('M24 40q36-30 72 0q-36 30-72 0', AZUL, 2, '5 4'),
      nota(60, 26, 146, -4, 'núcleo de hierro', 'end'),
      nota(28, 52, -26, 94, 'campo magnético', 'start'),
    ].join(''),
  },
  integrado: {
    name: 'Circuito integrado',
    real: [
      g(NEGRO, 'M26 18h68v44H26z'),
      ...[0, 1, 2, 3, 4].map((i) => line(`M${34 + i * 14} 62v14`, PLATA, 4)),
      ...[0, 1, 2, 3, 4].map((i) => line(`M${34 + i * 14} 18v-12`, PLATA, 4)),
      `<path d="M26 34a8 8 0 0 0 0 12z" fill="#4a4641" stroke="${K}" stroke-width="2"/>`,
      `<text x="64" y="45" text-anchor="middle" class="pv" stroke="none">4440</text>`,
      nota(28, 40, -26, -4, 'la muesca: pata 1', 'start'),
    ].join(''),
    dentro: [
      g('#4a4641', 'M18 18h84v44H18z'),
      g(SILICIO, 'M46 30h28v20H46z'),
      ...[0, 1, 2].map((i) => plain(50, 34 + i * 5, 20, 2, '#9aa0a6')),
      ...[0, 1, 2].map((i) => line(`M46 ${34 + i * 6}L26 ${26 + i * 10}`, '#e3c84b', 1.6)),
      ...[0, 1, 2].map((i) => line(`M74 ${34 + i * 6}L94 ${26 + i * 10}`, '#e3c84b', 1.6)),
      nota(60, 30, 146, -4, 'el chip de silicio', 'end'),
      nota(32, 30, -26, 94, 'un hilo a cada pata', 'start'),
    ].join(''),
  },
  celda: {
    name: 'Celda de batería',
    real: [
      g('#4a7a9a', 'M22 16h76v48H22z'),
      g(PLATA, 'M34 8h14v10H34z'), g(PLATA, 'M72 8h14v10H72z'),
      `<text x="41" y="30" text-anchor="middle" class="pv" stroke="none" fill="#f0ede4">+</text><text x="79" y="30" text-anchor="middle" class="pv" stroke="none" fill="#f0ede4">−</text>`,
      `<text x="60" y="52" text-anchor="middle" class="pv" stroke="none" fill="#f0ede4">3,2 V 100 Ah</text>`,
      nota(41, 12, -26, -4, 'bornes', 'start'),
    ].join(''),
    dentro: [
      g('#efe7d2', 'M20 16h80v48H20z'),
      ...[0, 1, 2, 3, 4].map((i) => plain(26, 22 + i * 9, 68, 4, i % 2 ? COBRE : '#6b7a86')),
      ...[0, 1, 2, 3].map((i) => plain(26, 27 + i * 9, 68, 4, '#f6f3ec')),
      `<rect x="20" y="16" width="80" height="48" fill="none" stroke="${K}" stroke-width="2.4"/>`,
      nota(60, 24, 146, -4, 'capas, una sobre otra', 'end'),
      nota(40, 48, -26, 94, 'entre ellas, el separador', 'start'),
    ].join(''),
  },
  celula: {
    name: 'Célula solar',
    real: [
      g('#2c4a7a', 'M18 14h84v52H18z'),
      ...[0, 1].map((i) => plain(18, 28 + i * 20, 84, 4, PLATA)),
      ...Array.from({ length: 9 }, (_, i) => plain(24 + i * 9, 14, 2, 52, '#9aa0a6')),
      nota(60, 30, -26, -4, 'cintas de plata', 'start'),
    ].join(''),
    dentro: [
      g('#6b7a86', 'M20 36h80v8H20z'),
      g('#8e5fb8', 'M20 44h80v14H20z'),
      line('M20 44h80', K, 3),
      ...[0, 1, 2].map((i) => line(`M${30 + i * 20} 10l10 20`, '#e3c84b', 2.4)),
      ...[0, 1].map((i) => line(`M${54 + i * 16} 40l-10-12`, AZUL, 2)),
      nota(60, 46, -26, 94, 'la unión de los dos lados', 'start'),
      nota(40, 24, 146, -4, 'la luz entra', 'end'),
    ].join(''),
  },
  union: {
    name: 'Unión de cables',
    real: [
      line('M4 24h30', COBRE, 5), line('M86 24h30', COBRE, 5),
      g(AZUL, 'M34 16h52v16H34z'),
      ...[0, 1].map((i) => line(`M${48 + i * 24} 12v6`, PLATA, 4)),
      line('M4 62h40M76 62h40', COBRE, 5),
      g(ROJO, 'M44 54h32v16H44z'),
      nota(60, 16, -26, -4, 'regleta: se aprieta', 'start'),
      nota(60, 62, -26, 94, 'terminal: se engarza', 'start'),
    ].join(''),
    dentro: [
      ...Array.from({ length: 7 }, (_, i) => dot(28 + (i % 4) * 7, 24 + Math.floor(i / 4) * 7, 3, COBRE)),
      g('none', 'M22 14h44v22H22z'),
      ...Array.from({ length: 7 }, (_, i) => dot(84 + (i % 4) * 5, 58 + Math.floor(i / 4) * 5, 2.6, COBRE)),
      g('none', 'M80 52h30v16H80z'),
      nota(44, 36, 146, -4, 'mal: queda aire', 'end'),
      nota(92, 56, 146, 94, 'bien: el metal lo abraza', 'end'),
    ].join(''),
  },
  sonda: {
    name: 'Sonda de pH',
    real: [
      g('#f0ede4', 'M50 10h20v46H50z'),
      g('#cfe3ef', 'M50 56a10 10 0 0 0 20 0z'),
      line('M60 10v-8', K, 3),
      nota(60, 62, -26, 94, 'el bulbo de cristal', 'start'),
      nota(56, 20, -26, -4, 'dentro, líquido', 'start'),
    ].join(''),
    dentro: [
      g('#f6f3ec', 'M46 8h28v48H46z'),
      g('#cfe3ef', 'M46 56a14 14 0 0 0 28 0z'),
      line('M60 12v40', PLATA, 3), dot(60, 52, 3, PLATA),
      ...[0, 1, 2].map((i) => line(`M${52 + i * 8} 66v6`, ROJO, 2)),
      nota(60, 30, 146, -4, 'hilo de plata', 'end'),
      nota(58, 70, 146, 94, 'el cristal filtra', 'end'),
    ].join(''),
  },
};
export const PIECES = Object.keys(PIECE);

/** Una lámina, lista para meter en la pantalla. */
export const draw = (id: string, cual: 'real' | 'dentro') =>
  `<svg class="pieza" viewBox="-28 -16 176 116" role="img" aria-label="${PIECE[id].name}">${PIECE[id][cual]}</svg>`;

/** Las cuatro bandas de una resistencia para un valor dado, con el nombre de cada color. */
export function bandas(ohm: number): { color: string; name: string }[] {
  const NOMBRE = ['negro', 'marrón', 'rojo', 'naranja', 'amarillo', 'verde', 'azul', 'violeta', 'gris', 'blanco'];
  if (ohm <= 0) return [];
  let exp = 0, v = ohm;
  while (v >= 100) { v /= 10; exp++; }
  const n = Math.round(v), a = Math.floor(n / 10), b = n % 10;
  return [
    { color: BANDA[a], name: NOMBRE[a] },
    { color: BANDA[b], name: NOMBRE[b] },
    { color: BANDA[exp], name: NOMBRE[exp] },
    { color: '#d4af37', name: 'oro: ±5 %' },
  ];
}
