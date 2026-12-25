/** The company that outlived the governments. It sells what nobody else can, and what it sells is never quite yours. */
import WORLD from '../data/world.json' with { type: 'json' };
import { lately, mark } from './chronicle.ts';
import { DAY, KIND, N, RES_INFO, type Bag, type Res } from './data.ts';
import { CLOSE, known } from './rival.ts';
import { hash } from './rng.ts';
import { remember } from './society.ts';
import { X, Y, has, say, total, use, type State } from './state.ts';
import { dayOf, hours } from './time.ts';
import { friend } from './trade.ts';
import { FACTIONS, GREEN, RENTED, SEED, grows, life, rents, share, type Service } from './valley.ts';
import { RIG } from './world.ts';

export interface Sold { id: Service; name: string; price: number; text: string; catch: string }
export const CORP = FACTIONS.find((f) => f.id === 'corp')!, SERVICES = WORLD.corp.services as Sold[], OFFER = WORLD.corp.offer, COPY = WORLD.corp.copy as Bag;
export const met = (s: State) => !!s.corp;
/** Every day a little dearer. */
export const priceOf = (s: State, id: Service) => { const d = s.corp?.deals.find((q) => q.id === id), n = d ? Math.floor((s.tick - d.since) / DAY) : 0; return Math.round(SERVICES.find((q) => q.id === id)!.price * (1 + WORLD.corp.rise) ** n); };
export const bill = (s: State) => (s.corp?.deals ?? []).reduce((n, d) => n + priceOf(s, d.id), 0);
export const angry = (s: State) => !!s.corp && s.corp.sour > s.tick;

