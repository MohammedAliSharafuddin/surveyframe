self.addEventListener("install", function () { self.skipWaiting(); });
self.addEventListener("activate", function (event) {
  event.waitUntil((async function () {
    const keys = await caches.keys();
    await Promise.all(keys.filter(function (k) { return k.indexOf("v10") === 0; }).map(function (k) { return caches.delete(k); }));
    await self.registration.unregister();
    const pages = await self.clients.matchAll({ type: "window" });
    pages.forEach(function (c) { c.navigate("/preview/0.4.4/"); });
  })());
});
