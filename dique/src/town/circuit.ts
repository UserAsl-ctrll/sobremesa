/**
 * El banco de pruebas eléctrico: resuelve un circuito de corriente continua y dice qué se quema y por qué, con números.
 * No hay magia ni atajos. Cada pieza tiene sus límites reales y, si se pasan, sale una avería con el valor medido y el del catálogo.
 * Nada de aquí mira la pantalla ni el reloj: entran piezas y cables, salen tensiones, corrientes, potencias y averías.
 */

/** Lo que puede haber en un circuito. `src` es una fuente cualquiera; `battery` y `panel` traen además su propia forma de dar corriente. */
export type Kind = 'src' | 'battery' | 'panel' | 'res' | 'load' | 'wire' | 'fuse' | 'switch' | 'diode' | 'led' | 'mosfet';

/** Una pieza entre dos nodos. La corriente que se calcula es la que va de `a` a `b`. */
export interface Part {
  id: string;
  kind: Kind;
  /** Nodos: el 0 es el negativo común, el de referencia. */
  a: number;
  b: number;
  /** Tensión en vacío de una fuente o una batería, en voltios. */
  v?: number;
  /** Resistencia propia en ohmios. En una fuente, la interna; en un cable, la del cobre; en un MOSFET abierto, su Rds(on). */
  r?: number;
  /** Una carga se describe por lo que consume a su tensión nominal: `w` vatios a `vn` voltios. */
  w?: number;
  vn?: number;
  /** Caída directa de un diodo o un LED, en voltios. */
  vf?: number;
  /** Lo que aguanta: amperios, vatios, voltios. */
  imax?: number;
  pmax?: number;
  vmax?: number;
  /** Cuánto se calienta por cada vatio que disipa (°C/W) y hasta dónde aguanta la unión (°C). */
  rth?: number;
  tjmax?: number;
  /** Corriente de cortocircuito y tensión en vacío de un panel solar, en amperios y voltios. */
  isc?: number;
  voc?: number;
  /** Un interruptor cerrado deja pasar; abierto, no. */
  on?: boolean;
  /** Lo que cuesta, para las pruebas que piden la solución más barata. */
  cost?: number;
}

/** Lo que pasa por una pieza: tensión entre sus extremos, corriente y potencia disipada. `t` es la temperatura de la unión, si la pieza se calienta. */
export interface Flow {
  v: number;
  i: number;
  p: number;
  t?: number;
}
/** Una avería, con el valor medido, el límite del catálogo y el concepto que explica por qué. */
export interface Fault {
  part: string;
  text: string;
  got: number;
  limit: number;
  unit: string;
  card: string;
  /** Si es cierto, el circuito no funciona: algo se ha roto o ha abierto el paso. */
  fatal: boolean;
}
export interface Run {
  /** Tensión de cada nodo respecto al negativo común, en voltios. */
  node: number[];
  flow: Record<string, Flow>;
  fault: Fault[];
  ok: boolean;
}

/** Cobre: lo que vale un metro de un milímetro cuadrado, en ohmios. */
export const RHO = 0.0175;
/** Resistencia de una tirada de cable: ida y vuelta, de `m` metros y `mm2` de sección. */
export const cable = (m: number, mm2: number) => (RHO * m * 2) / mm2;
/** Un conductor nunca es perfecto, y una resistencia de cero amperios no existe: estos son los mínimos con los que se trabaja. */
const ON = 0.004, OFF = 1e9, GMIN = 1e-12;

const res = (p: Part): number => {
  if (p.kind === 'load' || p.kind === 'res') return p.r ?? (p.vn && p.w ? (p.vn * p.vn) / p.w : 1);
  if (p.kind === 'switch' || p.kind === 'mosfet') return p.on === false ? OFF : p.r ?? ON;
  return p.r ?? ON;
};

/** Resuelve A·x = b por eliminación con pivote. Devuelve null si el sistema no tiene una sola solución. */
function gauss(A: number[][], b: number[]): number[] | null {
  const n = b.length;
  for (let k = 0; k < n; k++) {
    let top = k;
    for (let i = k + 1; i < n; i++) if (Math.abs(A[i][k]) > Math.abs(A[top][k])) top = i;
    if (Math.abs(A[top][k]) < 1e-14) return null;
    [A[k], A[top]] = [A[top], A[k]];
    [b[k], b[top]] = [b[top], b[k]];
    for (let i = k + 1; i < n; i++) {
      const f = A[i][k] / A[k][k];
      if (!f) continue;
      for (let j = k; j < n; j++) A[i][j] -= f * A[k][j];
      b[i] -= f * b[k];
    }
  }
  const x = new Array<number>(n).fill(0);
  for (let i = n - 1; i >= 0; i--) {
    let s = b[i];
    for (let j = i + 1; j < n; j++) s -= A[i][j] * x[j];
    x[i] = s / A[i][i];
  }
  return x;
}

/**
 * Resuelve el circuito. Las fuentes se tratan por su equivalente de corriente, así que su resistencia interna cuenta y la tensión cae al cargarlas,
 * igual que en una batería de verdad. Los diodos y los LED se encienden y se apagan hasta que todos están de acuerdo.
 * `amb` es la temperatura del aire, en grados.
 */
