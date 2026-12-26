/**
 * El trabajo: días, dinero, envíos, gasolina, sueño, frío y lo que se compra. Sin pantallas ni 3D.
 * Los números que hacen el juego más fácil o más difícil están todos en `REGLAS`; después de tocarlos, `npm run turnos` dice cuánto se gana al día.
 */
import { entero, entre, entre01, fijo, tira, uno, type Azar } from './azar.ts';
import { CLASES, golpe, pon, quita, type Bulto, type Clase } from './carga.ts';
import { cocheEn, MEJORAS0, type Coche, type Mejoras } from './fisica.ts';
import { camino, CLAVES, SITIOS, viaCerca, type ClaveSitio, type Mundo } from './mundo.ts';
import { TEXTOS } from './textos.ts';

export const REGLAS = {
  empieza: 480, noche: 1200, cierraTienda: 1320, amanece: 1920,
  dinero: 45, deuda: 720, letra: 32,
  deposito: 32, litro: 1.7, gastoQuieta: 0.012, gasto: 0.15,
  pagaBase: 12, pagaMetro: 0.024, pagaKilo: 0.06, pagaNoche: 1.6, tarde: 0.5, roto: 0.35, perdido: 14,
  sueño: 1 / 1130, frio: 1 / 250, cafe: 0.24,
  grua: 28, rescate: 24, pescado: 11,
} as const;

export type Pedido = { id: number; destino: ClaveSitio; bultos: number; kg: number; paga: number; limite: number; noche: boolean; cogido: boolean; quedan: number; rotos: number };
export type Caido = { b: Bulto; x: number; z: number };
export type Fin = 'puerto' | 'relevo' | 'silencio' | 'embargo';
export type Cuentas = { envios: number; ganado: number; gastado: number; tarde: number; rotos: number };
export type Partida = {
  v: 1; semilla: number; azar: Azar; dia: number; hora: number; dinero: number; deuda: number; debes: number; gasolina: number;
  coche: Coche; carga: Bulto[]; muelle: Bulto[]; pedidos: Pedido[]; caidos: Caido[]; siguiente: number;
  sueño: number; frio: number; desvelo: number; cafes: number; lena: number; cebo: number; pescado: number;
  mejoras: Mejoras; emisora: number; codigo: number[]; oidas: boolean[]; paquetes: number; abierto: boolean; hoy: Cuentas; total: Cuentas; proximo: number; visto: string[]; fin: Fin | null;
};
export const cuentas0 = (): Cuentas => ({ envios: 0, ganado: 0, gastado: 0, tarde: 0, rotos: 0 });

export function nueva(m: Mundo, semilla: number): Partida {
  const azar = { s: semilla | 0 }, codigo = [entero(azar, 1, 9), entero(azar, 0, 9), entero(azar, 0, 9)];
  // La primera jornada empieza en el patio de la Cooperativa, mirando a la salida.
  const p: Partida = {
    v: 1, semilla, azar, dia: 1, hora: REGLAS.empieza, dinero: REGLAS.dinero, deuda: REGLAS.deuda, debes: 0, gasolina: 20,
    coche: cocheEn(0, 0, -1.1), carga: [], muelle: [], pedidos: [], caidos: [], siguiente: 1, sueño: 0.08, frio: 0.1, desvelo: 0, cafes: 1, lena: 1, cebo: 2, pescado: 0,
    mejoras: { ...MEJORAS0 }, emisora: 89.4, codigo, oidas: [false, false, false], paquetes: 0, abierto: false, hoy: cuentas0(), total: cuentas0(), proximo: 60, visto: [], fin: null,
  };
  ofrece(m, p, 4);
  return p;
}
/** Lo guardado, si se entiende. Una partida de otra versión o rota se descarta en vez de romper el juego. */
export function lee(x: string | null | undefined): Partida | null {
  try { const p = JSON.parse(x ?? 'null') as Partida | null; return p?.v === 1 && p.coche && Number.isFinite(p.coche.x) && Array.isArray(p.carga) ? p : null; } catch { return null; }
}

export const esNoche = (p: Partida) => p.hora >= REGLAS.noche;
export const reloj = (h: number) => `${String(Math.floor(h / 60) % 24).padStart(2, '0')}:${String(Math.floor(h) % 60).padStart(2, '0')}`;
export const nivel = (p: Partida) => Math.min(5, Math.floor(p.desvelo));
export const pisos = (p: Partida) => 2 + p.mejoras.laterales;

