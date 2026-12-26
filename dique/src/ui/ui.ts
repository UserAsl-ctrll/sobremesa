/** The screen around the map: what is on it, and what each touch means. It gives orders to the simulation and never changes it by hand. */
import { serveFirst } from '../sim/supply.ts';
import { sow, sowAll } from '../sim/soil.ts';
import { plot } from './soil.ts';
import { forecast, turnTo } from '../sim/thirst.ts';
import { clear, mend, raise } from '../sim/repair.ts';
import { DAY, KIND, N, ROADS, TIERS, TOPICS, WALLS, type Bag, type Kind, type Res } from '../sim/data.ts';
import { foodDays, waterDays } from '../sim/economy.ts';
import { goals, tips, type Tip, sluiceText } from '../sim/advisor.ts';
import { seasonOf, hourOf, dayOf, hours } from '../sim/time.ts';
import { SEASONS } from '../sim/data.ts';
import { ESCORT, defend, goOut, harbor, pass, raid } from '../sim/sea.ts';
import { begin, build, downgrade, fleet as buyFleet, lay, load, requisition, rebridge, salvage, save, setGate, shutAll, storm, upgrade } from '../sim/sim.ts';
import { addStop, dropStop, ferry, toggleGood } from '../sim/boats.ts';
import { admit, reply, trade } from '../sim/towns.ts';
import { townOf } from '../sim/trade.ts';
import { answer } from '../sim/groups.ts';
import { surge } from '../sim/flood.ts';
import { reachOf } from '../sim/hydro.ts';
import { disperse, listen } from '../sim/society.ts';
import { scrub } from '../sim/fever.ts';
import { D, X, Y, at, get, say, type State } from '../sim/state.ts';
import { launch } from '../sim/threat.ts';
import { prune, ready } from '../sim/monsters.ts';
import { BEASTS, coming, jammed, mouldy, type BeastId } from '../sim/wild.ts';
import { sprite } from '../render/beasts.ts';
import { wild } from './wild.ts';
import { take, type Step } from '../sim/defence.ts';
import { memory } from './scars.ts';
import { set, type Way3 } from '../sim/camp.ts';
import { hunt, spied } from '../sim/cunning.ts';
import { ALLY, crew, feign, inform, quit } from '../sim/ally.ts';
import { answer as settle } from '../sim/chief.ts';
import { visage } from '../render/chief.ts';
import { camp } from './camp.ts';
import { chiefly } from './chief.ts';
import { inShort, carve } from '../sim/tales.ts';
import { dismiss, force, grant, teach } from '../sim/ties.ts';
import { cure, embrace, turned, unsettled } from '../sim/drift.ts';
import { bury, forgotten, honour, scars, strengthen } from '../sim/scars.ts';
import { cannotPlace, sizeOf } from '../sim/world.ts';
import type { Look, Overlay, Pick, Renderer } from '../render/draw.ts';
import { LIFT } from '../render/camera.ts';
import { mute, muted, play, wake } from '../audio.ts';
import { phone } from '../phone.ts';
import { charterTo, propose, repeal } from '../sim/politics.ts';
import { RIVAL, agree, beg, gift, help, known, leave, rob } from '../sim/rival.ts';
import { laws } from './laws.ts';
import { amends, stand } from '../sim/third.ts';
import { answerBoat, begins, choose, ends, guide, met, plot as kitchen, somebody, spots, touch, where, type How } from '../sim/guide.ts';
import { firstTale, guided } from './guide.ts';
import { rival } from './rival.ts';
import { TONE, bag, button, esc, icon, num, pct, tile, tone } from './kit.ts';
import { canal, economy, fleet, games, inspect, lab, log, people, zones, type Open } from './panels.ts';
import { lost, prologue, title, won } from './title.ts';
import { codex, corp, valley, world } from './world.ts';
import { copy, drop, hire, sell } from '../sim/corp.ts';
import { CHAPTERS, PROLOGUE, type Service } from '../sim/valley.ts';

type Panel = 'economy' | 'fleet' | 'people' | 'lab' | 'zones' | 'canal' | 'laws' | 'rival' | 'valley' | 'world' | 'corp' | 'codex' | 'wild' | 'camp' | 'chief' | 'memory' | 'games' | 'log' | 'pick' | null;
type Tool = { t: 'none' } | { t: 'build'; kind: Kind } | { t: 'road' | 'wall'; tier: number } | { t: 'gate' | 'raze' | 'zone' | 'plant' };
/** Buildings by what they are for, each with its colour, and what goes on the ground. */
const GROUPS = ['Agua y comida', 'Energía', 'Industria', 'Vida', 'Defensa', 'Calles', 'Campo'] as const, HUES = ['#5CC6E0', '#F6D860', '#FF9A5C', '#EDA6C8', '#B7C3CC', '#E8C48A', '#A5D96F'];
type Menu = '' | 'build' | 'city' | 'view';
const OVER: [Overlay, string][] = [['none', 'Nada'], ['power', 'Luz'], ['water', 'Presión del agua'], ['flood', 'Riada'], ['traffic', 'Tráfico'], ['unrest', 'Enfado'], ['defense', 'Defensa'], ['zones', 'Barrios'], ['memory', 'Memoria'], ['drift', 'Cambios'], ['soil', 'Tierra'], ['reach', 'Tiendas'], ['fever', 'Fiebre']];
export const SAVE = 'dique-1';
const $ = (q: string) => document.querySelector(q) as HTMLElement;

/** Days in as few letters as the screen allows. */
const brief = (d: number) => (innerWidth > 900 ? hours(d) : hours(d).replace(/ días?/, ' d'));

export class UI {
  s: State; speed = 1; pace = 1; intro = true;
  /** The page of the story, or -1 on the title. */
  page = -1; private read = 0;
  /** Looking at the city upriver. Only looking: nothing can be ordered there. */
  visit = false;
  get view(): State { return this.visit && this.s.rival ? this.s.rival : this.s; }
  panel: Panel = null; pick: Pick = null; tool: Tool = { t: 'none' }; turned = false; menu: Menu = ''; group = 0; over: Overlay = 'none'; follow = 0;
  open: Open = { law: '', fact: '', find: '', res: null, sure: '', zone: 1, size: 10, side: 0, beast: 0, load: false, note: '', stop: -1 };
  private hover = -1; private line = -1; private seen = 0; private html: Record<string, string> = {}; private tip: Tip | null = null; private hush = new Map<string, number>(); private won = new Set<string>(); private toasts: { el: HTMLElement; t: number }[] = [];
  still = matchMedia('(prefers-reduced-motion: reduce)').matches;
  constructor(public r: Renderer, s: State, public saved: boolean) { this.s = s; this.won = new Set(goals(s).filter((g) => g.done).map((g) => g.id)); this.seen = s.log.length ? s.tick : 0; this.read = s.chapter; this.listen(); this.draw(true); }

  get look(): Look {
    if (this.visit) return { overlay: 'none', pick: null, ghost: null, glow: [], still: this.still };
    let ghost: Look['ghost'] = null; const t = this.tool;
    if (t.t === 'build' && this.hover >= 0) { const o = this.corner(t.kind, this.hover); ghost = { kind: t.kind, turned: this.turned, tiles: [o], ok: !cannotPlace(this.s, t.kind, X(o), Y(o), this.turned) }; }
    else if (t.t !== 'none' && this.hover >= 0) ghost = { kind: null, turned: false, tiles: this.span(), ok: true };
    return { overlay: t.t === 'zone' ? 'zones' : t.t === 'wall' && this.over === 'none' ? 'defense' : this.over, pick: this.pick, ghost, glow: this.intro ? [] : spots(this.s), still: this.still };
  }
  private corner(k: Kind, i: number) { const z = sizeOf(k, this.turned); return at(Math.max(1, X(i) - (z.w >> 1)), Math.max(1, Y(i) - (z.h >> 1))); }
  /** A dragged line for walls and streets, a rectangle for districts and clearing. */
  private span(): number[] {
    const b = this.hover, a = this.line < 0 ? b : this.line, l: number[] = [], x0 = X(a), y0 = Y(a), x1 = X(b), y1 = Y(b);
    if (this.tool.t === 'zone' || this.tool.t === 'raze' || this.tool.t === 'plant') { for (let y = Math.min(y0, y1); y <= Math.max(y0, y1); y++) for (let x = Math.min(x0, x1); x <= Math.max(x0, x1); x++) l.push(at(x, y)); return l; }
    const wide = Math.abs(x1 - x0) >= Math.abs(y1 - y0);
    if (wide) { for (let x = Math.min(x0, x1); x <= Math.max(x0, x1); x++) l.push(at(x, y0)); for (let y = Math.min(y0, y1); y <= Math.max(y0, y1); y++) if (y !== y0) l.push(at(x1, y)); } else { for (let y = Math.min(y0, y1); y <= Math.max(y0, y1); y++) l.push(at(x0, y)); for (let x = Math.min(x0, x1); x <= Math.max(x0, x1); x++) if (x !== x0) l.push(at(x, y1)); }
    return l;
  }

