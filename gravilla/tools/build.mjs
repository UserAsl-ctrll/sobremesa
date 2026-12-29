// Una sola página con todo dentro, donde la app la busca: assets/gravilla/index.html. `npm run dev` además la sirve y la rehace al guardar.
import { build, context } from 'esbuild';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
const out = '../assets/gravilla', letra = () => `@font-face{font-family:Handjet;font-weight:400 800;size-adjust:128%;src:url(data:font/woff2;base64,${readFileSync('letra/handjet.woff2').toString('base64')}) format('woff2')}\n`;
const pagina = { name: 'pagina', setup(b) { b.onEnd((r) => { if (r.errors.length) return; mkdirSync(out, { recursive: true }); writeFileSync(`${out}/index.html`, readFileSync('index.html', 'utf8').replace('/*css*/', () => letra() + readFileSync('src/estilo.css', 'utf8')).replace('/*js*/', () => r.outputFiles[0].text.replaceAll('</script', '<\\/script'))); }); } };
const o = { entryPoints: ['src/main.ts'], bundle: true, minify: true, format: 'iife', target: 'es2020', write: false, charset: 'utf8', plugins: [pagina], logLevel: 'info', legalComments: 'none' };
if (process.argv.includes('--serve')) { const c = await context(o); await c.watch(); const s = await c.serve({ servedir: out, port: 5175 }); console.log(`http://localhost:${s.port}`); } else await build(o);
