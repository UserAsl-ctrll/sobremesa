/** Dentro de la app, lo que el juego le pide al móvil. En un navegador no hay móvil: se guarda en el propio navegador. */
export type Hola = { save?: string | null; muted?: boolean };
type Pide = { t: 'ready' | 'exit' } | { t: 'save'; s: string; copa: string } | { t: 'mute'; v: boolean } | { t: 'buzz'; v: number };
declare global { interface Window { Movil?: { postMessage: (t: string) => void }; gravillaStart?: (h: Hola) => void; gravilla?: unknown } }
export const enMovil = !!window.Movil;
export function pide(a: Pide): void {
  if (window.Movil) { window.Movil.postMessage(JSON.stringify(a)); return; }
  try { if (a.t === 'save') localStorage.setItem('gravilla', a.s); } catch { /* sin sitio donde guardar */ }
  if (a.t === 'buzz') navigator.vibrate?.(a.v);
}
export const deCasa = (): Hola => { try { return { save: localStorage.getItem('gravilla') }; } catch { return {}; } };
