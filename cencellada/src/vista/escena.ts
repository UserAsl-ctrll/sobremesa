/** Monta el valle en 3D y lo dibuja. No decide nada del juego: recibe la partida y la enseña. */
import * as T from 'three';
import { entre01, fijo, mezcla, suave } from '../nucleo/azar.ts';
import { donde, type Bulto } from '../nucleo/carga.ts';
import type { Puerta } from '../nucleo/crono.ts';
import type { Coche, Mandos, Mejoras, Paso } from '../nucleo/fisica.ts';
import { altura, ANCHO, CLAVES, enLago, LADO, N, PASO, placa, SITIOS, type Mundo } from '../nucleo/mundo.ts';
import type { Caido, Clima } from '../nucleo/partida.ts';
import { Forja } from './forja.ts';
import { interior, type Cuarto, type Interior } from './interiores.ts';
import { banderin, BULTOS, edificio, farosDetras, FAROLA, figura, furgoneta, PINO, POSTE, SECO } from './modelos.ts';
import { conMapa, final, LUCES, matFinal, material, nieve, u } from './sombreador.ts';

export type Camara = 'sigue' | 'caja' | 'paseo';
const hex = (c: number) => new T.Color().setHex(c, T.LinearSRGBColorSpace);
const CIELOS: [number, number, number, number][] = [ // hora, niebla, sol, ambiente
  [420, 0x3a4356, 0x3a3340, 0x4a5468], [500, 0xa9a9b8, 0x8a7060, 0x6a7488], [660, 0xc3cfd8, 0x857f70, 0x7c8a98], [900, 0xbcc8d2, 0x857a66, 0x7a8896], [1030, 0xa08a92, 0x9a5a3a, 0x645f74], [1130, 0x3c4058, 0x2a2028, 0x3a4058], [1210, 0x0f151f, 0x10141c, 0x1c2536], [1860, 0x0d121b, 0x10141c, 0x1a2333], [1960, 0x3a4356, 0x3a3340, 0x4a5468],
];

export class Escena {
  private r: T.WebGLRenderer; private s = new T.Scene(); private cam = new T.PerspectiveCamera(60, 1, 0.15, 320); private foto = new T.WebGLRenderTarget(8, 8, { minFilter: T.NearestFilter, magFilter: T.NearestFilter });
  private post = new T.Scene(); private postCam = new T.OrthographicCamera(-1, 1, 1, -1, 0, 1); private m: Mundo;
  readonly furgo = furgoneta(); private bultos = new Map<number, T.Mesh>(); private caidas = new Map<number, T.Mesh>();
  private trozos: { o: T.Object3D; x: number; z: number; r: number }[] = []; private aspas: T.Object3D | null = null; private farolas: T.Vector3[] = [];
  private carteles!: { lienzo: CanvasRenderingContext2D; t: T.CanvasTexture };
  private dentro: Interior | null = null; private cuartos = new Map<Cuarto, Interior>();
  camara: Camara = 'paseo'; private mira = new T.Vector3(); private giroCam = 0; private salta = true; private t = 0; private golpeCam = 0;
  private figura = figura(); private detras = farosDetras(); private puertas: T.Mesh[] = [];
  private huella: { g: T.BufferGeometry; i: number; ux: number; uz: number }; private polvo: { x: number; y: number; z: number; vx: number; vy: number; vz: number; v: number }[] = []; private polvoM: T.InstancedMesh; private pi = 0;
  escarcha = 0; parpado = 0; negro = 0; apagon = 0;

