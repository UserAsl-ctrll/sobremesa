/** Una carrera: cómo se mueven los coches, quién va primero y qué hacen los rivales. Avanza de 1/60 en 1/60 y no sabe nada de pantallas. */
import { CADA, circuito, coche, RIVALES, SUELOS, type Forma, type Pieza, type Prueba, type Sorpresa, type Suelo } from './datos.ts';
import { ANCHO, azar, giro, hazPista, lado, MURO, PASO, punto, trozo, type Pista } from './pista.ts';
export const T = 1 / 60, SALIDA = 3.2;
export type Mando = { giro: number; freno: boolean; nitro: boolean };
export type Auto = {
  id: string; nombre: string; forma: Forma; color: string; tu: boolean; genio: 'limpio' | 'bruto' | 'loco'; mano: number; jurada: boolean;
  tope: number; empuje: number; agarre: number; peso: number; gasto: number;
  x: number; y: number; z: number; a: number; vx: number; vy: number; vz: number; w: number; ox: number; oy: number; oz: number; oa: number;
  i: number; hecho: number; vuelta: number; suelo: Suelo; lat: number; nitro: number; quema: boolean; derrapa: number; angulo: number; puntos: number; racha: number; rebufo: number; moja: number; empujon: number;
  puesto: number; fin: number; fuera: boolean; atasco: number; carril: number; despiste: number; mando: Mando; mejor: number; ultima: number; desde: number; golpes: number; conos: number; aire: number; maxAire: number;
};
export type Suceso =
  | { t: 'cuenta'; n: number } | { t: 'golpe'; a: Auto; b?: Auto; f: number; x: number; y: number } | { t: 'cono'; k: number; a: Auto } | { t: 'lata'; k: number; a: Auto } | { t: 'salta' | 'cae' | 'charco' | 'impulso' | 'fuera' | 'grua' | 'meta' | 'buena'; a: Auto }
  | { t: 'vuelta'; a: Auto; s: number; record: boolean } | { t: 'puesto'; a: Auto; de: number } | { t: 'gallina'; x: number; y: number; a: Auto } | { t: 'derrape'; a: Auto; p: number } | { t: 'fin' };
export type Suelta = { x: number; y: number; z: number; vx: number; vy: number; vz: number; a: number; tocado: boolean };
export type Gallina = { x: number; y: number; a: number; corre: number; susto: number };
export type Tuyo = { forma: Forma; color: string; piezas: Record<Pieza, number> };
export type Opciones = { prueba: Prueba; tuyo: Tuyo | null; nivel: number; semilla: number; juradas?: Record<string, number>; suave?: boolean; /** Cuánto ayuda el volante, de 0 a 1. */ ayuda?: number };

