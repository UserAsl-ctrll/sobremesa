/** What arrives without being asked for. To add a question to the mayor: one entry in ASKS. */
import { next } from '../sim/rng.ts';
import { DAY, MONTH, type Good } from './data.ts';
import { add, at, buy, earn, get, isZone, monthOf, net, open, people, raze, say, season, size, spend, type Ask, type City } from './city.ts';
import { market } from './economy.ts';
import { beds, care, come } from './index.ts';

const big = (n: number) => Math.round(n).toLocaleString('es');
export const room = (c: City) => c.lots.reduce((n, l) => n + (l.kind === 'home' && l.lv ? Math.max(0, beds(l) - l.n) : 0), 0);
const cheer = (c: City, n: number) => { for (const l of c.lots) if (l.kind === 'home') l.happy = Math.max(0, Math.min(100, l.happy + n)); };
const mean = (c: City, k: 'safe') => { let a = 0, n = 0; for (const l of c.lots) if (l.n) { a += care(c, l, k) * l.n; n += l.n; } return n ? a / n : 0; };
export interface AskDef { when: (c: City) => boolean; every: number; size: (c: City) => number; who: string[]; title: (a: Ask) => string; text: (c: City, a: Ask) => string; yes: string; no: string; can?: (c: City, a: Ask) => string; ok: (c: City, a: Ask) => string; ko: (c: City, a: Ask) => string }
const good = (who: string): Good => (who === 'Almadraba' ? 'goods' : who === 'Farallón' ? 'goods' : 'food');
export const fee = (a: Ask) => (good(a.who) === 'food' ? 4.6 : 10.5);
export const ASKS: Record<string, AskDef> = {
  refugees: {
    when: (c) => people(c) > 40, every: 7, size: (c) => Math.max(6, Math.round(people(c) * (0.05 + next(c) * 0.06))), who: ['Cabecera', 'la costa', 'el páramo'], title: (a) => `${a.n} personas en la puerta`,
    text: (c, a) => `Vienen de ${a.who} con lo puesto. Tienes sitio para ${room(c)}. Traen manos, pero también bocas.`, yes: 'Que pasen', no: 'Que sigan', can: (c, a) => (room(c) < a.n * 0.6 ? 'No hay camas para todos' : ''),
    ok: (c, a) => { let n = a.n; for (const l of c.lots) if (n > 0 && l.kind === 'home' && l.lv) n -= come(c, l, Math.min(n, beds(l) - l.n)); return `${a.n - n} vecinos nuevos`; }, ko: (c) => { cheer(c, -3); return 'Siguieron andando. Se habló de ello toda la semana'; },
  },
  deal: {
    when: (c) => people(c) > 120 && c.deals.length < 2 && c.sold.was.food + c.sold.was.goods > 40, every: 6, size: (c) => Math.max(20, Math.round(Math.min(market(c) * 0.4, (c.sold.was.goods + 20) * 0.7) / 10) * 10), who: ['Almadraba', 'Farallón', 'Varadero'], title: (a) => `${a.who} quiere un trato`,
    text: (c, a) => `${big(a.n)} de ${good(a.who) === 'food' ? 'comida' : 'cosas'} al mes durante 8 meses, a ${fee(a).toLocaleString('es')}. El mes pasado vendisteis fuera ${big(c.sold.was[good(a.who)])}. Si dos meses no llega, se rompe y pagas ${big(a.n * fee(a))}.`, yes: 'Firmar', no: 'No, gracias',
    ok: (c, a) => { c.deals.push({ who: a.who, good: good(a.who), n: a.n, price: fee(a), left: 8, sent: 0, miss: 0 }); return `Trato con ${a.who}`; }, ko: () => 'Otra vez será',
  },
  raiders: {
    when: (c) => c.rank > 1 && c.cash > 3000, every: 11, size: (c) => Math.round((c.cash * 0.12) / 100) * 100 + 400, who: ['Los del páramo'], title: () => 'Los del páramo piden peaje',
    text: (c, a) => { const s = mean(c, 'safe'); return `O pagas ${big(a.n)} o entran a cogerlo en las tiendas. Tu guardia ${s > 0.6 ? 'cubre casi toda la ciudad: no se atreverán' : s > 0.3 ? 'cubre media ciudad: puede salir bien' : 'no llega a casi ningún barrio'}.`; }, yes: 'Pagar', no: 'Que vengan', can: (c, a) => (c.cash < a.n ? 'No hay para pagarles' : ''),
    ok: (c, a) => { buy(c, 'crisis', a.n); return `Se van con ${big(a.n)}`; }, ko: (c, a) => { if (next(c) < mean(c, 'safe') * 1.25) { cheer(c, 6); return 'La guardia los echó. La ciudad lo celebra'; } let n = 0; for (const l of c.lots) if (l.kind === 'shop' && n < a.n * 2) { const k = l.cash * 0.5; l.cash -= k; c.outside += k; add(l.now, 'stolen', -k); n += k; } cheer(c, -8); return `Se llevan ${big(n)} de las tiendas`; },
  },
  party: { when: (c) => people(c) > 90 && c.cash > people(c) * 9, every: 9, size: (c) => Math.round((people(c) * 3) / 50) * 50 + 50, who: ['Los vecinos'], title: () => 'Quieren hacer una fiesta', text: (_c, a) => `Farolillos, sopa y música en la plaza. Cuesta ${big(a.n)} y se nota medio año.`, yes: 'Pagarla', no: 'Este año no', can: (c, a) => (c.cash < a.n ? 'No hay para tanto' : ''), ok: (c, a) => { buy(c, 'crisis', a.n); c.done.push('party'); return 'Bailaron hasta que salió el sol'; }, ko: () => 'Lo entienden, dicen' },
  meridian: {
    when: (c) => !c.helped && c.red > 1, every: 1, size: () => 12000, who: ['Meridiano'], title: () => 'Meridiano ofrece ayuda', text: (_c, a) => `Una empresa que vive en una torre en mitad del mar. Pone ${big(a.n)} hoy. A devolver, con intereses, en cuatro años.`, yes: 'Aceptar', no: 'Ni hablar',
    ok: (c, a) => { c.helped = true; borrow(c, a.n); return 'El dinero está en la caja'; }, ko: (c) => { c.helped = true; return 'Se encogieron de hombros y se fueron'; },
  },
};
export function borrow(c: City, sum: number) { c.cash += sum; c.loans.push({ sum, owed: sum, left: 48 }); }
export function answer(c: City, yes: boolean): string { const a = c.ask; if (!a) return ''; const d = ASKS[a.id]; if (yes && d.can?.(c, a)) return ''; c.ask = null; const t = (yes ? d.ok : d.ko)(c, a); say(c, t, yes ? 'good' : 'info'); return t; }

