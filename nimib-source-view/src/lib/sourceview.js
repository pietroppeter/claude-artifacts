// sourceview.js: the source view of a nimib page. JavaScript, not Nim: it lives inside a browser and
// only moves the page's own elements about (AGENTS.md: a tool is in JavaScript when it works in one).
//
// The page holds <!--sv:N--> before the blocks of its statement N, and the source map as JSON in
// #sv-data (lib/sourceview.nim writes both). From them this script builds, on demand:
// - a source panel above each statement's blocks (mode "source", or one statement at a time),
// - the whole file beside the page, following the scroll (mode "follow"),
// - the map of the page: every statement, its lines and what it made (mode "map"),
// - the inspector: a block as nimib keeps it, as JSON,
// - a peek: one block's statement in a card, by hovering (mouse) or a long press (finger),
// and one of several launchers, the control that is always in sight (a row in the header under the eye, pill, fab,
// edge, gutter, minimap).
(function () {
  "use strict";
  const dataEl = document.getElementById("sv-data");
  if (!dataEl) return;
  const data = JSON.parse(dataEl.textContent);
  const stmts = data.stmts;
  const byI = new Map(stmts.map(s => [s.i, s]));
  const store = (k, v) => { try { if (v === undefined) return localStorage.getItem(k); localStorage.setItem(k, v); } catch (e) { return null; } };
  const el = (tag, cls, html) => { const e = document.createElement(tag); if (cls) e.className = cls; if (html != null) e.innerHTML = html; return e; };
  const esc = s => String(s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
  const short = k => k.replace(/^Nb/, "");

  // ------------------------------------------------------------------ the statements in the page
  function category(s) {
    if (s.kinds.length === 0) return "glue";
    const all = s.kinds.flat();
    if (all.some(k => k === "NbCode")) return "code";
    if (s.kinds.every(ks => ks[0] === "NbText")) return "text";
    return "other";
  }
  const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_COMMENT);
  for (let c; (c = walker.nextNode());) {
    const m = /^sv:(\d+)$/.exec(c.nodeValue);
    if (!m || !byI.has(+m[1])) continue;
    const s = byI.get(+m[1]);
    s.marker = c; s.nodes = [];
    for (let n = c.nextSibling; n; n = n.nextSibling) {
      if (n.nodeType === 8 && /^sv:\d+$/.test(n.nodeValue)) break;
      if (n.nodeType !== 1 || n.id === "sv-data" || n.tagName === "SCRIPT" || n.tagName === "STYLE") continue;
      s.nodes.push(n);
    }
  }
  stmts.forEach(s => { s.cat = category(s); s.n = s.last - s.first + 1; });
  // a cell is what the view shows as one: a statement that made blocks, or a run of statements
  // between blocks (imports, helpers, data) with nothing on the page between them
  const placed = [], cellOf = new Map();
  for (const s of stmts.filter(s => s.marker)) {
    const prev = placed[placed.length - 1];
    if (s.cat === "glue" && prev && prev.cat === "glue" && prev.nodes.length === 0) {
      prev.members.push(s); prev.last = s.last; prev.n = prev.last - prev.first + 1;
      cellOf.set(s.i, prev);
      continue;
    }
    const c = s.cat === "glue" ? Object.assign({}, s, { members: [s] }) : Object.assign(s, { members: [s] });
    placed.push(c); cellOf.set(s.i, c);
  }
  const totalBlocks = stmts.reduce((a, s) => a + s.kinds.length, 0);

  // ------------------------------------------------------------------ helpers
  function numbers(from, to) { let r = ""; for (let l = from; l <= to; l++) r += l + (l < to ? "\n" : ""); return r; }
  function chips(s) {
    if (!s.kinds.length) return `<span class="sv-chip sv-none">no block</span>`;
    // a statement that made many blocks of one kind: one chip with a count
    const groups = [];
    s.kinds.forEach((ks, j) => {
      const name = short(ks[0]) + (ks.length > 1 ? " ⊃ " + ks.slice(1).map(short).join(" ") : "");
      const g = groups[groups.length - 1];
      if (g && g.name === name) g.ids.push(j); else groups.push({ name, ids: [j] });
    });
    return groups.map(g => `<button class="sv-chip" data-i="${s.i}" data-j="${g.ids[0]}" title="inspect">${esc(g.name)}${g.ids.length > 1 ? ` <b>×${g.ids.length}</b>` : ""}</button>`).join("");
  }
  function codeBox(s) {
    return `<div class="sv-codebox"><pre class="sv-gut" aria-hidden="true">${numbers(s.first, s.last)}</pre><pre class="sv-code"><code class="language-text">${s.html}</code></pre></div>`;
  }
  function flash(nodes) {
    nodes.forEach(n => { n.classList.remove("sv-flash"); void n.offsetWidth; n.classList.add("sv-flash"); });
  }
  function topOf(s) {
    const n = s.panel && s.panel.isConnected && s.panel.offsetParent ? s.panel : (s.nodes[0] || nextElement(s.marker));
    return n ? n.getBoundingClientRect().top : 0;
  }
  function nextElement(node) { for (let n = node.nextSibling; n; n = n.nextSibling) if (n.nodeType === 1) return n; return node.parentNode; }
  function current() {
    // the statement being read: the last one that starts above a third of the screen
    const line = innerHeight * 0.3;
    let best = placed[0];
    for (const s of placed) { if (topOf(s) <= line) best = s; else break; }
    return best;
  }
  function keepPlace(change) {
    // change the layout without losing the reader's place: the same element stays at the same height
    const s = current();
    const anchor = s && (s.nodes[0] || nextElement(s.marker));
    const before = anchor ? anchor.getBoundingClientRect().top : 0;
    change();
    if (anchor) scrollBy(0, anchor.getBoundingClientRect().top - before);
  }

  // ------------------------------------------------------------------ source panels, in place
  function panelOf(s) {
    if (s.panel) return s.panel;
    const p = el("div", `sv-src sv-c-${s.cat}`);
    p.dataset.i = s.i;
    const lines = s.first === s.last ? `L${s.first}` : `L${s.first}–${s.last}`;
    const many = s.members.length > 1;
    const head = many ? `${s.members.length} statements` : esc(s.head);
    p.innerHTML = `<div class="sv-bar"><button class="sv-lines" title="show in the file">${lines}</button><span class="sv-head">${head}</span><span class="sv-to">→</span>${chips(s)}<span class="sv-sp"></span><button class="sv-x" title="close">×</button></div>` + `<div class="sv-body">${s.members.map(codeBox).join("")}</div>`;
    const code = s.members.reduce((a, m) => a + m.n, 0);
    if (s.cat === "glue" && code > 4) {
      p.classList.add("sv-folded");
      const what = [...new Set(s.members.map(m => m.head.split(" ")[0]))].slice(0, 5).join(", ");
      p.appendChild(el("button", "sv-more", `${code} lines between blocks (${esc(what)}) · show`));
    }
    s.marker.parentNode.insertBefore(p, s.marker.nextSibling);
    s.panel = p;
    return p;
  }
  // the rails: drawn in the statements' container, in its left margin
  const rails = [];
  function drawRails() {
    rails.splice(0).forEach(r => r.remove());
    for (const s of placed) {
      const open = s.panel && s.panel.classList.contains("sv-open");
      const lit = following === s && document.body.classList.contains("sv-mode-follow");
      if (!open && !lit) continue;
      const parts = [open ? s.panel : null, ...s.nodes].filter(n => n && n.offsetParent !== null);
      if (!parts.length) continue;
      const box = s.marker.parentNode;
      if (getComputedStyle(box).position === "static") box.style.position = "relative";
      const b = box.getBoundingClientRect();
      const top = Math.min(...parts.map(n => n.getBoundingClientRect().top)) - b.top;
      const bottom = Math.max(...parts.map(n => n.getBoundingClientRect().bottom)) - b.top;
      const left = Math.min(...parts.map(n => n.getBoundingClientRect().left)) - b.left;
      const r = el("div", `sv-rail sv-c-${s.cat}${lit ? " sv-lit" : ""}`);
      r.style.top = (top + 1) + "px"; r.style.height = Math.max(0, bottom - top - 2) + "px"; r.style.left = (left - 15) + "px";
      box.appendChild(r); rails.push(r);
    }
  }
  let railTick = 0;
  function redraw() { cancelAnimationFrame(railTick); railTick = requestAnimationFrame(drawRails); }
  function setOpen(s, open) {
    panelOf(s).classList.toggle("sv-open", open);
    s.nodes.forEach(n => n.classList.toggle("sv-out", open || document.body.classList.contains("sv-mode-source")));
    s.nodes.forEach(n => n.classList.toggle(`sv-oc-${s.cat}`, true));
    updateCount();
    redraw();
  }

  // ------------------------------------------------------------------ the file, following the page
  let filePane = null, fileGroups = new Map(), following = null;
  function buildFile() {
    filePane = el("aside", "sv-file");
    filePane.innerHTML = `<div class="sv-filebar"><b>${esc(data.file)}</b><span>${data.lines} lines · ${stmts.length} statements · ${totalBlocks} blocks</span><span class="sv-sp"></span><button class="sv-x" data-close>×</button></div>`;
    const body = el("div", "sv-filebody");
    let line = 1;
    const gap = to => { if (to >= line) { const g = el("div", "sv-fgap"); g.innerHTML = `<pre class="sv-gut">${numbers(line, to)}</pre><pre class="sv-code"><code class="language-text">${"\n".repeat(to - line)}</code></pre>`; body.appendChild(g); } };
    for (const s of stmts) {
      gap(s.first - 1);
      const g = el("div", `sv-fstmt sv-c-${s.cat}`);
      g.dataset.i = s.i;
      g.innerHTML = `<div class="sv-ftag">${esc(s.head)} ${s.kinds.length ? "→ " + s.kinds.length + (s.kinds.length > 1 ? " blocks" : " block") : "· between blocks"}</div>` + codeBox(s);
      body.appendChild(g);
      fileGroups.set(s.i, g);
      line = s.last + 1;
    }
    filePane.appendChild(body);
    document.body.appendChild(filePane);
    filePane.addEventListener("click", e => {
      if (e.target.closest("[data-close]")) return setMode("page");
      const g = e.target.closest(".sv-fstmt");
      if (g) goTo(cellOf.get(+g.dataset.i), false);
    });
  }
  function follow() {
    if (!filePane || !document.body.classList.contains("sv-mode-follow")) return;
    const s = current();
    if (!s || s === following) return;
    if (following) following.members.forEach(m => fileGroups.get(m.i).classList.remove("sv-here"));
    following = s;
    s.members.forEach(m => fileGroups.get(m.i).classList.add("sv-here"));
    const g = fileGroups.get(s.members[0].i);
    const body = filePane.querySelector(".sv-filebody");
    body.scrollTo({ top: g.offsetTop - body.clientHeight * 0.25, behavior: "smooth" });
    placed.forEach(t => t.nodes.forEach(n => n.classList.toggle("sv-lit", t === s)));
    redraw();
  }

  // ------------------------------------------------------------------ the map of the page
  let mapSheet = null;
  function buildMap() {
    mapSheet = el("div", "sv-sheet sv-map");
    const byCat = { text: 0, code: 0, other: 0, glue: 0 };
    stmts.forEach(s => byCat[s.cat] += s.n);
    const all = Object.values(byCat).reduce((a, b) => a + b, 0) || 1;
    const kindCount = {};
    stmts.forEach(s => s.kinds.forEach(ks => ks.forEach(k => kindCount[k] = (kindCount[k] || 0) + 1)));
    const maxN = Math.max(...stmts.map(s => s.n));
    const names = { text: "text", code: "code", other: "other blocks", glue: "between blocks" };
    mapSheet.innerHTML = `
      <div class="sv-sheetbar"><b>The map of ${esc(data.file)}</b><span class="sv-sp"></span><button class="sv-x" data-close>×</button></div>
      <div class="sv-mapbody">
        <p class="sv-sum"><b>${data.lines}</b> lines, <b>${stmts.length}</b> top-level statements, <b>${totalBlocks}</b> blocks on the page.
        ${stmts.filter(s => s.cat === "glue").length} statements make no block: the code between blocks.</p>
        <div class="sv-stack">${Object.entries(byCat).filter(([, n]) => n).map(([c, n]) => `<span class="sv-c-${c}" style="flex:${n}" title="${names[c]}: ${n} lines"></span>`).join("")}</div>
        <div class="sv-legend">${Object.entries(byCat).filter(([, n]) => n).map(([c, n]) => `<span><i class="sv-c-${c}"></i>${names[c]} · ${n} lines · ${Math.round(100 * n / all)}%</span>`).join("")}</div>
        <div class="sv-kinds">${Object.entries(kindCount).sort((a, b) => b[1] - a[1]).map(([k, n]) => `<span class="sv-chip">${esc(short(k))} <b>×${n}</b></span>`).join("")}</div>
        <div class="sv-filter" role="group"><button data-f="all" class="on">all</button><button data-f="blocks">make blocks</button><button data-f="glue">between blocks</button></div>
        <ol class="sv-spine">${stmts.map(s => `<li class="sv-c-${s.cat}" data-i="${s.i}" data-cat="${s.cat}">
            <span class="sv-ml">${s.first === s.last ? s.first : s.first + "–" + s.last}</span>
            <span class="sv-mbar"><i style="width:${Math.max(4, 100 * s.n / maxN)}%"></i></span>
            <span class="sv-mh">${esc(s.head)}</span>
            <span class="sv-mk">${s.kinds.length ? s.kinds.map(ks => short(ks[0])).filter((k, j, a) => a.indexOf(k) === j).join(", ") + (s.kinds.length > 1 ? " ×" + s.kinds.length : "") : "—"}</span>
          </li>`).join("")}</ol>
      </div>`;
    document.body.appendChild(mapSheet);
    mapSheet.addEventListener("click", e => {
      if (e.target.closest("[data-close]")) return setMode(lastMode === "map" ? "page" : lastMode);
      const f = e.target.closest("[data-f]");
      if (f) {
        mapSheet.querySelectorAll("[data-f]").forEach(b => b.classList.toggle("on", b === f));
        mapSheet.querySelectorAll(".sv-spine li").forEach(li => {
          li.hidden = f.dataset.f === "blocks" ? li.dataset.cat === "glue" : f.dataset.f === "glue" ? li.dataset.cat !== "glue" : false;
        });
        return;
      }
      const li = e.target.closest(".sv-spine li");
      if (li) { setMode(lastMode === "map" ? "page" : lastMode); goTo(cellOf.get(+li.dataset.i), true); }
    });
  }

  // ------------------------------------------------------------------ the inspector
  let inspector = null;
  function inspect(s, j) {
    if (!inspector) {
      inspector = el("div", "sv-sheet sv-inspect");
      document.body.appendChild(inspector);
      inspector.addEventListener("click", e => {
        if (e.target.closest("[data-close]")) inspector.classList.remove("sv-show");
        const t = e.target.closest("[data-j]");
        if (t) inspect(byI.get(+t.dataset.i), +t.dataset.j);
      });
    }
    const dump = data.dumps[s.dumps[j]];
    const tabs = s.kinds.length > 1 ? `<div class="sv-tabs">${s.kinds.map((ks, k) => `<button data-i="${s.i}" data-j="${k}" class="${k === j ? "on" : ""}">${k + 1}. ${esc(short(ks[0]))}</button>`).join("")}</div>` : "";
    inspector.innerHTML = `<div class="sv-sheetbar"><b>Block ${j + 1} of statement ${s.i}</b><span>line ${s.code} · ${esc(s.head)}</span><span class="sv-sp"></span><button class="sv-x" data-close>×</button></div>
      ${tabs}<p class="sv-note">What nimib keeps of this block, as JSON: its kind and its fields. This is what a renderer turns into HTML.</p>
      <pre class="sv-json">${esc(JSON.stringify(dump, null, 2))}</pre>`;
    inspector.classList.add("sv-show");
  }

  // ------------------------------------------------------------------ modes
  const modes = ["page", "source", "follow", "map"];
  let mode = "page", lastMode = "page";
  function setMode(m, quiet) {
    unpeek();
    if (!modes.includes(m)) m = "page";
    if (m === "map") {
      if (!mapSheet) buildMap();
      if (mode !== "map") lastMode = mode;
      mode = "map";
      mapSheet.classList.add("sv-show");
      document.body.classList.add("sv-mode-map");
      syncLaunchers();
      return;
    }
    if (mapSheet) mapSheet.classList.remove("sv-show");
    document.body.classList.remove("sv-mode-map");
    keepPlace(() => {
      document.body.classList.toggle("sv-mode-source", m === "source");
      document.body.classList.toggle("sv-mode-follow", m === "follow");
      if (m === "source") placed.forEach(s => setOpen(s, true));
      else if (mode === "source") placed.forEach(s => setOpen(s, false));
      if (m === "follow" && !filePane) buildFile();
      if (m !== "follow") { placed.forEach(t => t.nodes.forEach(n => n.classList.remove("sv-lit"))); following = null; }
    });
    mode = m; lastMode = m;
    if (!quiet) store("sv-mode", m);
    syncLaunchers();
    follow();
    paintMinimap();
    redraw();
  }
  function goTo(s, open) {
    if (!s) return;
    s = cellOf.get(s.i) || s;
    if (open && mode !== "source" && mode !== "follow") setOpen(s, true);
    const target = (s.panel && s.panel.offsetParent) ? s.panel : (s.nodes[0] || nextElement(s.marker));
    const y = target.getBoundingClientRect().top + scrollY - innerHeight * 0.18;
    scrollTo({ top: y, behavior: "smooth" });
    flash([s.panel && s.panel.offsetParent ? s.panel : null, ...s.nodes].filter(Boolean));
  }

  // ------------------------------------------------------------------ launchers
  const launchers = {
    header: "A row in the page's header, under the eye: it opens with the eye, with the modes and a ? that explains them.",
    pill: "A pill at the bottom: the four modes, one tap each.",
    fab: "A round button: a tap shows the source, the small arrow the other modes.",
    edge: "A tab on the right edge, like a bookmark: source, follow, map.",
    gutter: "A dot beside every statement, as in a notebook's margin: one statement at a time.",
    minimap: "A strip on the right: the page as statements, coloured by what they make. Tap one.",
  };
  let launcher = "header";
  const dock = el("div", "sv-dock");
  document.body.appendChild(dock);
  const icons = { page: "¶", source: "&lt;/&gt;", follow: "⇄", map: "▤" };
  const labels = { page: "Page", source: "Source", follow: "Follow", map: "Map" };
  function setLauncher(name, quiet) {
    if (!launchers[name]) name = "header";
    launcher = name;
    if (!quiet) store("sv-launcher-2", name);
    document.body.dataset.svLauncher = name;
    dock.className = "sv-dock sv-l-" + name;
    dock.innerHTML = "";
    headerRow(name === "header");
    if (name === "pill") {
      dock.innerHTML = `<div class="sv-pill" role="group" aria-label="source view">${modes.map(m => `<button data-mode="${m}"><span>${icons[m]}</span>${labels[m]}</button>`).join("")}</div>`;
    } else if (name === "fab") {
      dock.innerHTML = `<div class="sv-fan">${["follow", "map", "page"].map(m => `<button data-mode="${m}" title="${labels[m]}">${icons[m]}<em>${labels[m]}</em></button>`).join("")}</div><button class="sv-fabmore" aria-label="more modes">▴</button><button class="sv-fab" data-toggle="source" aria-label="show the source">&lt;/&gt;</button>`;
    } else if (name === "edge") {
      dock.innerHTML = `<button data-toggle="source">source</button><button data-toggle="follow">follow</button><button data-mode="map">map</button>`;
    } else if (name === "gutter") {
      dock.innerHTML = `<div class="sv-gcount"><span></span><button data-closeall>close all</button><button data-toggle="source">all</button></div>`;
    } else if (name === "minimap") {
      dock.innerHTML = `<button class="sv-mmtop" data-toggle="source" title="source">&lt;/&gt;</button><div class="sv-mm"><div class="sv-mmview"></div></div><button class="sv-mmbot" data-mode="map" title="map">▤</button>`;
    }
    dots(name === "gutter");
    syncLaunchers();
    paintMinimap();
    document.querySelectorAll(".sv-lab [data-launcher]").forEach(b => b.classList.toggle("on", b.dataset.launcher === name));
    document.querySelectorAll(".sv-lab [data-launcher-about]").forEach(p => p.textContent = launchers[name]);
  }
  function syncLaunchers() {
    document.querySelectorAll(".sv-dock [data-mode], .sv-lab [data-mode], .sv-row [data-mode]").forEach(b => b.classList.toggle("on", b.dataset.mode === mode));
    document.querySelectorAll(".sv-dock [data-toggle]").forEach(b => b.classList.toggle("on", b.dataset.toggle === mode));
    updateCount();
    syncEye();
  }
  dock.addEventListener("click", e => {
    const b = e.target.closest("button");
    if (!b) return;
    if (b.classList.contains("sv-fabmore")) return dock.classList.toggle("sv-fanned");
    dock.classList.remove("sv-fanned");
    if (b.dataset.mode) setMode(b.dataset.mode === mode && mode !== "page" ? "page" : b.dataset.mode);
    else if (b.dataset.toggle) setMode(mode === b.dataset.toggle ? "page" : b.dataset.toggle);
    else if (b.hasAttribute("data-closeall")) { if (mode === "source") setMode("page"); keepPlace(() => placed.forEach(s => s.panel && setOpen(s, false))); }
  });

  // gutter dots: one per statement, in the margin; glue statements are hollow
  let dotEls = [];
  function dots(on) {
    dotEls.forEach(d => d.remove()); dotEls = [];
    if (!on) return;
    for (const s of placed) {
      const d = el("button", `sv-dot sv-c-${s.cat}`);
      d.dataset.i = s.i;
      d.title = `${s.members.length > 1 ? s.members.length + " statements" : s.head} · line ${s.code}`;
      d.setAttribute("aria-label", `source of line ${s.code}`);
      const row = el("div", "sv-dotrow");
      row.appendChild(d);
      s.marker.parentNode.insertBefore(row, s.marker.nextSibling);
      dotEls.push(row);
    }
  }
  function updateCount() {
    const c = dock.querySelector(".sv-gcount span");
    if (!c) return;
    const open = placed.filter(s => s.panel && s.panel.classList.contains("sv-open")).length;
    c.textContent = mode === "source" ? "all open" : open ? `${open} open` : `${placed.length} cells · tap a dot`;
  }

  // the minimap: segments in proportion to where each statement is on the page
  function paintMinimap() {
    const mm = dock.querySelector(".sv-mm");
    if (!mm) return;
    mm.querySelectorAll(".sv-seg").forEach(x => x.remove());
    const H = document.documentElement.scrollHeight;
    const ys = placed.map(s => topOf(s) + scrollY);
    placed.forEach((s, k) => {
      const y0 = ys[k], y1 = k + 1 < ys.length ? ys[k + 1] : H;
      const seg = el("button", `sv-seg sv-c-${s.cat}`);
      seg.style.top = (100 * y0 / H) + "%";
      seg.style.height = `max(2px, ${100 * Math.max(0, y1 - y0) / H}%)`;
      seg.dataset.i = s.i;
      seg.title = `${s.head} · line ${s.code}`;
      mm.appendChild(seg);
    });
    minimapView();
  }
  function minimapView() {
    const v = dock.querySelector(".sv-mmview");
    if (!v) return;
    const H = document.documentElement.scrollHeight;
    v.style.top = (100 * scrollY / H) + "%";
    v.style.height = (100 * innerHeight / H) + "%";
  }
  dock.addEventListener("click", e => {
    const seg = e.target.closest(".sv-seg");
    if (seg) goTo(cellOf.get(+seg.dataset.i), true);
  });

  // ------------------------------------------------------------------ the eye in the header
  // The icon of the source view (lib/icons.nim, "A"): closed while you read the page, open while its source
  // shows. A tap switches between Page and Source. It goes where the page asks ([data-sv-eye]), else
  // before narry's header tools, else at the end of the header.
  const eyeSvg = `<svg class="sv-icon" viewBox="0 0 24 24" aria-hidden="true"><g><path d="M4.5 7l-3 5 3 5M19.5 7l3 5-3 5"/><g class="sv-eye-o"><path d="M6.5 12Q12 5 17.5 12Q12 19 6.5 12z"/><circle class="f" cx="12" cy="12" r="1.8"/></g><g class="sv-eye-x"><path d="M6.5 11.5Q12 17 17.5 11.5"/><path d="M12 14.3v2.3M8.7 13.4l-1.1 2M15.3 13.4l1.1 2"/></g></g></svg>`;
  const eye = el("button", "sv-eye", eyeSvg);
  eye.type = "button";
  (function placeEye() {
    const slot = document.querySelector("[data-sv-eye]");
    const tools = document.querySelector("header .masthead .tool");
    const box = document.querySelector("header .nb-box > span:last-child");
    if (slot) slot.appendChild(eye);
    else if (tools) tools.parentNode.insertBefore(eye, tools);
    else if (box) box.appendChild(eye);
    else (document.querySelector("header") || document.body).appendChild(eye);
  })();
  eye.addEventListener("click", () => setMode(mode === "page" ? "source" : "page"));
  function syncEye() {
    const open = mode !== "page";
    if (row) { row.classList.toggle("sv-row-open", open); row.setAttribute("aria-hidden", open ? "false" : "true"); row.inert = !open; }
    eye.querySelector("svg").classList.toggle("sv-eye-open", open);
    eye.setAttribute("aria-pressed", open ? "true" : "false");
    eye.title = open ? "Close the source (Esc)" : "Show the source (.)";
    eye.setAttribute("aria-label", eye.title);
  }

  // ------------------------------------------------------------------ the header row
  // With the "header" launcher (the default) nothing is at the bottom of the screen: the eye opens the
  // source, and a row slides out of the header, above its line, with the other modes and a "?".
  let row = null, helpSheet = null;
  function headerRow(on) {
    if (!on) { if (row) { row.remove(); row = null; } return; }
    if (row) return;
    row = el("div", "sv-row");
    row.setAttribute("role", "group"); row.setAttribute("aria-label", "source view");
    row.innerHTML = `<div class="sv-row-in"><div class="sv-seg3">${["source", "follow", "map"].map(m => `<button data-mode="${m}"><span>${icons[m]}</span>${labels[m]}</button>`).join("")}</div><span class="sv-sp"></span><button class="sv-help" aria-label="What is the source view?" title="What is the source view?">?</button></div>`;
    const masthead = eye.closest(".masthead");
    const header = eye.closest("header");
    const line = header && [...header.children].find(c => c.tagName === "HR");
    if (masthead) { masthead.classList.add("sv-has-row"); masthead.appendChild(row); }
    else if (line) header.insertBefore(row, line);
    else eye.parentNode.appendChild(row);
    row.addEventListener("click", e => {
      const b = e.target.closest("button");
      if (!b) return;
      if (b.classList.contains("sv-help")) return help();
      if (b.dataset.mode) setMode(b.dataset.mode === mode && mode !== "source" ? "source" : b.dataset.mode);
    });
    syncEye();
  }
  function help() {
    if (!helpSheet) {
      helpSheet = el("div", "sv-sheet sv-help-sheet");
      helpSheet.setAttribute("role", "dialog"); helpSheet.setAttribute("aria-label", "The source view");
      helpSheet.innerHTML = `<div class="sv-sheetbar"><b>The source view</b><span class="sv-sp"></span><button class="sv-x" data-close aria-label="close">×</button></div>
        <div class="sv-helpbody">
        <p>This page is a nimib page: a Nim program, whose statements add the blocks you read. The source view shows each block with the statement that made it. It changes nothing in the page.</p>
        <ul>
        <li><b>The eye</b> opens the source, and closes it. Closed, you read the page as it was made.</li>
        <li><b>${icons.source} Source</b>: every statement above what it made, in its colour: <i class="sv-k sv-c-text">text</i>, <i class="sv-k sv-c-code">code</i>, <i class="sv-k sv-c-other">another block</i>, <i class="sv-k sv-c-glue">nothing</i> (the Nim between the blocks).</li>
        <li><b>${icons.follow} Follow</b>: the whole file beside the page (below it, on a phone), following what you read.</li>
        <li><b>${icons.map} Map</b>: the page as a list of its statements, with what each made.</li>
        <li>A <b>chip</b> on a statement (Text, Code…) shows its block as nimib keeps it, as JSON.</li>
        <li><b>Peek</b>, with the source closed: rest the mouse on a block, or press and hold it, to see its statement alone.</li>
        </ul>
        <p class="sv-note">Keys: <kbd>.</kbd> source, <kbd>f</kbd> follow, <kbd>m</kbd> map, <kbd>Esc</kbd> back to the page. How it is made: <a href="https://pietroppeter.github.io/claude-artifacts/nimib-source-view/">The page, inside out</a>.</p>
        </div>`;
      document.body.appendChild(helpSheet);
      helpSheet.addEventListener("click", e => { if (e.target.closest("[data-close]")) helpSheet.classList.remove("sv-show"); });
    }
    helpSheet.classList.add("sv-show");
  }

  // ------------------------------------------------------------------ peek: hover on a computer, long press on a phone
  // In page mode the page stays as it is, and one block at a time shows the statement that made it, in a
  // card beside it. With a mouse: rest on a block. With a finger: press and hold it. Off while a review
  // (Bubble Star) is open, because there a long press selects the text to comment on.
  const ownerOf = new Map();
  placed.forEach(c => c.nodes.forEach(n => ownerOf.set(n, c)));
  function cellAt(target) {
    for (let n = target; n && n !== document.body; n = n.parentNode) if (ownerOf.has(n)) return ownerOf.get(n);
    return null;
  }
  const reviewing = () => !!document.querySelector(".rv-on, .bs-on");
  const peekable = t => mode === "page" && !reviewing() && !t.closest("a, button, input, select, textarea, label, summary, .sv-peek, .sv-dock, [data-bubble-star], #ca-corner, .sv-lab");
  let peekCard = null, peeked = null;
  function peek(s, x, y) {
    if (!peekCard) {
      peekCard = el("div", "sv-peek");
      peekCard.setAttribute("role", "dialog");
      document.body.appendChild(peekCard);
      peekCard.addEventListener("click", e => {
        const chip = e.target.closest(".sv-chip[data-i]");
        if (chip) { unpeek(); return inspect(byI.get(+chip.dataset.i), +chip.dataset.j); }
        if (e.target.closest("[data-open]")) { const c = peeked; unpeek(); return keepPlace(() => setOpen(c, true)); }
        if (e.target.closest(".sv-x")) unpeek();
      });
      peekCard.addEventListener("pointerenter", () => clearTimeout(hoverOut));
      peekCard.addEventListener("pointerleave", e => { if (e.pointerType === "mouse") hoverOut = setTimeout(unpeek, 250); });
    }
    if (peeked) peeked.nodes.forEach(n => { n.classList.remove("sv-peeked"); n.style.removeProperty("--sv-k"); });
    peeked = s;
    s.nodes.forEach(n => { n.classList.add("sv-peeked"); n.style.setProperty("--sv-k", `var(--sv-${s.cat === "glue" ? "glue" : s.cat})`); });
    const lines = s.first === s.last ? `L${s.first}` : `L${s.first}–${s.last}`;
    peekCard.className = `sv-peek sv-c-${s.cat}`;
    peekCard.innerHTML = `<div class="sv-bar"><span class="sv-lines">${lines}</span><span class="sv-head">${esc(s.head)}</span><span class="sv-to">→</span>${chips(s)}<span class="sv-sp"></span><button class="sv-x" title="close">×</button></div>
      <div class="sv-body">${s.members.map(codeBox).join("")}</div>
      <button class="sv-more" data-open>open in place</button>`;
    peekCard.style.visibility = "hidden";
    peekCard.classList.add("sv-show");
    // beside the block: under the finger or pointer if it fits, above it if not
    const w = peekCard.offsetWidth, h = peekCard.offsetHeight, gap = 18;
    const left = Math.max(8, Math.min(x - w / 2, innerWidth - w - 8));
    let top = y + gap;
    if (top + h > innerHeight - 8) top = Math.max(8, y - gap - h);
    peekCard.style.left = left + "px"; peekCard.style.top = top + "px";
    peekCard.style.visibility = "";
  }
  function unpeek() {
    clearTimeout(hoverOut); clearTimeout(hoverIn);
    if (peeked) peeked.nodes.forEach(n => { n.classList.remove("sv-peeked"); n.style.removeProperty("--sv-k"); });
    peeked = null;
    if (peekCard) peekCard.classList.remove("sv-show");
  }
  // the mouse: rest on a block for a moment
  let hoverIn = 0, hoverOut = 0;
  // pointer events, not mouse events: after a tap a phone sends mouse events too, and they are no hover
  document.addEventListener("pointerover", e => {
    if (e.pointerType !== "mouse" || e.target.closest(".sv-peek")) return;
    const s = peekable(e.target) ? cellAt(e.target) : null;
    clearTimeout(hoverIn);
    if (s === peeked && s) { clearTimeout(hoverOut); return; }
    if (!s) { if (peeked) { clearTimeout(hoverOut); hoverOut = setTimeout(unpeek, 250); } return; }
    const x = e.clientX, y = e.clientY;
    hoverIn = setTimeout(() => peek(s, x, y), peeked ? 120 : 450);
  });
  document.addEventListener("pointermove", e => {
    if (e.pointerType !== "mouse" || peeked || !hoverIn) return;
    const s = cellAt(e.target);
    if (!s) return;
    const x = e.clientX, y = e.clientY;
    clearTimeout(hoverIn); hoverIn = setTimeout(() => peek(s, x, y), 450);
  }, { passive: true });
  // the finger: press and hold; a move or a scroll is not a long press
  let press = null;
  document.addEventListener("touchstart", e => {
    if (e.touches.length !== 1) { press = null; return; }
    if (peeked && !e.target.closest(".sv-peek")) unpeek();
    const s = peekable(e.target) ? cellAt(e.target) : null;
    if (!s) return;
    const t = e.touches[0];
    press = { s, x: t.clientX, y: t.clientY, done: false };
    press.timer = setTimeout(() => {
      if (!press) return;
      press.done = true;
      document.documentElement.classList.add("sv-pressing");
      const sel = getSelection && getSelection(); if (sel) sel.removeAllRanges();
      if (navigator.vibrate) navigator.vibrate(8);
      peek(press.s, press.x, press.y);
    }, 420);
  }, { passive: true });
  document.addEventListener("touchmove", e => {
    if (!press || press.done) return;
    const t = e.touches[0];
    if (Math.hypot(t.clientX - press.x, t.clientY - press.y) > 10) { clearTimeout(press.timer); press = null; }
  }, { passive: true });
  function endPress(e) {
    if (!press) return;
    clearTimeout(press.timer);
    if (press.done && e.cancelable) e.preventDefault();  // no click, no menu after a peek
    press = null;
    setTimeout(() => document.documentElement.classList.remove("sv-pressing"), 400);
  }
  document.addEventListener("touchend", endPress, { passive: false });
  document.addEventListener("touchcancel", endPress);
  document.addEventListener("contextmenu", e => { if (press && press.done) e.preventDefault(); });
  addEventListener("scroll", () => { if (peeked && !press) unpeek(); }, { passive: true });

  // ------------------------------------------------------------------ events
  document.addEventListener("click", e => {
    const t = e.target;
    const dot = t.closest(".sv-dot");
    if (dot) { const s = cellOf.get(+dot.dataset.i); keepPlace(() => setOpen(s, !(s.panel && s.panel.classList.contains("sv-open")))); return; }
    const chip = t.closest(".sv-src .sv-chip[data-i]");
    if (chip) return inspect(byI.get(+chip.dataset.i), +chip.dataset.j);
    const more = t.closest(".sv-src .sv-more");
    if (more) { const p = more.closest(".sv-src"); p.classList.toggle("sv-folded"); more.textContent = p.classList.contains("sv-folded") ? more.textContent.replace("hide", "show") : more.textContent.replace("show", "hide"); redraw(); return; }
    const x = t.closest(".sv-src .sv-x");
    if (x) { const s = cellOf.get(+x.closest(".sv-src").dataset.i); if (mode === "source") setMode("page"); else keepPlace(() => setOpen(s, false)); return; }
    const lines = t.closest(".sv-src .sv-lines");
    if (lines) { const s = cellOf.get(+lines.closest(".sv-src").dataset.i); setMode("follow"); setTimeout(() => { following = null; const g = fileGroups.get(s.members[0].i); const body = filePane.querySelector(".sv-filebody"); body.scrollTo({ top: g.offsetTop - 20, behavior: "smooth" }); flash([g]); }, 50); return; }
    const lab = t.closest(".sv-lab [data-launcher]");
    if (lab) return setLauncher(lab.dataset.launcher);
    const labMode = t.closest(".sv-lab [data-mode]");
    if (labMode) return setMode(labMode.dataset.mode);
    const go = t.closest("[data-sv-go]");
    if (go) { const s = stmts.find(s => s.head === go.dataset.svGo && s.marker); if (s) goTo(s, true); }
  });
  document.addEventListener("keydown", e => {
    if (e.target.closest("input, textarea, [contenteditable]") || e.metaKey || e.ctrlKey || e.altKey) return;
    const k = { ".": "source", f: "follow", m: "map", Escape: "page" }[e.key];
    if (!k) return;
    if (e.key === "Escape" && peeked) return unpeek();
    if (e.key === "Escape" && helpSheet && helpSheet.classList.contains("sv-show")) return helpSheet.classList.remove("sv-show");
    if (e.key === "Escape" && inspector && inspector.classList.contains("sv-show")) return inspector.classList.remove("sv-show");
    setMode(mode === k && k !== "page" ? "page" : k);
  });
  let ticking = false;
  addEventListener("scroll", () => {
    if (ticking) return; ticking = true;
    requestAnimationFrame(() => { ticking = false; follow(); minimapView(); });
  }, { passive: true });
  addEventListener("resize", () => { paintMinimap(); redraw(); });
  addEventListener("load", () => { paintMinimap(); redraw(); });
  if (window.ResizeObserver && placed[0]) new ResizeObserver(redraw).observe(placed[0].marker.parentNode);

  // ------------------------------------------------------------------ start
  const q = new URLSearchParams(location.search);
  const h = new URLSearchParams(location.hash.slice(1));
  setLauncher(q.get("launcher") || h.get("launcher") || store("sv-launcher-2") || "header", true);
  const start = q.get("sv") || h.get("sv") || store("sv-mode") || "page";
  if (start !== "page") setMode(start === "map" ? "page" : start, true);
  window.sourceView = { setMode, setLauncher, stmts, data };
})();
