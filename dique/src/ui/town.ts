/** The finger, the clock and what floats over the map. What can be done to the city goes through town/; what the panels say, through panels.ts. */
import { play, wake } from '../audio.ts';
import { phone } from '../phone.ts';
import { FAC, FACS, GOOD, GOODS, GROUPS, LAWS, LAW_IDS, RANKS, ROADS, SEASONS, SERVICE, SERVICES, TAX_MAX, ZONE, ZONES, type Good, type LawId, type Sector, type ServiceId, type Zone } from '../town/data.ts';
import { GX, GY, X, Y, apply, begin, cannot, date, dayOf, draftRoad, draftWipe, draftZone, get, hourOf, load, meals, mood, net, owed, people, put, raze, room, save, step, street, want, who, type City, type Draft, type Person } from '../town/index.ts';
import { advice } from '../town/advice.ts';
import { labour, spot } from '../town/council.ts';
import { borrow, canBorrow } from '../town/economy.ts';
import { child, hands, hire, tileOf } from '../town/folk.ts';
import { demand } from '../town/growth.ts';
import { mayor, stroll, walk, type Mayor } from '../town/mayor.ts';
import { tell, weight } from '../town/memory.ts';
import { MATTERS, answer, promise, vote, type Option } from '../town/politics.ts';
import { TownView, nightOf, ramp, type Layer, type View } from '../render/town.ts';
import { button, esc, icon } from './kit.ts';
import { LAYERS, city, council, face, kw, lot, person, store, work } from './panels.ts';
import { GLYPH, costs, dot, views } from './words.ts';
import { buscaUrl, entry, job, lab as labSheet, libro, page, pieza, reads, typedOk, won } from './lab.ts';
import { caseOf, hand, hint, meter, practice, type Mark } from '../town/lab.ts';
import { type Slot } from '../town/book.ts';
import { PIEZA } from '../town/pieces.ts';

type Tool = { t: 'none' } | { t: 'zone'; z: Zone } | { t: 'road'; kind: 1 | 3 } | { t: 'wipe' } | { t: 'put'; id: ServiceId };
type Tray = '' | 'zones' | 'things' | 'maps'; type Panel = '' | 'store' | 'work' | 'council' | 'city' | 'lot' | 'who' | 'lab';
const big = (n: number) => Math.round(n).toLocaleString('es'), SPEEDS = [1, 3, 8], NIGHT = 24;

export class TownUI {
  c: City; me: Mayor; tool: Tool = { t: 'none' }; tray: Tray = ''; panel: Panel = ''; group: string = 'Energía'; layer: Layer = ''; speed = 1; pace = 1; nap = false; intro = true; full: '' | 'rank' | 'over' | 'fresh' | 'hello' = ''; asking = false;
  draft: Draft | null = null; ghost: View['ghost'] = null; from = -1; pick = 0; who = 0; follow = 0;
  /** El cuaderno: qué problema se mira, lo que se ha elegido, lo que dijo el solucionador y la ficha recién aprendida. */
  task = 0; ans: Record<string, number> = {}; mark: Mark | null = null; learnt = ''; hecho: string[] = []; typed: Record<string, string> = {}; typing = ''; card = ''; pieza = ''; libro = ''; saved: boolean; past = ''; old = false; calls = { keep: () => {}, exit: () => {} };
  private root = document.getElementById('town')!; private html: Record<string, string> = {}; private told = 0; private rank: number; private acc = 0; private pops: { text: string; tone: string; x: number; y: number; until: number }[] = []; private bubble: { f: Person; text: string; until: number } | null = null; private shots = new Map<string, string>(); private app: boolean;
  constructor(public r: TownView, c: City | null, o: { app: boolean; past?: string; old?: boolean }) {
    this.saved = !!c; this.app = o.app; this.past = o.past ?? ''; this.old = !!o.old; this.c = c ?? this.fresh(); this.me = mayor(this.c); this.rank = this.c.rank; this.told = this.c.tick;
    this.root.innerHTML = ['hud', 'pops', 'say', 'tray', 'dock', 'side', 'mid'].map((k) => `<div id="t-${k}"></div>`).join('');
    this.root.addEventListener('click', (e) => { const b = (e.target as HTMLElement).closest<HTMLElement>('[data-a]'); if (b && !(b as HTMLButtonElement).disabled) { wake(); this.act(b.dataset.a!, b.dataset.v ?? ''); } }); this.home(); this.fingers(); this.draw();
  }
  private fresh() { return begin(1 + Math.floor(Math.random() * 9999)); }
  home() { const h = this.c.lots.find((l) => l.kind === 'hall'); if (h) { this.r.cam.x = h.x - 1; this.r.cam.y = h.y; } }
  use(c: City) { this.c = c; this.me = mayor(c); this.rank = c.rank; this.told = c.tick; this.shut(); this.pops = []; this.shots.clear(); this.nap = false; }
  drop() { this.tool = { t: 'none' }; this.draft = this.ghost = null; this.from = -1; }
  private shut() { if (this.learnt) this.learnt = ''; this.card = ''; this.pieza = ''; this.libro = ''; this.panel = ''; this.tray = ''; this.layer = ''; this.full = ''; this.pick = this.who = this.follow = 0; this.asking = false; this.drop(); }
  private door(p: Panel) { this.shut(); this.panel = p; }

