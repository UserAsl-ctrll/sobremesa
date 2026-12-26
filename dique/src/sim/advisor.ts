/** Says what is wrong, where it starts and what to do about it. It only reads. */
import { districts, left as lasts, starved } from './supply.ts';
import { asking, suits } from './soil.ts';
import { dryside, forecast, isCistern, sluices } from './thirst.ts';
import { DAY, KIND, RES_INFO, SEASON_DAYS, TOPICS, UNREST, VITAL, WALLS, type Kind, type Recipe, type Res, male, the } from './data.ts';
import { batteryMax, light, narrow, produces, runs, foodDays, waterDays, short, vends } from './economy.ts';

import { dockName, docks, doing, waiting } from './boats.ts';
import { comes, goesOut, preyName } from './sea.ts';
import { verdict } from './defence.ts';
import { did, down, holes, it, lacking, shaky, soon, worst } from './repair.ts';
import { feeder, left, serves, warned } from './towns.ts';
import { nameOf, plea } from './trade.ts';
import { members, met, strikers, wants, way } from './groups.ts';
import { lost } from './flood.ts';
import { hot, leaking, remedy, scrubbing } from './fever.ts';
import { SLUICE, outlook, surging, waterOf } from './hydro.ts';
import { seasonOf } from './time.ts';
import { CURRENTS, HATE, agree, trust } from './rules.ts';
import { RIVAL, WARY, drying, known } from './rival.ts';
import { bill } from './corp.ts';
import { GOAL } from './valley.ts';
import { cannotReady } from './monsters.ts';
import { turned, turning, unsettled } from './drift.ts';
import { cannotStrengthen, forgotten } from './scars.ts';
import { WAYS, cannotGo } from './camp.ts';
import { cannotHunt } from './cunning.ts';
import { inShort, fallen, unanswered } from './tales.ts';
import { SIDES } from './threat.ts';
import { SCHOOL, cannotGrant, cannotTeach, masters, refusing } from './ties.ts';
import { BEASTS, coming, mouldy, roll, type BeastId } from './wild.ts';
import { hours } from './time.ts';
import { GAPS, gaps } from './world.ts';
import { X, Y, has, total, type Building, type Fallen, type State } from './state.ts';

export type Tip = { id: string; urg: number; text: string; do?: string; build?: Kind | 'wall'; barge?: number; see?: number; raid?: number; fell?: number; scar?: number; tale?: number; who?: number; panel?: 'economy' | 'fleet' | 'people' | 'lab' | 'zones' | 'canal' | 'laws' | 'rival' | 'corp' | 'wild' | 'camp' | 'chief' | 'memory'; order?: 'close' | 'open' | 'spill' | 'bridge' | 'ward' | 'scrub' | 'ferry' | 'stop' | 'barge' | 'harbor' | 'raise' | 'mend' | 'pin' | `set${string}` | 'sow' | 'first'; x?: number; y?: number };

/** Follows a missing thing back to where it starts: kitchen, clean water, purifier, raw water, pump, no light. */
export function trace(s: State, b: Building): { b?: Building; res?: Res; why: string }[] {
  const l: { b?: Building; res?: Res; why: string }[] = [], seen = new Set<number>();
  let now: Building | undefined = b;
  while (now && !seen.has(now.id)) {
    const here: Building = now;
    seen.add(here.id); l.push({ b: here, why: here.why });
    const q: Recipe | undefined = KIND[here.kind].recipes?.[here.recipe] ?? KIND[here.kind].recipes?.[0];
    const res: Res | undefined = (q && (Object.keys(q.in) as Res[]).find((r) => has(here.stock, r) < q.in[r]!)) ?? KIND[here.kind].sells?.find((r) => !produces(here, r) && has(here.stock, r) < 1);
    if (!res) break;
    const makers = s.buildings.filter((m) => m.tier > 0 && produces(m, res));
    const live = makers.find((m) => runs(m) && has(m.stock, res) >= 4);
    if (!makers.length) { l.push({ res, why: 'Nadie lo hace' }); break; }
    if (live) { l.push({ res, b: live, why: `Hay en ${KIND[live.kind].name.toLowerCase()}: faltan manos que lo lleven` }); break; }
    l.push({ res, why: '' });
    now = makers.sort((p, q2) => +!!q2.why - +!!p.why)[0];
  }
  return l;
}
export const count = (s: State, k: Kind) => s.buildings.filter((b) => b.kind === k).length;
/** Puts back what fell. */
const again = (f: Fallen) => ({ do: `Levantar${it(f.kind)} primero`, order: 'raise' as const, fell: f.id });
const another = (s: State, k: Kind | null) => { if (!k) return { do: 'Repartir manos', panel: 'people' as const }; const f = s.foes.length ? undefined : worst(s).find((q) => q.kind === k); if (f) return again(f); const n = KIND[k].name.toLowerCase(); return { do: `${!count(s, k) ? 'Construir' : male(k) ? 'Otro' : 'Otra'} ${n}`, build: k }; };
export const openGate = (s: State) => s.gate.some((g) => g > 0 && g < 3);
const planned = (s: State) => s.works.filter((w) => w.what === 'wall').length;