export function solve(parts: Part[], amb = 25): Run {
  const n = Math.max(0, ...parts.flatMap((p) => [p.a, p.b])) + 1;
  const open = new Set<string>();
  let node: number[] = new Array<number>(n).fill(0);

  for (let pass = 0; pass < 40; pass++) {
    const G = Array.from({ length: n - 1 }, () => new Array<number>(n - 1).fill(0)), I = new Array<number>(n - 1).fill(0);
    const put = (i: number, j: number, g: number) => { if (i > 0 && j > 0) G[i - 1][j - 1] += g; };
    const link = (a: number, b: number, g: number) => { put(a, a, g); put(b, b, g); put(a, b, -g); put(b, a, -g); };
    const feed = (a: number, b: number, i: number) => { if (a > 0) I[a - 1] += i; if (b > 0) I[b - 1] -= i; };
    for (let i = 1; i < n; i++) G[i - 1][i - 1] += GMIN;

    for (const p of parts) {
      if (open.has(p.id)) continue;
      if (p.kind === 'src' || p.kind === 'battery') { const g = 1 / (p.r ?? 0.05); link(p.a, p.b, g); feed(p.a, p.b, (p.v ?? 0) * g); continue; }
      if (p.kind === 'panel') {
        // Un panel da su corriente de cortocircuito mientras la tensión se lo permite; al llegar a la de vacío, deja de subir.
        const voc = p.voc ?? 22, isc = p.isc ?? 5, v = node[p.a] - node[p.b];
        if (v >= voc * 0.98) { const g = 1 / 0.2; link(p.a, p.b, g); feed(p.a, p.b, voc * g); } else feed(p.a, p.b, isc);
        continue;
      }
      if (p.kind === 'diode' || p.kind === 'led') {
        const vf = p.vf ?? 0.7, r = p.r ?? 2, v = node[p.a] - node[p.b];
        if (v > vf - 0.05) { const g = 1 / r; link(p.a, p.b, g); feed(p.a, p.b, vf * g); } else link(p.a, p.b, 1 / OFF);
        continue;
      }
      link(p.a, p.b, 1 / res(p));
    }

    const x = gauss(G, I);
    const next = [0, ...(x ?? new Array<number>(n - 1).fill(0))];
    const same = next.every((v, i) => Math.abs(v - node[i]) < 1e-6);
    node = next;
    if (same && pass > 0) break;
  }

  // Lo que ha salido, pieza a pieza.
  const flow: Record<string, Flow> = {}, fault: Fault[] = [];
  const read = () => {
    for (const p of parts) {
      const v = node[p.a] - node[p.b];
      let i = 0;
      if (open.has(p.id)) i = 0;
      else if (p.kind === 'src' || p.kind === 'battery') i = ((p.v ?? 0) - v) / (p.r ?? 0.05);
      else if (p.kind === 'panel') i = v >= (p.voc ?? 22) * 0.98 ? ((p.voc ?? 22) - v) / 0.2 : p.isc ?? 5;
      else if (p.kind === 'diode' || p.kind === 'led') i = v > (p.vf ?? 0.7) - 0.05 ? (v - (p.vf ?? 0.7)) / (p.r ?? 2) : 0;
      else i = v / res(p);
      const p_ = p.kind === 'src' || p.kind === 'battery' || p.kind === 'panel' ? v * i : Math.abs(v * i);
      flow[p.id] = { v, i, p: p_, ...(p.rth ? { t: amb + Math.abs(p_) * p.rth } : {}) };
    }
  };
  read();

  // Un fusible que se pasa abre el paso, y el circuito se vuelve a resolver sin él. Lo demás se quema y se queda como está.
  for (const p of parts) {
    if (p.kind !== 'fuse' || open.has(p.id) || !p.imax) continue;
    if (Math.abs(flow[p.id].i) > p.imax) {
      const blown = { part: p.id, text: 'El fusible se funde y corta el paso', got: Math.abs(flow[p.id].i), limit: p.imax, unit: 'A', card: 'fusible', fatal: true };
      const after = solve(parts.map((q) => (q.id === p.id ? { ...q, kind: 'switch' as const, on: false } : q)), amb);
      return { ...after, fault: [blown, ...after.fault], ok: false };
    }
  }

  for (const p of parts) {
    const f = flow[p.id], i = Math.abs(f.i);
    if (p.imax && i > p.imax * 1.001) fault.push({ part: p.id, text: p.kind === 'wire' ? 'Pasa más corriente de la que aguanta el cable: se calienta' : 'Pasa más corriente de la que aguanta', got: i, limit: p.imax, unit: 'A', card: p.kind === 'wire' ? 'cable' : 'potencia', fatal: true });
    if (p.pmax && Math.abs(f.p) > p.pmax * 1.001) fault.push({ part: p.id, text: 'Disipa más potencia de la que aguanta y se quema', got: Math.abs(f.p), limit: p.pmax, unit: 'W', card: 'potencia', fatal: true });
    if (p.vmax && Math.abs(f.v) > p.vmax * 1.001) fault.push({ part: p.id, text: 'Le llega más tensión de la que aguanta', got: Math.abs(f.v), limit: p.vmax, unit: 'V', card: 'ohm', fatal: true });
    if (p.tjmax && f.t && f.t > p.tjmax * 1.001) fault.push({ part: p.id, text: 'La unión pasa de su temperatura máxima: hace falta disipador', got: f.t, limit: p.tjmax, unit: '°C', card: 'termica', fatal: true });
  }
  return { node, flow, fault, ok: !fault.some((q) => q.fatal) };
}

/** La energía que gasta una pieza en unas horas, en vatios hora. */
export const energy = (r: Run, id: string, hours: number) => Math.abs(r.flow[id]?.p ?? 0) * hours;