  constructor(private lienzo: HTMLCanvasElement, m: Mundo) {
    this.m = m;
    this.r = new T.WebGLRenderer({ canvas: lienzo, antialias: false, powerPreference: 'high-performance' });
    this.r.autoClear = true; this.r.outputColorSpace = T.LinearSRGBColorSpace;
    this.post.add(new T.Mesh(new T.PlaneGeometry(2, 2), matFinal)); final.uFoto.value = this.foto.texture;
    this.suelo(); this.vias(); this.arboles(); this.sitios(); this.senales();
    this.s.add(this.furgo.todo, nieve, this.figura, this.detras); this.figura.visible = this.detras.visible = false;
    const g = new T.BufferGeometry(), k = 260 * 12; g.setAttribute('position', new T.BufferAttribute(new Float32Array(k * 3), 3)); const no = new Float32Array(k * 3), ti = new Float32Array(k * 4); for (let i = 0; i < k; i++) { no[i * 3 + 1] = 1; ti.set([0.5, 0.56, 0.62, 0], i * 4); } g.setAttribute('normal', new T.BufferAttribute(no, 3)); g.setAttribute('tinte', new T.BufferAttribute(ti, 4));
    const h = new T.Mesh(g, material); h.frustumCulled = false; this.s.add(h); this.huella = { g, i: 0, ux: 1e9, uz: 0 };
    this.polvoM = new T.InstancedMesh(new Forja().caja(0.16, 0.16, 0.16, 0xe4ecf2).hace(), material, 48); this.polvoM.frustumCulled = false; this.s.add(this.polvoM);
    for (let i = 0; i < 48; i++) this.polvo.push({ x: 0, y: -99, z: 0, vx: 0, vy: 0, vz: 0, v: 0 });
  }

  private mete(o: T.Object3D, x: number, z: number, r: number) { this.trozos.push({ o, x, z, r }); this.s.add(o); }

