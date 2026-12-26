/**
 * «Las siete noches» on screen: the finger that moves you, the few things that are written and where the eye should go next.
 * One idea holds it together: whatever can be done is out there on the map, and you go to it. There are no menus.
 */
import { play, muted, mute } from '../audio.ts';
import { phone } from '../phone.ts';
import { foe as beast, sprite, BEAST } from '../render/beasts.ts';
import { LIFT, project } from '../render/camera.ts';
import { BODY, EMBLEM, body, faceOf, pic, url, type Step } from '../render/cast.ts';
import type { Look, Renderer } from '../render/draw.ts';
import { FIG, figure } from '../render/sprites.ts';
import { FEET, RECHARGE, after, again, begin, decide, ending, income, near, night, omens, open, price, saying, spots, left, step, today, type Game, type Pad, type Tale, type Unit } from '../sim/saga.ts';
import { BEASTS, LANES, LEAVES, PEOPLE, SIDES, SPOTS, type Beast, type Choice, type Line, type Side, type Spot, type Who } from '../sim/sagadata.ts';
import { DAY } from '../sim/data.ts';
import { at } from '../sim/state.ts';
import { esc } from './kit.ts';

const ROADS: [number, number, number, number][] = [[46, 58, 84, 58], [62, 44, 62, 72], [46, 45, 84, 45], [74, 45, 74, 58], [51, 58, 51, 71], [84, 47, 84, 65]];
const said = (t: string) => esc(t).replace(/(\d) /g, '$1\u00a0');
type Talk = { lines: Line[]; i: number; ask?: boolean; then?: () => void };

export class Saga {
  g: Game; on = false; still = matchMedia('(prefers-reduced-motion: reduce)').matches;
  private el = document.querySelector('#saga') as HTMLElement; private html: Record<string, string> = {}; private was = new Map<number, [number, number]>(); private high = new Map<number, number>();
  private pad: Pad = { x: 0, y: 0 }; private keys = new Set<string>(); private stick: { id: number; x: number; y: number } | null = null; private acc = 0; private hour = 12; private talk: Talk | null = null; private note: { html: string; until: number }[] = []; private known = new Set<Beast>(); private menu = ''; private drum = 0; private taught = 0; private walked = 0; private sure = false; private lit: [CanvasImageSource, number, number, number, number, number][] = [];
  constructor(public r: Renderer, tale: Tale | null, private out: { keep: () => void; city: () => void }) {
    this.g = open(tale ?? begin()); for (const b of this.g.tale.met) this.known.add(b);
    this.el.innerHTML = '<div id="sg-pad"></div><div id="sg-tags"></div><div id="sg-top"></div><div id="sg-note"></div><div id="sg-low"></div><div id="sg-talk"></div><div id="sg-full"></div><i id="sg-stick"><i></i></i>'; this.listen();
  }
  get tale() { return this.g.tale; }
  /** Straight to a day, for the tests. */
  jump(t: Tale) { this.g = open(t); this.talk = null; this.menu = ""; this.note = []; this.was.clear(); this.high.clear(); this.known = new Set(t.met); this.enter(); }
  enter() { this.on = true; document.body.classList.add('saga'); this.html = {}; const c = this.r.cam; c.view = 'iso'; c.zoom = this.zoom(); c.to = c.go = null; [c.x, c.y] = this.aim(); this.hour = this.g.phase === 'night' ? 19.3 : 12; if (this.g.phase === 'day' && this.tale.asked) this.say(`Día ${this.tale.night}`, ''); if (!this.tale.night) this.say('La presa de Dique', 'Llegas de noche y hay jaleo en la puerta'); }
  leave() { this.on = false; document.body.classList.remove('saga'); this.stick = null; this.pad = { x: 0, y: 0 }; }
  /** By day, with nothing to be told, one sees the whole city and what each thing costs. */
  private get far() { return this.g.phase === 'day' && !!this.tale.asked && !this.talk; }
  private zoom() { const c = this.r.cam; return Math.max(1, Math.round(c.dpr * (Math.min(innerWidth, innerHeight) > 700 ? 1.7 : 1.34) * (this.far ? 0.76 : 1))); }

