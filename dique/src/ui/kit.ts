/** The few pieces every panel is made of. They return text; ui.ts puts it on screen. */
import { RES_INFO, type Bag, type Res } from '../sim/data.ts';

export const esc = (t: string) => t.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]!);
/** A sentence whose figures stay with their unit. */
export const line = (t: string) => esc(t).replace(/(\d) (h|días?|%)/g, '$1\u00a0$2');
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
/** Thin line icons on a 24 x 24 grid. */
const P: Record<string, string> = {
  back: 'M15 5l-7 7 7 7', exit: 'M13 4h6v16h-6M9.500 8L5.500 12l4 4M5.500 12H15', frame: 'M4 8V5.500A1.500 1.500 0 015.500 4H8M16 4h2.500A1.500 1.500 0 0120 5.500V8M20 16v2.500a1.500 1.500 0 01-1.500 1.500H16M8 20H5.500A1.500 1.500 0 014 18.500V16M9 9h6a2 2 0 012 2v2a2 2 0 01-2 2H9a2 2 0 01-2-2v-2a2 2 0 012-2z',
  pause: 'M7 5h3v14H7zM14 5h3v14h-3z', play: 'M7 5l12 7-12 7z', fast: 'M4 6.500l8 5.500-8 5.500zM12 6.500l8 5.500-8 5.500z', build: 'M9.500 6.500C11 4.500 13.500 3.500 16 4l-1.500 2.500 3 3L20 8.500c.4 1.500 0 3-1 4l-2.500-1-2-2L6.200 18.300a1.600 1.600 0 01-2.400-2.300L12.300 8z', wall: 'M3 5h18v14H3zM3 9.700h18M3 14.300h18M9 5v4.700M15 5v4.700M6 9.700v4.600M12 9.700v4.600M18 9.700v4.600M9 14.300V19M15 14.300V19', road: 'M7.500 4L3 20M16.500 4L21 20M12 4v3M12 10.500v3M12 17v3',
  laws: 'M12 4v16M8 20h8M5 7l7-1.500L19 7M5 7l-3 7a3 3 0 006 0zM19 7l-3 7a3 3 0 006 0z', bolt: 'M13 3L5 13.500h6L10 21l8-10.500h-6z', drop: 'M12 3.500c3.500 4.200 6 7.300 6 10.500a6 6 0 01-12 0c0-3.200 2.500-6.300 6-10.500z', food: 'M3 12h18c-.4 3.500-2.300 6-5 7.500H8C5.300 18 3.400 15.500 3 12zM9 8.500c-1.200-1.200 1-2 0-3.500M13.500 8.500c-1.200-1.200 1-2 0-3.500', leaf: 'M6 18C3.500 9.500 9 4.500 20 4c.5 11-5 16.500-14 14zM4 20.500C6.500 15 10 11.500 14.500 9.500', clock: 'M12 21a9 9 0 100-18 9 9 0 000 18zM12 7v5l3.500 2',
  people: 'M9 11a3.200 3.200 0 100-6.400A3.200 3.200 0 009 11zM3 19c0-3.500 2.700-6 6-6s6 2.500 6 6M16 11.500a2.700 2.700 0 10-1-5.200M17.500 13.700c2.200.6 3.500 2.600 3.500 5.300', economy: 'M4 8l8-4 8 4v8l-8 4-8-4zM4 8l8 4 8-4M12 12v8', fleet: 'M2 7h12v10H2zM14 10h4l3 3v4h-7M6.500 19.500a2 2 0 100-4 2 2 0 000 4zM17 19.500a2 2 0 100-4 2 2 0 000 4z', canal: 'M3 8c2-2 4-2 6 0s4 2 6 0 4-2 6 0M3 13c2-2 4-2 6 0s4 2 6 0 4-2 6 0M3 18c2-2 4-2 6 0s4 2 6 0 4-2 6 0', zones: 'M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z',
  world: 'M12 21a9 9 0 100-18 9 9 0 000 18zM3 12h18M12 3c3.500 3.500 3.500 14.500 0 18M12 3c-3.500 3.500-3.500 14.500 0 18', rival: 'M3 20h18M4 20V11l4-2.500V20M9.500 20V8L14 4.500V20M16 20v-9l4 2.500V20', corp: 'M4 20h16M7 20V9l5-5.500L17 9v11M10 12h4M10 15.500h4M12 3.500V1.500', wreck: 'M3 14h18l-3 6H6zM7 14V9h6v5M10 9V4M13 14l5-6', lighthouse: 'M9 20l1-11h4l1 11zM10 9V5.500L12 4l2 1.500V9M4 5.500l3 1.200M20 5.500l-3 1.200M6 20h12', fishery: 'M3 12c4-6 10-6 14 0-4 6-10 6-14 0zM17 12l4-3.500v7zM7.500 11h.01', dique: 'M4 20v-8l8-7 8 7v8zM10 20v-5h4v5',
  todo: 'M4 6.500l1.500 1.500L8 5M4 12.500l1.500 1.500L8 11M4 18.500l1.500 1.500L8 17M12 6.500h8M12 12.500h8M12 18.500h8',
  memory: 'M8 20V9a4 4 0 018 0v11M4 20h16M10.500 11h3M10.500 14h3',
  chief: 'M12 3c-5 0-7 4-7 9v8h14v-8c0-5-2-9-7-9zM8 13a4 4 0 018 0v4H8zM10 13.500h.01M14 13.500h.01',
  camp: 'M3 20h18M12 5L4 20M12 5l8 15M12 5l-2-2M12 5l2-2M12 13l-3 7M12 13l3 7',
  wild: 'M6 3c0 6-1 11-3 17M12 3c0 7-.5 12-2 18M18 3c.500 6 0 12-1 18', codex: 'M4 5c3-1 6-1 8 1 2-2 5-2 8-1v14c-3-1-6-1-8 1-2-2-5-2-8-1zM12 6v14', games: 'M5 4h11l3 3v13H5zM8 4v5h7V4M8 20v-6h8v6', lab: 'M9 3h6M10 3v6l-5 9a2 2 0 001.800 3h10.400A2 2 0 0019 18l-5-9V3M7.500 15h9', layers: 'M12 4l9 5-9 5-9-5zM3 14l9 5 9-5', turn: 'M5 12a7 7 0 0112-5l2 2M19 4v5h-5M19 12a7 7 0 01-12 5l-2-2M5 20v-5h5', sound: 'M4 9h4l5-4v14l-5-4H4zM16.500 9c1.500 1.800 1.500 4.200 0 6M19 6.500c3 3.300 3 7.700 0 11', mute: 'M4 9h4l5-4v14l-5-4H4zM16.500 9.500l5 5M21.500 9.500l-5 5', pick: 'M12 21c4.500-5 7-8.300 7-11.500a7 7 0 10-14 0C5 12.700 7.500 16 12 21zM12 12a2.500 2.500 0 100-5 2.500 2.500 0 000 5z',
};
export const icon = (k: string) => `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="${P[k] ?? P.pick}"/></svg>`;
/** The tone of each section: the same colour in the menu, in its icon and in its bars. */
export const TONE: Record<string, string> = { valley: '#A5D96F', world: '#C4B3FF', corp: '#B9A6FF', rival: '#6FD0E8', people: '#FFA988', laws: '#F4CB62', economy: '#F0BC78', canal: '#5CC6E0', fleet: '#86D3C2', zones: '#EDA6C8', wild: '#FF9A7A', camp: '#FFB45A', chief: '#E8785A', memory: '#F3B7C3', codex: '#EADFC2', log: '#EADFC2', games: '#A9C6DA', lab: '#B7C3CC', pick: '#F6C95B' };
export const tone = (k: string) => `style="--tone:${TONE[k] ?? '#F6C95B'}"`;
/** A menu button with its icon, its name and its colour. */
export const tile = (act: string, v: string, name: string, call = false) => `<button data-a="${act}" data-v="${v}" ${tone(v)} class="${call ? 'call' : ''}">${icon(v === 'valley' ? 'leaf' : v)}${name}</button>`;