  // ---------------------------------------------------------------- Screen
  private set(id: string, h: string) { if (this.html[id] === h) return; this.html[id] = h; const e = $(`#${id}`), top = e.firstElementChild?.scrollTop ?? 0, was = document.activeElement as HTMLElement | null, key = was && e.contains(was) ? [was.dataset.a, was.dataset.v] : null; e.innerHTML = h; if (e.firstElementChild) e.firstElementChild.scrollTop = top; if (key) ([...e.querySelectorAll('[data-a]')] as HTMLElement[]).find((q) => q.dataset.a === key[0] && q.dataset.v === key[1])?.focus({ preventScroll: true }); }
  draw(force = false) {
    const s = this.s, o = this.open, wd = waterDays(s), fd = foodDays(s), h = hourOf(s), now = performance.now();
    if (force) this.html = {};
    document.body.classList.toggle('guided', !!s.guide && !this.intro); if (s.guide && !this.intro) this.accompany();
    document.body.classList.toggle('visit', this.visit); if (this.visit) return this.away();
    const m = (act: string, v: string, pic: string, name: string, show: string, bad: boolean, css = '') => `<button data-a="${act}" data-v="${v}" class="${bad ? 'bad' : css}" aria-label="${name}: ${show}" title="${name}">${icon(pic)}<b>${show}</b></button>`;
    this.set('top', `<div>${m('over', 'power', 'bolt', 'Luz', innerWidth > 359 ? `${Math.round(s.grid.supply)} kW` : pct(s.grid.ratio), s.grid.ratio < 0.7)}${m('panel', 'canal', 'drop', 'Agua', brief(wd), wd < 0.5)}${m('panel', 'economy', 'food', 'Comida', brief(fd), fd < 0.5)}${m('panel', 'valley', 'leaf', 'Valle verde', pct(s.green), false, 'leaf')}${m('panel', 'log', 'clock', `${SEASONS[seasonOf(s)].name}, ${String(Math.floor(h)).padStart(2, '0')}:00`, innerWidth > 430 ? `Día ${dayOf(s)}` : `D${dayOf(s)}`, false)}</div>`);
    // ---- One thing at a time: the most urgent, or the next goal
    const l = s.guide ? [] : tips(s).filter((q) => (this.hush.get(q.id) ?? 0) < s.tick), t = l[0] ?? null, g = goals(s).find((q) => !q.done); this.tip = t && (t.urg >= 58 || !g) ? this.settle(l, t) : null;
    for (const q of goals(s)) if (q.done && !this.won.has(q.id)) { this.won.add(q.id); if (!s.guide) this.toast(`Hecho: ${q.text[0].toLowerCase()}${q.text.slice(1)}`, 'good'); play('good'); }
    const quiet = this.intro || this.tool.t !== 'none' || !!this.menu, fresh = s.chapter > this.read && s.chapter < CHAPTERS.length - 1 ? CHAPTERS[s.chapter] : null;
    this.set('tip', quiet ? '' : s.guide ? guided(s, now - this.began > 9000) : fresh ? `<div class="card new"><p><b>${fresh.name}</b>${fresh.text}</p>${button('read', 'Seguir', { kind: 'main' })}</div>` : this.tip ? `<div class="card ${this.tip.urg > 75 ? 'hot' : ''}"><p>${esc(this.tip.text)}.</p>${this.tip.do ? button('tip', this.tip.do, { kind: 'main' }) : ''}${button('hush', '✕', { v: this.tip.id, title: 'Quitar aviso' })}</div>` : g ? `<div class="card"><p><b>${g.text}</b>${esc(g.why)}</p>${g.build || g.panel || g.see || g.x !== undefined ? button('goal', 'Vamos', { v: g.id, kind: 'main' }) : ''}</div>` : '');
    const key = (act: string, v: string, pic: string, name: string, on = false, more = '') => `<button data-a="${act}" data-v="${v}" class="${on ? 'on' : ''} ${more === '!' ? 'dotted' : ''}" aria-label="${name}" title="${name}" aria-pressed="${on}">${icon(pic)}<span>${name}</span>${more && more !== '!' ? `<b>${more}</b>` : ''}</button>`;
    const making = this.menu === 'build', T = this.tool.t, call = this.calls();
    this.set('bar', key('menu', 'view', 'frame', 'Vista', this.menu === 'view' || this.over !== 'none') + key('speed', this.speed ? '0' : String(this.pace), this.speed ? 'pause' : 'play', this.speed ? 'Pausa' : 'Seguir', !this.speed) + key('fast', '', 'fast', 'Velocidad', this.speed > 1, this.speed > 1 ? `${this.speed}×` : '') + key('make', '0', 'build', 'Construir', (making && this.group < 4) || T === 'build' || (making && this.group > 5) || T === 'plant') + key('make', '4', 'wall', 'Muro', (making && this.group === 4) || T === 'wall' || T === 'gate') + key('make', '5', 'road', 'Calles', (making && this.group === 5) || T === 'road' || T === 'raze') + key('menu', 'city', 'laws', 'Ciudad', this.menu === 'city', call.size ? '!' : ''));
    this.set('pal', this.menu === 'build' ? this.choose() : this.menu === 'city' ? this.city(call) : this.menu === 'view' ? this.sights() : T !== 'none' && this.panel !== 'zones' ? this.using() : '');
    let p = '';
    if (this.panel === 'valley') p = valley(s); else if (this.panel === 'world') p = world(s); else if (this.panel === 'corp') p = corp(s); else if (this.panel === 'wild') p = wild(s); else if (this.panel === 'camp') p = camp(s); else if (this.panel === 'chief') p = chiefly(s); else if (this.panel === 'memory') p = memory(s); else if (this.panel === 'codex') p = codex(s, o.fact); else if (this.panel === 'games') p = games(s, o); else if (this.panel === 'economy') p = economy(s, o); else if (this.panel === 'fleet') p = fleet(s); else if (this.panel === 'people') p = people(s); else if (this.panel === 'lab') p = lab(s, o); else if (this.panel === 'zones') p = zones(s, o); else if (this.panel === 'canal') p = canal(s); else if (this.panel === 'log') p = log(s, o); else if (this.panel === 'laws') p = laws(s, o.law, o.sure); else if (this.panel === 'rival' && known(s)) p = rival(s, o.sure); else if (this.panel === 'pick' && this.pick) p = inspect(s, this.pick, o);
    if (this.panel === 'pick' && !p) { this.panel = null; this.pick = null; }
    const typing = document.activeElement as HTMLInputElement | null, busy = !force && typing && $('#side').contains(typing) && ['range', 'number', 'search', 'textarea'].includes(typing.type);
    // Something else is read from the top; the same thing stays where it was.
    const on = `${this.panel} ${this.pick?.type} ${this.pick?.id}`; if (on !== this.shown) { this.shown = on; const e = $('#side').firstElementChild; if (e) e.scrollTop = 0; }
    if (!busy) this.set('side', p ? `<div class="scroll" ${tone(this.panel!)}>${p.replace('<header>', `<header><i class="tag">${icon(this.panel === 'valley' ? 'leaf' : this.panel!)}</i>`)}</div>` : '');
    for (const c of document.querySelectorAll<HTMLCanvasElement>('canvas[data-beast]')) if (!c.dataset.done) { c.dataset.done = '1'; c.getContext('2d')!.drawImage(sprite(c.dataset.beast!, 0, 1, 'iso'), 0, 0); }
    for (const c of document.querySelectorAll<HTMLCanvasElement>('canvas[data-face]')) if (!c.dataset.done) { c.dataset.done = '1'; const [n, m] = c.dataset.face!.split('|'); c.getContext('2d')!.drawImage(visage(+n, +m as -1 | 0 | 1), 0, 0); }
    document.body.classList.toggle('drawer', !!p); document.body.classList.toggle('intro', this.intro); document.body.classList.toggle('telling', this.intro || s.lost || s.guide?.at === 'told' || (s.chapter > this.read && s.chapter === CHAPTERS.length - 1)); document.body.classList.toggle('working', this.tool.t !== 'none');
    this.set('mid', this.intro ? (this.page < 0 ? title(s, this.saved, !!phone) : prologue(this.page)) : s.lost ? lost(s) : s.guide?.at === 'told' ? firstTale(s) : s.chapter > this.read && s.chapter === CHAPTERS.length - 1 ? won(s) : '');
    const card = $('#tip').firstElementChild?.getBoundingClientRect(); const up = $('#toasts').style; up.top = card?.height ? `${Math.round(card.bottom + 8)}px` : '';
    this.toasts = this.toasts.filter((q) => { if (now < q.t) return true; q.el.remove(); return false; });
  }
  /** Upriver there is nothing to press but the way back. */
  private away() {
    const r = this.view, cell = (pic: string, n: string, t: string) => `<button data-a="none" tabindex="-1" aria-label="${n}: ${t}">${icon(pic)}<b>${t}</b></button>`;
    this.set('top', `<div>${cell('rival', 'Ciudad', RIVAL.name)}${cell('people', 'Gente', String(r.citizens.length))}${cell('drop', 'Agua', brief(waterDays(r)))}${cell('food', 'Comida', brief(foodDays(r)))}</div>`);
    for (const q of ['tip', 'pal', 'side', 'mid']) this.set(q, ''); document.body.classList.remove('drawer', 'working');
    this.set('bar', `<button data-a="visit">${icon('back')}<span>Volver a Dique</span></button><button data-a="fast" class="${this.speed > 1 ? 'on' : ''}">${icon('fast')}<span>${this.speed}×</span></button><button data-a="view">${icon('turn')}<span>${this.r.cam.view === 'iso' ? '60°' : '90°'}</span></button>`);
  }
  /** Which sections have something waiting for an answer. */
  private calls(): Set<string> {
    const s = this.s, l = new Set<string>(); if (s.guide) return l;
    if (s.groups.some((g) => g.phase === 'ask' || g.phase === 'strike')) l.add('people');
    if (s.corp?.offer || (known(s) && (s.pact!.ask || s.pact!.plot || (s.pact!.call && !s.pact!.call.by && !s.pact!.call.no))) || s.towns.some((t) => t.ask && !t.ask.yes)) l.add('world');
    if (coming(s).length || s.foes.length || mouldy(s).length) l.add('wild'); if (s.surge || forecast(s).days < 3) l.add('canal'); if (unsettled(s).some((b) => !turned(b)!.good)) l.add('zones'); if (forgotten(s).some((q) => !q.done)) l.add('memory'); return l;
  }
  /** The chosen tab may be past the edge of the screen. */
  private shift() { requestAnimationFrame(() => document.querySelector('.tabs .on')?.scrollIntoView({ inline: 'center', block: 'nearest' })); }
  /** From the title into the city: the camera comes down. */
  private enter() {
    // Whoever has just arrived starts from the first day, however long the title has been up.
    if (!this.saved && !this.s.guide) { if (this.s.tick > 300) this.s = begin(this.s.seed); begins(this.s); this.beat = ''; }
    this.intro = false; this.menu = ''; this.r.cam.zoom = Math.max(1, Math.round((innerWidth < 700 ? 1.5 : 2) * this.r.dpr)); this.setSpeed(1); }
  private beat = ''; private began = 0;
  /** Goes with whoever is learning: looks where it matters when something new begins, and lets go of the hurry when they arrive. */
  private accompany() {
    const s = this.s, g = s.guide!, k = g.at + (g.how ?? ''); if (k === this.beat || (this.panel && !['signs', 'fight', 'told'].includes(g.at))) return; this.began = performance.now(); const first = !this.beat; this.beat = k; this.panel = this.pick = null; this.menu = ''; this.tool = { t: 'none' }; this.follow = 0;
    if (g.at === 'told') { this.setSpeed(0); play('good'); return; } if (g.at !== 'watch' && this.speed !== 1) this.setSpeed(1); if (!first) play(g.at === 'fight' ? 'alarm' : 'good');
    const p = where(s); if (p) this.go(p[0], p[1]);
  }
  private since = 0;
  /** What is on screen stays long enough to be read, unless it is over or something much worse has come up. */
  private settle(l: Tip[], t: Tip): Tip {
    const now = performance.now(), was = this.tip && l.find((q) => q.id === this.tip!.id); if (was && was.urg >= 58 && t.id !== was.id && t.urg < 76 && now - this.since < 12000) return was;
    if (t.id !== this.tip?.id) this.since = now; return t;
  }
  private city(call: Set<string>): string {
    const s = this.s, t = (v: string, n: string) => tile('panel', v, n, call.has(v));
    return `<div class="city"><header><p><b>${s.citizens.length} personas</b><br><small>Apoyo ${Math.round(s.legitimacy)} % · caja ${num(s.treasury)}</small></p><button data-a="sound" aria-label="${muted ? 'Poner sonido' : 'Quitar sonido'}">${icon(muted ? 'mute' : 'sound')}</button>${phone ? `<button data-a="exit" aria-label="Salir a la portada">${icon('exit')}</button>` : ''}</header><div class="tiles">${t('valley', 'Valle')}${t('world', 'Mundo')}${t('people', 'Gente')}${t('wild', 'Amenazas')}${t('laws', 'Leyes')}${t('economy', 'Economía')}${t('canal', 'Canal')}${t('fleet', 'Transporte')}${t('zones', 'Barrios')}${known(s) ? t('rival', RIVAL.name) : ''}${scars(s).length || s.tales.length ? t('memory', 'Memoria') : ''}${t('codex', 'Códice')}${t('games', 'Partidas')}${t('lab', 'Pruebas')}</div></div>`;
  }
  private sights(): string {
    return `<div class="look"><div>${button('home', `${icon('frame')}Centrar`)}${button('view', `${icon('turn')}${this.r.cam.view === 'iso' ? 'Desde arriba' : 'En perspectiva'}`)}</div><h4>Ver en el mapa</h4><div>${OVER.map(([k, n]) => button('over', n, { v: k, on: this.over === k })).join('')}</div></div>`;
  }
  private choose(): string {
    const g = GROUPS[this.group], cards = this.group < 5 ? (Object.keys(KIND) as Kind[]).filter((k) => KIND[k].group === g).map((k) => `<button data-a="tool" data-v="${k}"><b>${KIND[k].name}</b><small>${KIND[k].text}</small><em>${bag(KIND[k].cost)}</em></button>`) : [];
    const more = (v: string, name: string, text: string, c: Bag) => cards.push(`<button data-a="tool" data-v="${v}"><b>${name}</b><small>${text}</small><em>${Object.keys(c).length ? `${bag(c)} por ${v === 'plant' ? 'viaje' : 'casilla'}` : 'Gratis'}</em></button>`);
    if (this.group === 4) { for (const t of [1, 2, 3]) more(`wall${t}`, WALLS[t].name, `Aguanta ${WALLS[t].hp}. Arrastra para trazarlo`, WALLS[t].cost); more('gate', 'Puerta', 'Cinco maneras de abrirla o cerrarla', { concrete: 2 }); }
    if (this.group === 5) { more('road1', ROADS[1].name, 'De tierra. Se embarra en primavera y otoño', {}); more('road2', ROADS[2].name, 'Más rápida y sin barro. Sobre agua, puente', { concrete: 1 }); more('road3', ROADS[3].name, 'La que menos se atasca', { concrete: 2 }); more('road5', 'Escalera', 'Al pie de un desnivel. Los carros no suben', { concrete: 2 }); more('raze', 'Quitar', 'Calles, muros y obras pendientes', {}); }
    if (this.group === 6) { more('plant', 'Plantar', 'Arrastra por la tierra muerta. Cada viaje cubre unas veinte casillas', { biomass: 2 }); }
    return `<div style="--tone:${HUES[this.group]}"><div class="tabs" role="tablist">${GROUPS.map((n, i) => button('group', n, { v: i, on: i === this.group })).join('')}</div><div class="cards">${cards.join('')}</div></div>`;
  }
  private using(): string {
    const t = this.tool, name = t.t === 'build' ? KIND[t.kind].name : t.t === 'wall' ? WALLS[t.tier].name : t.t === 'road' ? ROADS[t.tier].name : t.t === 'gate' ? 'Puerta' : t.t === 'plant' ? 'Plantar' : 'Quitar';
    const o = t.t === 'build' && this.hover >= 0 ? this.corner(t.kind, this.hover) : -1, why = o >= 0 ? cannotPlace(this.s, (t as { kind: Kind }).kind, X(o), Y(o), this.turned) : '';
    return `<div class="using"><p><b>${name}</b>${why || (o >= 0 && t.t === 'build' && t.kind === 'greenhouse' ? plot(this.s, this.turned ? { x: X(o), y: Y(o), w: KIND.greenhouse.h, h: KIND.greenhouse.w } : { x: X(o), y: Y(o), w: KIND.greenhouse.w, h: KIND.greenhouse.h }) : t.t === 'build' ? 'Toca dónde va' : t.t === 'gate' ? 'Toca un tramo de muro' : t.t === 'plant' ? 'Arrastra por la tierra muerta' : 'Arrastra por el suelo')}</p>${t.t === 'build' && KIND[t.kind].w !== KIND[t.kind].h ? button('turn', 'Girar') : ''}${this.s.guide?.at === 'cook' ? button('here', 'Aquí', { kind: 'main' }) : button('done', 'Terminar', { kind: 'main' })}</div>`;
  }
  private shown = '';
  private told = new Map<string, number>();
  toast(text: string, tone: string, x = -1, y = -1, tale = 0) {
    // The same news again within a while is not news.
    // Nor is the same good thing in one building after another.
    const t = performance.now(), key = tone === 'good' ? text.replace(/^[^:]+: /, '') : text; if (t - (this.told.get(key) ?? -1e9) < (tone === 'info' ? 1500 : 12000)) return; this.told.set(key, t);
    const e = document.createElement('button'); e.className = `toast ${tone}`; e.textContent = text; if (tale) { e.dataset.a = 'tale'; e.dataset.v = `${tale}`; } else if (x >= 0) { e.dataset.a = 'spot'; e.dataset.v = `${x},${y}`; } $('#toasts').append(e);
    this.toasts.push({ el: e, t: performance.now() + 3600 }); while (this.toasts.length > 2) this.toasts.shift()!.el.remove();
  }
  /** Turns what has just happened into light notices and sounds. */
  news() {
    const s = this.s, l = s.log.filter((q) => q.t > this.seen).reverse(); if (!l.length) return; this.seen = s.tick;
    for (const q of l) { if (s.guide && !q.text.startsWith('Muere')) { if (q.text.startsWith('Intrusión')) play('alarm'); continue; } // What a group says is already on its card; only good news needs a notice.
      if (q.tone !== 'good' && Object.values(TOPICS).some((t) => q.text.startsWith(t.name + ':'))) { if (q.tone === 'bad') { play('bad'); if (this.speed > 1) this.setSpeed(1); } continue; } if (/^(Muere|Llega|Llegan)/.test(q.text) && s.citizens.length > 60) continue; { const z = s.tales.at(-1); this.toast(q.text, q.tone, q.x, q.y, z?.t === q.t && inShort(z) && q.text.endsWith(inShort(z)) ? z.id : 0); } play(q.text.startsWith('Intrusión') ? 'alarm' : q.tone === 'bad' ? 'bad' : q.tone === 'good' ? 'good' : 'tap'); if (q.text.startsWith('Intrusión') && this.speed > 1) this.setSpeed(1); }
  }
  /** The phone's back button: closes what is open. False when there is nothing left to close. */
  back(): boolean {
    if (this.visit) { this.act('visit', ''); return true; }
    if (this.intro && this.page >= 0) { this.page--; this.draw(true); return true; }
    if (this.tool.t !== 'none' || this.menu || this.panel) { this.tool = { t: 'none' }; this.menu = ''; this.panel = null; this.pick = null; this.draw(true); return true; }
    return false;
  }
  setSpeed(v: number) { if (v) this.pace = v; this.speed = v; }
  /** Centres a place in what the panel leaves free, counting how high it stands. */
  private aim(x: number, y: number) {
    const cam = this.r.cam, z = cam.zoom, wide = innerWidth > 900, i = at(Math.max(0, Math.min(N - 1, Math.round(x))), Math.max(0, Math.min(N - 1, Math.round(y)))), open = !!this.panel, iso = cam.view === 'iso';
    const dx = open && wide ? (178 * this.r.dpr) / z : 0, dy = (open && !wide ? (innerHeight * 0.22 * this.r.dpr) / z : this.s.guide && !open ? (-90 * this.r.dpr) / z : 0) - (iso ? this.s.elev[i] * LIFT : 0);
    return iso ? { x: x + dx / 32 + dy / 16, y: y - dx / 32 + dy / 16 } : { x: x + dx / 16, y: y + dy / 16 };
  }
  go(x: number, y: number) { this.r.cam.go = this.aim(x, y); this.r.cam.vx = this.r.cam.vy = 0; }
  private choosePick(p: Pick) {
    if (p?.type === 'omen') { this.panel = 'wild'; this.pick = null; this.menu = ''; this.follow = 0; this.draw(true); const w = p.id < 3 && this.s.omen?.way; if (w) this.go(X(w.i), Y(w.i)); return; }
    if (p?.type === 'camp') { this.panel = 'camp'; this.pick = null; this.menu = ''; this.follow = 0; this.go(p.id % 128, p.id >> 7); return; }
    if (p?.type === 'group') { this.panel = 'people'; this.pick = null; this.menu = ''; this.follow = 0; return; }
    if (p?.type === 'sluice' || (p?.type === 'tile' && !this.s.road[p.id] && reachOf(this.s, p.id) >= 0)) { this.panel = 'canal'; this.pick = null; this.menu = ''; this.follow = 0; return; }
    if (p?.type === 'building' && get(this.s, p.id)?.kind === 'platform') { this.panel = 'corp'; this.pick = null; this.menu = ''; this.follow = 0; this.draw(true); return; }
    this.pick = p; this.open.sure = ''; this.panel = p ? 'pick' : this.panel === 'pick' ? null : this.panel; this.menu = ''; this.follow = 0;
    if (p?.type === 'tile' && !this.s.wall[p.id] && !this.s.road[p.id] && !this.s.works.some((w) => w.i === p.id) && this.s.ground[p.id] !== 6) { if (this.panel === 'pick') this.panel = null; this.pick = null; }
  }
  private setTool(v: string) {
    this.menu = ''; this.pick = null; this.panel = null; this.hover = -1; this.line = -1; this.turned = false;
    this.tool = v in KIND ? { t: 'build', kind: v as Kind } : v.startsWith('road') ? { t: 'road', tier: +v[4] } : v.startsWith('wall') ? { t: 'wall', tier: +(v[4] ?? 1) } : v === 'gate' || v === 'raze' || v === 'plant' ? { t: v } : { t: 'none' };
  }

