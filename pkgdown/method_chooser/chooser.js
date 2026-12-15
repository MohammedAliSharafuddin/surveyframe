// pkgdown/method_chooser/chooser.js
// The method chooser flowcharts: from the research question to the plan
// method that answers it. The tree is inst/extdata/method_tree.json, shared
// with the test pages and tests/testthat/test-method-tree.R;
// pkgdown/build_method_chooser.R loads it here with chooserLoad(), draws each
// chart in headless Chrome and writes static SVG for the README
// (.github/readme/) and the Docs pages (pkgdown/assets/docs/methods/).
// Every colour and font is written into the SVG as an attribute, since an
// SVG shown through <img> on GitHub cannot read the page's CSS or load web
// fonts. The style is for print: black, white and greys, test boxes outlined.
//
// A node: {t: label, k: kind, id: method ID, slug: its page, c: children,
// el: label on the arrow into it, skip: extra rows before its children, key:
// name for a cross link, ex: a smaller line under the label, such as the
// examples on a level box or what a test runs, to: the chart a goto box
// leads to}. Kinds: root, kind, design, ask (a question, drawn as a diamond),
// run (a plan method), goto (a dashed box that leads to another chart) and
// outside (a grey box for a design surveyframe does not run). A down arrow
// means "then" or "extend to"; alternatives are siblings or the branches of a
// diamond. goto and outside boxes are leaves.

