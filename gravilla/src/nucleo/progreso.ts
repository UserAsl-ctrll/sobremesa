/** Lo que se guarda: el dinero, el garaje, la temporada, las marcas y quién te la tiene jurada. */
import { CIRCUITOS, COCHES, COPAS, PAGA, PRECIO_PIEZA, PUNTOS, RIVALES, SORPRESAS, type Forma, type Pieza, type Prueba, type Sorpresa } from './datos.ts';
import type { Carrera, Tuyo } from './carrera.ts';
export type Marca = { vuelta?: number; oroV?: number; derrape?: number; oroD?: number; fantasma?: string };
export type Partida = { v: 1; dinero: number; garaje: Partial<Record<Forma, Record<Pieza, number>>>; uso: Forma; copa: number; prueba: number; tabla: Record<string, number>; trofeos: number[]; marcas: Record<string, Marca>; juradas: Record<string, number>; pulso: number; ayuda: boolean; corridas: number; ganadas: number };
export const nueva = (): Partida => ({ v: 1, dinero: 0, garaje: { panda: { motor: 0, ruedas: 0, nitro: 0 } }, uso: 'panda', copa: 0, prueba: 0, tabla: {}, trofeos: [], marcas: {}, juradas: {}, pulso: 0, ayuda: true, corridas: 0, ganadas: 0 });
export function abre(s: string | null | undefined): Partida { try { const o = JSON.parse(s ?? '') as Partida; if (o.v === 1 && o.garaje[o.uso]) return { ...nueva(), ...o }; } catch { /* no había, o no se entiende */ } return nueva(); }
export const tuyo = (g: Partida): Tuyo => ({ forma: g.uso, color: COCHES.find((c) => c.id === g.uso)!.color, piezas: g.garaje[g.uso]! });
export const nivel = (g: Partida, copa = g.copa): number => COPAS[copa].nivel + g.pulso;
/** Las copas abiertas: la primera y cada una que siga a un podio. */
export const abierta = (g: Partida, k: number): boolean => k === 0 || (g.trofeos[k - 1] ?? 9) <= 3;

export function compra(g: Partida, f: Forma): boolean { const c = COCHES.find((q) => q.id === f)!; if (g.garaje[f]) { g.uso = f; return true; } if (g.dinero < c.precio) return false; g.dinero -= c.precio; g.garaje[f] = { motor: 0, ruedas: 0, nitro: 0 }; g.uso = f; return true; }
export function mejora(g: Partida, p: Pieza): boolean { const q = g.garaje[g.uso]!, n = q[p]; if (n >= PRECIO_PIEZA.length || g.dinero < PRECIO_PIEZA[n]) return false; g.dinero -= PRECIO_PIEZA[n]; q[p]++; return true; }

/** Tiempo de oro de cada vuelta y puntos de oro de cada derrape. Los mide `npm run medir`. Plata y bronce salen de ahí. */
export const ORO: Record<string, [vuelta: number, derrape: number]> = { cantera: [15, 3200], cementera: [19.6, 3200], castanar: [18.6, 5500], aserradero: [23.6, 5000], faro: [18.6, 3700], dunas: [20.2, 2700], lago: [18.7, 6000], refugio: [26.9, 6500] };
export const medallaV = (id: string, s?: number): number => (s === undefined ? 0 : s <= ORO[id][0] ? 3 : s <= ORO[id][0] * 1.09 ? 2 : s <= ORO[id][0] * 1.22 ? 1 : 0);
export const medallaD = (id: string, p?: number): number => (p === undefined ? 0 : p >= ORO[id][1] ? 3 : p >= ORO[id][1] * 0.65 ? 2 : p >= ORO[id][1] * 0.35 ? 1 : 0);
export const METALES = ['Sin medalla', 'Bronce', 'Plata', 'Oro'], PREMIO_MEDALLA = [0, 60, 120, 250];

/** Una carrera al tuntún: circuito, tipo y una o dos sorpresas. */
export function loca(r: () => number): Prueba {
  const s = Object.keys(SORPRESAS) as Sorpresa[], saca = () => s.splice(Math.floor(r() * s.length), 1)[0], a = saca(); if (a === 'gigantes') s.splice(s.indexOf('enanos'), 1); if (a === 'enanos') s.splice(s.indexOf('gigantes'), 1);
  return { circuito: CIRCUITOS[Math.floor(r() * CIRCUITOS.length)].id, tipo: r() < 0.35 ? 'fuera' : 'carrera', vueltas: 3, sorpresas: r() < 0.5 ? [a] : [a, saca()] };
}

