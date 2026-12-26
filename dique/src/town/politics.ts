/**
 * Four sides and one mayor. Twenty seats shared out by how many each side has; a law needs eleven. What you promise is counted,
 * and what you do is remembered by each member, so nobody's support is a number that goes up on its own.
 */
import { next } from './rng.ts';
import { DAY, FAC, FACS, LAWS, LAW_IDS, SERVICE, SERVICES, one, type Fac, type LawId, type ServiceId } from './data.ts';
import { at, buy, cannot, clear, dayOf, inside, meals, net, put, say, stock, tiles, type Ask, type City, type Lot, type Vow, who } from './city.ts';
import { child } from './folk.ts';
import { has, sides } from './life.ts';
import { arrive, spare } from './growth.ts';
import { remember } from './memory.ts';

const adults = (c: City, f: number) => c.folk.filter((p) => p.fac === f && !child(p));
export const SEATS = 20, NEED = 11;
/** Twenty seats by share, the leftovers to whoever was closest. */
export function seats(c: City): number[] { const n = sides(c), all = n.reduce((a, b) => a + b, 0) || 1, q = n.map((v) => (v / all) * SEATS), s = q.map(Math.floor); let left = SEATS - s.reduce((a, b) => a + b, 0); for (const f of FACS.slice().sort((a, b) => (q[b] % 1) - (q[a] % 1))) if (left-- > 0) s[f]++; return s; }
/** Which part of a side would raise its hand: what it believes, what it thinks of the mayor, and what it has just been promised. */
export const favour = (c: City, k: LawId, f: Fac, off = false) => Math.max(0, Math.min(1, 0.5 + LAWS[k].views[f] * (off ? -0.24 : 0.24) + (c.trust[f] - 50) / 90 + (has(c, 'arena') ? 0.08 : 0) + (c.vows.some((v) => v.fac === f) ? 0.3 : 0)));
export function count(c: City, k: LawId): { yes: number[]; seats: number[]; all: number } { const s = seats(c), off = c.laws.includes(k), yes = s.map((n, f) => Math.round(n * favour(c, k, f as Fac, off))); return { yes, seats: s, all: yes.reduce((a, b) => a + b, 0) }; }
export const canVote = (c: City, k: LawId) => (c.rank < LAWS[k].rank ? 'Todavía es pronto para esto' : dayOf(c) < c.vote ? `La próxima asamblea es ${c.vote - dayOf(c) === 1 ? 'mañana' : `en ${c.vote - dayOf(c)} días`}` : '');
const CLASH: Partial<Record<LawId, LawId>> = { short: 'shift', shift: 'short' };
export function vote(c: City, k: LawId): boolean {
  if (canVote(c, k)) return false; const v = count(c, k), off = c.laws.includes(k), ok = v.all >= NEED; c.vote = dayOf(c) + 2; if (!ok) { say(c, `La asamblea dice que no: ${v.all} de ${SEATS}`, 'bad'); return false; }
  if (off) c.laws = c.laws.filter((l) => l !== k); else { const o = CLASH[k]; if (o) c.laws = c.laws.filter((l) => l !== o); c.laws.push(k); } const n = LAW_IDS.indexOf(k);
  for (const p of c.folk) { if (child(p)) continue; const w = LAWS[k].views[p.fac] * (off ? -1 : 1); if (w) remember(c, p, w > 0 ? 'yeslaw' : 'nolaw', n, Math.abs(w) / 1.5); } keep(c, 'law', k); say(c, `${off ? 'Se quita' : 'Aprobado'} «${LAWS[k].name}», con ${v.all} votos de ${SEATS}`, 'good'); return true;
}

