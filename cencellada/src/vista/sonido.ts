/** Todo el sonido se hace al momento, sin archivos: motor, viento, nieve bajo las ruedas, y una radio con su ruido. */
export class Sonido {
  private c: AudioContext | null = null; private salida!: GainNode; private ruido!: AudioBuffer; private n: Record<string, GainNode> = {}; private osc: OscillatorNode[] = []; private filtro!: BiquadFilterNode; private grave!: BiquadFilterNode;
  private radio!: GainNode; private tono!: BiquadFilterNode; private siguiente = 0; private paso = 0; private crujido = 0;
  mudo = false; quieto = 0;

  /** Los navegadores solo dejan sonar después de un toque. */
  arranca() {
    if (this.c) { if (this.c.state === 'suspended') void this.c.resume(); return; }
    let c: AudioContext; try { c = new AudioContext(); } catch { return; }
    this.c = c; this.salida = c.createGain(); this.salida.gain.value = 0; this.salida.connect(c.destination);
    this.ruido = c.createBuffer(1, c.sampleRate * 2, c.sampleRate); const d = this.ruido.getChannelData(0); let q = 0; for (let i = 0; i < d.length; i++) { const w = Math.random() * 2 - 1; q = q * 0.97 + w * 0.03; d[i] = w * 0.45 + q * 2.2; }
    const canal = (k: string, tipo: BiquadFilterType, f: number, Q = 0.7) => { const s = c.createBufferSource(), b = c.createBiquadFilter(), g = c.createGain(); s.buffer = this.ruido; s.loop = true; b.type = tipo; b.frequency.value = f; b.Q.value = Q; g.gain.value = 0; s.connect(b).connect(g).connect(this.salida); s.start(0, Math.random()); this.n[k] = g; return b; };
    this.grave = canal('viento', 'bandpass', 380, 1.2); canal('nieve', 'lowpass', 900); canal('patina', 'highpass', 2200); canal('estatica', 'bandpass', 2600, 0.5);
    const g = c.createGain(); this.filtro = c.createBiquadFilter(); this.filtro.type = 'lowpass'; this.filtro.frequency.value = 300; g.gain.value = 0; this.n.motor = g;
    for (const [t, m] of [['sawtooth', 0.5], ['square', 0.28], ['triangle', 0.6]] as const) { const o = c.createOscillator(), v = c.createGain(); o.type = t; v.gain.value = m; o.connect(v).connect(this.filtro); o.start(); this.osc.push(o); } this.filtro.connect(g).connect(this.salida);
    this.radio = c.createGain(); this.tono = c.createBiquadFilter(); this.tono.type = 'bandpass'; this.tono.frequency.value = 1300; this.tono.Q.value = 0.8; this.radio.gain.value = 0; this.radio.connect(this.tono).connect(this.salida);
  }
  pausa(si: boolean) { if (this.c) void (si ? this.c.suspend() : this.c.resume()); }
  private va(p: AudioParam, v: number, t = 0.08) { p.setTargetAtTime(v, this.c!.currentTime, t); }