/** El tiempo que hace: tres tramos al día, sabidos desde que empieza la partida. Por eso la radio puede avisar y acertar. */
export type Clima = { niebla: number; nieve: number; viento: number };
export function clima(p: { semilla: number; dia: number }, hora: number): Clima {
  const t = Math.min(2, Math.max(0, Math.floor((hora - 480) / 360))), f = (n: number) => fijo(p.semilla, p.dia * 3 + t, n);
  if (p.dia === 1 && t < 2) return { niebla: 0.12 + t * 0.12, nieve: 0.2, viento: 0.2 };
  return { niebla: entre01(f(31) * 0.85 + (t === 2 ? 0.22 : 0)), nieve: entre01(f(32) * 1.3 - 0.35), viento: f(33) };
}

const DESTINOS = CLAVES.filter((k) => SITIOS[k].entrega);
function bulto(p: Partida, pedido: number, clase: Clase): Bulto {
  const [a, b] = CLASES[clase].kg;
  return { id: p.siguiente++, pedido, clase, kg: entero(p.azar, a, b), hueco: -1, piso: 0, daño: 0, suelta: 0 };
}
/** Pone envíos nuevos en el mostrador, sin repetir destino. */
export function ofrece(m: Mundo, p: Partida, cuantos: number): void {
  const libres = DESTINOS.filter((k) => !p.pedidos.some((q) => q.destino === k)), noche = esNoche(p);
  for (let i = 0; i < cuantos && libres.length; i++) {
    // El primer día, el primer envío es corto: se aprende yendo a la casa de al lado.
    const k = p.siguiente === 1 ? libres.splice(libres.indexOf('ochoa'), 1)[0] : libres.splice(Math.floor(tira(p.azar) * libres.length), 1)[0], id = p.siguiente++, n = p.dia === 1 && id === 1 ? 2 : entero(p.azar, 1, Math.min(4, 2 + (p.dia >> 1)));
    const b: Bulto[] = [];
    for (let j = 0; j < n; j++) b.push(bulto(p, id, uno(p.azar, ['carton', 'carton', 'madera', 'saco', p.dia > 1 ? 'fragil' : 'carton'] as const)));
    const kg = b.reduce((s, x) => s + x.kg, 0), largo = camino(m, 'coop', k).largo, fragil = b.filter((x) => x.clase === 'fragil').length;
    const paga = Math.round((REGLAS.pagaBase + largo * REGLAS.pagaMetro + kg * REGLAS.pagaKilo + fragil * 5) * (noche ? REGLAS.pagaNoche : 1));
    p.pedidos.push({ id, destino: k, bultos: n, kg, paga, limite: Math.round((p.hora + 130 + largo * 0.13 + entre(p.azar, 0, 150)) / 15) * 15, noche, cogido: false, quedan: n, rotos: 0 });
    p.muelle.push(...b);
  }
}
export const cogidos = (p: Partida) => p.pedidos.filter((q) => q.cogido);
export const enMuelle = (p: Partida) => p.muelle.filter((b) => p.pedidos.some((q) => q.id === b.pedido && q.cogido));
export const coge = (p: Partida, id: number) => { const q = p.pedidos.find((x) => x.id === id); if (q && !p.carga.some((b) => b.pedido === id)) q.cogido = !q.cogido; };
/** Del muelle a la caja. Cada bulto cuesta tres minutos. */
export function carga(p: Partida, b: Bulto, hueco: number): boolean {
  if (!pon(p.carga, b, hueco, pisos(p))) return false;
  p.muelle = p.muelle.filter((x) => x !== b); p.hora += 3;
  return true;
}
/** Vuelve a dejarlo en el suelo del muelle, si no tiene nada encima. */
export function descarga(p: Partida, hueco: number): Bulto | null {
  const b = p.carga.filter((x) => x.hueco === hueco).sort((a, c) => c.piso - a.piso)[0];
  if (!b || b.clase === 'raro') return null;
  quita(p.carga, b); b.hueco = -1; b.piso = 0; p.muelle.unshift(b); p.hora += 2;
  return b;
}