/** Once a month: something may knock at the door, burn, break or run dry. */
export function month(c: City) {
  const m = monthOf(c), folk = people(c); c.done = c.done.filter((k) => !/^(party|shame)$/.test(k) || next(c) > 0.17);
  for (const d of c.deals) { d.left--; if (d.sent < d.n * 0.95) { d.miss++; if (d.miss > 1) { const n = d.n * d.price; buy(c, 'crisis', n); say(c, `${d.who} rompe el trato: pagas ${big(n)}`, 'bad'); d.left = 0; } else say(c, `A ${d.who} le faltaron ${big(d.n - d.sent)}. Otra vez así y se rompe`, 'bad'); } else if (d.left <= 0) say(c, `Trato cumplido con ${d.who}`, 'good'); d.sent = 0; } c.deals = c.deals.filter((d) => d.left > 0);
  if (!c.ask) for (const id of ['meridian', 'refugees', 'deal', 'raiders', 'party']) { const d = ASKS[id]; if (m > 2 && d.when(c) && next(c) < 1 / d.every) { c.ask = { id, t: c.tick, n: d.size(c), who: d.who[Math.floor(next(c) * d.who.length)] }; break; } }
  if (c.dry) { if (!--c.dry) say(c, 'Llueve. Se acabó la sequía', 'good'); } else if (m > 8 && season(c) === 1 && next(c) < 0.14) { c.dry = 3; say(c, 'Sequía: las bombas sacan un tercio menos', 'bad'); }
  if (!c.storm && m > 5 && next(c) < 0.05) { c.storm = 12; say(c, 'Tormenta de ceniza: las placas no dan nada', 'bad'); }
  if (c.rank > 0) {
    // Thieves where nobody watches, and illness where the water is dirty and there is no doctor.
    for (const l of c.lots) if (l.kind === 'shop' && open(l) && l.cash > 80 && folk > 300 && next(c) < 0.03 * (1.05 - care(c, l, 'safe')) * (c.laws.includes('open') ? 1.6 : 1) * (c.laws.includes('watch') ? 0.5 : 1)) { const n = l.cash * 0.35; l.cash -= n; c.outside += n; add(l.now, 'stolen', -n); say(c, `Robo en una tienda: ${big(n)}`, 'bad', l); }
    const dirt = Math.max(0, 1 - c.water.clean / Math.max(1, c.water.used)); if (next(c) < dirt * 0.09 + Math.min(0.08, (c.waste / Math.max(1, folk)) * 0.02)) { let ill = 0; for (const l of c.lots) if (l.n > 1 && care(c, l, 'health') < 0.4) { const k = Math.round(l.n * 0.12); const cash = (l.cash * k) / l.n; l.n -= k; l.cash -= cash; c.outside += cash; ill += k; } if (ill > 1) { cheer(c, -4); say(c, `Fiebre: ${ill} personas se van. Falta médico o agua limpia`, 'bad'); } }
  }
}
/** Fires, day by day: the nearer the station, the sooner they are out. */
export function blaze(c: City) {
  if (c.rank > 0 && c.lots.length > 25 && next(c) < 0.0005 * Math.min(60, c.lots.length ** 0.7)) { const l = c.lots[Math.floor(next(c) * c.lots.length)]; if (l.lv && isZone(l.kind) && !l.fire) { l.fire = 1; say(c, 'Fuego en un edificio', 'bad', l); } }
  for (const l of c.lots.filter((q) => q.fire > 0)) {
    l.fire++; const s = care(c, l, 'fire'); if (l.fire > 4 && next(c) < s * 0.5 + 0.03) { l.fire = 0; say(c, s > 0.3 ? 'Los bomberos lo apagan a tiempo' : 'Entre todos apagan el fuego', 'good', l); continue; }
    if (l.fire > 9 && next(c) < 0.16) { const q = net(c), b = q.occ[at(Math.min(127, l.x + (next(c) < 0.5 ? l.w : -1)), l.y)]; const o = b && get(c, b); if (o && isZone(o.kind) && o.lv && !o.fire) o.fire = 1; }
    if (l.fire > 20) { say(c, `Se quema entero. Lo que había dentro se pierde${s < 0.2 ? '. No hay bomberos cerca' : ''}`, 'bad', l); raze(c, l); }
  }
  if (c.storm) c.storm--; if (c.ask && c.tick - c.ask.t > DAY * MONTH * 1.5) answer(c, false);
}
void earn; void spend; void size;
