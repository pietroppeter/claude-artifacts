// Review mode for a nimib page: open it with the Review button, select text, comment on it, keep
// the comments in this browser, export them as Markdown with a YAML block for a coding agent.
// No dependencies. The page gives its settings on
// <div id="review" data-page data-title data-source data-version data-commit data-updated data-library
// data-talk-languages>
// (the version, its commit and its date come from git, when the page is built; data-library, such
// as "narry 0.1.0", is there only on a page that sets it).
// A reader sees the version as the "page revision", so that it is not taken for the library's. The
// export's `version:` field and the keys of the stored comments keep the older word.
// Each part is between `// part:` lines, which the devlog post "Review mode" shows one by one.
(function () {
  var cfg = document.getElementById('review');
  var root = document.querySelector('main');
  if (!cfg || !root) return;
  var page = cfg.dataset;

  // part: anchor
  // A comment points at the text it quotes, with a few words around it (as a W3C text quote
  // selector does), and the heading it is under. Not at an element: the page is rebuilt from its
  // source, and the text is what stays. The text of the page is its text nodes, in order.
  var CONTEXT = 32;
  var BLOCKS = 'p, li, h1, h2, h3, h4, pre, td, th, caption, blockquote, summary, dt, dd, div, nav';
  function textIndex() {
    // a line break between blocks, so the words around a quote read "page Select", not "pageSelect"
    var nodes = [], text = '', last = null;
    var walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT, {
      acceptNode: function (n) {
        var p = n.parentNode.closest('script, style, #review');
        return p ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT;
      }
    });
    for (var n = walker.nextNode(); n; n = walker.nextNode()) {
      var block = n.parentNode.closest(BLOCKS);
      if (nodes.length && block !== last) text += '\n';
      last = block;
      nodes.push({ node: n, start: text.length });
      text += n.data;
    }
    return { nodes: nodes, text: text };
  }
  function pointToIndex(idx, container, offset) {
    if (container.nodeType === 3) {
      for (var i = 0; i < idx.nodes.length; i++)
        if (idx.nodes[i].node === container) return idx.nodes[i].start + offset;
    }
    var at = document.createRange();
    at.setStart(container, offset);
    for (var j = 0; j < idx.nodes.length; j++)   // the first text node after the point
      if (at.comparePoint(idx.nodes[j].node, 0) >= 0) return idx.nodes[j].start;
    return idx.text.length;
  }
  function sectionOf(node) {
    var found = { title: '', id: '' };
    root.querySelectorAll('h1, h2, h3').forEach(function (h) {
      if (h.compareDocumentPosition(node) & Node.DOCUMENT_POSITION_FOLLOWING)
        found = { title: h.textContent.trim(), id: h.id || '' };
    });
    return found;
  }
  // the number a numbered page shows at a heading (2, or 2.1), counted as its style counts it;
  // '' on a page without numbers. Asked when exporting, so an older comment gets it too.
  function sectionNumber(id) {
    var section = 0, part = 0, number = '';
    if (!id) return number;
    root.querySelectorAll('h2.numbered, h3.numbered').forEach(function (h) {
      if (number) return;
      if (h.tagName === 'H2') { section += 1; part = 0; } else part += 1;
      if (h.id === id) number = part ? section + '.' + part : String(section);
    });
    return number;
  }
  // the number of the figure a selection is in ('3' for #figure-3), or ''
  function figureOf(node) {
    var el = node && node.nodeType === 1 ? node : node && node.parentElement;
    var fig = el && el.closest ? el.closest('[id^="figure-"]') : null;
    return fig ? fig.id.slice(7) : '';
  }
  function describe(range) {
    var idx = textIndex();
    var s = pointToIndex(idx, range.startContainer, range.startOffset);
    var e = pointToIndex(idx, range.endContainer, range.endOffset);
    var quote = idx.text.slice(s, e);
    if (!quote.trim()) return null;
    return { quote: quote, prefix: idx.text.slice(Math.max(0, s - CONTEXT), s),
             suffix: idx.text.slice(e, e + CONTEXT), section: sectionOf(range.startContainer),
             figure: figureOf(range.startContainer) };
  }
  function locate(note, idx) {
    // every place the quote is, scored by how much of its context matches; the best wins
    var best = null, bestScore = -1;
    for (var at = idx.text.indexOf(note.quote); at >= 0; at = idx.text.indexOf(note.quote, at + 1)) {
      var before = idx.text.slice(Math.max(0, at - note.prefix.length), at);
      var after = idx.text.slice(at + note.quote.length, at + note.quote.length + note.suffix.length);
      var score = common(before, note.prefix, true) + common(after, note.suffix, false);
      if (score > bestScore) { best = at; bestScore = score; }
    }
    return best === null ? null : { start: best, end: best + note.quote.length };
  }
  function common(a, b, fromEnd) {
    var n = 0;
    while (n < a.length && n < b.length &&
           (fromEnd ? a[a.length - 1 - n] === b[b.length - 1 - n] : a[n] === b[n])) n++;
    return n;
  }

  // part: mark
  // A located comment is drawn with <mark> around each piece of text it covers (a quote can
  // cross a link or a paragraph). Marks only wrap text, so the text of the page stays the same.
  function mark(note) {
    if (!note.quote) return;   // a comment on the whole page has nothing to mark
    var idx = textIndex(), at = locate(note, idx);
    note.found = !!at;
    if (!at) return;
    idx.nodes.forEach(function (n) {
      var a = Math.max(at.start, n.start) - n.start;
      var b = Math.min(at.end, n.start + n.node.data.length) - n.start;
      if (b <= a || !n.node.data.slice(a, b).trim()) return;
      if (n.node.parentNode.closest('table') && !n.node.parentNode.closest('td, th, caption')) return;
      var t = n.node;
      if (b < t.data.length) t.splitText(b);
      if (a > 0) t = t.splitText(a);
      var m = document.createElement('mark');
      m.className = 'rv-mark';
      m.dataset.id = note.id;
      t.parentNode.replaceChild(m, t);
      m.appendChild(t);
    });
  }
  function unmarkAll() {
    root.querySelectorAll('mark.rv-mark').forEach(function (m) {
      var p = m.parentNode;
      while (m.firstChild) p.insertBefore(m.firstChild, m);
      p.removeChild(m);
      p.normalize();
    });
  }
  function drawAll() {
    unmarkAll();
    notes.forEach(mark);
    var idx = textIndex();
    function place(note) {   // the page's order: a comment on the whole page first, one not found last
      if (!note.quote) return -1;
      var m = root.querySelector('mark.rv-mark[data-id="' + note.id + '"]');
      return m ? pointToIndex(idx, m.firstChild, 0) : Infinity;
    }
    notes.sort(function (a, b) { return place(a) - place(b); });
  }

  // part: store
  // The comments of a page live in this browser's localStorage, one key per page and version,
  // so a new version starts with no comments and the old ones stay with the version they are on.
  // Whether the review mode is open is kept too, so a page opens the way it was left.
  var PREFIX = 'nimib-review:', KEY = PREFIX + page.page + '@v' + page.version;
  var MODE = 'nimib-review-mode:' + page.page;
  function read(key) {
    try { return JSON.parse(localStorage.getItem(key)) || []; } catch (e) { return []; }
  }
  function save() {
    copiedAll = false;
    try {
      localStorage.setItem(KEY, JSON.stringify(notes.map(function (n) {
        return { id: n.id, kind: n.kind, quote: n.quote, prefix: n.prefix, suffix: n.suffix,
                 section: n.section, figure: n.figure || '', text: n.text, replacement: n.replacement, at: n.at, images: n.images,
                 commit: n.commit || page.commit || '' };
      })));
      full = false;
    } catch (e) { full = true; }   // the browser's storage is full: screenshots take the most
  }
  function remember(on) {
    try { if (on) localStorage.setItem(MODE, '1'); else localStorage.removeItem(MODE); } catch (e) {}
  }
  var notes = read(KEY);
  var current = -1, full = false, on = false;
  var copiedAll = false;   // nothing changed since the last export

  // part: mode
  // Reading is the default: no bar, no marks, nothing of the review mode but its version line,
  // *Page revision 12 · edited 10 Nov 2026* (and *Written for narry 0.1.0*, on a page that
  // names its library), under the lede or the title (or where the page put `.rv-enter`), and one
  // button, which opens the review mode and closes it. A page puts it where it wants, with the attribute
  // `data-review-button`, such as in a header that is always in sight; without one, it stands beside the version line. Blocks
  // that only matter while reviewing (`.rv-only`) show only then. Nothing floats over a page
  // that is not being reviewed.
  var slot = document.querySelector('.rv-enter');
  if (!slot) {
    slot = document.createElement('p');
    slot.className = 'rv-enter';
    var after = root.querySelector('.lede') || root.querySelector('h1');
    if (after) after.insertAdjacentElement('afterend', slot); else root.prepend(slot);
  }
  if (!slot.querySelector('.rv-version')) {
    var line = document.createElement('span');
    line.className = 'rv-version';
    line.textContent = 'Page revision ' + page.version + (page.updated ? ' · edited ' + page.updated : '');
    slot.prepend(line);
    if (page.library) {
      var library = document.createElement('span');
      library.className = 'rv-library';
      library.textContent = 'Written for ' + page.library;
      line.insertAdjacentElement('afterend', library);
    }
  }
  var toggle = document.querySelector('[data-review-button]'), own = !toggle;   // the page's own button, or one beside the version
  if (own) {
    toggle = document.createElement('button');
    toggle.type = 'button';
    toggle.className = 'rv-toggle';
    slot.appendChild(toggle);
  }
  toggle.hidden = false;
  toggle.setAttribute('data-no-talk', '');
  toggle.addEventListener('click', function () { setMode(!on); });
  function setMode(open) {
    on = open;
    remember(on);
    document.body.classList.toggle('rv-on', on);
    if (own) toggle.textContent = on ? 'Close review' : '✎ Review';
    else { toggle.title = on ? 'Close Bubble Star' : 'Bubble Star: comment on this page'; toggle.setAttribute('aria-label', toggle.title); }
    toggle.setAttribute('aria-pressed', on ? 'true' : 'false');
    bar.hidden = !on;
    if (on) drawAll(); else { if (talker && talker.listening()) talker.stop(); leave(); unmarkAll(); pending = null; }
    show();
    if (on && !explained()) explain();
  }

  // part: move
  // The bar and the comment's box float over the page and can be dragged, from anywhere that is not
  // text. Where they are is kept as a share of the free room, 0 to 1 each way, so that 1, 1 is the
  // bottom right corner of any screen, however wide the bar is. The room is what is really in sight
  // (visualViewport): on a phone the keyboard takes half of it, and Safari pushes what is fixed to the
  // top of the page out of sight when it opens.
  var ROOM = 10, movers = [];
  function movable(el, key, x, y, grip) {
    var at = { x: x, y: y }, drag = null, moved = false;
    try { at = JSON.parse(localStorage.getItem(key)) || at; } catch (e) {}
    function sight() {
      var v = window.visualViewport;
      return v ? { x: v.offsetLeft, y: v.offsetTop, w: v.width, h: v.height } : { x: 0, y: 0, w: window.innerWidth, h: window.innerHeight };
    }
    function free(s) { return { w: Math.max(1, s.w - el.offsetWidth - 2 * ROOM), h: Math.max(1, s.h - el.offsetHeight - 2 * ROOM) }; }
    function put() {
      if (el.hidden) return;
      var s = sight(), f = free(s);
      el.style.left = Math.round(s.x + ROOM + at.x * f.w) + 'px';
      el.style.top = Math.round(s.y + ROOM + at.y * f.h) + 'px';
    }
    el.addEventListener('pointerdown', function (e) {
      moved = false;
      if (!e.isPrimary || !e.target.closest(grip)) return;
      e.preventDefault();   // and a selection on the page stays
      drag = { x: e.clientX, y: e.clientY, at: at };
    });
    window.addEventListener('pointermove', function (e) {
      if (!drag || !e.isPrimary) return;
      var dx = e.clientX - drag.x, dy = e.clientY - drag.y;
      if (!moved && Math.hypot(dx, dy) < 8) return;
      moved = true;
      var f = free(sight());
      at = { x: Math.min(1, Math.max(0, drag.at.x + dx / f.w)), y: Math.min(1, Math.max(0, drag.at.y + dy / f.h)) };
      put();
    });
    function drop() {
      if (drag && moved) { try { localStorage.setItem(key, JSON.stringify(at)); } catch (e) {} }
      drag = null;
    }
    window.addEventListener('pointerup', drop);
    window.addEventListener('pointercancel', drop);
    el.addEventListener('click', function (e) {   // the end of a drag is not a press
      if (moved) { e.stopImmediatePropagation(); e.preventDefault(); moved = false; }
    }, true);
    if (window.ResizeObserver) new ResizeObserver(put).observe(el);
    movers.push(put);
    return put;
  }
  function putAll() { movers.forEach(function (put) { put(); }); }
  window.addEventListener('resize', putAll);
  if (window.visualViewport) {
    window.visualViewport.addEventListener('resize', putAll);
    window.visualViewport.addEventListener('scroll', putAll);
  }

  // part: bar
  // A small bar floats over the page, at the bottom right until it is moved.
  // It is there only while the review is open: *Note* writes one on the whole page (*Comment ✓* on the words
  // selected), Talk listens, the count opens the first comment, and Export, there when there is
  // something to export, copies everything at once; after it, Clear can empty the page for the next round. A selection is kept as soon as it is made, because tapping a button can clear it.
  var bar = document.createElement('div');
  bar.className = 'rv-bar';
  bar.hidden = true;
  bar.setAttribute('role', 'toolbar');
  bar.setAttribute('aria-label', 'Bubble Star, the review mode');
  bar.innerHTML =
    '<span class="rv-heard" aria-live="polite"></span>' +
    (own ? '<button type="button" data-do="mode" aria-label="Close review">×</button>' : '') +   // a button of the page's own closes it too
    '<button type="button" data-do="help" class="rv-ask" aria-label="What is this bar?">?</button>' +
    '<button type="button" data-do="add" class="rv-add">Note</button>' +
    '<button type="button" data-do="language" class="rv-while"></button>' +
    '<button type="button" data-do="told" class="rv-while">OK</button>' +
    '<button type="button" data-do="talk" aria-label="Talk about the page while you read it">Talk</button>' +
    '<button type="button" data-do="next" class="rv-count"></button>' +
    '<button type="button" data-do="export">Export</button>' +
    '<button type="button" data-do="clear" class="rv-clear">Clear</button>';
  document.body.appendChild(bar);
  movable(bar, 'nimib-review-bar', 1, 1, '*');
  var pending = null;
  document.addEventListener('selectionchange', function () {
    if (!on) return;
    var sel = document.getSelection();
    if (talker && talker.talking()) { pointAtSelection(sel); return; }
    if (sel.rangeCount && !sel.isCollapsed && root.contains(sel.getRangeAt(0).commonAncestorContainer)) {
      pending = describe(sel.getRangeAt(0));
    } else {
      setTimeout(function () { if (document.getSelection().isCollapsed) { pending = null; show(); } }, 400);
    }
    show();
  });
  bar.addEventListener('click', function (e) {
    var b = e.target.closest('button');
    if (!b) return;
    var act = b.dataset.do;
    if (act === 'mode') setMode(!on);
    if (act === 'help') explain();
    if (act === 'next') step(1);
    if (act === 'add') add();
    if (act === 'export') copyAll(b);
    if (act === 'clear') { if (b.dataset.sure) clearAll(); else { b.dataset.sure = 'yes'; b.textContent = 'Clear all?'; } }
    if (act === 'talk') { if (talker.talking()) { talker.stop(); showTalk(); } else startTalk(); }
    if (act === 'language') { talker.nextLanguage(); showTalk(); }
    if (act === 'told') { told = ''; bar.classList.remove('rv-deaf'); showTalk(); }
  });
  root.addEventListener('click', function (e) {   // a tap on marked words opens them, anywhere else closes
    if (!on || (talker && talker.talking()) || !document.getSelection().isCollapsed) return;
    var m = e.target.closest('mark.rv-mark');
    if (m) {
      var n = notes.find(function (x) { return x.id === m.dataset.id; });
      if (n) select(n);
    } else if (current >= 0 && !e.target.closest('a, button')) leave();
  });
  function show() {
    var c = bar.querySelector('.rv-count');
    c.textContent = full ? 'Storage full: export' : notes.length;
    c.hidden = !full && !notes.length;
    c.setAttribute('aria-label', counted(notes.length, 'comment') + ': open the first');
    bar.querySelector('[data-do="export"]').hidden = !notes.length && !talks.length && !waiting().length;
    var clear = bar.querySelector('.rv-clear');
    clear.hidden = !copiedAll;
    clear.textContent = 'Clear';
    delete clear.dataset.sure;
    bar.querySelector('[data-do="talk"]').hidden = !talker;
    var add = bar.querySelector('.rv-add');
    add.textContent = pending ? 'Comment ✓' : 'Note';   // says what it will do: on the words, or on the page
    add.classList.toggle('rv-selected', !!pending);
    add.setAttribute('aria-label', pending ? 'Comment on the selected text' : 'Comment on the whole page');
    sheet.querySelector('.rv-which').textContent = (current + 1) + ' of ' + notes.length;
    sheet.querySelectorAll('[data-do="prev"], [data-do="next"]').forEach(function (b) { b.disabled = notes.length < 2; });
  }

  // part: talk
  // Talk, in the bar, listens while the reader scrolls and points at things (talk.js, beside this
  // file; without it there is no Talk). The bar then shows the last words heard, the language, and
  // Stop. A talk is kept like the comments, one list per page and version, and goes in the same export.
  var TALKS = 'nimib-talks:' + page.page + '@v', talks = read(TALKS + page.version), told = '', going = '';
  var talker = !window.nimibTalk ? null : window.nimibTalk({
    root: root,
    languages: (page.talkLanguages || 'en-US').split(' '),
    where: function (el, y) {   // the last heading above this height, and the figure this is in
      var found = null;
      root.querySelectorAll('h2, h3').forEach(function (h) {
        if (h.getClientRects().length && h.getBoundingClientRect().top <= y) found = h;
      });
      return place({ title: found ? found.textContent.trim() : '', id: found ? found.id : '' }, figureOf(el));
    },
    say: function (text, warn) { bar.querySelector('.rv-heard').textContent = text; bar.classList.toggle('rv-deaf', !!warn); },
    change: function (t) { keepTalk(t); },
    before: function () { return talks.reduce(function (n, t) { return n + t.taps; }, 0); },
    done: function (t, problem) {
      if (t) keepTalk(t); else talks = talks.filter(function (x) { return x.at !== going; });   // every tap was taken back
      told = problem;
      bar.classList.toggle('rv-deaf', !!problem);
      showTalk(); show();
    }
  });
  function counted(n, what) { return n + ' ' + what + (n === 1 ? '' : 's'); }
  function keepTalk(t) {   // the talk that is going on takes its own place in the list
    copiedAll = false; going = t.at;
    talks = talks.filter(function (x) { return x.at !== t.at; }).concat([t]);
    try { localStorage.setItem(TALKS + page.version, JSON.stringify(talks)); full = false; } catch (e) { full = true; }
  }
  function startTalk() {
    if (current >= 0) leave();
    document.getSelection().removeAllRanges();
    pending = null; told = '';
    bar.classList.remove('rv-deaf');
    talker.start();
    showTalk();
  }
  function showTalk() {
    var talking = talker.talking();
    bar.classList.toggle('rv-talking', talking || !!told);
    document.body.classList.toggle('rv-pointing', talking);
    bar.querySelector('[data-do="talk"]').textContent = talker.listening() ? 'Stop' : 'Talk';
    bar.querySelector('[data-do="talk"]').classList.toggle('rv-stop', talker.listening());
    bar.querySelector('[data-do="told"]').hidden = talking;
    var b = bar.querySelector('[data-do="language"]'), language = talker.language();
    b.hidden = !talking || (page.talkLanguages || '').indexOf(' ') < 0;
    b.textContent = language.slice(0, 2).toUpperCase();
    b.setAttribute('aria-label', 'Listening for ' + language + '. Change the language');
    if (told) bar.querySelector('.rv-heard').textContent = told;
  }
  var choosing = 0;
  function pointAtSelection(sel) {   // words selected while talking are pointed at, once the selection rests
    clearTimeout(choosing);
    if (!sel.rangeCount || sel.isCollapsed || !root.contains(sel.getRangeAt(0).commonAncestorContainer)) return;
    var d = describe(sel.getRangeAt(0)), at = sel.getRangeAt(0);
    if (d) choosing = setTimeout(function () {
      var b = at.getClientRects()[0] || at.getBoundingClientRect();
      talker.point('selected “' + flat(d.quote).trim() + '”', place(d.section, d.figure), { x: b.left + b.width / 2, y: b.top + b.height / 2 });
    }, 900);
  }
  function talkText(list) {
    var out = [];
    list.forEach(function (t, i) {
      out.push('## Talk ' + (i + 1) + ', ' + t.at.slice(0, 16).replace('T', ' ') + ' UTC, ' + t.lasted + ' long', '');
      if (t.from) out.push('From page revision ' + t.from + '.', '');
      out.push(t.text, '');
    });
    return out;
  }

  // part: sheet
  // The comment that is open is in a small box, at the top of what is in sight until it is moved, by
  // the line of buttons on it: ‹ and › for the comment before and after, Delete, and Done, which a tap
  // on the page does too. There is no Save and no Cancel: what is typed is kept as it is typed, and a
  // comment left empty is dropped. The words it is about stay in view under it, marked. There
  // are no kinds: to replace the words, the note says so ("Replace with: ..."), or "Remove". A
  // screenshot is pasted in the note, like text: the note is an editable box, so a phone offers
  // to paste an image there. While the sheet is open the page may not zoom.
  var viewport = document.querySelector('meta[name="viewport"]');
  var looseViewport = viewport ? viewport.content : '';
  function noZoom(yes) {
    if (viewport) viewport.content = yes ? looseViewport + ', maximum-scale=1' : looseViewport;
  }
  var sheet = document.createElement('div');
  sheet.className = 'rv-panel';
  sheet.hidden = true;
  sheet.innerHTML =
    '<div class="rv-head"><button type="button" data-do="prev" aria-label="Previous comment">‹</button>' +
    '<span class="rv-which" aria-live="polite"></span>' +
    '<button type="button" data-do="next" aria-label="Next comment">›</button>' +
    '<span class="rv-whole">whole page</span>' +
    '<button type="button" data-do="delete" class="rv-danger" aria-label="Delete this comment">Delete</button>' +
    '<button type="button" data-do="done">Done</button></div>' +
    '<div class="rv-note" contenteditable="true" role="textbox" aria-multiline="true" aria-label="Comment"' +
    ' data-placeholder="What should change, and why. To replace the words: Replace with: and the new text; ' +
    'to drop them: Remove. Paste a screenshot here too."></div>' +
    '<div class="rv-thumbs"></div>';
  document.body.appendChild(sheet);
  var noteBox = sheet.querySelector('.rv-note');
  var putSheet = movable(sheet, 'nimib-review-box', 0.5, 0, '.rv-head');
  sheet.querySelector('.rv-head').addEventListener('click', function (e) {
    var b = e.target.closest('button');
    if (!b) return;
    if (b.dataset.do === 'prev') step(-1);
    if (b.dataset.do === 'next') step(1);
    if (b.dataset.do === 'delete' && notes[current]) remove(notes[current]);
    if (b.dataset.do === 'done') leave();
  });
  noteBox.addEventListener('focus', function () {   // the keyboard takes a moment to rise: follow it, then show the words
    var until = Date.now() + 700;
    (function follow() { putAll(); if (Date.now() < until) requestAnimationFrame(follow); else keepInView(); })();
  });
  function add() {
    var n = Object.assign({ text: '', quote: '', prefix: '', suffix: '', section: { title: '', id: '' } }, pending || {});
    n.id = 'c' + Date.now().toString(36);
    n.at = new Date().toISOString();
    notes.push(n);
    document.getSelection().removeAllRanges();
    pending = null;
    select(n);
    noteBox.focus({ preventScroll: true });
  }
  function select(n) {
    var was = notes[current];
    if (was && was !== n) drop(was);
    drawAll();
    current = notes.indexOf(n);
    root.querySelectorAll('mark.rv-current').forEach(function (m) { m.classList.remove('rv-current'); });
    var ms = root.querySelectorAll('mark.rv-mark[data-id="' + n.id + '"]');
    ms.forEach(function (m) { m.classList.add('rv-current'); });
    sheet.querySelector('.rv-whole').hidden = !!n.quote;
    noteBox.textContent = n.text || '';
    thumbs();
    sheet.hidden = false;
    putSheet();
    noZoom(true);
    keepInView();
    show();
  }
  function step(d) {
    if (!notes.length) return;
    var target = notes[((current < 0 ? (d > 0 ? -1 : 0) : current) + d + notes.length) % notes.length];
    if (target !== notes[current]) select(target);
  }
  function leave() {   // close the sheet; an empty comment goes
    var n = notes[current];
    current = -1;
    sheet.hidden = true;
    noZoom(false);
    if (n) drop(n);
    root.querySelectorAll('mark.rv-current').forEach(function (m) { m.classList.remove('rv-current'); });
    show();
  }
  function empty(n) { return !(n.text || '').trim() && !(n.images || []).length && n.replacement == null; }
  function drop(n) { if (empty(n)) { notes = notes.filter(function (x) { return x !== n; }); save(); drawAll(); } }
  function remove(n) {
    notes = notes.filter(function (x) { return x !== n; });
    save();
    current = -1;
    sheet.hidden = true;
    noZoom(false);
    drawAll();
    show();
  }
  function keepInView() {   // the marked words, where the box and the keyboard do not cover them
    var m = root.querySelector('mark.rv-current'), v = window.visualViewport;
    if (!m || sheet.hidden) return;
    var top = v ? v.offsetTop : 0, bottom = top + (v ? v.height : window.innerHeight);
    var box = sheet.getBoundingClientRect(), words = m.getBoundingClientRect();
    if (box.top - top < bottom - box.bottom) top = box.bottom; else bottom = box.top;
    if (words.top >= top + 8 && words.bottom <= bottom - 8) return;
    window.scrollBy({ top: words.top - top - 24, behavior: 'smooth' });
  }
  noteBox.addEventListener('input', function () {
    var n = notes[current];
    if (!n) return;
    n.text = noteBox.innerText.trim();
    save();
    show();
  });
  function thumbs() {
    var n = notes[current], shots = (n && n.images) || [];
    var box = sheet.querySelector('.rv-thumbs');
    box.innerHTML = '';
    box.hidden = !shots.length;
    shots.forEach(function (src, i) {
      var t = document.createElement('div');
      t.className = 'rv-thumb';
      t.innerHTML = '<img alt="screenshot ' + (i + 1) + '"><button type="button" aria-label="Remove screenshot ' + (i + 1) + '">×</button>';
      t.querySelector('img').src = src;
      t.querySelector('img').addEventListener('click', function () { zoom(src); });
      t.querySelector('button').addEventListener('click', function () {
        shots.splice(i, 1);
        n.images = shots.length ? shots : undefined;
        save(); thumbs();
      });
      box.appendChild(t);
    });
  }
  function shrink(blob, width, quality) {   // an image as a JPEG at most `width` pixels wide
    return new Promise(function (ok, ko) {
      var img = new Image(), url = URL.createObjectURL(blob);
      img.onload = function () {
        var k = Math.min(1, width / img.naturalWidth), c = document.createElement('canvas');
        c.width = Math.round(img.naturalWidth * k); c.height = Math.round(img.naturalHeight * k);
        c.getContext('2d').drawImage(img, 0, 0, c.width, c.height);
        URL.revokeObjectURL(url);
        ok(c.toDataURL('image/jpeg', quality));
      };
      img.onerror = ko;
      img.src = url;
    });
  }
  noteBox.addEventListener('paste', function (e) {   // an image goes to the screenshots, text stays plain text
    e.preventDefault();
    var n = notes[current];
    var files = [].filter.call(e.clipboardData.files || [], function (f) { return /^image\//.test(f.type); });
    Promise.all(files.map(function (b) { return shrink(b, 900, 0.72); })).then(function (srcs) {
      if (!srcs.length || !n) return;
      n.images = (n.images || []).concat(srcs);
      save(); thumbs(); keepInView(); show();
    });
    var text = e.clipboardData.getData('text/plain');
    if (text) document.execCommand('insertText', false, text);
  });
  noteBox.addEventListener('drop', function (e) { e.preventDefault(); });   // no images inside the text

  // part: zoom
  // A tap on a screenshot shows it as large as the screen allows, with Copy image: an export is text
  // and only names the screenshots, so each is pasted after it.
  var lens = document.createElement('dialog');
  lens.className = 'rv-zoom';
  lens.innerHTML = '<button type="button" aria-label="Close">×</button><img alt="screenshot"><button type="button" class="rv-copy-image">Copy image</button>';
  document.body.appendChild(lens);
  lens.addEventListener('click', function () { lens.close(); });
  lens.querySelector('.rv-copy-image').hidden = !(navigator.clipboard && window.ClipboardItem);
  lens.querySelector('.rv-copy-image').addEventListener('click', function (e) {
    e.stopPropagation();
    var b = e.target, src = lens.querySelector('img').src;
    navigator.clipboard.write([new ClipboardItem({ 'image/png': png(src) })])
      .then(function () { say(b, 'Copied ✓'); }, function () { say(b, 'Blocked'); });
  });
  function say(button, word) {   // a button answers in its own place, for a moment
    var label = button.dataset.label || button.textContent;
    button.dataset.label = label;
    button.textContent = word;
    clearTimeout(button.saying);
    button.saying = setTimeout(function () { button.textContent = label; }, 2000);
  }
  function png(src) {   // the clipboard takes PNG images everywhere, JPEG not always
    return new Promise(function (ok, ko) {
      var img = new Image();
      img.onload = function () {
        var c = document.createElement('canvas');
        c.width = img.naturalWidth; c.height = img.naturalHeight;
        c.getContext('2d').drawImage(img, 0, 0);
        c.toBlob(ok, 'image/png');
      };
      img.onerror = ko;
      img.src = src;
    });
  }
  function zoom(src) { lens.querySelector('img').src = src; lens.showModal(); }

  // part: export
  // The comments as one text, for a person and for an agent: a title, a YAML block that says which
  // page, version and source they are on, then one Markdown section per comment, in page order.
  // A press on Export copies all of it, and nothing opens: the reader edits it where it is pasted.
  // The comments and talks of an older revision of the page that were never copied come along, each
  // with the revision it was made on. Only when the browser refuses to copy does the text open, to
  // be copied by hand.
  function yaml(s) { return JSON.stringify(String(s)); }   // a JSON string is a YAML string
  function flat(s) { return s.replace(/\s+/g, ' '); }
  function quoted(s) { return flat(s).trim(); }
  function fence(s) {
    var f = '~~~';
    while (s.indexOf(f) >= 0) f += '~';
    return f + 'text\n' + s.trim() + '\n' + f;
  }
  function shotName(i, k) { return 'review-r' + page.version + '-' + (i + 1) + '-' + (k + 1) + '.jpg'; }
  function place(section, figure) {   // 'In “The memory” (#the-memory), section 2.1, figure 3'
    var number = section ? sectionNumber(section.id) : '';
    return (section && section.title ? 'In “' + section.title + '”' + (section.id ? ' (#' + section.id + ')' : '') : 'At the top') +
      (number ? ', section ' + number : '') + (figure ? ', figure ' + figure : '');
  }
  function exportText(list, spoken) {
    // a chat shows a pasted text as Markdown: a yaml fence is a tidy box under the title.
    var out = ['# Review of “' + page.title + '”, page revision ' + page.version, '',
      '```yaml',
      'format: nimib-review/6',
      'title: ' + yaml(page.title),
      'page: ' + yaml(location.origin + location.pathname),
      'source: ' + yaml(page.source),
      'version: ' + yaml(page.version),
      'commit: ' + yaml(page.commit || ''),
      'exported: ' + yaml(new Date().toISOString()),
      'comments: ' + list.length,
      'talks: ' + spoken.length,
      '```', ''];
    list.forEach(function (n, i) {
      var where = n.quote ? place(n.section, n.figure) : 'On the whole page';
      out.push('## ' + (i + 1) + '. ' + where, '');
      if (n.from) out.push('From page revision ' + n.from + (n.commit ? ' (commit ' + n.commit + ')' : '') + '.', '');
      if (n.quote) {
        out.push('> ' + quoted(n.quote), '');
        out.push('Around it: “…' + flat(n.prefix) + '⟦' + flat(n.quote) + '⟧' + flat(n.suffix) + '…”', '');
        if (n.found === false) out.push('(Not found on the page any more.)', '');
      }
      // a comment kept from version 6 or before may still have a kind of its own
      if (n.kind === 'cut' || (n.kind === 'replace' && !(n.replacement || '').trim())) out.push('Remove these words.', '');
      else if (n.kind === 'replace') out.push('Replace with:', '', fence(n.replacement), '');
      if (n.text) out.push(n.text, '');
      if (n.images) out.push('Screenshots: ' + n.images.map(function (src, k) { return shotName(i, k); }).join(', '), '');
    });
    return out.concat(talkText(spoken)).join('\n');
  }
  var COPIED = 'nimib-review-copied:' + page.page;   // when the last export of this page was copied
  function waiting() {
    // what older revisions of this page left in this browser and no export has copied yet, the
    // newest revision first: [{ version, notes, talks }]
    var since = '', found = {};
    try {
      since = localStorage.getItem(COPIED) || '';
      Object.keys(localStorage).forEach(function (k) {
        [PREFIX + page.page + '@v', TALKS].forEach(function (start, i) {
          var v = k.slice(start.length);
          if (k.indexOf(start) !== 0 || v === page.version) return;
          var fresh = read(k).filter(function (x) { return x.at > since; });
          fresh.forEach(function (x) { x.from = v; });
          if (!fresh.length) return;
          found[v] = found[v] || { version: v, notes: [], talks: [] };
          found[v][i ? 'talks' : 'notes'] = fresh;
        });
      });
    } catch (e) {}
    return Object.keys(found).map(function (v) { return found[v]; })
      .sort(function (a, b) { return (parseInt(b.version, 10) || 0) - (parseInt(a.version, 10) || 0); });
  }
  function copyAll(button) {
    if (current >= 0) leave();
    var idx = textIndex(), list = notes.slice(), spoken = talks.slice();
    waiting().forEach(function (old) {
      old.notes.forEach(function (n) { if (n.quote) n.found = !!locate(n, idx); });
      list = list.concat(old.notes);
      spoken = spoken.concat(old.talks);
    });
    var text = exportText(list, spoken);
    function done() {
      try { localStorage.setItem(COPIED, new Date().toISOString()); } catch (e) {}
      copiedAll = true;
      show();
      say(button, 'Copied ✓');
    }
    function byHand() {   // no clipboard here (a page inside another may have none): the old way, then the text itself
      area.value = text;
      box.showModal();
      area.select();
      var ok = false;
      try { ok = document.execCommand('copy'); } catch (e) {}
      if (ok) { box.close(); done(); }
    }
    if (navigator.clipboard) navigator.clipboard.writeText(text).then(done, byHand); else byHand();
  }
  function clearAll() {   // every comment and talk on this page, those of older revisions too
    if (current >= 0) leave();
    notes = []; talks = [];
    if (talker) talker.forget();
    talks = [];   // stopping it may have kept it once more
    try {
      Object.keys(localStorage).forEach(function (k) {
        if (k.indexOf(PREFIX + page.page + '@v') === 0 || k.indexOf(TALKS) === 0) localStorage.removeItem(k);
      });
    } catch (e) {}
    full = false; copiedAll = false;
    drawAll(); show();
  }
  var box = document.createElement('dialog');
  box.className = 'rv-sheet rv-export';
  box.innerHTML = '<form method="dialog"><p class="rv-where">This browser did not let the page copy. Copy the text from here.</p>' +
    '<textarea rows="12" spellcheck="false" readonly></textarea><div class="rv-actions"><button class="rv-save">Close</button></div></form>';
  document.body.appendChild(box);
  var area = box.querySelector('textarea');

  // part: help
  // A small window says what the bar is for. It opens by itself the first time a review is opened in
  // this browser, on any page of the site, and after that only from the ? in the bar.
  var HELPED = 'nimib-review-explained', known = false;
  var help = document.createElement('dialog');
  help.className = 'rv-sheet rv-help';
  help.setAttribute('aria-label', 'Bubble Star');
  help.innerHTML = '<form method="dialog"><h2>Bubble Star</h2>' +
    '<p>This is how you comment on a page. With the small bar you can tell the author what you think while you read. Nothing on the page changes for other readers, and nobody sees your comments until you send them.</p>' +
    '<ul><li><b>Note</b>: write a comment. Select some words first to comment on them.</li>' +
    '<li><b>Talk</b>: say what you think, and tap what you are talking about.</li>' +
    '<li><b>Export</b>: copy all your comments, to send them. It appears after your first one.</li></ul>' +
    '<p>You can drag the bar out of the way.</p>' +
    '<div class="rv-actions"><a target="_blank" rel="noopener">How it works</a><button class="rv-save">Got it</button></div></form>';
  document.body.appendChild(help);
  if (page.help) help.querySelector('a').href = page.help; else help.querySelector('a').remove();
  help.addEventListener('click', function (e) { if (e.target === help) help.close(); });   // beside the window
  function explained() {
    try { return known || localStorage.getItem(HELPED) === '1'; } catch (e) { return known; }
  }
  function explain() {
    known = true;
    try { localStorage.setItem(HELPED, '1'); } catch (e) {}
    help.showModal();
  }

  var wasOn = false;
  try { wasOn = localStorage.getItem(MODE) === '1'; } catch (e) {}
  if (new URLSearchParams(location.search).has('review')) wasOn = true;   // a link to page/?review opens the review
  setMode(wasOn);
})();