/** What has to move, in words: «Presa a medias, alta cerrada». */
export const sluiceText = (s: State, g: number[]) => { const l = g.map((v, r) => (v === s.canal.gate[r] ? '' : `${['presa', 'alta', 'media', 'baja'][r]} ${SLUICE[v].toLowerCase()}`)).filter(Boolean).join(', '); return `${l[0].toUpperCase()}${l.slice(1)}`; };
export function tips(s: State): Tip[] {
  const l: Tip[] = [], add = (t: Tip) => l.push(t), wd = waterDays(s), fd = foodDays(s), max = batteryMax(s), a = forecast(s);
  if (s.foes.length) {
    const f = s.foes[0];
    if (openGate(s)) add({ id: 'gate', urg: 100, text: 'Entran por las puertas abiertas', do: 'Cerrar puertas', order: 'close', x: f.x, y: f.y });
    else add({ id: 'wave', urg: 80, text: s.foes.every((q) => q.away) ? 'Se retiran' : `Atacan ${roll(s.foes.filter((q) => !q.away).map((q) => q.profile))}`, ...(s.foes.some((q) => !q.away && !cannotReady(s, q.profile as BeastId)) ? { do: 'Qué hacer', panel: 'wild' as const } : { do: 'Ver', x: f.x, y: f.y }) });
    const t = s.buildings.find((b) => b.kind === 'tower' && b.tier > 0 && has(b.stock, 'ammo') < 1);
    if (t) add({ id: 'dry', urg: 85, text: count(s, 'armory') ? 'Una torre no tiene munición' : 'Torre sin munición: nadie la fabrica', do: count(s, 'armory') ? 'Ver' : 'Armería', build: count(s, 'armory') ? undefined : 'armory', x: t.x, y: t.y });
  } else {
    let shut = -1; for (let i = 0; i < s.gate.length; i++) if (s.gate[i] >= 4) shut = i;
    if (shut >= 0 && !s.shut) add({ id: 'shut', urg: 60, text: 'Las puertas siguen cerradas: los carros dan un rodeo', do: 'Abrir puertas', order: 'open' });
  }
  // The signs, while there is still something to be done about them.
  const o = coming(s)[0], kinds = o ? BEASTS.filter((b) => o.list.includes(b.id)) : [];
  const v = o && o === s.omen ? verdict(s) : null, at = v && s.omen!.way!, weak_ = v && v.plan.state !== 'hold' ? v.plan.state : '';
  if (o && !s.foes.length && (weak_ || kinds.some((b) => !cannotReady(s, b.id)))) add({ id: `omen${o.at}${weak_}`, urg: weak_ && weak_ !== 'tight' ? 77 : 72.5, text: `${weak_ ? '' : `${(kinds.at(-1) ?? BEASTS[0]).sign}. `}En ${hours((o.at - s.tick) / DAY)} llegan ${weak_ ? o.list.length : roll(o.list)} por el ${SIDES[o.side]}${weak_ ? `. ${{ tight: 'El muro va justo', fall: 'El muro no aguantará', open: 'Hay un hueco justo ahí' }[weak_]}` : ''}`, do: 'Prepararse', panel: 'wild', ...(at && { x: X(at.i), y: Y(at.i) }) });
  const deal = s.chief?.ask; if (deal) add({ id: `chief${deal.until}`, urg: 76, text: `${s.chief!.name} ${deal.kind === 'toll' ? `pide ${deal.bag.meals} comidas para no atacar` : deal.kind === 'ally' ? `os propone una alianza contra ${RIVAL.name}` : 'ofrece tres días de paz'}`, do: 'Contestar', panel: 'chief' });
  if (s.omen?.eye && !cannotHunt(s)) add({ id: `eye${s.omen.at}`, urg: 73, text: `Un ojeador os mira desde fuera. ${s.omen.trick ? `Vendrán con ${s.omen.trick === 'plates' ? 'chapas contra las torres' : 'humo contra la guardia'}` : 'Si lo pilláis, contará qué piensan hacer'}`, do: 'Ver', panel: 'wild', x: X(s.omen.eye.i), y: Y(s.omen.eye.i) });
  const ally = s.chief?.ally, eye = ally?.eye; if (eye && !cannotHunt(s)) add({ id: `eye${ally.at}`, urg: 73, text: `Un ojeador de ${s.chief!.name} os mira. Si lo pilláis, contará si va en serio`, do: 'Ver', panel: 'chief', x: X(eye.i), y: Y(eye.i) });
  if (ally?.fight) add({ id: `joint${ally.fight}`, urg: 71, text: `${s.chief!.name} y tu gente asaltan ${RIVAL.name}`, do: 'Ver', panel: 'chief' });
  const broke = s.chief?.past?.broke; if (broke !== undefined && s.omen && !s.foes.length && s.tick - broke < DAY / 2) add({ id: `broke${broke}`, urg: 79, text: `${s.chief!.name} os traiciona. Viene por el ${SIDES[s.omen.side]} en ${hours((s.omen.at - s.tick) / DAY)}`, do: 'Prepararse', panel: 'wild' });
  if (ally?.known && ally.plan && !ally.feign && !ally.by) add({ id: `trap${ally.at}`, urg: 77.5, text: `La alianza con ${s.chief!.name} es una trampa. Salís en ${hours((ally.at - s.tick) / DAY)}`, do: 'Decidir', panel: 'chief' });
  if (s.camp && !s.camp.go && !s.foes.length && WAYS.some((k) => !cannotGo(s, k))) add({ id: `camp${s.camp.i}`, urg: 58.7, text: `Sabéis dónde acampan los de fuera. Se irán en ${hours((s.camp.until - s.tick) / DAY)}`, do: 'Decidir', panel: 'camp', x: X(s.camp.i), y: Y(s.camp.i) });
  const mould = mouldy(s); if (mould.length) add({ id: `spore${mould.length}`, urg: mould.some((b) => b.kind === 'greenhouse') ? 70.5 : 60.5, text: mould.length === 1 ? `Esporas en ${the(mould[0].kind)}: no funciona` : `Esporas en ${mould.length} edificios: no funcionan`, do: mould.length === 1 ? 'Ver' : 'Decidir', ...(mould.length === 1 ? { see: mould[0].id } : { panel: 'wild' as const }) });
  // A street full of dead waits for an answer; a bad mend waits until there is something to spare.
  const loss = forgotten(s).find((q) => !q.done); if (loss && !s.foes.length) add({ id: `loss${loss.id}`, urg: 58.5, text: `${loss.name} se llevó a ${loss.n} personas. Los suyos esperan un gesto`, do: 'Decidir', scar: loss.id });
  const t = s.foes.length ? undefined : unanswered(s); if (t) add({ id: `tale${t.id}`, urg: 58.4, text: `${inShort(t)} en el ataque. ${fallen(t).length > 1 ? 'Sus nombres pueden' : 'Su nombre puede'} quedarse en el muro`, do: 'Ver', tale: t.id });
  // Whoever will not go up has something to say, and whoever has held it most has something to teach.
  const no = s.foes.length ? undefined : refusing(s).find((c) => !cannotGrant(s, c.wont!)); if (no) add({ id: `wont${no.id}`, urg: 58.35, text: `${no.name} no quiere volver al muro desde que cayó ${no.wont!.who}. Pide algo`, do: 'Ver', who: no.id });
  const old = s.foes.length || s.school || (s.quiet.school ?? 0) > s.tick ? undefined : masters(s).find((c) => c.stood! > SCHOOL.from && !cannotTeach(s, c)); if (old) add({ id: `teach${old.id}`, urg: 58.25, text: `${old.name} ha aguantado ${old.stood} ataques y puede enseñar a los demás`, do: 'Ver', who: old.id });
  const weak = s.foes.length ? undefined : s.scars.find((q) => !cannotStrengthen(s, q)); if (weak && total(s, 'concrete') > 50) add({ id: `weak${weak.id}`, urg: 58.2, text: `${weak.name}: el remiendo aguanta menos que el resto del muro`, do: 'Ver', scar: weak.id });
  // Something has become something else. What people would rather not have goes first.
  const odd = unsettled(s)[0], d = odd && turned(odd); if (d) add({ id: `turn${odd.id}${d.id}`, urg: d.good ? 47 : 58.3, text: `Hay ${d.one} en ${the(odd.kind)}`, do: 'Decidir', see: odd.id });
  const soon_ = s.buildings.find((b) => turning(b) && !turning(b)!.good); if (soon_) add({ id: `sign${soon_.id}${soon_.drift!.id}`, urg: 46.5, text: `${turning(soon_)!.sign} en ${the(soon_.kind)}`, do: 'Ver por qué', see: soon_.id });
  // The ground asks for something else: one button for all the fields that do.
  const ask = asking(s); if (ask.length) {
    const bad = ask.filter((b) => suits(s, b).foul < 0), weak = ask.filter((b) => suits(s, b).id === 'beans'), l = bad.length ? bad : weak.length ? weak : ask, n = l.length, c = suits(s, l[0]), some = n === 1 ? 'Un campo' : `${n} campos`;
    add({ id: `sow${c.id}${n}`, urg: bad.length ? 61 : weak.length ? 58.8 : 47, text: bad.length ? `${some} con la tierra sucia: pronto no se podrá comer` : weak.length ? `${some} con la tierra agotada: ${n === 1 ? 'da' : 'dan'} casi un tercio menos` : `${some} ya ${n === 1 ? 'puede' : 'pueden'} dar más: la tierra está fuerte`, do: `Sembrar ${c.name.toLowerCase()}`, order: 'sow', see: l[0].id });
  }
  const dirty = total(s, 'tainted'); if (dirty > 14 && !count(s, 'digester')) add({ id: 'tainted', urg: 45, text: `Hay ${Math.round(dirty)} de biomasa contaminada y nadie la limpia`, do: 'Digestor', build: 'digester' });
  if (s.unrest.stage >= 1) add({ id: 'unrest', urg: 40 + s.unrest.stage * 12, text: `${UNREST[s.unrest.stage].name}: ${UNREST[s.unrest.stage].text.toLowerCase()}`, do: 'Qué les pasa', panel: 'people' });
  for (const g of s.groups) {
    const n = members(s, g).length, name = TOPICS[g.topic].name, id = `group${g.id}${g.phase}`, x = X(g.site), y = Y(g.site), share = n / Math.max(1, s.citizens.length);
    if (g.phase === 'ask') add({ id, urg: 59 + share * 25, text: `${name}: ${n} personas piden ${wants(g)}`, do: 'Contestar', panel: 'people', x, y });
    else if (g.phase === 'strike') add({ id, urg: 63 + share * 25, text: `${name}: ${strikers(s, g)} personas no trabajan. Piden ${wants(g)}`, do: 'Contestar', panel: 'people', x, y });
    else if (g.phase === 'promise' && !met(s, g)) { const a = way(s, g), left = (g.until - s.tick) / DAY; add({ id, urg: left < 0.6 ? 74 : 59, text: `Prometiste ${wants(g)}. Quedan ${hours(left)}`, do: a.text, build: a.build, panel: a.panel }); }
  }
  // After an attack: what fell, then the wall, then what will not take another blow.
  if (!s.foes.length) {
    const f = worst(s)[0], h = holes(s), b = shaky(s), back = soon(s) ? ` Volverán en ${hours(soon(s))}` : '';
    if (f) add({ id: `fell${f.id}`, urg: VITAL.includes(f.kind) ? 76 + f.share * 12 : 57 + f.share * 8, text: `${down(f.kind)}. ${did(f)}`, ...again(f), x: f.x, y: f.y });
    if (h.length) add({ id: `holes${s.alarm}`, urg: soon(s) && soon(s) < 1 ? 78 : 71, text: `${h.length === 1 ? 'Queda un hueco' : `Quedan ${h.length} huecos`} en el muro.${back}`, do: h.length === 1 ? 'Cerrarlo' : 'Cerrarlos', order: 'mend', x: X(h[0].i), y: Y(h[0].i) });
    if (b) add({ id: `shaky${b.id}`, urg: 65, text: `${KIND[b.kind].name} al ${Math.round((b.hp / b.maxHp) * 100)} %: otro golpe y cae`, do: `Reparar${it(b.kind)} primero`, order: 'pin', see: b.id, x: b.x, y: b.y });
    for (const q of s.buildings) { const l = q.raised && lacking(s, q); if (l) { add({ id: `wait${q.id}${l.r}`, urg: 70, text: `No se puede levantar ${the(q.kind)}: ${/s$/.test(RES_INFO[l.r].name) ? 'no quedan' : 'no queda'} ${RES_INFO[l.r].name.toLowerCase()}`, do: 'Ver', see: q.id }); break; } }
  }
  for (const k of ['pump', 'purifier', 'greenhouse', 'bakery'] as Kind[]) if (!count(s, k)) add({ id: `lost${k}`, urg: 97, text: `No queda ${male(k) ? 'ningún' : 'ninguna'} ${KIND[k].name.toLowerCase()} en pie`, ...another(s, k) });
  // The long chains: nothing stops the day they break, and a week later there is no way to mend a pump.
  for (const [k, text] of [['quarry', 'Sin cantera no hay mineral, y sin mineral no hay piezas'], ['foundry', 'Sin taller no hay piezas para reparar'], ['scrapyard', 'Sin desguace se acaba la chatarra'], ['mixer', 'Sin hormigonera no se puede construir']] as [Kind, string][]) if (!count(s, k)) add({ id: `lost${k}`, urg: 67, text, ...another(s, k) });
  if (wd < 0.6) { const p = s.buildings.find((b) => b.kind === 'depot') ?? s.buildings.find((b) => b.kind === 'purifier'), r = p && trace(s, p).at(-1); add({ id: 'water', urg: wd < 0.25 ? 95 : 66, text: `Queda agua para ${hours(wd)}${r?.b && r.why ? `. ${KIND[r.b.kind].name}: ${r.why.toLowerCase()}` : ''}`, ...another(s, narrow(s, 'water')) }); }
  if (fd < 1) add({ id: 'food', urg: fd < 0.3 ? 92 : 64, text: `Queda comida para ${hours(fd)}`, ...another(s, narrow(s, 'meals')) });
  if (s.grid.ratio < 0.7) add({ id: 'light', urg: 62, text: s.blackout ? 'Apagón general' : `Luz solo para el ${Math.round(s.grid.ratio * 100)} %. Lo primero que se para es lo menos urgente`, ...another(s, light(s)) });
  else if (max && s.battery < max * 0.12 && s.grid.solar < 1) add({ id: 'bat', urg: 50, text: 'La batería no llega al amanecer', do: 'Batería', build: 'battery' });
  if (s.surge) {
    // The sluices can only do so much. When they are all open, what is left is a wall along the bank.
    const o = outlook(s), n = o.hit.length, when = surging(s) ? 'La riada ya está aquí' : `Llega una riada en ${hours((s.surge.from - s.tick) / DAY)}`;
    if (n) { const up = s.canal.gate.some((g) => g < 2), b = s.buildings.find((q) => q.id === o.hit[0])!; add({ id: `surge${s.surge.from}${up}`, urg: 82, text: `${when} y ${n === 1 ? 'mojará un edificio' : `mojará ${n} edificios`}`, do: up ? 'Abrir compuertas' : 'Levantar un dique', order: up ? 'spill' : undefined, build: up ? undefined : 'wall', x: b.x, y: b.y }); }
  } else {
    const g = sluices(s), dry = s.buildings.filter((b) => b.kind === 'pump' && b.tier > 0).every((b) => waterOf(s, b) < 0.4);
    if (g) add({ id: `gates${g.join('')}`, urg: dry ? 79 : 58.6, text: `${dry ? 'Las bombas se quedan sin canal' : a.canal ? 'El canal baja y las bombas lo van a notar' : 'El canal se puede aprovechar mejor'}`, do: 'Mover compuertas', order: `set${g.join('')}` });
  }
  // Days before it runs out, while there is still time to do something about it.
  if (wd >= 0.6 && a.days < 4 && s.tick > DAY) add({ id: `dry${Math.ceil(a.days)}`, urg: 59 + (4 - a.days) * 4, text: `A este ritmo, sin agua en ${hours(a.days)}. ${a.canal ? 'El canal baja' : `Se gastan ${Math.round(a.use)} al día y se limpian ${Math.round(a.make)}`}`, ...(a.canal ? { do: 'Qué hacer', panel: 'canal' as const } : another(s, narrow(s, 'water'))) });
  const tanks = s.buildings.filter((b) => b.kind === 'cistern').length, brim = s.buildings.filter((b) => b.kind === 'purifier' && b.tier > 0).every((b) => has(b.stock, 'water') > 24), summer = seasonOf(s) === 0 && ((s.tick / DAY) % SEASON_DAYS) > SEASON_DAYS - 3;
  if (tanks < Math.ceil(s.citizens.length / 25) && (brim || summer) && s.tick > DAY && count(s, 'purifier')) add({ id: `tank${tanks}${summer}`, urg: summer ? 58.4 : 51, text: summer ? `El verano llega en ${hours(SEASON_DAYS - ((s.tick / DAY) % SEASON_DAYS))}, y con él baja el canal. Hay agua para ${hours(wd)}` : 'La depuradora se para: no cabe más agua limpia', do: 'Depósito', build: 'cistern' });
  const side = dryside(s); if (side) add({ id: `side${side.home.id}`, urg: s.omen ? 72.8 : 58.5, text: `${side.n === 1 ? 'Una persona vive' : `${side.n} personas viven`} fuera del muro. Con las puertas cerradas no tienen agua ni comida`, do: 'Depósito allí', build: 'cistern', x: side.home.x, y: side.home.y });
  // Whoever hauls fills most shops up again in time: it is said when they are not going to.
  const thin = starved(s); if (thin && lasts(thin) < 0.12 && !s.first && wd > 0.8 && s.tick > DAY / 2) add({ id: `thin${thin.b.id}`, urg: 73, text: `${lasts(thin) < 0.04 ? `${thin.n} personas se han quedado sin ${thin.food >= 0 && thin.food < thin.water ? 'comida' : 'agua'}` : `A ${thin.n} personas les queda ${thin.food >= 0 && thin.food < thin.water ? 'comida' : 'agua'} para ${hours(lasts(thin))}`} en ${the(thin.b.kind)}. En otras tiendas hay`, do: 'Llevar allí primero', order: 'first', see: thin.b.id });
  const out = districts(s).worst;
  if (out && out.walk > DAY / 3) {
    // With a dock close by, a barge does it and no new shop is needed.
    const pier = docks(s).find((d) => Math.abs(d.x - out.home.x) + Math.abs(d.y - out.home.y) < 16), g = pier && s.barges.find((q) => q.stops.some((t) => t.dock === pier.id));
    add({ id: `far${out.home.id}${!!g}`, urg: 57, text: `${out.n === 1 ? 'Una persona tarda' : `${out.n} personas tardan`} ${hours(out.walk / DAY)} en llegar al agua`, ...(g ? { do: 'Llevársela en barcaza', order: 'ferry' as const, barge: g.id } : { do: 'Un mercado allí', build: 'market' as const }), x: out.home.x, y: out.home.y });
  }
  // The villages: who asks, who is on the way, and what a friend can see from up there.
  for (const t of s.towns) if (t.ask) {
    const p = plea(t)!, on = s.barges.some((g) => serves(g, t)), what = `${p.n} de ${RES_INFO[p.res].name.toLowerCase()}`, end = (t.ask.until - s.tick) / DAY;
    if (!t.ask.yes) add({ id: `plea${t.id}${t.ask.until}`, urg: 61, text: `${nameOf(t)} pide ${what}. Quedan ${left(s, t.ask.until)}`, do: 'Contestar', see: t.id });
    else if (short(s, p.res, true) || !on || end < 0.7) add({ id: `vow${t.id}${t.ask.until}`, urg: end < 0.7 ? 70 : 58, text: `Prometiste ${what} a ${nameOf(t)}. ${short(s, p.res, true) ? 'En casa no queda bastante para mandarlo' : on ? `Quedan ${left(s, t.ask.until)}` : 'Ninguna barcaza va allí'}`, do: 'Ver', see: t.id });
  }
  const boat = s.skiffs.find((g) => g.people > 0 && !g.yes); if (boat) add({ id: `boat${boat.id}`, urg: boat.phase === 'wait' ? 73 : 61, text: `${boat.people} personas ${boat.phase === 'wait' ? 'esperan en tu muelle' : 'vienen en barca'}. Huyen ${boat.from}`, do: 'Contestar', see: boat.town });
  // The open sea: who is coming, and what is about to blow.
  const r = s.raiders.find((q) => q.phase !== 'away' && !q.told); if (r) add({ id: `raid${r.id}${r.prey}`, urg: 77, text: `Saqueadores a por ${preyName(s, r)}. Llegan en ${hours(comes(s, r) / DAY)}`, do: 'Contestar', raid: r.id });
  if ((s.front || s.storm > 120) && !s.harbor && s.barges.some((g) => goesOut(s, g))) add({ id: `front${s.front}`, urg: 74, text: s.front ? `Llega un temporal en ${hours((s.front - s.tick) / DAY)}. Las barcazas perderán carga` : 'Hay temporal y las barcazas pierden carga', do: 'A puerto', order: 'harbor' });
  const from = s.omen ? -1 : warned(s); if (from >= 0) add({ id: `warn${s.nextWave}`, urg: 60, text: `Farallón avisa: en ${hours((s.nextWave - s.tick) / DAY)} vendrán por ${['el sur', 'el norte', 'la playa'][from]}`, do: 'Ver', ...[{ x: 62, y: 78 }, { x: 62, y: 38 }, { x: 82, y: 76 }][from] });
  // Barges: one that cannot go on, a queue, and a far shop that could be served by water.
  const held = s.barges.find((g) => g.on && (g.stuck === 'open' || g.stuck === 'way' || g.stuck === 'dry' || g.stuck === 'route'));
  if (held && !s.surge) add({ id: `boat${held.id}${held.stuck}`, urg: 56, text: `Barcaza parada. ${doing(s, held)}`, ...(held.stuck === 'open' || held.stuck === 'dry' ? { do: 'Ver las compuertas', panel: 'canal' as const } : { do: 'Ver la ruta', barge: held.id }), x: held.x, y: held.y });
  // One barge cannot do both: whoever lives off it goes thirsty while it is at sea.
  const torn = s.barges.length === 1 && s.barges[0].on && s.towns.some((t) => serves(s.barges[0], t)) && feeder(s, s.barges[0]);
  if (torn) add({ id: 'torn', urg: 59, text: 'La barcaza que da de beber a un barrio se va al mar', do: 'Hacer otra', order: 'barge' });
  const idle = docks(s).find((b) => s.barges.length && !s.barges.some((g) => g.stops.some((t) => t.dock === b.id)));
  if (idle) { const g = s.barges.find((q) => q.stops.length < 6); if (g) add({ id: `idle${idle.id}`, urg: 55, text: `Ninguna barcaza para en el ${dockName(s, idle).replace('Muelle', 'muelle')}`, do: 'Añadirlo a la ruta', order: 'stop', barge: g.id, see: idle.id }); }
  const jam = docks(s).find((b) => waiting(s, b) > 1); if (jam) add({ id: `jam${jam.id}`, urg: 46, text: `${waiting(s, jam)} barcazas hacen cola en el ${dockName(s, jam).replace('Muelle', 'muelle')}`, do: 'Ver el muelle', see: jam.id });
  const ill = s.citizens.filter((c) => c.sick > 0).length, leak = leaking(s), bad = hot(s).find((q) => !scrubbing(s, q.b));
  if (leak && !scrubbing(s, leak)) add({ id: 'leak', urg: 72, text: 'El lodo ha salido a la calle y enferma a quien pasa cerca', do: 'Limpiar la calle', order: 'scrub', see: leak.id, x: leak.x, y: leak.y });
  else if (bad && bad.n > 1) add({ id: `hot${bad.b.id}`, urg: 71, text: `${bad.n} personas han cogido la fiebre en ${the(bad.b.kind)}`, do: 'Limpiarlo', order: 'scrub', see: bad.b.id, x: bad.b.x, y: bad.b.y });
  else if (ill > 3 && ill > s.citizens.length * 0.12) { const r = remedy(s); add({ id: 'fever', urg: 69, ...r, text: `${ill} personas con fiebre. ${r.text}` }); }
  const gone = lost(s); if (gone.length) add({ id: 'bridge', urg: 68, text: 'El agua se llevó un puente', do: 'Rehacerlo', order: 'bridge', x: X(gone[0]), y: Y(gone[0]) });
  const sludge = s.buildings.find((b) => has(b.stock, 'sludge') > 20);
  if (sludge && !count(s, 'digester')) add({ id: 'sludge', urg: 48, text: 'El lodo se acumula y va a enfermar a la gente', do: 'Digestor', build: 'digester', x: sludge.x, y: sludge.y });
  if (s.treasury < s.citizens.length * s.wage * 0.5) add({ id: 'cash', urg: 60, text: 'La caja no llega para los sueldos de mañana', do: 'Ajustar', panel: 'economy' });
  const worn = s.buildings.filter((b) => b.kind === 'solar' && b.tier > 0 && b.cond < 55);
  if (worn.length > 1 && !count(s, 'cellfab') && !s.buildings.some((b) => has(b.stock, 'cells') >= 1)) add({ id: 'cells', urg: 44, text: `${worn.length} placas gastadas y no hay células`, do: 'Fábrica de células', build: 'cellfab', x: worn[0].x, y: worn[0].y });
  if (known(s) && !s.pact!.gone) {
    const p = s.pact!, a = p.ask, n = RIVAL.name;
    if (a) add({ id: `ask${a.until}`, urg: 62, text: `${n} pide ${a.n} de ${RES_INFO[a.res].name.toLowerCase()}. Quedan ${hours((a.until - s.tick) / DAY)}`, do: 'Contestar', panel: 'rival' });
    const c = p.call, boss = s.chief?.name; if (c && !c.by && !c.no && !s.foes.length) add({ id: `call${c.at}`, urg: 76.5, text: `${boss} va a por ${n} con ${c.list.length}. Os piden gente`, do: 'Contestar', panel: 'rival' });
    else if (c && s.rival!.foes.length) add({ id: `up${c.at}`, urg: 66.5, text: `${boss} ataca ${n}${c.up ? '. Los vuestros están allí' : ''}`, do: 'Ver', panel: 'rival' });
    if (p.plot && !s.foes.length) add({ id: `plot${s.nextWave}`, urg: 76.2, text: `${n} ha pagado a ${boss} para que venga a por vosotros. Vendrán ${p.plot} más`, do: 'Decidir', panel: 'rival' });
    if (p.held) add({ id: 'held', urg: 66, text: `${n} se queda el río: te llega el ${Math.round(s.pass * 100)} %`, do: 'Hablar', panel: 'rival' });
    else if (drying(s)) add({ id: 'drying', urg: 64, text: `Mañana es verano y el río baja poco. Sin pacto, ${n} se queda la mitad`, do: 'Pactar', panel: 'rival' });
    else if (p.trust < WARY + 5) add({ id: 'wary', urg: 58, text: `${n} casi no se fía de ti, y tiene la presa`, do: 'Hablar', panel: 'rival' });
  }
  if (s.corp?.offer) add({ id: `sell${s.corp.offer}`, urg: 63, text: `Meridiano quiere comprar el valle. Esperan ${hours((s.corp.offer - s.tick) / DAY)}`, do: 'Contestar', panel: 'corp' });
  if (s.corp?.deals.length && s.treasury < bill(s)) add({ id: 'bill', urg: 68, text: `Mañana Meridiano cobra ${bill(s)} y no hay bastante`, do: 'Ver', panel: 'corp' });
  const sour = CURRENTS.find((c) => trust(s, c.id) <= HATE + 6);
  if (sour) add({ id: `sour${sour.id}`, urg: 57, text: trust(s, sour.id) <= HATE ? `${sour.name}: ${sour.hate.text.toLowerCase()}` : agree(sour, 'está a punto de plantarse', 'están a punto de plantarse'), do: 'Ver las leyes', panel: 'laws' });
  const none = s.buildings.filter((b) => b.why === 'Sin nadie' && b.staff === 0).length;
  if (none > 1) add({ id: 'hands', urg: 38, text: `${none} edificios sin nadie dentro`, do: 'Repartir manos', panel: 'people' });
  return l.sort((a, b) => b.urg - a.urg);
}

