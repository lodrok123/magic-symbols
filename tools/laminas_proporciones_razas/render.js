// Pinta las láminas descritas en un JSON (lo escribe generar.py). Uso: node render.js laminas.json
// Sirve el repositorio y three.js por http en local y abre pagina.html en Chromium sin ventana (Playwright).
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const AQUI = __dirname, REPO = path.resolve(AQUI, '..', '..');
const THREE_DIR = path.dirname(path.dirname(require.resolve('three')));       // .../node_modules/three
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.glb': 'model/gltf-binary', '.json': 'application/json' };
const servidor = http.createServer((req, res) => {
  const u = decodeURIComponent(req.url.split('?')[0]);
  const f = u.startsWith('/repo/') ? path.join(REPO, u.slice(6)) : u.startsWith('/node_modules/three/') ? path.join(THREE_DIR, u.slice(20)) : path.join(AQUI, u);
  fs.readFile(f, (e, d) => { if (e) { res.writeHead(404); res.end(); return; } res.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream' }); res.end(d); });
});
servidor.listen(0, '127.0.0.1', async () => {
  try {
    const specs = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
    const b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
    const p = await b.newPage();
    p.on('pageerror', e => console.log('ERROR de página:', e.message));
    await p.goto('http://127.0.0.1:' + servidor.address().port + '/pagina.html'); await p.waitForFunction('window.listo === true');
    for (const s of specs) {
      await p.evaluate(s => window.lamina(s), s);
      const datos = await p.evaluate(() => document.getElementById('out').toDataURL('image/png'));
      fs.mkdirSync(path.dirname(s.salida), { recursive: true });
      fs.writeFileSync(s.salida, Buffer.from(datos.split(',')[1], 'base64')); console.log('escrita', path.relative(REPO, s.salida));
    }
    await b.close();
  } catch (e) { console.error(e); process.exitCode = 1; }
  servidor.close();
});
