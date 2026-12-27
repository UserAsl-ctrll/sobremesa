/** Números como se escriben aquí, y los que cambian de una partida a otra. Lo usan los dos libros de retos. */
export const dec = (n: number, d = 2) => Math.round(n * 10 ** d) / 10 ** d;
/** Tres cifras, que es lo que se lee de un aparato. */
export const tidy = (n: number) => (n === 0 ? 0 : dec(n, Math.max(0, 3 - Math.ceil(Math.log10(Math.abs(n))))));
export const es = (n: number) => String(tidy(n)).replace('.', ',');
export const neg = (n: number) => (n < 0 ? `(−${es(-n)})` : es(n));
/** Un dato que da un aparato, sin circuito que resolver. */
export const dato = (id: string, name: string, val: number, unit: string) => ({ id, name, val, unit });
/** Un número distinto en cada partida, de una lista. */
export const vary = <T>(seed: number, l: T[]): T => l[Math.floor(Math.abs(Math.sin(seed * 12.9898) * 43758.5453) % l.length)];
export const opt = (l: number[], unit: (v: number) => string) => l.map((v) => ({ v, name: unit(v) }));
export const ohms = (v: number) => (v >= 1000 ? `${dec(v / 1000, 1)} kΩ` : `${v} Ω`);
export const amps = (v: number) => (v < 1 ? `${Math.round(v * 1000)} mA` : `${dec(v, 1)} A`);
export const mm2 = (v: number) => `${v} mm²`;
/** Un número como se escribe aquí: con punto en los miles. */
export const big = (n: number) => Math.round(n).toLocaleString('es');