/** A first path, for whoever has just arrived. Each one is done when the world says so, however you got there. */
export interface Goal { id: string; text: string; why: string; build?: Kind | 'wall' | 'plant'; done: boolean; panel?: 'laws' | 'rival' | 'valley'; see?: number; x?: number; y?: number }
export function goals(s: State): Goal[] {
  const has2 = (k: Kind, n: number) => s.buildings.filter((b) => b.kind === k && b.tier > 0).length >= n;
  const night = s.nextWave - s.tick, soon = s.autoWaves && night > 0 ? ` Vienen en ${hours(night / DAY)}.` : '';
  return [
    { id: 'gap', text: 'Cierra los dos huecos del muro', why: `En la playa y al norte.${soon}`, build: 'wall', done: gaps(s) === 0 || gaps(s) <= planned(s), x: X(GAPS[0]), y: Y(GAPS[0]) },
    { id: 'plant', text: 'Planta fuera del muro', why: 'Lo vivo contagia a lo que tiene al lado.', build: 'plant', done: s.works.some((w) => w.what === 'plant' && !w.tier) || s.green > 0.2, x: 62, y: 78 },
    { id: 'armory', text: 'Levanta una armería', why: 'Las torres tienen 14 disparos y nadie hace más.', build: 'armory', done: has2('armory', 1), x: 73, y: 60 },
    { id: 'bakery', text: 'Levanta una segunda cocina', why: 'Con una no hay plato para todos: tira de reservas.', build: 'bakery', done: has2('bakery', 2) },
    { id: 'digester', text: 'Levanta un digestor', why: 'La depuradora deja lodo. Si rebosa, enferma a todos.', build: 'digester', done: has2('digester', 1) },
    { id: 'pump', text: 'Pon una segunda bomba', why: 'Mejor en otro tramo: cada uno se seca por su cuenta.', build: 'pump', done: has2('pump', 2), x: 72, y: 55 },
    ...(s.towns.length ? [{ id: 'trade', text: 'Haz trueque con una aldea', why: 'En las islas les falta lo que a ti te sobra.', done: s.towns.some((t) => t.traded > 0), see: s.towns[0].id }] : []),
    ...(known(s) ? [{ id: 'rival', text: `Llega a un trato con ${RIVAL.name}`, why: 'Tu agua pasa antes por su presa.', panel: 'rival' as const, done: s.pact!.gone || s.chron.some((q) => q.tag === 'riv:deal') }] : []),
    { id: 'law', text: 'Aprueba tu primera ley', why: 'Mira antes quién la votaría y a quién molesta.', panel: 'laws', done: s.laws.length > 0 || s.chron.some((q) => q.tag.startsWith('law:')) },
    { id: 'green', text: 'Convierte tres edificios en vergel', why: 'Gastan menos, aguantan más y calman a la gente.', done: s.buildings.filter((b) => b.tier === 4).length >= 3 },
    { id: 'pact', text: 'Haz verde el 80 % del valle', why: `Vais por el ${Math.round(s.green * 100)} %.`, panel: 'valley' as const, done: s.green >= GOAL },
    { id: 'year', text: 'Aguanta un año entero', why: 'Veinticuatro días, con su invierno.', done: s.tick > DAY * 24 },
  ];
}
/** What the player gets for it, told once at the end of each day. */
export function daily(s: State): string {
  const f = (r: Res) => Math.round(has(s.flowIn, r) - has(s.flowOut, r));
  const worst = (['water', 'meals', 'concrete', 'parts'] as Res[]).sort((a, b) => f(a) - f(b))[0];
  return `${s.citizens.length} personas · apoyo ${Math.round(s.legitimacy)} % · ${f(worst) < 0 ? `${RES_INFO[worst].name.toLowerCase()} ${f(worst)} al día` : 'nada en números rojos'}`;
}
