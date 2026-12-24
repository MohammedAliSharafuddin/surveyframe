// .github/preview/sw_files_head.js
// surveyframe: the cache of engine and package files, kept across republishes.
var sfFilesCache = "sffiles-" + sfFamily;
var sfMan = null;
async function sfManifest(root) {
  if (sfMan) return sfMan;
  const u = root + "sfweb-files.json";
  try {
    const cache = await caches.open(version + cacheName);
    let res = await cache.match(u);
    if (!res) {
      res = await fetch(u, { cache: "no-cache" });
      if (res.ok) await cache.put(u, res.clone()).catch(() => null);
    }
    if (res.ok) sfMan = await res.json();
  } catch (err) {
    sfMan = null;
  }
  return sfMan;
}
function sfLazyFile(u) {
  const p = u.split("?")[0];
  return p.indexOf("/shinylive/webr/vfs/") >= 0 && !/\.(data\.gz|js\.metadata)$/.test(p);
}
function sfCoiWrap(res, on) {
  return on ? addCoiHeaders(res) : res;
}
async function sfTell(rel, got) {
  const pages = await self.clients.matchAll({ type: "window", includeUncontrolled: true });
  pages.forEach((c) => c.postMessage({ type: "sfBytes", rel: rel, got: got }));
}
self.addEventListener("activate", (event) => {
  event.waitUntil((async () => {
    const root = self.location.origin + dirname(self.location.pathname) + "/";
    const man = await sfManifest(root);
    if (!man || !man.files) return;
    const files = await caches.open(sfFilesCache);
    for (const req of await files.keys()) {
      const u = new URL(req.url);
      const rel = u.href.slice(root.length).split("?")[0];
      if (man.files[rel] !== u.searchParams.get("sfh")) await files.delete(req);
    }
  })());
});
