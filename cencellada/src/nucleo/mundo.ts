/**
 * El valle. Es siempre el mismo, porque se conduce de memoria: relieve, carreteras, sitios, árboles y señales.
 * Metros en x y z; la y es la altura. Para mover un sitio o una carretera se tocan `SITIOS`, `CRUCES` o `CARRETERAS`.
 */
import { entre01, fijo, mezcla, suave } from './azar.ts';

export type ClaveSitio = 'coop' | 'tienda' | 'casa' | 'ochoa' | 'molino' | 'aserradero' | 'ermita' | 'escuela' | 'refugio' | 'antena' | 'bunker' | 'puerto';
export type Sitio = { nombre: string; x: number; z: number; entrega: boolean };
export type Punto = { x: number; z: number };

export const SITIOS: Record<ClaveSitio, Sitio> = {
  coop: { nombre: 'La Cooperativa', x: 0, z: 0, entrega: false },
  tienda: { nombre: 'Casa Remedios', x: 118, z: 34, entrega: false },
  casa: { nombre: 'Tu casa', x: -128, z: 92, entrega: false },
  ochoa: { nombre: 'Casa Ochoa', x: -452, z: 118, entrega: true },
  molino: { nombre: 'El Molino', x: -318, z: -282, entrega: true },
  aserradero: { nombre: 'El Aserradero', x: 392, z: -262, entrega: true },
  ermita: { nombre: 'La Ermita', x: 436, z: 138, entrega: true },
  escuela: { nombre: 'La Escuela', x: 236, z: 372, entrega: true },
  refugio: { nombre: 'El Refugio', x: -196, z: 428, entrega: true },
  antena: { nombre: 'La Antena', x: 58, z: -456, entrega: true },
  bunker: { nombre: 'Puerta sin nombre', x: -486, z: -442, entrega: false },
  puerto: { nombre: 'El Puerto', x: 512, z: -486, entrega: false },
};
export const CLAVES = Object.keys(SITIOS) as ClaveSitio[];

const CRUCES: Record<string, Punto> = { norte: { x: -16, z: -196 }, este: { x: 262, z: 58 }, oeste: { x: -262, z: 66 }, sur: { x: 18, z: 452 } };
export const nudo = (k: string): Punto => SITIOS[k as ClaveSitio] ?? CRUCES[k];

/** De un nudo a otro, pasando por los puntos del medio. */
export const CARRETERAS: { de: string; a: string; por: [number, number][]; pista?: boolean }[] = [
  { de: 'casa', a: 'coop', por: [[-66, 34]] },
  { de: 'coop', a: 'tienda', por: [[58, 2]] },
  { de: 'tienda', a: 'este', por: [[188, 70]] },
  { de: 'este', a: 'ermita', por: [[322, 22], [384, 92]] },
  { de: 'este', a: 'escuela', por: [[296, 142], [246, 212], [288, 292]] },
  { de: 'escuela', a: 'sur', por: [[182, 432], [98, 428]] },
  { de: 'sur', a: 'refugio', por: [[-52, 478], [-124, 446]] },
  { de: 'refugio', a: 'casa', por: [[-236, 352], [-184, 262], [-196, 172]] },
  { de: 'casa', a: 'oeste', por: [[-194, 98]] },
  { de: 'oeste', a: 'ochoa', por: [[-322, 32], [-392, 96]] },
  { de: 'ochoa', a: 'molino', por: [[-492, 16], [-432, -82], [-448, -176], [-372, -222]] },
  { de: 'molino', a: 'norte', por: [[-246, -306], [-176, -232], [-96, -248]] },
  { de: 'coop', a: 'norte', por: [[-26, -62], [-22, -130]] },
  { de: 'norte', a: 'antena', por: [[52, -258], [2, -344], [40, -398]] },
  { de: 'norte', a: 'aserradero', por: [[82, -214], [176, -236], [262, -196], [324, -258]] },
  { de: 'aserradero', a: 'ermita', por: [[452, -188], [402, -96], [468, -22], [420, 58]] },
  { de: 'aserradero', a: 'puerto', por: [[424, -342], [368, -412], [446, -448]] },
  { de: 'molino', a: 'bunker', por: [[-352, -356], [-428, -372]], pista: true },
];

export const LAGO = { x: -26, z: 268, r: 104, y: 0 };
export const LADO = 1280, PASO = 5, N = LADO / PASO + 1, ANCHO = 3.6;

