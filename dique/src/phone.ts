/** Inside the app: what the game asks the phone for. In a browser there is no phone and `phone` is null. */
export type Hello = { save?: string | null; muted?: boolean; top?: number; bottom?: number; still?: boolean };
declare global { interface Window { Movil?: { postMessage: (t: string) => void }; diqueStart?: (h: Hello) => void } }
type Ask = { t: 'ready' | 'exit' } | { t: 'save'; s: string | null; day: number } | { t: 'copy' | 'ver'; s: string } | { t: 'mute'; v: boolean };
export const phone = window.Movil ? { ask: (a: Ask) => window.Movil!.postMessage(JSON.stringify(a)) } : null;