  // ---------------------------------------------------------------- What each button does
  private does: Record<string, (v: string) => void> = {
    play: () => { if (this.saved) this.start(); else { this.intro = false; this.full = 'hello'; } }, begin: () => this.start(), exit: () => this.calls.exit(),
    fresh: () => { if (this.full !== 'fresh' && this.intro) this.full = 'fresh'; else { this.use(this.fresh()); this.home(); this.saved = false; this.past = ''; this.intro = false; this.full = 'hello'; } },
    rewind: () => { try { this.use(load(this.past)); this.speed = 1; } catch { this.act('fresh', ''); } },
    pause: () => { this.nap = false; this.speed = this.speed ? 0 : this.pace; }, fast: () => { this.nap = false; this.pace = SPEEDS[(SPEEDS.indexOf(this.pace) + 1) % SPEEDS.length]; this.speed = this.pace; }, nap: () => { this.nap = !this.nap; if (this.nap && !this.speed) this.speed = this.pace; },
    tray: (v) => { const on = this.tray === v; this.shut(); if (!on) this.tray = v as Tray; }, panel: (v) => { const on = this.panel === v; this.shut(); if (!on) this.panel = v as Panel; if (v === 'lab') { this.task = -1; this.ans = {}; this.mark = null; } }, close: () => this.shut(),
    group: (v) => { this.shut(); this.tray = 'things'; this.group = v; }, zone: (v) => { this.shut(); this.tray = 'zones'; this.tool = { t: 'zone', z: v as Zone }; }, road: (v) => { this.drop(); this.tray = 'zones'; this.tool = v === 'wipe' ? { t: 'wipe' } : { t: 'road', kind: +v as 1 }; },
    put: (v) => { this.drop(); const id = v as ServiceId; this.tool = { t: 'put', id }; const m = this.r.cam, p = spot(this.c, id, Math.round(m.x), Math.round(m.y), SERVICE[id].shore ? 50 : 24); if (p) { this.aim(p[0], p[1]); m.go = { x: p[0], y: p[1] + 2 }; } }, yes: () => this.confirm(), no: () => this.drop(),
    map: (v) => { this.shut(); this.tray = 'maps'; this.layer = v as Layer; }, layer: (v) => { this.layer = v as Layer; },
    see: (v) => { const l = get(this.c, +v); if (l) { this.door('lot'); this.pick = l.id; this.show(l.x + l.w / 2, l.y + l.h / 2); } }, person: (v) => { const p = who(this.c, +v); if (p) { this.door('who'); this.who = p.id; this.pick = p.home; this.show(p.x, p.y); } }, go: (v) => { const [x, y] = v.split(',').map(Number); this.pops = []; this.r.cam.go = { x, y }; }, hush: () => { this.pops = []; },
    follow: (v) => { this.follow = this.follow === +v ? 0 : +v; }, hear: (v) => { const p = who(this.c, +v); if (p) { walk(this.c, this.me, tileOf(p), p.id); this.follow = p.id; if (!this.speed) this.speed = this.pace; } },
    want: (v) => { const s = v.slice(0, -1) as Sector, h = hands(this.c)[s], free = s === 'build' || s === 'gather' || s === 'land', n = Math.max(0, h.want + (v.endsWith('+') ? 1 : -1)); this.c.want[s] = !free && n >= h.posts ? -1 : n; hire(this.c, false); }, even: () => { labour(this.c); hire(this.c, false); this.pop('Manos repartidas según lo que hace falta', 'info'); },
    aim: (v) => { const g = v.slice(0, -1) as Good, d = v.endsWith('+') ? 20 : -20; this.c.aim[g] = Math.max(0, Math.min(room(this.c), this.c.aim[g] + d)); }, tax: (v) => { this.c.tax = Math.max(0, Math.min(TAX_MAX, this.c.tax + (v === '+' ? 2 : -2))); }, loan: () => { if (!canBorrow(this.c)) { borrow(this.c); play('pay'); } },
    light: (v) => { this.c.first.light = v as 'home'; }, water: (v) => { this.c.first.water = v as 'home'; }, auto: (v) => { this.c.auto = v === '1'; },
    vote: (v) => { const ok = vote(this.c, v as LawId); play(ok ? 'built' : 'no'); }, promise: (v) => promise(this.c, +v as 0), rush: () => { this.c.rush = this.c.rush === this.pick ? 0 : this.pick; },
    raze: () => { const l = get(this.c, this.pick); if (l) { apply(this.c, draftWipe(this.c, l.x, l.y, l.x + l.w - 1, l.y + l.h - 1)); if (get(this.c, l.id)) raze(this.c, l); this.shut(); play('hit'); } },
    lab: (v) => { const i = +v || 0; this.shut(); this.panel = 'lab'; this.task = this.c.lab.open[i] ? i : -1; this.fresh2(); },
    ficha: (v) => { this.card = v; this.pieza = ''; },
    pieza: (v) => { if (!PIEZA[v]) return; if (this.panel !== 'lab') { this.shut(); this.panel = 'lab'; this.task = -1; } this.pieza = v; },
    libro: (v) => { this.libro = v; this.card = ''; this.pieza = ''; },
    atras: () => { if (this.pieza) this.pieza = ''; else if (this.card) this.card = ''; else this.libro = ''; },
    origen: (v) => { if (!v.startsWith('https://commons.wikimedia.org/')) return; if (phone) phone.ask({ t: 'ver', s: v }); else window.open(v, '_blank', 'noopener'); },
    ver: (v) => { const u = buscaUrl(v); if (phone) phone.ask({ t: 'ver', s: u }); else window.open(u, '_blank', 'noopener'); },
    pin: (v) => { const [k, n] = v.split(':'); this.ans[k] = +n; this.mark = null; },
    type: (v) => { this.typing = v; this.mark = null; },
    key: (v) => { const k = this.typing, t = (this.typed[k] ?? '') + v; if (k && t.length < 8 && !(v === ',' && t.split(',').length > 2)) this.put(k, t); },
    del: () => { const k = this.typing; if (k) this.put(k, (this.typed[k] ?? '').slice(0, -1)); },
    tip: () => { const o = this.c.lab.open[this.task]; if (o) { hint(this.c, o); this.mark = null; } },
    meter: (v) => { const o = this.c.lab.open[this.task]; if (o) meter(o, v); },
    train: (v) => { practice(this.c, v); this.shut(); this.panel = 'lab'; this.task = this.c.lab.open.length - 1; this.fresh2(); },
    check: () => {
      const o = this.c.lab.open[this.task]; if (!o) return;
      const card = caseOf(o).card, m = hand(this.c, o, this.ans);
      this.mark = m; play(m.status === 'bien' ? 'built' : 'no');
      if (m.status === 'bien') { this.learnt = card; this.hecho = m.pasos; this.task = -1; this.mark = null; this.fresh2(); }
    },
    decide: () => { this.shut(); this.asking = true; const a = this.c.ask; if (a && a.x >= 0) this.r.cam.go = { x: a.x + 1, y: a.y + 3 }; }, ask: (v) => { answer(this.c, v === '1'); this.asking = false; },
  };
  act(a: string, v: string) { play('tap'); this.does[a]?.(v); this.draw(); }
  /** Deja el cuaderno en blanco y pone el teclado en la primera medida que se pida. */
  private fresh2() {
    this.ans = {}; this.typed = {}; this.mark = null; this.card = ''; this.pieza = ''; this.libro = '';
    const o = this.c.lab.open[this.task];
    this.typing = o ? caseOf(o).slots.find((s: Slot) => s.of || s.free)?.id ?? '' : '';
  }
  /** Lo tecleado se guarda tal cual, con su coma, y se manda en unidades del sistema. */
  private put(k: string, t: string) {
    const o = this.c.lab.open[this.task], s = o && caseOf(o).slots.find((q: Slot) => q.id === k);
    this.typed[k] = t; this.mark = null;
    if (s && typedOk(t)) this.ans[k] = reads(t) * (s.scale ?? 1); else delete this.ans[k];
  }
  /** Brings a place to the piece of map that the panel leaves in sight. */
  private show(x: number, y: number) { const m = this.r.cam, k = innerWidth < 760 ? (0.2 * m.h) / m.zoom / 16 : 0; m.go = { x: x + k, y: y + k }; }
  start() { this.intro = false; this.full = ''; this.saved = true; this.calls.keep(); }
  /** The phone's back button: closes what is on top. False when there was nothing to close. */
  back(): boolean { if (this.intro) { if (this.full) { this.full = ''; this.draw(); return true; } return false; } if (this.full === 'over') return false; if (this.panel === 'lab' && (this.pieza || this.card || this.libro)) { this.act('atras', ''); return true; } if (this.panel || this.tray || this.tool.t !== 'none' || this.asking || this.full === 'rank') { this.act('close', ''); return true; } this.calls.keep(); this.full = ''; this.intro = true; this.draw(); return true; }
  confirm() {
    const c = this.c; if (this.ghost && this.tool.t === 'put') { const g = this.ghost, l = put(c, g.id, g.x, g.y); if (l) { play('place'); if (l.door >= 0) walk(c, this.me, l.door); this.shut(); } else play('no'); return; }
    if (this.draft) { const d = this.draft, i = d.road[0]?.[0] ?? -1; if (apply(c, d)) { play(d.wipe.length ? 'hit' : 'place'); if (i >= 0 && c.road[i]) walk(c, this.me, i); this.draft = null; } else { play('no'); this.pop(d.note || 'No hay dinero para tanto', 'bad'); } }
  }
  private aim(x: number, y: number) { if (this.tool.t !== 'put') return; const id = this.tool.id, s = SERVICE[id], c = this.c, solid = (t: string) => t && !t.startsWith('Faltan'); x -= s.w > 2 ? 1 : 0; y -= s.h > 2 ? 1 : 0; if (solid(cannot(c, id, x, y))) { const p = spot(c, id, x, y, 4); if (p) [x, y] = p; } this.ghost = { id, x, y, ok: !cannot(c, id, x, y), road: street(c, id, x, y)?.road.map((q) => q[0]) ?? [] }; }
  /** One tap marks the whole block between streets; dragging, whatever the finger covers. */
  private block(i: number) { if (this.tool.t !== 'zone' || i < 0) return; const x = Math.floor((X(i) - 5) / GX) * GX + 5, y = Math.floor((Y(i) - 3) / GY) * GY + 3; this.draft = draftZone(this.c, this.tool.z, x, y, x + GX - 2, y + GY - 2); }

