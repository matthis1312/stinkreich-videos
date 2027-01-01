// node render.mjs <jobs.json>     jobs: [{ page: "sheet" | "view", out, size, ... }]
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright');
const here = path.dirname(new URL(import.meta.url).pathname), three = process.env.THREE_DIR;
const jobs = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const files = new Set(jobs.map(j => j.file));
const types = { '.js': 'text/javascript', '.json': 'application/json' };
const server = http.createServer((request, response) => {
  const url = decodeURIComponent(request.url.split('?')[0]);
  if (url.startsWith('/page/')) { response.writeHead(200, { 'content-type': 'text/html' }); return response.end(`<!doctype html><script type="importmap">{"imports":{"three":"/three/build/three.module.js"}}</script><script type="module">import('/${url.slice(6)}.js').catch(e => setTimeout(() => { throw e; }))</script>`); }
  let file;
  if (url.startsWith('/three/')) file = path.join(three, url.slice(7));
  else if (/^\/\w+\.js$/.test(url)) file = path.join(here, url.slice(1));
  else if (url.startsWith('/file/') && files.has(url.slice(6))) file = url.slice(6);
  if (!file || !fs.existsSync(file)) { response.writeHead(404); return response.end(); }
  response.writeHead(200, { 'content-type': types[path.extname(file)] || 'application/octet-stream' });
  fs.createReadStream(file).pipe(response);
});
await new Promise(r => server.listen(0, r));
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
for (const job of jobs) {
  const page = await browser.newPage({ viewport: { width: job.size[0], height: job.size[1] } });
  let failed; const failure = new Promise((_, reject) => { failed = reject; }); failure.catch(() => {});
  page.on('pageerror', e => { console.log(job.out, 'error', e.message); failed(e); });
  await page.goto(`http://localhost:${server.address().port}/page/${job.page}#${encodeURIComponent(JSON.stringify(job))}`);
  await Promise.race([failure, page.waitForFunction(() => document.title === 'done', null, { timeout: 110000 })]).catch(() => {});
  await page.screenshot({ path: job.out }); await page.close();
}
await browser.close(); server.close();
