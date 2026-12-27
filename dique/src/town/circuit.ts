/**
 * El banco de pruebas eléctrico: resuelve un circuito de corriente continua y dice qué se quema y por qué, con números.
 * No hay magia ni atajos. Cada pieza tiene sus límites reales y, si se pasan, sale una avería con el valor medido y el del catálogo.
 * Nada de aquí mira la pantalla ni el reloj: entran piezas y cables, salen tensiones, corrientes, potencias y averías.
 */

/** Lo que puede haber en un circuito. `src` es una fuente cualquiera; `battery` y `panel` traen además su propia forma de dar corriente. */
export type Kind = 'src' | 'battery' | 'panel' | 'res' | 'load' | 'wire' | 'fuse' | 'switch' | 'diode' | 'led' | 'mosfet' | 'cap' | 'ind' | 'reg';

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
  /** Un regulador deja `v` voltios en `b` sacándolos de `a`. Con `eff` es conmutado y rinde eso; sin ella es lineal y quema lo que sobra. `drop` es lo que necesita de más en la entrada. */
  eff?: number;
  drop?: number;
  /** Lo que pone en la cápsula, para el dibujo. */
  name?: string;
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
  /** Lo que redondea la rodilla de la curva del panel, en voltios. Sale del número de células y de la temperatura. */
  nvt?: number;
  /** Un interruptor cerrado deja pasar; abierto, no. */
  on?: boolean;
  /** Capacidad en faradios y inductancia en henrios. En continua, un condensador no deja pasar y una bobina es un cable. */
  cap?: number;
  ind?: number;
  /** Lo que cuesta, para las pruebas que piden la solución más barata. */
  cost?: number;
}