export class Carrera {
  p: Pista; autos: Auto[] = []; t = -SALIDA; acabada = false; orden: Auto[] = []; sucesos: Suceso[] = []; conos: Suelta[]; latas: { x: number; y: number; vuelve: number }[]; gallinas: Gallina[] = []; tu: Auto | null; sale = CADA + 6; prueba: Prueba; o: Opciones; talla = 1; r: () => number; pronto = -9;
  constructor(o: Opciones) {
    this.o = o; const q = (this.prueba = o.prueba), hay = (s: Sorpresa) => q.sorpresas.includes(s); this.r = azar(o.semilla); const p = (this.p = hazPista(circuito(q.circuito), hay('reves'))); this.talla = hay('gigantes') ? 1.5 : hay('enanos') ? 0.65 : 1;
    const solo = q.tipo === 'crono' || q.tipo === 'derrape', gente = solo ? [] : [...RIVALES].sort(() => this.r() - 0.5);
    const pon = (k: number, d: Partial<Auto> & Tuyo & { id: string; nombre: string }): Auto => {
      const f = coche(d.forma), i = (p.n - 5 - k * 5) % p.n, [x, y] = punto(p, i, k % 2 ? 22 : -22), z = d.piezas;
      return { tu: false, genio: 'limpio', mano: 1, jurada: false, ...d, tope: f.tope * (1 + z.motor * 0.022), empuje: f.empuje * (1 + z.motor * 0.05), agarre: f.agarre * (1 + z.ruedas * 0.07), peso: f.peso * (hay('gigantes') ? 2 : 1), gasto: 1 - z.nitro * 0.14,
        x, y, z: 0, a: p.a[i], vx: 0, vy: 0, vz: 0, w: 0, ox: x, oy: y, oz: 0, oa: p.a[i], i, hecho: i - p.n, vuelta: 0, suelo: p.suelo[i], lat: 0, nitro: 40, quema: false, derrapa: 0, angulo: 0, puntos: 0, racha: 0, rebufo: 0, moja: 0, empujon: 0, puesto: k + 1, fin: 0, fuera: false, atasco: 0, carril: 0, despiste: 0, mando: { giro: 0, freno: false, nitro: false }, mejor: 0, ultima: 0, desde: 0, golpes: 0, conos: 0, aire: 0, maxAire: 0 };
    };
    const nada = { motor: 0, ruedas: 0, nitro: 0 }; gente.forEach((g, k) => this.autos.push(pon(k + (o.tuyo && k >= 3 ? 1 : 0), { ...g, forma: g.coche, piezas: nada, jurada: (o.juradas?.[g.id] ?? 0) >= 2 })));
    this.tu = o.tuyo ? pon(solo ? 0 : 3, { ...o.tuyo, id: 'tu', nombre: 'Tú', tu: true }) : null; if (this.tu) this.autos.push(this.tu);
    // Los rivales llevan coches parecidos entre sí: manda la mano de cada cual y el nivel de la copa.
    for (const c of this.autos) if (!c.tu) { c.tope = 272 * o.nivel * (0.65 + c.mano * 0.35); c.empuje = 0.9 + o.nivel * 0.12; c.agarre = 0.95 + o.nivel * 0.1; }
    this.orden = [...this.autos].sort((a, b) => a.puesto - b.puesto);
    this.conos = p.conos.map(({ i, lado: l }) => { const [x, y] = punto(p, i, l); return { x, y, z: 0, vx: 0, vy: 0, vz: 0, a: 0, tocado: false }; }); this.latas = p.latas.map(({ i, lado: l }) => { const [x, y] = punto(p, i, l); return { x, y, vuelve: 0 }; });
    if (hay('gallinas')) for (let k = 0; k < 16; k++) { const i = Math.floor(((k + 0.5) / 16) * p.n), [x, y] = punto(p, i, (this.r() - 0.5) * 150); this.gallinas.push({ x, y, a: this.r() * 6, corre: 0, susto: 0 }); }
  }
  hay(s: Sorpresa): boolean { return this.prueba.sorpresas.includes(s); }
  get enPista(): Auto[] { return this.autos.filter((c) => !c.fuera); }

  paso(m: Mando): void {
    const antes = this.t; this.t += T; for (const c of this.autos) { c.ox = c.x; c.oy = c.y; c.oz = c.z; c.oa = c.a; }
    if (this.t < 0) { if (Math.ceil(-antes) !== Math.ceil(-this.t) && this.t > -3.01) this.sucesos.push({ t: 'cuenta', n: Math.ceil(-this.t) }); if (m.nitro && this.pronto < -5) this.pronto = this.t; if (!m.nitro) this.pronto = -9; return; }
    if (antes < 0) { this.sucesos.push({ t: 'cuenta', n: 0 }); for (const c of this.autos) { const bien = c.tu ? this.pronto > -0.75 : this.r() < 0.3; if (bien) { c.vx += Math.cos(c.a) * 110; c.vy += Math.sin(c.a) * 110; if (c.tu) this.sucesos.push({ t: 'buena', a: c }); } } }
    for (const c of this.autos) { if (c.fuera) { c.vx *= 0.94; c.vy *= 0.94; c.x += c.vx * T; c.y += c.vy * T; continue; } c.mando = c.tu && !c.fin && !this.acabada ? this.ayuda(c, m) : this.piensa(c); this.mueve(c); }
    this.choca(); this.cosas(); this.ordena();
    if (this.prueba.tipo === 'fuera' && !this.acabada && this.t > this.sale) { this.sale = this.t + CADA; const u = this.orden.filter((c) => !c.fuera).at(-1)!; u.fuera = true; u.fin = this.t; this.sucesos.push({ t: 'fuera', a: u }); if (u.tu || this.enPista.length < 2) this.acaba(); }
  }
  acaba(): void { if (this.acabada) return; this.acabada = true; this.ordena(); this.sucesos.push({ t: 'fin' }); }

