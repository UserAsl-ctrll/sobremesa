/** Todo lo que se ve en el valle: la furgoneta, los bultos, los árboles y un edificio distinto en cada sitio. */
import * as T from 'three';
import type { Clase } from '../nucleo/carga.ts';
import type { ClaveSitio } from '../nucleo/mundo.ts';
import { Forja } from './forja.ts';
import { material } from './sombreador.ts';

const NIEVE = 0xe4ecf2, CHAPA = 0xc9c39a, CHAPA2 = 0x8e3b2c, NEGRO = 0x1d1f22, GRIS = 0x5b6066, MADERA = 0x6e5138, VENTANA = 0xffb45a;

/** La furgoneta mira hacia +z. `caja` va sobre los muelles; las ruedas, no. */
export function furgoneta() {
  const cabina = () => new Forja()
    .caja(1.42, 0.62, 1.32, CHAPA, { y: 0.8, z: 0.76 }).caja(1.36, 0.62, 1.06, CHAPA, { y: 1.4, z: 0.66 }).caja(1.4, 0.09, 1.14, NIEVE, { y: 1.75, z: 0.64 })
    .caja(1.18, 0.44, 0.04, 0x2a3a44, { y: 1.42, z: 1.2 }).caja(0.03, 0.4, 0.62, 0x2a3a44, { x: 0.69, y: 1.42, z: 0.7 }).caja(0.03, 0.4, 0.62, 0x2a3a44, { x: -0.69, y: 1.42, z: 0.7 }).caja(0.92, 0.32, 0.03, 0x2a3a44, { y: 1.46, z: 0.12 })
    .caja(1.44, 0.14, 1.34, CHAPA2, { y: 0.72, z: 0.76 }).caja(1.46, 0.16, 0.1, GRIS, { y: 0.52, z: 1.44 }).caja(0.5, 0.1, 0.03, NEGRO, { y: 0.86, z: 1.43 })
    .caja(0.2, 0.2, 0.05, 0xfff0c8, { x: 0.5, y: 0.88, z: 1.43, e: 1.95 }).caja(0.2, 0.2, 0.05, 0xfff0c8, { x: -0.5, y: 0.88, z: 1.43, e: 1.95 })
    .caja(0.1, 0.18, 0.05, NEGRO, { x: 0.8, y: 1.36, z: 1.1 }).caja(0.1, 0.18, 0.05, NEGRO, { x: -0.8, y: 1.36, z: 1.1 })
    // El bastidor y la caja de carga.
    .caja(0.8, 0.16, 3.1, NEGRO, { y: 0.5, z: -0.2 }).caja(1.46, 0.08, 2.06, MADERA, { y: 0.82, z: -0.96 }).caja(0.05, 0.26, 2.06, CHAPA, { x: 0.72, y: 0.98, z: -0.96 }).caja(0.05, 0.26, 2.06, CHAPA, { x: -0.72, y: 0.98, z: -0.96 }).caja(1.46, 0.26, 0.05, CHAPA, { y: 0.98, z: -1.98 })
    .caja(0.62, 0.14, 0.03, 0xe9e4cf, { y: 0.98, z: -2.01 }).caja(1.4, 0.12, 0.06, GRIS, { y: 0.6, z: -1.98 });
  const caja = new T.Group(), todo = new T.Group(), carga = new T.Group(), cuerpo = cabina().malla(), ruedas: T.Object3D[] = [];
  const altos = new Forja(); for (const s of [1, -1]) { for (const z of [-0.1, -0.96, -1.9]) altos.caja(0.05, 0.75, 0.07, MADERA, { x: s * 0.73, y: 1.42, z }); altos.caja(0.03, 0.1, 1.95, MADERA, { x: s * 0.75, y: 1.4, z: -0.98 }).caja(0.03, 0.1, 1.95, MADERA, { x: s * 0.75, y: 1.7, z: -0.98 }); }
  const laterales = altos.malla(), antiniebla = new Forja().caja(0.14, 0.12, 0.06, 0xffe08a, { x: 0.28, y: 0.64, z: 1.5, e: 1.9 }).caja(0.14, 0.12, 0.06, 0xffe08a, { x: -0.28, y: 0.64, z: 1.5, e: 1.9 }).malla();
  const pilotos = new Forja().caja(0.16, 0.12, 0.04, 0xff2a18, { x: 0.6, y: 0.62, z: -2.02, e: 1.7 }).caja(0.16, 0.12, 0.04, 0xff2a18, { x: -0.6, y: 0.62, z: -2.02, e: 1.7 }).malla();
  const freno = new Forja().caja(0.22, 0.16, 0.05, 0xff5a3a, { x: 0.6, y: 0.62, z: -2.04, e: 2 }).caja(0.22, 0.16, 0.05, 0xff5a3a, { x: -0.6, y: 0.62, z: -2.04, e: 2 }).malla();
  caja.add(cuerpo, laterales, antiniebla, pilotos, freno, carga); todo.add(caja);
  const goma = new Forja().cono(0.29, 0.2, 10, NEGRO, { rz: Math.PI / 2 }, 0.29).cono(0.15, 0.22, 6, 0xb9b7ac, { rz: Math.PI / 2 }, 0.15).caja(0.23, 0.05, 0.36, NIEVE).hace();
  for (const [x, z] of [[0.62, 0.95], [-0.62, 0.95], [0.62, -0.95], [-0.62, -0.95]]) { const eje = new T.Group(); eje.position.set(x, 0.29, z); eje.add(new T.Mesh(goma, material)); todo.add(eje); ruedas.push(eje); }
  return { todo, caja, carga, ruedas, laterales, antiniebla, freno };
}
export type Furgoneta = ReturnType<typeof furgoneta>;

