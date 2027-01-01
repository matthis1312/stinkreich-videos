// usage: node tests/render/render.mjs <scene.json> <outDir> <shots.json|name,name> [threeDir]
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const [scenePath, outDir, selection, threeDir] = process.argv.slice(2);
const here = path.dirname(new URL(import.meta.url).pathname);
const three = threeDir || process.env.THREE_DIR;
const allShots = JSON.parse(fs.readFileSync(path.join(here, 'shots.json'), 'utf8'));
const shots = selection.endsWith('.json') ? JSON.parse(fs.readFileSync(selection, 'utf8')) : Object.fromEntries(selection.split(',').map(n => [n, allShots[n]]));
// Sheets of models (grid.js) may show several scenes and pictures next to each other
const local = new Set(Object.values(shots).flatMap(s => [...(s?.scenes || []), ...(s?.items || []).map(i => i.image).filter(Boolean)]));
const types = { '.png': 'image/png', '.jpg': 'image/jpeg', '.webp': 'image/webp', '.js': 'text/javascript', '.json': 'application/json', '.html': 'text/html' };
const server = http.createServer((request, response) => {
  const url = decodeURIComponent(request.url.split('?')[0]);
  let file;
  if (url === '/') { response.writeHead(200, { 'content-type': 'text/html' }); return response.end(`<!doctype html><style>body{margin:0;background:#000}</style><script type="importmap">{"imports":{"three":"/three/build/three.module.js","three/addons/":"/three/examples/jsm/"}}</script><script type="module">import(JSON.parse(decodeURIComponent(location.hash.slice(1))).items ? '/grid.js' : '/viewer.js').catch(e => setTimeout(() => { throw e; }))</script>`); }
  if (url.startsWith('/three/')) file = path.join(three, url.slice(7));
  else if (/^\/\w+\.js$/.test(url)) file = path.join(here, url.slice(1));
  else if (url.startsWith('/local/')) { const wanted = url.slice(7); if (local.has(wanted)) file = wanted; }
  else if (url.startsWith('/scene/')) file = scenePath + url.slice(6);
  else if (url.startsWith('/scene')) file = scenePath + url.slice(6);
  if (!file || !fs.existsSync(file)) { response.writeHead(404); return response.end(); }
  response.writeHead(200, { 'content-type': types[path.extname(file)] || 'application/octet-stream' });
  fs.createReadStream(file).pipe(response);
});
await new Promise(r => server.listen(0, r));
const port = server.address().port;
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
fs.mkdirSync(outDir, { recursive: true });
for (const [name, shot] of Object.entries(shots)) {
  if (!shot) { console.log('unknown shot', name); continue; }
  const size = shot.size || [1280, 720];
  const page = await browser.newPage({ viewport: { width: size[0], height: size[1] } });
  let failed;
  const failure = new Promise((_, reject) => { failed = reject; });
  failure.catch(() => {});
  page.on('pageerror', e => { console.log(name, 'error', e.message); failed(e); });
  page.on('console', m => { if (m.type() === 'error') console.log(name, m.text()); });
  const started = Date.now();
  await page.goto(`http://localhost:${port}/#${encodeURIComponent(JSON.stringify({ ...shot, size, scene: '/scene' }))}`);
  await Promise.race([failure, page.waitForFunction(() => document.title === 'done', null, { timeout: 110000 })]).catch(() => {});
  await page.screenshot({ path: path.join(outDir, name + '.png') });
  console.log(name, ((Date.now() - started) / 1000).toFixed(1) + 's');
  await page.close();
}
await browser.close();
server.close();
