// Run the exported WebAssembly game headlessly with controlled pack timing.
// Usage after a web build: node tests/web_menus.cjs [export directory] [web_menus|computer_speed|nitrox|touch_controls]
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const read = file => fs.readFileSync(path.join(process.argv[2] || 'dist/run', file));
const suite = process.argv[3] || 'web_menus';
// The upgrade runner invokes each phase in a new in-memory filesystem.
const phase = process.argv[4];
const upgrade = suite === 'web_upgrade' && ['seed', 'race', 'reload'].includes(phase);
const controls = {profile_recovery:'Profile recovery 114 checks, 0 failures', nitrox:'Nitrox input: 0 failures', touch_controls:'Touch controls: 0 failures'};
if (!upgrade && !['web_menus', 'computer_speed', ...Object.keys(controls)].includes(suite)) throw new Error('Unknown suite');
const speedTest = suite === 'computer_speed';
const expected = controls[suite] ? controls[suite] : upgrade ? 'UPGRADE PASS ' + phase : speedTest ? 'Computer speed failures=0' : 'WEB MENU TEST failures=0';
const noop = () => {};
const events = {addEventListener: noop, removeEventListener: noop};
const canvas = {...events, id: 'canvas', style: {}, focus: noop};
const web = {
  ...events, console, WebAssembly, TextDecoder, TextEncoder, URL, performance,
  crypto: require('node:crypto').webcrypto, setTimeout, clearTimeout,
  requestAnimationFrame: fn => setTimeout(() => fn(performance.now()), 16),
  cancelAnimationFrame: clearTimeout, navigator: {language: 'en', userAgent: 'Web QA'},
  location: {href: 'http://localhost/'}, document: {...events, getElementById: () => canvas},
  raceitupLifecycle: {watchPage(notify) { web.lifecycle = notify; return {remove() { delete web.lifecycle; }}; }},
  raceitupAssets: {fleet: 0.3, tracks: 0.2, retry(name) { this[name] = 0; }},
};
if (speedTest || upgrade || controls[suite]) web.raceitupAssets.fleet = web.raceitupAssets.tracks = 1;
web.window = web.self = web;

async function test() {
  vm.runInNewContext(read('index.js').toString(), web, {filename: 'index.js'});
  let passed = false, errors = false;
  const engine = await web.Godot({
    wasmBinary: read('index.wasm'), noInitialRun: true, locateFile: file => file,
    print(line) {
      console.log(line);
      if (line === expected) passed = true;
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
  engine.copyToFS('/test.gd', fs.readFileSync(path.join(__dirname, suite + '.gd')));
  if (upgrade) {
    const target = fs.readFileSync(path.join(__dirname, '../game/project.godot'), 'utf8').match(/^config\/version="([^"]+)"/m)[1];
    engine.copyToFS('/target-version', Buffer.from(target));
    engine.copyToFS('/previous-version', Buffer.from(process.env.PREVIOUS || '0.9.9'));
    engine.copyToFS('/phase', Buffer.from(phase));
    if (phase !== 'seed') engine.copyToFS('/previous.json', fs.readFileSync(0));
  }
  engine.callMain(['--headless', '--script', '/test.gd', '--main-pack', 'index.pck']);
}

setTimeout(() => { console.error('Web menu test timed out'); process.exit(1); }, 30000);
test().catch(error => { console.error(error); process.exit(1); });