(function () {
  let CHARTS = {};
  // The tree as inst/extdata/method_tree.json holds it: {charts: [{id, title,
  // desc, geom?, links, root}]}. A node without children has none listed.
  function chooserLoad(tree) {
    const fill = n => { n.c = (n.c || []).map(fill); return n; };
    CHARTS = {};
    for (const ch of tree.charts) {
      const json = JSON.stringify(ch.root);
      CHARTS[ch.id] = { title: ch.title, desc: ch.desc, geom: ch.geom, links: ch.links || [], root: () => fill(JSON.parse(json)) };
    }
    return Object.keys(CHARTS);
  }

  // Literal colours: a white card with GitHub's text colour, the
  // surveyframe teal for methods and a red for the arrows.
  // Print palette: black, white and greys; test boxes outlined in black.
  const C = {
    bg: "#ffffff", border: "#bdbdbd", text: "#111111", muted: "#444444", root: "#111111", onRoot: "#ffffff",
    kind: "#e8e8e8", accent: "#333333", onAccent: "#111111", design: "#ffffff", designLine: "#777777",
    edge: "#111111", runFill: "#ffffff", runLine: "#111111", askLine: "#111111",
    gotoFill: "#ffffff", gotoLine: "#111111", outFill: "#eeeeee", outLine: "#9e9e9e", outText: "#555555"
  };
  const SANS = "-apple-system, BlinkMacSystemFont, 'Segoe UI', 'Noto Sans', Helvetica, Arial, sans-serif";
  const MONO = "ui-monospace, SFMono-Regular, 'SF Mono', Menlo, Consolas, 'Liberation Mono', monospace";

  // Fits GitHub's README column (about 880 px) and the site's content column.
  const GEOM = {
    compact: { ids: false, BW: 98, COL: 106, PAD: 14, GAP: 46, size: { root: 14, kind: 13, design: 12.5, ask: 11.5, run: 12, goto: 11.5, outside: 11.5, id: 10.5, el: 11, ex: 10.5 } }
  };
  // A viewer's font can be wider than the one this runs with (Segoe UI is
  // wider than the Arial metrics Chrome uses on Linux), so text wraps at 88%
  // of the room it has.
  const SLACK = 0.88;

  const NS = "http://www.w3.org/2000/svg";
  const S = (t, a = {}, txt) => { const e = document.createElementNS(NS, t); for (const [k, v] of Object.entries(a)) e.setAttribute(k, v); if (txt != null) e.textContent = txt; return e; };
  const ctx = document.createElement("canvas").getContext("2d");
  // A node's font size: its kind's size, smaller when one word is wider than
  // the box (it cannot wrap), down to 10.5 px.
  const sizeOf = (n, g) => n._fs || g.size[n.k];
  const fontOf = (n, g, px) => {
    const w = { root: 600, kind: 600, design: 400, ask: 400, run: 600, goto: 400, outside: 400 }[n.k];
    return `${n.k === "ask" ? "italic " : ""}${w} ${px || sizeOf(n, g)}px Arial, sans-serif`;
  };
  const exFont = g => `400 ${g.size.ex}px Arial, sans-serif`;
  function wrap(text, font, max) {
    ctx.font = font; const out = []; let cur = "";
    // A hyphenated word too wide for the line breaks after its hyphen.
    const words = [];
    for (const w of text.split(" ")) {
      if (w.includes("-") && ctx.measureText(w).width > max) w.split(/(?<=-)/).forEach(x => words.push(x));
      else words.push(w);
    }
    for (const w of words) { const t = cur ? cur + (cur.endsWith("-") ? "" : " ") + w : w; if (ctx.measureText(t).width > max && cur) { out.push(cur); cur = w; } else cur = t; }
    if (cur) out.push(cur);
    // 2 lines: move the break to the word boundary that evens them out, so
    // "Independent t test" reads "Independent / t test".
    if (out.length === 2) {
      const all = out.join(" ").split(" ");
      let best = out, bw = Math.max(...out.map(l => ctx.measureText(l).width));
      for (let i = 1; i < all.length; i++) {
        const a = all.slice(0, i).join(" "), b = all.slice(i).join(" ");
        const w = Math.max(ctx.measureText(a).width, ctx.measureText(b).width);
        if (w <= max && w < bw) { bw = w; best = [a, b]; }
      }
      return best;
    }
    return out;
  }
  function idLines(id, g) {
    ctx.font = `${g.size.id}px 'Liberation Mono', monospace`;
    // Liberation Mono, used here, is wider than SF Mono or Consolas, so no slack.
    const room = g.BW - 10, fit = t => ctx.measureText(t).width <= room;
    if (fit(id)) return [id];
    // Break after underscores, filling each line as far as it fits.
    const parts = id.split("_").map((p, i, a) => i < a.length - 1 ? p + "_" : p);
    const out = []; let cur = "";
    for (const p of parts) { if (cur && !fit(cur + p)) { out.push(cur); cur = p; } else cur += p; }
    out.push(cur);
    // 2 lines: even them out where an earlier break also fits.
    if (out.length === 2) {
      let best = out, bw = Math.max(...out.map(l => ctx.measureText(l).width));
      for (let i = 1; i < parts.length; i++) {
        const a = parts.slice(0, i).join(""), b = parts.slice(i).join("");
        const w = Math.max(ctx.measureText(a).width, ctx.measureText(b).width);
        if (w <= room && w < bw) { bw = w; best = [a, b]; }
      }
      return best;
    }
    return out;
  }
  const walk = (n, f) => { f(n); n.c.forEach(ch => walk(ch, f)); };
  // Columns a node's subtree spans: a diamond over 2 or more is drawn wider
  // and so shorter.
  const span = n => n.c.length ? n.c.reduce((a, ch) => a + span(ch), 0) : 1;

  function prepare(n, g) {
    if (n.k !== "ask") {
      const room = (g.BW - 14) * SLACK;
      let px = g.size[n.k];
      ctx.font = fontOf(n, g, px);
      const longest = Math.max(...n.t.split(/[ -]/).map(w => ctx.measureText(w).width));
      if (longest > room) px = Math.max(10.5, Math.floor(px * room / longest * 10) / 10);
      if (px !== g.size[n.k]) n._fs = px;
    }
    const lh = sizeOf(n, g) + 3.5, ih = g.size.id + 3.5;
    if (n.k === "ask") {
      // The diamond grows until every line fits its sloping sides at that
      // line's height, with the slack for a wider viewer font.
      n._l = wrap(n.t, fontOf(n, g), (g.BW - 30 + (span(n) >= 2 ? 36 : 0)) * SLACK); n._i = [];
      ctx.font = fontOf(n, g);
      const hw = n._hw = g.BW / 2 + (span(n) >= 2 ? 28 : 10), widths = n._l.map(l => ctx.measureText(l).width / SLACK);
      let h = 54;
      const fits = h => n._l.every((l, i) => {
        const mid = (i - (n._l.length - 1) / 2) * lh, edge = Math.abs(mid) + lh / 2;
        return widths[i] / 2 + 3 <= hw * (1 - edge / (h / 2 + 6));
      });
      while (!fits(h) && h < 200) h += 2;
      n._h = h;
    } else {
      n._l = wrap(n.t, fontOf(n, g), (g.BW - 14) * SLACK); n._i = (g.ids && n.id) ? idLines(n.id, g) : [];
      n._x = n.ex ? wrap(n.ex, exFont(g), (g.BW - 14) * SLACK) : [];
      n._h = n._l.length * lh + n._x.length * (g.size.ex + 3) + n._i.length * ih + (n.k === "run" ? 16 : 18);
    }
  }
  function place(n, col, depth, keys, g) {
    n.depth = depth; if (n.key) keys[n.key] = n;
    const cd = depth + 1 + (n.skip || 0);
    if (!n.c.length) { n.cx = g.PAD + (col + 0.5) * g.COL; return 1; }
    let c = col; for (const ch of n.c) c += place(ch, c, cd, keys, g);
    n.cx = (n.c[0].cx + n.c[n.c.length - 1].cx) / 2; return c - col;
  }

  function chooserSvg(name, geom, link) {
    const spec = CHARTS[name], g = Object.assign({}, GEOM[geom], spec.geom || {}), root = spec.root(), keys = {};
    walk(root, n => prepare(n, g));
    const cols = place(root, 0, 0, keys, g);
    // Each row is as tall as its tallest box.
    const rowH = []; walk(root, n => { rowH[n.depth] = Math.max(rowH[n.depth] || 0, n._h + (n.k === "ask" ? 12 : 0)); });
    for (let i = 0; i < rowH.length; i++) rowH[i] = rowH[i] || 40;
    const rowY = [g.PAD + 4]; for (let i = 1; i < rowH.length; i++) rowY[i] = rowY[i - 1] + rowH[i - 1] + g.GAP;
    const top = n => rowY[n.depth] + (rowH[n.depth] - n._h) / 2;
    const rowTop = []; walk(root, n => { const t = top(n) - (n.k === "ask" ? 6 : 0); rowTop[n.depth] = Math.min(rowTop[n.depth] ?? t, t); });
    // An arrow label sits right of its arrow; the card widens for one that
    // would run past the right edge.
    ctx.font = `600 ${g.size.el}px Arial, sans-serif`;
    let reach = g.PAD + cols * g.COL;
    walk(root, n => { if (n.el) reach = Math.max(reach, n.cx + 6 + ctx.measureText(n.el).width / SLACK + 4); });
    const W = Math.round(reach + g.PAD), H = Math.round(rowY[rowH.length - 1] + rowH[rowH.length - 1] + g.PAD);

    const svg = S("svg", { xmlns: NS, width: W, height: H, viewBox: `0 0 ${W} ${H}`, role: "img", "aria-labelledby": "t d" });
    svg.append(S("title", { id: "t" }, "Choosing a method in surveyframe: " + spec.title));
    svg.append(S("desc", { id: "d" }, spec.desc));
    svg.append(S("rect", { x: 0.5, y: 0.5, width: W - 1, height: H - 1, rx: 8, fill: C.bg, stroke: C.border }));
    const ge = S("g", { fill: "none", stroke: C.edge, "stroke-width": 1.5 });
    const ga = S("g", { fill: C.edge }), gb = S("g"), gl = S("g", { fill: C.text, "font-family": SANS, "font-weight": 600, "font-size": g.size.el });
    svg.append(ge, ga, gb, gl);
    const arrowDown = (x, y) => ga.append(S("path", { d: `M${x - 4.5},${y - 7} L${x + 4.5},${y - 7} L${x},${y} Z` }));

    walk(root, n => {
      if (!n.c.length) return;
      const y0 = top(n) + n._h + (n.k === "ask" ? 6 : 0);
      // The arrow labels sit on a bus above the tallest box in the children's
      // row, so a label cannot reach down into a taller box in the next
      // column.
      const ct = rowTop[n.c[0].depth];
      const bus = ct - 22;
      ge.append(S("path", { d: `M${n.cx},${y0} V${bus}` }));
      if (n.c.length > 1) ge.append(S("path", { d: `M${n.c[0].cx},${bus} H${n.c[n.c.length - 1].cx}` }));
      for (const ch of n.c) {
        const t = top(ch) - (ch.k === "ask" ? 6 : 0);
        ge.append(S("path", { d: `M${ch.cx},${bus} V${t - 1}` })); arrowDown(ch.cx, t);
        if (ch.el) gl.append(S("text", { x: ch.cx + 6, y: bus + 14 }, ch.el));
      }
    });
    for (const [a, b, lab] of spec.links) {
      const A = keys[a], B = keys[b], dir = B.cx > A.cx ? 1 : -1;
      const y = top(A) + A._h / 2, x0 = A.cx + dir * A._hw;
      ge.append(S("path", { d: `M${x0},${y} H${B.cx - dir}` }));
      ga.append(S("path", { d: `M${B.cx - dir * 7},${y - 4.5} L${B.cx - dir * 7},${y + 4.5} L${B.cx},${y} Z` }));
      ctx.font = `600 ${g.size.el}px Arial, sans-serif`;
      const lw = ctx.measureText(lab).width / SLACK, room = Math.abs(B.cx - x0) - 16;
      if (lw <= room) gl.append(S("text", { x: x0 + dir * 8, y: y - 6, "text-anchor": dir > 0 ? "start" : "end" }, lab));
      else gl.append(S("text", { x: B.cx + dir * 6, y: y - 6, "text-anchor": dir > 0 ? "start" : "end" }, lab));
    }
    walk(root, n => {
      const x = n.cx - g.BW / 2, y = top(n), h = n._h, box = S("g", { "data-box": n.id || n.t });
      const fill = { root: C.root, kind: C.kind, design: C.design, ask: C.bg, run: C.runFill || C.accent, goto: C.gotoFill, outside: C.outFill }[n.k];
      const color = { root: C.onRoot, run: C.onAccent, outside: C.outText }[n.k] || C.text;
      if (n.k === "ask") {
        const hw = n._hw, cy = y + h / 2;
        box.append(S("polygon", { points: `${n.cx},${y - 6} ${n.cx + hw},${cy} ${n.cx},${y + h + 6} ${n.cx - hw},${cy}`, fill, stroke: C.askLine || C.accent, "stroke-width": 1.4 }));
      } else {
        const r = { x, y, width: g.BW, height: h, rx: n.k === "root" ? 7 : 5, fill };
        if (n.k === "kind") Object.assign(r, { stroke: C.accent, "stroke-width": 1.1 });
        if (n.k === "design") Object.assign(r, { stroke: C.designLine, "stroke-width": 1.1 });
        if (n.k === "run" && C.runLine) Object.assign(r, { stroke: C.runLine, "stroke-width": 2 });
        if (n.k === "goto") Object.assign(r, { stroke: C.gotoLine, "stroke-width": 1.4, "stroke-dasharray": "5 3" });
        if (n.k === "outside") Object.assign(r, { stroke: C.outLine, "stroke-width": 1.1, "stroke-dasharray": "2 2" });
        box.append(S("rect", r));
      }
      const lh = sizeOf(n, g) + 3.5, ih = g.size.id + 3.5;
      const xh = g.size.ex + 3, total = n._l.length * lh + (n._x || []).length * xh + n._i.length * ih;
      let ty = y + h / 2 - total / 2 + sizeOf(n, g) * 0.8;
      const weight = { root: 600, kind: 600, design: 400, ask: 400, run: 600, goto: 400, outside: 400 }[n.k];
      for (const l of n._l) {
        const a = { x: n.cx, y: ty, "text-anchor": "middle", fill: color, "font-family": SANS, "font-size": sizeOf(n, g), "font-weight": weight };
        if (n.k === "ask") a["font-style"] = "italic";
        box.append(S("text", a, l)); ty += lh;
      }
      for (const l of n._x || []) {
        box.append(S("text", { x: n.cx, y: ty - 1, "text-anchor": "middle", fill: color, "font-family": SANS, "font-size": g.size.ex, "font-weight": 400 }, l));
        ty += xh;
      }
      for (const l of n._i) {
        box.append(S("text", { x: n.cx, y: ty - 1, "text-anchor": "middle", fill: color, "font-family": MONO, "font-size": g.size.id, opacity: 0.92 }, l));
        ty += ih;
      }
      // With a link base, a test box links to its page: for the charts set
      // inline on the site, where an <a> in the SVG works.
      if (link && n.k === "run" && n.slug) {
        const a = S("a", { href: link + n.slug + ".html" });
        a.append(S("title", {}, n.t)); a.append(box); gb.append(a);
      } else gb.append(box);
    });
    return svg;
  }

  // The run-level IDs, for the build script's check against the plan's
  // method switch().
  function chooserRunIds() {
    const ids = new Set();
    for (const k of Object.keys(CHARTS)) walk(CHARTS[k].root(), n => { if (n.k === "run") ids.add(n.id); });
    return [...ids];
  }

  // Leaves that are neither a plan method, a goto box naming a chart, nor an
  // outside box, and goto or outside boxes with children: the build stops on
  // any of them.
  function chooserLeafProblems() {
    const bad = [];
    for (const k of Object.keys(CHARTS)) walk(CHARTS[k].root(), n => {
      const leaf = !n.c.length;
      if (leaf && !["run", "goto", "outside"].includes(n.k)) bad.push(`${k}: ${n.t} is a leaf but not a method, a goto box or an outside box`);
      if (!leaf && ["goto", "outside"].includes(n.k)) bad.push(`${k}: ${n.t} is a ${n.k} box with children`);
      if (n.k === "goto" && !CHARTS[n.to]) bad.push(`${k}: ${n.t} leads to no chart (${n.to})`);
      if (n.k === "goto" && n.to === k) bad.push(`${k}: ${n.t} leads to its own chart`);
    });
    return bad;
  }

  // Text that crosses its box edge, measured in the browser. `font` swaps in
  // a wider family to stand in for a viewer's font.
  function chooserOverflow(markup, font) {
    const host = document.createElement("div"); host.innerHTML = markup; document.body.append(host);
    const svg = host.querySelector("svg"); const bad = [];
    if (font) svg.querySelectorAll("text").forEach(t => t.setAttribute("font-family", t.getAttribute("font-family").startsWith("ui-monospace") ? font.mono : font.sans));
    svg.querySelectorAll("g[data-box]").forEach(b => {
      const shape = b.querySelector("rect,polygon").getBBox();
      const isAsk = b.querySelector("polygon") !== null;
      b.querySelectorAll("text").forEach(t => {
        const r = t.getBBox();
        let left = shape.x + 2, right = shape.x + shape.width - 2;
        if (isAsk) {
          // The diamond's half-width at the line's edge farthest from its middle.
          const cx = shape.x + shape.width / 2, cy = shape.y + shape.height / 2;
          const far = Math.max(Math.abs(r.y - cy), Math.abs(r.y + r.height - cy));
          const half = (shape.width / 2) * (1 - far / (shape.height / 2));
          left = cx - half + 1; right = cx + half - 1;
        }
        if (r.x < left || r.x + r.width > right) bad.push(b.getAttribute("data-box") + ": " + t.textContent);
      });
    });
    host.remove(); return bad;
  }

  // Arrow labels that overlap another label or a box, which the overflow
  // check above does not see.
  function chooserLabelClash(markup) {
    const host = document.createElement("div"); host.innerHTML = markup; document.body.append(host);
    const svg = host.querySelector("svg"), bad = [];
    const boxes = [...svg.querySelectorAll("g[data-box]")].map(b => ({ name: b.getAttribute("data-box"), r: b.querySelector("rect,polygon").getBBox() }));
    const labels = [...svg.querySelectorAll("text")].filter(t => !t.closest("g[data-box]")).map(t => ({ name: t.textContent, r: t.getBBox() }));
    const hit = (a, b) => a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height;
    labels.forEach((l, i) => {
      labels.slice(i + 1).forEach(m => { if (hit(l.r, m.r)) bad.push(`label "${l.name}" overlaps label "${m.name}"`); });
      boxes.forEach(b => { if (hit(l.r, b.r)) bad.push(`label "${l.name}" overlaps box ${b.name}`); });
    });
    host.remove(); return bad;
  }

  window.chooserLabelClash = chooserLabelClash;
  window.chooserLoad = chooserLoad;
  window.chooserSvg = (name, geom, link) => chooserSvg(name, geom, link).outerHTML;
  window.chooserRunIds = chooserRunIds;
  window.chooserLeafProblems = chooserLeafProblems;
  window.chooserOverflow = chooserOverflow;
  Object.defineProperty(window, "chooserCharts", { get: () => Object.keys(CHARTS) });
})();
