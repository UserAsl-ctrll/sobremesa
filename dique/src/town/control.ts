/**
 * Lazos cerrados: un PID de verdad contra algo que tarda en responder.
 * Con su paso de decisión, sus límites de mando, su anti-windup y el retardo del sensor, que es lo que hace que ganar más no sea siempre mejor.
 * Devuelve la curva y las cuatro medidas con las que se juzga un control: cuánto tarda, cuánto se pasa, con cuánto error se queda y si acaba bailando.
 */
export interface Gains {
  kp: number;
  ki: number;
  kd: number;
}
export interface Loop {
  /** Lo que se quiere y el margen que se admite alrededor. */
  set: number;
  band: number;
  /** Cada cuánto decide el mando y cuánto dura la prueba, en segundos. */
  dt: number;
  secs: number;
  /** Entre qué y qué puede mandar, normalmente de 0 a 1. */
  min: number;
  max: number;
  /** Lo que tarda el sensor en enterarse, en segundos: lo que mide el PID es lo que pasaba hace un rato. */
  lag: number;
  /** De dónde se parte. */
  start: number;
  /** Lazos que solo saben bajar: una bomba de corrector baja el pH, y no hay nada que lo suba. Entonces el error se mide al revés. */
  reverse?: boolean;
  /** La planta: con lo que manda el PID, devuelve cuánto cambia por segundo. */
  rate: (y: number, u: number) => number;
}
export interface Control {
  /** Lo que se pedía y el margen, para poder dibujarlo al lado de la curva. */
  set: number;
  band: number;
  /** La curva, aligerada para poder dibujarla. */
  t: number[];
  y: number[];
  u: number[];
  /** Segundos hasta quedarse dentro del margen para no volver a salirse. Infinito si no llega. */
  settle: number;
  /** Lo que se pasa por encima de lo pedido, en unidades de lo que se mide. */
  over: number;
  /** Lo que le falta al final, en esas mismas unidades. */
  err: number;
  /** Lo que sube y baja en el último tramo: si esto es grande, el lazo está bailando. */
  swing: number;
  /** Si el mando se ha pasado la mitad del tiempo pegado a su tope. */
  flat: boolean;
}

/** Cuántos puntos de la curva se guardan para dibujarla. */
const DRAW = 140;

export function control(l: Loop, g: Gains): Control {
  const n = Math.max(1, Math.round(l.secs / l.dt)), lag = Math.max(0, Math.round(l.lag / l.dt));
  const hist: number[] = new Array(lag + 1).fill(l.start);
  let y = l.start, acc = 0, was = l.start, top = 0, full = 0;
  const t: number[] = [], ys: number[] = [], us: number[] = [], all: number[] = [];
  const every = Math.max(1, Math.floor(n / DRAW));

  for (let k = 0; k < n; k++) {
    // El PID solo ve lo que el sensor le deja ver, que es de hace `lag` segundos.
    const seen = hist[hist.length - 1 - lag] ?? l.start;
    const e = l.reverse ? seen - l.set : l.set - seen;
    const d = -g.kd * ((seen - was) / l.dt);
    let u = g.kp * e + g.ki * acc + d;
    const capped = Math.max(l.min, Math.min(l.max, u));
    // Anti-windup: mientras el mando esté pegado al tope, la integral no sigue creciendo hacia ese lado.
    if (capped === u || e * (u - capped) < 0) acc += e * l.dt;
    u = capped;
    if (u >= l.max - 1e-9 || u <= l.min + 1e-9) full++;
    was = seen;

    y += l.rate(y, u) * l.dt;
    hist.push(y);
    if (hist.length > lag + 2) hist.shift();
    all.push(y);
    if (k % every === 0) { t.push(k * l.dt); ys.push(y); us.push(u); }
    top = Math.max(top, l.reverse ? l.set - y : y - l.set);
  }

  // Cuándo se queda dentro para no volver a salir.
  let settle = Infinity;
  for (let k = all.length - 1; k >= 0; k--) { if (Math.abs(all[k] - l.set) > l.band) { settle = k < all.length - 1 ? (k + 1) * l.dt : Infinity; break; } if (!k) settle = 0; }
  const tail = all.slice(Math.floor(all.length * 0.8));
  const mean = tail.reduce((a, b) => a + b, 0) / Math.max(1, tail.length);
  return { set: l.set, band: l.band, t, y: ys, u: us, settle, over: Math.max(0, top), err: Math.abs(mean - l.set), swing: Math.max(...tail) - Math.min(...tail), flat: full > n * 0.5 };
}

// ---------------------------------------------------------------- Las plantas que hay en el valle
/**
 * Un recinto que se calienta: toda la masa de dentro junta (julios por grado), lo que se escapa por fuera (vatios por grado)
 * y una estufa que da como mucho `watts`. El mando va de 0 a 1.
 */
export const warm = (mass: number, leak: number, watts: number, out: number) => (y: number, u: number) => (u * watts - (y - out) * leak) / mass;
/**
 * Corregir el pH de un depósito: cada chorro de corrector baja el pH, y el agua tiene tampón, así que cuanto más lejos del neutro, más cuesta moverlo.
 * El mando va de 0 a 1 y es lo que abre la bomba dosificadora.
 */
export const dose = (litres: number, strength: number, drift: number) => (y: number, u: number) => (-u * strength) / litres / (1 + Math.abs(y - 7) * 0.35) + drift;
