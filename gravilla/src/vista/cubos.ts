/** Todo lo que se levanta del suelo está hecho de cubitos y se dibuja una vez, girado, a un cuadro de píxeles. Así un coche se ve bien desde 64 lados sin una sola imagen. */
export const K = 0.8, KZ = 0.72, VUELTAS = 64;
export type Cubos = { L: number; W: number; H: number; v: Uint8Array; pal: string[] };
export type Hoja = { im: HTMLCanvasElement; w: number; h: number; cx: number; cy: number; n: number };
export const lienzo = (w: number, h: number): [HTMLCanvasElement, CanvasRenderingContext2D] => { const c = document.createElement('canvas'); c.width = Math.max(1, Math.round(w)); c.height = Math.max(1, Math.round(h)); return [c, c.getContext('2d')!]; };
export const rgb = (s: string): [number, number, number] => { const n = parseInt(s.slice(1), 16); return [n >> 16, (n >> 8) & 255, n & 255]; };

export class Obra {
  c: Cubos; private n = new Map<string, number>();
  constructor(L: number, W: number, H: number) { this.c = { L, W, H, v: new Uint8Array(L * W * H), pal: [''] }; }
  tinta(s: string): number { let k = this.n.get(s); if (!k) { k = this.c.pal.push(s) - 1; this.n.set(s, k); } return k; }
  pon(x: number, y: number, z: number, s: string | null): this { const c = this.c; x |= 0; y |= 0; z |= 0; if (x >= 0 && y >= 0 && z >= 0 && x < c.L && y < c.W && z < c.H) c.v[(z * c.W + y) * c.L + x] = s ? this.tinta(s) : 0; return this; }
  caja(x: number, y: number, z: number, l: number, w: number, h: number, s: string | ((x: number, y: number, z: number) => string | null)): this { for (let k = z; k < z + h; k++) for (let j = y; j < y + w; j++) for (let i = x; i < x + l; i++) { const q = typeof s === 'string' ? s : s(i, j, k); if (q) this.pon(i, j, k, q); } return this; }
  quita(x: number, y: number, z: number, l: number, w: number, h: number): this { for (let k = z; k < z + h; k++) for (let j = y; j < y + w; j++) for (let i = x; i < x + l; i++) this.pon(i, j, k, null); return this; }
  bola(x: number, y: number, z: number, r: number, rz: number, s: (x: number, y: number, z: number) => string | null): this { for (let k = Math.floor(z - rz); k <= z + rz; k++) for (let j = Math.floor(y - r); j <= y + r; j++) for (let i = Math.floor(x - r); i <= x + r; i++) if (((i - x) / r) ** 2 + ((j - y) / r) ** 2 + ((k - z) / rz) ** 2 <= 1) { const q = s(i, j, k); if (q) this.pon(i, j, k, q); } return this; }
}

/** Gira los cubitos y los pasa a píxeles, con luz de arriba a la izquierda y un borde oscuro. */
export function hoja(c: Cubos, vueltas: number, borde = '#1d1519', desde = 0): Hoja {
  const R = Math.ceil(Math.hypot(c.L, c.W) / 2) + 2, w = R * 2, h = Math.ceil(R * 2 * K + c.H * KZ) + 3, cx = R, cy = h - Math.ceil(R * K) - 1, [im, g] = lienzo(w * vueltas, h), d = g.createImageData(w * vueltas, h), q = new Float32Array(w * h), col = c.pal.map((s) => (s ? rgb(s) : [0, 0, 0])), bd = rgb(borde), hay = (x: number, y: number, z: number) => x >= 0 && y >= 0 && z >= 0 && x < c.L && y < c.W && z < c.H && c.v[(z * c.W + y) * c.L + x] > 0;
  const piel: number[] = []; for (let z = 0; z < c.H; z++) for (let y = 0; y < c.W; y++) for (let x = 0; x < c.L; x++) if (hay(x, y, z) && !(hay(x + 1, y, z) && hay(x - 1, y, z) && hay(x, y + 1, z) && hay(x, y - 1, z) && hay(x, y, z + 1))) piel.push(x, y, z);
  for (let t = 0; t < vueltas; t++) {
    const a = desde + (t / vueltas) * Math.PI * 2, ca = Math.cos(a), sa = Math.sin(a), ox = t * w; q.fill(-1e9);
    for (let m = 0; m < piel.length; m += 3) {
      const x = piel[m], y = piel[m + 1], z = piel[m + 2], X = x - c.L / 2 + 0.5, Y = y - c.W / 2 + 0.5, xr = X * ca - Y * sa, yr = X * sa + Y * ca, px = Math.round(cx + xr - 0.5), py = Math.round(cy + yr * K - z * KZ - 1), hondo = yr * KZ + z * K; let luz = 1.06;
      if (hay(x, y, z + 1)) { let nx = 0, ny = 0; if (!hay(x + 1, y, z)) nx++; if (!hay(x - 1, y, z)) nx--; if (!hay(x, y + 1, z)) ny++; if (!hay(x, y - 1, z)) ny--; const wx = nx * ca - ny * sa, wy = nx * sa + ny * ca, l = Math.hypot(wx, wy) || 1; luz = 0.7 - (wx / l) * 0.17 - (wy / l) * 0.04; }
      const p = col[c.v[(z * c.W + y) * c.L + x]]; for (let j = 0; j < 2; j++) for (let i = 0; i < 2; i++) { const u = px + i, v = py + j; if (u < 1 || v < 1 || u >= w - 1 || v >= h - 1) continue; const k = v * w + u, e = hondo - (i + j) * 0.3; if (e <= q[k]) continue; q[k] = e; const o = (v * w * vueltas + ox + u) * 4; d.data[o] = p[0] * luz; d.data[o + 1] = p[1] * luz; d.data[o + 2] = p[2] * luz; d.data[o + 3] = 255; }
    }
    for (let v = 0; v < h; v++) for (let u = 0; u < w; u++) { if (q[v * w + u] > -1e8) continue; if ((u && q[v * w + u - 1] > -1e8) || (u < w - 1 && q[v * w + u + 1] > -1e8) || (v && q[(v - 1) * w + u] > -1e8) || (v < h - 1 && q[(v + 1) * w + u] > -1e8)) { const o = (v * w * vueltas + ox + u) * 4; d.data[o] = bd[0]; d.data[o + 1] = bd[1]; d.data[o + 2] = bd[2]; d.data[o + 3] = 255; } }
  }
  g.putImageData(d, 0, 0); return { im, w, h, cx, cy, n: vueltas };
}
export const cuadro = (h: Hoja, a: number): number => ((Math.round((a / (Math.PI * 2)) * h.n) % h.n) + h.n) % h.n;
