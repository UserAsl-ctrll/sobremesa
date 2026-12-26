/** Cinco cuartos cerrados. La cámara no se mueve apenas: respira. Dentro hay calor, luz y alguien, o no. */
import * as T from 'three';
import { Forja } from './forja.ts';

export type Cuarto = 'coop' | 'tienda' | 'casa' | 'refugio' | 'bunker';
export type Interior = { escena: T.Scene; luces: { x: number; y: number; z: number; r: number; c: number }[]; amb: number; llama?: T.Object3D; cabeza?: T.Object3D };
const MAD = 0x7a5c40, OSC = 0x3b2f28;
const cuarto = (f: Forja, w: number, h: number, d: number, pared: number, suelo: number) => {
  f.caja(w, 0.1, d, suelo, { y: -0.05 }).caja(w, h, 0.1, pared, { y: h / 2, z: -d / 2 }).caja(0.1, h, d, pared, { x: -w / 2, y: h / 2 }).caja(0.1, h, d, pared, { x: w / 2, y: h / 2 }).caja(w, 0.1, d, OSC, { y: h });
  for (let i = 0; i < 4; i++) f.caja(0.16, 0.18, d, 0x2c231d, { x: -w / 2 + ((i + 0.5) * w) / 4, y: h - 0.12 });
  return f.caja(w, 0.9, 0.12, OSC, { y: 0.45, z: -d / 2 + 0.02 });
};
const ventana = (f: Forja, x: number, y: number, z: number) => f.caja(1.3, 1.1, 0.12, OSC, { x, y, z }).caja(1.1, 0.9, 0.14, 0x4b6276, { x, y, z, e: 1.4 }).caja(0.06, 0.9, 0.16, OSC, { x, y, z }).caja(1.1, 0.06, 0.16, OSC, { x, y, z });
const estufa = (f: Forja, x: number, z: number) => f.caja(0.8, 0.9, 0.7, 0x26282b, { x, y: 0.6, z }).cono(0.1, 2.2, 6, 0x26282b, { x, y: 2, z }, 0.1).caja(0.44, 0.34, 0.05, 0xff8a30, { x, y: 0.6, z: z + 0.36, e: 1.9 });
/** Una persona de medio cuerpo tras un mostrador. La cabeza va aparte para que pueda mirar. */
function gente(s: T.Scene, x: number, z: number, ropa: number, pelo: number, cara = 0xb98a68) {
  s.add(new Forja().caja(0.62, 0.85, 0.36, ropa, { x, y: 1.25, z }).caja(0.17, 0.75, 0.2, ropa, { x: x + 0.38, y: 1.3, z: z + 0.1, rx: -0.5 }).caja(0.17, 0.75, 0.2, ropa, { x: x - 0.38, y: 1.3, z: z + 0.1, rx: -0.5 }).malla());
  const c = new Forja().caja(0.3, 0.36, 0.3, cara).caja(0.36, 0.16, 0.36, pelo, { y: 0.18 }).caja(0.36, 0.34, 0.12, pelo, { y: 0.04, z: -0.14 }).caja(0.045, 0.045, 0.02, 0x14110f, { x: 0.07, y: 0.03, z: 0.155 }).caja(0.045, 0.045, 0.02, 0x14110f, { x: -0.07, y: 0.03, z: 0.155 }).caja(0.1, 0.02, 0.02, 0x6a3f33, { y: -0.09, z: 0.155 }).malla();
  c.position.set(x, 1.92, z); s.add(c);
  return c;
}