  /** Cada fotograma: lo que se oye según se conduce. */
  sigue(e: { dentro: boolean; motor: boolean; v: number; esfuerzo: number; patina: number; deriva: number; honda: boolean; viento: number; radio: number; calidad: number; musica: 'verbena' | 'nadie' | null; seca: boolean }, dt: number) {
    if (!this.c) return;
    this.quieto -= dt; const s = this.quieto > 0 ? 0 : 1; this.va(this.salida.gain, this.mudo ? 0 : 0.5, 0.05);
    const rpm = 26 + e.v * 3.1 % 34 + e.esfuerzo * 16 + e.patina * 22, on = e.motor && !e.dentro && !e.seca ? s : 0;
    this.osc.forEach((o, i) => this.va(o.frequency, rpm * [1, 0.5, 2.02][i], 0.06)); this.va(this.filtro.frequency, 180 + e.esfuerzo * 620 + e.v * 12); this.va(this.n.motor.gain, on * (0.13 + e.esfuerzo * 0.13));
    this.va(this.n.viento.gain, s * (e.dentro ? 0.02 : 0.05 + e.viento * 0.13 + e.v * 0.004)); this.va(this.grave.frequency, 300 + Math.sin(this.c.currentTime * 0.4) * 120 + e.viento * 260, 0.4);
    this.va(this.n.nieve.gain, e.dentro ? 0 : s * Math.min(0.3, e.v * (e.honda ? 0.03 : 0.014))); this.va(this.n.patina.gain, e.dentro ? 0 : s * Math.min(0.14, e.patina * 0.07 + (Math.abs(e.deriva) > 0.14 ? 0.05 + Math.abs(e.deriva) * 0.12 : 0)));
    const r = e.radio * (e.dentro ? 0 : 1); this.va(this.n.estatica.gain, r * (0.015 + (1 - e.calidad) * 0.075)); this.va(this.radio.gain, r * e.calidad * 0.5);
    if (e.musica && r > 0 && this.c.currentTime > this.siguiente - 0.15) this.toca(e.musica);
  }
  private nota(a: AudioNode, f: number, t: number, l: number, v: number, tipo: OscillatorType = 'triangle') { const c = this.c!, o = c.createOscillator(), g = c.createGain(); o.type = tipo; o.frequency.value = f; g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(v, t + 0.015); g.gain.exponentialRampToValueAtTime(0.0008, t + l); o.connect(g).connect(a); o.start(t); o.stop(t + l + 0.02); }
  /** Un vals de verbena que no acaba nunca, y la caja de música de la emisora sin nombre. */
  private toca(k: 'verbena' | 'nadie') {
    const c = this.c!, t = Math.max(c.currentTime + 0.03, this.siguiente), n = this.paso++, m = (x: number) => 440 * 2 ** ((x - 69) / 12);
    if (k === 'nadie') { const x = [76, 71, 72, 69, 71, 64, 65, 63][n % 8] - (n % 24 > 18 ? 1 : 0); this.nota(this.radio, m(x), t, 1.7, 0.2, 'sine'); if (n % 4 === 0) this.nota(this.radio, m(x - 24), t, 2.4, 0.16); this.siguiente = t + 0.62; return; }
    const compas = Math.floor(n / 3), b = [45, 50, 52, 45, 41, 50, 52, 45][compas % 8], menor = [0, 1, 3, 7].includes(compas % 8) ? 3 : 4;
    if (n % 3 === 0) this.nota(this.radio, m(b), t, 0.42, 0.42); else for (const x of [12, 12 + menor, 19]) this.nota(this.radio, m(b + x), t, 0.16, 0.09, 'square');
    const mel = [0, 7, 12, 10, 7, 3, 5, 7, 8, 7, 5, 3, 2, 3, 5, -1, 0, 3, 7, 12, 14, 15, 14, 12][n % 24]; if ((n * 7) % 11 < 8) this.nota(this.radio, m(69 + mel), t, 0.4, 0.15, 'sawtooth'); this.siguiente = t + 0.27;
  }
  /** Una voz sin palabras: una sílaba. El texto va en la pantalla de la radio. */
  silaba(grave = 1) { if (!this.c || this.mudo) return; const c = this.c, t = c.currentTime, o = c.createOscillator(), f = c.createBiquadFilter(), g = c.createGain(); o.type = 'sawtooth'; o.frequency.value = (105 + Math.random() * 34) * grave; f.type = 'bandpass'; f.Q.value = 5; f.frequency.value = 420 + Math.random() * 1300; g.gain.setValueAtTime(0.5, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.085); o.connect(f).connect(g).connect(this.radio); o.start(t); o.stop(t + 0.1); }
  private soplo(f: number, l: number, v: number, tipo: BiquadFilterType = 'lowpass') { if (!this.c || this.mudo) return; const c = this.c, t = c.currentTime, s = c.createBufferSource(), b = c.createBiquadFilter(), g = c.createGain(); s.buffer = this.ruido; b.type = tipo; b.frequency.value = f; g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(0.001, t + l); s.connect(b).connect(g).connect(this.salida); s.start(t, Math.random()); s.stop(t + l); }
  toque() { this.soplo(1800, 0.04, 0.5); }
  caja(kg = 20) { this.soplo(160 + 2400 / kg, 0.18, 1.3); if (this.c && !this.mudo) this.nota(this.salida, 60 + 400 / kg, this.c.currentTime, 0.16, 0.5); }
  golpe(f: number) { this.soplo(420, 0.32, Math.min(2.4, 0.5 + f * 0.3)); }
  cruje() { if (!this.c || this.mudo || this.c.currentTime < this.crujido) return; this.crujido = this.c.currentTime + 0.22; const t = this.c.currentTime; for (let i = 0; i < 4; i++) this.nota(this.salida, 170 + Math.random() * 240, t + i * 0.022, 0.03, 0.22, 'sawtooth'); }
  dinero() { if (!this.c || this.mudo) return; const t = this.c.currentTime; this.nota(this.salida, 1320, t, 0.12, 0.2, 'square'); this.nota(this.salida, 1760, t + 0.09, 0.3, 0.2, 'square'); }
  mal() { if (!this.c || this.mudo) return; const t = this.c.currentTime; this.nota(this.salida, 196, t, 0.2, 0.3); this.nota(this.salida, 147, t + 0.16, 0.34, 0.3); }
  puerta() { this.soplo(700, 0.12, 0.8); setTimeout(() => this.soplo(220, 0.22, 1.4), 130); if (this.c && !this.mudo) this.nota(this.salida, 2090, this.c.currentTime + 0.05, 0.5, 0.07, 'sine'); }
  marca() { if (!this.c || this.mudo) return; this.nota(this.salida, 880, this.c.currentTime, 0.14, 0.25, 'square'); }
  raro() { if (!this.c || this.mudo) return; const t = this.c.currentTime; for (const f of [61, 65.4, 92.5]) this.nota(this.salida, f, t, 3.4, 0.3, 'sine'); }
}
