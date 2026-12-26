// Puts the readable sources in src/ into one page: node build.mjs
import { readFileSync as r, writeFileSync as w } from 'fs';
const d = new URL('.', import.meta.url).pathname, s = f => r(d + 'src/' + f, 'utf8').trim();
let h = s('page.html');
for (const [k, v] of [['FILM', s('film.js')], ['CARVE', s('carve.js')], ['MAIN', s('main.js').replace('/*PATH*/[]', s('path.json'))]]) h = h.replace(`/*${k}*/`, () => v);
w(d + 'index.html', h + '\n'); console.log('index.html', (h.length / 1024).toFixed(0) + ' KB');
