// The release builder embeds SHA-256 digests of the public app files.
const assets = __LOGIT_ASSETS__;
const scope = self.registration.scope;
const prefix = 'logit-pwa:' + encodeURIComponent(scope) + ':';
const cacheName = prefix + '__LOGIT_VERSION__';
const files = new Set(Object.keys(assets).map(path => new URL(path, scope).href));
const home = new URL('index.html', scope).href;

self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(cacheName);
    const requests = Object.entries(assets).map(([path, digest]) => new Request(
      new URL(path, scope), {cache: 'reload', integrity: 'sha256-' + digest}
    ));
    // A failed download or mixed deployment leaves the active release intact.
    await cache.addAll(requests);
  })());
});

self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    // No skipWaiting: existing tabs finish using their own release first.
    for (const name of await caches.keys()) {
      if (name.startsWith(prefix) && name !== cacheName) await caches.delete(name);
    }
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', event => {
  if (event.request.method !== 'GET') return;
  const url = new URL(event.request.url);
  url.search = '';
  const key = url.href === scope ? home : url.href;
  if (!files.has(key)) return;
  event.respondWith((async () => {
    const cached = await (await caches.open(cacheName)).match(key);
    return cached || fetch(event.request);
  })());
});
