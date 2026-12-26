/** What each panel says. Everything is read from the state; every button names an order that ui.ts carries out. */
import { CAUSES, DAY, GATES, GOODS, KIND, MEMORY, RES, RES_INFO, ROADS, SEASONS, TIERS, TOPICS, TOWNS, UNREST, UPGRADE, WALLS, ZONES, type Cause, type Kind, type Res } from '../sim/data.ts';
import { cannotUpgrade } from '../sim/agents.ts';
import { daily, trace } from '../sim/advisor.ts';
import { batteryMax, needs, powerNeed, pressure, short, stored, waterDays } from '../sim/economy.ts';
import { REACH, SLUICE, inflow, outlook, surging, users, basin } from '../sim/hydro.ts';
import { angry, causes, fever, listenCost, remedy, policyOf, weight, zoneOf } from '../sim/society.ts';
import { HOLD, berths, dockName, docks, doing, ferried, laden, waiting } from '../sim/boats.ts';
import { ASKS, members, met, progress, speaker, strikers, trustNeeded, wants, way } from '../sim/groups.ts';
import { aboard, comes, crewFor, escortFor, late, odds, preyName } from '../sim/sea.ts';
import { did, it, price, worst } from '../sim/repair.ts';
import { feeder, left, mood, serves } from '../sim/towns.ts';
import { buys, charges, friend, gives, nameOf, pays, plea, townOf, wanted, wants as lacks } from '../sim/trade.ts';
import { FLEET } from '../sim/sim.ts';
import { CANAL, FERTILE, PAVE, ROCK, RUINS, SEA, X, Y, get, has, isWater, total, type Barge, type Building, type Citizen, type Fallen, type Group, type Raider, type State, type Town } from '../sim/state.ts';
import { dayOf, seasonOf, hours, yearOf } from '../sim/time.ts';
import { BEASTS, jammed } from '../sim/wild.ts';
import { creature, spores } from './wild.ts';
import { past, scar, told } from './scars.ts';
import { change, changes } from './drift.ts';
import { turned, turning } from '../sim/drift.ts';
import { wallMax } from '../sim/scars.ts';
import { talk } from '../sim/rumor.ts';
import { field, land } from './soil.ts';
import { district, pocket, supply } from './supply.ts';
import { coming, tank } from './water.ts';
import { story } from './story.ts';
import { bag, bar, button, choice, dot, esc, head, num, part, pct, slider, stepper } from './kit.ts';
import type { Pick } from '../render/draw.ts';

export interface Open { law: string; fact: string; find: string; res: Res | null; sure: string; zone: number; size: number; side: number; beast: number; load: boolean; note: string; stop: number }
const low = (t: string) => t.toLowerCase();
const when = (s: State, t: number) => { const d = (s.tick - t) / DAY; return d < 0.04 ? 'ahora' : `hace ${hours(d)}`; };
const place = (s: State, b: Building) => { const same = s.buildings.filter((q) => q.kind === b.kind); return same.length > 1 ? `${KIND[b.kind].name} ${same.indexOf(b) + 1}` : KIND[b.kind].name; };
/** The way back to where it starts, written as a sentence of steps. */
function chain(s: State, b: Building): string {
  return `<ol class="chain">${trace(s, b).map((q) => (q.b ? `<li><button data-a="see" data-v="${q.b.id}">${q.res && !q.why.startsWith('Hay') ? `${dot(q.res)}${RES_INFO[q.res].name} · ` : ''}${KIND[q.b.kind].name}<em>${q.why || 'En marcha'}</em></button></li>` : q.why ? `<li>${dot(q.res!)}${RES_INFO[q.res!].name}<em>${q.why}</em></li>` : '')).join('')}</ol>`;
}
function recipes(k: Kind) {
  const d = KIND[k];
  return (d.recipes ?? []).map((q) => `<div class="rec">${bag(q.in)}<b>→</b>${bag(q.out)}<small>${num(DAY / q.ticks)} veces al día${d.power ? ` · ${d.power} kW` : ''}${d.slots ? ` · ${d.slots} ${d.slots > 1 ? 'personas' : 'persona'}` : ''}</small></div>`).join('');
}