  // ---------------------------------------------------------------- Hands
  private listen() {
    const p = this.el.querySelector('#sg-pad') as HTMLElement, s = this.el.querySelector('#sg-stick') as HTMLElement;
    const move = (e: PointerEvent) => { const q = this.stick; if (!q || q.id !== e.pointerId) return; let dx = e.clientX - q.x, dy = e.clientY - q.y; const d = Math.hypot(dx, dy), R = 46; if (d > R) { q.x += (dx / d) * (d - R) * 0.35; q.y += (dy / d) * (d - R) * 0.35; dx = (dx / d) * R; dy = (dy / d) * R; } s.style.transform = `translate(${q.x}px,${q.y}px)`; (s.firstElementChild as HTMLElement).style.transform = `translate(${dx}px,${dy}px)`; this.aimPad(dx / R, dy / R); };
    p.addEventListener('pointerdown', (e) => { if (this.stick) return; p.setPointerCapture(e.pointerId); this.stick = { id: e.pointerId, x: e.clientX, y: e.clientY }; s.classList.add('on'); move(e); });
    p.addEventListener('pointermove', move); const up = (e: PointerEvent) => { if (this.stick?.id !== e.pointerId) return; this.stick = null; s.classList.remove('on'); this.pad.x = this.pad.y = 0; }; p.addEventListener('pointerup', up); p.addEventListener('pointercancel', up);
    // The strike answers when it is touched, not when it is let go.
    this.el.addEventListener('pointerdown', (e) => { if ((e.target as HTMLElement).closest('[data-s=strike]')) this.pad.strike = true; });
    this.el.addEventListener('click', (e) => { const b = (e.target as HTMLElement).closest('[data-s]') as HTMLElement | null; if (b) this.act(b.dataset.s!, b.dataset.v ?? ''); });
    addEventListener('keydown', (e) => { if (!this.on || e.ctrlKey || e.metaKey) return; const k = e.key.toLowerCase(); if (k === ' ' && !(e.target as HTMLElement).closest?.('button')) { e.preventDefault(); if (this.g.phase === 'night') this.pad.strike = true; else (this.el.querySelector('#sg-talk .go, #sg-full .go') as HTMLElement | null)?.click(); } else if (k === 'q') this.act('hold', ''); else this.keys.add(k); e.stopImmediatePropagation(); }, true);
    addEventListener('keyup', (e) => this.keys.delete(e.key.toLowerCase())); addEventListener('blur', () => this.keys.clear());
  }
  /** Up on screen is up on screen: the finger points at the glass and this turns it to the land. */
  private aimPad(sx: number, sy: number) { const x = sx + sy * 2, y = sy * 2 - sx, n = Math.hypot(x, y), m = Math.min(1, Math.hypot(sx, sy)); this.pad.x = n ? (x / n) * m : 0; this.pad.y = n ? (y / n) * m : 0; }
  /** First it stops; a second time it leaves. */
  back(): boolean { if (this.menu === 'pause') return false; this.menu = this.menu ? '' : 'pause'; return true; }
  private act(a: string, v: string) {
    const g = this.g, t = this.talk; if (a !== 'strike') play('tap');
    if (a === 'next' && t) { if (++t.i < t.lines.length) play('talk'); else if (!t.ask) { this.talk = null; t.then?.(); } }
    else if (a === 'pick' && t?.ask) { const c = today(this.tale).ask![v as 'a' | 'b']; this.settle(c); }
    else if (a === 'night') { this.menu = ''; night(g); this.speak('chief', saying(this.tale)); }
    else if (a === 'hold') { if (g.phase === 'night') g.hold = g.hold ? null : { x: g.you.x, y: g.you.y }; }
    else if (a === 'pause') this.menu = this.menu ? '' : 'pause'; else if (a === 'who') this.menu = `who${v}`; else if (a === 'shut') { this.menu = ''; this.sure = false; }
    else if (a === 'sound') { mute(!muted); phone?.ask({ t: 'mute', v: muted }); } else if (a === 'exit') { this.out.keep(); phone?.ask({ t: 'exit' }); } else if (a === 'city') { this.out.keep(); this.menu = ''; this.out.city(); }
    else if (a === 'again') { again(g); this.note = []; } else if (a === 'new') { if (g.phase !== 'end' && !this.sure) { this.sure = true; return; } this.sure = false; this.menu = ''; this.g = open(begin()); this.known.clear(); this.taught = this.walked = 0; this.was.clear(); this.high.clear(); this.out.keep(); this.enter(); }
  }
  private settle(c: Choice) {
    const out = decide(this.g, c), t = this.tale; play('built'); this.out.keep(); const up = (k: Side, n: number) => `<span class="${n > 0 ? 'up' : 'dn'}">${pic(EMBLEM[k])}${PEOPLE[k].name} ${n > 0 ? 'confía más en ti' : 'confía menos'}</span>`;
    this.note = [{ html: `<div class="slip row">${t.gone.includes(c.by) && c.by !== out ? '' : up(c.by, 1)}${t.gone.includes(c.not) && c.not !== out ? '' : up(c.not, -1)}</div>`, until: performance.now() + 4200 }];
    this.talk = { lines: [c.then, ...(out ? [{ who: out, text: LEAVES[out] }] : [])], i: 0 };
  }
  private say(title: string, sub: string, ms = 2600) { this.note.push({ html: `<div class="big"><b>${esc(title)}</b>${sub ? `<span>${said(sub)}</span>` : ''}</div>`, until: performance.now() + ms }); }
  private speak(who: Who, text: string) { if (text) { this.note.push({ html: `<div class="slip">${faceOf(who, -1)}<p><b>${PEOPLE[who].name}</b>${said(text)}</p></div>`, until: performance.now() + 5000 }); play('talk'); } }
  /** Who has something to say today, and is waiting for you to go and hear it. */
  private caller(): Side | null { const q = today(this.tale)?.ask; if (this.g.phase !== 'day' || !q || this.tale.asked) return null; return this.tale.gone.includes(q.by) ? SIDES.find((k) => !this.tale.gone.includes(k)) ?? null : q.by; }

