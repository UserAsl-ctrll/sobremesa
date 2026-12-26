/**
 * Cómo se mueve la furgoneta. Tracción trasera, sin ayudas. Dos ejes con su peso, que cambia con la carga, la cuesta, el gas y el freno;
 * cada eje agarra lo que da su peso, a repartir entre empujar y girar. Paso fijo: con los mismos mandos sale siempre lo mismo.
 */
import { tope } from './azar.ts';
import { golpe, reparto, sacude, type Bulto } from './carga.ts';
import { altura, arbolesCerca, suelo, type Mundo, type Suelo } from './mundo.ts';

export const PASO_FIJO = 1 / 120, BATALLA = 1.9, VIA = 1.3, G = 9.81;
export type Coche = { x: number; z: number; giro: number; u: number; v: number; w: number; volante: number; ladeo: number; ladeoV: number; cabeceo: number; cabeceoV: number; rueda: number };
export type Mandos = { volante: number; gas: number; freno: number; mano: boolean };
export type Mejoras = { clavos: number; traccion: number; laterales: number; cinchas: number; faros: number; calor: number };
export type Paso = { suelo: Suelo; patina: number; deriva: number; ges: number; choque: number; caen: Bulto[]; esfuerzo: number };

export const cocheEn = (x: number, z: number, giro: number): Coche => ({ x, z, giro, u: 0, v: 0, w: 0, volante: 0, ladeo: 0, ladeoV: 0, cabeceo: 0, cabeceoV: 0, rueda: 0 });
export const MEJORAS0: Mejoras = { clavos: 0, traccion: 0, laterales: 0, cinchas: 0, faros: 0, calor: 0 };

