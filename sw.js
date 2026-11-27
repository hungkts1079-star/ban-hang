/* Chạy offline: lưu sẵn app vào bộ nhớ máy ở lần mở đầu tiên có mạng */
const V='bh-v35';
const CORE=['./','./index.html','./manifest.webmanifest','./icon-192.png','./icon-512.png','./apple-touch-icon.png'];
const XLU=['https://cdn.sheetjs.com/xlsx-0.20.3/package/dist/xlsx.full.min.js','https://cdnjs.cloudflare.com/ajax/libs/xlsx/0.18.5/xlsx.full.min.js'];
self.addEventListener('install',e=>{e.waitUntil((async()=>{
  const c=await caches.open(V);await c.addAll(CORE);
  try{const r=await fetch('./xlsx.full.min.js',{cache:'no-cache'});if(r.ok)await c.put('./xlsx.full.min.js',r)}catch(x){}   /* thư viện Excel đặt trong thư mục app (không bắt buộc) */
  try{await c.put(XLU[0],await fetch(XLU[0],{mode:'no-cors'}))}catch(x){}   /* thư viện Excel 0.20.3 từ CDN, lưu sẵn để dùng offline */
  self.skipWaiting()})())});
self.addEventListener('activate',e=>{e.waitUntil((async()=>{
  for(const k of await caches.keys())if(k!==V&&k.startsWith('bh-'))await caches.delete(k);
  await self.clients.claim()})())});
async function netFirst(r){const c=await caches.open(V);
  try{const ctl=new AbortController(),t=setTimeout(()=>ctl.abort(),3500);
    const res=await fetch(r,{signal:ctl.signal,cache:'no-cache'});clearTimeout(t);
    if(res&&res.ok)c.put(r,res.clone());return res}
  catch(x){const m=(await c.match(r,{ignoreSearch:true}))||(r.mode==='navigate'?((await c.match('./index.html'))||(await c.match('./'))):null);if(m)return m;throw x}}
self.addEventListener('fetch',e=>{const r=e.request;if(r.method!=='GET')return;
  if(new URL(r.url).origin===self.location.origin){e.respondWith(netFirst(r));return}
  if(XLU.includes(r.url))e.respondWith(caches.match(r.url).then(m=>m||fetch(r).then(res=>{const cp=res.clone();caches.open(V).then(c=>c.put(r.url,cp));return res})))});
