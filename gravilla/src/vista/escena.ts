/** Pinta cada imagen de la carrera: el suelo, las sombras, lo que se levanta, el polvo y la luz. */
import type { Auto, Carrera, Suceso } from '../nucleo/carrera.ts';
import { SUELOS } from '../nucleo/datos.ts';
import { azar, MURO, punto } from '../nucleo/pista.ts';
import { cuadro, K, KZ, lienzo, type Hoja } from './cubos.ts';
import { BIOMAS, hazCosa, hojaCoche, redondo, type Cosa } from './cosas.ts';
import { pintaSuelo } from './suelo.ts';
/** Cada píxel del dibujo ocupa dos del lienzo: así el coche se desliza en vez de saltar de píxel en píxel. */
export const S = 2, ALTO = 236;
type Fijo = { h: Hoja; k: number; x: number; y: number; salta?: number };
type Mota = { x: number; y: number; z: number; vx: number; vy: number; vz: number; r: number; crece: number; vida: number; total: number; c: string; luz: number; cae?: boolean };
const hojas = new Map<string, Hoja>(), saca = (k: string, f: () => Hoja): Hoja => { let h = hojas.get(k); if (!h) { h = f(); hojas.set(k, h); } return h; };
export const hojaDe = (c: { forma: Auto['forma']; color: string }): Hoja => saca(`${c.forma}${c.color}`, () => hojaCoche(c.forma, c.color));
const bolas = new Map<string, HTMLCanvasElement>(), bola = (r: number, c: string) => { const k = `${r}${c}`; let b = bolas.get(k); if (!b) { b = redondo(r, c); bolas.set(k, b); } return b; };

/** Lado de cada baldosa del suelo. Las ruedas pintan sobre el suelo mientras se dibuja: con una sola imagen enorme, el móvil la copiaría entera en cada fotograma. */
const LADO = 256;
export class Escena {
  c: HTMLCanvasElement; g: CanvasRenderingContext2D; ancho = 560; k!: Carrera; suelo!: ReturnType<typeof pintaSuelo>; baldosas: [HTMLCanvasElement, CanvasRenderingContext2D][] = []; columnas = 1; fijos: Fijo[] = []; motas: Mota[] = []; cam = { x: 0, y: 0, vx: 0, vy: 0 }; tiembla = 0; sigue: Auto | null = null; noche: [HTMLCanvasElement, CanvasRenderingContext2D] | null = null; fantasma: { x: number; y: number; a: number } | null = null; r = azar(5); golpes = 0; t = 0;
  constructor(c: HTMLCanvasElement) { this.c = c; this.g = c.getContext('2d', { alpha: false })!; }
  mide(w: number, h: number): void { this.ancho = Math.round(Math.min(700, Math.max(380, (ALTO * w) / h))); this.c.width = this.ancho * S; this.c.height = ALTO * S; this.g.imageSmoothingEnabled = false; this.noche = null; }

