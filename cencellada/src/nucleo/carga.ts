/**
 * La caja de la furgoneta: 2 huecos de ancho × 3 de fondo × hasta 3 de alto. Lo que pesa y dónde va cambia cómo se conduce.
 * Hueco 0-1 pegados a la cabina, 2-3 en medio, 4-5 en el portón. Los pares, a la izquierda.
 */
export type Bulto = { id: number; pedido: number; clase: Clase; kg: number; hueco: number; piso: number; daño: number; suelta: number };
export type Clase = 'carton' | 'madera' | 'saco' | 'fragil' | 'raro';
export const CLASES: Record<Clase, { nombre: string; kg: [number, number] }> = {
  carton: { nombre: 'Caja de cartón', kg: [8, 24] },
  madera: { nombre: 'Cajón de madera', kg: [40, 75] },
  saco: { nombre: 'Saco de pienso', kg: [50, 85] },
  fragil: { nombre: 'Frágil', kg: [6, 18] },
  raro: { nombre: 'Paquete sin remite', kg: [31, 31] },
};
export const HUECOS = 6, ALTO_BULTO = 0.52, LARGO_BULTO = 0.6;
/** Dónde queda el centro de un bulto, en metros: x a la izquierda, y sobre el suelo, z hacia delante desde el centro de la furgoneta. */
export const donde = (b: { hueco: number; piso: number }) => ({ x: b.hueco % 2 ? -0.34 : 0.34, y: 0.86 + (b.piso + 0.5) * ALTO_BULTO, z: -0.32 - (b.hueco >> 1) * (LARGO_BULTO + 0.03) });

export const pilaDe = (c: Bulto[], hueco: number) => c.filter((b) => b.hueco === hueco).sort((a, b) => a.piso - b.piso);
/** Por qué no se puede dejar ahí, o nada si se puede. */
export function pega(c: Bulto[], hueco: number, pisos: number): string | null {
  const p = pilaDe(c, hueco);
  if (p.length >= pisos) return pisos < 3 ? 'No cabe. Con laterales altos cabría otro piso.' : 'No cabe más ahí.';
  return p.at(-1)?.clase === 'fragil' ? 'Encima de lo frágil no.' : null;
}
export function pon(c: Bulto[], b: Bulto, hueco: number, pisos: number): boolean {
  if (pega(c, hueco, pisos)) return false;
  b.hueco = hueco; b.piso = pilaDe(c, hueco).length; b.suelta = 0;
  c.push(b);
  return true;
}
/** Quita un bulto, y lo que tenía encima baja un piso. */
export function quita(c: Bulto[], b: Bulto): void {
  const i = c.indexOf(b);
  if (i < 0) return;
  c.splice(i, 1);
  for (const o of c) if (o.hueco === b.hueco && o.piso > b.piso) o.piso--;
}

export const TARA = 760, CG = { alto: 0.58, z: 0.12 };
/** Masa total y centro de gravedad de la furgoneta con lo que lleva. */
export function reparto(c: Bulto[]): { kg: number; x: number; alto: number; z: number; giro: number } {
  let kg = TARA, x = 0, y = TARA * CG.alto, z = TARA * CG.z;
  for (const b of c) { const d = donde(b); kg += b.kg; x += b.kg * d.x; y += b.kg * d.y; z += b.kg * d.z; }
  x /= kg; y /= kg; z /= kg;
  let giro = TARA * (1.35 + (CG.z - z) ** 2);
  for (const b of c) giro += b.kg * (0.1 + (donde(b).z - z) ** 2);
  return { kg, x, alto: y, z, giro };
}

/** Lo que aguanta cada piso antes de empezar a correrse, en ges. El primero va encajado entre los laterales. */
const AGUANTE = [1.3, 0.3, 0.215];
/** Un instante de sacudida lateral. Devuelve lo que se ha caído. Antes de caer, un bulto se va corriendo: se ve y cruje. */
export function sacude(c: Bulto[], ges: number, cinchas: boolean, dt: number): Bulto[] {
  const caen: Bulto[] = [];
  for (const b of [...c].sort((a, d) => d.piso - a.piso)) {
    const sobra = Math.abs(ges) - AGUANTE[b.piso] * (cinchas ? 1.5 : 1);
    if (sobra > 0) b.suelta = Math.sign(ges) * Math.min(1, Math.abs(b.suelta) + sobra * dt * 9);
    else b.suelta -= Math.sign(b.suelta) * Math.min(Math.abs(b.suelta), dt * 0.12);
    if (Math.abs(b.suelta) >= 1) { caen.push(b); quita(c, b); }
  }
  return caen;
}
/** Un golpe: lo frágil se estropea y lo de arriba da un bote. */
export function golpe(c: Bulto[], fuerza: number): void {
  for (const b of c) {
    if (b.clase === 'fragil') b.daño = Math.min(1, b.daño + fuerza * 0.16);
    if (b.piso) b.suelta = Math.min(0.96, Math.abs(b.suelta) + fuerza * 0.1 * b.piso) * (Math.sign(b.suelta) || 1);
  }
}