export function economy(s: State, o: Open): string {
  const stuck = s.buildings.filter((b) => b.tier > 0 && b.why && !b.why.startsWith('Lleno') && b.why !== 'En pausa' && KIND[b.kind].recipes && b.kind !== 'generator').sort((a, b) => b.priority - a.priority).slice(0, 3);
  const f = low(o.find), rows = RES.filter((r) => !f || low(RES_INFO[r].name).includes(f)).map((r) => {
    const a = has(s.flowIn, r), z = has(s.flowOut, r), d = a - z, n = total(s, r), left = d < -0.5 && n > 0 ? n / -d : 99;
    const open = o.res === r ? `<div class="dag">${(Object.keys(KIND) as Kind[]).filter((k) => KIND[k].recipes?.some((q) => q.out[r])).map((k) => `<div><h4>Lo hace: ${KIND[k].name} (${s.buildings.filter((b) => b.kind === k && b.tier > 0).length})</h4>${recipes(k)}</div>`).join('') || '<p class="dim">Nadie lo hace.</p>'}<h4>Lo gastan</h4><p>${[...(Object.keys(KIND) as Kind[]).filter((k) => KIND[k].recipes?.some((q) => q.in[r])).map((k) => KIND[k].name), ...(UPGRADE.some((u) => u[r]) ? ['Mejoras'] : []), ...((Object.keys(KIND) as Kind[]).some((k) => KIND[k].cost[r]) ? ['Obras'] : []), ...(['meals', 'rations', 'water', 'medkits'].includes(r) ? ['La gente'] : []), ...(r === 'ammo' ? ['Torres'] : [])].join(', ') || 'Nadie'}</p></div>` : '';
    return `<li class="${left < 2 ? 'short' : ''}"><button data-a="res" data-v="${r}" aria-expanded="${o.res === r}">${dot(r)}<span>${RES_INFO[r].name}</span><b>${num(n)}</b><em class="${d < -0.5 ? 'neg' : d > 0.5 ? 'pos' : ''}">${d > 0.5 ? '+' : ''}${Math.abs(d) < 0.5 ? '0' : num(d)}</em></button>${open}</li>`;
  }).join('');
  const biz = s.buildings.filter((b) => KIND[b.kind].business && b.tier > 0);
  return head('Economía', `En la caja común hay ${num(s.treasury)}`) + part('Dónde se atasca', stuck.length ? stuck.map((b) => chain(s, b)).join('') : '<p class="dim">Nada se atasca ahora mismo.</p>')
    + part('Existencias <small>y cambio al día</small>', `<input type="search" data-a="find" placeholder="Buscar" value="${esc(o.find)}" aria-label="Buscar en las existencias"><ul class="list">${rows}</ul>`)
    + part('Tus palancas', slider('tax', 'Impuestos', s.tax * 100, 0, 40, 1, pct(s.tax), 'De cada compra y sueldo, a la caja. Suben el enfado') + slider('subsidy', 'Ayuda a la compra', s.subsidy * 100, 0, 80, 5, pct(s.subsidy), 'Lo paga la caja') + slider('cap', 'Tope de precio', s.cap * 10, 10, 30, 1, `×${num(s.cap, 1)}`, 'Bajo: nadie paga de más, pero se vacía antes') + slider('wage', 'Sueldo diario', s.wage, 2, 24, 1, num(s.wage)))
    + part('Canal', `<p>${s.surge ? riada(s) : `La presa está al ${num(s.canal.level[0])} %`}.</p>${button('panel', 'Llevar el canal', { v: 'canal' })}`)
    + part('Negocios', `<ul class="list">${biz.map((b) => `<li><button data-a="see" data-v="${b.id}"><span>${place(s, b)}</span><b>${num(b.cash)}</b><em>${b.why && b.why !== 'En pausa' ? b.why : ''}</em></button></li>`).join('')}</ul>`);
}
const riada = (s: State) => (surging(s) ? `La riada pasa ahora. Durará ${hours((s.surge!.until - s.tick) / DAY)} más` : `Llega una riada en ${hours((s.surge!.from - s.tick) / DAY)}`);
/** The canal seen from the side: four steps, how full each one is and its sluice. */
function stairs(s: State): string {
  const W = 78, H = 30, l = REACH.map((r, i) => {
    const x = i * W, y = 14 + i * 22, v = Math.min(1.35, s.canal.level[i] / 100), top = y + H - v * 24, g = s.canal.gate[i], over = v > 1, w = Math.min(9, 1 + s.canal.flow[i] / 22);
    return `<rect x="${x}" y="${top}" width="${W - 6}" height="${y + H - top}" fill="${over ? '#7FD8DA' : '#3DAFBD'}"/><rect x="${x}" y="${top}" width="${W - 6}" height="2" fill="#E6F6F2"/><path d="M${x} ${y + H}h${W}" stroke="#6C6862" stroke-width="4"/><path d="M${x} ${y + 6}h${W - 8}" stroke="${over ? '#E8442A' : '#59626B'}" stroke-dasharray="3 3"/>`
      + (s.canal.flow[i] > 3 ? `<rect x="${x + W - 1}" y="${y + H - 6}" width="${w}" height="${i < 3 ? Math.max(8, 22 - Math.min(1.35, s.canal.level[i + 1] / 100) * 24 + 26) : 20}" fill="#A8E4E8"/>` : '') + `<rect x="${x + W - 6}" y="${y - 2 - g * 7}" width="5" height="${H}" fill="#F2A900"/><text x="${x + 4}" y="${y + H + 17}" fill="#EAEAE6" font-size="13">${num(s.canal.level[i])} %</text>`;
  }).join('');
  return `<svg class="canal" viewBox="0 0 326 134" role="img" aria-label="${REACH.map((r, i) => `${r.name}, ${num(s.canal.level[i])} %`).join('; ')}">${l}</svg>`;
}
const DOING = [['Guarda agua para el verano', 'Deja pasar lo justo', 'Se vacía en un día y se lleva el lodo'], ['Se llena para las bombas. Es el que antes se sale', 'Va a medio llenar', 'Aguanta una riada, pero las bombas sacan menos']];
export function canal(s: State): string {
  const o = outlook(s), n = o.hit.length, all = s.canal.gate.every((g) => g === 2);
  const uses = (r: number) => ([['pump', 'bomba'], ['mill', 'noria']] as const).map(([k, w]) => [users(s, r, k), w] as const).filter(([q]) => q).map(([q, w]) => `${q} ${w}${q > 1 ? 's' : ''}`).join(' y ');
  return head('Agua', s.surge ? riada(s) : `Hay para ${hours(waterDays(s))}`) + coming(s) + part(`El canal <small>entran ${num(inflow(s))} al día</small>`, stairs(s))
    + part(s.surge ? 'Esta riada' : 'Si viniera una riada', `<p class="${n ? 'neg' : 'pos'}">${n ? `Con todo como está, el agua entraría en ${n === 1 ? 'un edificio' : `${n} edificios`}` : 'Con todo como está, no entraría en ningún edificio'}.</p><div class="row">${button('sluices', 'Abrir las cuatro', { v: 2, off: all, kind: n && !all ? 'main' : undefined })}${button('overlay', 'Ver dónde moja', { v: 'flood' })}</div>${n ? `<div class="opt">${button('tool', 'Trazar un dique', { v: 'wall1' })}<small>Un muro en la orilla también para el agua</small></div>` : ''}`)
    + REACH.map((r, i) => part(`${r.name} <small>${num(s.canal.level[i])} %${uses(i) ? ` · ${uses(i)}` : ''}</small>`, choice(`sluice${i}`, [...SLUICE], s.canal.gate[i], r.gate) + `${jammed(s, i) ? `<p class="neg">Un ariete la ha atrancado. La arreglan en ${hours((s.wild.jam[i] - s.tick) / DAY)}.</p>` : `<p class="dim">${DOING[+(i > 0)][s.canal.gate[i]]}.</p>`}`)).join('');
}
export function fleet(s: State): string {
  const l = needs(s).sort((a, b) => b.urg - a.urg).filter((q) => q.urg > 0.5).slice(0, 4), t = s.citizens.filter((c) => c.job === 'haul' && (c.act === 'haul' || c.carry)).length;
  return head('Transporte', `${t} de ${s.crew.haul} personas llevan algo ahora`) + part('Manos', crew(s))
    + supply(s, (b) => place(s, b)) + part('Lo que más se espera', l.length ? `<ul class="list">${l.map((q) => `<li><button data-a="see" data-v="${q.b.id}">${dot(q.res)}<span>${num(q.n)} ${low(RES_INFO[q.res].name)}</span><em>para ${low(KIND[q.b.kind].name)}</em></button></li>`).join('')}</ul>` : '<p class="dim">Todo servido.</p>')
    + part('Carros', `<ul class="list">${s.carts.map((c, i) => `<li><button data-a="cart" data-v="${c.id}"><span>Carro ${i + 1}</span><b>${num(c.charge)} %</b><em>${c.charging ? 'Cargando' : c.carry ? `Lleva ${num(c.carry.n)} ${low(RES_INFO[c.carry.res].name)}` : c.task ? 'Va a recoger' : 'Libre'}</em></button></li>`).join('')}</ul><div class="row">${button('fleet', 'Hacer un carro', { v: 'cart' })}<small>${bag(FLEET.cart)}</small></div>`)
    + part('Barcazas', `<ul class="list">${s.barges.map((g, i) => `<li><button data-a="barge" data-v="${g.id}"><span>Barcaza ${i + 1}</span><b>${num(Object.values(g.cargo).reduce((a, b) => a + b, 0))}/60</b><em>${doing(s, g)}</em></button></li>`).join('')}</ul><div class="row">${button('fleet', 'Hacer una barcaza', { v: 'barge' })}<small>${bag(FLEET.barge)}</small></div>`)
    + part('Aldeas', `<ul class="list">${s.towns.map((t) => `<li><button data-a="see" data-v="${t.id}"><span>${nameOf(t)}</span><b>${num(t.trust)} %</b><em class="${t.ask && !t.ask.yes ? 'neg' : ''}">${t.ask ? `Piden ${low(RES_INFO[plea(t)!.res].name)}. Quedan ${left(s, t.ask.until)}` : s.barges.some((g) => serves(g, t)) ? 'Hacéis trueque' : mood(t)}</em></button></li>`).join('')}</ul>`)
    + part('Calles', `<p>Rojo: atasco. Una avenida deja pasar el doble de rápido que un camino.</p><div class="row">${button('overlay', 'Ver el tráfico', { v: 'traffic' })}${button('tool', 'Trazar calzada', { v: 'road2' })}</div>`);
}
/** A barge: what it does, its round and, for the stop that is open, what it picks up there. */
function barge(s: State, g: Barge, o: Open): string {
  const l = docks(s), far = g.stops.some((t) => t.take.includes('water') && t.take.includes('meals'));
  const stop = (t: Barge['stops'][number], k: number) => {
    const b = get(s, t.dock); if (!b) return ''; const v = townOf(s, b.id), list = v ? gives(v) : GOODS;
    const open = o.stop === k, sum = t.take.length > 3 ? `${t.take.length} cosas` : t.take.map((r) => low(RES_INFO[r].name)).join(', ');
    return `<li><button data-a="stop" data-v="${k}" aria-expanded="${open}" class="${g.at === k ? 'here' : ''}"><i class="nth">${k + 1}</i><span>${dockName(s, b)}<em>${sum ? `Recoge ${sum}` : 'Solo descarga'}</em></span></button>`
      + (open ? `<div class="stop"><h4>Qué recoge aquí</h4><div class="goods">${list.map((r) => `<button data-a="good" data-v="${r}" class="${t.take.includes(r) ? 'on' : ''}" aria-pressed="${t.take.includes(r)}">${dot(r)}${RES_INFO[r].name}</button>`).join('')}</div><p class="dim">${v ? 'A cambio les deja lo que buscan y tú tengas de sobra' : 'Lo que no recoge aquí y lleva a bordo, lo deja'}.</p><div class="row">${button('see', v ? 'Ver la aldea' : 'Ver el muelle', { v: b.id })}${g.stops.length > 2 ? button('unstop', 'Quitar parada', { v: k, kind: 'warn' }) : ''}</div></div>` : '') + '</li>';
  };
  const ends = [g.stops[0]?.dock, g.stops[g.stops.length - 1]?.dock], more = g.stops.length < 6 ? l.filter((b) => !ends.includes(b.id)) : [];
  return head(`Barcaza ${s.barges.indexOf(g) + 1}`, doing(s, g))
    + part('Ruta', `<ol class="list route">${g.stops.map(stop).join('')}</ol>` + (more.length ? `<h4>Añadir una parada</h4><div class="row">${more.map((b) => button('addstop', dockName(s, b), { v: b.id })).join('')}</div>` : '') + `<h4>Ir a una aldea</h4><div class="row">${s.towns.filter((t) => !serves(g, t)).map((t) => button('trade', nameOf(t), { v: `${g.id},${t.id}` })).join('')}</div><div class="opt">${button('tool', 'Construir otro muelle', { v: 'dock' })}<small>También vale en el canal: la barcaza pasa las compuertas si no están abiertas del todo</small></div>`)
    + part('Órdenes', `<div class="opt">${button('ferry', far ? 'Lleva agua y comida' : 'Llevar agua y comida', { on: far })}<small>${far ? `La gente las compra en el muelle. Allí quedan ${num(ferried(s))}` : 'Quien viva lejos podrá comprarlas en el muelle, también con las puertas cerradas'}</small></div><div class="opt">${button('route', g.on ? 'Dejarla en puerto' : 'Volver a la ruta', { on: !g.on })}<small>${g.on ? 'Descarga y no sale más' : 'Ahora no recoge nada'}</small></div>` + (s.towns.some((t) => serves(g, t)) || g.escort ? stepper('escort', 'Escolta', g.escort, `${aboard(s, g).length} a bordo. Son guardias: faltarán en el muro`) : ''))
    + part('Carga', bar('A bordo', laden(g) / HOLD, false, `${num(laden(g))} de ${HOLD}`) + bag(g.cargo));
}
/** A village: what it asks, what it swaps, and which barge goes there. */
function village(s: State, t: Town): string {
  const q = TOWNS[t.kind], p = plea(t), g = s.skiffs.find((z) => z.town === t.id && z.people > 0), beds = s.buildings.reduce((n, b) => n + (b.tier ? KIND[b.kind].beds ?? 0 : 0), 0) - s.citizens.length, on = s.barges.find((z) => serves(z, t));
  const ask = p && t.ask ? `<article class="crowd" style="--flag:#F2A900"><h4>Piden ayuda<b>${left(s, t.ask.until)}</b></h4><p class="say">«${p.voice}.»</p>${bar(`${RES_INFO[p.res].name} que ha llegado`, t.ask.got / p.n, t.ask.yes, `${num(t.ask.got)} de ${p.n}`)}`
    + (t.ask.yes ? `<p class="dim">${short(s, p.res, true) ? `En casa queda muy poco de ${low(RES_INFO[p.res].name)}: no sale nada hasta que haya más` : on ? `${doing(s, on)}. Hasta entonces, ${low(RES_INFO[p.res].name)} es un regalo: no cuenta para el trueque` : 'Ninguna barcaza va allí'}.</p>`
      : `<div class="opt">${button('help', 'Prometer ayuda', { v: t.id, kind: 'main' })}<small>Una barcaza irá hasta allí. Si llega a tiempo, no lo olvidan. Si no, tampoco</small></div><div class="opt">${button('nohelp', 'No podemos', { v: t.id })}<small>Algunos dejarán la aldea y vendrán a tu muelle</small></div>`) + '</article>' : '';
  const come = g ? `<article class="crowd" style="--flag:#7CC4D8"><h4>Vienen a tu muelle<b>${g.people}</b></h4><p>Huyen ${g.from}.${g.sick ? ' Alguien viene con fiebre.' : ''} ${beds >= g.people ? `Tienes ${beds} camas libres` : `Solo tienes ${Math.max(0, beds)} camas libres: el resto dormirá al raso`}.</p>`
    + (g.yes ? '<p class="dim">Les has dicho que sí.</p>' : `<div class="opt">${button('admit', 'Acogerlos', { v: g.id, kind: 'main' })}<small>${g.people} bocas más y ${g.people * 2} manos más</small></div><div class="opt">${button('turn away', 'Que sigan su camino', { v: g.id })}<small>Tu gente lo verá desde el muelle</small></div>`) + '</article>' : '';
  const best = lacks(t).filter((r) => !short(s, r)).sort((a, b) => wanted(t, b) * pays(t, b) - wanted(t, a) * pays(t, a))[0] ?? lacks(t)[0];
  return head(nameOf(t), mood(t)) + `<p class="lead">${KIND[t.kind].text}.</p>` + (ask || come ? part('Ahora', ask + come) : '')
    + part('Trueque', `<h4>Te dan</h4><ul class="list">${gives(t).map((r) => `<li class="flat">${dot(r)}<span>${RES_INFO[r].name}<small>10 por ${num((10 * charges(t, r)) / pays(t, best))} de ${low(RES_INFO[best].name)}</small></span><b>${num(Math.floor(has(t.stock, r)))}</b></li>`).join('')}</ul><h4>Buscan</h4><ul class="list">${lacks(t).map((r) => `<li class="flat">${dot(r)}<span>${RES_INFO[r].name}${short(s, r) ? '<small>En casa no sobra: no se manda</small>' : ''}</span><b>${wanted(t, r)}</b></li>`).join('')}</ul>${t.owed > 1 ? `<p class="pos">Te deben ${gives(t).map((r) => [Math.floor(t.owed / charges(t, r)), r] as const).filter(([n]) => n >= 1).map(([n, r]) => `${n} de ${low(RES_INFO[r].name)}`).join(' o ') || 'un poco'}. ${gives(t).some((r) => buys(t, r) >= 1) ? 'Lo recoge la próxima barcaza' : 'Ahora no les queda nada que dar'}.</p>` : ''}`)
    + part('Quién va', s.barges.map((z, k) => `<div class="opt">${button('trade', serves(z, t) ? `Que la barcaza ${k + 1} deje de venir` : `Mandar la barcaza ${k + 1}`, { v: `${z.id},${t.id}`, on: serves(z, t), kind: on ? undefined : 'main' })}<small>${serves(z, t) ? doing(s, z) : feeder(s, z) ? '<span class="neg">Hay quien bebe de lo que lleva: esperarán más</span>' : `Ahora hace ${z.stops.length} paradas. Con una más tardará más en volver a cada muelle`}</small></div>`).join('') || '<p>No tienes ninguna barcaza.</p>') .replace(/$/, '')
    + part('Confianza', bar('Se fían de ti', t.trust / 100, t.trust < 25) + `<p class="${friend(t) ? 'pos' : 'dim'}">${friend(t) ? '' : 'Desde el 65 %: '}${friend(t) ? q.friend : q.friend[0].toLowerCase() + q.friend.slice(1)}.</p><p class="dim">Sube con el trueque y, sobre todo, ayudando a tiempo. Cuanta más hay, mejor es el cambio.</p>`);
}
const SURE = (v: number) => (v > 70 ? '<b class="pos">Debería bastar.</b>' : v > 15 ? '<b>Irá justo y habrá heridos.</b>' : '<b class="neg">No van a poder.</b>');
/** Raiders: who they are after, when they get there and the three things you can do. */
function raider(s: State, r: Raider): string {
  const g = escortFor(s, r), n = crewFor(s), on = g ? aboard(s, g).length : 0, t = townOf(s, r.prey), lit = Object.keys(r.hold).length > 0, sent = !!g && r.sent === g.id, k = g ? s.barges.indexOf(g) + 1 : 0;
  const now = r.phase === 'away' ? 'Se marchan' : `Van a por ${preyName(s, r)}`, eta = comes(s, r);
  return head('Saqueadores', now) + part('Qué se sabe', `<p>${r.phase === 'away' ? 'Ya no son un peligro' : eta > 30 ? `Llegan en unas ${hours(eta / DAY)}` : 'Están encima'}. Son ${r.crew} y solo atacan en mar abierto: junto a la costa, nadie corre peligro.</p>${bar('Fuerza', r.hp / r.maxHp, true, `${num(Math.max(0, r.hp))} de ${r.maxHp}`)}${lit ? `<h4>Llevan</h4>${bag(r.hold)}` : ''}`)
    + (r.phase === 'away' ? '' : part('Qué haces', `<div class="opt">${button('defend', sent ? (on ? `La escolta va a bordo: ${on}` : 'La escolta va hacia el muelle') : t ? `Defender ${nameOf(t)}` : 'Darle escolta', { v: r.id, on: sent, off: !g || !n, kind: sent ? undefined : 'main' })}<small>${!g ? 'No tienes ninguna barcaza' : !n ? (s.crew.guard ? 'La guardia está herida o agotada' : 'No hay nadie de guardia. Se reparte en Gente') : sent ? `${doing(s, g)}` : `${SURE(odds(r, n))} Suben ${n} ${n === 1 ? 'guardia' : 'guardias'} a la barcaza ${k}. En el muro ${s.crew.guard - n === 1 ? 'queda 1' : `quedan ${Math.max(0, s.crew.guard - n)}`}${late(s, r) ? `. <span class="neg">${s.foes.length ? 'Y os están atacando por tierra' : `El próximo ataque por tierra llega en ${hours((s.nextWave - s.tick) / DAY)}: no habrán vuelto`}</span>` : '. Volverán antes del próximo ataque por tierra'}`}</small></div>`
      + `<div class="opt">${button('harbor', s.harbor ? 'Las barcazas están a puerto' : 'Barcazas a puerto', { on: s.harbor })}<small>${s.harbor ? 'Vuelven solas cuando pase el peligro' : `No arriesgas nada, pero nadie irá a las aldeas${t ? ` y ${nameOf(t)} se queda sola` : '. Si no os encuentran, irán a por una aldea'}`}</small></div>`
      + (r.told ? '' : `<div class="opt">${button('let', 'Que pase lo que tenga que pasar', { v: r.id })}<small>${t ? 'Se llevarán lo suyo y alguien huirá a tu muelle' : `Se llevarán hasta ${r.crew * 10} de lo que cargue`}</small></div>`)));
}
/** Which barges call at a dock. */
function calls(s: State, b: Building): string {
  const l = s.barges.filter((g) => g.stops.some((t) => t.dock === b.id)), n = waiting(s, b);
  return part('Barcazas', (l.length ? `<ul class="list">${l.map((g) => `<li><button data-a="barge" data-v="${g.id}"><span>Barcaza ${s.barges.indexOf(g) + 1}</span><em>${doing(s, g)}</em></button></li>`).join('')}</ul>` : '<p>Ninguna para aquí todavía.</p>' + `<div class="row">${s.barges.map((g, k) => button('barge', `Cambiar la ruta de la ${k + 1}`, { v: g.id })).join('')}</div>`) + `<p class="${n ? 'neg' : 'dim'}">${n ? `${n} hacen cola. ` : ''}${berths(b) > 1 ? 'Caben dos a la vez.' : 'Cabe una a la vez. Mejorado a reforzado caben dos.'}</p>`);
}
const crew = (s: State) => stepper('haul', 'Llevar cosas', s.crew.haul, 'Sin ellas, nada llega a ningún sitio') + stepper('build', 'Construir y reparar', s.crew.build, 'Obras, mejoras y poda') + stepper('guard', 'Guardia', s.crew.guard, 'Reparan el muro y plantan cara') + `<p class="dim">El resto trabaja: ${s.citizens.filter((c) => c.job === 'work' && c.work).length} con puesto y ${s.citizens.filter((c) => c.job === 'work' && !c.work).length} sin él.</p>`;