export function interior(k: Cuarto): Interior {
  const escena = new T.Scene(), f = new Forja();
  if (k === 'coop') {
    cuarto(f, 7, 3, 5, 0x6f8078, 0x54524c).caja(4.6, 1.05, 0.7, MAD, { x: 0.4, y: 0.52, z: -0.8 }).caja(4.8, 0.08, 0.85, 0x9a7a56, { x: 0.4, y: 1.08, z: -0.8 });
    for (let i = 0; i < 3; i++) { f.caja(4.6, 0.07, 0.5, MAD, { x: 0.6, y: 0.8 + i * 0.75, z: -2.2 }); for (let j = 0; j < 6; j++) if ((i * 5 + j * 3) % 7) f.caja(0.5, 0.4 + ((i + j) % 3) * 0.08, 0.4, [0xb08a5a, 0x8d6b47, 0xa9a58c][(i + j) % 3], { x: -1.3 + j * 0.74, y: 1.06 + i * 0.75, z: -2.2 }); }
    f.caja(0.5, 0.35, 0.02, 0xe6dfc6, { x: -0.7, y: 1.15, z: -0.6, rx: -1.4 }).caja(0.5, 0.5, 0.06, 0xe6e2d4, { x: -2.6, y: 2.2, z: -2.44 }).caja(0.04, 0.2, 0.02, 0x14110f, { x: -2.6, y: 2.27, z: -2.4 }).caja(0.14, 0.04, 0.02, 0x14110f, { x: -2.54, y: 2.2, z: -2.4 });
    escena.add(f.malla());
    return { escena, luces: [{ x: 0.3, y: 2.6, z: 0.2, r: 6, c: 0xffd9a0 }], amb: 0x4a5254, cabeza: gente(escena, 1.3, -1.35, 0x3d5a4c, 0x4a4640) };
  }
  if (k === 'tienda') {
    cuarto(f, 7, 2.9, 5, 0x9c7f58, 0x6a4a34).caja(4, 1.05, 0.7, 0x2f4a6a, { x: -0.6, y: 0.52, z: -0.8 }).caja(4.2, 0.08, 0.85, 0xc9b183, { x: -0.6, y: 1.08, z: -0.8 }); estufa(f, 2.6, -1.8);
    for (let i = 0; i < 3; i++) { f.caja(4.4, 0.06, 0.4, MAD, { x: -1, y: 0.9 + i * 0.6, z: -2.25 }); for (let j = 0; j < 13; j++) f.caja(0.17, 0.26 + ((j * 7 + i) % 4) * 0.05, 0.17, [0xc4412f, 0xe0c06a, 0x4d7a6a, 0xd9d6cc, 0x7a4a6a][(j * 3 + i) % 5], { x: -3 + j * 0.33, y: 1.08 + i * 0.6, z: -2.2 }); }
    f.cono(0.16, 0.34, 8, 0xb9bec2, { x: 0.7, y: 1.3, z: -0.75 }, 0.12).caja(0.4, 0.3, 0.3, 0x3a3f45, { x: -2.1, y: 1.27, z: -0.8 });
    escena.add(f.malla());
    return { escena, luces: [{ x: -0.6, y: 2.5, z: 0.3, r: 6, c: 0xffc27a }, { x: 2.6, y: 0.8, z: -1.1, r: 2.8, c: 0xff7a2a }], amb: 0x4d4238, cabeza: gente(escena, -0.4, -1.35, 0x7a3a4a, 0xb9b4ac) };
  }
  if (k === 'casa') {
    cuarto(f, 6, 2.7, 5, 0x7f6a55, 0x55402f); estufa(f, -2.2, -1.8); ventana(f, 0.1, 1.6, -2.45);
    f.caja(1.5, 0.4, 2.3, MAD, { x: 2, y: 0.25, z: -1.1 }).caja(1.45, 0.24, 2.2, 0xd6d1c4, { x: 2, y: 0.55, z: -1.1 }).caja(1.5, 0.12, 1.5, 0x8e3b2c, { x: 2, y: 0.7, z: -0.75 }).caja(1, 0.18, 0.4, 0xe9e6dc, { x: 2, y: 0.76, z: -1.9 }).caja(1, 0.07, 0.8, MAD, { x: -0.5, y: 0.8, z: -0.6 });
    for (const [x, z] of [[-0.9, -0.3], [-0.1, -0.3], [-0.9, -0.9], [-0.1, -0.9]]) f.caja(0.07, 0.8, 0.07, MAD, { x, y: 0.4, z });
    escena.add(f.caja(0.3, 0.02, 0.2, 0xe6dfc6, { x: -0.6, y: 0.85, z: -0.6, ry: 0.3 }).caja(0.3, 0.02, 0.2, 0xe6dfc6, { x: -0.35, y: 0.86, z: -0.5, ry: -0.2 }).caja(0.46, 0.8, 0.14, 0x3d4a52, { x: 1.1, y: 1.6, z: -2.4 }).malla());
    return { escena, luces: [{ x: -2.2, y: 0.8, z: -1.1, r: 4.2, c: 0xff8a3a }, { x: 0.2, y: 2.3, z: 0, r: 4.6, c: 0xffc98a }], amb: 0x3e3a3c };
  }
  if (k === 'refugio') {
    cuarto(f, 5.4, 2.8, 5, 0x5f4a38, 0x4a3a2c); estufa(f, 1.7, -1.8); ventana(f, -0.8, 1.5, -2.45);
    f.caja(1.8, 0.1, 0.5, MAD, { x: -1.4, y: 0.5, z: -1.2 }).caja(0.1, 0.5, 0.4, MAD, { x: -2.1, y: 0.25, z: -1.2 }).caja(0.1, 0.5, 0.4, MAD, { x: -0.7, y: 0.25, z: -1.2 }).cono(0.03, 2.4, 4, 0x9a7a56, { x: -2.4, y: 1.3, z: -2.1, rz: 0.16 }, 0.015).cono(0.09, 0.14, 7, 0xd6d1c4, { x: -1.2, y: 0.62, z: -1.2 }, 0.09);
    for (let i = 0; i < 6; i++) f.cono(0.12, 0.7, 6, 0x6e5138, { x: 2.35, y: 0.13 + (i % 3) * 0.22, z: -0.9 + Math.floor(i / 3) * 0.26, rx: Math.PI / 2 }, 0.12);
    escena.add(f.malla());
    return { escena, luces: [{ x: 1.7, y: 0.8, z: -1.1, r: 4.8, c: 0xff7a2a }], amb: 0x353a44 };
  }
  cuarto(f, 6, 2.6, 5, 0x5a6060, 0x3f4344).caja(2.6, 1.9, 0.7, 0x3d4a48, { x: -1.3, y: 0.95, z: -2 }).caja(1.6, 0.08, 0.8, 0x6d7072, { x: 1.2, y: 0.8, z: -1.6 }).caja(0.5, 0.9, 0.5, 0x4a3426, { x: 1.2, y: 0.3, z: -0.7 }).caja(0.5, 0.9, 0.08, 0x4a3426, { x: 1.2, y: 0.9, z: -0.48 });
  for (let i = 0; i < 12; i++) f.caja(0.09, 0.09, 0.04, [0x9ad0a0, 0xffb45a, 0xff3018][i % 3], { x: -2.3 + (i % 6) * 0.38, y: 1.2 + Math.floor(i / 6) * 0.3, z: -1.64, e: 1.9 });
  escena.add(f.cono(0.02, 0.4, 5, 0x1d1f22, { x: 1.2, y: 1, z: -1.6 }, 0.02).caja(0.12, 0.2, 0.12, 0xb9bec2, { x: 1.2, y: 1.26, z: -1.6 }).caja(0.3, 0.42, 0.02, 0xe6dfc6, { x: 1.65, y: 0.86, z: -1.5, rx: -1.45 }).caja(0.5, 0.9, 0.16, 0x3d4a52, { x: 2.3, y: 1.5, z: -2.38 }).caja(0.1, 0.4, 0.1, 0xc4412f, { x: -0.3, y: 1.2, z: -1.58, rx: -0.5 }).malla());
  return { escena, luces: [{ x: 1.2, y: 2.2, z: -1, r: 3.6, c: 0xcfe0d0 }, { x: -1.4, y: 1.3, z: -1, r: 2.4, c: 0x6ad08a }], amb: 0x24302e };
}