  // ---------------------------------------------------------------- Orders from buttons
  private act(a: string, v: string): void {
    const s = this.s, o = this.open, b = this.pick?.type === 'building' ? get(s, this.pick.id) : undefined, i = this.pick?.type === 'tile' ? this.pick.id : -1, keep = o.sure; let why = ''; o.sure = '';
    if (a !== 'tip') play('tap');
    switch (a) {
      case 'start': if (this.panel) this.panel = null; if (!this.saved && this.page < 0) { this.page = 0; break; } this.enter(); break;
      case 'page': if (++this.page < PROLOGUE.length) break; this.enter(); break;
      case 'skip': this.enter(); break;
      case 'unguide': if (v !== 'end' && keep !== 'unguide') { o.sure = 'unguide'; this.toast('Toca otra vez para jugar sin guía', 'info'); } else { const told = s.guide?.at === 'told'; ends(s); this.beat = ''; if (told) this.setSpeed(1); } break;
      case 'aboard': answerBoat(s, v === 'yes'); play(v === 'yes' ? 'good' : 'bad'); break;
      case 'here': this.use(); return;
      case 'touch': why = touch(s); if (!why) play('place'); break;
      case 'plot': { const i = kitchen(s); this.setTool('bakery'); if (i >= 0) { this.hover = at(X(i) + 1, Y(i) + 1); this.go(X(i) + 1, Y(i) + 1); } break; }
      case 'greet': { const c = somebody(s); met(s); return this.act('who', `${c.id}`); }
      case 'prepare': why = choose(s, v as How); if (!why) play('good'); break;
      case 'hurry': this.setSpeed(5); break;
      case 'doors': shutAll(s); play('place'); break;
      case 'read': case 'stay': this.read = s.chapter; break;
      case 'menu': this.menu = this.menu === v ? '' : (v as Menu); this.tool = { t: 'none' }; this.panel = null; this.pick = null; break;
      case 'make': { const same = this.menu === 'build' && this.group === +v || (this.tool.t !== 'none' && this.tool.t !== 'zone'); this.menu = same ? '' : 'build'; if (!same) { this.group = +v; this.shift(); } this.tool = { t: 'none' }; this.panel = null; this.pick = null; break; }
      case 'fast': this.setSpeed(this.speed === 1 ? 2 : this.speed === 2 ? 5 : 1); break;
      case 'home': this.menu = ''; this.go(63, 56); break;
      case 'tend': s.tend = !s.tend; break;
      case 'hire': why = hire(s, v as Service); if (!why) play('good'); break;
      case 'unhire': if (keep !== `un${v}` && v === 'seed') { o.sure = `un${v}`; this.toast('Si lo dejas, muere todo lo que creció con su semilla. Toca otra vez para hacerlo', 'bad'); } else { drop(s, v as Service); play('bad'); } break;
      case 'copyseed': why = copy(s); if (!why) play('good'); break;
      case 'unsold': sell(s, false); play('good'); break;
      case 'sold': if (keep !== 'sold') { o.sure = 'sold'; this.toast('Toca otra vez para firmar', 'bad'); } else { sell(s, true); play('bad'); } break;
      case 'exit': window.dique?.keep(); phone?.ask({ t: 'exit' }); break;
      case 'fresh': if (this.intro && keep !== 'fresh') { o.sure = 'fresh'; break; } this.replace(begin(1 + Math.floor(Math.random() * 99999))); break;
      case 'panel': this.panel = this.panel === v ? null : (v as Panel); this.pick = null; this.menu = ''; this.tool = this.panel === 'zones' ? { t: 'zone' } : { t: 'none' }; break;
      case 'close': this.panel = null; this.pick = null; this.tool = { t: 'none' }; break;
      case 'group': this.group = +v; this.shift(); break;
      case 'tool': if (v === 'plant' && this.panel) this.go(62, 80); this.setTool(v); break;
      case 'done': this.tool = { t: 'none' }; break;
      case 'turn': this.turned = !this.turned; break;
      case 'speed': this.setSpeed(+v); break;
      case 'view': this.r.turn(performance.now(), this.still); play('turn'); break;
      case 'over': case 'overlay': this.over = this.over === v ? 'none' : (v as Overlay); this.menu = ''; if (this.over !== 'none') this.toast(`En el mapa: ${OVER.find((q) => q[0] === this.over)![1].toLowerCase()}`, 'info'); break;
      case 'sound': mute(!muted); phone?.ask({ t: 'mute', v: muted }); break;
      case 'hush': this.hush.set(v, s.tick + DAY / 2); break;
      case 'goal': { const g = goals(s).find((q) => q.id === v); if (g?.panel) { this.panel = g.panel; this.pick = null; } if (g?.see) return this.act('see', `${g.see}`); if (g?.x !== undefined) this.go(g.x, g.y!); if (g?.build) this.setTool(g.build === 'wall' ? 'wall1' : g.build); break; }
      case 'tip': this.tipDo(); break;
      case 'spot': { const [x, y] = v.split(',').map(Number); if (x >= 0) this.go(x, y); break; }
      case 'visit': this.visit = !this.visit; this.panel = this.visit ? null : 'rival'; this.pick = null; this.menu = ''; this.tool = { t: 'none' }; this.follow = 0; { const f = this.visit ? this.s.rival?.foes[0] : undefined; this.go(f?.x ?? 60, f?.y ?? 57); } break;
      case 'agree': { const [give, n, take, m] = v.split(','); why = agree(s, { give: give as Res | 'river', n: +n, take: take as Res, m: +m, next: 0, miss: 0 }); if (!why) play('good'); break; }
      case 'unagree': leave(s, v); break;
      case 'succor': why = help(s, true); if (!why) play('good'); break;
      case 'deny': help(s, false); play('bad'); break;
      case 'beg': why = beg(s, v as Res); if (!why) { play('good'); this.toast('Salen hacia aquí', 'good'); } break;
      case 'stand': why = stand(s, v === 'yes'); if (!why) { play(v === 'yes' ? 'good' : 'place'); if (v !== 'yes') this.panel = null; } break;
      case 'amends': why = amends(s); if (!why) play('good'); break;
      case 'gift': why = gift(s); if (!why) { play('good'); this.toast('Sale por el camino del norte', 'good'); } break;
      case 'rob': if (keep !== 'rob') o.sure = 'rob'; else { why = rob(s); if (!why) play('place'); } break;
      case 'law': o.law = o.law === v ? '' : v; break;
      case 'note': o.fact = o.fact === v ? '' : v; break;
      case 'propose': why = propose(s, v); if (!why) { play('place'); o.law = ''; } break;
      case 'repeal': why = repeal(s, v); break;
      case 'charters': o.sure = keep === 'charter' || keep.startsWith('to-') ? '' : 'charter'; break;
      case 'charter': if (keep !== `to-${v}`) o.sure = `to-${v}`; else { why = charterTo(s, v); if (!why) play('place'); } break;
      case 'ruin': { const f = s.fallen.find((q) => q.id === +v); if (f) { this.choosePick({ type: 'fallen', id: f.id }); this.go(f.x + f.w / 2, f.y + f.h / 2); } break; }
      case 'raise': { const [id, slow] = v.split(','), f = s.fallen.find((q) => q.id === +id); why = raise(s, +id, !slow); if (!why && f) { play('place'); this.toast(slow ? `${KIND[f.kind].name}: a la cola` : `${KIND[f.kind].name}: material y manos, lo primero`, 'good'); this.panel = this.pick = null; } break; }
      case 'clear': if (keep !== `clear${v}`) o.sure = `clear${v}`; else { clear(s, +v); this.panel = this.pick = null; } break;
      case 'see': { const q = get(s, +v); if (q) { this.choosePick({ type: 'building', id: q.id }); this.go(q.x + q.w / 2, q.y + q.h / 2); } break; }
      case 'who': case 'follow': { const c = s.citizens.find((q) => q.id === +v); if (c) { this.choosePick({ type: 'citizen', id: c.id }); this.go(c.x, c.y); if (a === 'follow') this.follow = c.id; } break; }
      case 'cart': case 'barge': { const c = [...s.carts, ...s.barges].find((q) => q.id === +v); if (c) { this.choosePick({ type: a, id: c.id }); o.stop = -1; this.go(c.x, c.y); } break; }
      case 'res': o.res = o.res === v ? null : (v as Res); break;
      case 'haul': case 'build': case 'guard': s.crew[a] = Math.max(0, Math.min(s.citizens.length, s.crew[a] + +v)); break;
      case 'fleet': why = buyFleet(s, v as 'cart' | 'barge'); if (!why) play('good'); break;
      case 'stop': o.stop = o.stop === +v ? -1 : +v; break;
      case 'route': case 'good': case 'addstop': case 'unstop': case 'ferry': {
        const g = s.barges.find((q) => q.id === this.pick?.id); if (!g) break;
        if (a === 'route') g.on = !g.on; else if (a === 'good') why = toggleGood(g, o.stop, v as Res); else if (a === 'ferry') why = ferry(s, g);
        else if (a === 'unstop') { const t = townOf(s, g.stops[+v]?.dock); if (t) why = trade(s, g, t); else dropStop(g, +v); o.stop = -1; } else { why = addStop(g, +v); if (!why) o.stop = g.stops.length - 1; }
        break;
      }
      case 'trade': { const [q, z] = v.split(','), g = s.barges.find((c) => c.id === +q), t = townOf(s, +z); if (g && t) { why = trade(s, g, t); if (!why) play('good'); o.stop = -1; } break; }
      case 'help': case 'nohelp': { const t = townOf(s, +v); if (t) { reply(s, t, a === 'help'); play(a === 'help' ? 'good' : 'bad'); } break; }
      case 'admit': case 'turn away': { const g = s.skiffs.find((c) => c.id === +v); if (g) { admit(s, g, a === 'admit'); play(a === 'admit' ? 'good' : 'bad'); } break; }
      case 'yes': case 'half': case 'no': { const w = answer(s, +v, a); if (w) this.toast(w, 'bad'); else play(a === 'no' ? 'bad' : 'good'); break; }
      case 'listen': if (listen(s)) play('good'); break;
      case 'disperse': disperse(s); play('bad'); break;
      case 'season': s.seasonShift = (s.seasonShift + +v - seasonOf(s) + 4) % 4; break;
      case 'storm': storm(s); break;
      case 'raid': { const r = raid(s, true); if (r) this.act('raider', `${r.id}`); break; }
      case 'raider': { const r = s.raiders.find((q) => q.id === +v); if (r) { this.choosePick({ type: 'raider', id: r.id }); this.go(r.x, r.y); } break; }
      case 'defend': case 'let': { const r = s.raiders.find((q) => q.id === +v); if (r) { if (a === 'let') { pass(r); this.panel = this.pick = null; } else { why = defend(s, r); if (!why) play('good'); } } break; }
      case 'harbor': if (s.harbor) goOut(s); else { harbor(s); play('good'); } break;
      case 'escort': { const g = s.barges.find((q) => q.id === this.pick?.id); if (g) { if (+v > 0 && !s.crew.guard) why = 'No hay nadie de guardia: repártelo en Gente'; else g.escort = Math.max(0, Math.min(ESCORT, s.crew.guard, g.escort + +v)); } break; }
      case 'surge': surge(s, 0.12); break;
      case 'blackout': s.blackout = DAY / 4; say(s, 'Apagón general', 'bad'); break;
      case 'side': o.side = +v; break;
      case 'beast': o.beast = +v; break;
      case 'scar': { const q = s.scars.find((z) => z.id === +v); if (q) { this.choosePick({ type: 'scar', id: q.id }); this.go(q.stone !== undefined ? X(q.stone) : q.x, q.stone !== undefined ? Y(q.stone) : q.y); } break; }
      case 'strengthen': why = strengthen(s, +v); if (!why) play('place'); break;
      case 'tale': { const q = s.tales.find((z) => z.id === +v); if (q) { q.seen = true; this.choosePick({ type: 'tale', id: q.id }); this.go(X(q.plate ?? q.i), Y(q.plate ?? q.i)); } break; }
      case 'ground': { const q = s.tales.find((z) => z.id === +v); if (q) { this.act('close', ''); this.go(X(q.plate ?? q.i), Y(q.plate ?? q.i)); } break; }
      case 'grant': why = grant(s, +v); if (!why) play('good'); break;
      case 'force': why = force(s, +v); if (!why) play('bad'); break;
      case 'teach': why = teach(s, +v); if (!why) play('good'); break;
      case 'dismiss': dismiss(s); play('tap'); break;
      case 'chief': why = settle(s, v === 'yes'); if (!why) { play(v === 'yes' ? 'good' : 'place'); this.panel = null; } break;
      case 'camp': why = set(s, v as Way3); if (!why) { play('good'); this.toast('Salen hacia el campamento', 'good'); } break;
      case 'crew': why = crew(s, ALLY.folk[+v]); break;
      case 'feign': why = feign(s); if (!why) { play('good'); this.toast('La guardia se quedará en casa', 'good'); } break;
      case 'inform': why = inform(s); if (!why) { play('place'); this.panel = null; } break;
      case 'quit': why = quit(s); if (!why) { play('place'); this.panel = null; } break;
      case 'hunt': why = hunt(s); if (!why) { play('good'); this.toast('Salen a por el ojeador', 'good'); } break;
      case 'spy': { const i = spied(s)?.eye?.i; if (i !== undefined) { this.panel = null; this.go(X(i), Y(i)); } break; }
      case 'yard': if (s.school) this.go(X(s.school.i), Y(s.school.i) + 1); break;
      case 'carve': why = carve(s, +v); if (!why) { play('good'); this.act('tale', v); return; } break;
      case 'honour': why = honour(s, +v); if (!why) { play('good'); this.act('scar', v); return; } break;
      case 'bury': if (keep !== `bury${v}`) o.sure = `bury${v}`; else { why = bury(s, +v); if (!why) play('bad'); } break;
      case 'embrace': { const q = get(s, +v); why = q ? embrace(s, q) : ''; if (!why) play('good'); break; }
      case 'cure': { const q = get(s, +v); why = q ? cure(s, q) : ''; if (!why) play('place'); break; }
      case 'ready': why = ready(s, v as BeastId); if (!why) play('good'); break;
      case 'brace': { const w = s.omen?.way; why = w ? take(s, w, v as Step) : 'Ya no vienen'; if (!why) { play(v === 'levy' ? 'good' : 'place'); this.toast({ tower: 'Levantan una torre allí', fort: 'Van a reforzarlo', levy: 'Se suman a la guardia' }[v as Step], 'good'); } break; }
      case 'entry': { const w = s.omen?.way; this.panel = null; if (w) this.go(X(w.i), Y(w.i)); break; }
      case 'prune': prune(s, +v); play('place'); break;
      case 'wave': { const id = BEASTS[o.beast - 1]?.id; if (id) launch(s, o.size, id === 'tide' ? 3 : o.side, Array(o.size).fill(id)); else launch(s, o.size, o.side); const f = s.foes.at(-1); if (f) this.go(f.x, f.y); this.setSpeed(1); break; }
      case 'auto': s.autoWaves = !s.autoWaves; if (s.nextWave < s.tick) s.nextWave = s.tick + DAY; break;
      case 'new': if (keep === 'new') { const q = document.querySelector('[data-a="seed"]') as HTMLInputElement; this.replace(begin(Math.max(1, Math.floor(+q.value) || 1))); } else o.sure = 'new'; break;
      case 'copy': { const t = save(s); const ok = () => { o.note = 'Copiada. Pégala donde quieras guardarla.'; this.draw(true); }, no = () => { if (phone) { phone.ask({ t: 'copy', s: t }); ok(); return; } o.load = true; o.note = 'No he podido copiarla: selecciona el texto y cópialo.'; this.draw(true); (document.querySelector('[data-a="text"]') as HTMLTextAreaElement).value = t; }; try { navigator.clipboard.writeText(t).then(ok, no); } catch { no(); } break; }
      case 'loader': o.load = !o.load; o.note = ''; break;
      case 'load': try { this.replace(load((document.querySelector('[data-a="text"]') as HTMLTextAreaElement).value)); this.toast('Partida cargada', 'good'); } catch { o.note = 'Ese texto no es una partida de Dique. Cópialo entero y prueba otra vez.'; } break;
      case 'zone': o.zone = +v; break;
      case 'ward': o.zone = 6; this.panel = 'zones'; this.pick = null; this.menu = ''; this.tool = { t: 'zone' }; break;
      case 'curfew': s.policy[o.zone].curfew = !s.policy[o.zone].curfew; break;
      case 'ration': s.policy[o.zone].ration = +v as 0 | 1 | 2; break;
      case 'repair': s.policy[o.zone].repair = +v; break;
      case 'sluice0': case 'sluice1': case 'sluice2': case 'sluice3': if (jammed(s, +a[6])) { why = 'Está atrancada: hay que esperar a que la arreglen'; break; } s.canal.gate[+a[6]] = +v as 0 | 1 | 2; play('place'); break;
      case 'sow': { const [id, crop] = v.split(':'), q = get(s, +id); if (q) { sow(s, q, crop); play('place'); } break; }
      case 'sowall': { const n = sowAll(s); if (n) { play('good'); this.toast(n > 1 ? `Siembran ${n} campos` : 'Siembran un campo', 'good'); } break; }
      case 'scrub': { const b = get(s, +v); why = b ? scrub(s, b) : ''; if (!why) play('place'); break; }
      case 'first': serveFirst(s, +v); play('place'); break;
      case 'gates': turnTo(s, `set${v}`); play('place'); break;
      case 'tankat': { const q = get(s, +v); this.setTool('cistern'); if (q) this.go(q.x, q.y); break; }
      case 'sluices': s.canal.gate = [2, 2, 2, 2]; play('place'); break;
      case 'gate': setGate(s, i, +v); play('place'); break;
      case 'rewall': lay(s, 'wall', i, +v); break;
      case 'regate': lay(s, 'gate', i, 0); break;
      case 'unwall': case 'unwork': lay(s, 'raze', i, 0); break;
      default: if (!b) break;
        if (a === 'priority') b.priority = +v; else if (a === 'mode') b.mode = (['on', 'pause', 'quarantine'] as const)[+v]; else if (a === 'pin') b.pin = !b.pin; else if (a === 'upgrade') { if (upgrade(s, b)) this.toast(`${KIND[b.kind].name}: en marcha hacia ${TIERS[b.tier + 1].name.toLowerCase()}`, 'info'); D(s).version++; } else if (a === 'downgrade') why = downgrade(s, b); else if (a === 'requisition') why = requisition(s, b);
        else if (a === 'salvage') { if (keep !== `raze${b.id}`) o.sure = `raze${b.id}`; else { why = salvage(s, b); play('place'); if (!why) { this.pick = null; this.panel = null; } } }
    }
    if (why) { this.toast(why, 'bad'); play('no'); }
    this.draw(true);
  }
  private tipDo() {
    const t = this.tip, s = this.s; if (!t) return; play('tap');
    if (t.order === 'ferry') { const g = s.barges.find((q) => q.id === t.barge); if (g) { ferry(s, g); play('good'); } }
    if (t.order === 'stop') { const g = s.barges.find((q) => q.id === t.barge), why = g ? addStop(g, t.see!) : ''; if (why) this.toast(why, 'bad'); else play('good'); }
    if (t.order === 'raise') { this.act('raise', `${t.fell}`); if (t.x !== undefined) this.go(t.x, t.y!); return; }
    if (t.order === 'pin') { const b = get(s, t.see!); if (b) { b.pin = true; play('good'); this.go(b.x, b.y); } return this.draw(true); }
    if (t.order === 'first') { serveFirst(s, t.see!); const b = get(s, t.see!); play('good'); this.toast('Los repartidores van allí primero', 'good'); if (b) this.go(b.x, b.y); return this.draw(true); }
    if (t.order === 'scrub') { this.act('scrub', String(t.see)); const b = get(s, t.see!); this.toast('Van a limpiarlo', 'good'); if (b) this.go(b.x, b.y); return this.draw(true); }
    if (t.order === 'sow') return this.act('sowall', '');
    if (t.barge) return this.act('barge', `${t.barge}`); if (t.scar) return this.act('scar', `${t.scar}`); if (t.tale) return this.act('tale', `${t.tale}`); if (t.who) { if (t.id.startsWith('teach')) s.quiet.school = s.tick + DAY * 4; return this.act('who', `${t.who}`); } if (t.see) return this.act('see', `${t.see}`);
    if (t.raid) return this.act('raider', `${t.raid}`);
    if (t.order === 'harbor') return this.act('harbor', '');
    if (t.order === 'barge') return this.act('fleet', 'barge');
    if (t.order === 'close') { shutAll(s); play('place'); }
    else if (t.order === 'open') { for (let i = 0; i < N * N; i++) if (s.gate[i]) { s.gate[i] = 1; D(s).dirty.add(i); } play('place'); }
    else if (t.order === 'ward') return this.act('ward', '');
    else if (t.order === 'mend') { const why = mend(s); if (why) this.toast(why, 'bad'); else play('place'); }
    else if (t.order === 'bridge') { rebridge(s); play('place'); }
    else if (t.order === 'spill') { s.canal.gate = [2, 2, 2, 2]; play('place'); this.toast('Compuertas abiertas', 'good'); return this.draw(true); }
    else if (t.order?.startsWith('set')) { const what = sluiceText(s, [...t.order.slice(3)].map(Number)); turnTo(s, t.order); play('place'); this.toast(what, 'good'); }
    if (t.build) this.setTool(t.build === 'wall' ? 'wall1' : t.build); else if (t.panel) { this.panel = t.panel; this.pick = null; }
    if (t.x !== undefined) this.go(t.x, t.y!);
  }
  replace(s: State) { this.s = s; this.visit = false; this.pick = null; this.panel = null; this.tool = { t: 'none' }; this.intro = false; this.open.load = false; this.open.sure = ''; this.open.note = ''; this.seen = s.tick; this.read = s.chapter; this.page = -1; this.saved = false; this.hush.clear(); this.won = new Set(goals(s).filter((g) => g.done).map((g) => g.id)); this.setSpeed(1); this.go(63, 56); }