export const paraAqui = (p: Partida, k: ClaveSitio) => p.carga.filter((b) => p.pedidos.find((q) => q.id === b.pedido)?.destino === k);
export type Entrega = { bultos: number; paga: number; tarde: boolean; rotos: number; acaba: boolean };
/** Deja lo de este sitio. Se cobra al dejar el último bulto del envío; lo perdido en la nieve se descuenta. */
export function entrega(p: Partida, k: ClaveSitio): Entrega | null {
  const mios = paraAqui(p, k);
  if (!mios.length) return null;
  const r: Entrega = { bultos: mios.length, paga: 0, tarde: false, rotos: 0, acaba: false };
  for (const b of mios) { const q = p.pedidos.find((x) => x.id === b.pedido)!; q.quedan--; if (b.daño > 0.3) { q.rotos++; r.rotos++; } quita(p.carga, b); }
  p.hora += 2 * mios.length;
  for (const q of p.pedidos.filter((x) => x.destino === k && x.cogido && x.quedan === 0)) { r.acaba = true; if (p.hora > q.limite) r.tarde = true; r.paga += cobra(p, q); }
  return r;
}
function cobra(p: Partida, q: Pedido, perdidos = 0): number {
  const tarde = p.hora > q.limite, bien = q.bultos - perdidos, paga = Math.max(0, Math.round(q.paga * (tarde ? REGLAS.tarde : 1) * (bien / q.bultos) * (1 - REGLAS.roto * (q.rotos / q.bultos))) - perdidos * REGLAS.perdido);
  p.pedidos = p.pedidos.filter((x) => x !== q); p.muelle = p.muelle.filter((b) => b.pedido !== q.id);
  for (const c of [p.hoy, p.total]) { c.envios++; c.ganado += paga; if (tarde) c.tarde++; c.rotos += q.rotos; }
  p.dinero += paga;
  return paga;
}
/** Lo que se ha caído al camino se puede recoger parando al lado. */
export const cae = (p: Partida, b: Bulto, x: number, z: number) => { golpe([b], 2.5); b.daño = Math.min(1, b.daño + 0.15); b.suelta = 0; p.caidos.push({ b, x, z }); };
export function recoge(p: Partida, x: number, z: number): Bulto | null {
  const c = p.caidos.find((q) => Math.hypot(q.x - x, q.z - z) < 7);
  if (!c) return null;
  for (const piso of [0, 1, 2]) for (let h = 0; h < 6; h++) if (p.carga.filter((b) => b.hueco === h).length === piso && pon(p.carga, c.b, h, pisos(p))) { p.caidos = p.caidos.filter((q) => q !== c); p.hora += 6; return c.b; }
  return null;
}
/** Dar por perdido lo que falta de un envío, para poder cobrar el resto. */
export function cierra(p: Partida, id: number): number {
  const q = p.pedidos.find((x) => x.id === id);
  if (!q) return 0;
  p.carga.filter((b) => b.pedido === id).forEach((b) => quita(p.carga, b)); p.caidos = p.caidos.filter((c) => c.b.pedido !== id);
  const falta = q.quedan;
  if (falta === q.bultos) { p.pedidos = p.pedidos.filter((x) => x !== q); p.muelle = p.muelle.filter((b) => b.pedido !== id); p.dinero -= REGLAS.perdido; return -REGLAS.perdido; }
  return cobra(p, q, falta);
}

const gasta = (p: Partida, v: number) => { p.dinero -= v; p.hoy.gastado += v; p.total.gastado += v; };
export function reposta(p: Partida, litros: number): number {
  const l = Math.min(litros, REGLAS.deposito - p.gasolina, Math.max(0, p.dinero) / REGLAS.litro);
  p.gasolina += l; gasta(p, Math.round(l * REGLAS.litro)); p.hora += 3;
  return l;
}
export type Cosa = 'cafe' | 'lena' | 'cebo';
export const COSAS: Record<Cosa, { nombre: string; precio: number; para: string }> = {
  cafe: { nombre: 'Termo de café', precio: 4, para: 'Quita sueño y un poco de frío.' },
  lena: { nombre: 'Haz de leña', precio: 5, para: 'Para encender fuego en el Refugio.' },
  cebo: { nombre: 'Cebo', precio: 2, para: 'Para pescar en el lago.' },
};
export function compra(p: Partida, k: Cosa): boolean {
  if (p.dinero < COSAS[k].precio) return false;
  gasta(p, COSAS[k].precio);
  if (k === 'cafe') p.cafes++; else if (k === 'lena') p.lena++; else p.cebo++;
  return true;
}
export const TALLER: Record<keyof Mejoras, { nombre: string; precios: number[]; para: string }> = {
  clavos: { nombre: 'Ruedas de clavos', precios: [70, 150], para: 'Agarran más en el hielo.' },
  cinchas: { nombre: 'Cinchas', precios: [45], para: 'La carga aguanta curvas más fuertes.' },
  laterales: { nombre: 'Laterales altos', precios: [90], para: 'Cabe un tercer piso. Y el peso sube.' },
  faros: { nombre: 'Faros antiniebla', precios: [60], para: 'Alumbran más lejos.' },
  calor: { nombre: 'Calefacción', precios: [55], para: 'De noche te enfrías la mitad.' },
  traccion: { nombre: 'Tracción delantera', precios: [190], para: 'Empujan las cuatro ruedas.' },
};
export function mejora(p: Partida, k: keyof Mejoras): boolean {
  const v = TALLER[k].precios[p.mejoras[k]];
  if (v === undefined || p.dinero < v) return false;
  gasta(p, v); p.mejoras[k]++; p.hora += 20;
  return true;
}
export function paga(p: Partida, v: number): number { const q = Math.min(v, p.deuda, Math.max(0, p.dinero)); p.dinero -= q; p.deuda -= q; return q; }
export function vendePescado(p: Partida): number { const v = Math.round(p.pescado * REGLAS.pescado); p.dinero += v; p.hoy.ganado += v; p.total.ganado += v; p.pescado = 0; return v; }
export function bebe(p: Partida): boolean { if (!p.cafes) return false; p.cafes--; p.sueño = Math.max(0, p.sueño - REGLAS.cafe); p.frio = Math.max(0, p.frio - 0.15); return true; }
export function fuego(p: Partida): boolean { if (!p.lena) return false; p.lena--; p.frio = 0; p.sueño = Math.max(0, p.sueño - 0.08); p.hora += 30; return true; }

