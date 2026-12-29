const CACHE_NAME = 'vuk-cache-v5';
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
