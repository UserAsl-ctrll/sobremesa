// Una sola página con todo dentro, donde la app la busca: assets/cencellada/index.html. `npm run dev` además la sirve y la rehace al guardar.
import { build, context } from 'esbuild';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
const out = '../assets/cencellada', b64 = (f) => readFileSync(`node_modules/@fontsource/${f}`).toString('base64');
const letra = (n, p, f) => `@font-face{font-family:'${n}';font-weight:${p};src:url(data:font/woff2;base64,${b64(f)}) format('woff2')}`;
const letras = [letra('Overpass', 700, 'overpass/files/overpass-latin-700-normal.woff2'), letra('Overpass', 900, 'overpass/files/overpass-latin-900-normal.woff2'), letra('Courier Prime', 400, 'courier-prime/files/courier-prime-latin-400-normal.woff2'), letra('Courier Prime', 700, 'courier-prime/files/courier-prime-latin-700-normal.woff2')].join('\n');
const pagina = { name: 'pagina', setup(b) { b.onEnd((r) => { if (r.errors.length) return; const css = letras + readFileSync('src/estilo.css', 'utf8'), html = readFileSync('index.html', 'utf8'); mkdirSync(out, { recursive: true }); writeFileSync(`${out}/index.html`, html.replace('/*css*/', () => css).replace('/*js*/', () => r.outputFiles[0].text.replaceAll('</script', '<\\/script'))); }); } };
const o = { entryPoints: ['src/main.ts'], bundle: true, minify: true, format: 'iife', target: 'es2020', write: false, charset: 'utf8', plugins: [pagina], logLevel: 'info', legalComments: 'none' };
if (process.argv.includes('--serve')) { const c = await context(o); await c.watch(); const s = await c.serve({ servedir: out, port: 5174 }); console.log(`http://localhost:${s.port}`); } else await build(o);