  // ---------------------------------------------------------------- The finger
  private fingers() {
    const el = this.r.el, cam = this.r.cam, held = new Map<number, { x: number; y: number }>(), P = (e: PointerEvent | WheelEvent) => ({ x: e.clientX * this.r.dpr, y: e.clientY * this.r.dpr }); let moved = 0, two = 0, last = 0, paint = false;
    const tile = (p: { x: number; y: number }) => cam.pick(this.c, p.x, p.y), trace = (i: number) => { const a = this.from, t = this.tool; if (a < 0 || i < 0) return; const q = [X(a), Y(a), X(i), Y(i)] as const; this.draft = t.t === 'zone' ? draftZone(this.c, t.z, ...q) : t.t === 'road' ? draftRoad(this.c, ...q, t.kind) : t.t === 'wipe' ? draftWipe(this.c, ...q) : null; this.draw(); }, live = () => !this.root.hidden && !this.intro && !this.full;
    el.addEventListener('pointerdown', (e) => { wake(); el.setPointerCapture(e.pointerId); held.set(e.pointerId, P(e)); cam.go = cam.to = null; cam.vx = cam.vy = 0; this.follow = 0; if (held.size === 1) moved = 0; last = performance.now(); if (held.size === 2) { const [a, b] = [...held.values()]; two = Math.hypot(a.x - b.x, a.y - b.y); if (paint) { paint = false; this.draft = null; this.from = -1; } moved = 99; return; } paint = live() && ['zone', 'road', 'wipe'].includes(this.tool.t) && e.button === 0; if (paint) this.from = tile(P(e)); });
    el.addEventListener('pointermove', (e) => {
      const p = P(e), o = held.get(e.pointerId); if (!o) return; const dx = p.x - o.x, dy = p.y - o.y; held.set(e.pointerId, p); moved += Math.hypot(dx, dy) / this.r.dpr;
      if (held.size === 2) { const [a, b] = [...held.values()], d = Math.hypot(a.x - b.x, a.y - b.y); cam.pan(-dx / 2, -dy / 2); if (d > 20 && two > 20) cam.zoomAt((cam.zoom * d) / two, (a.x + b.x) / 2, (a.y + b.y) / 2); two = d; return; }
      if (moved < 7) return; if (paint) { trace(tile(p)); return; } const now = performance.now(), dt = Math.max(8, now - last) / 1000; last = now; cam.pan(-dx, -dy); cam.vx = cam.vx * 0.6 - (dx / dt) * 0.4; cam.vy = cam.vy * 0.6 - (dy / dt) * 0.4;
    });
    const up = (e: PointerEvent) => {
      if (!held.delete(e.pointerId)) return; if (performance.now() - last > 90) cam.vx = cam.vy = 0; if (held.size) return; const p = P(e), i = tile(p), short = moved < 7 && e.type !== 'pointercancel';
      if (paint) { paint = false; if (short) { if (this.tool.t === 'zone') this.block(i); else trace(this.from); play('tap'); } this.from = -1; this.draw(); return; } if (!short || !live()) return;
      if (this.tool.t === 'put') { if (i >= 0) this.aim(X(i), Y(i)); play('tap'); this.draw(); return; } const h = this.r.hit(p.x, p.y), g = i >= 0 ? net(this.c).occ[i] : 0;
      if (h?.me) this.door('city'); else if (h?.f) { this.does.person(String(h.f.id)); } else if (h?.l || g) { const l = h?.l ?? get(this.c, g)!; this.door('lot'); this.pick = l.id; if (p.y > innerHeight * this.r.dpr * 0.36) this.show(l.x + l.w / 2, l.y + l.h / 2); } else if (this.tray !== 'maps') this.shut(); if (this.panel) play('tap'); this.draw();
    };
    el.addEventListener('pointerup', up); el.addEventListener('pointercancel', up); el.addEventListener('wheel', (e) => { e.preventDefault(); const p = P(e); cam.ease(Math.exp(-Math.max(-120, Math.min(120, e.deltaY)) * 0.0025), p.x, p.y); }, { passive: false });
    addEventListener('keydown', (e) => { if (e.key === 'Escape') this.back(); else if (e.key === ' ' && !this.intro) { e.preventDefault(); this.act('pause', ''); } });
  }