const RANK: Record<Group['phase'], number> = { ask: 0, strike: 1, promise: 2, pact: 3 };
/** One group: who they are, what they want, what you can answer and what comes of it. */
function crowd(s: State, g: Group): string {
  const t = TOPICS[g.topic], a = ASKS[g.ask], w = way(s, g), n = members(s, g).length, who = speaker(s, g), need = trustNeeded(s, g), left = hours(Math.max(0.04, (g.until - s.tick) / DAY)), less = a.half(g.n), ok = met(s, g), v = a.now(s, g);
  const now = g.phase === 'ask' ? `Esperan respuesta ${left} más` : g.phase === 'strike' ? `No trabajan. Volverán en ${left}` : g.phase === 'pact' ? `Hay trato. Tiene que durar ${left} más` : ok ? 'Conseguido. Falta que dure unas horas' : `Lo prometiste. Quedan ${left}`;
  const act = w.build ? button('tool', w.text, { v: w.build === 'wall' ? 'wall1' : w.build, kind: 'main' }) : w.panel === 'people' ? '' : button('panel', w.text, { v: w.panel, kind: 'main' });
  const reply = g.phase === 'ask' || g.phase === 'strike';
  return `<article class="crowd" style="--flag:${t.color}"><h4>${t.name}<b>${n}</b></h4><p class="say">«${t.voice}.»</p>${who ? `<button data-a="who" data-v="${who.id}" class="link">${who.name}, su portavoz</button>` : ''}<p>Piden <b>${wants(g)}</b>.</p>`
    + (g.ask === 'force' || g.ask === 'near' || a.low && g.phase === 'pact' ? '' : a.low ? `<p class="dim">Ahora: ${a.show(v)}</p>` : bar('Ahora', progress(s, g), !ok, `${a.show(v)} de ${a.show(g.n)}`)) + `<p class="${g.phase === 'strike' ? 'neg' : ok && !reply ? 'pos' : 'dim'}">${now}.</p>`
    + (reply ? `<div class="opt">${button('yes', 'Prometerlo', { v: g.id, kind: 'main' })}<small>${g.ask === 'force' ? 'Tres días sin mandar a la guardia' : `Tienes ${hours(a.days)}. Si no cumples, se plantan y no lo olvidan`}</small></div><div class="opt">${button('half', 'A medias', { v: g.id, off: g.half || s.legitimacy < need })}<small>${g.half ? 'Ya cedieron una vez' : s.legitimacy < need ? `Con menos del ${need} % de apoyo no aceptan` : `${less === g.n ? `Lo mismo, con ${hours(a.days * 2)}` : `Basta con ${ASKS[g.ask].text(less, g)}`}. Un tercio se irá sin conformarse`}</small></div>${g.phase === 'ask' ? `<div class="opt">${button('no', 'Decir que no', { v: g.id, kind: 'warn' })}<small>${strikers(s, g)} personas dejan de trabajar medio día</small></div>` : ''}` : g.phase === 'promise' && !ok ? `<div class="opt">${act}</div>` : '') + '</article>';
}
const FROM = { near: 'Contagio de cerca', sludge: 'Lodo en la calle', cold: 'Casas frías', rations: 'Comer solo raciones' };
function sick(s: State): string {
  const n = s.citizens.filter((c) => c.sick > 0).length, safe = s.citizens.filter((c) => c.immune >= s.tick).length, l = fever(s), r = remedy(s), dead = (Object.keys(CAUSES) as Cause[]).filter((k) => s.died[k]).sort((a, b) => s.died[b]! - s.died[a]!);
  return part('Salud', `<p>${n ? `${n === 1 ? 'Una persona tiene' : `${n} personas tienen`} fiebre. En cama se cura en un día` : 'Nadie tiene fiebre'}.${safe ? ` ${safe === 1 ? 'Una ya la pasó y está' : `${safe} ya la pasaron y están`} a salvo unos días.` : ''}</p>`
    + (n && l.length ? `<h4>De dónde viene</h4>${l.map((q) => bar(FROM[q.why], q.share, q === l[0])).join('')}<div class="opt">${r.order ? button(r.order, r.do) : button('tool', r.do, { v: r.build })}<small>${r.text}</small></div>` : '')
    + (dead.length ? `<h4>De qué han muerto</h4><ul class="list">${dead.map((k) => `<li class="flat"><span>${CAUSES[k][0].toUpperCase()}${CAUSES[k].slice(1)}</span><b>${s.died[k]}</b></li>`).join('')}</ul>` : ''));
}
/** What goes from mouth to mouth. */
function mouths(s: State): string {
  const l = talk(s).slice(0, 4); if (!l.length) return '';
  return part('De boca en boca', `<ul class="list">${l.map((q) => `<li class="flat"><span>${MEMORY[q.kind].text}<small>${q.lived === 1 ? 'Lo vivió 1' : `Lo vivieron ${q.lived}`}, ${q.told === 1 ? '1 lo sabe' : `${q.told} lo saben`} de oídas</small></span></li>`).join('')}</ul>`);
}
export function people(s: State): string {
  const u = s.unrest, l = causes(s), cost = listenCost(s), top = [...s.citizens].sort((a, b) => b.grief - a.grief).slice(0, 8), bad = l.filter((c) => c.w > 0).slice(0, 4), good = l.filter((c) => c.w < 0).slice(-2);
  return head('Gente', `${s.citizens.length} personas · ${s.dead ? `${s.dead} muertes` : 'nadie ha muerto'}`) + (s.groups.length ? part('Qué piden', [...s.groups].sort((a, b) => RANK[a.phase] - RANK[b.phase]).map((g) => crowd(s, g)).join('')) : '') + sick(s) + part('Apoyo', bar('Te apoyan', s.legitimacy / 100, s.legitimacy < 50) + `<ol class="ladder">${UNREST.map((q, i) => `<li class="${i === u.stage ? 'on' : ''}">${q.name}</li>`).join('')}</ol><p>${UNREST[u.stage].text}.${u.stage ? ` Tiene motivos el ${pct(u.share)}.` : ''}</p>`)
    + part('Qué recuerdan', (bad.length ? `<ul class="list">${bad.map((c) => `<li class="flat"><span>${MEMORY[c.kind].text}</span><b>${c.n}</b></li>`).join('')}</ul>` : '<p class="dim">Nada que reprochar.</p>') + (good.length ? `<p class="pos">A favor: ${good.map((c) => `${low(MEMORY[c.kind].text)} (${c.n})`).join(', ')}.</p>` : ''))
    + mouths(s) + part('Qué puedes hacer', `<div class="opt">${button('listen', 'Escuchar y compensar', { off: !cost || s.treasury < cost, kind: 'main' })}<small>${cost ? `Cuesta ${cost}. Baja el enfado de verdad` : 'Nadie lo necesita ahora'}</small></div><div class="opt">${button('disperse', 'Disolver a la fuerza', { off: u.stage < 2, kind: 'warn' })}<small>Gratis y funciona hoy. Lo recordarán seis días</small></div>`)
    + part('Manos', crew(s)) + part('Quién está peor', `<ul class="list">${top.map((c) => `<li><button data-a="who" data-v="${c.id}"><span>${c.name}</span><b class="${angry(c) ? 'neg' : ''}">${num(c.grief)}</b><em>${c.memory[0] ? MEMORY[c.memory[0].kind].text : ''}</em></button></li>`).join('')}</ul>`);
}
export function lab(s: State, o: Open): string {
  return head('Laboratorio', 'Fuerza lo que quieras y mira qué se rompe') + part('Estación', choice('season', SEASONS.map((q) => q.name), seasonOf(s), 'Estación') + `<p class="dim">Sol ×${num(SEASONS[seasonOf(s)].solar, 2)} · viento ×${num(SEASONS[seasonOf(s)].wind, 2)} · canal ×${num(SEASONS[seasonOf(s)].water, 2)} · cosecha ×${num(SEASONS[seasonOf(s)].growth, 2)}</p>`)
    + part('Desastres', `<div class="row">${button('storm', s.storm ? `Temporal: ${hours(s.storm / DAY)}` : 'Temporal', { off: s.storm > 0 })}${button('surge', s.surge ? 'Riada en marcha' : 'Riada', { off: !!s.surge })}${button('raid', s.raiders.length ? 'Saqueadores en el mar' : 'Saqueadores', { off: s.raiders.length > 0 })}${button('blackout', s.blackout ? `Apagón: ${hours(s.blackout / DAY)}` : 'Apagón', { off: s.blackout > 0 })}</div>`)
    + part('Oleada de prueba', slider('size', 'Cuántos', o.size, 2, 40, 1, String(o.size)) + choice('beast', ['Mezcla', ...BEASTS.map((b) => b.short[0].toUpperCase() + b.short.slice(1))], o.beast, 'Quiénes') + choice('side', ['Sur', 'Norte', 'Playa'], o.side, 'Por dónde') + `<div class="row">${button('wave', 'Lanzar', { kind: 'main' })}${button('auto', s.autoWaves ? 'Oleadas solas: sí' : 'Oleadas solas: no', { on: s.autoWaves })}</div><p class="dim">Las levas salen siempre del mar.${s.autoWaves && s.nextWave > s.tick ? ` La próxima, en ${hours((s.nextWave - s.tick) / DAY)}.` : ''}</p>`);
}
/** What is kept of this city, and how to begin another. */
export const games = (s: State, o: Open): string => head('Partidas', `Día ${dayOf(s)} · ${s.citizens.length} personas · ${pct(s.green)} verde`) + part('Guardar y traer', `<div class="row"><input type="number" data-a="seed" value="${s.seed}" min="1" max="999999" aria-label="Semilla del mapa">${button('new', o.sure === 'new' ? '¿Seguro? Se pierde esta' : 'Mundo nuevo', { kind: o.sure === 'new' ? 'warn' : undefined })}</div><div class="row">${button('copy', 'Copiar partida')}${button('loader', 'Pegar partida', { on: o.load })}</div>${o.load ? `<textarea data-a="text" rows="3" placeholder="Pega aquí el texto copiado" aria-label="Texto de la partida"></textarea>${button('load', 'Cargar', { kind: 'main' })}` : ''}${o.note ? `<p role="status">${esc(o.note)}</p>` : '<p class="dim">Se guarda sola en este aparato cada medio minuto.</p>'}`);
export const log = (s: State, o: Open): string => head(`Día ${dayOf(s)} · año ${yearOf(s)}`, daily(s)) + story(s, (t) => when(s, t)) + part('Qué ha pasado', !s.log.length ? '<p class="dim">Nada todavía. Cuando pase algo, tócalo aquí y te llevo.</p>' : `<ul class="list">${s.log.slice(0, 40).map((l) => `<li><button data-a="spot" data-v="${l.x},${l.y}" class="${l.tone}"><span>${esc(l.text)}</span><em>${when(s, l.t)}</em></button></li>`).join('')}</ul>`);