// ---------------------------------------------------------------- Promises
/** What a side would ask for: first what it dreams of and there is none. */
export function wish(c: City, f: Fac): Vow | null { if (c.vows.some((v) => v.fac === f)) return null; const day = dayOf(c), b = SERVICES.filter((s) => SERVICE[s].views[f] === 2 && SERVICE[s].rank <= c.rank && s !== 'mother' && !c.lots.some((l) => l.kind === s && l.lv)); if (b.length) return { fac: f, kind: 'build', id: b[0], due: day + 5 }; const l = LAW_IDS.filter((k) => LAWS[k].views[f] === 2 && LAWS[k].rank <= c.rank && !c.laws.includes(k)); if (l.length) return { fac: f, kind: 'law', id: l[0], due: day + 6 }; const m = SERVICES.filter((s) => SERVICE[s].views[f] === 2 && SERVICE[s].rank <= c.rank && s !== 'mother'); return m.length ? { fac: f, kind: 'build', id: m[Math.floor(day / 4) % m.length], due: day + 5 } : null; }
export const says = (v: Vow) => (v.kind === 'build' ? `levantar ${one(v.id as ServiceId)}` : `aprobar «${LAWS[v.id as LawId].name}»`);
export function promise(c: City, f: Fac) { const v = wish(c, f); if (!v) return; c.vows.push(v); c.done.push(`vow${v.fac}:${c.lots.filter((l) => l.kind === v.id && l.lv).length}`); say(c, `Prometes a ${FAC[f].name} ${says(v)} en ${v.due - dayOf(c)} días`, 'info'); }
export function keep(c: City, kind: Vow['kind'], id: string) { for (const v of c.vows.filter((q) => q.kind === kind && q.id === id)) { c.vows.splice(c.vows.indexOf(v), 1); for (const p of adults(c, v.fac)) remember(c, p, 'kept'); say(c, `Has cumplido con ${FAC[v.fac].name}. No lo olvidarán`, 'good'); } }

// ---------------------------------------------------------------- What happens to the sides day by day
export function assembly(c: City) {
  const n = sides(c), day = dayOf(c); for (const f of FACS) { const l = adults(c, f), m = l.length ? l.reduce((t, p) => t + p.opin, 0) / l.length : 50; c.trust[f] += (m - c.trust[f]) * 0.5; if (!who(c, c.lead[f]) || who(c, c.lead[f])!.fac !== f) { const p = l.slice().sort((a, b) => b.aff[f] + b.skill * 20 - a.aff[f] - a.skill * 20)[0]; c.lead[f] = p?.id ?? 0; } }
  for (const v of c.vows.filter((q) => day > q.due)) { c.vows.splice(c.vows.indexOf(v), 1); for (const p of adults(c, v.fac)) remember(c, p, 'broken'); say(c, `No has cumplido con ${FAC[v.fac].name}: ibas a ${says(v)}`, 'bad'); }
  const all = n.reduce((a, b) => a + b, 0); for (const f of FACS) if (c.trust[f] < 30 && n[f] > all * 0.15 && n[f] > 4 && c.strike.until < c.tick && next(c) < 0.5) { c.strike = { fac: f, until: c.tick + DAY }; say(c, `${FAC[f].name} para hoy: ${n[f]} personas dejan el trabajo`, 'bad'); if (!c.ask) c.ask = { id: 'strike', t: c.tick, n: n[f], fac: f, kind: '', x: -1, y: -1 }; }
  c.done = c.done.filter((d) => !d.startsWith('vow') || c.vows.some((v) => d.startsWith(`vow${v.fac}`)));
}
/** Something has been opened: whoever was promised one stops waiting. */
export const built = (c: City, l: Lot) => keep(c, 'build', l.kind);