  // ---------------------------------------------------------------- Time
  frame(now: number, dt: number, still: boolean) {
    const c = this.c, run = this.full ? 0 : this.intro ? +!this.saved : this.nap && this.speed ? NIGHT : this.speed; this.r.cam.glide(dt); this.acc = Math.min(3, this.acc + (run || this.intro ? dt * 10 : 0));
    for (; this.acc >= 1; this.acc--) { for (let k = 0; k < run; k++) { step(c); if (this.nap && hourOf(c) > 6 && hourOf(c) < 21) { this.nap = false; break; } } const p = run ? stroll(c, this.me) : null; if (p) this.heard(p, now); }
    if (this.follow) { const p = who(c, this.follow); if (p) this.show(p.x, p.y); else this.follow = 0; }
    for (const q of c.news) if (q.t > this.told && q.tone !== 'info') this.pop(q.text, q.tone, q.x, q.y); this.told = Math.max(this.told, c.news.at(-1)?.t ?? 0);
    if (c.rank > this.rank) { this.rank = c.rank; this.shut(); this.nap = false; this.full = 'rank'; play('built'); this.draw(); } if (c.over && this.full !== 'over') { this.shut(); this.full = 'over'; play('lost'); this.draw(); }
    this.r.resize(); this.r.draw(c, this.me, Math.min(1, this.acc) * Math.max(1, run), now, { layer: this.layer, draft: this.draft, zone: this.tool.t === 'zone' ? ZONE[this.tool.z].color : '#fff', ghost: this.ghost, pick: this.pick, who: this.who, zones: this.tray === 'zones', still }); this.talk(now);
  }
  /** You have reached somebody: they say what weighs most on them. */
  private heard(p: Person, now: number) { play('good'); const m = p.mem.filter((q) => q[0] !== 'heard').sort((a, b) => Math.abs(weight(b, dayOf(this.c))) - Math.abs(weight(a, dayOf(this.c))))[0]; this.bubble = { f: p, text: `«${m ? tell(this.c, m) : 'Todavía no me ha pasado nada'}. Gracias por venir»`, until: now + 6500 }; this.html.say = ''; this.draw(); }
  /** Now and then somebody in sight says what is on their mind. */
  private talk(now: number) {
    const e = this.root.querySelector<HTMLElement>('#t-say')!, b = this.bubble; if (this.intro || this.full || this.tray || this.asking || (b && (now > b.until || !this.r.where(b.f)))) { if (b) this.bubble = null; if (e.innerHTML) e.innerHTML = ''; return; }
    if (!b && !this.panel && this.speed === 1 && !this.nap && Math.random() < 0.004) { const l = this.c.folk.filter((f) => f.mem.length && !child(f) && f.act !== 'sleep' && this.sees(f)), f = l[Math.floor(Math.random() * l.length)]; if (f) { const m = f.mem[Math.floor(Math.random() * f.mem.length)]; this.bubble = { f, text: tell(this.c, m), until: now + 4600 }; } }
    if (this.bubble) { const t = `<p>${dot(this.bubble.f.fac)}${esc(this.bubble.text)}</p>`; if (this.html.say !== t || !e.firstElementChild) { this.html.say = t; e.innerHTML = t; } const p = this.r.where(this.bubble.f)!, q = e.firstElementChild as HTMLElement, w = q.offsetWidth / 2 + 8, x = Math.max(w, Math.min(innerWidth - w, p[0] / this.r.dpr)); q.style.transform = `translate(${x}px, ${p[1] / this.r.dpr - 6}px) translate(-50%, -100%)`; }
  }
  private sees(f: Person) { const p = this.r.where(f); return !!p && p[1] / this.r.dpr > 230 && p[1] / this.r.dpr < innerHeight - 110 && p[0] > 60 && p[0] / this.r.dpr < innerWidth - 60; }
  /** What has just happened, one or two at a time. In a hurry, only what is wrong. */
  pop(text: string, tone = 'info', x = -1, y = -1) { if (!text || this.intro || (tone === 'good' && (this.nap || this.speed > 3))) return; const now = performance.now(), old = this.pops.find((p) => p.text === text); if (old) { old.until = now + 3600; return; } if (tone !== 'info') play(tone as 'good'); this.pops.push({ text, tone, x, y, until: now + (tone === 'bad' ? 5200 : 3400) }); if (this.pops.length > 2) this.pops.shift(); this.draw(); }