export function zones(s: State, o: Open): string {
  const p = s.policy[o.zone], n = s.citizens.filter((c) => zoneOf(s, get(s, c.home)) === o.zone).length;
  const l = changes(s, (b) => place(s, b)), some = s.buildings.some((b) => turned(b) || turning(b));
  return head('Barrios', 'Pinta el suelo y pon normas a quien viva ahí') + (some ? l : '') + part('Qué pintas', `<div class="zones">${ZONES.map((z, i) => button('zone', `<i class="dot" style="background:${z.color || '#5A626B'}"></i>${i ? z.name : 'Borrar'}`, { v: i, on: i === o.zone })).join('')}</div>`)
    + (o.zone ? part(`Normas en ${low(ZONES[o.zone].name)}`, `<p class="dim">${n ? `Viven aquí ${n} personas` : 'No vive nadie aquí'}.</p><div class="row">${button('curfew', p.curfew ? 'Toque de queda: sí' : 'Toque de queda: no', { on: p.curfew })}</div>${o.zone === 6 ? '<p>Quien tenga fiebre aquí no contagia a nadie. Pinta la clínica y sus casas.</p>' : ''}<p class="dim">De 21 a 6 h nadie sale. Quien necesite comprar lo recordará.</p>` + '<h4>Reparto</h4>' + choice('ration', ['Normal', 'Media ración', 'Gratis'], p.ration, 'Reparto') + slider('ztax', 'Impuesto añadido', p.tax * 100, -20, 40, 5, `${p.tax > 0 ? '+' : ''}${pct(p.tax)}`) + '<h4>Reparar aquí</h4>' + choice('repair', ['Al final', 'Normal', 'Primero'], p.repair, 'Prioridad de reparación')) : '') + (some ? '' : l);
}

