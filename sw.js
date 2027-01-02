const CACHE_NAME = 'vuk-cache-v6';
const SCOPE = new URL(self.registration.scope);

self.addEventListener('install', () => self.skipWaiting());

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((names) => Promise.all(names
        // Only remove old app-shell caches; keep the separate public-photo cache.
        .filter((name) => name.startsWith('vuk-cache-v') && name !== CACHE_NAME)
        .map((name) => caches.delete(name))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  const url = new URL(req.url);
  if (req.method !== 'GET' || url.origin !== SCOPE.origin ||
      !url.pathname.startsWith(SCOPE.pathname)) return;

  const navigation = req.mode === 'navigate' || req.headers.get('accept')?.includes('text/html');
  // Do not store callback URLs containing authentication codes or other query parameters.
  if (navigation && (url.search || (url.pathname !== SCOPE.pathname && url.pathname !== SCOPE.pathname + 'index.html'))) {
    event.respondWith(fetch(req, {cache: 'no-store'}));
    return;
  }
  const key = navigation ? new URL('index.html', SCOPE).href : req;
  // Network-first maintains fresh deployments, cache is a fallback for disconnections.
  event.respondWith((async () => {
    try {
      const res = await fetch(req, navigation ? {cache: 'no-store'} : {});
      if (res.ok && res.status === 200 && !res.redirected) {
        try { const cache = await caches.open(CACHE_NAME); await cache.put(key, res.clone()); } catch (_) {}
      }
      return res;
    } catch (_) {
      return (await caches.match(key, {cacheName: CACHE_NAME})) ||
        new Response('ВУК: немає з’єднання з інтернетом.', {status:503, headers:{'Content-Type':'text/plain; charset=utf-8'}});
    }
  })());
});

/* VUK Web Push 3.12 — browser-mediated notifications with no message preview. */
const PUSH_KINDS = new Set(['dm','groups','likes','comments','reposts','follows','stories','events','test']);
const PUSH_BODIES = {dm:'Нове особисте повідомлення',groups:'Нове повідомлення у групі',likes:'Нове вподобання',comments:'Новий коментар або відповідь',reposts:'Новий репост',follows:'Нова подія підписки',stories:'Нова реакція на сторіс',events:'Нова подія у ВУК',test:'Перевірка сповіщень ВУК — усе працює!'};
self.addEventListener('push',event=>{
  let kind='events';
  try{const data=event.data?.json();if(PUSH_KINDS.has(data?.kind))kind=data.kind;}catch(_){}
  event.waitUntil(self.registration.showNotification('ВУК',{body:PUSH_BODIES[kind],icon:new URL('icon-512.png',SCOPE).href,data:{kind}}));
});
self.addEventListener('notificationclick',event=>{
  event.notification.close();
  const kind=PUSH_KINDS.has(event.notification.data?.kind)?event.notification.data.kind:'events';
  const target=new URL(SCOPE.href);target.searchParams.set('notify',kind);
  event.waitUntil((async()=>{
    const windows=await self.clients.matchAll({type:'window',includeUncontrolled:true});
    const existing=windows.find(c=>{try{const u=new URL(c.url);return u.origin===SCOPE.origin&&u.pathname.startsWith(SCOPE.pathname);}catch{return false;}});
    if(existing){try{await existing.focus();existing.postMessage({type:'VUK_PUSH_OPEN',kind});return;}catch(_){}}
    await self.clients.openWindow(target.href);
  })());
});