/** Un rato al volante. `min` son minutos del reloj del juego: uno por segundo. */
export function pasa(p: Partida, min: number, esfuerzo: number): 'cae' | 'dia' | null {
  p.hora += min;
  p.gasolina = Math.max(0, p.gasolina - (REGLAS.gastoQuieta + esfuerzo * REGLAS.gasto) * min);
  p.sueño = Math.min(1, p.sueño + REGLAS.sueño * min);
  const c = clima(p, p.hora);
  p.frio = entre01(p.frio + (esNoche(p) ? REGLAS.frio * (0.8 + c.nieve * 0.5) * (p.mejoras.calor ? 0.5 : 1) : -0.004) * min);
  if (esNoche(p)) p.desvelo += min / 130;
  if (p.sueño >= 1 || p.frio >= 1) return 'cae';
  return p.hora >= REGLAS.amanece ? 'dia' : null;
}
/** Se acaba el día: se paga la letra y salen envíos nuevos. Dos letras sin pagar y se llevan la furgoneta. */
export function acuesta(m: Mundo, p: Partida, durmiendo = true): { cuentas: Cuentas; letra: boolean } {
  const cuentas = p.hoy, letra = p.dinero >= REGLAS.letra;
  if (p.deuda > 0) { if (letra) { p.dinero -= REGLAS.letra; p.deuda = Math.max(0, p.deuda - REGLAS.letra); p.debes = 0; } else p.debes++; }
  if (p.debes >= 2) p.fin = 'embargo';
  // Los envíos cogidos siguen; los que nadie quiso se los lleva otro, si es que hay otro.
  const siguen = new Set(cogidos(p).map((q) => q.id));
  p.pedidos = p.pedidos.filter((q) => siguen.has(q.id)); p.muelle = p.muelle.filter((b) => siguen.has(b.pedido));
  p.pedidos.forEach((q) => { q.limite -= 1440; });
  p.dia++; p.hora = REGLAS.empieza; p.hoy = cuentas0();
  if (durmiendo) { p.sueño = 0.05; p.frio = 0.05; }
  ofrece(m, p, Math.min(6, 3 + (p.dia >> 1)));
  return { cuentas, letra: letra || p.deuda === 0 };
}
/** Te duermes o te hielas al volante. Pasan cuatro horas y te despiertas en otra parte. */
export function desmayo(m: Mundo, p: Partida): ClaveSitio {
  const k = uno(p.azar, ['molino', 'ermita', 'escuela', 'antena'] as const), v = viaCerca(m, SITIOS[k].x + 30, SITIOS[k].z + 10);
  p.coche = cocheEn(v.x, v.z, v.giro); p.hora += 240; p.sueño = 0.45; p.frio = 0.4; p.desvelo += 0.8;
  if (p.carga.length < 6) paqueteRaro(p);
  return k;
}
/** Un paquete que nadie ha cargado. */
export function paqueteRaro(p: Partida): boolean {
  if (p.paquetes >= TEXTOS.paquetes.length || p.carga.some((b) => b.clase === 'raro')) return false;
  const b = bulto(p, 0, 'raro');
  for (let h = 5; h >= 0; h--) if (pon(p.carga, b, h, pisos(p))) return true;
  return false;
}
export function abrePaquete(p: Partida): string | null {
  const b = p.carga.find((x) => x.clase === 'raro');
  if (!b) return null;
  quita(p.carga, b);
  return TEXTOS.paquetes[p.paquetes++];
}
export function pala(m: Mundo, p: Partida): void { const v = viaCerca(m, p.coche.x, p.coche.z); p.coche = cocheEn(v.x, v.z, v.giro); p.hora += REGLAS.rescate; p.sueño = Math.min(0.98, p.sueño + 0.05); }
export function garrafa(p: Partida): void { p.gasolina += 7; gasta(p, REGLAS.grua); p.hora += 45; }