  // ---------------------------------------------------------------- Every frame
  frame(now: number, dt: number) {
    const g = this.g, was = g.phase, q = g.tale.night; this.poll(); const busy = !!this.talk || !!this.menu;
    if (!busy) { this.acc = Math.min(0.2, this.acc + dt); while (this.acc >= 1 / FEET) { this.acc -= 1 / FEET; this.was.clear(); for (const u of [g.you, ...g.mates, ...g.foes, ...g.shots.map((z, i) => ({ id: -1 - i, x: z.x, y: z.y }))]) this.was.set(u.id, [u.x, u.y]); step(g, this.pad); this.pad.strike = false; if (g.phase !== was) break; } }
    if (g.phase === 'day' && was === 'night') { this.stick = null; this.pad = { x: 0, y: 0 }; this.el.querySelector('#sg-stick')!.classList.remove('on'); this.note = []; this.known = new Set(g.tale.met); const n = 8 - g.tale.night; this.say(q ? 'Amanece' : 'La puerta aguanta', q ? `+${income(g.tale)} monedas · ${n > 1 ? `quedan ${n} noches` : 'queda una noche'}` : `Siete noches hasta la crecida`); this.out.keep(); }
    if (g.phase === 'end' && was === 'night') this.out.keep();
    for (const k of g.noise.splice(0)) play(k);
    if (g.phase === 'night' && !busy && !this.still && now - this.drum > (g.foes.length > 7 ? 300 : 460) && g.foes.length) { this.drum = now; play('drum'); }
    for (const b of g.tale.met) if (!this.known.has(b)) { this.known.add(b); if (g.phase === 'night' && g.tale.night) this.note.push({ html: `<div class="slip">${this.thumb(b)}<p><b>${BEASTS[b].name}</b>${said(BEASTS[b].how)}</p></div>`, until: now + 5200 }); }
    // Whoever has something to say says it when you get close.
    const c = this.caller(); if (c && !busy && near(g, c) < 2.2 && g.t > 0.4) { this.talk = { lines: today(g.tale).lines, i: 0, ask: true }; this.pad.x = this.pad.y = 0; play('talk'); }
    if (g.you.run) this.walked += dt; this.light(dt); this.look(now, dt); this.draw(now);
  }
  private poll() { const k = this.keys, x = +(k.has('d') || k.has('arrowright')) - +(k.has('a') || k.has('arrowleft')), y = +(k.has('s') || k.has('arrowdown')) - +(k.has('w') || k.has('arrowup')); if (x || y) { const n = Math.hypot(x, y); this.aimPad(x / n, y / n); } else if (!this.stick) this.pad.x = this.pad.y = 0; }
  private light(dt: number) { const want = this.g.phase === 'night' || this.g.phase === 'lost' ? 19.3 : 12; // Evening comes going forward; morning starts again before sunrise.
    if (want > 13) this.hour = Math.min(want, Math.max(this.hour, 14) + dt * 2.6); else { if (this.hour > 12) this.hour = 6.5; this.hour = Math.min(12, this.hour + dt * 2.6); }
    this.g.s.tick = Math.floor((this.hour / 24) * DAY); }
  private aim(): [number, number] { const g = this.g, c = this.r.cam, z = this.high.get(g.you.id) ?? this.r.z(g.s, g.you.x, g.you.y), dy = (this.talk ? (innerHeight * 0.17 * c.dpr) / c.zoom : (innerHeight * 0.04 * c.dpr) / c.zoom) - z * LIFT; return [g.you.x + dy / 16, g.you.y + dy / 16]; }
  private spot(u: { id: number; x: number; y: number }, k: number): [number, number] { const o = this.was.get(u.id); return o && Math.abs(o[0] - u.x) + Math.abs(o[1] - u.y) < 2 ? [o[0] + (u.x - o[0]) * k, o[1] + (u.y - o[1]) * k] : [u.x, u.y]; }
  /** Nobody jumps a cliff in one frame. */
  private rise(id: number, x: number, y: number, dt: number) { const z = this.r.z(this.g.s, x, y), h = this.high.get(id) ?? z, n = Math.abs(z - h) < 0.05 ? z : h + (z - h) * (1 - Math.exp(-dt * 13)); this.high.set(id, n); return n; }

