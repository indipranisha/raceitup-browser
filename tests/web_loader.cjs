// Test the real loader with and without streaming and reject damaged packs.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const {webcrypto:crypto, createHash} = require('node:crypto');
const html = fs.readFileSync('dist/run/index.html','utf8');
assert.doesNotMatch(html, /<script[^>]*src=["'](?:https?:)?\/\//i);
assert.match(html, /connect-src 'self' blob: https:\/\/prateekdubey\.in\/pulse\.php;/);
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
  const env = {window:listen, pauseForGraphicsLoss:null, config:{}, matchMedia:()=>media, document:{...listen,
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
  env.pauseForGraphicsLoss();
  assert.equal(seen.at(-1), 'hidden');
  watcher.remove();
  assert.equal(env.pauseForGraphicsLoss, null);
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

// Simulate a slow launch and a discarded WebGL context. Only a deliberate
// click can reload the page, including when startup and context loss race.
{
  let timer, loss, reloads = 0, pauses = 0;
  const button = {focus() {}}, label = {};
  const panel = {hidden:true, querySelector:tag=>tag==='p'?label:button};
  const canvas = {addEventListener(name,fn) { assert.equal(name,'webglcontextlost'); loss=fn; }};
  const env = {
    document:{getElementById:id=>id==='canvas'?canvas:panel},
    location:{reload:()=>reloads++},
    setTimeout(fn,ms){assert.equal(ms,90000); timer=fn;return 1;},
    clearTimeout(){timer=null;}
  };
  vm.runInNewContext(html.slice(html.indexOf('const graphicsWarning'),html.indexOf('// Mobile browsers can suspend')), env);
  vm.runInNewContext('starting = true', env);
  env.watchStartup();
  timer();
  assert.equal(panel.hidden,false);
  assert.match(label.textContent,/wait/);
  assert.equal(env.finishStartup(),true);
  assert.equal(panel.hidden,true);
  vm.runInNewContext('pauseForGraphicsLoss = onPause',Object.assign(env,{onPause:()=>pauses++}));
  env.watchStartup();
  assert.equal(timer,null, 'late progress after startup');
  vm.runInNewContext('starting = true', env);
  env.watchStartup();
  let blocked = false;
  loss({preventDefault(){},stopImmediatePropagation(){blocked=true;}});
  assert.equal(blocked,true);
  assert.equal(pauses,1);
  assert.equal(timer,null);
  assert.equal(env.finishStartup(),false);
  assert.equal(panel.hidden,false);
  assert.match(label.textContent,/last save/);
  assert.equal(reloads,0);
  button.onclick();
  assert.equal(reloads,1);
  console.log('PASS stalled startup, late success and WebGL loss recovery');
}

// The two public paths use the same minimal consent-only page counter.
{
const collector = html.match(/<script id="raceitup-pageviews">([\s\S]*?)<\/script>/)[1];
function run(path='/', choice=null, privacy={}, query='', origin='https://raceitup.prateekdubey.in') {
  const posts=[], controls={details:{},'#status':{},'#allow':{},'#decline':{}};
  const window={addEventListener(){}}; window.top=window;
  const ctx={window,location:{origin,pathname:path,search:query},navigator:privacy,URL,URLSearchParams,
    localStorage:{getItem:()=>choice,setItem:(_,v)=>{choice=v;}},
    document:{referrer:'',getElementById:()=>({attachShadow:()=>({querySelector:s=>controls[s]})})},
    innerWidth:1200,fetch:(url,options)=>{posts.push([url,options]);return Promise.resolve({status:204});}};
  vm.runInNewContext(collector,ctx);
  return {posts,controls,choice:()=>choice};
}
let a=run(); assert.equal(a.posts.length,0); a.controls['#decline'].onclick(); assert.equal(a.posts.length,0);
a.controls['#allow'].onclick(); a.controls['#allow'].onclick(); assert.equal(a.posts.length,1);
assert.equal(a.posts[0][0],'https://prateekdubey.in/pulse.php');
assert.equal(a.posts[0][1].credentials,'omit');
assert.deepEqual(JSON.parse(a.posts[0][1].body),{consent:true,path:'/',session:'',event:'page_view',value:0,source:'direct',device:'desktop'});
let g=run('/run/',a.choice()); assert.equal(g.posts.length,1); assert.equal(JSON.parse(g.posts[0][1].body).path,'/run/');
g=run('/run/'); assert.equal(g.posts.length,0); g.controls['#allow'].onclick(); assert.equal(g.posts.length,1);
assert.equal(run('/run/','no').posts.length,0);
assert.equal(run('/run/','yes',{globalPrivacyControl:true}).posts.length,0);
assert.equal(run('/','yes',{doNotTrack:'1'}).posts.length,0);
assert.equal(run('/private','yes').posts.length,0);
assert.equal(run('/','yes',{},'', 'https://example.org').posts.length,0);
assert.equal(JSON.parse(run('/run/','yes',{},'?pd_check=1').posts[0][1].body).event,'delivery_check');
console.log('PASS: consent, decline, deduplication, website and direct game, DNT/GPC, restricted origin and path, delivery-check isolation');
}