  // ---------------------------------------------------------------- What is written
  private set(k: string, t: string) { if (this.html[k] === t) return; const e = this.root.querySelector<HTMLElement>(`#t-${k}`)!, y = e.querySelector('.scroll')?.scrollTop ?? 0, x = e.querySelector('.cards')?.scrollLeft ?? 0, was = e.querySelector('h2')?.textContent; this.html[k] = t; e.innerHTML = t; const s = e.querySelector('.scroll'), q = e.querySelector('.cards'); if (s && was === e.querySelector('h2')?.textContent) s.scrollTop = y; if (q) q.scrollLeft = x; e.classList.toggle('still', !!was && was === e.querySelector('h2')?.textContent); }
  draw() {
    const b = document.body.classList, now = performance.now(), g = this.ghost; b.toggle('t-intro', this.intro); b.toggle('t-open', !!this.panel); b.toggle('t-busy', !!this.tray || this.asking || !!this.ghost); if (g?.ok && cannot(this.c, g.id, g.x, g.y)) this.aim(g.x, g.y); this.pops = this.pops.filter((p) => p.until > now); const off = this.intro || this.full === 'hello';
    this.set('hud', off ? '' : this.hud()); this.set('dock', off ? '' : this.dock()); this.set('tray', off || this.panel ? '' : this.trays()); this.set('side', off ? '' : this.sheet()); this.set('mid', this.mid());
    this.set('pops', this.intro || this.full ? '' : this.pops.map((p) => `<button data-a="${p.x >= 0 ? 'go' : 'hush'}" data-v="${p.x},${p.y}" class="${p.tone}">${esc(p.text)}</button>`).join(''));
  }
  private hud() {
    const c = this.c, d = date(c), n = people(c), m = mood(c), tip = advice(c), h = hourOf(c), dark = h >= 22 || h < 5.5, sky = h > 20.5 || h < 6 ? 'moon' : c.sky, busy = !!this.panel || !!this.tray || this.asking;
    return `<div class="line"><button data-a="panel" data-v="store" class="cash${c.cash < 0 ? ' neg' : ''}" aria-label="Caja común: ${big(c.cash)}"><i class="coin"></i><b>${big(c.cash)}</b></button><button data-a="panel" data-v="city" class="folk" aria-label="${n} vecinos, ánimo ${Math.round(m)} de 100">${face(m)}<b>${big(n)}</b></button><div class="time"><button data-a="pause" aria-label="${this.speed ? 'Parar' : 'Seguir'}" class="${this.speed ? '' : 'on'}">${icon(this.speed ? 'pause' : 'play')}</button><button data-a="fast" aria-label="Velocidad ${this.pace}">×${this.pace}</button></div></div>
<div class="line two"><button data-a="panel" data-v="store" class="goods" aria-label="${GOODS.map((g) => `${GOOD[g].name}: ${big(c.pile[g])}`).join('. ')}">${GOODS.map((g) => `<span class="${(g === 'food' ? meals(c) < 1.5 : c.pile[g] < 3) ? 'neg' : ''}">${GLYPH[g]}${big(c.pile[g])}</span>`).join('')}</button><p class="date">${GLYPH[sky]}<span><b>${d.hour}:${String(d.min).padStart(2, '0')}</b><small>Día ${d.day}, ${SEASONS[d.season]}</small></span></p></div>
${busy ? '' : `<div class="line three">${c.lab.open.some((o) => o.lot) ? `<button class="tip hot" data-a="lab" data-v="${c.lab.open.findIndex((o) => o.lot)}"><span>${esc(caseOf(c.lab.open.find((o) => o.lot)!).title)}: te toca a ti</span></button>` : dark || this.nap ? `<button class="tip" data-a="nap"><span>${this.nap ? 'Pasando la noche…' : 'Es de noche. Pasar a la mañana'}</span></button>` : `<button class="tip${tip.hot ? ' hot' : ''}" ${tip.act ? `data-a="${tip.act}" data-v="${tip.v}"` : ''}><span>${esc(tip.text)}</span></button>`}</div>`}`;
  }
  private dock() { const b = (a: string, v: string, t: string) => `<button data-a="${a}" data-v="${v}"${this.tray === v || this.panel === v ? ' class="on"' : ''}>${GLYPH[v === 'council' ? 'sides' : v]}<span>${t}</span></button>`; return b('tray', 'zones', 'Zonas') + b('tray', 'things', 'Construir') + b('panel', 'work', 'Trabajo') + b('panel', 'store', 'Almacén') + b('panel', 'council', 'Bandos') + b('panel', 'city', 'Ciudad'); }
  /** How long a site would take with the hands there are, said the way people say it. */
  private days(hours: number) { const k = Math.max(1, hands(this.c).build.now) * 5, d = hours / Math.min(k, 30); return d < 0.6 ? 'medio día' : d < 1.5 ? 'un día' : `${Math.round(d)} días`; }
  private bar() {
    const d = this.draft, g = this.ghost, c = this.c, t = this.tool; if (g) { const s = SERVICE[g.id], no = cannot(c, g.id, g.x, g.y), need = want(g.id, c), road = street(c, g.id, g.x, g.y)?.cost ?? 0; return this.ok(s.name, no ? `<small class="neg">${esc(no)}</small>` : `<small>Unos ${this.days(s.hours)}${road ? `, y ${road} de la caja para su calle` : ''}</small><span class="gds">${costs(need, c.pile)}</span>`, 'Construir', !no); }
    if (d && (d.zone.length || d.road.length || d.wipe.length)) { const what = d.wipe.length ? 'Derribar' : t.t === 'zone' ? ZONE[t.z].name : t.t === 'road' ? ROADS[t.kind].name : '', say = [d.zone.length ? `${d.zone.length} parcelas` : '', d.road.length ? `${d.road.length} de calle` : '', d.wipe.length ? `${d.wipe.length} casillas` : ''].filter(Boolean).join(' y '), poor = d.cost > c.cash; return this.ok(what, `<small class="${d.note || poor ? 'neg' : ''}">${esc(d.note || (poor ? `Faltan ${big(d.cost - c.cash)}` : say))}</small>`, `${t.t === 'zone' ? 'Marcar' : t.t === 'wipe' ? 'Derribar' : 'Trazar'}<em>${big(d.cost)}</em>`, !d.note && !poor); }
    if (d) return `<div class="hint"><p class="neg">${esc(d.note || 'Aquí no cabe nada: prueba en suelo libre')}</p>${button('no', '✕', { title: 'Dejarlo' })}</div>`; if (t.t === 'none') return ''; return `<div class="hint"><p>${t.t === 'put' ? 'Toca el mapa donde lo quieras' : t.t === 'zone' ? '<b>Toca</b> el mapa para una manzana, o <b>arrastra</b> para dibujarla' : t.t === 'road' ? '<b>Arrastra</b> de un sitio a otro' : '<b>Toca</b> o <b>arrastra</b> por lo que sobra'}. Con dos dedos te mueves.</p>${button('no', '✕', { title: 'Dejarlo' })}</div>`;
  }
  private ok(name: string, text: string, verb: string, can: boolean) { return `<div class="okay">${button('no', '✕', { title: 'Cancelar' })}<div class="what"><b>${name}</b>${text}</div>${button('yes', verb, { kind: 'main', off: !can })}</div>`; }
  private trays() {
    const c = this.c, bar = this.bar(); if (!this.tray && !bar) return ''; if (this.ghost || (this.draft && (this.draft.zone.length || this.draft.road.length || this.draft.wipe.length))) return bar; let h = ''; const t = this.tool;
    if (this.tray === 'zones') { const q = demand(c); h = `<div class="four">${ZONES.map((z) => { const w = q[z], n = Math.round(Math.max(0, w) * 5); return `<button data-a="zone" data-v="${z}" class="${t.t === 'zone' && t.z === z ? 'on' : ''}" style="--tone:${ZONE[z].color}"><i class="sw"></i><b>${ZONE[z].name}</b><span class="want" title="Demanda">${'<i class="y"></i>'.repeat(n)}${'<i></i>'.repeat(5 - n)}</span><small>${w > 0.55 ? 'Hacen falta' : w > 0.15 ? 'Vienen bien' : w > -0.1 ? 'Hay justas' : 'Sobran'}</small></button>`; }).join('')}</div><div class="trio">${[['1', 'roads', 'Calle'], ['3', 'avenue', 'Paseo'], ['wipe', 'wipe', 'Borrar']].map(([v, g, n]) => `<button data-a="road" data-v="${v}" class="${(t.t === 'road' && `${t.kind}` === v) || (t.t === 'wipe' && v === 'wipe') ? 'on' : ''}">${GLYPH[g]}${n}</button>`).join('')}</div>`; }
    else if (this.tray === 'things') { const l = SERVICES.filter((k) => SERVICE[k].group === this.group), e = c.light, w = c.water, wait = owed(c); h = `<div class="tabs">${GROUPS.map((g) => button('group', g, { v: g, on: g === this.group })).join('')}</div>${this.group === 'Energía' ? `<p class="meters"><span class="${e.used > e.made + e.bank ? 'neg' : ''}">Ahora se gastan <b>${kw(e.used)}</b> de ${kw(e.made)} kW</span>${e.room ? `<span>Guardado <b>${big(e.bank)}</b>/${big(e.room)} kWh</span>` : ''}</p>` : this.group === 'Agua' ? `<p class="meters"><span class="${w.used > w.made + w.bank ? 'neg' : ''}">Se beben <b>${kw(w.used)}</b> de ${kw(w.made)} m³ al día</span>${w.room ? `<span>Guardado <b>${big(w.bank)}</b>/${big(w.room)}</span>` : ''}</p>` : GOODS.some((g) => wait[g] > c.pile[g]) ? '<p class="meters"><span>Las obras abiertas ya esperan material</span></p>' : ''}<div class="cards">${l.map((k) => { const s = SERVICE[k], shut = c.rank < s.rank; return `<button data-a="put" data-v="${k}"${shut ? ' disabled' : ''} class="${t.t === 'put' && t.id === k ? 'on' : ''}"><span class="top"><img alt="" src="${this.shot(k)}"><b>${s.name}</b></span><small>${shut ? `Al llegar a ${RANKS[s.rank].name.toLowerCase()}` : s.text}</small>${shut ? '' : `${views(s.views)}<span class="gds">${costs(want(k, c), c.pile)}</span>`}</button>`; }).join('')}</div>`; }
    else if (this.tray === 'maps') { const y = this.layer; h = `<div class="maps">${LAYERS.map(([k, n]) => button('layer', n, { v: k, on: k === y })).join('')}</div><p class="legend">${y === 'fac' ? FACS.map((f) => `<span>${dot(f)}${FAC[f].name.replace('La ', '')}</span>`).join('') : `<span>${y === 'smoke' ? 'Humo' : y === 'life' ? 'Muerta' : y === 'rich' ? 'Pobre' : 'Mal'}</span>${[0, 0.2, 0.4, 0.55, 0.7, 0.9].map((v) => `<i style="background:${ramp(v)}"></i>`).join('')}<span>${y === 'smoke' ? 'Limpio' : y === 'life' ? 'Viva' : y === 'rich' ? 'Fértil' : 'Bien'}</span>`}</p>`; }
    return `<div class="box">${h}${bar}</div>`;
  }
  private shot(k: ServiceId) { const old = this.shots.get(k); if (old) return old; const s = SERVICE[k], q = this.r.look(this.c, { kind: k, lv: 1, look: 1, w: s.w, h: s.h, x: 1, y: 1 }).img.toDataURL(); this.shots.set(k, q); return q; }
  private sheet(): string {
    const c = this.c, l = get(c, this.pick), p = who(c, this.who); if (this.panel === 'lot' && !l) this.panel = ''; if (this.panel === 'who' && !p) this.panel = '';
    const f = { '': () => '', store: () => store(c), work: () => work(c), council: () => council(c), city: () => city(c) + entry(c), lot: () => lot(c, l!), who: () => person(c, p!, this.follow === p!.id), lab: () => (this.pieza ? pieza(this.pieza) : this.card ? page(this.card) : this.libro ? libro(c.lab, this.libro) : (() => { const o = c.lab.open[this.task]; return o ? job(c, o, this.ans, this.typed, this.typing, this.mark) : labSheet(c); })()) }[this.panel](); return f ? `<div class="sheet"><div class="scroll">${f}</div></div>` : '';
  }

