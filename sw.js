/* Класс арабского — service worker: приложение и уже загруженные данные работают без интернета */
const V='v31';
const SHELL='shell-'+V, STATIC='static-'+V, API='api-'+V, MEDIA='media-'+V;
const PRE=['./','index.html','manifest.webmanifest','icons/icon-192.png','icons/icon-512.png','icons/apple-touch-icon.png',
 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2.45.4/dist/umd/supabase.js'];
self.addEventListener('install',e=>{e.waitUntil(caches.open(SHELL).then(c=>Promise.allSettled(PRE.map(u=>c.add(u)))).then(()=>self.skipWaiting()))});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(ks=>Promise.all(ks.filter(k=>!k.endsWith('-'+V)).map(k=>caches.delete(k)))).then(()=>self.clients.claim()))});
self.addEventListener('message',e=>{if(e.data==='clear-api')e.waitUntil(caches.delete(API))});
async function netFirst(req,cache,fresh){try{const r=await fetch(fresh?new Request(req,{cache:'no-cache'}):req);if(r.ok){const c=await caches.open(cache);c.put(req,r.clone())}return r}
 catch(err){const m=await caches.match(req,{ignoreVary:true});if(m)return m;throw err}}
async function cacheFirst(req,cache){const m=await caches.match(req);if(m)return m;const r=await fetch(req);if(r.ok||r.type==='opaque'){const c=await caches.open(cache);c.put(req,r.clone())}return r}
async function swr(req,cache){const m=await caches.match(req);const p=fetch(req).then(r=>{if(r.ok||r.type==='opaque')caches.open(cache).then(c=>c.put(req,r.clone()));return r}).catch(()=>m);return m||p}
self.addEventListener('fetch',e=>{const req=e.request;if(req.method!=='GET')return;const u=new URL(req.url);
 if(req.mode==='navigate'){e.respondWith(netFirst(req,SHELL,true).catch(()=>caches.match('index.html')));return}
 if(u.hostname.endsWith('.supabase.co')){
  // аудио не трогаем: браузер сам кэширует mp3 и правильно отвечает на частичные запросы (Range).
  // Раньше service worker сохранял «обрезанные» ответы, и на iPhone звук переставал играть.
  if(u.pathname.startsWith('/storage/v1/object/public/'))return;
  if(u.pathname.startsWith('/rest/v1/')){e.respondWith(netFirst(req,API));return}
  return}
 if(u.origin===location.origin||u.hostname==='cdn.jsdelivr.net'||u.hostname.endsWith('fonts.googleapis.com')||u.hostname.endsWith('fonts.gstatic.com')){e.respondWith(swr(req,STATIC))}
});
