/** Lo que pasa de noche. Nada hace daño: solo hace dudar. Cuanto más se alargan los turnos, más seguido y más raro. */
import { entre, tira, uno } from './azar.ts';
import { esNoche, nivel, paqueteRaro, type Partida } from './partida.ts';

export type Suceso = 'figura' | 'faros' | 'paquete' | 'cartel' | 'apagon' | 'lista' | 'silencio';
/** Desde qué nivel de desvelo puede salir cada uno. */
const DESDE: Record<Suceso, number> = { figura: 0, faros: 0, paquete: 0, lista: 1, apagon: 1, cartel: 2, silencio: 2 };
export function suceso(p: Partida, dt: number): Suceso | null {
  if (!esNoche(p)) return null;
  p.proximo -= dt;
  if (p.proximo > 0) return null;
  const n = nivel(p);
  p.proximo = entre(p.azar, 38, 80) / (1 + n * 0.22);
  if (p.paquetes < 3 && tira(p.azar) < 0.34 && paqueteRaro(p)) return 'paquete';
  const caben = (Object.keys(DESDE) as Suceso[]).filter((k) => k !== 'paquete' && DESDE[k] <= n && k !== p.visto.at(-1));
  const k = uno(p.azar, caben);
  p.visto = [...p.visto.slice(-3), k];
  return k;
}