  private look(now: number, dt: number) {
    const g = this.g, k = this.talk || this.menu ? 1 : this.acc * FEET, cast: NonNullable<Look['cast']> = [], c = this.caller();
    const bar = (q: CanvasRenderingContext2D, x: number, y: number, v: number, col: string) => { q.fillStyle = '#262426'; q.fillRect(x - 9, y, 18, 4); q.fillStyle = col; q.fillRect(x - 8, y + 1, Math.max(1, Math.round(16 * v)), 2); };
    const shadow = (q: CanvasRenderingContext2D, x: number, y: number, w: number, a = 0.3, col = '#1C1F24') => { q.globalAlpha = a; q.fillStyle = col; q.beginPath(); q.ellipse(x, y, w, w / 2, 0, 0, 7); q.fill(); q.globalAlpha = 1; };
    const person = (u: Unit) => {
      const [x, y] = this.spot(u, k), z = this.rise(u.id, x, y, dt), who = u.kind === 'you' || PEOPLE[u.kind as Who] || u.kind === 'spear' || u.kind === 'bow' || u.kind === 'guest' ? u.kind : 'spear'; if (g.phase === 'day' && u.kind === 'chief') return;
      cast.push({ x, y, z, paint: (q, px, py) => {
        const im = body(who, (u.run && !this.still ? Math.floor(now / 85 + u.id) % 4 : 0) as Step, u.swing > 0 ? (u.swing > 0.13 ? 1 : 2) : 0, u.face, u.hurt > 0.08), idle = u.run || this.still ? 0 : Math.round(Math.sin(now / 420 + u.id) * 0.6);
        if (u.down > 0) { q.save(); q.globalAlpha = 0.55; q.translate(px, py - 3); q.rotate(-1.57); q.drawImage(im, -BODY.ox, -BODY.oy + 8); q.restore(); return; }
        shadow(q, px, py, u.kind === 'you' ? 9 : 7); if (u.kind === 'you') { q.strokeStyle = '#FFD45A'; q.lineWidth = 1.5; q.beginPath(); q.ellipse(px, py, 11, 5.5, 0, 0, 7); q.stroke(); }
        q.drawImage(im, px - BODY.ox, py - BODY.oy + idle); this.lit.push([im, px - BODY.ox, py - BODY.oy + idle, BODY.w, BODY.h, 0]); if (u.hp < u.max - 0.5 && g.phase === 'night') bar(q, px, py - 34, u.hp / u.max, u.kind === 'you' ? '#7FD85A' : '#CFE8B0');
        if (c === u.kind) { const b = this.still ? 0 : Math.round(Math.abs(Math.sin(now / 260)) * 4); q.fillStyle = '#262426'; q.fillRect(px - 6, py - 49 - b, 12, 14); q.fillRect(px - 2, py - 35 - b, 4, 3); q.fillStyle = '#FFD45A'; q.fillRect(px - 5, py - 48 - b, 10, 12); q.fillStyle = '#262426'; q.fillRect(px - 1, py - 46 - b, 2, 5); q.fillRect(px - 1, py - 39 - b, 2, 2); }
      } });
    };
    person(g.you); g.mates.forEach(person);
    for (const f of g.foes) {
      const [x, y] = this.spot(f, k), z = f.kind === 'siphon' ? 9 : this.rise(f.id, x, y, dt), human = f.kind === 'raider' || f.kind === 'chief';
      if (f.wind > 0) cast.push({ x: x - 3, y: y - 3, z, paint: (q, px, py) => { const cy = py + 48; shadow(q, px, cy, 68, 0.28, '#FF3B1F'); shadow(q, px, cy, 68 * (1 - f.wind / 1.1), 0.4, '#FF3B1F'); q.strokeStyle = '#FFB39A'; q.lineWidth = 2; q.beginPath(); q.ellipse(px, cy, 68, 34, 0, 0, 7); q.stroke(); } });
      cast.push({ x, y, z, paint: (q, px, py) => {
        if (human) { shadow(q, px, py, f.kind === 'chief' ? 11 : 7); const im = body(f.kind === 'chief' ? 'chief' : 'raider', (f.slow > 0 || this.still ? 0 : Math.floor(now / 110 + f.id) % 4) as Step, f.wind > 0 ? 1 : f.cool > BEASTS[f.kind].every - 0.18 ? 2 : 0, f.face, f.hurt > 0.08); const m = f.kind === 'chief' ? 1.5 : 1; q.drawImage(im, px - BODY.ox * m, py - BODY.oy * m, BODY.w * m, BODY.h * m); this.lit.push([im, px - BODY.ox * m, py - BODY.oy * m, BODY.w * m, BODY.h * m, 1]); if (f.hp < f.max && f.kind !== 'chief') bar(q, px, py - 34, f.hp / f.max, '#FF5A4E'); }
        else { const z = { id: f.id, profile: f.kind, hp: f.hp, maxHp: f.max, face: f.face } as Parameters<typeof beast>[1]; const o = beast(q, z, px, py, 'iso', now, this.still || f.dizzy > 0 || f.slow > 0); this.lit.push([...o, o[0].width, o[0].height, 0]); if (f.hurt > 0.08) { q.globalCompositeOperation = 'lighter'; q.globalAlpha = 0.6; q.drawImage(sprite(f.kind, 0, f.face, 'iso'), px - BEAST.ox, py - BEAST.oy); q.globalAlpha = 1; q.globalCompositeOperation = 'source-over'; } }
        if (f.dizzy > 0 || f.slow > 0.2) for (let i = 0; i < 3; i++) { const a = now / 160 + i * 2.1; q.fillStyle = '#FFE066'; q.fillRect(Math.round(px + Math.cos(a) * 9) - 1, Math.round(py - 30 + Math.sin(a) * 3) - 1, 3, 3); }
      } });
    }
    for (const d of g.drops) cast.push({ x: d.x, y: d.y, paint: (q, px, py) => { const h = d.t < 0.35 ? Math.round(Math.sin(d.t * 9) * 8) : this.still ? 0 : Math.round(Math.sin(now / 200 + d.x * 9)); shadow(q, px, py, 4); q.fillStyle = '#262426'; q.fillRect(px - 4, py - 9 - h, 8, 8); q.fillStyle = '#FFC93C'; q.fillRect(px - 3, py - 8 - h, 6, 6); q.fillStyle = '#FFF6DD'; q.fillRect(px - 2, py - 7 - h, 2, 2); } });
    // The city goes about its business by day. At night there is nobody in the street.
    if (g.phase !== 'night' && g.phase !== 'lost') { const n = 14 + (g.tale.flags.includes('guests') ? 5 : 0); for (let i = 0; i < n; i++) { const [a, b, x1, y1] = ROADS[i % ROADS.length], len = Math.hypot(x1 - a, y1 - b), w = this.still ? i * 5 : (now / 1000) * (1 + (i % 4) * 0.18) + i * 13.7, m = w % (len * 2), t = m < len ? m / len : 2 - m / len, x = a + (x1 - a) * t + ((i % 3) - 1) * 0.4, y = b + (y1 - b) * t + ((i % 2) - 0.5) * 0.6; if (!(g.s.ground[at(Math.round(x), Math.round(y))] === 6 && !g.s.road[at(Math.round(x), Math.round(y))])) cast.push({ x, y, paint: (q, px, py) => { shadow(q, px, py, 5, 0.22); q.drawImage(figure(i > 13 ? 'guest' : ['work', 'build', 'work', 'guard'][i % 4], this.still ? 'a' : (['a', 'b', 'c', 'b'] as const)[Math.floor(now / 140 + i) % 4], (x1 - a - (y1 - b)) * (m < len ? 1 : -1) > 0 ? 1 : -1, null, false), px - FIG.ox, py - FIG.oy); } }); } }
    // Each side has its flag where it lives.
    for (const q of SIDES) if (!g.tale.gone.includes(q) && g.tale.night) { const [x, y] = PEOPLE[q].hut; cast.push({ x: x + 1.2, y: y - 1.2, paint: (z, px, py) => { z.fillStyle = '#262426'; z.fillRect(px - 1, py - 40, 3, 40); z.fillStyle = '#C9B48A'; z.fillRect(px, py - 39, 1, 38); for (let i = 0; i < 17; i++) { const h = this.still ? 0 : Math.round(Math.sin(now / 220 - i * 0.45) * (i / 9)); z.fillStyle = '#262426'; z.fillRect(px + 2 + i, py - 40 + h, 1, 13); z.fillStyle = PEOPLE[q].color; z.fillRect(px + 2 + i, py - 39 + h, 1, 11); if (i > 5 && i < 11) { z.fillStyle = '#FFF6DD'; z.fillRect(px + 2 + i, py - 36 + h, 1, 5); } } } }); }
    const cam = this.r.cam, [ax, ay] = this.aim(), e = 1 - Math.exp(-dt * 9); const z1 = this.zoom(); cam.zoom = Math.abs(z1 - cam.zoom) < 0.03 || this.still ? z1 : cam.zoom + (z1 - cam.zoom) * (1 - Math.exp(-dt * 6)); cam.x += (ax - cam.x) * e; cam.y += (ay - cam.y) * e; const j = g.shake > 0 && !this.still ? g.shake * 1.6 : 0, sx = Math.sin(now / 13) * j, sy = Math.cos(now / 17) * j; cam.x += sx; cam.y += sy;
    this.lit.length = 0; this.r.draw(g.s, 1, now, { overlay: 'none', pick: null, ghost: null, glow: this.pads(), still: this.still, cast, over: (q) => this.over(q, now, k) }); this.ink(now); cam.x -= sx; cam.y -= sy;
  }
  private pads(): number[] { const g = this.g; if (g.phase !== 'day' || this.caller() || !g.tale.asked) return []; return spots(g.tale).filter((k) => price(g.tale, k) <= g.tale.coin + (g.paid?.spot === k ? g.paid.n : 0)).map((k) => at(...SPOTS[k].at)); }
  /** Blows, arrows and lightning, over the dark. */
  private over(q: CanvasRenderingContext2D, now: number, k: number) {
    const g = this.g, put = (x: number, y: number, z = 0) => { const p = project('iso', x, y, this.r.z(g.s, x, y)); return [Math.round(p[0]), Math.round(p[1] - z)] as const; };
    if (g.phase === 'night') { const [x, y] = put(...this.spot(g.you, k)), l = q.createRadialGradient(x, y - 10, 6, x, y - 10, 92); l.addColorStop(0, '#FFC86A55'); l.addColorStop(1, '#FFC86A00'); q.globalCompositeOperation = 'lighter'; q.fillStyle = l; q.fillRect(x - 95, y - 105, 190, 190); q.globalCompositeOperation = 'source-over'; }
    // At night people and beasts are seen over the dark and through the trees, and what comes for you has red at its feet.
    if (g.phase === 'night') { for (const [im, x, y, w, h, red] of this.lit) { if (red) { q.strokeStyle = '#FF5A3C'; q.lineWidth = 1.5; q.beginPath(); q.ellipse(x + w * (BODY.ox / BODY.w), y + h * (BODY.oy / BODY.h), w * 0.27, w * 0.135, 0, 0, 7); q.stroke(); } q.globalAlpha = 0.6; q.drawImage(im, x, y, w, h); q.globalAlpha = 1; } for (const f of g.foes) if (f.kind !== 'raider' && f.kind !== 'chief') { const [x, y] = this.spot(f, k), p = project('iso', x, y, f.kind === 'siphon' ? 9 : this.high.get(f.id) ?? 0), w = f.kind === 'ram' ? 17 : f.kind === 'tide' ? 8 : 11; q.strokeStyle = '#FF5A3C'; q.lineWidth = 1.5; q.beginPath(); q.ellipse(Math.round(p[0]), Math.round(p[1]), w, w / 2, 0, 0, 7); q.stroke(); } }
    for (const [i, s] of g.shots.entries()) { const [x, y] = put(...this.spot({ id: -1 - i, x: s.x, y: s.y }, k), 14 * s.z); q.fillStyle = '#262426'; q.fillRect(x - 3, y - 3, 7, 6); q.fillStyle = s.kind === 'spit' ? '#C6F25A' : s.kind === 'bolt' ? '#FFD45A' : '#FFF6DD'; q.fillRect(x - 2, y - 2, 5, 4); }
    for (const s of g.sparks) {
      if (s.t < 0 || s.kind === 'word') continue; const t = s.t / s.len, [x, y] = put(s.x, s.y); q.globalAlpha = 1 - t * t;
      if (s.kind === 'slash') { const a = s.a!, r = 26 + t * 8; q.lineWidth = 6 * (1 - t) + 1; q.strokeStyle = '#FFF6DD'; q.beginPath(); for (let i = 0; i <= 10; i++) { const b = a - 1.15 + (i / 10) * 2.3, u = Math.cos(b), v = Math.sin(b), X = x + (u - v) * r * 0.75, Y = y - 9 + ((u + v) * r * 0.75) / 2; if (i) q.lineTo(X, Y); else q.moveTo(X, Y); } q.stroke(); }
      else if (s.kind === 'ring') { q.lineWidth = 5 * (1 - t) + 1; q.strokeStyle = '#FFD45A'; q.beginPath(); q.ellipse(x, y, 10 + t * 56, 5 + t * 28, 0, 0, 7); q.stroke(); q.globalAlpha *= 0.3; q.fillStyle = '#FFF6DD'; q.fill(); }
      else if (s.kind === 'puff') for (let i = 0; i < 7; i++) { const a = i * 0.9 + s.x, d = t * 15; q.fillStyle = i % 2 ? '#E9DDC2' : '#9A8F86'; const z = Math.round(5 * (1 - t)) + 1; q.fillRect(Math.round(x + Math.cos(a) * d), Math.round(y - 6 + Math.sin(a) * d * 0.6 - t * 6), z, z); }
      else if (s.kind === 'arc') { const [u, v] = put(s.u!, s.v!, 12); q.strokeStyle = '#8FE8FF'; q.lineWidth = 3; q.beginPath(); q.moveTo(x, y - 14); for (let i = 1; i < 6; i++) q.lineTo(x + ((u - x) * i) / 6 + ((i * 37 + Math.floor(now / 30) * 13) % 11) - 5, y - 14 + ((v - y + 14) * i) / 6 + ((i * 53 + Math.floor(now / 30) * 7) % 9) - 4); q.lineTo(u, v); q.stroke(); q.strokeStyle = '#FFFFFF'; q.lineWidth = 1; q.stroke(); }
      else if (s.kind === 'coin') { const [u, v] = put(s.u!, s.v!), X = Math.round(x + (u - x) * t), Y = Math.round(y - 16 + (v - y + 10) * t - Math.sin(t * 3.14) * 18); q.globalAlpha = 1; q.fillStyle = '#262426'; q.fillRect(X - 4, Y - 4, 8, 8); q.fillStyle = '#FFC93C'; q.fillRect(X - 3, Y - 3, 6, 6); }
      else { q.fillStyle = '#A7D86B'; q.fillRect(Math.round(x + Math.sin(t * 7 + s.x) * 5), Math.round(y - 8 - t * 26), 3, 3); }
    }
    q.globalAlpha = 1;
  }
  /** On the glass itself: figures, and arrows to whatever is out of sight. */
  private ink(now: number) {
    const g = this.g, r = this.r, q = r.el.getContext('2d')!, d = r.dpr, cam = r.cam; q.setTransform(1, 0, 0, 1, 0, 0); q.textAlign = 'center'; q.textBaseline = 'middle'; q.lineJoin = 'round';
    for (const s of g.sparks) if (s.kind === 'word' && s.t >= 0) { const p = cam.screen(s.x, s.y, r.z(g.s, s.x, s.y)), num = /^\d+$/.test(s.text!), t = s.t / s.len; q.globalAlpha = Math.min(1, (1 - t) * 3); q.font = `800 ${(num ? 17 : 16) * d}px system-ui, sans-serif`; q.lineWidth = 4 * d; q.strokeStyle = '#262426'; const y = p[1] - (num ? 40 : 58) * d - t * 20 * d; q.strokeText(s.text!, p[0], y); q.fillStyle = s.tone === 'bad' ? '#FF9A7A' : s.tone === 'good' ? '#FFE066' : '#FFF6DD'; q.fillText(s.text!, p[0], y); }
    q.globalAlpha = 1; if (this.talk || this.menu) return;
    const pt = (x: number, y: number, col: string, text: string) => { const [px, py] = cam.screen(x, y, r.z(g.s, x, y)), m = 34 * d, top = 128 * d, low = cam.h - 190 * d; if (px > m * 0.6 && px < cam.w - m * 0.6 && py > top - 26 * d && py < low + 30 * d) return; const cx = cam.w / 2, cy = (top + low) / 2, a = Math.atan2(py - cy, px - cx), k = Math.min((cx - m) / Math.abs(Math.cos(a) || 1e-6), (low - top) / 2 / Math.abs(Math.sin(a) || 1e-6)), X = cx + Math.cos(a) * k, Y = cy + Math.sin(a) * k, b = this.still ? 1 : 1 + Math.sin(now / 200) * 0.06; q.save(); q.translate(X, Y); q.scale(b, b); q.fillStyle = '#262426'; q.beginPath(); q.arc(0, 0, 20 * d, 0, 7); q.fill(); q.save(); q.rotate(a); q.beginPath(); q.moveTo(31 * d, 0); q.lineTo(15 * d, -13 * d); q.lineTo(15 * d, 13 * d); q.fill(); q.fillStyle = col; q.beginPath(); q.moveTo(27 * d, 0); q.lineTo(17 * d, -8 * d); q.lineTo(17 * d, 8 * d); q.fill(); q.restore(); q.fillStyle = col; q.beginPath(); q.arc(0, 0, 17 * d, 0, 7); q.fill(); q.fillStyle = '#262426'; q.font = `800 ${16 * d}px system-ui, sans-serif`; q.fillText(text, 0, d); q.restore(); };
    if (g.phase === 'night') { const seen: [number, number, number][] = []; for (const f of g.foes) { const z = seen.find((s) => Math.hypot(s[0] / s[2] - f.x, s[1] / s[2] - f.y) < 9); if (z) { z[0] += f.x; z[1] += f.y; z[2]++; } else seen.push([f.x, f.y, 1]); } for (const s of seen) pt(s[0] / s[2], s[1] / s[2], '#FF8A5C', `${s[2]}`); }
    const c = this.caller(); if (c) { const u = g.mates.find((z) => z.kind === c); if (u) pt(u.x, u.y, '#FFD45A', '!'); }
  }
  private thumb(b: Beast) { return b === 'raider' || b === 'chief' ? `<img class="px man" alt="" src="${url(`w${b}`, () => body(b, 0, 0, 1, false))}">` : `<img class="px bug" alt="" src="${url(`w${b}`, () => sprite(b, 0, 1, 'iso'))}">`; }