const L = 0.58, H = 0.5;
export const BULTOS: Record<Clase, T.BufferGeometry> = {
  carton: new Forja().caja(L, H, L, 0xb08a5a).caja(0.1, H + 0.01, L + 0.01, 0xd9c79a).hace(),
  madera: new Forja().caja(L - 0.05, H - 0.05, L - 0.05, 0x5a4430).caja(L, 0.09, L, 0x8d6b47, { y: 0.2 }).caja(L, 0.09, L, 0x8d6b47, { y: -0.2 }).caja(0.08, H, L + 0.01, 0x8d6b47, { x: 0.25 }).caja(0.08, H, L + 0.01, 0x8d6b47, { x: -0.25 }).hace(),
  saco: new Forja().caja(L, H * 0.7, L - 0.06, 0xa9a58c, { y: -0.07 }).caja(L - 0.14, H * 0.3, L - 0.2, 0x98947a, { y: 0.17 }).caja(L + 0.01, 0.12, L - 0.1, 0x3d6b52, { y: -0.05 }).hace(),
  fragil: new Forja().caja(L, H, L, 0xd9d6cc).caja(L + 0.01, 0.1, L + 0.01, 0xc4412f, { y: 0.1 }).caja(L + 0.01, 0.04, L + 0.01, 0xc4412f, { y: -0.12 }).hace(),
  raro: new Forja().caja(L, H * 0.8, L, 0x34302e, { y: -0.05 }).caja(0.05, H * 0.8 + 0.02, L + 0.02, 0x8a7f6a, { y: -0.05 }).caja(L + 0.02, H * 0.8 + 0.02, 0.05, 0x8a7f6a, { y: -0.05 }).hace(),
};
export const PINO = new Forja().cono(0.14, 0.24, 5, 0x3a2c20, { y: 0.1 }, 0.1).cono(0.27, 0.42, 6, 0x24382f, { y: 0.36 }).cono(0.22, 0.36, 6, 0x2b4136, { y: 0.56, ry: 0.5 }).cono(0.15, 0.3, 6, 0x9fb3b4, { y: 0.77, ry: 0.2 }).cono(0.24, 0.13, 6, 0xcfdbe0, { y: 0.52, ry: 0.5 }).hace();
export const SECO = new Forja().cono(0.05, 0.8, 5, 0x40352e, { y: 0.4 }, 0.015).cono(0.022, 0.4, 4, 0x40352e, { x: 0.13, y: 0.62, rz: -0.85 }).cono(0.022, 0.36, 4, 0x40352e, { x: -0.12, y: 0.5, rz: 0.9 }).cono(0.018, 0.28, 4, 0x40352e, { z: 0.1, y: 0.7, rx: 0.8 }).hace();
/** El poste de la nieve: negro y amarillo, con un trozo que devuelve la luz de los faros. */
export const POSTE = new Forja().caja(0.09, 1.7, 0.09, 0x2a2c30, { y: 0.85 }).caja(0.11, 0.3, 0.11, 0xe0a32a, { y: 1.5 }).caja(0.12, 0.16, 0.12, 0xffd9a0, { y: 1.22, e: 3 }).hace();