export function inspect(s: State, q: NonNullable<Pick>, o: Open): string {
  if (q.type === 'building') { const b = get(s, q.id); return b ? house(s, b, o) : ''; }
  if (q.type === 'fallen') { const f = s.fallen.find((x) => x.id === q.id); return f ? ruins(s, f, o) : ''; }
  if (q.type === 'citizen') { const c = s.citizens.find((x) => x.id === q.id); return c ? person(s, c) : ''; }
  if (q.type === 'cart') { const c = s.carts.find((x) => x.id === q.id); return c ? head('Carro', c.charging ? 'Cargando junto a la casa común' : c.path.length ? 'De camino' : 'Parado') + part('Batería', bar('Carga', c.charge / 100, c.charge < 25)) + part('Lleva', c.carry ? bag({ [c.carry.res]: c.carry.n }) : '<p class="dim">Nada.</p>') + (c.task ? part('Encargo', `<p>${num(c.task.n)} ${low(RES_INFO[c.task.res].name)}: de ${low(KIND[get(s, c.task.from)?.kind ?? 'pile'].name)} a ${low(KIND[get(s, c.task.to)?.kind ?? 'pile'].name)}</p>`) : '') : ''; }
  if (q.type === 'foe') { const f = s.foes.find((x) => x.id === q.id); return f ? creature(s, f) : ''; }
  if (q.type === 'raider') { const r = s.raiders.find((x) => x.id === q.id); return r ? raider(s, r) : ''; }
  if (q.type === 'barge') { const g = s.barges.find((x) => x.id === q.id); return g ? barge(s, g, o) : ''; }
  if (q.type === 'scar') { const z = s.scars.find((x) => x.id === q.id); return z ? scar(s, z, o.sure) : ''; }
  return tile(s, q.id);
}
/** What fell: what it gave, what it costs, and whether it goes first. */
function ruins(s: State, f: Fallen, o: Open): string {
  const cost = price(f), more = worst(s).filter((q) => q !== f), n = it(f.kind), out = o.sure === `clear${f.id}`;
  return head(KIND[f.kind].name, `En ruinas, ${when(s, f.t)}`) + `<p class="lead">${did(f)}.</p>`
    + part(`Volver a levantar${n}`, `<p>Queda igual que estaba y cuesta la mitad: el resto se aprovecha de los escombros.</p><p>${bag(cost)}</p><div class="col">${button('raise', `Levantar${n} primero`, { v: f.id, kind: 'main' })}${button('raise', 'Cuando se pueda', { v: `${f.id},slow` })}${button('clear', out ? 'Sí, quitar los escombros' : 'Quitar los escombros', { v: f.id, kind: 'warn' })}</div><p class="dim">Primero: se lleva las manos y el material antes que ninguna otra obra.</p>`)
    + (more.length ? part('También cayeron', `<ul class="list">${more.slice(0, 6).map((q) => `<li><button data-a="ruin" data-v="${q.id}"><span>${KIND[q.kind].name}</span><em>${did(q)}</em></button></li>`).join('')}</ul>`) : '');
}
function house(s: State, b: Building, o: Open): string {
  const v = townOf(s, b.id); if (v) return village(s, v);
  const k = KIND[b.kind], no = cannotUpgrade(b), next = TIERS[Math.min(4, b.tier + 1)], who = s.citizens.filter((c) => c.work === b.id), live = s.citizens.filter((c) => c.home === b.id);
  const site = b.site ? part(b.tier ? `Mejorando a ${low(TIERS[b.site.to].name)}` : 'En obras', (Object.keys(b.site.need) as Res[]).map((r) => bar(RES_INFO[r].name, has(b.site!.got, r) / b.site!.need[r]!, false, `${num(has(b.site!.got, r))} de ${b.site!.need[r]}`)).join('') + bar('Obra', b.site.progress / b.site.work, false)) : '';
  const work = b.tier > 0 && k.recipes && b.kind !== 'pile' ? part('Producción', (b.why ? chain(s, b) : `<p class="pos">Al ${pct(b.eff)}</p>`) + recipes(b.kind)) : '';
  const facts = [k.slots && b.tier ? `${b.staff} de ${k.slots} puestos` : '', k.beds ? `${live.length} de ${k.beds} camas` : '', k.power && b.tier ? `${num(powerNeed(s, b), 1)} kW, le llega el ${pct(b.power)}` : '', b.tier && ['purifier', 'greenhouse', 'bakery', 'clinic'].includes(b.kind) ? `presión del ${pct(pressure(s, b))}` : '', b.kind === 'battery' ? `Entre todas guardan el ${pct(s.battery / Math.max(1, batteryMax(s)))}` : '', k.store ? `${num(stored(b))} guardadas de ${k.store}` : '', b.kind === 'mill' && b.tier ? `da ${num(k.gen! * b.eff * TIERS[b.tier].eff, 1)} kW` : '', b.kind === 'pump' ? (basin(s, b) < 0 ? 'bebe del mar: saca la mitad' : `bebe del ${low(REACH[basin(s, b)].name).replace('presa', 'embalse')}, al ${num(s.canal.level[basin(s, b)])} %`) : ''].filter(Boolean);
  const now = turned(b);
  return head(b.kind === 'dock' ? dockName(s, b) : now ? now.name : place(s, b), now ? `${place(s, b)} · ${low(TIERS[b.tier].name)}` : b.tier ? TIERS[b.tier].name : 'Plano') + `<p class="lead">${k.text}.</p>${facts.length ? `<p>${facts.join(' · ')}</p>` : ''}` + spores(b) + field(s, b) + district(s, b) + tank(s, b) + change(s, b) + site + work
    + part('Estado', bar('Aguante', b.hp / b.maxHp, b.hp < b.maxHp * 0.5) + (b.kind === 'solar' ? bar('Placas', b.cond / 100, b.cond < 55) : '') + (b.tier >= 3 ? bar('Verde', b.bio / 100, b.bio >= 99, `${num(b.bio)} %`) + (b.tier === 4 ? '<p class="dim">Si llega al 100 % agrieta el hormigón. Lo podan solos si hay manos libres para construir.</p>' : '') : ''))
    + told(s, b) + part('Dentro', bag(b.stock)) + (b.kind === 'dock' && b.tier ? calls(s, b) : '')
    + (k.business && b.tier ? part('Negocio', `<p>En caja ${num(b.cash)}</p>${(k.sells ?? []).map((r) => `<p>${dot(r)}${RES_INFO[r].name}: ${num(b.prices[r] ?? RES_INFO[r].price, 1)} <span class="dim">normal ${num(RES_INFO[r].price, 1)}</span></p>`).join('')}${b.ledger.length ? `<ul class="list">${b.ledger.slice(0, 4).map((l) => `<li class="flat"><span>${l.text}</span><b class="${l.cash < 0 ? 'neg' : 'pos'}">${l.cash > 0 ? '+' : ''}${num(l.cash)}</b></li>`).join('')}</ul>` : ''}${k.sells ? `<div class="opt">${button('requisition', 'Requisar')}<small>Va a la casa común. Quien trabaja aquí lo recordará</small></div>` : ''}`) : '')
    + (b.kind === 'pile' ? '' : part('Órdenes', '<h4>Prioridad de luz, manos y material</h4>' + choice('priority', ['Baja', 'Normal', 'Alta'], b.priority, 'Prioridad') + (b.tier ? '<h4>Funcionamiento</h4>' + choice('mode', ['En marcha', 'Pausa', 'Cuarentena'], ['on', 'pause', 'quarantine'].indexOf(b.mode), 'Funcionamiento') : '') + (k.recipes && b.tier ? slider('throttle', 'Ritmo', b.throttle * 100, 20, 100, 10, pct(b.throttle)) : '') + (b.tier && (k.recipes || k.store || b.kind === 'cistern') ? slider('floor', 'Guardar siempre aquí', b.floor, 0, 60, 5, num(b.floor), 'Nadie se lleva lo que quede por debajo') : '') + (b.tier ? button('pin', b.pin ? 'Reparar primero: sí' : 'Reparar primero: no', { on: b.pin }) : '')))
    + (b.kind === 'pile' ? '' : part('Mejorar', (b.tier < 4 && !b.site ? `<div class="opt">${button('upgrade', `Subir a ${low(next.name)}`, { off: !!no, kind: 'main' })}<small>${no || `${bag(UPGRADE[b.tier + 1])}${next.text}`}</small></div>` : b.site && b.tier ? button('downgrade', 'Dejar la mejora') : b.tier === 4 ? '<p class="dim">No puede mejorar más.</p>' : '') + (b.tier > 1 && !b.site ? `<div class="opt">${button('downgrade', `Volver a ${low(TIERS[b.tier - 1].name)}`)}<small>Devuelve la mitad de lo que costó</small></div>` : '') + (b.kind === 'command' ? '' : `<div class="opt">${button('salvage', o.sure === `raze${b.id}` ? 'Sí, derribar' : 'Derribar', { kind: 'warn' })}<small>Queda la mitad del material y todo lo de dentro</small></div>`)))
    + (who.length ? part('Trabajan aquí', `<div class="row">${who.map((c) => button('who', c.name, { v: c.id })).join('')}</div>`) : '');
}
const DOES: Record<Citizen['act'], string> = { idle: 'No tiene nada que hacer', eat: 'Va a comer', drink: 'Va a beber', rest: 'Descansa', heal: 'Va a la clínica', work: 'Trabaja', haul: 'Lleva cosas', build: 'Construye', fix: 'Repara', protest: 'Corta la calle', riot: 'Rompe cosas', meet: 'Está con su grupo', board: 'Escolta una barcaza', flee: 'Huye', store: 'Guarda lo que lleva' };
const JOB: Record<Citizen['job'], string> = { haul: 'Lleva cosas', build: 'Construye y repara', guard: 'Guardia', work: 'Trabaja' };
function person(s: State, c: Citizen): string {
  const b = get(s, c.work), h = get(s, c.home), p = policyOf(s, c);
  const g = s.groups.find((q) => q.id === c.group);
  return head(c.name, `${b ? `${KIND[b.kind].name}` : JOB[c.job]} · ${DOES[c.act]}`)
    + (g ? `<div class="opt">${button('panel', `${g.lead === c.id ? 'Habla por' : 'Está con'} ${low(TOPICS[g.topic].name[0])}${TOPICS[g.topic].name.slice(1)}`, { v: 'people' })}</div>` : '')
    + part('Cómo está', bar('Hambre', c.hunger / 100, c.hunger > 70) + bar('Sed', c.thirst / 100, c.thirst > 70) + bar('Cansancio', c.fatigue / 100, c.fatigue > 85) + bar('Salud', c.health / 100, c.health < 50) + (c.sick > 0 ? '<p class="neg">Tiene fiebre.</p>' : '') + (c.exposure > 20 ? '<p class="neg">Pasa frío en casa.</p>' : '') + pocket(c))
    + part(`Qué recuerda <small>enfado ${num(c.grief)}</small>`, c.memory.length ? `<ul class="list">${c.memory.map((m) => { const w = weight(s, m); return `<li class="flat"><span>${MEMORY[m.kind].text}<em>${m.told ? `se lo contó ${m.told}, ` : ''}${when(s, m.t)}</em></span><b class="${w < 0 ? 'pos' : 'neg'}">${w > 0 ? '+' : ''}${num(w)}</b></li>`; }).join('')}</ul>` : '<p class="dim">Nada todavía.</p>')
    + part('Vida', `<p>Lleva ${num(c.cash)} encima.</p><p>${h ? `Vive en ${low(place(s, h))}${zoneOf(s, h) ? `, barrio de ${low(ZONES[zoneOf(s, h)].name)}` : ''}` : 'No tiene casa'}.</p>${p.curfew ? '<p class="neg">Con toque de queda.</p>' : ''}<div class="row">${h ? button('see', 'Ver su casa', { v: h.id }) : ''}${b ? button('see', 'Ver su trabajo', { v: b.id }) : ''}${button('follow', 'Seguir', { v: c.id })}</div>`);
}
const LAND: Record<number, string> = { 0: 'Hierba', 1: 'Playa', [ROCK]: 'Roca', [FERTILE]: 'Tierra buena', [RUINS]: 'Ruinas', [PAVE]: 'Muelle', [CANAL]: 'Canal', [SEA]: 'Mar' };
const GATE_TEXT = ['Pasa todo el mundo, también lo que venga de fuera', 'Se pasa más despacio. No frena a los intrusos', 'De noche no pasa nadie', 'No pasa nadie', 'No pasa nadie y aguanta el doble. Hay que volver a abrirla'];
function tile(s: State, i: number): string {
  const w = s.wall[i], g = s.gate[i], job = s.works.find((q) => q.i === i);
  if (g) return head('Puerta', GATES[g - 1]) + part('Quién pasa', `<div class="col">${GATES.map((t, k) => button('gate', t, { v: k + 1, on: g === k + 1 })).join('')}</div><p>${GATE_TEXT[g - 1]}.</p>`) + part('Estado', bar('Aguante', s.wallHp[i] / wallMax(s, i), s.wallHp[i] < wallMax(s, i) * 0.5)) + past(s, i);
  if (w) return head(WALLS[w].name, `Tramo ${X(i)}, ${Y(i)}`) + part('Estado', bar('Aguante', s.wallHp[i] / wallMax(s, i), s.wallHp[i] < wallMax(s, i) * 0.5, `${num(s.wallHp[i])} de ${num(wallMax(s, i))}`)) + past(s, i) + part('Órdenes', `<div class="col">${w < 3 ? button('rewall', `Subir a ${low(WALLS[w + 1].name)}`, { v: w + 1, kind: 'main' }) : ''}${button('regate', 'Poner una puerta aquí')}${button('unwall', 'Quitar este tramo', { kind: 'warn' })}</div><p class="dim">Para muchos tramos a la vez, usa Construir, Defensa.</p>`);
  return head(LAND[s.ground[i]] ?? 'Terreno', `${X(i)}, ${Y(i)} · altura ${s.elev[i]}`) + (s.road[i] ? part('Calle', `<p>${ROADS[s.road[i]].name}. Tráfico: ${s.traffic[i] > 16 ? 'atascada' : s.traffic[i] > 7 ? 'mucho' : s.traffic[i] > 1 ? 'normal' : 'casi nada'}.</p>`) : '') + (job ? part('Pendiente', `<p>Espera manos y material.</p>${button('unwork', 'Cancelar')}`) : '') + `<p class="lead">${isWater(s, i) ? 'Aquí solo cabe un puente.' : s.ground[i] === ROCK ? 'Sirve para una cantera.' : s.ground[i] === RUINS ? 'Sirve para un desguace.' : 'Se puede construir.'}</p>${land(s, i)}${s.zone[i] ? `<p>Barrio: ${low(ZONES[s.zone[i]].name)}</p>` : ''}`;
}
