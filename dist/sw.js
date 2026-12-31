const CACHE='last-call-v0.1.1';
const CORE=['./','./index.html','./style.css','./game.js','./manifest.webmanifest','./assets/icon.png','./assets/hero.webp'];
self.addEventListener('install',e=>e.waitUntil(caches.open(CACHE).then(c=>c.addAll(CORE)).then(()=>self.skipWaiting())));
self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k.startsWith('last-call-')&&k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',e=>{
  const url=new URL(e.request.url);
  if(e.request.method!=='GET'||url.origin!==location.origin)return;
  const shell=e.request.mode==='navigate'||/\/(index\.html|style\.css|game\.js|manifest\.webmanifest)$/.test(url.pathname);
  const fresh=()=>fetch(e.request).then(r=>{if(r.ok){const cp=r.clone();caches.open(CACHE).then(c=>c.put(e.request,cp))}return r});
  e.respondWith(shell?fresh().catch(()=>caches.match(e.request).then(c=>c||(e.request.mode==='navigate'?caches.match('./index.html'):Response.error()))):caches.match(e.request).then(c=>c||fresh()));
});
