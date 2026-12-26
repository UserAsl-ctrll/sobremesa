/** Puts the parts together: the simulation steps ten times a second, the renderer draws in between, and one box keeps it all. */
import { mute, play } from './audio.ts';
import { phone, type Hello } from './phone.ts';
import { Renderer } from './render/draw.ts';
import { TownView } from './render/town.ts';
import { begin, load, save, step } from './sim/sim.ts';
import { impacts } from './sim/threat.ts';
import { dayOf } from './sim/time.ts';
import type { State } from './sim/state.ts';
import { date, load as open, type City } from './town/index.ts';
import { TownUI } from './ui/town.ts';
import { SAVE, UI } from './ui/ui.ts';

declare global { interface Window { claude?: { hot?: { snapshot?: (f: () => unknown) => void; ready?: (f: (v: unknown) => void) => void } }; dique?: { town: TownUI; ui: UI | null; r: TownView; keep: () => void; back: () => boolean; old: () => void } } }
/** `city` is the city from before 0.85, and `past` how this one was when it was last doing well. */
interface Box { box?: number; town?: string | null; past?: string; city?: string | null }
const STEP = 0.1, MOST = 12;

function start(from: unknown) {
  let c: City | null = null, s: State | null = null, box: Box = {};
  try { const t = typeof from === 'string' ? from : phone ? null : localStorage.getItem(SAVE); box = !t ? {} : t.startsWith('{"box"') ? JSON.parse(t) : { city: t }; } catch { /* No storage here. */ }
  try { if (box.town) c = open(box.town); if (c?.over) c = null; } catch { box.town = null; }
  try { if (box.city) s = load(box.city); if (s?.lost) s = null; } catch { /* A save nobody can read any more. */ } if (!s) box.city = null;
  const el = document.querySelector('canvas')!, r = new TownView(el); r.resize(); r.cam.zoom = Math.max(1, Math.round((innerWidth < 700 ? 0.8 : 1) * r.dpr));
  const town = new TownUI(r, c, { app: !!phone, old: s ? dayOf(s) : 0, past: box.past }); let past = box.past ?? '', year = c ? date(c).year : 0, last = performance.now(), kept = last, shown = 0, slow = 0, old: ReturnType<typeof first> | null = null;
  const still = matchMedia('(prefers-reduced-motion: reduce)');
  const keep = () => {
    if (town.saved && !town.intro) { if (town.c.over) box.town = null; else { box.town = town.save(); if (date(town.c).year !== year && town.c.cash > 0) { year = date(town.c).year; past = box.town; town.past = past; } } }
    if (old && !old.ui.intro) box.city = old.ui.s.lost ? null : save(old.ui.s); if (!box.town && !box.city) return; const text = JSON.stringify({ box: 2, town: box.town, past, city: box.city });
    if (phone) { phone.ask({ t: 'save', s: text, day: Math.floor(town.c.tick / 10) }); return; } try { localStorage.setItem(SAVE, text); } catch { /* Private window: it just will not be kept. */ }
  };
  const leave = () => { keep(); phone?.ask({ t: 'exit' }); }, root = document.getElementById('town')!, turn = (v: boolean) => { root.hidden = v; document.body.classList.toggle('town', !v); if (old) old.ui.off = !v; };
  const back = () => { if (old && root.hidden) { if (old.ui.back()) return true; old.ui.leave(); return true; } return town.back(); }, visit = () => { old ??= first(el, s); old.ui.leave = () => { keep(); turn(false); town.home(); town.draw(true); }; turn(true); old.ui.draw(true); };
  town.calls = { keep, exit: leave, old: visit }; turn(false); window.dique = { town, get ui() { return old?.ui ?? null; }, r, keep, back, old: visit };
  const frame = (now: number) => {
    const dt = Math.min(0.25, (now - last) / 1000); last = now; const v = root.hidden && old ? old.r : r;
    // A phone that cannot keep up gets fewer pixels, never fewer rules.
    slow = dt > 0.03 && dt < 0.2 ? slow + 1 : Math.max(0, slow - 0.5); if (slow > 45 && v.most > 1.5) { const was = v.dpr; v.most = Math.max(1.5, was - 0.75); slow = 0; v.resize(); v.cam.zoom *= v.dpr / was; v.cam.to = null; }
    if (root.hidden && old) old.frame(now, dt); else { town.frame(now, dt, still.matches); if (now - shown > 300) { shown = now; town.draw(); } }
    if (now - kept > 30000) { kept = now; keep(); } requestAnimationFrame(frame);
  };
  addEventListener('pagehide', keep); document.addEventListener('visibilitychange', () => { if (document.hidden) keep(); });
  window.claude?.hot?.snapshot?.(() => { keep(); return JSON.stringify({ box: 2, town: box.town, past, city: box.city }); }); requestAnimationFrame(frame);
}
/** The city from before 0.85. Built only when somebody goes back to it. */
function first(el: HTMLCanvasElement, s: State | null) {
  const r = new Renderer(el), ui = new UI(r, s ?? begin(7), !!s); r.resize(); r.cam.zoom = Math.max(1, Math.round((innerWidth < 700 ? 0.7 : 1) * r.dpr)); r.cam.x = 64; r.cam.y = 58; let acc = 0, shown = 0, hits = 0;
  return { r, ui, frame(now: number, dt: number) {
    ui.steer(dt); r.cam.glide(dt); acc = Math.min(STEP * MOST, acc + dt * (ui.intro ? 1 : ui.speed));
    if (acc >= STEP) { while (acc >= STEP) { if (acc < STEP * 2) r.mark(ui.view); if (!ui.intro || !ui.saved) step(ui.s); acc -= STEP; } ui.news(); if (impacts.length && impacts.at(-1)!.t > hits) { hits = impacts.at(-1)!.t; if (ui.s.tick - hits < 3) play('hit'); } }
    r.resize(); r.draw(ui.view, ui.speed || ui.intro ? acc / STEP : 1, now, ui.look); if (now - shown > 400) { shown = now; ui.draw(); }
  } };
}
if (phone) {
  window.diqueStart = (h: Hello) => { const css = document.documentElement.style; css.setProperty('--st', `${h.top ?? 0}px`); css.setProperty('--sb', `${h.bottom ?? 0}px`); mute(!!h.muted); start(h.save ?? null); };
  phone.ask({ t: 'ready' });
} else if (window.claude?.hot?.ready) window.claude.hot.ready(start); else start(null);