  mueve(c: Auto): void {
    const p = this.p, m = c.mando, aire = c.z > 0.5, ux = Math.cos(c.a), uy = Math.sin(c.a); let f = c.vx * ux + c.vy * uy, l = -c.vx * uy + c.vy * ux; const v = Math.hypot(f, l), fuera = Math.abs(c.lat) > ANCHO; c.suelo = fuera ? 'hierba' : p.suelo[c.i]; const s = SUELOS[c.suelo];
    // El nitro solo quema si queda; pide un mínimo para arrancar.
    c.quema = m.nitro && c.nitro > (c.quema ? 0 : 6) && !aire; if (c.quema) c.nitro = Math.max(0, c.nitro - 34 * c.gasto * T); if (this.hay('nitro')) c.nitro = Math.min(100, c.nitro + 13 * T);
    const tope = c.tope * (1 - s.frena * (fuera && c.quema ? 0.5 : 1)) * (c.quema ? 1.3 : 1) * (1 + c.rebufo * 0.07) + (c.empujon > 0 ? 38 : 0); c.empujon = Math.max(0, c.empujon - T);
    if (!aire) {
      f += f < tope ? 250 * c.empuje * (c.quema ? 1.9 : 1) * (1 - (f / tope) ** 2 * 0.86) * T : (tope - f) * 1.6 * T; if (m.freno) f -= Math.min(f, (70 + f * 0.28) * T);
      let g = s.agarre * c.agarre * (this.hay('lluvia') ? 0.68 : 1) * (this.o.suave && c.tu ? 1.12 : 1); if (m.freno) g *= 0.34; if (c.moja > 0) { g *= 0.25; c.moja -= T; }
      const q = l * Math.min(1, g * T); l -= q; if (f > 0 && f < tope) f += Math.abs(q) * 0.24;
      const w = m.giro * 2.75 * Math.min(1, f / 85) * (1 - 0.2 * Math.min(1, v / 330)) * (m.freno ? 1.42 : 1) * (m.giro * l < 0 ? Math.max(0.15, 1 - Math.max(0, Math.abs(l) / Math.max(60, v) - 0.6) * 2.6) : 1); c.w += (w - c.w) * Math.min(1, (c.tu ? 9 : 11) * T);
    } else c.w *= 0.995;
    c.a += c.w * T; const bx = Math.cos(c.a), by = Math.sin(c.a); if (!aire) { c.vx = ux * f - uy * l; c.vy = uy * f + ux * l; } c.x += c.vx * T; c.y += c.vy * T;
    if (c.z > 0 || c.vz > 0) { c.z += c.vz * T; c.vz -= 330 * T; c.aire += T; if (c.z <= 0) { c.z = 0; c.vz = 0; c.maxAire = Math.max(c.maxAire, c.aire); c.nitro = Math.min(100, c.nitro + c.aire * 16); c.aire = 0; this.sucesos.push({ t: 'cae', a: c }); } }
    // El derrape: cuanto más de lado y más rápido, más carga. Si se sale recto, empuja.
    const de = (-c.vx * by + c.vy * bx), ang = v > 100 && !aire ? Math.atan2(Math.abs(de), Math.max(1, c.vx * bx + c.vy * by)) : 0; c.angulo = ang;
    if (ang > 0.2 && !fuera) { c.derrapa += T; const k = Math.min(1, ang / 0.55) * Math.min(1.2, v / 240); c.racha += k * 100 * T; c.nitro = Math.min(100, c.nitro + k * 26 * T); }
    else if (c.derrapa > 0 && ang < 0.1) { if (c.derrapa > 0.55 && !aire) { c.empujon = Math.min(0.9, c.derrapa * 0.6); const e = Math.min(42, 14 + c.derrapa * 18); c.vx += bx * e; c.vy += by * e; this.sucesos.push({ t: 'impulso', a: c }); } if (c.racha > 25) { const g = Math.round(c.racha * (1 + Math.min(1.5, c.derrapa * 0.35))); c.puntos += g; this.sucesos.push({ t: 'derrape', a: c, p: g }); } c.racha = 0; c.derrapa = 0; }
    // Dónde está: el trozo, cuánto lleva y si ha cruzado la meta.
    const j = trozo(p, c.x, c.y, c.i); let d = j - c.i; if (d > p.n / 2) d -= p.n; if (d < -p.n / 2) d += p.n; c.i = j; c.hecho += d; c.lat = lado(p, c.x, c.y, j);
    for (const i of p.rampas) if (d > 0 && ((j - i + p.n) % p.n) < d && c.z <= 0 && Math.abs(c.lat) < 40 && v > 120) { c.vz = Math.min(150, v * 0.46); c.z = 0.6; this.sucesos.push({ t: 'salta', a: c }); }
    for (const q of p.charcos) if (((j - q.i + p.n + 3) % p.n) < 6 && Math.abs(c.lat - q.lado) < 26 && c.z <= 0 && c.moja <= 0) { c.moja = 0.55; if (v > 80) this.sucesos.push({ t: 'charco', a: c }); }
    // El muro devuelve el coche a la pista y le quita algo de velocidad, nunca toda.
    const lim = MURO - 9 * this.talla; if (Math.abs(c.lat) > lim) { const nx = -Math.sin(p.a[j]) * Math.sign(c.lat), ny = Math.cos(p.a[j]) * Math.sign(c.lat), e = Math.abs(c.lat) - lim, vn = c.vx * nx + c.vy * ny; c.x -= nx * e; c.y -= ny * e; if (vn > 0) { c.vx -= nx * vn * 1.35; c.vy -= ny * vn * 1.35; const k = 1 - Math.min(0.3, vn / 700); c.vx *= k; c.vy *= k; const recto = giro(p.a[j] - c.a); if (Math.abs(recto) < 1.9) c.a += recto * Math.min(0.22, vn / 500); if (vn > 35) this.sucesos.push({ t: 'golpe', a: c, f: vn, x: c.x + nx * 10, y: c.y + ny * 10 }); } }
    // Si se queda mirando a la pared, la grúa lo pone en su sitio.
    const alReves = Math.cos(giro(p.a[j] - c.a)) < -0.3; c.atasco = this.t > 2 && (v < 26 || (alReves && v < 150)) ? c.atasco + T : 0; if (c.atasco > (alReves ? 2.2 : 1.3)) { const [x, y] = punto(p, j, Math.max(-25, Math.min(25, c.lat))); Object.assign(c, { x, y, ox: x, oy: y, a: p.a[j], oa: p.a[j], vx: Math.cos(p.a[j]) * 90, vy: Math.sin(p.a[j]) * 90, w: 0, atasco: 0 }); this.sucesos.push({ t: 'grua', a: c }); }
    const vuelta = Math.floor(c.hecho / p.n); if (vuelta > c.vuelta || (c.vuelta === 0 && c.hecho >= 0 && c.desde === 0)) { if (c.hecho >= p.n * Math.max(1, c.vuelta + 1)) { c.vuelta++; const s2 = this.t - c.desde, record = !c.mejor || s2 < c.mejor; c.ultima = s2; if (record) c.mejor = s2; c.desde = this.t; this.sucesos.push({ t: 'vuelta', a: c, s: s2, record }); if (this.prueba.tipo !== 'fuera' && c.vuelta >= this.prueba.vueltas && !c.fin) { c.fin = this.t; this.sucesos.push({ t: 'meta', a: c }); if (c.tu || !this.tu) this.acaba(); } } }
  }