/** Lo que pasa por una pieza: tensión entre sus extremos, corriente y potencia disipada. `t` es la temperatura de la unión, si la pieza se calienta. */
export interface Flow {
  v: number;
  i: number;
  p: number;
  t?: number;
  /** En una simulación en el tiempo, lo más alto que llegó a marcar: el pico de tensión y el de corriente. */
  vp?: number;
  ip?: number;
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

/**
 * La curva de un panel: da casi toda su corriente hasta cerca de la tensión de vacío, y ahí se dobla.
 * No es una recta ni un escalón, y por eso hay un punto donde da su máxima potencia y no está donde está la batería.
 */
export const panel = (voc: number, isc: number, v: number, nvt = 1.8) => Math.max(0, Math.min(isc, isc * (1 - Math.exp((v - voc) / nvt))));
/** El punto de máxima potencia de ese panel: la tensión a la que hay que trabajar y los vatios que salen de ahí. */
export function mppt(voc: number, isc: number, nvt = 1.8): { v: number; i: number; w: number } {
  let best = { v: 0, i: 0, w: 0 };
  for (let v = 0; v <= voc; v += voc / 400) { const i = panel(voc, isc, v, nvt), w = v * i; if (w > best.w) best = { v, i, w }; }
  return best;
}

/** Cobre: lo que vale un metro de un milímetro cuadrado, en ohmios. */
export const RHO = 0.0175;
/** Resistencia de una tirada de cable: ida y vuelta, de `m` metros y `mm2` de sección. */
export const cable = (m: number, mm2: number) => (RHO * m * 2) / mm2;
/** Un conductor nunca es perfecto, y una resistencia de cero amperios no existe: estos son los mínimos con los que se trabaja. */
const ON = 0.004, OFF = 1e9, GMIN = 1e-12;
/** Un paso de simulación en el tiempo: cuánto dura y qué llevaba cada condensador y cada bobina al empezarlo. */
export interface Step {
  dt: number;
  /** Por pieza: los voltios que tenía el condensador, o los amperios que llevaba la bobina. */
  was: Record<string, number>;
}

const res = (p: Part): number => {
  if (p.kind === 'load' || p.kind === 'res') return p.r ?? (p.vn && p.w ? (p.vn * p.vn) / p.w : 1);
  if (p.kind === 'switch' || p.kind === 'mosfet') return p.on === false ? OFF : p.r ?? ON;
  // Sin paso de tiempo, en reposo: el condensador no deja pasar y la bobina es un cable con su propia resistencia.
  if (p.kind === 'cap') return OFF;
  if (p.kind === 'ind') return p.r ?? ON;
  return p.r ?? ON;
};

/** Lo que hace un regulador con las tensiones que hay: lo que deja a la salida, lo que entrega y lo que pide a la entrada. */
function regula(p: Part, node: number[]): { set: number; out: number; in: number } {
  const vin = Math.max(0, node[p.a]), set = Math.max(0, Math.min(p.v ?? 5, vin - (p.drop ?? 2))), out = Math.max(0, (set - node[p.b]) / (p.r ?? 0.001));
  return { set, out, in: p.eff ? (node[p.b] * out) / (p.eff * Math.max(0.1, vin)) : out };
}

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
export function solve(parts: Part[], amb = 25, step?: Step): Run {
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
      if (p.kind === 'reg') {
        // Hacia la salida es una fuente; hacia la entrada, algo que pide la corriente que haga falta. En cada pasada se ajusta a lo que sale.
        const g = 1 / (p.r ?? 0.001), q = regula(p, node);
        link(p.b, 0, g); feed(p.b, 0, q.set * g); feed(0, p.a, pass ? q.in : 0);
        continue;
      }
      if (p.kind === 'panel') {
        // Un panel sigue su curva, que no es una recta: en cada pasada se cambia por la recta que la toca donde está, y así converge en unas pocas.
        // La recta se toma siempre dentro de la curva: fuera de ella la exponencial se dispara y el cálculo no vuelve.
        const voc = p.voc ?? 22, isc = p.isc ?? 5, nvt = p.nvt ?? 1.8, v = Math.max(0, Math.min(voc, node[p.a] - node[p.b]));
        const i0 = panel(voc, isc, v, nvt), g = Math.max(1e-6, (isc / nvt) * Math.exp((v - voc) / nvt));
        link(p.a, p.b, g);
        feed(p.a, p.b, i0 + g * v);
        continue;
      }
      if (step && (p.kind === 'cap' || p.kind === 'ind')) {
        // Un paso hacia atrás en el tiempo: el condensador es una fuente de lo que tenía con una resistencia dt/C, y la bobina, la corriente que llevaba con una conductancia dt/L.
        const was = step.was[p.id] ?? 0;
        if (p.kind === 'cap') { const g = (p.cap ?? 1e-6) / step.dt; link(p.a, p.b, g); feed(p.a, p.b, was * g); }
        else { const g = step.dt / (p.ind ?? 1e-3); link(p.a, p.b, g); feed(p.a, p.b, -was); }
        continue;
      }
      if ((p.kind === 'mosfet' || p.kind === 'switch') && p.on === false && p.vmax) {
        // Abierto, pero no infinito: pasada su tensión de ruptura, un MOSFET entra en avalancha y conduce. Es lo que lo mata cuando se corta una bobina sin diodo.
        const v = node[p.a] - node[p.b];
        if (Math.abs(v) > p.vmax) { const g = 1; link(p.a, p.b, g); feed(p.a, p.b, Math.sign(v) * p.vmax * g); continue; }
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
      else if (p.kind === 'reg') {
        // Lo que se queda dentro es lo que entra menos lo que sale, y eso es calor.
        const q = regula(p, node), calor = Math.max(0, node[p.a] * q.in - node[p.b] * q.out);
        flow[p.id] = { v, i: q.out, p: calor, ...(p.rth ? { t: amb + calor * p.rth } : {}) };
        continue;
      }
      else if (p.kind === 'panel') i = panel(p.voc ?? 22, p.isc ?? 5, Math.max(0, v), p.nvt);
      else if (p.kind === 'diode' || p.kind === 'led') i = v > (p.vf ?? 0.7) - 0.05 ? (v - (p.vf ?? 0.7)) / (p.r ?? 2) : 0;
      else if (step && p.kind === 'cap') i = ((v - (step.was[p.id] ?? 0)) * (p.cap ?? 1e-6)) / step.dt;
      else if (step && p.kind === 'ind') i = (step.was[p.id] ?? 0) + (v * step.dt) / (p.ind ?? 1e-3);
      else if ((p.kind === 'mosfet' || p.kind === 'switch') && p.on === false && p.vmax && Math.abs(v) >= p.vmax * 0.999) i = v - Math.sign(v) * p.vmax;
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
      const after = solve(parts.map((q) => (q.id === p.id ? { ...q, kind: 'switch' as const, on: false } : q)), amb, step);
      return { ...after, fault: [blown, ...after.fault], ok: false };
    }
  }