export type Tramo = { de: string; a: string; pista: boolean; largo: number; p: Punto[]; y: number[] };
export type Arbol = { x: number; z: number; y: number; r: number; alto: number; tipo: number };
export type Senal = { x: number; z: number; y: number; giro: number; textos: string[] };
export type Mundo = { alto: Float32Array; via: Float32Array; tramos: Tramo[]; arboles: Arbol[]; cubos: Map<number, Arbol[]>; postes: { x: number; z: number; y: number }[]; senales: Senal[]; edificios: Record<ClaveSitio, { x: number; z: number; y: number; giro: number }> };

function ruido(x: number, z: number, n: number): number {
  const i = Math.floor(x), j = Math.floor(z), u = suave(0, 1, x - i), v = suave(0, 1, z - j);
  return mezcla(mezcla(fijo(i, j, n), fijo(i + 1, j, n), u), mezcla(fijo(i, j + 1, n), fijo(i + 1, j + 1, n), u), v) * 2 - 1;
}
/** El relieve antes de abrir las carreteras: un cuenco con lomas. */
function monte(x: number, z: number, fino = 1): number {
  const r = Math.hypot(x, z), borde = Math.max(0, Math.max(Math.abs(x), Math.abs(z)) - 535);
  return 13 + ruido(x / 230, z / 230, 1) * 15 + fino * ruido(x / 74, z / 74, 2) * 5 + (r / 640) ** 2 * 17 + borde * borde * 0.007;
}

function curva(p: Punto[]): Punto[] {
  const q: Punto[] = [];
  for (let i = 0; i < p.length - 1; i++) {
    const a = p[Math.max(0, i - 1)], b = p[i], c = p[i + 1], d = p[Math.min(p.length - 1, i + 2)], n = Math.ceil(Math.hypot(c.x - b.x, c.z - b.z) / 4);
    for (let k = 0; k < n; k++) {
      const t = k / n, f = (a: number, b: number, c: number, d: number) => 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
      q.push({ x: f(a.x, b.x, c.x, d.x), z: f(a.z, b.z, c.z, d.z) });
    }
  }
  q.push(p[p.length - 1]);
  return q;
}

