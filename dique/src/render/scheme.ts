/**
 * El esquema del circuito, dibujado a partir de las mismas piezas que se resuelven.
 * No es un adorno: es lo que el jugador está montando, con los valores que ha elegido, y cambia al cambiarlos.
 * Entra una lista de piezas y sale un dibujo; aquí no se calcula nada eléctrico.
 */
import type { Part } from '../town/circuit.ts';

/** Qué pieza del taller es cada cosa del esquema, para poder tocarla y leer qué es. */
const TALLER: Partial<Record<Part['kind'], string>> = { res: 'resistencia', fuse: 'fusible', diode: 'diodo', led: 'led', mosfet: 'mosfet', switch: 'rele', cap: 'electrolitico', ind: 'bobina', panel: 'celula', battery: 'celda', src: 'celda', reg: 'regulador' };
/** Y las que se reconocen por su nombre, no por cómo se resuelven. */
const MIA: Record<string, string> = { termistor: 'termistor', zener: 'zener', motor: 'motor', r: 'resistencia' };

const esc = (t: string) => t.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]!);
const num = (n: number, d = 2) => {
  const v = Math.abs(n) >= 100 ? Math.round(n) : Math.round(n * 10 ** d) / 10 ** d;
  return String(v).replace('.', ',');
};
/** Una pieza que todavía no se ha elegido no enseña un valor inventado. */
const NADA = '—';
const ohms = (r: number) => (!r || !Number.isFinite(r) ? NADA : r >= 1000 ? `${num(r / 1000, 1)} kΩ` : r >= 1 ? `${num(r, 1)} Ω` : `${num(r * 1000, 0)} mΩ`);
const amps = (i: number) => (!i ? NADA : i < 1 ? `${num(i * 1000, 0)} mA` : `${num(i, 1)} A`);

/** Cómo se llama cada pieza en el dibujo, y qué pone debajo. */
function label(p: Part): [string, string] {
  const name: Record<string, string> = { src: 'Fuente', battery: 'Batería', panel: 'Placa', res: 'Resistencia', load: 'Carga', wire: 'Cable', fuse: 'Fusible', switch: 'Interruptor', diode: 'Diodo', led: 'LED', mosfet: 'MOSFET', cap: 'Condensador', ind: 'Bobina', reg: 'Regulador' };
  const mine: Record<string, string> = { bomba: 'Bomba', taller: 'Taller', linea: 'Línea', luces: 'Luces', casa: 'Casa', calentador: 'Estufa', carga: 'Carga', sol: 'Placa', bat: 'Batería', bob: 'Bobina', rb: 'Su resistencia', fuga: 'Fuga', pulso: 'Sensor', alta: 'Arriba', baja: 'Abajo', empalme: 'Empalme', medidor: 'Multímetro', f: 'Fusible', s: 'Interruptor', m: 'MOSFET', c: 'Condensador', d: 'Diodo', r: 'Resistencia', nevera: 'Nevera', dentro: 'Por dentro', termistor: 'Termistor', zener: 'Zener', sonda: 'Sonda', altavoz: 'Altavoz', manta: 'Manta', motor: 'Motor', a: 'Primer tramo', b: 'Segundo tramo' };
  const top = mine[p.id] ?? (p.id.startsWith('luz') ? 'Lámpara' : name[p.kind] ?? p.kind);
  if (p.kind === 'src' || p.kind === 'battery') return [top, `${num(p.v ?? 0, 1)} V`];
  if (p.kind === 'panel') return [top, `${num(p.isc ?? 0, 1)} A · ${num(p.voc ?? 0, 1)} V`];
  if (p.kind === 'reg') return [top, p.name ?? `${num(p.v ?? 5, 1)} V`];
  if (p.kind === 'fuse') return [top, amps(p.imax ?? 0)];
  if (p.kind === 'load') return [top, p.w ? p.w < 1 ? `${num(p.w * 1000, 0)} mW` : `${num(p.w, 0)} W` : NADA];
  if (p.kind === 'cap') return [top, p.cap ? `${num(p.cap * 1e6, 2)} µF` : NADA];
  if (p.kind === 'ind') return [top, `${num((p.ind ?? 0) * 1000, 0)} mH`];
  if (p.kind === 'led' || p.kind === 'diode') return [top, `${num(p.vf ?? 0.7, 1)} V${p.imax ? ` · ${amps(p.imax)}` : ''}`];
  if (p.kind === 'mosfet') return [top, ohms(p.r ?? 0.02)];
  if (p.kind === 'switch') return [top, p.on === false ? 'abierto' : 'cerrado'];
  return [top, ohms(p.r ?? 0)];
}

