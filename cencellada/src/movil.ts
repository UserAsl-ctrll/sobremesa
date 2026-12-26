/** Dentro de la app, lo que el juego le pide al móvil. En un navegador no hay móvil: se guarda en el propio navegador. */
export type Hola = { save?: string | null; marks?: string | null; muted?: boolean; bottom?: number };
type Pide = { t: 'ready' | 'exit' } | { t: 'save'; s: string | null; day: number } | { t: 'marks'; s: string } | { t: 'mute'; v: boolean } | { t: 'buzz'; v: number };
declare global { interface Window { Movil?: { postMessage: (t: string) => void }; cencelladaStart?: (h: Hola) => void; cencellada?: unknown } }
export const enMovil = !!window.Movil;
export function pide(a: Pide): void {
  if (window.Movil) { window.Movil.postMessage(JSON.stringify(a)); return; }
  try { if (a.t === 'save') a.s === null ? localStorage.removeItem('cencellada') : localStorage.setItem('cencellada', a.s); if (a.t === 'marks') localStorage.setItem('cencellada_marcas', a.s); } catch { /* sin sitio donde guardar */ }
  if (a.t === 'buzz') navigator.vibrate?.(a.v);
}
export const deCasa = (): Hola => { try { return { save: localStorage.getItem('cencellada'), marks: localStorage.getItem('cencellada_marcas') }; } catch { return {}; } };