const ventana = (f: Forja, x: number, y: number, z: number, luz = true, ry = 0, w = 0.9, h = 1) => f.caja(w + 0.2, h + 0.2, 0.1, 0x3b3f45, { x, y, z, ry }).caja(w, h, 0.14, luz ? VENTANA : 0x20262d, { x, y, z, ry, e: luz ? 1 : 0 });
const puerta = (f: Forja, x: number, z: number, c = 0x4a3426) => f.caja(1.25, 2.2, 0.12, 0x2b2420, { x, y: 1.1, z }).caja(1.05, 2.05, 0.18, c, { x, y: 1.02, z });
const casita = (f: Forja, w: number, h: number, d: number, pared: number, tejado = 0x4b4642) => f.caja(w, h, d, pared, { y: h / 2 }).tejado(w + 0.9, w * 0.42, d + 0.8, tejado, { y: h }).tejado(w + 1.0, w * 0.42 + 0.12, d + 0.5, NIEVE, { y: h + 0.1 }).caja(w + 0.1, 0.4, d + 0.1, 0x6a6863, { y: 0.2 });
const chimenea = (f: Forja, x: number, y: number, z: number) => f.caja(0.7, 1.8, 0.7, 0x6b5348, { x, y, z }).caja(0.8, 0.14, 0.8, NIEVE, { x, y: y + 0.95, z });

