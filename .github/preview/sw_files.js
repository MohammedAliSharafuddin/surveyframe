// .github/preview/sw_files.js
  // surveyframe: engine and package files are kept in their own cache, by
  // file name and content hash from sfweb-files.json, apart from the app's
  // cache. A republish then downloads only the files that changed. While a
  // file downloads, the open pages are told how much of it has arrived.
  // A request for part of a file (a Range header) goes on to the handlers
  // below, since the cache here keeps whole files. So do the single files
  // webR reads one at a time from its file system (webr/vfs/, other than its
  // .data.gz images and their .js.metadata): fontconfig stopped the report
  // when its cache file came from here.
  if ((request.method === "GET" || request.method === "HEAD") && !request.headers.has("range") &&
      request.url.startsWith(self.location.origin + dirname(self.location.pathname) + "/shinylive/") &&
      !sfLazyFile(request.url)) {
    const sfRoot = self.location.origin + dirname(self.location.pathname) + "/";
    const sfRel = request.url.slice(sfRoot.length).split("?")[0].split("#")[0];
    const sfCoiOn = url.searchParams.get("coi") === "1" || request.referrer.includes("coi=1");
    event.respondWith((async () => {
      const man = await sfManifest(sfRoot);
      const h = man && man.files ? man.files[sfRel] : null;
      if (!h) return request.method === "HEAD" ? fetch(request) : sfCoiWrap(await fetch(request), sfCoiOn);
      const files = await caches.open(sfFilesCache);
      const key = sfRoot + sfRel + "?sfh=" + h;
      const hit = await files.match(key);
      if (hit) {
        if (request.method === "HEAD") return new Response(null, { status: 200, headers: hit.headers });
        return sfCoiWrap(hit, sfCoiOn);
      }
      let res;
      try {
        res = await fetch(request.method === "HEAD" ? request : sfRoot + sfRel, { cache: "no-cache" });
      } catch (err) {
        const old = await caches.match(sfRoot + sfRel, { ignoreSearch: true });
        if (!old) throw err;
        return request.method === "HEAD" ? new Response(null, { status: 200, headers: old.headers }) : sfCoiWrap(old, sfCoiOn);
      }
      if (request.method === "HEAD") return res;
      if (res.status !== 200 || !res.body) return sfCoiWrap(res, sfCoiOn);
      const reader = res.body.getReader();
      const parts = [];
      let got = 0, told = 0;
      for (;;) {
        const { done, value } = await reader.read();
        if (done) break;
        parts.push(value);
        got += value.length;
        if (got - told > 262144) { told = got; sfTell(sfRel, got); }
      }
      sfTell(sfRel, got);
      const headers = new Headers(res.headers);
      headers.delete("Content-Encoding");
      headers.set("Content-Length", String(got));
      const body = new Blob(parts);
      const kept = new Response(body, { status: 200, headers });
      await files.put(key, kept.clone()).catch(() => null);
      return sfCoiWrap(kept, sfCoiOn);
    })());
    return;
  }