export function haceMundo(): Mundo {
  // Cada nudo tiene una sola altura, y cada carretera sube de una a otra sin pasar de una pendiente que se pueda subir con hielo.
  const altoNudo = (k: string) => monte(nudo(k).x, nudo(k).z, 0);
  const tramos: Tramo[] = CARRETERAS.map((c) => {
    const p = curva([nudo(c.de), ...c.por.map(([x, z]) => ({ x, z })), nudo(c.a)]), n = p.length;
    let y = p.map((q) => monte(q.x, q.z, 0.6));
    // Los cinco primeros puntos de cada punta van llanos: es el patio del sitio o el cruce.
    const punta = (i: number) => (i < 5 ? altoNudo(c.de) : i > n - 6 ? altoNudo(c.a) : null);
    for (let v = 0; v < 120; v++) y = y.map((h, i) => punta(i) ?? (y[i - 1] + h + y[i + 1]) / 3);
    let largo = 0;
    for (let i = 1; i < n; i++) largo += Math.hypot(p[i].x - p[i - 1].x, p[i].z - p[i - 1].z);
    return { de: c.de, a: c.a, pista: !!c.pista, largo, p, y };
  });

  const alto = new Float32Array(N * N), via = new Float32Array(N * N).fill(99), peso = new Float32Array(N * N), suma = new Float32Array(N * N);
  const allana = (x: number, z: number, y: number, llano: number) => {
    const i0 = Math.floor((x + LADO / 2 - 34 - llano) / PASO), i1 = Math.ceil((x + LADO / 2 + 34 + llano) / PASO), j0 = Math.floor((z + LADO / 2 - 34 - llano) / PASO), j1 = Math.ceil((z + LADO / 2 + 34 + llano) / PASO);
    for (let j = Math.max(0, j0); j <= Math.min(N - 1, j1); j++) for (let i = Math.max(0, i0); i <= Math.min(N - 1, i1); i++) {
      const d = Math.max(0, Math.hypot(i * PASO - LADO / 2 - x, j * PASO - LADO / 2 - z) - llano), k = j * N + i;
      if (d > 34) continue;
      const w = 1 / (0.6 + d * d * d * 0.05);
      suma[k] += y * w; peso[k] += w; via[k] = Math.min(via[k], d);
    }
  };
  for (const t of tramos) t.p.forEach((q, i) => allana(q.x, q.z, t.y[i], 0));
  for (const k of CLAVES) for (let v = 0; v < 6; v++) allana(SITIOS[k].x, SITIOS[k].z, altoNudo(k), 13);
  for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) {
    const k = j * N + i, x = i * PASO - LADO / 2, z = j * PASO - LADO / 2;
    let h = monte(x, z);
    if (peso[k]) h = mezcla(suma[k] / peso[k], h, suave(5, 32, via[k]));
    const l = Math.hypot(x - LAGO.x, z - LAGO.z);
    alto[k] = mezcla(LAGO.y, h, suave(LAGO.r, LAGO.r + 38, l));
  }

  const m: Mundo = { alto, via, tramos, arboles: [], cubos: new Map(), postes: [], senales: [], edificios: {} as Mundo['edificios'] };
  // Las carreteras se quedan con la altura del suelo ya hecho, para que la cinta de nieve pisada vaya pegada.
  for (const t of tramos) t.y = t.p.map((q) => altura(m, q.x, q.z));

  // Cada edificio se pone en el lado del patio más lejos de las carreteras, mirando al centro.
  const via1 = tramos.flatMap((t) => t.p);
  for (const k of CLAVES) {
    const c = SITIOS[k]; let mejor = -1;
    for (let i = 0; i < 48; i++) {
      const a = (i / 48) * Math.PI * 2, x = c.x + Math.sin(a) * 15.5, z = c.z + Math.cos(a) * 15.5;
      let d = 40;
      for (const q of via1) d = Math.min(d, Math.hypot(q.x - x, q.z - z));
      if (d > mejor) { mejor = d; m.edificios[k] = { x, z, y: altura(m, x, z), giro: a + Math.PI }; }
    }
    const e = m.edificios[k];
    planta(m, { x: e.x, z: e.z, y: e.y, r: 4.4, alto: 0, tipo: 2 });
  }

  for (let j = 0; j < 160; j++) for (let i = 0; i < 160; i++) {
    const x = (i + fijo(i, j, 7)) * 8 - LADO / 2, z = (j + fijo(i, j, 8)) * 8 - LADO / 2;
    if (Math.max(Math.abs(x), Math.abs(z)) > 610 || Math.hypot(x - LAGO.x, z - LAGO.z) < LAGO.r + 12) continue;
    const bosque = ruido(x / 95, z / 95, 5) * 0.5 + 0.42;
    if (fijo(i, j, 9) > bosque || lejosDeVia(m, x, z) < 8.5) continue;
    if (CLAVES.some((k) => Math.hypot(x - SITIOS[k].x, z - SITIOS[k].z) < 26)) continue;
    const a: Arbol = { x, z, y: altura(m, x, z), r: 0.5, alto: 5 + fijo(i, j, 10) * 7, tipo: fijo(i, j, 11) < 0.13 ? 1 : 0 };
    planta(m, a);
  }
  // Los postes reflectantes solo están en las carreteras. En la pista del búnker no hay ninguno.
  for (const t of tramos) if (!t.pista) for (let i = 4; i < t.p.length - 4; i += 6) {
    const a = t.p[i - 1], b = t.p[i + 1], l = Math.hypot(b.x - a.x, b.z - a.z) || 1, nx = -(b.z - a.z) / l, nz = (b.x - a.x) / l, lado = (i / 6) & 1 ? 1 : -1;
    const x = t.p[i].x + nx * lado * (ANCHO + 0.9), z = t.p[i].z + nz * lado * (ANCHO + 0.9);
    m.postes.push({ x, z, y: altura(m, x, z) });
  }
  // En cada cruce, a la salida de cada carretera, un cartel con lo que hay por ahí. Se lee al llegar.
  for (const k of [...CLAVES, ...Object.keys(CRUCES)]) {
    const salen = tramos.filter((t) => t.de === k || t.a === k);
    if (k === 'bunker' || salen.length < 2) continue;
    for (const t of salen) {
      if (t.pista) continue;
      const alDerecho = t.de === k, n = t.p.length, i = Math.min(7, n - 3), a = t.p[alDerecho ? i : n - 1 - i], b = t.p[alDerecho ? i + 1 : n - 2 - i], l = Math.hypot(b.x - a.x, b.z - a.z), dx = (b.x - a.x) / l, dz = (b.z - a.z) / l;
      const x = a.x - dz * (ANCHO + 2), z = a.z + dx * (ANCHO + 2), otro = alDerecho ? t.a : t.de;
      const textos = (SITIOS[otro as ClaveSitio] ? [otro] : tramos.filter((v) => v !== t && !v.pista && (v.de === otro || v.a === otro)).map((v) => (v.de === otro ? v.a : v.de))).map((c) => SITIOS[c as ClaveSitio]?.nombre).filter(Boolean).slice(0, 2);
      m.senales.push({ x, z, y: altura(m, x, z), giro: Math.atan2(-dx, -dz), textos });
    }
  }
  return m;
}

