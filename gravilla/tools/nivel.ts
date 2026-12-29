/** Cuánto gana quien juega en cada carrera de la temporada, según lo suelta que tenga la mano. `npm run nivel -- 6 0`: seis carreras de cada, solo la primera copa. */
import { COPAS } from '../src/nucleo/datos.ts';
import { Carrera, type Mando } from '../src/nucleo/carrera.ts';
/** Conduce como con dos botones: ve tarde, a golpes de izquierda o derecha. torpe va de 0 a 1. */
export function conduce(k: Carrera, torpe: number): void {
  let m: Mando = { giro: 0, freno: false, nitro: false }, n = 0; const cola: Mando[] = [], tu = k.tu!;
  while (!k.acabada && k.t < 200) { if (n++ % Math.round(3 + torpe * 9) === 0) { const b = k.piensa(tu); cola.push({ giro: Math.abs(b.giro) < 0.45 ? 0 : Math.sign(b.giro), freno: torpe < 0.6 && b.freno, nitro: torpe < 0.6 ? b.nitro : tu.nitro > 70 || (m.nitro && tu.nitro > 5) }); if (cola.length > 1 + Math.round(torpe)) m = cola.shift()!; } k.paso(m); k.sucesos = []; }
}
if (process.argv[1]?.endsWith('nivel.ts')) {
  const L = +process.argv[2] || 6, MANOS = [['empieza', 0.4], ['suelta', 0.3], ['experta', 0.1]] as const, COCHE = ['panda', 'escara', 'buggy', 'cupe'] as const;
  for (const [q, copa] of COPAS.entries()) { if (process.argv[3] !== undefined && +process.argv[3] !== q) continue; for (const prueba of copa.pruebas) { let o = `${copa.nombre}, ${prueba.circuito} (${prueba.tipo})`.padEnd(42); for (const [nombre, torpe] of MANOS) { let puesto = 0, gana = 0; for (let s = 0; s < L; s++) { const k = new Carrera({ prueba, tuyo: { forma: COCHE[q], color: '#fff', piezas: { motor: q ? 1 : 0, ruedas: q ? 1 : 0, nitro: 0 } }, nivel: copa.nivel, semilla: s * 7 + 1, suave: q === 0, ayuda: 0.85 }); conduce(k, torpe); puesto += k.tu!.puesto; if (k.tu!.puesto === 1) gana++; } o += ` | ${nombre}: puesto ${(puesto / L).toFixed(1)}, gana ${gana}/${L}`; } console.log(o); } }
}