/** La fachada mira a +z. Cada silueta se reconoce de lejos: con niebla es lo que dice dónde estás. */
const EDIFICIOS: Record<ClaveSitio, (f: Forja) => Forja> = {
  coop: (f) => { f.caja(12, 4.2, 7, 0x7f8a8c, { y: 2.1 }).caja(12.6, 0.3, 7.6, NIEVE, { y: 4.3 }).caja(12.05, 0.8, 7.05, CHAPA2, { y: 3.7 }).caja(4.6, 0.9, 2.2, 0x767a7c, { x: -2.6, y: 0.45, z: 4.4 }).caja(3.6, 2.9, 0.2, 0x3a4146, { x: -2.6, y: 2.3, z: 3.5 }); for (let i = 0; i < 6; i++) f.caja(3.6, 0.06, 0.24, 0x5a6268, { x: -2.6, y: 1.1 + i * 0.45, z: 3.52 }); puerta(f, 3.4, 3.5, 0x2f5a4a); ventana(f, 5, 1.9, 3.5); return ventana(f, 1.6, 1.9, 3.5).caja(4, 0.2, 2.4, NIEVE, { x: -2.6, y: 4, z: 4.5 }); },
  tienda: (f) => { casita(f, 8, 3, 6, 0xb89a72, 0x7a3d30); puerta(f, 0, 3, 0x2f4a6a); ventana(f, -2.5, 1.7, 3, true, 0, 2, 1.4); ventana(f, 2.5, 1.7, 3, true, 0, 2, 1.4); chimenea(f, 2.6, 5, -1.5); return f.caja(4.2, 0.9, 0.16, 0xc4412f, { y: 3.4, z: 3.35, e: 1.35 }).caja(0.8, 1.5, 0.6, 0xc4412f, { x: 5.6, y: 0.75, z: 5 }).caja(0.6, 0.4, 0.64, 0xfff0c8, { x: 5.6, y: 1.2, z: 5, e: 1.8 }); },
  casa: (f) => { casita(f, 6, 2.6, 5, 0x6f5a48); puerta(f, -1.2, 2.5); ventana(f, 1.4, 1.5, 2.5); chimenea(f, -1.9, 4.2, -1); for (let i = 0; i < 5; i++) f.cono(0.18, 1.2, 6, MADERA, { x: 3.7, y: 0.2 + (i % 3) * 0.34, z: 1 - Math.floor(i / 3) * 0.2, rx: Math.PI / 2 }, 0.18); return f; },
  ochoa: (f) => { casita(f, 7, 5.4, 6, 0xa8a496, 0x3b4550); puerta(f, 0, 3); for (const x of [-2.3, 2.3]) { ventana(f, x, 1.7, 3, false); ventana(f, x, 4.2, 3, x > 0); } chimenea(f, -2, 7.4, -1); return f.caja(3, 0.16, 1.6, MADERA, { y: 0.4, z: 3.9 }).caja(3.2, 0.14, 1.8, NIEVE, { y: 2.6, z: 3.9 }); },
  molino: (f) => { f.cono(3.4, 9, 9, 0x9a958a, { y: 4.5 }, 2.4).cono(3, 2.6, 9, 0x4b4642, { y: 10.2 }).cono(2.4, 1.6, 9, NIEVE, { y: 11 }); puerta(f, 0, 3.3); return ventana(f, 0, 5, 2.9, true, 0, 0.7, 0.8); },
  aserradero: (f) => { f.caja(12, 0.3, 7, 0x5a5148, { y: 4.4 }).caja(12.4, 0.25, 7.4, NIEVE, { y: 4.65 }); for (const x of [-5.6, 0, 5.6]) for (const z of [-3, 3]) f.caja(0.35, 4.4, 0.35, MADERA, { x, y: 2.2, z }); f.caja(11, 3, 0.2, 0x5d4a38, { y: 1.5, z: -3 }); for (let i = 0; i < 12; i++) f.cono(0.34, 4.6, 7, 0x7a5d40, { x: -3 + (i % 4) * 0.7, y: 0.35 + Math.floor(i / 4) * 0.6, z: 0, rx: Math.PI / 2 }, 0.34); return f.cono(0.8, 0.08, 14, 0xb9bec2, { x: 3, y: 1.5, rz: Math.PI / 2 }, 0.8).caja(1.6, 1.1, 2.6, 0x41474d, { x: 3, y: 0.55 }).caja(0.5, 0.3, 0.3, VENTANA, { y: 4, e: 1 }); },
  ermita: (f) => { casita(f, 5.4, 3.6, 7, 0xc2bdb0, 0x5a3f38); f.caja(2.4, 9, 2.4, 0xb4afa2, { x: -3.2, y: 4.5, z: 1.4 }).cono(2, 2.8, 4, 0x5a3f38, { x: -3.2, y: 10.4, z: 1.4, ry: Math.PI / 4 }).caja(1, 1.3, 2.5, 0x15181c, { x: -3.2, y: 7.6, z: 1.4 }).cono(0.4, 0.7, 7, 0xb08a3a, { x: -3.2, y: 7.6, z: 1.6 }, 0.12); puerta(f, 0, 3.5, 0x3a2a22); return f.caja(0.9, 0.9, 0.14, VENTANA, { y: 3.4, z: 3.5, rz: Math.PI / 4, e: 1 }).caja(0.12, 1.4, 0.12, NEGRO, { x: -3.2, y: 12.3, z: 1.4 }).caja(0.7, 0.12, 0.12, NEGRO, { x: -3.2, y: 12.5, z: 1.4 }); },
  escuela: (f) => { f.caja(13, 3.6, 6, 0xb7a06e, { y: 1.8 }).caja(13.6, 0.3, 6.6, NIEVE, { y: 3.75 }); for (let i = 0; i < 5; i++) if (i !== 2) ventana(f, -5 + i * 2.5, 1.9, 3, i > 2, 0, 1.6, 1.4); puerta(f, 0, 3, 0x2f5a4a); f.caja(0.1, 5, 0.1, GRIS, { x: 6, y: 5 }).caja(1.4, 0.8, 0.04, 0xc4412f, { x: 6.7, y: 7 }); for (const x of [-5, -3.4]) f.caja(0.1, 2.2, 0.1, CHAPA2, { x, y: 1.1, z: 7 }); return f.caja(1.8, 0.1, 0.1, CHAPA2, { x: -4.2, y: 2.2, z: 7 }).caja(0.6, 0.06, 0.3, MADERA, { x: -4.2, y: 0.6, z: 7 }); },
  refugio: (f) => { f.tejado(7, 5.4, 6, 0x5a4636).tejado(7.3, 5.6, 5.4, NIEVE, { y: 0.05 }); puerta(f, 0, 3.1); ventana(f, 0, 3.2, 3.1, true, 0, 0.8, 0.7); chimenea(f, 1.8, 4.4, -1); return f.caja(2, 0.4, 0.4, MADERA, { x: 3.6, y: 0.3, z: 4.4 }).caja(2, 0.4, 0.4, MADERA, { x: 5.4, y: 0.3, z: 5.4, ry: 1.2 }); },
  antena: (f) => { f.caja(3.6, 2.6, 3, 0x7a8286, { x: 3, y: 1.3 }).caja(3.9, 0.2, 3.3, NIEVE, { x: 3, y: 2.7 }); puerta(f, 3, 1.5, 0x4a5257); for (let i = 0; i < 9; i++) { const w = 2.4 - i * 0.22; for (const [x, z] of [[1, 1], [1, -1], [-1, 1], [-1, -1]]) f.caja(0.14, 3.1, 0.14, i & 1 ? 0xc9c9c4 : 0xb03a2a, { x: x * w / 2 - 1.4, y: 1.5 + i * 3, z: z * w / 2 }); f.caja(w, 0.1, w, GRIS, { x: -1.4, y: 3 + i * 3 }); } return f.caja(0.5, 0.5, 0.5, 0xff3018, { x: -1.4, y: 28, e: 2 }).caja(0.4, 0.4, 0.4, 0xff3018, { x: -1.4, y: 15.3, z: 0.9, e: 2 }); },
  bunker: (f) => f.caja(7, 3, 5, 0x6d7072, { y: 1.1, z: -1 }).caja(7.6, 1.2, 5.6, NIEVE, { y: 2.9, z: -1.2 }).caja(2, 2.3, 0.3, 0x35393c, { y: 1.15, z: 1.6 }).caja(1.6, 2, 0.36, 0x5d4437, { y: 1.05, z: 1.62 }).caja(0.26, 0.36, 0.1, 0x9ad0a0, { x: 1.35, y: 1.3, z: 1.6, e: 1.8 }),
  puerto: (f) => { for (const x of [-3.4, 3.4]) f.caja(0.4, 3, 0.4, GRIS, { x, y: 1.5 }); f.caja(3, 2.6, 2.6, 0x8a8574, { x: -5.6, y: 1.3 }).caja(3.3, 0.24, 2.9, NIEVE, { x: -5.6, y: 2.7 }); ventana(f, -5.6, 1.5, 1.3); for (let i = 0; i < 8; i++) f.caja(0.85, 0.22, 0.14, i & 1 ? 0xe6e2d4 : 0xc4412f, { x: -3 + i * 0.85, y: 1.2, e: i & 1 ? 0 : 3 }); return f; },
};
export function edificio(k: ClaveSitio): T.Group {
  const g = new T.Group();
  g.add(EDIFICIOS[k](new Forja()).malla());
  if (k === 'molino') { const a = new Forja(); for (let i = 0; i < 4; i++) { const r = (i * Math.PI) / 2; a.caja(0.18, 5.4, 0.12, MADERA, { x: -Math.sin(r) * 2.7, y: Math.cos(r) * 2.7, rz: r }).caja(0.9, 3.8, 0.05, 0xb7ae98, { x: -Math.sin(r) * 3.2 + Math.cos(r) * 0.5, y: Math.cos(r) * 3.2 + Math.sin(r) * 0.5, rz: r }); } const m = a.malla(); m.position.set(0, 8.4, 3); m.name = 'aspas'; g.add(m); }
  return g;
}
export const FAROLA = new Forja().caja(0.12, 4.6, 0.12, 0x33373c, { y: 2.3 }).caja(0.1, 0.1, 1, 0x33373c, { y: 4.6, z: 0.45 }).caja(0.26, 0.12, 0.44, 0xffa552, { y: 4.52, z: 0.85, e: 1 }).hace();
/** Alguien de pie, quieto. Demasiado alto. */
export const figura = () => new Forja().caja(0.44, 1.05, 0.28, 0x121315, { y: 1.25 }).caja(0.17, 0.8, 0.2, 0x0d0e10, { x: 0.12, y: 0.4 }).caja(0.17, 0.8, 0.2, 0x0d0e10, { x: -0.12, y: 0.4 }).caja(0.13, 1.1, 0.16, 0x121315, { x: 0.31, y: 1.2 }).caja(0.13, 1.1, 0.16, 0x121315, { x: -0.31, y: 1.2 }).caja(0.26, 0.32, 0.26, 0x3b3532, { y: 1.96 }).malla();
export const farosDetras = () => new Forja().caja(0.3, 0.26, 0.05, 0xfff2cc, { x: 0.55, y: 0.85, e: 2 }).caja(0.3, 0.26, 0.05, 0xfff2cc, { x: -0.55, y: 0.85, e: 2 }).malla();
/** Una puerta de las contrarreloj: dos palos con bandera. */
export const banderin = (c: number, ancho: number) => new Forja().caja(0.12, 2.6, 0.12, 0x1d1f22, { x: ancho, y: 1.3 }).caja(0.12, 2.6, 0.12, 0x1d1f22, { x: -ancho, y: 1.3 }).caja(0.9, 0.6, 0.06, c, { x: ancho - 0.45, y: 2.3, e: 1.6 }).caja(0.9, 0.6, 0.06, c, { x: -ancho + 0.45, y: 2.3, e: 1.6 }).malla();
