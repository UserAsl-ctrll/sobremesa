/** Puts the parts together: the city steps ten times a second, the view draws in between, and one box keeps it all. */
import { mute } from './audio.ts';
import { phone, type Hello } from './phone.ts';
import { TownView } from './render/town.ts';
import { dayOf, load, type City } from './town/index.ts';
import { TownUI } from './ui/town.ts';

declare global { interface Window { claude?: { hot?: { snapshot?: (f: () => unknown) => void; ready?: (f: (v: unknown) => void) => void } }; dique?: { town: TownUI; r: TownView; keep: () => void; back: () => boolean } } }
/** `past` is how the city was when it was last doing well. `old`, one made with rules that are no longer these: it is kept as it was. */
interface Box { box?: number; town?: string | null; past?: string; old?: string }
const SAVE = 'dique-1';

function put(text: string | null, day: number) {
  if (phone) { phone.ask({ t: 'save', s: text, day }); return; }
  try { if (text) localStorage.setItem(SAVE, text); else localStorage.removeItem(SAVE); } catch { /* Private window: it just will not be kept. */ }
}
function start(from: unknown) {
  let c: City | null = null, box: Box = {}, before = false;
  try { const t = typeof from === 'string' ? from : phone ? null : localStorage.getItem(SAVE), o = t ? JSON.parse(t) : {}; before = !!t && (!o.box || 'city' in o); if (o.box) box = { town: o.town, past: o.past, old: o.old }; } catch { /* No storage here, or nothing anybody can read. */ }
  try { if (box.town) c = load(box.town); if (c?.over) c = null; } catch { box = { old: box.old ?? box.town ?? undefined }; }
  const pack = () => JSON.stringify({ box: 2, town: box.town, past: box.past, old: box.old }), day = () => (c ? dayOf(c) + 1 : 0);
  // The city from before 0.85 no longer exists: whatever was left of it goes.
  if (before) put(box.town || box.old ? pack() : null, day());
  const el = document.querySelector('canvas')!, r = new TownView(el); r.resize(); r.cam.zoom = Math.max(1, Math.round((innerWidth < 700 ? 0.8 : 1) * r.dpr));
  const town = new TownUI(r, c, { app: !!phone, past: box.past, old: !!box.old }); let week = c ? Math.floor(dayOf(c) / 7) : 0, last = performance.now(), kept = last, shown = 0, slow = 0;
  const still = matchMedia('(prefers-reduced-motion: reduce)');
  const keep = () => {
    if (!town.saved || town.intro) return; c = town.c;
    if (c.over) box.town = null; else { box.town = town.save(); const w = Math.floor(dayOf(c) / 7); if (w !== week && c.cash > 0 && c.folk.length > 10) { week = w; box.past = town.past = box.town; } }
    if (box.town) put(pack(), day());
  };
  town.calls = { keep, exit: () => { keep(); phone?.ask({ t: 'exit' }); } }; window.dique = { town, r, keep, back: () => town.back() };
  const frame = (now: number) => {
    const dt = Math.min(0.25, (now - last) / 1000); last = now;
    // A phone that cannot keep up gets fewer pixels, never fewer rules.
    slow = dt > 0.03 && dt < 0.2 ? slow + 1 : Math.max(0, slow - 0.5); if (slow > 45 && r.most > 1.5) { const was = r.dpr; r.most = Math.max(1.5, was - 0.75); slow = 0; r.resize(); r.cam.zoom *= r.dpr / was; r.cam.to = null; }
    town.frame(now, dt, still.matches); if (now - shown > 300) { shown = now; town.draw(); }
    if (now - kept > 30000) { kept = now; keep(); } requestAnimationFrame(frame);
  };
  addEventListener('pagehide', keep); document.addEventListener('visibilitychange', () => { if (document.hidden) keep(); });
  window.claude?.hot?.snapshot?.(() => { keep(); return pack(); }); requestAnimationFrame(frame);
}
if (phone) {
  window.diqueStart = (h: Hello) => { const css = document.documentElement.style; css.setProperty('--st', `${h.top ?? 0}px`); css.setProperty('--sb', `${h.bottom ?? 0}px`); mute(!!h.muted); start(h.save ?? null); };
  phone.ask({ t: 'ready' });
} else if (window.claude?.hot?.ready) window.claude.hot.ready(start); else start(null);