/** Con la furgoneta parada en llano se queda parada: no resbala sola. */
export function avanza(m: Mundo, c: Coche, k: Mandos, carga: Bulto[], mej: Mejoras, dt = PASO_FIJO): Paso {
  const r = reparto(carga), s = suelo(m, c.x, c.z), agarre = s.agarre + mej.clavos * (s.tipo === 'honda' ? 0.03 : 0.07), sen = Math.sin(c.giro), cos = Math.cos(c.giro);
  // Cuesta, delante-detrás y de lado.
  const e = 1.2, sx = (altura(m, c.x + e, c.z) - altura(m, c.x - e, c.z)) / (2 * e), sz = (altura(m, c.x, c.z + e) - altura(m, c.x, c.z - e)) / (2 * e), sube = sx * sen + sz * cos, lado = sx * cos - sz * sen;

  const rapidez = Math.abs(c.u), contra = Math.sign(k.volante) !== Math.sign(c.w) && Math.abs(c.v) > 0.8,
    // A más velocidad, menos giro de ruedas; en un derrape, al contravolantear, vuelve a haber casi todo.
    tuerce = contra ? 0.5 : Math.min(0.56, 0.055 + 13 / Math.max(1, rapidez * rapidez));
  c.volante += tope(k.volante * tuerce - c.volante, -2.4 * dt, 2.4 * dt);

  // Freno y marcha atrás van en el mismo pedal: parado, el freno la lleva hacia atrás.
  const atras = k.freno > 0.05 && k.gas < 0.05 && c.u < 0.4, potencia = 25000;
  let motor = atras ? -k.freno * 1500 : k.gas * Math.min(3300, potencia / Math.max(2, rapidez));
  if (c.u < -5 && atras) motor = 0;
  const frena = atras ? 0 : k.freno;

  // Peso en cada eje. El reparto estático sale de dónde está la carga; al acelerar pasa detrás, y al frenar o bajar, delante.
  const a = BATALLA / 2 - r.z, b = BATALLA / 2 + r.z, P = r.kg * G, pasa = tope(((motor - frena * P * agarre) / P + sube) * r.alto / BATALLA, -0.3, 0.3);
  const Nd = P * tope(b / BATALLA - pasa, 0.1, 0.95), Nt = P - Nd;
  // Con el peso alto, al girar carga unas ruedas y descarga otras, y el conjunto agarra menos.
  const vuelca = tope(Math.abs(c.u * c.w) / G * r.alto / (VIA / 2), 0, 1), queda = 1 - 0.28 * vuelca * vuelca - Math.abs(r.x) * 0.25;
  // Va de morro antes que de culo: avisa. El culo se va con el gas a fondo, con el freno de mano o con peso atrás.
  const topeD = Nd * agarre * queda * 0.9, topeT = Nt * agarre * queda * 1.1;

  const delante = mej.traccion ? 0.42 : 0;
  let Fd = motor * delante, Ft = motor * (1 - delante);
  const signo = Math.sign(c.u) * Math.min(1, rapidez * 2);
  Fd -= signo * frena * topeD * 0.92; Ft -= signo * frena * topeT * 0.8;
  if (k.mano) Ft = -signo * topeT * 0.75;
  const pideT = Math.abs(Ft) / Math.max(1, topeT);
  Fd = tope(Fd, -topeD, topeD); Ft = tope(Ft, -topeT, topeT);

  // De lado: cada eje empuja según lo que resbala, y nunca más de lo que haría falta para pararlo en este paso.
  const vd = c.v + a * c.w, vt = c.v - b * c.w, base = Math.max(1.6, rapidez);
  const lat = (v: number, ang: number, N: number, largo: number, usado: number) => {
    const cabe = Math.sqrt(Math.max(0, largo * largo - 0.6 * usado * usado)), q = Math.max(cabe, largo * 0.18), f = -q * Math.tanh((ang * N * 5.2) / Math.max(1, largo)), max = (N / G) * Math.abs(v) / dt * 0.35;
    return tope(f, -max, max);
  };
  const angD = Math.atan2(vd, base) - c.volante * Math.sign(c.u || 1), deslizaD = vd - Math.tan(c.volante) * c.u;
  const Ld = lat(deslizaD, angD, Nd, topeD, Fd), Lt = lat(vt, Math.atan2(vt, base), Nt, k.mano ? topeT * 0.42 : topeT, k.mano ? 0 : Ft);

  // Lo que frena sola: rodadura (mucho en la nieve honda), aire y la cuesta.
  const roza = (s.freno * P + 0.62 * c.u * c.u + 26 * rapidez) * signo, cd = Math.cos(c.volante), sd = Math.sin(c.volante);
  let ax = (Fd * cd - Ld * sd + Ft - roza) / r.kg - G * sube, ay = (Ld * cd + Fd * sd + Lt) / r.kg - G * lado;
  const quieta = rapidez < 0.25 && Math.abs(motor) < 30 && Math.hypot(sube, lado) < agarre;
  if (quieta) { c.u *= 1 - 8 * dt; c.v *= 1 - 8 * dt; c.w *= 1 - 8 * dt; ax = 0; ay = 0; }
  const w1 = (a * (Ld * cd + Fd * sd) - b * Lt) / r.giro;
  if (!quieta) { c.w += w1 * dt; c.u += (ax + c.v * c.w) * dt; c.v += (ay - c.u * c.w) * dt; }
  c.w *= 1 - 1.1 * dt;
  c.giro += c.w * dt;
  c.x += (sen * c.u + cos * c.v) * dt;
  c.z += (cos * c.u - sen * c.v) * dt;
  c.rueda += (c.u + (pideT > 1 && !k.mano ? Math.sign(motor) * (pideT - 1) * 9 : k.mano ? -c.u : 0)) * dt / 0.29;

  // La caja se ladea y cabecea sobre los muelles. Cuanto más alto y pesado, más, y más tarda en volver.
  const gl = ay / G + lado, inercia = r.kg * (0.34 + r.alto * r.alto * 0.55), muelle = 21000;
  c.ladeoV += ((gl * P * r.alto * 0.62 - r.x * P * 0.7 - (muelle - P * r.alto * 0.6) * c.ladeo) / inercia - 5.2 * (TARA_REF / r.kg) * c.ladeoV) * dt;
  c.ladeo = tope(c.ladeo + c.ladeoV * dt, -0.32, 0.32);
  const cae = (Nt / P - 0.44) * 0.16;
  c.cabeceoV += (-(c.cabeceo - ax * 0.012 - cae) * 62 - 9 * c.cabeceoV) * dt;
  c.cabeceo += c.cabeceoV * dt;

  // Árboles y el borde del valle.
  let choque = 0;
  for (const t of arbolesCerca(m, c.x, c.z)) {
    const dx = c.x - t.x, dz = c.z - t.z, d = Math.hypot(dx, dz), R = t.r + 0.95;
    if (d >= R || d < 1e-4) continue;
    const nx = dx / d, nz = dz / d, vx = sen * c.u + cos * c.v, vz = cos * c.u - sen * c.v, vn = vx * nx + vz * nz;
    c.x = t.x + nx * R; c.z = t.z + nz * R;
    if (vn < 0) { const q = -1.25 * vn, wx = vx + nx * q, wz = vz + nz * q; c.u = (wx * sen + wz * cos) * 0.75; c.v = (wx * cos - wz * sen) * 0.75; c.w *= 0.5; choque = Math.max(choque, -vn); }
  }
  const l = Math.hypot(c.x, c.z);
  if (l > 760 || Math.abs(c.x) > 632 || Math.abs(c.z) > 632) { c.x = tope(c.x, -632, 632); c.z = tope(c.z, -632, 632); c.u *= 0.9; c.v *= 0.9; }
  if (choque > 1.2) golpe(carga, choque);
  const caen = sacude(carga, gl + c.ladeo * 0.5, !!mej.cinchas, dt);
  return { suelo: s, patina: tope(pideT - 1, 0, 2) * (motor || k.mano ? 1 : 0), deriva: rapidez > 1.5 ? Math.atan2(-c.v, rapidez) : 0, ges: gl, choque, caen, esfuerzo: Math.abs(motor) / 3300 };
}
const TARA_REF = 760;