/** Algo contra lo que se choca. `tipo`: 0 pino, 1 árbol seco, 2 edificio (se dibuja aparte). */
function planta(m: Mundo, a: Arbol): void {
  m.arboles.push(a);
  const c = cubo(a.x, a.z);
  if (!m.cubos.has(c)) m.cubos.set(c, []);
  m.cubos.get(c)!.push(a);
}
const cubo = (x: number, z: number) => Math.floor((x + LADO) / 16) * 1000 + Math.floor((z + LADO) / 16);
export function arbolesCerca(m: Mundo, x: number, z: number): Arbol[] {
  const r: Arbol[] = [];
  for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) { const c = m.cubos.get(cubo(x + i * 16, z + j * 16)); if (c) r.push(...c); }
  return r;
}

function lee(q: Float32Array, x: number, z: number): number {
  const u = Math.min(N - 1.001, Math.max(0, (x + LADO / 2) / PASO)), v = Math.min(N - 1.001, Math.max(0, (z + LADO / 2) / PASO)), i = u | 0, j = v | 0, a = u - i, b = v - j, k = j * N + i;
  // Los mismos dos triángulos que se dibujan: así las ruedas pisan justo lo que se ve.
  return a + b < 1 ? q[k] + (q[k + 1] - q[k]) * a + (q[k + N] - q[k]) * b : q[k + N + 1] + (q[k + N] - q[k + N + 1]) * (1 - a) + (q[k + 1] - q[k + N + 1]) * (1 - b);
}
export const altura = (m: Mundo, x: number, z: number) => lee(m.alto, x, z);
export const lejosDeVia = (m: Mundo, x: number, z: number) => lee(m.via, x, z);
export const enLago = (x: number, z: number) => Math.hypot(x - LAGO.x, z - LAGO.z) < LAGO.r;

/** Dónde se pisa: nieve prensada, placa de hielo, hielo del lago o nieve honda. Las placas están siempre en los mismos sitios. */
export type Suelo = { agarre: number; freno: number; tipo: 'via' | 'placa' | 'lago' | 'honda' };
export function suelo(m: Mundo, x: number, z: number): Suelo {
  if (enLago(x, z)) return { agarre: 0.15, freno: 0.01, tipo: 'lago' };
  const d = lejosDeVia(m, x, z);
  if (d > ANCHO + 1.2) return { agarre: 0.31, freno: 0.075, tipo: 'honda' };
  return ruido(x / 46, z / 46, 21) > 0.46 ? { agarre: 0.24, freno: 0.014, tipo: 'placa' } : { agarre: 0.42, freno: 0.024, tipo: 'via' };
}
export const placa = (x: number, z: number) => entre01((ruido(x / 46, z / 46, 21) - 0.4) * 9);

/** El camino más corto entre dos nudos, como lista de puntos. Lo usan la paga de cada envío y el piloto de las pruebas. */
export function camino(m: Mundo, de: string, a: string): { largo: number; p: Punto[] } {
  const dist = new Map<string, number>([[de, 0]]), antes = new Map<string, Tramo>(), hechos = new Set<string>();
  for (;;) {
    let k = '', d = Infinity;
    for (const [q, v] of dist) if (!hechos.has(q) && v < d) { k = q; d = v; }
    if (!k || k === a) break;
    hechos.add(k);
    for (const t of m.tramos) if (t.de === k || t.a === k) { const o = t.de === k ? t.a : t.de; if (d + t.largo < (dist.get(o) ?? Infinity)) { dist.set(o, d + t.largo); antes.set(o, t); } }
  }
  const p: Punto[] = [];
  for (let k = a; k !== de;) { const t = antes.get(k)!, q = t.a === k ? t.p : [...t.p].reverse(); p.unshift(...q); k = t.a === k ? t.de : t.a; }
  return { largo: dist.get(a) ?? Infinity, p };
}
/** El sitio en el que se está, si se está en alguno. */
export const sitioEn = (x: number, z: number, r = 15): ClaveSitio | null => CLAVES.find((k) => Math.hypot(x - SITIOS[k].x, z - SITIOS[k].z) < r) ?? null;
/** El punto de carretera más cercano, para la pala. */
export function viaCerca(m: Mundo, x: number, z: number): Punto & { giro: number } {
  let r = { x: 0, z: 0, giro: 0 }, d = Infinity;
  for (const t of m.tramos) for (let i = 0; i < t.p.length - 1; i++) { const q = t.p[i], e = Math.hypot(q.x - x, q.z - z); if (e < d) { d = e; r = { x: q.x, z: q.z, giro: Math.atan2(t.p[i + 1].x - q.x, t.p[i + 1].z - q.z) }; } }
  return r;
}
