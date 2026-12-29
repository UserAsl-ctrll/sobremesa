/** Mide con quien conduce bien: su mejor vuelta y sus puntos de derrape en cada circuito. Con eso se ponen las medallas de `ORO`. */
import { CIRCUITOS } from '../src/nucleo/datos.ts';
import { Carrera } from '../src/nucleo/carrera.ts';
for (const c of CIRCUITOS) { const r: number[] = []; for (const tipo of ['crono', 'derrape'] as const) { const k = new Carrera({ prueba: { circuito: c.id, tipo, vueltas: 3, sorpresas: [] }, tuyo: { forma: 'panda', color: '#fff', piezas: { motor: 0, ruedas: 0, nitro: 0 } }, nivel: 1, semilla: 4 }); while (!k.acabada && k.t < 200) { k.paso(k.piensa(k.tu!)); k.sucesos = []; } r.push(tipo === 'crono' ? Math.round(k.tu!.mejor * 10.5) / 10 : Math.round(k.tu!.puntos / 100) * 130); } console.log(`${c.id}: [${r.join(', ')}],`); }