  for (const p of parts) {
    const f = flow[p.id], i = Math.abs(f.i);
    if ((p.kind === 'mosfet' || p.kind === 'switch') && p.on === false && p.vmax && Math.abs(f.v) >= p.vmax * 0.999) fault.push({ part: p.id, text: 'Al cortar, la tensión se dispara y entra en avalancha: así es como se muere', got: Math.abs(f.v), limit: p.vmax, unit: 'V', card: 'bobina', fatal: true });
    if (p.imax && i > p.imax * 1.001) fault.push({ part: p.id, text: p.kind === 'wire' ? 'Pasa más corriente de la que aguanta el cable: se calienta' : 'Pasa más corriente de la que aguanta', got: i, limit: p.imax, unit: 'A', card: p.kind === 'wire' ? 'cable' : 'potencia', fatal: true });
    if (p.pmax && Math.abs(f.p) > p.pmax * 1.001) fault.push({ part: p.id, text: 'Disipa más potencia de la que aguanta y se quema', got: Math.abs(f.p), limit: p.pmax, unit: 'W', card: 'potencia', fatal: true });
    if (p.vmax && Math.abs(f.v) > p.vmax * 1.001) fault.push({ part: p.id, text: 'Le llega más tensión de la que aguanta', got: Math.abs(f.v), limit: p.vmax, unit: 'V', card: 'ohm', fatal: true });
    if (p.tjmax && f.t && f.t > p.tjmax * 1.001) fault.push({ part: p.id, text: p.kind === 'reg' ? 'El chip pasa de su temperatura máxima: se corta para protegerse, vuelve, se corta otra vez, y así hasta que muere' : 'La unión pasa de su temperatura máxima: hace falta disipador', got: f.t, limit: p.tjmax, unit: '°C', card: 'termica', fatal: true });
  }
  return { node, flow, fault, ok: !fault.some((q) => q.fatal) };
}

/**
 * Lo mismo, paso a paso en el tiempo. `change` puede cambiar las piezas en un instante dado -abrir un interruptor, por ejemplo- y devuelve la lista nueva.
 * De cada pieza se guarda lo último que marcó y el pico al que llegó, y las averías se van juntando sin repetirse: lo que se quema en un instante, quemado queda.
 */
export function run(parts: Part[], dt: number, steps: number, amb = 25, change?: (t: number, l: Part[]) => Part[] | void): Run {
  const was: Record<string, number> = {}, peak: Record<string, { v: number; i: number }> = {}, fault: Fault[] = [];
  let list = parts, last: Run = solve(list, amb);
  for (const p of list) was[p.id] = p.kind === 'cap' ? 0 : p.kind === 'ind' ? 0 : 0;
  for (let k = 0; k < steps; k++) {
    const next = change?.(k * dt, list); if (next) list = next;
    last = solve(list, amb, { dt, was });
    for (const p of list) {
      const f = last.flow[p.id]; if (!f) continue;
      const q = (peak[p.id] ??= { v: 0, i: 0 });
      q.v = Math.max(q.v, Math.abs(f.v)); q.i = Math.max(q.i, Math.abs(f.i));
      if (p.kind === 'cap') was[p.id] = f.v; else if (p.kind === 'ind') was[p.id] = f.i;
    }
    for (const f of last.fault) if (!fault.some((o) => o.part === f.part && o.card === f.card)) fault.push(f);
  }
  const flow: Record<string, Flow> = {};
  for (const id of Object.keys(last.flow)) flow[id] = { ...last.flow[id], vp: peak[id]?.v ?? 0, ip: peak[id]?.i ?? 0 };
  return { node: last.node, flow, fault, ok: !fault.some((f) => f.fatal) };
}

/** La energía que gasta una pieza en unas horas, en vatios hora. */
export const energy = (r: Run, id: string, hours: number) => Math.abs(r.flow[id]?.p ?? 0) * hours;