  choca(): void {
    const l = this.enPista, r = 10.5 * this.talla;
    for (const c of l) c.rebufo = Math.max(0, c.rebufo - T * 2);
    for (let i = 0; i < l.length; i++) for (let j = 0; j < l.length; j++) {
      if (i === j) continue; const a = l[i], b = l[j], dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy) || 1;
      if (d < 130 && d > 26 && (dx * Math.cos(a.a) + dy * Math.sin(a.a)) / d > 0.95 && Math.cos(a.a - b.a) > 0.9 && Math.hypot(a.vx, a.vy) > 150) { a.rebufo = Math.min(1, a.rebufo + T * 4); a.nitro = Math.min(100, a.nitro + 7 * T); }
      if (j < i || Math.abs(a.z - b.z) > 11) continue;
      // Dos círculos por coche, delante y detrás.
      for (const sa of [6, -6]) for (const sb of [6, -6]) { const ax = a.x + Math.cos(a.a) * sa * this.talla, ay = a.y + Math.sin(a.a) * sa * this.talla, bx = b.x + Math.cos(b.a) * sb * this.talla, by = b.y + Math.sin(b.a) * sb * this.talla, ex = bx - ax, ey = by - ay, e = Math.hypot(ex, ey) || 1, mete = r * 1.7 - e; if (mete <= 0) continue;
        const nx = ex / e, ny = ey / e, pt = a.peso + b.peso; a.x -= nx * mete * (b.peso / pt); a.y -= ny * mete * (b.peso / pt); b.x += nx * mete * (a.peso / pt); b.y += ny * mete * (a.peso / pt);
        const vr = (a.vx - b.vx) * nx + (a.vy - b.vy) * ny; if (vr <= 0) continue; const k = vr * (this.hay('enanos') ? 1.9 : 1.45); a.vx -= nx * k * (b.peso / pt); a.vy -= ny * k * (b.peso / pt); b.vx += nx * k * (a.peso / pt); b.vy += ny * k * (a.peso / pt);
        if (vr > 32) { const tu = a.tu ? a : b.tu ? b : null; if (tu && vr > 60) tu.golpes++; b.w += (sb > 0 ? 1 : -1) * (Math.cos(b.a) * ny - Math.sin(b.a) * nx) * Math.min(2.2, vr / 80); this.sucesos.push({ t: 'golpe', a, b, f: vr, x: (ax + bx) / 2, y: (ay + by) / 2 }); } }
    }
  }
  cosas(): void {
    const p = this.p; this.conos.forEach((k, n) => { if (!k.tocado) { for (const c of this.enPista) if (Math.abs(c.x - k.x) < 15 && Math.abs(c.y - k.y) < 15 && c.z < 10 && Math.hypot(c.x - k.x, c.y - k.y) < 14 * this.talla) { k.tocado = true; const v = Math.hypot(c.vx, c.vy); k.vx = c.vx * 1.1 + (this.r() - 0.5) * 90; k.vy = c.vy * 1.1 + (this.r() - 0.5) * 90; k.vz = 60 + v * 0.35; c.vx *= 0.985; c.vy *= 0.985; c.conos++; this.sucesos.push({ t: 'cono', k: n, a: c }); break; } } else if (k.z > 0 || k.vz > 0 || Math.abs(k.vx) + Math.abs(k.vy) > 4) { k.x += k.vx * T; k.y += k.vy * T; k.z += k.vz * T; k.vz -= 330 * T; k.a += 9 * T; if (k.z < 0) { k.z = 0; k.vz = k.vz < -60 ? -k.vz * 0.4 : 0; k.vx *= 0.6; k.vy *= 0.6; } } });
    this.latas.forEach((q, n) => { if (q.vuelve > this.t) return; for (const c of this.enPista) if (c.z < 14 && Math.hypot(c.x - q.x, c.y - q.y) < 19 * Math.max(1, this.talla)) { q.vuelve = this.t + 9; c.nitro = Math.min(100, c.nitro + 14); this.sucesos.push({ t: 'lata', k: n, a: c }); break; } });
    for (const g of this.gallinas) { g.susto = Math.max(0, g.susto - T); g.corre -= T; if (g.corre < -1.2) { g.corre = 0.5 + this.r() * 1.4; const i = this.lejos(g.x, g.y); const l = lado(p, g.x, g.y, i); g.a = p.a[i] + (l > 0 ? -1 : 1) * (Math.PI / 2) + (this.r() - 0.5); } const v = g.susto > 0 ? 120 : g.corre > 0 ? 26 : 0; g.x += Math.cos(g.a) * v * T; g.y += Math.sin(g.a) * v * T;
      for (const c of this.enPista) if (g.susto < 0.6 && c.z < 8 && Math.hypot(c.x - g.x, c.y - g.y) < 17 * this.talla) { g.susto = 1.4; g.a = Math.atan2(g.y - c.y, g.x - c.x); c.vx *= 0.93; c.vy *= 0.93; this.sucesos.push({ t: 'gallina', x: g.x, y: g.y, a: c }); } }
  }
  private lejos(x: number, y: number): number { let m = 0, d = Infinity; for (let i = 0; i < this.p.n; i += 3) { const q = (this.p.x[i] - x) ** 2 + (this.p.y[i] - y) ** 2; if (q < d) { d = q; m = i; } } return m; }
  ordena(): void {
    const v = (c: Auto) => (c.fuera ? -1e6 + c.fin : c.fin ? 1e6 - c.fin : c.hecho + ((this.p.x[c.i] - c.x) * -Math.cos(this.p.a[c.i]) + (this.p.y[c.i] - c.y) * -Math.sin(this.p.a[c.i])) / PASO / 2); this.orden = [...this.autos].sort((a, b) => v(b) - v(a));
    this.orden.forEach((c, k) => { if (c.puesto !== k + 1) { const de = c.puesto; c.puesto = k + 1; if (this.t > 1) this.sucesos.push({ t: 'puesto', a: c, de }); } });
  }

  /** El volante ayuda: suelto, sigue la pista por donde vas; y no deja que un toque de más acabe en trompo. Con el dedo puesto a favor de la curva manda el dedo. */
  ayuda(c: Auto, m: Mando): Mando {
    const h = this.o.ayuda ?? 0.8; if (!h || c.z > 0.5) return { ...m }; const p = this.p, v = Math.hypot(c.vx, c.vy), j = (c.i + Math.round((26 + v * 0.24) / PASO)) % p.n, [x, y] = punto(p, j, Math.max(-ANCHO + 16, Math.min(ANCHO - 16, c.lat * 0.55 + p.linea[j] * 0.4))), e = giro(Math.atan2(y - c.y, x - c.x) - c.a - c.w * 0.1);
    let g = m.giro; if (Math.abs(g) < 0.1) g = Math.max(-1, Math.min(1, e * 2.6)) * 0.72 * h; else if (g * e < 0) g *= Math.max(0.1, 1 - Math.max(0, Math.abs(e) - 0.16) * 2.6 * h); return { ...m, giro: g };
  }

  /** Lo que hace quien conduce solo: mira adelante por la trazada, se aparta de quien estorba y quema el nitro en las rectas. */
  piensa(c: Auto): Mando {
    const p = this.p, v = Math.hypot(c.vx, c.vy), en = (i: number) => (i + p.n) % p.n, tu = this.tu; let quiere = 0;
    if (c.despiste > 0) c.despiste -= T; else if (this.r() < (c.genio === 'loco' ? 0.0022 : 0.0005)) c.despiste = 0.3 + this.r() * 0.4;
    for (const b of this.enPista) { if (b === c) continue; const dx = b.x - c.x, dy = b.y - c.y, de = dx * Math.cos(c.a) + dy * Math.sin(c.a), al = -dx * Math.sin(c.a) + dy * Math.cos(c.a); if (de > -14 && de < 75 && Math.abs(al) < 24 * this.talla) { const embiste = b.tu && (c.genio === 'bruto' || c.jurada) && this.t > 6 && de < 40; quiere += embiste ? Math.sign(al) * (c.jurada ? 30 : 16) : al > 0 ? -24 : 24; } }
    c.carril += (Math.max(-34, Math.min(34, quiere)) - c.carril) * T * 2.4;
    const k = Math.round((34 + v * 0.3) / PASO), j = en(c.i + k), [x, y] = punto(p, j, Math.max(-ANCHO + 12, Math.min(ANCHO - 12, p.linea[j] + c.carril + (c.despiste > 0 ? 46 : 0)))), rumbo = Math.atan2(c.vy, c.vx), e = giro(Math.atan2(y - c.y, x - c.x) - (v > 60 ? c.a * 0.55 + (c.a + giro(rumbo - c.a)) * 0.45 : c.a));
    let cur = 0; for (let q = 4; q < 34; q += 3) cur = Math.max(cur, Math.abs(p.curva[en(c.i + q)])); const curA = Math.abs(p.curva[en(c.i + 5)]);
    const freno = curA > 0.0068 && v > 195 && Math.abs(e) > 0.24 && c.angulo < 0.7;
    // Goma: quien va muy por delante de ti se relaja un poco; quien va muy por detrás aprieta un poco.
    if (tu && !c.tu) { const d = (c.hecho - tu.hecho) / 45, base = 272 * this.o.nivel * (0.65 + c.mano * 0.35); c.tope = base * (1 - Math.max(-0.05, Math.min(this.o.suave ? 0.3 : 0.13, d * (this.o.suave ? 0.085 : 0.05)))) * (c.fin ? 0.7 : 1); }
    return { giro: Math.max(-1, Math.min(1, e * 3.1)), freno, nitro: cur < 0.0035 && c.nitro > (c.quema ? 2 : 45 + c.mano * 10) };
  }
}