  /** A finished stroke with whatever is in hand. */
  private use() {
    const s = this.s, t = this.tool, l = this.span(); let ok = 0, why = '';
    if (t.t === 'build') { const o = this.corner(t.kind, this.hover); why = build(s, t.kind, X(o), Y(o), this.turned); if (why && s.guide?.at === 'cook') { const k = kitchen(s); if (k >= 0) why = build(s, t.kind, X(k), Y(k)); } if (!why) { ok = 1; guide(s); this.tool = { t: 'none' }; if (!s.guide) this.toast(`${KIND[t.kind].name}: hacen falta material y manos`, 'info'); } }
    else if (t.t === 'zone') { for (const i of l) if (s.ground[i] < 6) { s.zone[i] = this.open.zone; ok++; } }
    else if (t.t !== 'none') for (const i of l) { const q = lay(s, t.t, i, t.t === 'road' || t.t === 'wall' ? t.tier : 0); if (q) why = q; else ok++; }
    play(ok ? 'place' : 'no'); if (!ok && why) this.toast(why, 'bad'); this.draw(true);
  }

  // ---------------------------------------------------------------- Fingers, mouse and keys
  private listen() {
    const el = this.r.el, cam = this.r.cam, held = new Map<number, { x: number; y: number }>(); let moved = 0, two = 0, last = 0, paint = false;
    const spot = (e: { clientX: number; clientY: number }) => { const b = el.getBoundingClientRect(); return { x: (e.clientX - b.left) * this.r.dpr, y: (e.clientY - b.top) * this.r.dpr }; };
    document.addEventListener('click', (e) => { wake(); const b = (e.target as HTMLElement).closest?.('[data-a]') as HTMLButtonElement | null; if (b && b.tagName === 'BUTTON' && !b.disabled) this.act(b.dataset.a!, b.dataset.v ?? ''); });
    document.addEventListener('input', (e) => {
      const q = e.target as HTMLInputElement, a = q.dataset?.a, v = +q.value, s = this.s, b = this.pick?.type === 'building' ? get(s, this.pick.id) : undefined; if (!a) return;
      if (a === 'find') { this.open.find = q.value; const n = q.selectionStart; this.draw(true); const f = document.querySelector('[data-a="find"]') as HTMLInputElement; f.focus(); f.setSelectionRange(n, n); return; }
      if (a === 'tax') s.tax = v / 100; else if (a === 'subsidy') s.subsidy = v / 100; else if (a === 'cap') s.cap = v / 10; else if (a === 'wage') s.wage = v; else if (a === 'size') this.open.size = v; else if (a === 'ztax') s.policy[this.open.zone].tax = v / 100; else if (a === 'throttle' && b) b.throttle = v / 100; else if (a === 'floor' && b) b.floor = v; else return;
      const show = q.parentElement?.querySelector('b'); if (show) show.textContent = a === 'cap' ? `×${num(v / 10, 1)}` : a === 'wage' || a === 'size' || a === 'floor' ? num(v) : `${v} %`;
    });
    document.addEventListener('change', (e) => { if ((e.target as HTMLInputElement).type === 'range') { (e.target as HTMLElement).blur(); this.draw(true); } });
    el.addEventListener('contextmenu', (e) => e.preventDefault());
    el.addEventListener('pointerdown', (e) => {
      wake(); el.setPointerCapture(e.pointerId); held.set(e.pointerId, spot(e)); cam.go = null; cam.vx = cam.vy = 0; this.follow = 0; if (held.size === 1) moved = 0; last = performance.now();
      if (held.size === 2) { const [a, b] = [...held.values()]; two = Math.hypot(a.x - b.x, a.y - b.y); paint = false; this.line = -1; moved = 99; return; }
      paint = this.tool.t !== 'none' && this.tool.t !== 'build' && e.button === 0; const p = spot(e), i = cam.pick(this.s, p.x, p.y); if (this.tool.t !== 'none') this.hover = i; if (paint) this.line = i;
    });
    el.addEventListener('pointermove', (e) => {
      const p = spot(e), o = held.get(e.pointerId); if (!o) { if (this.tool.t !== 'none') this.hover = cam.pick(this.s, p.x, p.y); return; }
      const dx = p.x - o.x, dy = p.y - o.y; held.set(e.pointerId, p); moved += Math.hypot(dx, dy) / this.r.dpr;
      if (held.size === 2) { const [a, b] = [...held.values()], d = Math.hypot(a.x - b.x, a.y - b.y); cam.pan(-dx / 2, -dy / 2); if (d / two > 1.28 || d / two < 0.78) { cam.zoomAt(cam.zoom + (d > two ? 1 : -1), (a.x + b.x) / 2, (a.y + b.y) / 2); two = d; } return; }
      if (paint) { const i = cam.pick(this.s, p.x, p.y); if (i >= 0) this.hover = i; return; }
      if (moved < 6) return; const now = performance.now(), dt = Math.max(8, now - last) / 1000; last = now; cam.pan(-dx, -dy); cam.vx = cam.vx * 0.6 - (dx / dt) * 0.4; cam.vy = cam.vy * 0.6 - (dy / dt) * 0.4;
    });
    const up = (e: PointerEvent) => {
      const had = held.delete(e.pointerId); if (!had) return; if (this.visit) moved = 99; if (performance.now() - last > 90) cam.vx = cam.vy = 0; if (this.still) cam.vx = cam.vy = 0; if (held.size) return;
      if (e.type === 'pointercancel') { this.line = -1; return; }
      if (paint && this.line >= 0 && this.hover >= 0) { this.use(); this.line = -1; if (e.pointerType !== 'mouse') this.hover = -1; return; }
      if (moved >= 6 || e.button > 0) return; const p = spot(e);
      if (this.tool.t === 'build') { this.hover = cam.pick(this.s, p.x, p.y); if (this.hover >= 0) this.use(); return; }
      if (this.menu) { this.menu = ''; this.draw(true); return; }
      { const l = spots(this.s), i = l.length ? cam.pick(this.s, p.x, p.y) : -1; if (i >= 0 && l.some((q) => Math.abs(X(q) - X(i)) < 3 && Math.abs(Y(q) - Y(i)) < 3)) { const why = touch(this.s); if (why) this.toast(why, 'bad'); play(why ? 'no' : 'place'); this.draw(true); return; } }
      const h = this.r.hit(this.s, p.x, p.y); this.choosePick(h); if (h) play('tap'); this.draw(true);
    };
    el.addEventListener('pointerup', up); el.addEventListener('pointercancel', up);
    let wheel = 0; el.addEventListener('wheel', (e) => { e.preventDefault(); const p = spot(e); if (!e.ctrlKey && Math.abs(e.deltaX) > Math.abs(e.deltaY)) { cam.pan(e.deltaX * this.r.dpr, e.deltaY * this.r.dpr); return; } wheel += e.deltaY; if (Math.abs(wheel) > (e.ctrlKey ? 12 : 60)) { cam.zoomAt(cam.zoom - Math.sign(wheel), p.x, p.y); wheel = 0; } }, { passive: false });
    addEventListener('keydown', (e) => {
      const f = e.target as HTMLElement; if (/INPUT|TEXTAREA/.test(f.tagName) || e.ctrlKey || e.metaKey || e.altKey) return;
      const k = e.key.toLowerCase(), ui = f.closest?.('#side,#pal,#mid,#bar,#top,#tip');
      if (this.intro) { if (k === 'enter' && !ui) { e.preventDefault(); this.act('start', ''); } return; }
      // Tab turns the camera, as asked; while a menu has the focus it keeps its usual meaning.
      if (k === 'tab' && !ui && !e.shiftKey) { e.preventDefault(); this.act('view', ''); }
      else if (k === ' ' && !ui) { e.preventDefault(); this.setSpeed(this.speed ? 0 : this.pace); this.draw(true); }
      else if (k === '1' || k === '2' || k === '3') this.act('speed', ['1', '2', '5'][+k - 1]);
      else if (k === 'b') this.act('make', '0'); else if (k === 'r') this.act('turn', '');
      else if (k === 'escape') { if (this.tool.t !== 'none' || this.menu) { this.tool = { t: 'none' }; this.menu = ''; if (this.panel === 'zones') this.panel = null; this.draw(true); } else this.act('close', ''); (document.activeElement as HTMLElement)?.blur?.(); }
      else if (k === '+' || k === '=') cam.zoomAt(cam.zoom + 1, cam.w / 2, cam.h / 2); else if (k === '-') cam.zoomAt(cam.zoom - 1, cam.w / 2, cam.h / 2);
      else this.keys.add(k);
    });
    addEventListener('keyup', (e) => this.keys.delete(e.key.toLowerCase())); addEventListener('blur', () => this.keys.clear());
  }
  keys = new Set<string>();
  /** Keys that move the map while held, and following someone. */
  steer(dt: number) {
    const k = this.keys, v = 620 * this.r.dpr * dt, x = +(k.has('d') || k.has('arrowright')) - +(k.has('a') || k.has('arrowleft')), y = +(k.has('s') || k.has('arrowdown')) - +(k.has('w') || k.has('arrowup'));
    if (x || y) { this.r.cam.go = null; this.follow = 0; this.r.cam.pan(x * v, y * v); }
    if (this.follow) { const c = this.s.citizens.find((q) => q.id === this.follow); if (c) this.r.cam.go = this.aim(c.x, c.y); else this.follow = 0; }
  }
}
