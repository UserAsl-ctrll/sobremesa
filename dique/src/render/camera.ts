/**
 * One world, two ways to look at it. Everything is painted in world pixels and then scaled all at once, by any number,
 * so that zooming follows the fingers. Isometric 2:1: a tile is 32 x 16. From above (90 degrees): 16 x 16.
 */
import { N } from '../sim/data.ts';
import { at, inside, type State } from '../sim/state.ts';

export type View = 'iso' | 'top';
export const LIFT = 9;
/** How far and how close it goes, the same on every phone: times the density of its screen. */
export const LEAST = 0.42, MOST = 2.7;
export const project = (v: View, x: number, y: number, z = 0): [number, number] => (v === 'iso' ? [(x - y) * 16, (x + y) * 8 - z * LIFT] : [x * 16, y * 16]);

export class Camera {
  view: View = 'iso';
  /** The tile in the middle of the screen. Turning the camera never moves it. */
  x = 62; y = 60;
  /** Device pixels per world pixel. */
  zoom = 3;
  /** The scale it is easing towards, and the point on screen that stays still. */
  to: { z: number; x: number; y: number } | null = null;
  vx = 0; vy = 0; w = 1; h = 1; dpr = 1;
  go: { x: number; y: number } | null = null;

  // On a whole pixel of the screen, so that nothing trembles while it moves.
  get left() { return Math.round(project(this.view, this.x, this.y)[0] * this.zoom - this.w / 2) / this.zoom; }
  get top() { return Math.round((project(this.view, this.x, this.y)[1] - (this.view === 'iso' ? 12 : 0)) * this.zoom - this.h / 2) / this.zoom; }
  /** Moves by screen pixels. */
  pan(dx: number, dy: number) {
    const a = dx / this.zoom, b = dy / this.zoom;
    if (this.view === 'iso') { this.x += a / 32 + b / 16; this.y += b / 16 - a / 32; } else { this.x += a / 16; this.y += b / 16; }
    this.x = Math.max(4, Math.min(N - 4, this.x)); this.y = Math.max(4, Math.min(N - 4, this.y));
  }
  /** Eases to a stop after letting go, and glides when asked to go somewhere. */
  glide(dt: number) {
    if (this.to) { const { z, x, y } = this.to, near = Math.abs(z / this.zoom - 1) < 0.004; this.zoomAt(near ? z : this.zoom * Math.pow(z / this.zoom, 1 - Math.exp(-dt * 14)), x, y); if (near) this.to = null; }
    if (this.go) {
      const k = 1 - Math.exp(-dt * 7); this.x += (this.go.x - this.x) * k; this.y += (this.go.y - this.y) * k;
      if (Math.abs(this.go.x - this.x) + Math.abs(this.go.y - this.y) < 0.05) this.go = null;
      return true;
    }
    if (Math.abs(this.vx) + Math.abs(this.vy) < 4) { this.vx = this.vy = 0; return false; }
    this.pan(this.vx * dt, this.vy * dt);
    const k = Math.exp(-dt * 5.5); this.vx *= k; this.vy *= k;
    return true;
  }
  /** Zooms around the point under the finger. */
  zoomAt(z: number, sx: number, sy: number) {
    z = Math.max(LEAST * this.dpr, Math.min(MOST * this.dpr, z)); if (z === this.zoom) return;
    const ox = sx - this.w / 2, oy = sy - this.h / 2; this.pan(ox, oy); this.zoom = z; this.pan(-ox, -oy);
  }
  /** The same for a wheel or a key, which go in jumps: it gets there smoothly. */
  ease(times: number, sx: number, sy: number) { this.to = { z: Math.max(LEAST * this.dpr, Math.min(MOST * this.dpr, (this.to?.z ?? this.zoom) * times)), x: sx, y: sy }; }
  screen(x: number, y: number, z = 0): [number, number] { const p = project(this.view, x, y, z); return [(p[0] - this.left) * this.zoom, (p[1] - this.top) * this.zoom]; }
  /** The tile under a point on screen: hills hide what is behind them, so the highest candidate wins. */
  pick(s: State, sx: number, sy: number): number {
    const px = sx / this.zoom + this.left, py = sy / this.zoom + this.top;
    if (this.view === 'top') { const x = Math.floor(px / 16 + 0.5), y = Math.floor(py / 16 + 0.5); return inside(x, y) ? at(x, y) : -1; }
    for (let e = 15; e >= 0; e--) {
      const b = (py + e * LIFT) / 8, a = px / 16, x = Math.floor((a + b) / 2 + 0.5), y = Math.floor((b - a) / 2 + 0.5);
      if (inside(x, y) && s.elev[at(x, y)] === e) return at(x, y);
    }
    return -1;
  }
}