  // ---------------------------------------------------------------- In the middle
  private mid(): string {
    const c = this.c; if (this.learnt && !this.intro) return won(this.learnt, this.hecho);
    if (this.intro) {
      if (this.full === 'fresh') return `<div class="paper"><h2>¿Empezar de cero?</h2><p>Se pierde la ciudad de ${big(people(c))} vecinos.</p>${button('fresh', 'Empezar otra', { kind: 'warn' })}${button('close', 'No, seguir con la mía')}</div>`; const d = date(c);
      return `<div class="title2">${this.app ? `<button data-a="exit" class="out2" aria-label="Salir a la portada">${icon('back')}</button>` : ''}<h1 aria-label="Verdant Covenant">VERDANT<br>COVENANT</h1><div class="go2">${button('play', this.saved ? `<b>Seguir</b><small>${RANKS[c.rank].name}, ${big(people(c))} vecinos, año ${d.year}</small>` : '<b>Jugar</b><small>Veintidós personas y un valle muerto</small>', { kind: 'main' })}${this.saved ? button('fresh', 'Otra ciudad') : this.old ? '<p class="note">Las reglas han cambiado de raíz y la ciudad de antes no cabe en ellas. Sigue guardada.</p>' : ''}</div></div>`;
    }
    if (this.full === 'hello') return `<div class="veil"><div class="paper"><h2>El pacto</h2><p>Tú decides qué se levanta, quién trabaja en qué y qué se vota. Ellos viven su vida y se acuerdan de lo que haces.</p><ul class="four4">${FACS.map((f) => `<li style="--tone:${FAC[f].color}"><b>${FAC[f].name}</b><small>${FAC[f].believes}.</small></li>`).join('')}</ul>${button('begin', 'Empezar el primer día', { kind: 'main' })}</div></div>`;
    if (this.full === 'rank') { const r = RANKS[c.rank], l = SERVICES.filter((k) => SERVICE[k].rank === c.rank), w = LAW_IDS.filter((k) => LAWS[k].rank === c.rank); return `<div class="veil"><div class="paper"><h2>Ya sois ${r.name.toLowerCase()}</h2><p>${big(r.people)} vecinos. Otras ciudades mandan <b>${big(r.gift)}</b> para que sigáis.</p>${l.length ? `<div class="shots">${l.slice(0, 8).map((k) => `<figure><img alt="" src="${this.shot(k)}"><figcaption>${SERVICE[k].name}</figcaption></figure>`).join('')}</div>` : ''}${w.length ? `<p>Y se pueden votar: ${w.map((k) => LAWS[k].name.toLowerCase()).join(', ')}.</p>` : ''}${button('close', 'Seguir', { kind: 'main' })}</div></div>`; }
    if (this.full === 'over') return `<div class="veil"><div class="paper"><h2>No queda nadie en el valle</h2><p>Llegasteis a ser ${big(Math.max(...c.past.map((m) => m.people), 0))}. Los árboles que plantasteis siguen ahí.</p>${this.past ? button('rewind', 'Volver a cuando iba bien', { kind: 'main' }) : ''}${button('fresh', 'Otra ciudad', this.past ? {} : { kind: 'main' })}</div></div>`;
    if (!c.ask) { this.asking = false; return ''; } const a = c.ask, m = MATTERS[a.id]; if (this.panel || this.tray || this.tool.t !== 'none') return ''; if (!this.asking) return `<button data-a="decide" class="call">${a.fac >= 0 ? dot(a.fac) : ''}<span>${esc(m.title(c, a))}</span><b>Decidir</b></button>`;
    const side = (o: Option, v: number) => `<button data-a="ask" data-v="${v}"${v ? ' class="main"' : ''}><b>${esc(o.text)}</b>${o.good.length ? `<small>Gusta a ${o.good.map((f) => dot(f) + FAC[f].name).join(' y ')}</small>` : ''}${o.bad.length ? `<small>Molesta a ${o.bad.map((f) => dot(f) + FAC[f].name).join(' y ')}</small>` : ''}</button>`; return `<div class="ask"><header><h2>${esc(m.title(c, a))}</h2>${button('close', '✕', { title: 'Luego' })}</header><p>${esc(m.text(c, a))}</p><div class="row">${side(m.no(c, a), 0)}${side(m.yes(c, a), 1)}</div></div>`;
  }
  save() { return save(this.c); }
  night() { return nightOf(this.c); }
}
