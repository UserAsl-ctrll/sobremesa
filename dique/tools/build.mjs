// One page with everything inside, where the app looks for it: assets/dique/index.html. `npm run dev` also serves it and rebuilds on save.
import { build, context } from 'esbuild';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
// Mistakes in src/data/*.json stop here, in plain words.
const wrong = await build({ stdin: { contents: "import { faults } from './rules.ts'; import { driftFaults } from './drift.ts'; import { badCrops } from './soil.ts'; export default () => [...faults(), ...driftFaults(), ...badCrops()];", resolveDir: 'src/sim', loader: 'ts' }, bundle: true, format: 'esm', write: false }).then((r) => import(`data:text/javascript;base64,${Buffer.from(r.outputFiles[0].text).toString('base64')}`)).then((m) => m.default());
if (wrong.length) { console.error(`Datos con errores:\n${wrong.map((w) => `  ${w}`).join('\n')}`); process.exit(1); }
const out = '../assets/dique';
const page = { name: 'page', setup(b) { b.onEnd((r) => { if (r.errors.length) return; const css = readFileSync('src/style.css', 'utf8'), html = readFileSync('index.html', 'utf8'); mkdirSync(out, { recursive: true }); writeFileSync(`${out}/index.html`, html.replace('/*css*/', () => css).replace('/*js*/', () => r.outputFiles[0].text.replaceAll('</script', '<\\/script'))); }); } };
const o = { entryPoints: ['src/main.ts'], bundle: true, format: 'iife', target: 'es2019', write: false, charset: 'utf8', plugins: [page], logLevel: 'info' };
if (process.argv.includes('--serve')) { const c = await context(o); await c.watch(); const s = await c.serve({ servedir: out, port: 5173 }); console.log(`http://localhost:${s.port}`); } else await build(o);
