/** Every sound is made here, from nothing. It only starts after the first touch, as browsers ask. */
let ctx: AudioContext | null = null, out: GainNode | null = null;
export let muted = false;
export const mute = (v: boolean) => { muted = v; if (out) out.gain.value = v ? 0 : 0.5; };
export function wake() {
  if (ctx) { if (ctx.state === 'suspended') void ctx.resume(); return; }
  try { ctx = new AudioContext(); out = ctx.createGain(); out.gain.value = muted ? 0 : 0.5; out.connect(ctx.destination); } catch { ctx = null; }
}
function tone(f: number, at: number, len: number, type: OscillatorType, v: number, to = f) {
  if (!ctx || !out || muted) return;
  const o = ctx.createOscillator(), g = ctx.createGain(), t = ctx.currentTime + at;
  o.type = type; o.frequency.setValueAtTime(f, t); o.frequency.exponentialRampToValueAtTime(to, t + len);
  g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(v, t + 0.005); g.gain.exponentialRampToValueAtTime(0.001, t + len);
  o.connect(g).connect(out); o.start(t); o.stop(t + len + 0.02);
}
function noise(len: number, f: number, v: number) {
  if (!ctx || !out || muted) return;
  const n = Math.floor(ctx.sampleRate * len), b = ctx.createBuffer(1, n, ctx.sampleRate), d = b.getChannelData(0);
  for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * (1 - i / n) ** 2;
  const s = ctx.createBufferSource(), q = ctx.createBiquadFilter(), g = ctx.createGain(); s.buffer = b; q.type = 'lowpass'; q.frequency.value = f; g.gain.value = v; s.connect(q).connect(g).connect(out); s.start();
}
const last: Record<string, number> = {};
export type Sound = 'swing' | 'strike' | 'coin' | 'pay' | 'built' | 'horn' | 'dawn' | 'hurt' | 'down' | 'crack' | 'talk' | 'lost' | 'shot' | 'drum' | 'tap' | 'place' | 'no' | 'good' | 'bad' | 'hit' | 'alarm' | 'turn';
export function play(k: Sound) {
  const now = performance.now(), gap = { swing: 90, coin: 45, shot: 90, crack: 400, hurt: 120, hit: 140, bad: 700, good: 500, alarm: 3000 }[k as string] ?? 30;
  if (now - (last[k] ?? -9999) < gap) return;
  last[k] = now;
  if (k === 'tap') tone(1300, 0, 0.035, 'square', 0.05);
  else if (k === 'place') { noise(0.09, 700, 0.35); tone(190, 0, 0.09, 'triangle', 0.2, 90); }
  else if (k === 'no') tone(180, 0, 0.12, 'square', 0.06, 140);
  else if (k === 'good') { tone(660, 0, 0.12, 'triangle', 0.1); tone(990, 0.08, 0.2, 'triangle', 0.09); }
  else if (k === 'bad') { tone(392, 0, 0.16, 'triangle', 0.12); tone(294, 0.13, 0.26, 'triangle', 0.12); }
  else if (k === 'hit') noise(0.16, 420, 0.5);
  // ---- «Las siete noches»
  else if (k === 'swing') { noise(0.07, 2600, 0.12); tone(520, 0, 0.06, 'triangle', 0.05, 240); }
  else if (k === 'strike') { noise(0.22, 520, 0.7); tone(150, 0, 0.25, 'sine', 0.4, 45); }
  else if (k === 'coin') { tone(1180, 0, 0.05, 'square', 0.035); tone(1570, 0.045, 0.1, 'square', 0.035); }
  else if (k === 'pay') tone(880, 0, 0.05, 'triangle', 0.09, 1100);
  else if (k === 'built') { noise(0.12, 900, 0.4); [392, 523, 659, 784].forEach((f, i) => tone(f, 0.06 + i * 0.07, 0.2, 'triangle', 0.11)); }
  else if (k === 'horn') { tone(147, 0, 0.9, 'sawtooth', 0.09, 147); tone(220, 0.35, 1.1, 'sawtooth', 0.08, 220); }
  else if (k === 'dawn') [523, 659, 784, 1047].forEach((f, i) => tone(f, i * 0.14, 0.5, 'triangle', 0.09));
  else if (k === 'hurt') tone(240, 0, 0.12, 'square', 0.07, 120);
  else if (k === 'down') tone(330, 0, 0.6, 'triangle', 0.16, 70);
  else if (k === 'crack') { noise(0.25, 300, 0.6); tone(90, 0, 0.2, 'square', 0.08, 50); }
  else if (k === 'talk') { tone(330, 0, 0.05, 'triangle', 0.08); tone(392, 0.06, 0.06, 'triangle', 0.08); }
  else if (k === 'lost') [330, 262, 208, 165].forEach((f, i) => tone(f, i * 0.22, 0.5, 'triangle', 0.13));
  else if (k === 'shot') tone(980, 0, 0.05, 'triangle', 0.045, 420);
  else if (k === 'drum') tone(78, 0, 0.16, 'sine', 0.2, 42);
  else if (k === 'turn') tone(420, 0, 0.12, 'sine', 0.09, 840);
  else for (let i = 0; i < 3; i++) { tone(740, i * 0.42, 0.18, 'sawtooth', 0.06); tone(560, i * 0.42 + 0.2, 0.18, 'sawtooth', 0.06); }
}