export function hire(s: State, id: Service): string {
  const c = s.corp; if (!c || c.deals.some((d) => d.id === id)) return 'Ya lo tienes';
  if (angry(s)) return `No te venden nada en ${hours((c.sour - s.tick) / DAY)}`;
  if (id === 'seed' && s.free) return 'Ya tienes semilla propia';
  if (!charge(s, priceOf(s, id))) return 'La caja no llega para el primer día';
  c.deals.push({ id, since: s.tick }); mark(s, 'corp:deal', `Meridiano: ${SERVICES.find((q) => q.id === id)!.name.toLowerCase()}`, 'info'); return '';
}
function charge(s: State, n: number): boolean { if (s.treasury < n) return false; s.treasury -= n; s.cashOut += n; return true; }
/** What is rented stops the day it is not paid. */
export function drop(s: State, id: Service, why = 0) {
  const c = s.corp; if (!c || !c.deals.some((d) => d.id === id)) return; c.deals = c.deals.filter((d) => d.id !== id);
  if (id === 'grid') { s.blackout = Math.max(s.blackout, DAY / 6); say(s, 'Meridiano corta el enlace: se va la luz', 'bad'); }
  if (id === 'seed') { let n = 0; for (let i = 0; i < N * N; i++) if (s.life[i] >= RENTED) { if (life(s, i) >= GREEN) n++; s.life[i] = Math.min(1, life(s, i)); } if (n) { mark(s, 'corp:wither', `La semilla alquilada caduca y mueren ${n} casillas`, 'bad', why); say(s, `La semilla caduca: se secan ${n} casillas`, 'bad'); } }
}
/** A siphon carries inside how the seed is made: with a few of them nobody has to be asked. */
export const CORES = 3;
export const cored = (s: State) => !s.free && !!s.corp && total(s, 'cores') >= CORES;
/** Their seed, copied by hand with help from someone who remembers how it was done. From then on, all of it is yours. */
export function cannotCopy(s: State): string {
  if (s.free) return 'Ya es vuestra';
  if (cored(s)) return '';
  if (!rents(s, 'seed')) return 'Primero hay que tener la suya';
  if (!s.towns.some(friend) && !(known(s) && !s.pact!.gone && s.pact!.trust >= CLOSE)) return 'Hace falta alguien que sepa: gánate la amistad de una aldea o de Cabecera';
  const r = (Object.keys(COPY) as Res[]).find((q) => total(s, q) < COPY[q]!); return r ? `Faltan ${RES_INFO[r].name.toLowerCase()}` : '';
}
export function copy(s: State): string {
  const why = cannotCopy(s), pay: Bag = cored(s) ? { cores: CORES } : COPY; if (why) return why;
  for (const r of Object.keys(pay) as Res[]) { let n = pay[r]!; for (const b of s.buildings) if (n > 0 && !KIND[b.kind].away) n -= use(s, b.stock, r, n); }
  s.free = true; for (let i = 0; i < N * N; i++) if (s.life[i] >= RENTED) s.life[i] -= RENTED;
  s.corp!.deals = s.corp!.deals.filter((d) => d.id !== 'seed'); const ev = mark(s, 'corp:free', 'La semilla ya no es de nadie: es de todos', 'good', lately(s, ['corp:deal'], 60)); say(s, 'La semilla ya es vuestra', 'good');
  for (const d of [...s.corp!.deals]) drop(s, d.id, ev); s.corp!.sour = s.tick + DAY * 12; s.corp!.offer = 0; for (const c of s.citizens) remember(s, c, 'kept'); s.green = share(s); return '';
}
/** They want the valley. The money is real, and so is what it costs. */
export function sell(s: State, yes: boolean) {
  const c = s.corp; if (!c?.offer) return; c.offer = 0; c.asked = true;
  if (!yes) { c.sour = s.tick + DAY * 4; for (const q of s.citizens) remember(s, q, 'kept'); mark(s, 'corp:no', 'Dique no se vende', 'good'); for (const d of [...c.deals]) if (d.id !== 'seed') drop(s, d.id); return; }
  s.treasury += OFFER; s.cashIn += OFFER; for (let i = 0; i < N * N; i++) if (s.life[i] >= SEED && s.life[i] < RENTED && (X(i) < 44 || X(i) > 87 || Y(i) < 40 || Y(i) > 74)) s.life[i] += RENTED;
  if (!rents(s, 'seed')) c.deals.push({ id: 'seed', since: s.tick }); for (const q of s.citizens) remember(s, q, 'sold'); mark(s, 'corp:sold', 'El valle pasa a ser de Meridiano', 'bad'); s.green = share(s);
}
/** Once a day: they show up, send the bill, and their machines do their part. */
export function company(s: State) {
  const c = s.corp;
  if (!c) { if (s.chapter >= 1 || dayOf(s) >= 8) { s.corp = { met: s.tick, deals: [], sour: 0, miss: 0, offer: 0, asked: false }; mark(s, 'corp:met', 'Meridiano se presenta por radio', 'info'); say(s, 'Meridiano llama por radio: «Podemos ayudaros»', 'info', RIG.x, RIG.y); } return; }
  const due = bill(s);
  if (due && charge(s, due)) c.miss = 0; else if (due && ++c.miss > 1) { c.miss = 0; const ev = mark(s, 'corp:cut', 'Meridiano no cobra y lo corta todo', 'bad'); for (const d of [...c.deals]) drop(s, d.id, ev); } else if (due) say(s, 'La caja no llega para pagar a Meridiano. Mañana lo cortan', 'bad');
  if (rents(s, 'seed')) { let n = 60; for (let k = 0; k < 9000 && n; k++) { const i = N + 1 + Math.floor(hash(k, s.tick, 81) * (N * N - 2 * N - 2)); if (grows(s, i) && life(s, i) < GREEN && [1, -1, N, -N].some((q) => life(s, i + q) >= GREEN)) { s.life[i] = GREEN + RENTED; n--; } } }
  if (s.chapter >= 2 && !c.asked && !c.offer && !angry(s)) { c.offer = s.tick + DAY * 3; mark(s, 'corp:offer', 'Meridiano quiere comprar el valle', 'info'); say(s, `Meridiano ofrece ${OFFER} por el valle`, 'info'); } else if (c.offer && s.tick > c.offer) sell(s, false);
}