  /** Prepara un circuito: pinta el suelo y reparte vallas, árboles y público. */
  monta(k: Carrera): void {
    const mismo = this.k && this.k.p.c.id === k.p.c.id && this.k.hay('reves') === k.hay('reves') && this.golpes < 1; this.k = k; this.motas = []; this.sigue = k.tu ?? k.autos[0]; if (!mismo) this.decora(); this.golpes = 0; const a = this.sigue; this.cam = { x: a.x, y: a.y, vx: 0, vy: 0 };
  }
  private decora(): void {
    const p = this.k.p, b = p.c.bioma, B = BIOMAS[b], r = azar(p.c.id.length * 71 + 9), f: Fijo[] = (this.fijos = []), cosa = (k: Cosa) => saca(`${b}${k}`, () => hazCosa(k, b)); this.suelo = pintaSuelo(p); const F = this.suelo.campo, im = this.suelo.im; this.columnas = Math.ceil(im.width / LADO); this.baldosas = []; for (let y = 0; y < im.height; y += LADO) for (let x = 0; x < im.width; x += LADO) { const b = lienzo(LADO, LADO); b[1].drawImage(im, -x, -y); this.baldosas.push(b); }
    const libre = (x: number, y: number, d: number) => { if (x < 20 || y < 60 || x > p.W - 20 || y > p.H - 10) return false; for (const [i, j] of [[0, 0], [d, 0], [-d, 0], [0, d], [0, -d]]) { const X = Math.round((x + i) / 4), Y = Math.round((y + j) / 4); if (X >= 0 && Y >= 0 && X < F.w && Y < F.h && Math.abs(F.lat[Y * F.w + X]) < MURO + 12) return false; } return true; }, usado: [number, number, number][] = [], pon = (k: Cosa, x: number, y: number, d: number, salta?: number) => { if (!libre(x, y, d) || usado.some((q) => Math.hypot(q[0] - x, q[1] - y) < q[2] + d)) return false; usado.push([x, y, d]); f.push({ h: cosa(k), k: 0, x, y, salta }); return true; };
    // La valla, a los dos lados, mientras no se meta en otro trozo de pista.
    const v = cosa('barrera'); for (const s of [1, -1]) { let l = 0; for (let i = 0; i < p.n; i++) { const [x0, y0] = punto(p, i, s * MURO), [x1, y1] = punto(p, (i + 1) % p.n, s * MURO), d = Math.hypot(x1 - x0, y1 - y0); if (Math.cos(Math.atan2(y1 - y0, x1 - x0) - p.a[i]) < 0) continue; l += d; if (l < 29) continue; l = 0; const X = Math.round(x0 / 4), Y = Math.round(y0 / 4), q = X >= 0 && Y >= 0 && X < F.w && Y < F.h ? Math.abs(F.lat[Y * F.w + X]) : 999; if (q < MURO - 7) continue; const a = Math.atan2(y1 - y0, x1 - x0); if (Math.abs(p.curva[i]) > 0.009 && s === -Math.sign(p.curva[i])) f.push({ h: cosa('neumatico'), k: 0, x: x0, y: y0 }); else f.push({ h: v, k: cuadro(v, a), x: x0, y: y0 }); } }
    // Cerca de la meta, gradas y banderas; en las rampas y las curvas, gente de pie.
    for (const s of [1, -1]) { const [x, y] = punto(p, 0, s * (MURO + 9)); f.push({ h: cosa('bandera'), k: 0, x, y }); }
    for (const i of [p.n - 14, 12, 26, p.n - 28]) for (const s of [1, -1]) { const [x, y] = punto(p, (i + p.n) % p.n, s * (MURO + 38)); pon('grada', x, y, 26, 3); }
    for (let q = 0; q < 150; q++) { const cerca = q < 60 ? [...p.rampas, 0, Math.floor(p.n / 2)][q % (p.rampas.length + 2)] + Math.round((r() - 0.5) * 30) : Math.floor(r() * p.n), s = r() < 0.5 ? 1 : -1, [x, y] = punto(p, (cerca + p.n) % p.n, s * (MURO + 14 + r() * 24)); pon((`gente${Math.floor(r() * 4)}`) as Cosa, x, y, 5, 6); }
    for (let q = 0; q < 26; q++) { const i = Math.floor(r() * p.n), s = r() < 0.5 ? 1 : -1, [x, y] = punto(p, i, s * (MURO + 44 + r() * 30)); pon(B.grandes[q % B.grandes.length], x, y, 24); }
    for (let q = 0; q < 90; q++) { const i = Math.floor(r() * p.n), s = r() < 0.5 ? 1 : -1, [x, y] = punto(p, i, s * (MURO + 18 + r() * 40)); pon(B.sueltos[q % B.sueltos.length], x, y, 13); }
    for (let q = 0; q < 900; q++) pon(B.arbol[Math.floor(r() * B.arbol.length)], r() * p.W, r() * p.H, b === 'cantera' ? 24 : 13 + r() * 6);
    f.sort((a, z) => a.y - z.y); cosa('cono'); cosa('lata');
  }

