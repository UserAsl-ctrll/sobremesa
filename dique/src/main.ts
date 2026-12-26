/** Puts the three parts together: the simulation steps ten times a second, the renderer draws in between. */
import { mute, play } from './audio.ts';
import { phone, type Hello } from './phone.ts';
import { Renderer } from './render/draw.ts';
import { begin, load, save, step } from './sim/sim.ts';
import { impacts } from './sim/threat.ts';
import { dayOf } from './sim/time.ts';
import type { State } from './sim/state.ts';
import { SAVE, UI } from './ui/ui.ts';

declare global { interface Window { claude?: { hot?: { snapshot?: (f: () => unknown) => void; ready?: (f: (v: unknown) => void) => void } }; dique?: { ui: UI; r: Renderer; keep: () => void; back: () => boolean } } }
const STEP = 0.1, MOST = 12;

function start(from: unknown) {
  let s: State | null = null, saved = false;
  try { const t = typeof from === 'string' ? from : phone ? null : localStorage.getItem(SAVE); if (t) { s = load(t); saved = !s.lost; } } catch { /* No storage here, or an old save: a new world. */ }
  if (!s || s.lost) s = begin(7);
  const r = new Renderer(document.querySelector('canvas')!); r.resize(); r.cam.zoom = Math.max(1, Math.round((innerWidth < 700 ? 0.7 : 1) * r.dpr)); r.cam.x = 64; r.cam.y = 58;
  const ui = new UI(r, s, saved); let last = performance.now(), acc = 0, shown = 0, over = false, kept = last, hits = 0;
  const keep = () => { if (ui.intro) return; if (phone) { phone.ask({ t: 'save', s: ui.s.lost ? null : save(ui.s), day: dayOf(ui.s) }); return; } try { localStorage.setItem(SAVE, save(ui.s)); } catch { /* Private window: it just will not be kept. */ } };
  window.dique = { ui, r, keep, back: () => ui.back() };
  let slow = 0;
  const frame = (now: number) => {
    const dt = Math.min(0.25, (now - last) / 1000); last = now;
    // A phone that cannot keep up gets fewer pixels, never fewer rules, and never with a finger on the map.
    slow = dt > 0.03 && dt < 0.2 ? slow + 1 : Math.max(0, slow - 0.5); if (slow > 45 && r.most > 1.5 && !ui.held.size) { const was = r.dpr; r.most = Math.max(1.5, was - 0.75); slow = 0; document.body.classList.add('lite'); r.resize(); r.cam.zoom *= r.dpr / was; r.cam.to = null; }
    ui.steer(dt); r.cam.glide(dt);
    // The world lives behind the welcome card too, so the first thing seen is already moving.
    acc = Math.min(STEP * MOST, acc + dt * (ui.intro ? 1 : ui.speed));
    if (acc >= STEP) { let n = 0; while (acc >= STEP) { if (acc < STEP * 2) r.mark(ui.view); if (!ui.intro || !ui.saved) step(ui.s); acc -= STEP; n++; } ui.news(); if (ui.s.lost && !over) { over = true; keep(); } if (!ui.s.lost) over = false; if (impacts.length && impacts.at(-1)!.t > hits) { hits = impacts.at(-1)!.t; if (ui.s.tick - hits < 3) play('hit'); } void n; }
    r.resize(); r.draw(ui.view, ui.speed || ui.intro ? acc / STEP : 1, now, ui.look);
    if (now - shown > 400) { shown = now; ui.draw(); }
    if (now - kept > 30000 && !ui.intro) { kept = now; keep(); }
    requestAnimationFrame(frame);
  };
  addEventListener('pagehide', () => { if (!ui.intro) keep(); });
  document.addEventListener('visibilitychange', () => { if (document.hidden && !ui.intro) keep(); });
  window.claude?.hot?.snapshot?.(() => save(ui.s));
  requestAnimationFrame(frame);
}
if (phone) {
  window.diqueStart = (h: Hello) => { const css = document.documentElement.style; css.setProperty('--st', `${h.top ?? 0}px`); css.setProperty('--sb', `${h.bottom ?? 0}px`); mute(!!h.muted); start(h.save ?? null); };
  phone.ask({ t: 'ready' });
} else if (window.claude?.hot?.ready) window.claude.hot.ready(start); else start(null);