export type Cuenta = { lineas: [string, number][]; total: number; puntos: { id: string; nombre: string; gana: number; total: number }[]; copa?: { puesto: number; premio: number; nombre: string; abre?: string }; medalla?: number; record?: boolean; enfado?: string };
/** Cierra una carrera: paga, reparte puntos, ajusta a los rivales y apunta enfados. `temporada` es que contaba para la copa. */
export function cierra(g: Partida, k: Carrera, temporada: boolean, fantasma?: string): Cuenta {
  const tu = k.tu!, t = k.prueba.tipo, id = k.prueba.circuito, z: Cuenta = { lineas: [], total: 0, puntos: [] }, mas = (n: string, d: number) => { if (d > 0) z.lineas.push([n, Math.round(d)]); }, m = (g.marcas[id] ??= {});
  if (t === 'crono') { const s = tu.mejor; z.record = s > 0 && (m.vuelta === undefined || s < m.vuelta); const antes = medallaV(id, m.oroV), n = medallaV(id, s || undefined); z.medalla = n; if (z.record) { m.vuelta = s; if (fantasma) m.fantasma = fantasma; } if (n > antes) { m.oroV = s; mas(`${METALES[n]} a la vuelta rápida`, PREMIO_MEDALLA[n] - PREMIO_MEDALLA[antes]); } }
  else if (t === 'derrape') { const p = tu.puntos; z.record = p > (m.derrape ?? 0); const antes = medallaD(id, m.oroD), n = medallaD(id, p); z.medalla = n; if (z.record) m.derrape = p; if (n > antes) { m.oroD = p; mas(`${METALES[n]} de derrape`, PREMIO_MEDALLA[n] - PREMIO_MEDALLA[antes]); } }
  else {
    mas(tu.puesto === 1 ? 'Primer puesto' : `Puesto ${tu.puesto}`, PAGA[tu.puesto - 1] * (temporada ? 1 + g.copa * 0.35 : 0.7)); mas(`${tu.puntos} puntos de derrape`, Math.min(90, tu.puntos / 40)); mas(`${tu.conos} ${tu.conos === 1 ? 'cono volcado' : 'conos volcados'}`, tu.conos * 3); mas('Vuelo largo', tu.maxAire > 0.7 ? 15 : 0);
    g.corridas++; if (tu.puesto === 1) g.ganadas++;
    // Los rivales se ajustan a quien juega, poco a poco y sin pasarse.
    g.pulso = Math.max(-0.08, Math.min(0.07, g.pulso + (tu.puesto === 1 ? 0.012 : tu.puesto <= 3 ? 0 : -0.018)));
    if (tu.golpes >= 3) { const cerca = k.autos.filter((c) => !c.tu).sort((a, b) => Math.abs(a.puesto - tu.puesto) - Math.abs(b.puesto - tu.puesto))[0], n = (g.juradas[cerca.id] ?? 0) + (tu.golpes > 7 ? 2 : 1); g.juradas[cerca.id] = Math.min(3, n); if (n >= 2) z.enfado = RIVALES.find((r) => r.id === cerca.id)!.jurada; } else for (const r of RIVALES) if (g.juradas[r.id]) g.juradas[r.id]--;
    if (temporada) {
      const T = g.tabla; for (const c of k.orden) T[c.id] = (T[c.id] ?? 0) + PUNTOS[c.puesto - 1]; z.puntos = k.orden.map((c) => ({ id: c.id, nombre: c.nombre, gana: PUNTOS[c.puesto - 1], total: T[c.id] })).sort((a, b) => b.total - a.total || (a.id === 'tu' ? -1 : 1));
      if (++g.prueba >= COPAS[g.copa].pruebas.length) {
        const puesto = z.puntos.findIndex((q) => q.id === 'tu') + 1, c = COPAS[g.copa], premio = Math.round(c.premio * [1, 0.6, 0.4, 0, 0, 0][puesto - 1]), ya = g.trofeos[g.copa] ?? 9; z.copa = { puesto, premio, nombre: c.nombre }; if (puesto <= 3 && ya > 3 && COPAS[g.copa + 1]) z.copa.abre = COPAS[g.copa + 1].nombre; mas(`Premio de la ${c.nombre}`, premio);
        g.trofeos[g.copa] = Math.min(ya, puesto); if (puesto <= 3 && g.copa < COPAS.length - 1) g.copa++; g.prueba = 0; g.tabla = {};
      }
    }
  }
  z.total = z.lineas.reduce((a, l) => a + l[1], 0); g.dinero += z.total; return z;
}
export const reinicia = (g: Partida, copa: number): void => { g.copa = copa; g.prueba = 0; g.tabla = {}; };

/** El fantasma: por dónde fue tu mejor vuelta, cada seis pasos. */
export const guardaFantasma = (l: number[]): string => { let s = ''; for (const n of l) s += String.fromCharCode(Math.max(0, Math.min(0xd7ff, Math.round(n)))); return s; };
export const abreFantasma = (s: string): number[] => Array.from(s, (c) => c.charCodeAt(0));