  private suelo() {
    const Q = 16, a = this.m.alto, via = this.m.via;
    for (let cj = 0; cj < (N - 1) / Q; cj++) for (let ci = 0; ci < (N - 1) / Q; ci++) {
      const P = new Float32Array(Q * Q * 18), C = new Float32Array(Q * Q * 24); let p = 0, c = 0;
      const pone = (i: number, j: number) => { P[p++] = i * PASO - LADO / 2; P[p++] = a[j * N + i]; P[p++] = j * PASO - LADO / 2; };
      for (let j = cj * Q; j < cj * Q + Q; j++) for (let i = ci * Q; i < ci * Q + Q; i++) {
        const x = (i + 0.5) * PASO - LADO / 2, z = (j + 0.5) * PASO - LADO / 2, k = j * N + i, cae = Math.abs(a[k] - a[k + 1]) + Math.abs(a[k] - a[k + N]), roca = cae > 5.5 && via[k] > 12, lago = enLago(x, z), f = 0.95 + fijo(i, j, 4) * 0.07;
        pone(i, j); pone(i, j + 1); pone(i + 1, j); pone(i + 1, j); pone(i, j + 1); pone(i + 1, j + 1);
        const col = lago ? [0.5 * f, 0.66 * f, 0.76 * f] : roca ? [0.36 * f, 0.37 * f, 0.4 * f] : [0.84 * f, 0.89 * f, 0.94 * f];
        for (let v = 0; v < 6; v++) { C[c++] = col[0]; C[c++] = col[1]; C[c++] = col[2]; C[c++] = 0; }
      }
      const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(P, 3)); g.setAttribute('tinte', new T.BufferAttribute(C, 4)); g.computeVertexNormals();
      this.mete(new T.Mesh(g, material), (ci + 0.5) * Q * PASO - LADO / 2, (cj + 0.5) * Q * PASO - LADO / 2, 60);
    }
  }
  /** La nieve pisada: una cinta sobre el suelo, con roderas y placas de hielo que se ven si se mira. */
  private vias() {
    const CORTES = [-ANCHO, -2.6, -1.1, -0.5, 0.5, 1.1, 2.6, ANCHO], TONO = [1.12, 1, 0.8, 1.02, 0.8, 1, 1.12];
    for (const t of this.m.tramos) for (let d = 0; d < t.p.length - 1; d += 20) {
      const P: number[] = [], C: number[] = [], fin = Math.min(t.p.length - 1, d + 20);
      const pt = (i: number, w: number) => { const a = t.p[Math.max(0, i - 1)], b = t.p[Math.min(t.p.length - 1, i + 1)], l = Math.hypot(b.x - a.x, b.z - a.z) || 1, x = t.p[i].x + ((b.z - a.z) / l) * w, z = t.p[i].z - ((b.x - a.x) / l) * w; return [x, altura(this.m, x, z) + 0.05 - Math.abs(w) * 0.006, z]; };
      for (let i = d; i < fin; i++) for (let k = 0; k < CORTES.length - 1; k++) {
        const a = pt(i, CORTES[k]), b = pt(i, CORTES[k + 1]), c = pt(i + 1, CORTES[k]), e = pt(i + 1, CORTES[k + 1]); P.push(...a, ...c, ...b, ...b, ...c, ...e);
        const h = placa(t.p[i].x, t.p[i].z), f = TONO[k] * (0.96 + fijo(i, k, d) * 0.07) * (t.pista ? 1.12 : 1); for (let v = 0; v < 6; v++) C.push(mezcla(0.63, 0.38, h) * f, mezcla(0.67, 0.55, h) * f, mezcla(0.72, 0.68, h) * f, 0);
      }
      const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setAttribute('tinte', new T.Float32BufferAttribute(C, 4)); g.computeVertexNormals();
      const n = g.getAttribute('normal'); if (n.getY(0) < 0) for (let i = 0; i < n.count; i++) n.setXYZ(i, -n.getX(i), -n.getY(i), -n.getZ(i));
      const o = new T.Mesh(g, viaMat), q = t.p[(d + fin) >> 1]; this.mete(o, q.x, q.z, 45);
    }
  }
  private arboles() {
    const L = 8, lado = LADO / L, grupos = new Map<string, typeof this.m.arboles>(), mt = new T.Matrix4(), q = new T.Quaternion(), e = new T.Euler();
    for (const a of this.m.arboles) { if (a.tipo === 2) continue; const k = `${Math.floor((a.x + LADO / 2) / lado)},${Math.floor((a.z + LADO / 2) / lado)},${a.tipo}`; grupos.has(k) ? grupos.get(k)!.push(a) : grupos.set(k, [a]); }
    for (const [k, g] of grupos) {
      const [i, j, tipo] = k.split(',').map(Number), im = new T.InstancedMesh(tipo ? SECO : PINO, material, g.length);
      g.forEach((a, n) => { const s = tipo ? a.alto * 0.7 : a.alto; im.setMatrixAt(n, mt.compose(new T.Vector3(a.x, a.y - 0.15, a.z), q.setFromEuler(e.set((fijo(n, i, 3) - 0.5) * 0.12, a.x * 9, (fijo(n, j, 4) - 0.5) * 0.12)), new T.Vector3(s, s, s))); });
      im.computeBoundingSphere(); this.mete(im, (i + 0.5) * lado - LADO / 2, (j + 0.5) * lado - LADO / 2, 116);
    }
    for (let i = 0; i < this.m.postes.length; i += 24) { const g = this.m.postes.slice(i, i + 24), im = new T.InstancedMesh(POSTE, material, g.length); g.forEach((p, n) => im.setMatrixAt(n, mt.makeTranslation(p.x, p.y, p.z))); im.computeBoundingSphere(); const b = im.boundingSphere!; this.mete(im, b.center.x, b.center.z, b.radius); }
  }
  private sitios() {
    for (const k of CLAVES) {
      const e = this.m.edificios[k], g = edificio(k); g.position.set(e.x, e.y - 0.1, e.z); g.rotation.y = e.giro; this.mete(g, e.x, e.z, 24);
      const a = g.getObjectByName('aspas'); if (a) this.aspas = a;
      if (k === 'bunker') continue;
      const s = Math.sin(e.giro), c = Math.cos(e.giro), x = e.x + c * 6.5 + s * 5, z = e.z - s * 6.5 + c * 5, f = new T.Mesh(FAROLA, material); f.position.set(x, altura(this.m, x, z), z); f.rotation.y = e.giro; this.mete(f, x, z, 6);
      this.farolas.push(new T.Vector3(x + s * 0.85, f.position.y + 4.3, z + c * 0.85));
    }
  }
  private senales() {
    const l = document.createElement('canvas'); l.width = 1024; l.height = 1024; const c = l.getContext('2d')!, t = new T.CanvasTexture(l); t.magFilter = T.NearestFilter; t.generateMipmaps = false; t.minFilter = T.LinearFilter; this.carteles = { lienzo: c, t };
    const mat = conMapa(t), palo = new Forja().caja(0.12, 2.2, 0.12, 0x6d7276, { x: 1.1, y: 1.1 }).caja(0.12, 2.2, 0.12, 0x6d7276, { x: -1.1, y: 1.1 }).caja(3.3, 1.34, 0.05, 0x44494e, { y: 2.7, z: -0.05 }).caja(3.3, 0.12, 0.16, 0xe4ecf2, { y: 3.42 }).hace();
    this.m.senales.forEach((s, i) => {
      this.rotula(i, s.textos);
      const g = new T.PlaneGeometry(3.2, 1.25), uv = g.getAttribute('uv'), cx = i % 4, cy = Math.floor(i / 4); for (let k = 0; k < 4; k++) uv.setXY(k, (cx + uv.getX(k)) / 4, 1 - (cy + 1 - uv.getY(k)) * (100 / 1024));
      g.setAttribute('tinte', new T.BufferAttribute(new Float32Array(16).fill(1), 4));
      const o = new T.Group(), p = new T.Mesh(g, mat); p.position.y = 2.7; o.add(p, new T.Mesh(palo, material)); o.position.set(s.x, s.y, s.z); o.rotation.y = s.giro; this.mete(o, s.x, s.z, 5);
    });
  }
  private rotula(i: number, textos: string[]) {
    const c = this.carteles.lienzo, x = (i % 4) * 256, y = Math.floor(i / 4) * 100;
    c.fillStyle = '#e9e4cf'; c.fillRect(x, y, 256, 100); c.fillStyle = '#7d2f22'; c.fillRect(x + 5, y + 5, 246, 90); c.fillStyle = '#f4efdc'; c.textAlign = 'center'; c.textBaseline = 'middle';
    textos.forEach((s, k) => { c.font = `900 ${textos.length > 1 ? 34 : 40}px Overpass`; c.fillText(s.toUpperCase().replace(/^(LA|EL) /, ''), x + 128, y + 53 + (k - (textos.length - 1) / 2) * 42, 236); });
    this.carteles.t.needsUpdate = true;
  }
  /** Cambia lo que pone el cartel más cercano a un punto, si la furgoneta no está ya encima, y a los dos minutos vuelve a poner lo de siempre. */
  cartelRaro(x: number, z: number, c: Coche, texto: string[]) { let i = 0, d = Infinity; this.m.senales.forEach((s, k) => { const e = Math.hypot(s.x - x, s.z - z); if (e < d && Math.hypot(s.x - c.x, s.z - c.z) > 16) { d = e; i = k; } }); this.rotula(i, texto); setTimeout(() => this.rotula(i, this.m.senales[i].textos), 120000); }

  entra(k: Cuarto | null) { if (k && !this.cuartos.has(k)) this.cuartos.set(k, interior(k)); this.dentro = k ? this.cuartos.get(k)! : null; }
  salto() { this.salta = true; }
  sacude(f: number) { this.golpeCam = Math.min(1, this.golpeCam + f * 0.14); }
  ponPuertas(p: Puerta[] | null) { this.puertas.forEach((o) => { this.s.remove(o); o.geometry.dispose(); }); this.puertas = (p ?? []).map((q, i) => { const o = banderin(i === p!.length - 1 ? 0xf4efdc : 0xe0632f, q.ancho); o.position.set(q.x, altura(this.m, q.x, q.z), q.z); o.rotation.y = q.giro; this.s.add(o); return o; }); }
  enciendePuertas(va: number) { this.puertas.forEach((o, i) => { o.visible = i >= va && i < va + 3; }); }
  ponFigura(x: number, z: number, giro: number) { this.figura.position.set(x, altura(this.m, x, z), z); this.figura.rotation.y = giro; this.figura.visible = true; }
  quitaFigura() { this.figura.visible = false; }
  lejosFigura = (x: number, z: number) => (this.figura.visible ? Math.hypot(this.figura.position.x - x, this.figura.position.z - z) : Infinity);
  ponDetras(p: { x: number; z: number; giro: number } | null) { this.detras.visible = !!p; if (p) { this.detras.position.set(p.x, altura(this.m, p.x, p.z), p.z); this.detras.rotation.y = p.giro; } }

  tamano() {
    const w = this.lienzo.clientWidth, h = this.lienzo.clientHeight; if (!w || !h) return;
    const k = Math.min(1, 270 / Math.min(w, h)), rw = Math.max(2, Math.round(w * k)), rh = Math.max(2, Math.round(h * k));
    this.r.setPixelRatio(1); this.r.setSize(rw, rh, false); this.foto.setSize(rw, rh); u.uTam.value.set(rw, rh); this.cam.aspect = w / h; this.cam.updateProjectionMatrix();
  }

  /** La luz de esa hora con ese tiempo. */
  cielo(hora: number, c: Clima, faros: number, mej: Mejoras) {
    const h = hora < 420 ? hora + 1440 : hora; let i = 0; while (i < CIELOS.length - 2 && CIELOS[i + 1][0] <= h) i++;
    const a = CIELOS[i], b = CIELOS[i + 1], t = entre01((h - a[0]) / (b[0] - a[0])), noche = suave(1040, 1200, h) * (1 - suave(1870, 1960, h));
    u.uNiebla.value.copy(hex(a[1]).lerp(hex(b[1]), t)); u.uSolC.value.copy(hex(a[2]).lerp(hex(b[2]), t)).multiplyScalar(1 - c.niebla * 0.55); u.uAmb.value.copy(hex(a[3]).lerp(hex(b[3]), t));
    u.uSol.value.set(Math.cos((h - 480) / 230) * 0.7, 0.65, 0.35).normalize();
    this.ve = mezcla(235, 62, c.niebla) * mezcla(1, 0.72, noche) * (1 - c.nieve * 0.22); u.uDens.value = 2.25 / this.ve;
    u.uFaro.value = faros * Math.max(0.15, noche, c.niebla * 0.55) * (mej.faros ? 1.3 : 1); u.uFaroL.value = mej.faros ? 34 : 21;
    u.uVentana.value = (0.25 + 0.75 * Math.max(noche, suave(960, 1080, h))) * (this.apagon > 0 ? 0 : 1); this.noche = noche; this.nieva = c;
  }
  private ve = 200; private noche = 0; private nieva: Clima = { niebla: 0, nieve: 0, viento: 0 };

  coche(c: Coche, carga: Bulto[], mej: Mejoras, k: Mandos, paso: Paso | null, dt: number) {
    const m = this.m, f = this.furgo, s = Math.sin(c.giro), q = Math.cos(c.giro), yh = (a: number, b: number) => altura(m, c.x + s * a + q * b, c.z + q * a - s * b) + 0.05, d = (yh(0.95, 0.6) + yh(0.95, -0.6)) / 2, t = (yh(-0.95, 0.6) + yh(-0.95, -0.6)) / 2, iz = (yh(0.95, 0.6) + yh(-0.95, 0.6)) / 2, de = (yh(0.95, -0.6) + yh(-0.95, -0.6)) / 2;
    f.todo.position.set(c.x, (d + t) / 2, c.z); f.todo.rotation.set(-Math.atan2(d - t, 1.9), c.giro, Math.atan2(iz - de, 1.2), 'YXZ');
    const v = Math.abs(c.u), bache = Math.sin(this.t * 31) * Math.min(0.012, v * 0.0014), peso = carga.reduce((x, b) => x + b.kg, 0);
    f.caja.position.y = bache - peso * 0.00016; f.caja.rotation.set(-c.cabeceo, 0, c.ladeo * 1.25);
    f.ruedas.forEach((r, i) => { r.rotation.set(0, i < 2 ? c.volante : 0, 0, 'YXZ'); r.children[0].rotation.x = c.rueda; });
    f.laterales.visible = mej.laterales > 0; f.antiniebla.visible = mej.faros > 0; f.freno.visible = k.freno > 0.05 || k.mano;
    const hay = new Set<number>();
    for (const b of carga) {
      hay.add(b.id); let o = this.bultos.get(b.id); const p = donde(b);
      if (!o) { o = new T.Mesh(BULTOS[b.clase], material); o.position.set(p.x, p.y + 1.1, p.z); this.bultos.set(b.id, o); f.carga.add(o); }
      const baja = Math.max(p.y, o.position.y - dt * 5.5); o.position.set(p.x - b.suelta * 0.3, baja, p.z); o.rotation.set(0, (fijo(b.id, 1) - 0.5) * 0.12, b.suelta * 0.3 + (Math.abs(b.suelta) > 0.05 ? Math.sin(this.t * 24) * 0.012 : 0));
    }
    for (const [id, o] of this.bultos) if (!hay.has(id)) { f.carga.remove(o); this.bultos.delete(id); }
    // Los faros salen de la caja: cuando el culo pesa, alumbran más alto.
    const cab = -Math.atan2(d - t, 1.9) - c.cabeceo; u.uFaroP.value.set(c.x + s * 1.45, (d + t) / 2 + 0.95, c.z + q * 1.45); u.uFaroD.value.set(s * Math.cos(cab), -Math.sin(cab) - 0.05, q * Math.cos(cab)).normalize();
    if (Math.hypot(c.x - this.huella.ux, c.z - this.huella.uz) > 0.7) this.pisa(c, s, q);
    if (paso && (paso.patina > 0.15 || Math.abs(paso.deriva) > 0.16) && v + paso.patina > 1.2) for (let i = 0; i < 2; i++) { const p = this.polvo[this.pi = (this.pi + 1) % 48], l = i ? 0.6 : -0.6, a = Math.random; Object.assign(p, { x: c.x - s * 1.1 + q * l, y: t + 0.15, z: c.z - q * 1.1 - s * l, vx: -s * (1 + paso.patina * 3) + (a() - 0.5) * 2 + q * c.v * 0.6, vy: 1 + a() * 1.8, vz: -q * (1 + paso.patina * 3) + (a() - 0.5) * 2 - s * c.v * 0.6, v: 0.7 }); }
  }
  private pisa(c: Coche, s: number, q: number) {
    const h = this.huella, P = h.g.getAttribute('position') as T.BufferAttribute, x0 = h.ux, z0 = h.uz; h.ux = c.x; h.uz = c.z;
    if (Math.hypot(x0 - c.x, z0 - c.z) > 4) return;
    let k = h.i * 12;
    for (const l of [0.62, -0.62]) { const pt = (x: number, z: number, w: number) => { const a = x - s * 0.95 + q * (l + w), b = z - q * 0.95 - s * (l + w); P.setXYZ(k++, a, altura(this.m, a, b) + 0.075, b); }; pt(x0, z0, 0.09); pt(x0, z0, -0.09); pt(c.x, c.z, 0.09); pt(c.x, c.z, 0.09); pt(x0, z0, -0.09); pt(c.x, c.z, -0.09); }
    h.i = (h.i + 1) % 260; P.needsUpdate = true;
  }
  caidos(l: Caido[]) {
    const hay = new Set(l.map((c) => c.b.id));
    for (const c of l) if (!this.caidas.has(c.b.id)) { const o = new T.Mesh(BULTOS[c.b.clase], material); o.position.set(c.x, altura(this.m, c.x, c.z) + 0.2, c.z); o.rotation.set(0.35, c.b.id, 0.2); this.s.add(o); this.caidas.set(c.b.id, o); }
    for (const [id, o] of this.caidas) if (!hay.has(id)) { this.s.remove(o); this.caidas.delete(id); }
  }

  dibuja(dt: number) {
    this.t += dt; u.uT.value = this.t; this.golpeCam *= 1 - Math.min(1, dt * 5); this.apagon -= dt;
    final.uEscarcha.value = this.escarcha; final.uParpado.value = this.parpado; final.uNegro.value = this.negro; final.uGrano.value = 0.03 + this.noche * 0.03;
    if (this.dentro) return this.pintaDentro(this.dentro);
    const c = this.cam, p = this.furgo.todo.position, g = this.furgo.todo.rotation.y;
    if (this.salta) this.giroCam = g; else this.giroCam += Math.atan2(Math.sin(g - this.giroCam), Math.cos(g - this.giroCam)) * Math.min(1, dt * 3.4);
    let a = this.giroCam, lejos = 5.9, alto = 2.75, m = new T.Vector3(p.x + Math.sin(a) * 4.5, p.y + 1.15, p.z + Math.cos(a) * 4.5);
    if (this.camara === 'caja') { a = g + 0.5; lejos = 4.6; alto = 3.5; m = new T.Vector3(p.x - Math.sin(g) * 0.7, p.y + 0.85, p.z - Math.cos(g) * 0.7); } else if (this.camara === 'paseo') { a = g + 2.5 + Math.sin(this.t * 0.07) * 0.5; lejos = 7.6; alto = 1.7; m = new T.Vector3(p.x, p.y + 1.7, p.z); }
    const d = new T.Vector3(p.x - Math.sin(a) * lejos, 0, p.z - Math.cos(a) * lejos); d.y = Math.max(altura(this.m, d.x, d.z) + 1.1, p.y + alto);
    const k = this.salta ? 1 : Math.min(1, dt * (this.camara === 'sigue' ? 9 : 4)); this.salta = false;
    c.position.lerp(d, k); this.mira.lerp(m, k); c.position.y += (Math.random() - 0.5) * this.golpeCam * 0.5; c.fov = c.aspect > 1.5 ? 44 : 60; c.updateProjectionMatrix(); c.lookAt(this.mira);
    for (const t of this.trozos) t.o.visible = Math.hypot(t.x - c.position.x, t.z - c.position.z) < this.ve * 1.25 + t.r;
    if (this.aspas) this.aspas.rotation.z = this.t * 0.35;
    const cerca = this.farolas.map((f) => ({ f, d: f.distanceTo(p) })).sort((x, y) => x.d - y.d);
    for (let i = 0; i < LUCES; i++) { const f = cerca[i], on = f.d < 260 && u.uVentana.value > 0.3 && this.apagon <= 0; u.uLuzP.value[i].set(f.f.x, on ? f.f.y : -999, f.f.z, on ? 17 : 0.5); u.uLuzC.value[i].copy(hex(0xffa04a)).multiplyScalar(on ? u.uVentana.value : 0); }
    if (this.detras.visible) { const q = this.detras.position; u.uLuzP.value[4].set(q.x, q.y + 1.2, q.z, 36); u.uLuzC.value[4].setRGB(1, 0.92, 0.7); }
    const mt = new T.Matrix4();
    this.polvo.forEach((q, i) => { if (q.v > 0) { q.v -= dt; q.vy -= 7 * dt; q.x += q.vx * dt; q.y += q.vy * dt; q.z += q.vz * dt; } const s = Math.max(0, q.v) * 1.3; this.polvoM.setMatrixAt(i, mt.makeScale(s, s, s).setPosition(q.x, q.y, q.z)); }); this.polvoM.instanceMatrix.needsUpdate = true;
    const n = nieve.material as T.ShaderMaterial, w = this.nieva; (n.uniforms.uCae.value as T.Vector3).set(this.t * (0.5 + w.viento * 3.5), -this.t * (1.3 + w.nieve * 1.6), this.t * 0.7); n.uniforms.uCuanta.value = 0.14 + w.nieve * 0.86;
    this.r.setClearColor(u.uNiebla.value, 1); this.r.setRenderTarget(this.foto); this.r.render(this.s, c); this.triangulos = this.r.info.render.triangles; this.r.setRenderTarget(null); this.r.render(this.post, this.postCam);
  }
  /** Cuánto cuesta el último fotograma, para las pruebas. */
  get coste() { return { triangulos: this.triangulos }; }
  private triangulos = 0;
  private pintaDentro(d: Interior) {
    const c = this.cam, vida = Math.sin(this.t * 0.7) * 0.02, guarda = { dens: u.uDens.value, faro: u.uFaro.value };
    c.position.set(0.05 + Math.sin(this.t * 0.23) * 0.05, 1.75 + vida, 2.45); c.fov = c.aspect < 1.1 ? 72 : 58; c.updateProjectionMatrix(); c.lookAt(0, 1.18, -1.2); this.salta = true;
    u.uDens.value = 0.004; u.uFaro.value = 0; u.uSolC.value.setRGB(0, 0, 0); u.uAmb.value.copy(hex(d.amb)); u.uNiebla.value.setRGB(0.04, 0.04, 0.05);
    for (let i = 0; i < LUCES; i++) { const l = d.luces[i]; if (l) { u.uLuzP.value[i].set(l.x, l.y, l.z, l.r); u.uLuzC.value[i].copy(hex(l.c)).multiplyScalar(0.95 + Math.sin(this.t * (7 + i * 4)) * (l.y < 1.4 ? 0.09 : 0.012)); } else { u.uLuzP.value[i].set(0, -999, 0, 0.5); u.uLuzC.value[i].setRGB(0, 0, 0); } }
    if (d.cabeza) { d.cabeza.rotation.y = 0.12 + Math.sin(this.t * 0.31) * 0.16; d.cabeza.rotation.x = Math.sin(this.t * 0.9) * 0.03; }
    this.r.setClearColor(0x08090b, 1); this.r.setRenderTarget(this.foto); this.r.render(d.escena, c); this.r.setRenderTarget(null); this.r.render(this.post, this.postCam); u.uDens.value = guarda.dens; u.uFaro.value = guarda.faro;
  }
}
const viaMat = material.clone(); viaMat.uniforms = u as unknown as typeof viaMat.uniforms; viaMat.polygonOffset = true; viaMat.polygonOffsetFactor = -2; viaMat.polygonOffsetUnits = -2; viaMat.side = T.DoubleSide;