/** Cada pieza con su símbolo de toda la vida, dibujada dentro de una caja de 40 × 22, de izquierda a derecha. */
function symbol(p: Part): string {
  const k = p.kind;
  if (k === 'res' || k === 'load' || k === 'wire') return '<path d="M0 11h7l2-6 4 12 4-12 4 12 4-12 2 6h9"/>';
  if (k === 'src' || k === 'battery') return '<path d="M0 11h12M12 3v16M18 6v10M18 11h22"/>';
  if (k === 'panel') return '<path d="M0 11h8M32 11h8"/><rect x="8" y="3" width="24" height="16"/><path d="M14 3l-4 16M20 3l-4 16M26 3l-4 16"/>';
  if (k === 'reg') return '<path d="M0 11h8M32 11h8M20 19v5"/><rect x="8" y="3" width="24" height="16"/>';
  if (k === 'fuse') return '<path d="M0 11h8M32 11h8M8 11h24"/><rect x="8" y="5" width="24" height="12"/>';
  if (k === 'switch' || k === 'mosfet') return `<path d="M0 11h12M28 11h12"/><circle cx="12" cy="11" r="1.6"/><circle cx="28" cy="11" r="1.6"/><path d="M12 11L${p.on === false ? '27 3' : '28 8'}"/>${k === 'mosfet' ? '<path d="M20 14v6"/>' : ''}`;
  if (k === 'diode' || k === 'led') return `<path d="M0 11h13M27 11h13"/><path d="M13 4v14l14-7z"/><path d="M27 4v14"/>${k === 'led' ? '<path d="M22 2l4-4M27 4l4-4"/>' : ''}`;
  if (k === 'cap') return '<path d="M0 11h17M23 11h17M17 3v16M23 3v16"/>';
  if (k === 'ind') return '<path d="M0 11h7M33 11h7"/><path d="M7 11a4 4 0 0 1 6.5 0a4 4 0 0 1 6.5 0a4 4 0 0 1 6.5 0a4 4 0 0 1 6.5 0" fill="none"/>';
  return '<path d="M0 11h40"/>';
}

const W = 96, PAD = 56;

/**
 * Dibuja el circuito. Se recorre desde el positivo de la fuente: lo que va seguido se pone en fila,
 * lo que cuelga hasta el negativo baja al carril de abajo, y lo que une dos puntos ya puestos se dibuja por debajo.
 * Sin `valores` solo dice cómo va conectado: lo que falta por medir no se regala.
 */
