// .github/preview/sw_head.js
  // surveyframe: webR asks for some files with HEAD before it loads them.
  // A HEAD answer cannot be cached, so the file is fetched in full and kept,
  // and offline the kept copy answers the HEAD.
  if (request.method === "HEAD" && self.location.origin === url.origin) {
    event.respondWith((async () => {
      const cache = await caches.open(version + cacheName);
      try {
        const res = await fetch(request);
        if (res.status === 200) cache.add(new Request(request.url, { cache: "reload" })).catch(() => null);
        return res;
      } catch (err) {
        const hit = await cache.match(request.url, { ignoreSearch: true });
        if (hit) return new Response(null, { status: 200, headers: hit.headers });
        throw err;
      }
    })());
    return;
  }
