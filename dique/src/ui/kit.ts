/** The few pieces every panel is made of. They return text; town.ts puts it on screen. */
export const esc = (t: string) => t.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]!);
export const button = (act: string, label: string, o: { v?: string | number; on?: boolean; off?: boolean; kind?: 'main' | 'warn'; title?: string } = {}) => `<button data-a="${act}"${o.v !== undefined ? ` data-v="${esc(String(o.v))}"` : ''} class="${o.on ? 'on ' : ''}${o.kind ?? ''}"${o.on !== undefined ? ` aria-pressed="${o.on}"` : ''}${o.off ? ' disabled' : ''}${o.title ? ` title="${esc(o.title)}"` : ''}>${label}</button>`;
/** Icons on a 24 x 24 grid: thick ink and a flat colour inside. */
const ICON = { back: ['M15 5l-7 7 7 7', 'none'], pause: ['M7 5h3v14H7zM14 5h3v14h-3z', '#fffaf0'], play: ['M7 5l12 7-12 7z', '#8fcf55'] };
export const icon = (k: keyof typeof ICON) => `<svg viewBox="0 0 24 24" aria-hidden="true" style="--fill:${ICON[k][1]}"><path d="${ICON[k][0]}"/></svg>`;
