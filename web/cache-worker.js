// One cache for this installation path. Never clear browser saves or other sites' caches.
const root = self.registration.scope;
const cacheName = 'raceitup-files-v1-' + new URL(root).pathname;
const files = new Set([
  'index.wasm', 'index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js',
  'index.pck', 'fleet.pck', 'tracks.pck', 'index.png', 'index.icon.png', 'index.apple-touch-icon.png'
]);
const validHash = /^[a-f0-9]{64}$/;

self.addEventListener('install', event => event.waitUntil(self.skipWaiting()));
self.addEventListener('activate', event => event.waitUntil(self.clients.claim()));

async function store(cache, key, response, packHash) {
  if (packHash) {
    // Read a parallel copy so progress and the pack's inactivity timer keep
    // working on slow links. The page also verifies its copy before use.
    const data = await response.arrayBuffer();
    const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', data));
    const actual = Array.from(digest, n => n.toString(16).padStart(2, '0')).join('');
    if (actual !== packHash) return;
    response = new Response(data, {headers:{'Content-Type':'application/octet-stream'}});
  }
  // Replace only this file, and only after the complete new response is stored.
  const previous = await cache.keys(key, {ignoreSearch:true, ignoreVary:true});
  await cache.put(key, response);
  for (const entry of previous) {
    if (entry.url !== key) await cache.delete(entry, {ignoreVary:true});
  }
}

async function cached(event, file, hash, refresh = false) {
  const key = root + file + '?v=' + hash;
  let cache;
  try {
    cache = await caches.open(cacheName);
    if (!refresh) {
      const hit = await cache.match(key, {ignoreVary:true});
      if (hit) return hit;
    }
  } catch {
    // Storage can be unavailable in private mode. Online play still works.
  }

  // Verify the decoded bytes before accepting a response from the CDN.
  const pack = file.endsWith('.pck');
  const bytes = hash.match(/../g).map(pair => parseInt(pair, 16));
  const response = await fetch(key, {
    cache: refresh ? 'reload' : 'default',
    integrity: pack ? '' : 'sha256-' + btoa(String.fromCharCode(...bytes))
  });
  if (cache && response.ok) {
    event.waitUntil(store(cache, key, response.clone(), pack && hash).catch(() => {}));
  }
  return response;
}

async function launch(event) {
  // Check one small manifest. The matching page pins every subsequent request
  // to a file hash, even if another tab opens a newer build in the meantime.
  try {
    const response = await fetch(root + 'build.json', {cache:'no-cache'});
    if (!response.ok) throw new Error('Manifest unavailable');
    const hash = (await response.json())['index.html'].sha256;
    if (!validHash.test(hash)) throw new Error('Invalid build');
    return await cached(event, 'index.html', hash);
  } catch {
    return fetch(event.request);
  }
}

self.addEventListener('fetch', event => {
  const request = event.request;
  if (request.method !== 'GET' || !request.url.startsWith(root)) return;
  const url = new URL(request.url);
  const file = url.pathname.slice(new URL(root).pathname.length);
  if (request.mode === 'navigate' && (file === '' || file === 'index.html')) {
    event.respondWith(launch(event));
    return;
  }
  const hash = url.searchParams.get('v');
  if (files.has(file) && validHash.test(hash) && !request.headers.has('Range')) {
    event.respondWith(cached(event, file, hash, file.endsWith('.pck') && request.cache === 'reload'));
  }
});
