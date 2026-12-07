// Guarda só as telas do app (nunca dados de pacientes) para ele abrir rápido e mesmo com internet ruim.
// Sempre tenta a versão nova primeiro.
const SITE='ic-paciente-',CAIXA=SITE+'1',BASE=['./','app.js','config.js','supabase.js','instalar.js','font/belleza.woff2','font/figtree.woff2'];
self.addEventListener('install',e=>e.waitUntil(caches.open(CAIXA).then(c=>c.addAll(BASE)).then(()=>self.skipWaiting())));
self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(n=>n.startsWith(SITE)&&n!==CAIXA).map(n=>caches.delete(n)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',e=>{const r=e.request,u=new URL(r.url);
  if(r.method!=='GET'||!r.url.startsWith(self.registration.scope)||u.origin!==location.origin)return;
  e.respondWith(fetch(r).then(x=>{if(x.ok&&x.type==='basic'){const y=x.clone();e.waitUntil(caches.open(CAIXA).then(c=>c.put(r,y)))}return x})
    .catch(async()=>(await caches.match(r,{ignoreSearch:true}))||(r.mode==='navigate'?await caches.match(new URL('./',self.registration.scope)):null)||Response.error()))});
