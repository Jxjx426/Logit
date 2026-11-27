// The release builder embeds SHA-256 digests of the public app files.
const assets = {
  "assets/AssetManifest.bin": "AK9VrT1vIYmP534P8JLRoc2lLJQbaGDpko1FyK+MCV0=",
  "assets/AssetManifest.bin.json": "hGC19Cmcoe1nfFpUyAOK6c8fJvbpGWaxt2fKbLbS5dI=",
  "assets/FontManifest.json": "jXrObDynOACe70QJYzgfstiOVOOLTvqqQXxcqfTI9k8=",
  "assets/fonts/MaterialIcons-Regular.otf": "CdMuTdJWTdOmQffkEZUnXrBnZE3ZGDH4PPdmVkSJ5Aw=",
  "assets/fonts/NotoColorEmoji.ttf": "UM00947DVTqvIMbbFA+IDVTMhPBuE3d2eWF0PUlqVto=",
  "assets/fonts/NotoSansSC-Regular.otf": "+qbJ32UhFt3nidNRNZ89fl0ihaKyofBKLXJE33BtXqk=",
  "assets/fonts/Roboto-Regular.ttf": "eehRQEZX2sIQaz0irSVtR4JKmldlRY7bcskQKkWBbZU=",
  "assets/NOTICES": "J9o9bB24tOCl++7Zqft7SWEIO1v0wVCGs/RKrdjhTJU=",
  "assets/packages/cupertino_icons/assets/CupertinoIcons.ttf": "PZDDcKpM8A3FfuK5AvZlIUfA+B4D5IPfWEqcCLFofJ0=",
  "assets/shaders/ink_sparkle.frag": "LcpauT1Owp6WP5lvORYyC6YIJelTffsUmmgAjHoWsCY=",
  "assets/shaders/stretch_effect.frag": "q0EvB6W5tQtnqIWyTb4Wkpc4rihjBAfWSQySTK8KMiA=",
  "canvaskit/canvaskit.js": "c2G3REh/mCYvd6xQcAaz6uN4MEMASKt4EaYmt580pSw=",
  "canvaskit/canvaskit.wasm": "a9+qUcdoRcAuqQFT1E9W+Z2lHeRKfuDqFcyusz7Y9HY=",
  "favicon.png": "cDm5N+U4CriXzEf5WrxS/xX5qAy31M3AP+gAjAS8nnc=",
  "flutter_bootstrap.js": "Dw6DFxEidGctjZXET4us++ZzAuhhEWMEiDCDUp8n46I=",
  "icons/apple-touch-icon.png": "W/ER6GFjEN/3FwFUYrLnlnWF4Naqle9gCODKbb4oMRg=",
  "icons/Icon-192.png": "aW1dQxiTav+Aem1D4CUaxew7Rmo8vh5VjB283Q24BiQ=",
  "icons/Icon-512.png": "tt5+Q+fQhZAB9UXe12JDYThRJWZRswIznrwBgHWg7mg=",
  "icons/Icon-maskable-192.png": "Zjc9AKI3pcNQBnCDPRjWmeuVH/4nlZea7MKXbT6JO24=",
  "icons/Icon-maskable-512.png": "lxRxPmAW2WIWRm3FMSLmjlKRsw2Gi/KwKADOO28Sp+Q=",
  "index.html": "OrDQbSAyMDFhzfFG9hKJr9AlnSutEW2kOJpK84VCZ5k=",
  "licenses/Apache-2.0.txt": "xx0jnfkXJvxRnG63LTGOxlggYnIysveWIZ6H3PNdCrQ=",
  "licenses/Fonts.txt": "OfsL5eIoqdL27i0WRd89cdlyV4a2T3LCOhnMmYQ7aAU=",
  "licenses/OFL.txt": "anP5VBwt50FYwOfPawpY73dPWngL8ZHy1+ycxT7+K/I=",
  "main.dart.js": "OxJY4ZQLC12sxGHqleG6RwNi1Mw6vgujfJFyNNzWNuw=",
  "manifest.json": "S5Z4BwMZgCJftIgwFaPm88GJLhDsbRXDON3rHq9BElY="
};
const scope = self.registration.scope;
const prefix = 'logit-pwa:' + encodeURIComponent(scope) + ':';
const cacheName = prefix + 'd72d10080904a831d02fa570ab88235d2cd13b0a0a0510972ba9822c0b29cf57';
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
