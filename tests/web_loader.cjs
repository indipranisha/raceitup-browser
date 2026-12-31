// Test the real loader with and without streaming and reject damaged packs.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const {webcrypto:crypto, createHash} = require('node:crypto');
const html = fs.readFileSync('dist/run/index.html','utf8');
assert.doesNotMatch(html, /pulse\.php|<script[^>]*src=["'](?:https?:)?\/\//i);
assert.match(html, /connect-src 'self' blob:/);
assert.match(html, /name="referrer" content="no-referrer"/);
const bytes = Uint8Array.of(5,1,3,9);
const hash = createHash('sha256').update(bytes).digest('hex');
const packs = {index:{bytes:bytes.length,hash}};
let response;
const ctx = {
  window:{crypto}, crypto, packs, gameFile:p=>p, fetch:async path=>{
    assert.equal(path,'index.pck');
    return response;
  }
};
vm.runInNewContext(html.slice(html.indexOf('async function readPack'),html.indexOf('async function loadExtra')),ctx);
const read = () => ctx.readPack('index',()=>{},'reload');
(async()=>{
  for (const streaming of [true,false]) {
    const set = data => {response = streaming ? new Response(data) : {ok:true,body:null,arrayBuffer:async()=>data.buffer};};
    set(bytes);
    assert.deepEqual([...await read()],[...bytes]);
    set(bytes.slice(1));
    await assert.rejects(read,/Incomplete/);
    set(new Uint8Array(5));
    await assert.rejects(read,/Oversized|Incomplete/);
    set(new Uint8Array(4));
    await assert.rejects(read,/Mismatched/);
  }
  console.log('PASS streaming, compatibility fallback, size, digest and privacy policy');
})().catch(e=>{console.error(e);process.exitCode=1});

// Simulate an older iOS media-query listener, backgrounding, bfcache restore
// and the storage errors that arrive after Godot has returned from save().
{
  const events = new Map();
  const listen = {
    addEventListener: (name, fn) => events.set(name, fn),
    removeEventListener: (name, fn) => { if (events.get(name) === fn) events.delete(name); },
  };
  const media = {
    addListener: fn => events.set('rotate', fn),
    removeListener: fn => listen.removeEventListener('rotate', fn),
  };
  const label = {}, dismiss = {};
  const warning = {hidden:true, querySelector: name => name === 'span' ? label : dismiss};
  const env = {window:listen, config:{}, matchMedia:()=>media, document:{...listen,
    getElementById:id => {assert.equal(id,'save-warning'); return warning;}}};
  vm.runInNewContext(html.slice(html.indexOf('window.raceitupLifecycle ='),html.indexOf('// A pack is ready')),env);
  const seen = [];
  const watcher = listen.raceitupLifecycle.watchPage(event => seen.push(event));
  events.get('rotate')();
  env.document.hidden = true;
  events.get('visibilitychange')();
  events.get('pagehide')();
  env.document.hidden = false;
  events.get('pageshow')();
  assert.deepEqual(seen, ['rotate','hidden','hidden','visible']);
  watcher.remove();
  assert.equal(events.size, 0);
  env.config.onPrint('IndexedDB not available: test');
  assert.equal(warning.hidden, false);
  assert.match(label.textContent, /session/);
  dismiss.onclick();
  assert.equal(warning.hidden, true);
  env.config.onPrintError('Failed to save IDB file system: test');
  assert.equal(warning.hidden, false);
  assert.match(label.textContent, /unsaved/);
  console.log('PASS lifecycle, listener cleanup and storage warnings');
}