  /** Deja una marca de rueda en el suelo. */
  private marca(c: string, x: number, y: number): void { const i = Math.floor(x / LADO), j = Math.floor(y / LADO), b = this.baldosas[j * this.columnas + i]; if (!b || x < 0 || y < 0) return; b[1].fillStyle = c; b[1].fillRect(x - i * LADO, y - j * LADO, 2, 2); }
  mota(m: Partial<Mota> & { x: number; y: number }): void { if (this.motas.length > 300) this.motas.splice(0, 8); const total = m.total ?? 0.6; this.motas.push({ z: 0, vx: 0, vy: 0, vz: 0, r: 4, crece: 0, c: '#ffffff', luz: 0.5, vida: total, total, ...m }); }
  private estalla(x: number, y: number, n: number, c: string[], v: number, o: Partial<Mota> = {}): void { for (let k = 0; k < n; k++) { const a = this.r() * 6.3, f = v * (0.3 + this.r()); this.mota({ x, y, z: 5, vx: Math.cos(a) * f, vy: Math.sin(a) * f, vz: 30 + this.r() * f, r: 1 + Math.round(this.r()), c: c[Math.floor(this.r() * c.length)], luz: 1, total: 0.4 + this.r() * 0.5, cae: true, ...o }); } }
  /** Lo que se ve cuando pasa algo. */
  oye(s: Suceso): void {
    const cerca = (x: number, y: number) => Math.hypot(x - this.cam.x, (y - this.cam.y) * K) < 420, polvo = BIOMAS[this.k.p.c.bioma].polvo;
    if (s.t === 'golpe' && cerca(s.x, s.y)) { this.estalla(s.x, s.y, Math.min(16, 4 + s.f / 12), ['#fff2b0', '#ffc64a', '#f4efe2'], 90); if (s.a === this.sigue || s.b === this.sigue) this.tiembla = Math.min(7, Math.max(this.tiembla, s.f / 26)); }
    if (s.t === 'cae' && cerca(s.a.x, s.a.y)) { for (let k = 0; k < 14; k++) { const a = (k / 14) * 6.3; this.mota({ x: s.a.x, y: s.a.y, vx: Math.cos(a) * 70, vy: Math.sin(a) * 70, r: 6, crece: 20, c: polvo, luz: 0.55, total: 0.7 }); } if (s.a === this.sigue) this.tiembla = 4; }
    if (s.t === 'charco' && cerca(s.a.x, s.a.y)) this.estalla(s.a.x, s.a.y, 22, ['#74a4ba', '#c8e4ec', '#5c88a0'], 110);
    if (s.t === 'gallina' && cerca(s.x, s.y)) this.estalla(s.x, s.y, 14, ['#ffffff', '#f6f1e4', '#e6dcc6'], 60, { total: 1.3, r: 2 });
    if (s.t === 'lata' && cerca(s.a.x, s.a.y)) this.estalla(s.a.x, s.a.y, 10, ['#2fa8d8', '#a8e6f8', '#ffffff'], 70);
    if (s.t === 'impulso' && cerca(s.a.x, s.a.y)) for (let k = 0; k < 7; k++) this.mota({ x: s.a.x - Math.cos(s.a.a) * 14, y: s.a.y - Math.sin(s.a.a) * 14, z: 3, vx: -Math.cos(s.a.a + (this.r() - 0.5)) * 90, vy: -Math.sin(s.a.a + (this.r() - 0.5)) * 90, r: 3, c: '#ffc64a', luz: 0.9, total: 0.3 });
    if (s.t === 'meta' && s.a.tu) for (let k = 0; k < 90; k++) this.mota({ x: s.a.x + (this.r() - 0.5) * 420, y: s.a.y + (this.r() - 0.5) * 240, z: 90 + this.r() * 160, vz: -30, vx: (this.r() - 0.5) * 40, r: 2, c: ['#e8d84a', '#d8452e', '#2fa8d8', '#f4efe2', '#4fcba0'][k % 5], luz: 1, total: 3.4 });
    if ((s.t === 'grua' || s.t === 'fuera') && cerca(s.a.x, s.a.y)) for (let k = 0; k < 16; k++) this.mota({ x: s.a.x, y: s.a.y, z: 4, vx: (this.r() - 0.5) * 120, vy: (this.r() - 0.5) * 120, r: 7, crece: 24, c: '#c9c6c0', luz: 0.6, total: 0.9 });
  }

