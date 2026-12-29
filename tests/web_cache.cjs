// Exercise the exported service worker against real files, with in-memory
// CacheStorage and a counted file transport. No local server or profile needed.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const {createHash, webcrypto} = require('node:crypto');
const [previous, current = 'dist/run'] = process.argv.slice(2);
if (!previous) throw new Error('Supply the previous export directory');
const scope = 'https://example.invalid/run/';
const digest = buffer => createHash('sha256').update(buffer).digest('hex');
const entries = new Map();
const cache = {
  async keys(key) {
    return [...entries.keys()].filter(url => new URL(url).pathname === new URL(key).pathname)
      .map(url => ({url}));
  },
  async put(key, response) {
    entries.set(key, Buffer.from(await response.arrayBuffer()));
  },
  async match(key) {
    if (entries.has(key)) return new Response(entries.get(key));
  },
  async delete(request) { return entries.delete(request.url); },
};

function worker(dir) {
  const events = {};
  let truncate = false;
  const requests = [];
  const read = name => fs.readFileSync(path.join(dir, name));
  const manifest = JSON.parse(read('build.json'));
  const context = {
    URL, Response, crypto: webcrypto, btoa,
    self: {registration: {scope}, addEventListener(name, fn) { events[name] = fn; }},
    caches: {async open(name) { assert.equal(name, 'raceitup-files-v1-/run/'); return cache; }},
    async fetch(url, options) {
      assert.equal(typeof url, 'string', 'unexpected fallback');
      const name = new URL(url).pathname.split('/').pop();
      const bytes = read(name);
      requests.push(name);
      if (options.integrity) {
        assert.equal(options.integrity, 'sha256-' + createHash('sha256').update(bytes).digest('base64'));
      }
      return new Response(truncate ? bytes.subarray(0, 123) : bytes);
    },
  };
  vm.runInNewContext(read('cache-worker.js').toString(), context);
  async function load(name, refresh = false) {
    const navigate = name === 'index.html';
    const url = navigate ? scope : scope + name + '?v=' + manifest[name].sha256;
    const pending = [];
    let result;
    events.fetch({
      request: {url, method: 'GET', mode: navigate ? 'navigate' : 'cors',
        headers: new Headers(), cache: refresh ? 'reload' : 'default'},
      respondWith(response) { result = response; },
      waitUntil(promise) { pending.push(promise); },
    });
    assert.ok(result, name);
    const bytes = Buffer.from(await (await result).arrayBuffer());
    await Promise.all(pending);
    if (!truncate) assert.equal(digest(bytes), manifest[name].sha256, name);
    else assert.equal(bytes.length, 123);
  }
  async function visit() {
    requests.length = 0;
    await load('index.html');
    for (const name in manifest) {
      if (!['index.html', 'cache-worker.js'].includes(name)) await load(name);
    }
    return [...requests].sort();
  }
  async function retry() {
    const before = [...entries.keys()].sort();
    truncate = true;
    await load('index.pck');
    truncate = false;
    assert.deepEqual([...entries.keys()].sort(), before, 'interrupted pack replaced valid data');
    await load('index.pck', true);
    assert.ok(entries.has(scope + 'index.pck?v=' + manifest['index.pck'].sha256));
    assert.equal(entries.size, before.length);
  }
  return {visit, retry, manifest};
}

async function run() {
  const old = worker(previous);
  const next = worker(current);
  const first = await old.visit();
  assert.equal(first.length, Object.keys(old.manifest).length);
  assert.deepEqual(await old.visit(), ['build.json']);
  const changed = Object.keys(next.manifest).filter(name => name !== 'cache-worker.js'
    && old.manifest[name]?.sha256 !== next.manifest[name].sha256);
  assert.ok(changed.includes('index.pck'), 'expected different exports');
  const upgraded = await next.visit();
  assert.deepEqual(upgraded, ['build.json', ...changed].sort());
  assert.deepEqual(await next.visit(), ['build.json']);
  console.log('Upgrade requests:', upgraded.join(', '));
  console.log('Changed asset bytes:', changed.reduce((n, key) => n + next.manifest[key].bytes, 0));
  entries.clear();
  await old.visit();
  await next.retry();
  await next.visit();
  assert.deepEqual(await next.visit(), ['build.json']);
  console.log('PASS cold, warm, upgrade, interrupted pack, retry and reload');
}
run().catch(error => { console.error(error); process.exitCode = 1; });
