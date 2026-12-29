// Run the exported WebAssembly game headlessly with controlled pack timing.
// Usage after a web build: node tests/web_menus.cjs [export directory]
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const read = file => fs.readFileSync(path.join(process.argv[2] || 'dist/run', file));
const noop = () => {};
const events = {addEventListener: noop, removeEventListener: noop};
const canvas = {...events, id: 'canvas', style: {}, focus: noop};
const web = {
  ...events, console, WebAssembly, TextDecoder, TextEncoder, URL, performance,
  crypto: require('node:crypto').webcrypto, setTimeout, clearTimeout,
  requestAnimationFrame: fn => setTimeout(() => fn(performance.now()), 16),
  cancelAnimationFrame: clearTimeout, navigator: {language: 'en', userAgent: 'Web QA'},
  location: {href: 'http://localhost/'}, document: {...events, getElementById: () => canvas},
  raceitupAssets: {fleet: 0.3, tracks: 0.2, retry(name) { this[name] = 0; }},
};
web.window = web.self = web;

async function test() {
  vm.runInNewContext(read('index.js').toString(), web, {filename: 'index.js'});
  let passed = false, errors = false;
  const engine = await web.Godot({
    wasmBinary: read('index.wasm'), noInitialRun: true, locateFile: file => file,
    print(line) {
      console.log(line);
      if (line === 'WEB MENU TEST failures=0') passed = true;
    },
    printErr(line) {
      if (/ERROR:|^FAIL /.test(line)) errors = true;
      if (!/Trying to play stream|at: start_sample_playback/.test(line)) console.error(line);
    },
  });
  await engine.initFS([]);
  engine.initConfig({locale: 'en', canvas, canvasResizePolicy: 0,
    onExit: code => process.exit(code || Number(!passed || errors))});
  for (const name of ['index', 'fleet', 'tracks']) {
    engine.copyToFS('/' + name + '.pck', read(name + '.pck'));
  }
  engine.copyToFS('/test.gd', fs.readFileSync(path.join(__dirname, 'web_menus.gd')));
  engine.callMain(['--headless', '--script', '/test.gd', '--main-pack', 'index.pck']);
}

setTimeout(() => { console.error('Web menu test timed out'); process.exit(1); }, 30000);
test().catch(error => { console.error(error); process.exit(1); });