// ---------------------------------------------------------------- Decisions: one at a time, and none of them is right for everybody
export interface Option { text: string; good: Fac[]; bad: Fac[]; run: (c: City, a: Ask) => void }
interface Matter { when: (c: City) => Ask | null; title: (c: City, a: Ask) => string; text: (c: City, a: Ask) => string; yes: (c: City, a: Ask) => Option; no: (c: City, a: Ask) => Option }
const ask = (c: City, id: string, n = 0, fac = -1, kind = '', x = -1, y = -1): Ask => ({ id, t: c.tick, n, fac, kind, x, y });
const voice = (c: City, f: number) => { const p = who(c, c.lead[f]); return p ? `${p.name} ${p.fam}, ${FAC[f as Fac].of}` : FAC[f as Fac].name; };
/** What each side puts up when it is let, on its own and with its own hands. */
const PROJECT: Record<Fac, ServiceId[]> = { 0: ['kitchen', 'square', 'park', 'cistern'], 1: ['repair', 'dock', 'store', 'turbine'], 2: ['nursery', 'grove', 'reeds', 'grove'], 3: ['battery', 'solar', 'school', 'battery'] };
function site(c: City, id: ServiceId): [number, number] | null { const s = SERVICE[id], h = c.lots[0]; let best: [number, number] | null = null, top = 1e9; for (let y = h.y - 16; y < h.y + 18; y++) for (let x = h.x - 20; x < h.x + 20; x++) { if (!inside(x, y) || !clear(c, x, y, s.w, s.h)) continue; const d = Math.hypot(x - h.x, y - h.y) + ([...tiles({ x, y, w: s.w, h: s.h })].some((i) => c.zone[i]) ? 9 : 0) + next(c) * 4; if (d < top && d > 4 && !cannot(c, id, x, y)) { top = d; best = [x, y]; } } return best; }
export const MATTERS: Record<string, Matter> = {
  project: {
    when: (c) => { const n = sides(c), f = FACS.slice().sort((a, b) => n[b] * (0.3 + next(c)) - n[a] * (0.3 + next(c)))[0]; if (!n[f] || c.lots.some((l) => l.by === f && l.left > 0)) return null; const k = PROJECT[f].filter((s) => SERVICE[s].rank <= c.rank && !SERVICE[s].shore && !c.lots.some((l) => l.kind === s && l.left > 0)); if (!k.length) return null; const id = k[Math.floor(next(c) * k.length)], p = site(c, id); return p && ask(c, 'project', 0, f, id, p[0], p[1]); },
    title: (_c, a) => `${FAC[a.fac as Fac].name} quiere levantar ${one(a.kind as ServiceId)}`, text: (c, a) => `${voice(c, a.fac)}: «Ponemos las manos al salir del trabajo. El material, del almacén.» ${SERVICE[a.kind as ServiceId].text}.`,
    yes: (_c, a) => ({ text: 'Adelante', good: [a.fac as Fac], bad: FACS.filter((f) => f !== a.fac && SERVICE[a.kind as ServiceId].views[f] < 0), run: (c) => { const l = put(c, a.kind as ServiceId, a.x, a.y); if (l) l.by = a.fac; } }), no: (_c, a) => ({ text: 'Ahora no', good: [], bad: [a.fac as Fac], run: () => {} }),
  },
  gate: {
    when: (c) => (dayOf(c) > 2 ? ask(c, 'gate', 5 + Math.floor(next(c) * 6)) : null), title: (_c, a) => `${a.n} personas piden entrar`, text: (c, a) => `Vienen andando desde la costa y no traen nada. Hay ${spare(c)} camas libres y comida para ${Math.floor(meals(c))} días.${a.n > spare(c) ? ' Dormirían al raso.' : ''}`,
    yes: () => ({ text: 'Que entren', good: [0, 1], bad: [2], run: (c, a) => { let n = a.n; while (n > 0) { const k = Math.min(n, 2 + Math.floor(next(c) * 3)); arrive(c, k, false); n -= k; } } }), no: () => ({ text: 'No podemos', good: [2], bad: [0], run: (c) => { for (const p of c.folk) if (p.fac === 0 || p.trait === 4) remember(c, p, 'turnedout'); } }),
  },
  dry: {
    when: (c) => (c.dry > 7 && c.water.farm < 0.9 && c.lots.some((l) => l.kind === 'farm') ? ask(c, 'dry') : null), title: () => 'No hay agua para todos', text: (c) => `Lleva ${Math.min(c.dry, 20)} días sin llover y el río baja con la mitad. ¿Quién bebe primero?`,
    yes: () => ({ text: 'Los campos', good: [1, 3], bad: [0], run: (c) => { c.first.water = 'farm'; c.done.push('dry'); } }), no: () => ({ text: 'Las casas', good: [0], bad: [1], run: (c) => { c.first.water = 'home'; } }),
  },
  quarrel: {
    when: (c) => { const n = sides(c), f = FACS.filter((k) => n[k] > 3 && n[3 - k] > 3); return f.length ? ask(c, 'quarrel', Math.floor(next(c) * 2), f[Math.floor(next(c) * f.length)]) : null; },
    title: (_c, a) => (a.fac === 0 || a.fac === 3 ? 'La Huerta y la Red discuten' : 'La Fragua y la Raíz discuten'),
    text: (_c, a) => (a.fac === 0 || a.fac === 3 ? 'La Red quiere apuntar cuánto saca cada cual del almacén. La Huerta dice que en su mesa nadie pasa lista.' : 'La Fragua quiere cortar el soto de al lado: madera para una semana. La Raíz se ha sentado delante de los árboles.'),
    yes: (_c, a) => (a.fac === 0 || a.fac === 3 ? { text: 'Sin listas', good: [0], bad: [3], run: () => {} } : { text: 'Cortad', good: [1], bad: [2], run: (c) => { let n = 0; const h = c.lots[0], q = net(c); for (let r = 3; r < 30 && n < 9; r++) for (let v = -r; v <= r && n < 9; v++) for (const u of [-r, r]) { const x = h.x + u, y = h.y + v; if (!inside(x, y)) continue; const i = at(x, y); if (c.tree[i] && c.life[i] > 1) { c.tree[i] = 0; c.cut++; n++; q.dirty.add(i); } } stock(c, 'wood', n * 5, 'clear'); q.version++; } }),
    no: (_c, a) => (a.fac === 0 || a.fac === 3 ? { text: 'Se apunta todo', good: [3], bad: [0], run: () => {} } : { text: 'El soto se queda', good: [2], bad: [1], run: () => {} }),
  },
  trader: {
    when: (c) => (c.cash > 700 && c.pile.parts < 80 ? ask(c, 'trader', 30 + Math.floor(next(c) * 3) * 10) : null), title: (_c, a) => `${a.n} piezas a buen precio`, text: (_c, a) => `Una chatarrera pasa con el carro lleno. Pide ${a.n * 6} por todo: en la caravana costaría ${a.n * 10}.`,
    yes: (_c, a) => ({ text: `Pagar ${a.n * 6}`, good: [1], bad: [], run: (c) => { buy(c, 'bought', a.n * 6); stock(c, 'parts', a.n, 'van'); } }), no: () => ({ text: 'Que siga', good: [], bad: [], run: () => {} }),
  },
  feast: {
    when: (c) => (dayOf(c) % 7 > 4 && c.pile.food > c.folk.length * 3 ? ask(c, 'feast', Math.ceil(c.folk.length * 0.8)) : null), title: () => 'Quieren hacer una fiesta', text: (_c, a) => `Cerrar la semana con una cena larga y música. Se comería ${a.n} raciones de más.`,
    yes: () => ({ text: 'Que haya fiesta', good: [0], bad: [], run: (c, a) => { stock(c, 'food', -a.n, 'feast'); for (const p of c.folk) remember(c, p, 'feast'); } }), no: () => ({ text: 'Mejor guardarlo', good: [3], bad: [0], run: () => {} }),
  },
  strike: {
    when: () => null, title: (_c, a) => `${FAC[a.fac as Fac].name} ha parado`, text: (c, a) => { const w = wish(c, a.fac as Fac); return `${voice(c, a.fac)}: «Llevamos días diciéndolo y no se nos escucha.» ${w ? `Vuelven hoy si prometes ${says(w)} en ${w.due - dayOf(c)} días.` : 'Vuelven mañana.'}`; },
    yes: (_c, a) => ({ text: 'Lo prometo', good: [a.fac as Fac], bad: [], run: (c) => { promise(c, a.fac as Fac); c.strike.until = 0; } }), no: (_c, a) => ({ text: 'Que vuelvan solos', good: [], bad: [a.fac as Fac], run: () => {} }),
  },
};
export function matter(c: City) { if (c.ask || dayOf(c) < 1) return; const k = Object.keys(MATTERS), a = MATTERS[k[Math.floor(next(c) * k.length)]].when(c); if (a) c.ask = a; }
export function answer(c: City, yes: boolean) { const a = c.ask; if (!a) return; const m = MATTERS[a.id], o = yes ? m.yes(c, a) : m.no(c, a); c.ask = null; o.run(c, a); for (const p of c.folk) { if (child(p)) continue; if (o.good.includes(p.fac)) remember(c, p, 'agreed'); else if (o.bad.includes(p.fac)) remember(c, p, 'refused'); } }
/** A day and a half without an answer is a no. */
export const forget = (c: City) => { if (c.ask && c.tick - c.ask.t > DAY * 1.5) answer(c, false); };
