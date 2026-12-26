import test from 'node:test';
import assert from 'node:assert/strict';
import { Camera, LEAST, MOST } from '../src/render/camera.ts';

const cam = (dpr = 3) => { const c = new Camera(); c.dpr = dpr; c.w = 390 * dpr; c.h = 844 * dpr; c.zoom = 1.5 * dpr; return c; };
test('el zoom sigue a los dedos: cualquier escala, sin saltos', () => { const c = cam(); for (let k = 0; k < 40; k++) { const was = c.zoom; c.zoomAt(c.zoom * 0.985, 500, 900); assert.ok(Math.abs(c.zoom / was - 0.985) < 1e-9 || c.zoom === LEAST * 3); } });
test('lo que hay bajo los dedos no se mueve', () => { const c = cam(), at = (): [number, number] => [300 / c.zoom + c.left, 1400 / c.zoom + c.top], a = at(); c.zoomAt(c.zoom * 1.37, 300, 1400); const b = at(); assert.ok(Math.abs(a[0] - b[0]) < 1.5 && Math.abs(a[1] - b[1]) < 8, `${a} ${b}`); });
test('los topes son los mismos en todos los móviles', () => { for (const d of [1, 1.5, 2, 3]) { const c = cam(d); c.zoomAt(1e-3, 0, 0); assert.equal(c.zoom, LEAST * d); c.zoomAt(99, 0, 0); assert.equal(c.zoom, MOST * d); } });
test('la rueda y las teclas llegan poco a poco', () => { const c = cam(); c.ease(1.3, 585, 1266); let n = 0, most = 0; while (c.to && n++ < 200) { const was = c.zoom; c.glide(1 / 60); most = Math.max(most, c.zoom / was - 1); } assert.equal(c.to, null); assert.ok(Math.abs(c.zoom - 4.5 * 1.3) < 1e-6); assert.ok(most < 0.08, `${most}`); });