  /** Humo, polvo y marcas de rueda. Va al ritmo de la carrera, no al de la pantalla. */
  paso(): void {
    const polvo = BIOMAS[this.k.p.c.bioma].polvo; this.golpes = 1; this.t += 1 / 60;
    for (const c of this.k.autos) {
      if (Math.hypot(c.x - this.cam.x, c.y - this.cam.y) > 620) continue; const v = Math.hypot(c.vx, c.vy), s = SUELOS[c.suelo], ca = Math.cos(c.a), sa = Math.sin(c.a), duro = c.suelo === 'asfalto', T = this.k.talla;
      if (c.z > 0) continue; const tira = c.angulo > 0.16 || (c.mando.freno && v > 90);
      if (tira || (c.suelo === 'hierba' && v > 90)) { const tinta = duro ? 'rgba(18,14,18,.5)' : c.suelo === 'hielo' ? 'rgba(240,250,255,.5)' : c.suelo === 'nieve' ? 'rgba(90,112,134,.32)' : c.suelo === 'arena' ? 'rgba(120,78,36,.3)' : 'rgba(50,22,16,.32)'; for (const l of [6, -6]) for (let q = 0; q < 2; q++) this.marca(tinta, Math.round(c.x - ca * 9 * T - sa * l * T - c.vx * q * 0.008), Math.round((c.y - sa * 9 * T + ca * l * T - c.vy * q * 0.008) * K)); }
      const cuanto = (tira ? 0.55 : duro || c.suelo === 'hielo' ? 0 : 0.2) * (v / 260) * (duro ? 1 : s.polvo + 0.15); if (this.r() < cuanto) this.mota({ x: c.x - ca * 13 + (this.r() - 0.5) * 9, y: c.y - sa * 13 + (this.r() - 0.5) * 9, z: 2, vx: c.vx * 0.12 + (this.r() - 0.5) * 26, vy: c.vy * 0.12 + (this.r() - 0.5) * 26, vz: 7, r: 4 + this.r() * 4, crece: 15 + this.r() * 14, c: duro ? '#e6e2de' : c.suelo === 'hierba' ? (this.k.p.c.bioma === 'nieve' ? '#ffffff' : '#c8b088') : polvo, luz: 0.32, total: 0.7 + this.r() * 0.6 });
      if (c.quema) for (let q = 0; q < 2; q++) this.mota({ x: c.x - ca * 16, y: c.y - sa * 16, z: 3, vx: -ca * 60 + c.vx * 0.5, vy: -sa * 60 + c.vy * 0.5, r: 3 + this.r() * 2, crece: -9, c: ['#6fe0ff', '#ffffff', '#3aa0ff'][Math.floor(this.r() * 3)], luz: 0.95, total: 0.24 });
    }
    if (this.k.hay('lluvia')) for (let q = 0; q < 2; q++) this.mota({ x: this.cam.x + (this.r() - 0.5) * this.ancho, y: this.cam.y + (this.r() - 0.5) * 320, r: 1, crece: 9, c: '#cfe6f0', luz: 0.4, total: 0.25 });
    for (const m of this.motas) { m.vida -= 1 / 60; m.x += m.vx / 60; m.y += m.vy / 60; m.z += m.vz / 60; m.r += m.crece / 60; if (m.cae) { m.vz -= 260 / 60; if (m.z < 0) { m.z = 0; m.vz *= -0.3; m.vx *= 0.6; m.vy *= 0.6; } } else { m.vx *= 0.97; m.vy *= 0.97; } } this.motas = this.motas.filter((m) => m.vida > 0 && m.r > 0.5);
    this.tiembla *= 0.86; const a = this.sigue!, v = Math.hypot(a.vx, a.vy), ve = Math.min(1, v / 300), qx = a.x + a.vx * 0.34 * ve, qy = a.y + a.vy * 0.24 * ve; this.cam.x += (qx - this.cam.x) * 0.085; this.cam.y += (qy - this.cam.y) * 0.085;
  }
  /** De un sitio del circuito a un sitio de la pantalla, de 0 a 1. */
  donde(x: number, y: number, z = 0): [number, number] { return [(x - this.izq) / this.ancho, (y * K - z * KZ - this.arr) / ALTO]; }
  izq = 0; arr = 0;

