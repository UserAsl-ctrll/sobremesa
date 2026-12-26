/** Cuánto se gana al día: un piloto coge envíos, los reparte por orden, reposta y duerme. `npm run turnos -- 12 11` son 12 partidas a 11 m/s. */
import { pega, type Bulto } from '../src/nucleo/carga.ts';
import { camino, haceMundo, SITIOS, type ClaveSitio } from '../src/nucleo/mundo.ts';
import * as P from '../src/nucleo/partida.ts';
import { conduce } from './piloto.ts';

const veces = +(process.argv[2] ?? 6), prisa = +(process.argv[3] ?? 11), m = haceMundo();
export function dia(p: P.Partida, hasta: number): void {
  let en: ClaveSitio = 'coop';
  const va = (k: ClaveSitio) => {
    if (k === en) return; const w = camino(m, en, k), peso = p.carga.reduce((s, b) => s + b.kg, 0), v = conduce(m, w.p, p.carga, p.mejoras, prisa); en = k;
    P.pasa(p, v.t, (v.esfuerzo / v.t) * (0.6 + peso / 900)); perdidos += v.caen;
  };
  while (p.hora < hasta) {
    va('coop'); if (p.pedidos.filter((q) => !q.cogido).length < 2) P.ofrece(m, p, 3);
    for (const q of [...p.pedidos].sort((a, b) => b.paga - a.paga)) if (P.cogidos(p).reduce((s, x) => s + x.bultos, 0) + q.bultos <= 9 && P.cogidos(p).length < 3) P.coge(p, q.id);
    for (const b of P.enMuelle(p).sort((a: Bulto, c: Bulto) => c.kg - a.kg)) for (let h = 0; h < 6; h++) if (!pega(p.carga, h, P.pisos(p)) && p.carga.filter((x) => x.hueco === h).length <= p.carga.length / 6) { P.carga(p, b, h); break; }
    const vistos = new Set(P.cogidos(p).map((q) => q.destino)); while (vistos.size) { const k = [...vistos].sort((a, b) => camino(m, en, a).largo - camino(m, en, b).largo)[0]; va(k); P.entrega(p, k); vistos.delete(k); }
    for (const q of P.cogidos(p)) if (!p.carga.some((b) => b.pedido === q.id) && !p.muelle.some((b) => b.pedido === q.id)) P.cierra(p, q.id);
    if (p.gasolina < 14) { va('tienda'); P.reposta(p, 99); }
  }
  va('casa');
}
let perdidos = 0;
if (process.argv[1].endsWith('turnos.ts')) {
  const filas: string[] = [];
  for (let s = 1; s <= veces; s++) { const p = P.nueva(m, s * 977); let fin = 0; const g: string[] = []; perdidos = 0; for (let d = 1; d <= 14 && !p.fin; d++) { dia(p, 1080); const c = p.hoy; g.push(`${c.ganado}-${c.gastado}`); P.acuesta(m, p); P.paga(p, Math.max(0, p.dinero - 60)); if (p.deuda <= 0) { fin = d; break; } } filas.push(`partida ${s}: deuda a cero el día ${fin || '—'}, ${p.total.envios} envíos, ${perdidos} bultos al suelo · ${g.join(' ')}`); }
  console.log(filas.join('\n'));
}
