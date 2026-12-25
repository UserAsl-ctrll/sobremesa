/** The few pieces every panel is made of. They return text; ui.ts puts it on screen. */
import { RES_INFO, type Bag, type Res } from '../sim/data.ts';

export const esc = (t: string) => t.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]!);
export const num = (n: number, d = 0) => n.toFixed(d).replace('.', ',');
export const pct = (n: number) => `${Math.round(n * 100)} %`;
export const dot = (r: Res) => `<i class="dot" style="background:${RES_INFO[r].color}"></i>`;
export const bag = (b: Bag) => (Object.keys(b) as Res[]).map((r) => `<span class="res">${dot(r)}${num(b[r]!)} ${RES_INFO[r].name.toLowerCase()}</span>`).join('') || '<span class="dim">Nada</span>';
export const button = (act: string, label: string, o: { v?: string | number; on?: boolean; off?: boolean; kind?: 'main' | 'warn'; title?: string } = {}) => `<button data-a="${act}"${o.v !== undefined ? ` data-v="${esc(String(o.v))}"` : ''} class="${o.on ? 'on ' : ''}${o.kind ?? ''}"${o.on !== undefined ? ` aria-pressed="${o.on}"` : ''}${o.off ? ' disabled' : ''}${o.title ? ` title="${esc(o.title)}"` : ''}>${label}</button>`;
export const choice = (act: string, list: readonly string[], on: number, label: string) => `<div class="seg" role="group" aria-label="${esc(label)}">${list.map((t, i) => button(act, t, { v: i, on: i === on })).join('')}</div>`;
export const slider = (act: string, label: string, v: number, lo: number, hi: number, step: number, show: string, hint = '') => `<label class="sl"><span>${label}<b>${show}</b></span><input type="range" data-a="${act}" min="${lo}" max="${hi}" step="${step}" value="${v}" aria-label="${esc(label)}">${hint ? `<small>${hint}</small>` : ''}</label>`;
export const stepper = (act: string, label: string, n: number, hint: string) => `<div class="st"><span>${label}<small>${hint}</small></span>${button(act, '−', { v: -1, title: `Menos: ${label}` })}<b>${n}</b>${button(act, '+', { v: 1, title: `Más: ${label}` })}</div>`;
export const bar = (label: string, v: number, bad: boolean, show = pct(v)) => `<div class="bar${bad ? ' bad' : ''}"><span>${label}<b>${show}</b></span><i><i style="width:${Math.max(0, Math.min(100, v * 100))}%"></i></i></div>`;
export const head = (t: string, sub = '') => `<header><div><h2>${t}</h2>${sub ? `<p>${sub}</p>` : ''}</div>${button('close', '✕', { title: 'Cerrar' })}</header>`;
export const part = (t: string, body: string) => `<section><h3>${t}</h3>${body}</section>`;
const P: Record<string, string> = {
  back: 'M11 3L5 9l6 6', build: 'M3 13l7-7 3 3-7 7H3zM11 3l5 5', economy: 'M3 16V9h3v7M8 16V4h3v12M13 16v-5h3v5', fleet: 'M2 5h9v7H2zM11 8h4l2 2v2h-6M5 15a1 1 0 100-3 1 1 0 000 3M14 15a1 1 0 100-3 1 1 0 000 3', people: 'M6 8a2 2 0 100-4 2 2 0 000 4M13 9a2 2 0 100-4 2 2 0 000 4M2 15c0-3 2-5 4-5s4 2 4 5M11 15c0-2 1-4 3-4s3 2 3 4', laws: 'M9.5 3v13M5 16h9M3 6h13M3 6l-1.5 5h4L4 6M15 6l-1.500 5h4L16 6', rival: 'M2 16h15M3 16V9l3-2v9M8 16V5l4-3v14M14 16V8l2.500 2v6', lab: 'M7 3h5M8 3v5l-4 7h11l-4-7V3', zones: 'M3 3h5v5H3zM11 3h5v5h-5zM3 11h5v5H3zM11 11h5v5h-5z', layers: 'M9 3l7 4-7 4-7-4zM2 11l7 4 7-4', pause: 'M6 4v11M12 4v11', play: 'M6 4l8 5-8 5z', sound: 'M3 7h3l4-3v11l-4-3H3zM13 7c1 1 1 4 0 5', mute: 'M3 7h3l4-3v11l-4-3H3zM13 7l4 5M17 7l-4 5',
};
export const icon = (k: string) => `<svg viewBox="0 0 19 19" aria-hidden="true"><path d="${P[k]}"/></svg>`;