  pinta(f: number): void {
    const { g, k } = this, p = k.p, W = this.ancho, medio = (n: number) => Math.round(n * S) / S, tx = this.tiembla > 0.3 ? (this.r() - 0.5) * this.tiembla : 0, ty = this.tiembla > 0.3 ? (this.r() - 0.5) * this.tiembla : 0;
    const X = (this.izq = medio(Math.max(0, Math.min(p.W - W, this.cam.x - W / 2)) + tx)), Y = (this.arr = medio(Math.max(0, Math.min(p.H * K - ALTO, this.cam.y * K - ALTO / 2)) + ty)); g.setTransform(S, 0, 0, S, -X * S, -Y * S); g.globalAlpha = 1;
    for (let j = Math.max(0, Math.floor(Y / LADO)); j * LADO < Y + ALTO; j++) for (let i = Math.max(0, Math.floor(X / LADO)); i < this.columnas && i * LADO < X + W; i++) { const b = this.baldosas[j * this.columnas + i]; if (b) g.drawImage(b[0], i * LADO, j * LADO); }
    const coches = k.autos.map((c) => ({ c, x: c.ox + (c.x - c.ox) * f, y: c.oy + (c.y - c.oy) * f, z: Math.max(0, c.oz + (c.z - c.oz) * f), a: c.oa + (c.a - c.oa) * f })).filter((q) => q.x > X - 60 && q.x < X + W + 60 && q.y * K > Y - 60 && q.y * K < Y + ALTO + 90), T = k.talla;
    g.fillStyle = 'rgba(24,12,18,.34)'; const sombra = (x: number, y: number, r: number, e: number) => { for (let q = -4; q <= 4; q++) { const w = Math.sqrt(1 - (q / 4.6) ** 2) * r; g.fillRect(medio(x - w), medio(y + q * e), w * 2, e + 0.5); } };
    for (const q of coches) if (!q.c.fuera || q.c.fin > k.t - 3) sombra(q.x + 3 + q.z * 0.5, q.y * K + 3 + q.z * 0.35, 15 * T, 1.7 * T);
    const pon = (h: Hoja, n: number, x: number, y: number, z = 0, t = 1) => g.drawImage(h.im, n * h.w, 0, h.w, h.h, medio(x - h.cx * t), medio(y * K - z * KZ - h.cy * t), h.w * t, h.h * t);
    const b = p.c.bioma, cosa = (n: Cosa) => saca(`${b}${n}`, () => hazCosa(n, b)), cola: { y: number; f: () => void }[] = [];
    for (const q of k.latas) if (q.vuelve <= k.t && q.x > X - 20 && q.x < X + W + 20 && q.y * K > Y - 20 && q.y * K < Y + ALTO + 30) { const z = 4 + Math.sin(this.t * 4 + q.x) * 2.5; sombra(q.x + 1, q.y * K + 1, 6, 0.8); g.globalAlpha = 0.22; g.drawImage(bola(13, '#a8e6f8'), medio(q.x - 13), medio(q.y * K - z - 18)); g.globalAlpha = 1; cola.push({ y: q.y, f: () => pon(cosa('lata'), 0, q.x, q.y, z) }); }
    for (const q of k.conos) if (q.x > X - 20 && q.x < X + W + 20 && q.y * K > Y - 20 && q.y * K < Y + ALTO + 40) cola.push({ y: q.y, f: () => { if (!q.tocado) return pon(cosa('cono'), 0, q.x, q.y); const h = cosa('cono'); g.save(); g.translate(medio(q.x), medio(q.y * K - q.z * KZ - 4)); g.rotate(q.z > 0 ? q.a : 1.6); g.drawImage(h.im, -h.cx, -h.cy + 5); g.restore(); } });
    for (const q of k.gallinas) if (q.x > X - 20 && q.x < X + W + 20) { const h = cosa('gallina'); cola.push({ y: q.y, f: () => pon(h, cuadro(h, q.a), q.x, q.y, q.susto > 0 ? 8 + Math.abs(Math.sin(q.susto * 9)) * 12 : q.corre > 0 ? Math.abs(Math.sin(this.t * 14)) * 2 : 0) }); }
    for (const q of coches) { if (q.c.fuera && q.c.fin < k.t - 3) continue; cola.push({ y: q.y + 3, f: () => { const h = hojaDe(q.c); if (q.c.fuera) g.globalAlpha = Math.max(0, 1 - (k.t - q.c.fin) / 3); pon(h, cuadro(h, q.a), q.x, q.y, q.z, T); g.globalAlpha = 1; } }); }
    if (this.fantasma) { const q = this.fantasma, h = hojaDe({ forma: k.tu!.forma, color: '#f4f8fa' }); cola.push({ y: q.y, f: () => { g.globalAlpha = 0.42; pon(h, cuadro(h, q.a), q.x, q.y); g.globalAlpha = 1; } }); }
    cola.sort((a, z) => a.y - z.y); let c = 0; const pl = this.sigue!;
    for (const q of this.fijos) { const y = q.y * K; if (y < Y - 30) continue; if (y > Y + ALTO + 80) break; if (q.x < X - 40 || q.x > X + W + 40) continue; while (c < cola.length && cola[c].y <= q.y) cola[c++].f(); const z = q.salta && Math.abs(q.x - pl.x) < 210 && Math.abs(q.y - pl.y) < 210 ? Math.abs(Math.sin(this.t * 7 + q.x)) * q.salta : 0; pon(q.h, q.k, q.x, q.y, z); }
    while (c < cola.length) cola[c++].f();
    for (const m of this.motas) { g.globalAlpha = m.luz * Math.min(1, (m.vida / m.total) * 1.6); const r = Math.max(1, Math.round(m.r)); if (r < 3) { g.fillStyle = m.c; g.fillRect(medio(m.x - r / 2), medio(m.y * K - m.z * KZ - r / 2), r, r); } else g.drawImage(bola(Math.min(34, r), m.c), medio(m.x - r), medio(m.y * K - m.z * KZ - r)); }
    // Tu coche se ve siempre, aunque vaya detrás de todo el polvo.
    for (const q of coches) if (q.c.tu && !q.c.fuera) { const h = hojaDe(q.c); g.globalAlpha = 0.55; pon(h, cuadro(h, q.a), q.x, q.y, q.z, T); } g.globalAlpha = 1;
    if (k.hay('lluvia')) { g.fillStyle = 'rgba(30,50,80,.2)'; g.fillRect(X, Y, W, ALTO); g.fillStyle = 'rgba(210,230,245,.42)'; for (let q = 0; q < 70; q++) { const u = (q * 97.3 + this.t * 190) % (W + 40), v = (q * 53.7 + this.t * 620) % (ALTO + 20); g.fillRect(medio(X + W - u + 20), medio(Y + v - 10), 0.7, 9); } }
    if (b === 'nieve') { g.fillStyle = 'rgba(255,255,255,.75)'; for (let q = 0; q < 46; q++) { const u = (q * 131.7 + this.t * (18 + (q % 5) * 7)) % W, v = (q * 71.3 + this.t * (34 + (q % 7) * 6)) % ALTO; g.fillRect(medio(X + u), medio(Y + v), q % 3 ? 1 : 2, q % 3 ? 1 : 2); } }
    if (k.hay('noche')) this.oscurece(coches, X, Y);
  }
  private oscurece(l: { c: Auto; x: number; y: number; a: number }[], X: number, Y: number): void {
    const W = this.ancho, [n, d] = (this.noche ??= lienzo(W / 2, ALTO / 2)); d.setTransform(0.5, 0, 0, 0.5, 0, 0); d.globalCompositeOperation = 'source-over'; d.clearRect(0, 0, W, ALTO); d.fillStyle = 'rgba(12,10,38,.8)'; d.fillRect(0, 0, W, ALTO); d.globalCompositeOperation = 'destination-out';
    for (const q of l) { if (q.c.fuera) continue; const x = q.x - X, y = q.y * K - Y, tu = q.c === this.sigue; const largo = tu ? 200 : 110, luz = d.createRadialGradient(x, y, 6, x, y, largo); luz.addColorStop(0, 'rgba(0,0,0,.95)'); luz.addColorStop(0.55, 'rgba(0,0,0,.6)'); luz.addColorStop(1, 'rgba(0,0,0,0)'); d.fillStyle = luz; for (const abre of [0.46, 0.38, 0.3]) { d.globalAlpha = 0.55; d.beginPath(); d.moveTo(x, y); for (let u = -6; u <= 6; u++) d.lineTo(x + Math.cos(q.a + (u / 6) * abre) * largo, y + Math.sin(q.a + (u / 6) * abre) * largo * K); d.fill(); } d.globalAlpha = tu ? 0.6 : 0.4; d.drawImage(bola(tu ? 30 : 20, '#000000'), x - (tu ? 30 : 20), y - (tu ? 30 : 20)); d.globalAlpha = 1; }
    this.g.drawImage(n, X, Y, W, ALTO);
  }
  /** El circuito en pequeño, para la esquina. */
  mapa(w: number): HTMLCanvasElement { const p = this.k.p; let a = 1e9, b = 0, c = 1e9, d = 0; for (let i = 0; i < p.n; i++) { a = Math.min(a, p.x[i]); b = Math.max(b, p.x[i]); c = Math.min(c, p.y[i]); d = Math.max(d, p.y[i]); } const e = (w - 14) / Math.max(b - a, (d - c) * K * 1.35), [im, g] = lienzo(w, (d - c) * K * e + 14); this.enMapa = (x, y) => [(x - a) * e + 7, (y - c) * K * e + 7]; for (const [l, q] of [[7, 'rgba(20,12,18,.75)'], [3.4, '#f4efe2']] as const) { g.lineWidth = l; g.strokeStyle = q; g.lineJoin = 'round'; g.beginPath(); for (let i = 0; i < p.n; i += 3) { const [x, y] = this.enMapa(p.x[i], p.y[i]); i ? g.lineTo(x, y) : g.moveTo(x, y); } g.closePath(); g.stroke(); } const [x, y] = this.enMapa(p.x[0], p.y[0]); g.fillStyle = '#1f1a20'; g.fillRect(x - 1.5, y - 4, 3, 8); return im; }
  enMapa: (x: number, y: number) => [number, number] = () => [0, 0];
}
