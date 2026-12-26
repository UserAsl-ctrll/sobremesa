/** Para hacer modelos por piezas: se van añadiendo cajas, tejados y conos de color y sale una sola malla. */
import * as T from 'three';
import { material } from './sombreador.ts';

export type Pieza = { x?: number; y?: number; z?: number; rx?: number; ry?: number; rz?: number; e?: number };
const caja1 = new T.BoxGeometry(1, 1, 1).toNonIndexed();
const col = new T.Color(), eu = new T.Euler(), qu = new T.Quaternion(), mt = new T.Matrix4(), nm = new T.Matrix3(), v = new T.Vector3();
export class Forja {
  private p: number[] = []; private n: number[] = []; private c: number[] = [];
  /** `e` es cómo brilla (ver `sombreador.ts`). La posición es el centro de la pieza. */
  mete(g: T.BufferGeometry, color: number, o: Pieza = {}, sx = 1, sy = 1, sz = 1): this {
    const q = g.index ? g.toNonIndexed() : g, a = q.getAttribute('position'), b = q.getAttribute('normal');
    mt.compose(v.set(o.x ?? 0, o.y ?? 0, o.z ?? 0), qu.setFromEuler(eu.set(o.rx ?? 0, o.ry ?? 0, o.rz ?? 0, 'YXZ')), new T.Vector3(sx, sy, sz));
    nm.getNormalMatrix(mt); col.set(color).convertLinearToSRGB();
    for (let i = 0; i < a.count; i++) { v.fromBufferAttribute(a, i).applyMatrix4(mt); this.p.push(v.x, v.y, v.z); v.fromBufferAttribute(b, i).applyMatrix3(nm).normalize(); this.n.push(v.x, v.y, v.z); this.c.push(col.r, col.g, col.b, o.e ?? 0); }
    return this;
  }
  caja(w: number, h: number, d: number, color: number, o?: Pieza): this { return this.mete(caja1, color, o, w, h, d); }
  cono(r: number, h: number, lados: number, color: number, o?: Pieza, arriba = 0): this { return this.mete(new T.CylinderGeometry(arriba, r, h, lados).toNonIndexed(), color, o); }
  /** Un tejado a dos aguas: w de fachada, h de alto, d de fondo. La y es la de los aleros. */
  tejado(w: number, h: number, d: number, color: number, o: Pieza = {}): this {
    const a = w / 2, b = d / 2, P = [[-a, 0, b], [a, 0, b], [0, h, b], [a, 0, -b], [-a, 0, -b], [0, h, -b], [a, 0, b], [a, 0, -b], [0, h, -b], [a, 0, b], [0, h, -b], [0, h, b], [-a, 0, -b], [-a, 0, b], [0, h, b], [-a, 0, -b], [0, h, b], [0, h, -b]].flat();
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.computeVertexNormals();
    return this.mete(g, color, o);
  }
  hace(): T.BufferGeometry {
    const g = new T.BufferGeometry();
    g.setAttribute('position', new T.Float32BufferAttribute(this.p, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(this.n, 3)); g.setAttribute('tinte', new T.Float32BufferAttribute(this.c, 4));
    g.computeBoundingSphere();
    return g;
  }
  malla(): T.Mesh { return new T.Mesh(this.hace(), material); }
}