  // ---------------------------------------------------------------- What is written
  private set(id: string, h: string) { if (this.html[id] !== h) { this.html[id] = h; this.el.querySelector(`#sg-${id}`)!.innerHTML = h; } }
  private draw(now: number) {
    const g = this.g, t = g.tale, day = g.phase === 'day', dark = g.phase === 'night', c = this.caller(); this.el.className = `${g.phase} ${this.talk ? 'talking' : ''}`;
    const moons = Array.from({ length: 7 }, (_, i) => `<i class="${i + 1 < t.night ? 'done' : i + 1 === t.night ? 'now' : ''}"></i>`).join('');
    const faces = t.night && day ? `<div class="sides">${SIDES.map((k) => { const n = t.trust[k], gone = t.gone.includes(k); return `<button data-s="who" data-v="${k}" class="${gone ? 'gone' : ''}" style="--c:${PEOPLE[k].color}" aria-label="${PEOPLE[k].name}">${faceOf(k, gone ? -1 : n < 0 ? -1 : n > 0 ? 1 : 0)}<i>${gone ? 'Se fue' : [-1, 0, 1].map((v) => `<b class="${n > v ? 'on' : ''}"></b>`).join('')}</i></button>`; }).join('')}</div>` : '';
    this.set('top', `<div class="hud"><span class="coins">${pic('coin')}<b>${t.coin}</b></span><div class="when"><b>${t.night ? `${day ? 'Día' : 'Noche'} ${t.night} de 7` : 'La llegada'}</b><span>${moons}</span></div><button data-s="pause" class="pz" aria-label="Pausa">${pic('pause')}</button></div>${dark ? `<div class="dam ${g.dam < g.damMax * 0.35 ? 'low' : ''}">${pic('dam')}<span><i style="width:${Math.round((g.dam / g.damMax) * 100)}%"></i></span><em>Quedan ${left(g)}</em></div>${g.foes.find((f) => f.kind === 'chief') ? `<div class="dam boss">${faceOf('chief', -1)}<span><i style="width:${Math.round((g.foes.find((f) => f.kind === 'chief')!.hp / BEASTS.chief.hp) * 100)}%"></i></span></div>` : ''}` : faces}`);
    this.note = this.note.filter((q, i) => i > 0 || now < q.until); if (this.note[1] && now > this.note[0].until - 1200) this.note.shift(); if (this.note.length && this.note[0].until - now > 9000) this.note[0].until = now + 4000; this.set('note', this.note[0] && !this.menu ? this.note[0].html : '');
    if (g.paid && this.note[0]) this.note.length = 0;
    // ---- Down here, one thing: strike, or let the night come.
    const cool = g.strike / RECHARGE(g), hint = !t.night && dark ? (this.walked < 0.6 ? '<p class="hint">Arrastra el dedo para correr</p>' : g.foes.length ? '<p class="hint">Acércate: pegas tú. Rodeado, usa el golpe</p>' : '') : '';
    this.set('low', this.talk || g.phase === 'lost' || g.phase === 'end' ? '' : dark ? `${hint}<div class="hands">${g.mates.length && t.night ? `<button data-s="hold" class="hold ${g.hold ? 'on' : ''}">${pic(g.hold ? 'stay' : 'follow')}<b>${g.hold ? 'Defienden' : 'Te siguen'}</b></button>` : ''}<button data-s="strike" class="strike ${g.strike ? '' : 'ready'}" aria-label="Golpe"><i></i>${pic('strike')}<b>Golpe</b></button></div>`
      : c ? `<p class="aim">${faceOf(c, 0)}<span>${PEOPLE[c].name} te busca. Ve a hablar</span></p>` : `<div class="eve">${Object.values(t.lv).some(Boolean) && t.night > 1 ? '' : '<p class="how">Ve hasta un precio y espera encima: se construye</p>'}<h3>Esta noche</h3>${omens(t).map((o) => `<p><b>${LANES[o.lane].name}</b><span>${o.list.map(([b, n]) => `<em>${this.thumb(b)}${n}</em>`).join('')}</span></p>`).join('')}<button data-s="night" class="go">${pic('moon')}Que caiga la noche</button></div>`);
    const s = this.el.querySelector('.strike') as HTMLElement | null; if (s) s.style.setProperty("--w", `${Math.round((1 - cool) * 360)}deg`);
    this.tags(day && !this.talk && !this.menu && !c && t.asked);
    const w = this.talk, l = w && w.lines[Math.min(w.i, w.lines.length - 1)], q = w?.ask && w.i >= w.lines.length ? today(t).ask! : null, who = q ? (t.gone.includes(q.by) ? SIDES.find((k) => !t.gone.includes(k)) ?? q.by : q.by) : l?.who, mood = who && who !== 'chief' ? (t.trust[who] < 0 ? -1 : t.trust[who] > 0 ? 1 : 0) : -1;
    this.set('talk', !w || !who ? '' : `<div class="paper" style="--c:${PEOPLE[who].color}">${faceOf(who, mood, 'bust')}<h2>${PEOPLE[who].name}<small>${PEOPLE[who].side}</small></h2><p>${said(q ? q.text : l!.text)}</p>${q ? (['a', 'b'] as const).map((k) => `<button data-s="pick" data-v="${k}" style="--c:${PEOPLE[q[k].by].color}">${pic(EMBLEM[q[k].by])}<span><b>${q[k].label}</b><small>${said(q[k].hint)}</small><small class="vs">${PEOPLE[q[k].by].name} a favor, ${PEOPLE[q[k].not].name} en contra</small></span></button>`).join('') : `<button data-s="next" class="go">Seguir</button>`}</div>`);
    this.set('full', this.menu === 'pause' ? `<div class="sheet"><div class="paper"><h2>Pausa</h2><button data-s="shut" class="go">Seguir jugando</button><button data-s="sound">${muted ? 'Poner sonido' : 'Quitar sonido'}</button><button data-s="city">Ciudad libre</button><button data-s="new">${this.sure ? 'Toca otra vez: se borra esta partida' : 'Empezar de cero'}</button>${phone ? '<button data-s="exit">Salir</button>' : ''}</div></div>`
      : this.menu.startsWith('who') ? this.card(this.menu.slice(3) as Side) : g.phase === 'lost' ? this.lost() : g.phase === 'end' ? this.end() : '');
  }
  private card(k: Side) { const t = this.tale, p = PEOPLE[k], gone = t.gone.includes(k), n = t.trust[k]; return `<div class="sheet"><div class="paper" style="--c:${p.color}">${faceOf(k, n < 0 ? -1 : n > 0 ? 1 : 0, 'bust')}<h2>${p.name}<small>${p.side}</small></h2><p class="quote">«${p.wants}»</p><p>${gone ? 'Se fue, con los suyos.' : `${p.gives}. ${n > 0 ? 'Se fía de ti.' : n < 0 ? 'Está a punto de irse.' : 'Aún no sabe qué pensar de ti.'}`}</p><button data-s="shut" class="go">Volver</button></div></div>`; }
  private lost() { const g = this.g, m = new Map<string, number>(); for (const f of g.foes) { const k = f.kind; m.set(k, (m.get(k) ?? 0) + 1); } const b = [...m].sort((x, y) => y[1] - x[1])[0]?.[0] as Beast | undefined; return `<div class="sheet"><div class="paper sad">${pic('dam', 'huge')}<h2>La presa ha caído</h2><p>${b ? `Lo que más quedaba en pie: ${BEASTS[b].many}. ${BEASTS[b].how}` : 'Ha sido por poco.'}</p><p>Vuelves con 6 monedas más, y ellos llegarán algo cansados.</p><button data-s="again" class="go">Volver al ${this.tale.night ? 'día' : 'principio'}</button></div></div>`; }
  private end() { const t = this.tale, e = ending(t); return `<div class="sheet"><div class="paper fin"><h2>${e.title}</h2><p>${e.text}</p>${after(t).map((q) => `<p class="aft">${faceOf(q.side, t.gone.includes(q.side) ? -1 : 1)}<span>${q.text}</span></p>`).join('')}<button data-s="new" class="go">Otra vez, de otra manera</button><button data-s="city">Ciudad libre</button></div></div>`; }
  /** A price on each thing that can go up. The one you stand by says what it does. */
  private tags(on: boolean) {
    const g = this.g, t = g.tale, box = this.el.querySelector('#sg-tags') as HTMLElement; if (!on) { if (box.childElementCount) { box.innerHTML = ''; this.html.tags = ''; } return; }
    const l = spots(t), mine = l.find((k) => Math.hypot(SPOTS[k].at[0] - g.you.x, SPOTS[k].at[1] - g.you.y) < 2.4), h = l.map((k) => { const p = price(t, k), n = g.paid?.spot === k ? g.paid.n : 0, can = t.coin + n >= p; return `<div data-k="${k}" class="cost ${can ? '' : 'poor'} ${mine === k ? 'mine' : ''}">${mine === k ? `<b>${SPOTS[k].name}</b><small>${SPOTS[k].does[t.lv[k]]}</small>` : ''}<span>${pic('coin')}${n ? `${n}/` : ''}${p}</span>${mine === k ? `<i style="width:${(n / p) * 100}%"></i><small>${can ? 'Quédate aquí' : `Faltan ${p - t.coin - n}`}</small>` : ''}</div>`; }).join('');
    if (this.html.tags !== h) { this.html.tags = h; box.innerHTML = h; }
    for (const e of box.children as unknown as HTMLElement[]) { const [x, y] = SPOTS[e.dataset.k as Spot].at, p = this.r.cam.screen(x, y, this.r.z(g.s, x, y)), d = this.r.dpr; e.style.transform = `translate(${Math.round(p[0] / d)}px,${Math.round(p[1] / d - 14)}px) translate(-50%,-100%)`; }
  }
}