export function scheme(parts: Part[], valores = true): string {
  const src = parts.find((p) => p.kind === 'src' || p.kind === 'battery' || p.kind === 'panel');
  if (!src || parts.length < 2) return '';
  const rest = parts.filter((p) => p !== src);
  const x: Record<number, number> = { [src.a]: 1 };
  const cols: { p: Part; col: number }[] = [], down: { p: Part; col: number }[] = [], bridge: { p: Part; from: number; to: number }[] = [];
  const left = new Set(rest);
  let col = 1, node = src.a, guard = 0;

  while (left.size && guard++ < 24) {
    const here = [...left].filter((p) => p.a === node || p.b === node);
    if (!here.length) break;
    const toGround = here.filter((p) => (p.a === node ? p.b : p.a) === 0);
    const onward = here.filter((p) => (p.a === node ? p.b : p.a) !== 0);
    // Lo que cuelga de aquí hasta el negativo: baja en su propia columna.
    for (const p of toGround) { left.delete(p); down.push({ p, col: col + down.filter((q) => q.col >= col).length }); }
    if (!onward.length) break;
    const go = onward[0];
    left.delete(go);
    const next = go.a === node ? go.b : go.a;
    if (x[next] !== undefined) { bridge.push({ p: go, from: x[node], to: x[next] }); continue; }
    col = Math.max(col, ...down.map((q) => q.col)) + 1;
    cols.push({ p: go, col });
    x[next] = col;
    node = next;
  }
  // Lo que quede sin colocar une dos puntos que ya están: se dibuja por debajo.
  for (const p of left) { const a = x[p.a], b = x[p.b]; if (a !== undefined && b !== undefined) bridge.push({ p, from: a, to: b }); else if (a !== undefined || b !== undefined) { down.push({ p, col: (a ?? b)! }); } }

  const last = Math.max(1, ...cols.map((q) => q.col), ...down.map((q) => q.col));
  const wide = PAD * 2 + (last + 1) * W, tall = 170 + (bridge.length ? 60 + bridge.length * 30 : 0);
  const cx = (c: number) => PAD + c * W, top = 40, bot = top + 72;
  // Lo que va seguido se nombra por arriba y lo que va de pie por debajo, para que dos nombres no se pisen nunca.
  const box = (p: Part, px: number, py: number, turn: boolean, aside = false) => {
    const [a, v] = label(p), b = valores ? v : '';
    const tx = px + (aside ? 30 : 0);
    const ny = aside ? py - 4 : turn ? bot + 24 : py - 16;
    const vy = aside ? py + 14 : turn ? bot + 42 : py + 26;
    const pieza = MIA[p.id] ?? TALLER[p.kind];
    return `<g transform="translate(${px - 20},${py - 11})${turn ? ` rotate(${p.a === 0 ? -90 : 90},20,11)` : ''}" class="pz"${pieza ? ` data-a="pieza" data-v="${pieza}"` : ''}>${symbol(p)}</g>
<text x="${tx}" y="${ny}" class="nm" stroke="none" text-anchor="${aside ? 'start' : 'middle'}">${esc(a)}</text>
<text x="${tx}" y="${vy}" class="vl" stroke="none" text-anchor="${aside ? 'start' : 'middle'}">${esc(b)}</text>`;
  };

  // Si por una columna baja un puente, el nombre se aparta a un lado para no quedar debajo del cable.
  const legs = new Set(bridge.flatMap((q) => [q.from, q.to]));
  let g = `<path class="rail" d="M${cx(0)} ${top}h${cx(last) - cx(0)}M${cx(0)} ${bot}h${cx(last) - cx(0)}"/>`;
  // La fuente, de pie a la izquierda, entre los dos carriles.
  g += `<path class="rail" d="M${cx(0)} ${top}v${bot - top}"/>` + box(src, cx(0), (top + bot) / 2, true, legs.has(0));
  for (const { p, col: c } of cols) g += box(p, cx(c) - W / 2, top, false);
  for (const { p, col: c } of down) g += `<path class="rail" d="M${cx(c)} ${top}v${bot - top}"/>` + box(p, cx(c), (top + bot) / 2, true, legs.has(c));
  for (const [i, q] of bridge.entries()) {
    const y = bot + 86 + i * 30, a = cx(q.from), b = cx(q.to);
    g += `<path class="rail" d="M${a} ${bot}v${y - bot}h${b - a}V${bot}"/>` + box(q.p, (a + b) / 2, y, false);
  }
  // Se dibuja a un tamaño fijo y, si no cabe, el hueco se desliza: así la letra del esquema nunca se encoge.
  return `<div class="plano"><svg class="esquema" style="width:${Math.round(wide / 1.2)}px" viewBox="0 0 ${wide} ${tall}" role="img" aria-label="Esquema del circuito">${g}</svg></div>`;
}
