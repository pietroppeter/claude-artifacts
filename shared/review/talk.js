// Talk: speak about a page while reading it, and point at things with a finger. The browser turns
// the speech into words (SpeechRecognition); this file puts beside them what was on the screen and
// what was tapped, in the order it happened, as Markdown for a coding agent.
//
// It knows nothing of the page it is on, nor of the review mode that uses it (review.js), so it can
// move to nimib with it. No dependencies. It gives one function:
//
//   var talker = nimibTalk({
//     root: the element that holds the page's text,
//     languages: ['en-US', 'it-IT'],           the first is the default
//     where: function (element, y) -> string,  the words for a place: a section, a figure
//     say: function (text, warn) {},           what to show while it listens; warn when it hears nothing
//     change: function (talk) {},              the talk so far, to keep: { at, language, lasted, taps, text }
//     done: function (talk, problem) {},       it stopped; talk is null when nothing was said or tapped
//     before: function () -> number            how many taps earlier talks of this page have, to count on from there
//   });
//   talker.start(); talker.stop(); talker.talking(); talker.language(); talker.nextLanguage();
//   talker.listening()                         false while it waits for the last words after stop()
//   talker.forget()                            the next start begins a new talk
//   talker.point(what, where, { x, y })        something else the reader pointed at, such as a selection
//
// After stop(), start() goes on with the same talk, as often as one likes: its taps keep their squares and
// their numbers. A talk ends with forget(), or when the page is left.
//
// A tap inside an element with data-no-talk, such as the buttons of the tool that uses this, is not noted.
//
// Chrome and Safari may send the sound to their maker's service to recognise it. This file sends nothing.
(function () {
  'use strict';

  // ---- the text, from what was heard and what happened

  // A phrase is { shots: [{ t, text }], text }: the browser's guesses while it was spoken, and its last
  // word on it. A mark is { t, kind: 'tap' | 'view', ... }. Words reach the page after they are said, so a
  // mark goes after the words that had arrived LAG later. On an iPhone, in the first trial, half a
  // second left the marks a few words early.
  var LAG = 1200;
  function words(s) { return s.trim().split(/\s+/).filter(Boolean); }

  function plain(s) { return words(s.toLowerCase().replace(/[.,;:!?“”"’']/g, '')); }
  function holds(text, guess) {   // is at least half of a guess in this text? One or two words are too few to tell
    var there = plain(text), asked = plain(guess);
    var found = asked.filter(function (w) { var i = there.indexOf(w); if (i >= 0) there.splice(i, 1); return i >= 0; }).length;
    return asked.length < 3 || found >= asked.length / 2;
  }

  function weave(phrases, marks) {
    var out = [], left = marks.slice().sort(function (a, b) { return a.t - b.t; });
    phrases.slice().sort(function (a, b) { return a.shots[0].t - b.shots[0].t; }).forEach(function (p) {
      var said = words(p.text), from = 0, last = p.shots[p.shots.length - 1].t;
      while (left.length && left[0].t <= last) {
        var m = left.shift(), n = 0;
        p.shots.forEach(function (s) { if (s.t <= m.t + LAG) n = words(s.text).length; });
        n = Math.max(from, Math.min(n, said.length));
        if (n > from) out.push({ words: said.slice(from, n).join(' ') });
        out.push({ mark: m });
        from = n;
      }
      if (from < said.length) out.push({ words: said.slice(from).join(' ') });
    });
    left.forEach(function (m) { out.push({ mark: m }); });
    return out;
  }

  function clock(ms) {
    var s = Math.max(0, Math.round(ms / 1000));
    return Math.floor(s / 60) + ':' + ('0' + s % 60).slice(-2);
  }

  function compose(talk) {
    var parts = [], now = null;
    weave(talk.phrases, talk.marks).forEach(function (piece) {
      if (piece.mark && piece.mark.kind === 'view') {
        if (now && now.where === piece.mark.where) return;
        now = { where: piece.mark.where, sees: piece.mark.sees, t: piece.mark.t, text: [], taps: [] };
        parts.push(now);
        return;
      }
      if (!now) {   // words that came before the first look was placed belong to what was on the screen when it began
        var first = talk.marks.filter(function (m) { return m.kind === 'view'; })[0] || { where: 'At the top', sees: '' };
        now = { where: first.where, sees: first.sees, t: talk.began, text: [], taps: [] }; parts.push(now);
      }
      if (piece.words) now.text.push(piece.words);
      else { now.text.push('[tap ' + piece.mark.n + ']'); now.taps.push(piece.mark); }
    });
    var out = [];
    parts.filter(function (p) { return p.text.length; }).forEach(function (p, i) {   // not a place only scrolled past
      out.push('### ' + (i + 1) + '. ' + p.where + ', at ' + clock(p.t - talk.began), '');
      if (p.sees) out.push('On the screen: “' + p.sees + '”', '');
      out.push(p.text.join(' '), '');
      p.taps.forEach(function (m) {
        out.push('- tap ' + m.n + ', at ' + clock(m.t - talk.began) + ': ' + m.what + (m.where !== p.where ? ' (' + m.where + ')' : ''));
      });
      if (p.taps.length) out.push('');
    });
    if (talk.trouble.length) {
      out.push('What went wrong: ' + talk.trouble.map(function (l) { return 'at ' + clock(l.t - talk.began) + ', ' + l.what; }).join('; ') + '.', '');
    }
    return out.join('\n').trim();
  }

  // ---- what is under a finger

  function flat(s) { return (s || '').replace(/\s+/g, ' ').trim(); }
  function short(s, n) { s = flat(s); return s.length > n ? s.slice(0, n).replace(/\s\S*$/, '') + '…' : s; }

  function wordAt(x, y) {   // the word under the finger, between ⟦ ⟧, with some words around it
    var node, at, r;
    if (document.caretPositionFromPoint) {
      r = document.caretPositionFromPoint(x, y); if (r) { node = r.offsetNode; at = r.offset; }
    } else if (document.caretRangeFromPoint) {
      r = document.caretRangeFromPoint(x, y); if (r) { node = r.startContainer; at = r.startOffset; }
    }
    if (!node || node.nodeType !== 3) return '';
    var s = node.data, a = at, b = at;
    while (a > 0 && /\S/.test(s[a - 1])) a--;
    while (b < s.length && /\S/.test(s[b])) b++;
    if (a === b) return '';
    var range = document.createRange(); range.setStart(node, a); range.setEnd(node, b);
    var box = range.getBoundingClientRect();
    if (x < box.left - 12 || x > box.right + 12 || y < box.top - 12 || y > box.bottom + 12) return '';
    var block = node.parentElement.closest('p, li, h1, h2, h3, td, th, pre, figcaption, blockquote, div') || node.parentElement;
    var pre = document.createRange(); pre.setStart(block, 0); pre.setEnd(node, a);
    var post = document.createRange(); post.setStart(node, b); post.setEnd(block, block.childNodes.length);
    return '“…' + pre.toString().replace(/\s+/g, ' ').slice(-40) + '⟦' + s.slice(a, b) + '⟧' +
      post.toString().replace(/\s+/g, ' ').slice(0, 40) + '…”';
  }

  function nameOf(control) {
    var img = control.querySelector('img[alt]');
    return short(control.getAttribute('aria-label') || control.textContent || (img && img.alt) || control.title || control.name || control.type, 60);
  }

  function writtenNear(svg, x, y) {   // what a drawing says at this place, such as the number in a tile
    var best = '', least = 30;
    svg.querySelectorAll('text').forEach(function (t) {
      var b = t.getBoundingClientRect();
      var far = Math.hypot(Math.max(b.left - x, 0, x - b.right), Math.max(b.top - y, 0, y - b.bottom));
      if (far < least && flat(t.textContent)) { least = far; best = flat(t.textContent); }
    });
    return best;
  }

  function whatIs(el, x, y) {
    var control = el.closest('button, a, input, select, textarea, summary, label');
    if (control) {
      return (control.tagName === 'A' ? 'the link' : control.tagName === 'BUTTON' ? 'the button' :
        control.type === 'range' ? 'the slider' : control.tagName === 'SUMMARY' ? 'the fold' : 'the control') + ' “' + nameOf(control) + '”';
    }
    var picture = el.closest('svg, canvas, img, video');
    if (picture) {
      while (picture.parentElement && picture.parentElement.closest('svg')) picture = picture.parentElement.closest('svg');
      var box = picture.getBoundingClientRect(), name = short(picture.getAttribute('aria-label') || picture.alt, 60);
      var near = picture.tagName.toLowerCase() === 'svg' ? short(writtenNear(picture, x, y), 60) : '';
      return (near ? '“' + near + '” in ' : '') + 'the picture' + (name ? ' “' + name + '”' : '') + ', ' +
        Math.round(100 * (x - box.left) / box.width) + '% from its left and ' + Math.round(100 * (y - box.top) / box.height) + '% from its top';
    }
    var word = wordAt(x, y);
    if (word) return (el.closest('pre') ? 'the code ' : 'the words ') + word;
    var block = el.closest('p, li, h1, h2, h3, pre, table, figure');
    return block ? 'beside “' + short(block.textContent, 60) + '”' : 'an empty place';
  }

  // ---- listening

  window.nimibTalk = function (options) {
    var Recognition = window.SpeechRecognition || window.webkitSpeechRecognition;
    var root = options.root, languages = options.languages && options.languages.length ? options.languages : ['en-US'];
    var KEY = 'nimib-talk-language', language = languages[0];
    try { if (languages.indexOf(localStorage.getItem(KEY)) >= 0) language = localStorage.getItem(KEY); } catch (e) {}
    var talk = null, rec = null, on = false, session = null, failures = 0, waiting = 0, ending = 0, kept = 0, last = 0;
    var deaf = false, seen = [];   // the last start gave no words; what each recogniser since this start told us
    var worked = false, tries = 0, any = false;   // the microphone has worked on this page; starts that gave nothing; words since the last start

    function now(t) { return (t || Date.now()) - talk.away; }   // the talk's own time, without its pauses

    function wrong(what) { if (talk) talk.trouble.push({ t: now(), what: what }); }
    function made() {
      if (!talk.phrases.length && !talk.marks.some(function (m) { return m.kind === 'tap'; })) return null;
      return { at: new Date(talk.began).toISOString(), language: talk.languages.join(', '),
        lasted: clock((talk.ended || now()) - talk.began),
        taps: talk.marks.filter(function (m) { return m.kind === 'tap'; }).length, text: compose(talk) };
    }
    function keep() {   // now and then, so that a reload does not lose what was said
      if (Date.now() - kept < 2000) return;
      kept = Date.now();
      var t = made();
      if (t && options.change) options.change(t);
    }

    function heard(s, i, text, final) {
      text = text.trim();
      var p = s.phrases[i], t = now();
      if (!text) return;   // Safari sometimes ends a phrase with nothing: keep the last guess
      if (p && !final) {
        // Safari may start a phrase over after a pause and drop what it had: keep both
        var had = words(p.text), has = words(text);
        if ((had.length >= 4 && has.length <= had.length / 2 && had[0].toLowerCase() !== has[0].toLowerCase()) || !holds(text, p.text)) {
          (s.kept[i] = s.kept[i] || []).push(p);
          p = null;
        }
      }
      if (final && p) {
        // The browser's last word may be about only a part of what it guessed: the pieces it holds become
        // one phrase, and a piece it does not hold stays as it was guessed, or its words would be lost.
        var pieces = (s.kept[i] || []).concat([p]), inside = pieces.filter(function (k) { return holds(text, k.text); });
        s.kept[i] = null;
        p = inside[0];
        if (inside.length > 1) {
          var shots = [], before = 0;
          inside.forEach(function (k) {   // the guesses of each piece, counted from the start of the whole
            var most = 0;
            k.shots.forEach(function (shot) {
              var n = words(shot.text).length; most = Math.max(most, n);
              shots.push({ t: shot.t, text: words(text).slice(0, before + n).join(' ') });
            });
            before += most;
          });
          talk.phrases = talk.phrases.filter(function (q) { return inside.indexOf(q) < 0; });
          p = { shots: shots, text: text };
          talk.phrases.push(p);
        }
      }
      if (!p) { p = { shots: [], text: '' }; talk.phrases.push(p); }
      s.phrases[i] = p;
      // a final text that comes long after the last guess must not swallow the marks in between
      if (!final || !p.shots.length) p.shots.push({ t: t, text: text });
      p.text = text;
      options.say(words(text).slice(-12).join(' '));
    }

    function listen() {
      var mine = { phrases: [], kept: [], results: 0, began: Date.now(), help: '', told: [] };
      session = mine;
      seen.push(mine); if (seen.length > 6) seen.splice(1, 1);
      var r = rec = new Recognition();
      r.lang = language; r.continuous = true; r.interimResults = true;
      ['start', 'audiostart', 'soundstart', 'speechstart', 'speechend', 'audioend', 'end', 'nomatch', 'error'].forEach(function (name) {
        r.addEventListener(name, function (e) {   // for the export, when no words come: how far the microphone got
          if (mine.told.length < 12) mine.told.push(name === 'error' ? e.error : name);
          if (name === 'speechstart') mine.speech = true;
        });
      });
      r.onstart = r.onaudiostart = function () {
        if (mine !== session) return;
        mine.started = worked = true;
        if (on && !any && !seen.renewed) options.say('Listening: scroll, speak, tap');
      };
      r.onresult = function (e) {
        if (!talk || mine !== session) return;
        mine.results++; mine.started = worked = any = true;
        failures = tries = 0; last = Date.now();
        for (var i = e.resultIndex; i < e.results.length; i++) heard(mine, i, e.results[i][0].transcript, e.results[i].isFinal);
        keep();
      };
      r.onerror = function (e) {
        if (mine !== session || e.error === 'no-speech' || e.error === 'aborted') return;
        wrong('the browser said ' + e.error);
        failures++;
        mine.help = {
          'not-allowed': 'The microphone was refused. Allow it for this site in the browser’s settings, then tap Talk again.',
          'service-not-allowed': 'Speech is not available here. Open the page in Safari itself, with Dictation on (Settings, General, Keyboard).',
          'audio-capture': 'No microphone answered. Is another app using it?',
          'network': 'The speech service did not answer. Is the phone online?',
          'language-not-supported': 'This language is not available for speech here.'
        }[e.error] || '';
        if (mine.help && e.error !== 'network') {
          on = false;
          setTimeout(function () { if (mine === session) finish(mine.help); }, 1000);   // when no end follows
        }
      };
      r.onend = function () {   // it may stop by itself, after a silence: then it starts again
        if (mine !== session) return;
        if (!on) return finish(mine.help);
        if (!mine.results && Date.now() - mine.began < 1000) failures++;
        if (failures >= 4) return finish(mine.help || 'The browser keeps stopping the microphone. ' + AGAIN);
        setTimeout(function () { if (mine === session) { if (on) listen(); else finish(mine.help); } }, 150);
      };
      try { r.start(); } catch (e) { return finish('The microphone could not start: ' + e.message + '. ' + AGAIN); }
      // On an iPhone a later start may give nothing: no start, no words, no error, no end. Then a new
      // recogniser is tried, and if that is silent too the reader is told. The first start of a page
      // is left alone, because the browser may be asking for the microphone.
      if (worked) setTimeout(function () { if (mine === session && on && !mine.started) stuck(); }, 4000);
      // It may also say that it started, and then give no words however long one speaks. Nothing tells
      // that from a reader who is silent, so a new one is tried, once, and then the reader is told.
      setTimeout(function check() {
        if (mine !== session || !on || mine.results || !mine.started) return;
        if (mine.speech && !mine.waited) { mine.waited = true; setTimeout(check, 3000); return; }   // words may be on their way
        if (seen.renewed) { unheard(); return; }
        seen.renewed = true;
        if (!any) options.say('No words yet. Trying the microphone again…', true);
        drop();
        sessionFor('play-and-record');
        setTimeout(function () { if (on && !session) listen(); }, 300);
      }, 5000);
    }
    var AGAIN = 'Press Talk to try again. If it stays silent, reload the page: what you said is kept.';
    function stuck() {
      wrong('the microphone did not answer');
      if (++tries >= 2) return finish('The microphone did not start. ' + AGAIN);
      options.say('The microphone did not answer. Trying again…');
      drop();
      setTimeout(function () { if (on && !session) listen(); }, 300);
    }
    function unheard() {
      if (any) { options.say('No new words for a while. If you are speaking, press Stop, then Talk.'); return; }
      deaf = true;
      options.say('No words are coming. If you are speaking, press Stop, then Talk.', true);
    }
    function sessionFor(type) {   // Safari's name for what the page does with sound; 'auto' leaves it to the browser
      try { if (navigator.audioSession) navigator.audioSession.type = type; } catch (e) {}
    }
    function reopen(then) {   // after a start that heard nothing: open the microphone in another way and close it, so that the browser sets it up again
      var over = false, go = function (what) {
        if (over) return;
        over = true; seen.reopened = what;
        if (on && !session) then();
      };
      if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) return go('not possible');
      setTimeout(function () { go('no answer'); }, 8000);   // the browser may be asking the reader
      navigator.mediaDevices.getUserMedia({ audio: true }).then(function (stream) {
        setTimeout(function () {
          var track = stream.getTracks()[0], what = track && track.muted ? 'muted' : 'open';
          stream.getTracks().forEach(function (k) { k.stop(); });
          setTimeout(function () { go(what); }, 200);
        }, 300);
      }, function (e) { go(e.name); });
    }
    function history() {   // what the recognisers of this start told us, in a line
      var agent = /(Version|Chrome|CriOS|Firefox)\/[\d.]+/.exec(navigator.userAgent);
      return (agent ? agent[0] + '; ' : '') + (seen.reopened ? 'microphone opened again: ' + seen.reopened + '; ' : '') +
        seen.map(function (s, i) { return 'try ' + (i + 1) + ': ' + (s.told.join(' ') || 'nothing') + (s.results ? ' and ' + s.results + ' results' : ''); }).join(', ');
    }
    function drop() {   // let go of a recogniser, so that the next one finds the microphone free
      var r = rec; session = null; rec = null;
      if (!r) return;
      r.onstart = r.onaudiostart = r.onresult = r.onerror = r.onend = null;
      try { r.abort(); } catch (e) {}
    }

    function start() {
      if (talk && !talk.ended) return;
      if (talk) {   // go on: a pause counts two seconds, however long it was, which keeps the taps before it from the words after it
        talk.away += Date.now() - talk.stopped - 2000;
        talk.ended = 0;
        if (talk.languages.indexOf(language) < 0) talk.languages.push(language);
      } else {
        talk = { began: Date.now(), away: 0, ended: 0, stopped: 0, languages: [language], phrases: [], marks: [], trouble: [],
                 before: options.before ? options.before() : 0 };
      }
      failures = 0; kept = 0; tries = 0; any = false; last = Date.now(); seen = [];
      if (!Recognition) return finish('This browser cannot turn speech into text. Try the page in Safari or Chrome itself, not inside another app.');
      on = true;
      look();
      options.say('Starting the microphone…');
      waiting = setTimeout(function () { if (on && !any) options.say('No words yet. If you are speaking, press Stop, then Talk.', true); }, 11000);
      if (deaf) { deaf = false; session = null; reopen(listen); } else listen();
    }

    function stop() {
      if (!on) {   // pressed again while it waits for the last words: go on at once
        if (talk && !talk.ended) { finish(); start(); }
        return;
      }
      on = false;
      if (!session) return finish();   // between two recognisers there are no last words to wait for
      options.say('Waiting for the last words…');
      try { rec.stop(); } catch (e) {}
      ending = setTimeout(function () { finish(); }, 2000);
    }

    function finish(problem) {
      if (!talk || talk.ended) return;
      clearTimeout(ending); clearTimeout(waiting);
      // said in the text, so that a microphone that stopped hearing is not taken for a reader who was silent
      var silent = Math.round((Date.now() - last) / 1000);
      if (!problem && silent >= 10) wrong('no words had come for ' + silent + ' seconds (' + history() + ')');
      if (!problem && silent >= 5 && !any && Recognition) {
        deaf = true;
        problem = 'No words were heard. If you were speaking, press Talk again. If that does not help, reload the page: your taps are kept.';
      }
      on = false; talk.ended = now(); talk.stopped = Date.now();
      drop(); sessionFor('auto');
      options.done(made(), problem || '');
    }

    function forget() {
      if (on || (talk && !talk.ended)) finish();
      if (talk) talk.marks.forEach(function (m) { if (m.dot) m.dot.remove(); });
      talk = null; latest = null;
    }

    function nextLanguage() {   // also in the middle of a talk: it goes on in the other language
      language = languages[(languages.indexOf(language) + 1) % languages.length];
      try { localStorage.setItem(KEY, language); } catch (e) {}
      if (on) {
        var old = rec, was = session;
        session = null;   // the last guess of the old one is already kept
        if (talk.languages.indexOf(language) < 0) talk.languages.push(language);
        if (was) was.help = '';
        old.onend = function () { if (on && !session) listen(); };
        try { old.abort(); } catch (e) {}
        setTimeout(function () { if (on && !session) listen(); }, 1500);
      }
      return language;
    }

    // ---- what is on the screen, and what is tapped

    function look(settled) {
      if (!talk || talk.ended) return;
      var y = window.innerHeight * 0.4, el = document.elementsFromPoint(window.innerWidth / 2, y).filter(function (x) { return !x.closest('.rv-dot'); })[0];
      if (!el) return;
      var where = options.where(el, y), last = null;
      talk.marks.forEach(function (m) { if (m.kind === 'view') last = m; });
      if (last && last.where === where) return;
      var figure = el.closest('figure'), block = figure ? figure.querySelector('figcaption') || figure : el.closest('p, li, pre, h1, h2, h3, table');
      talk.marks.push({ t: now() - (settled ? 250 : 0), kind: 'view', where: where, sees: block && root.contains(block) ? short(block.textContent, 90) : '' });
    }
    var still = 0;
    window.addEventListener('scroll', function () { clearTimeout(still); if (on) still = setTimeout(function () { look(true); }, 250); }, { passive: true });

    function point(what, where, at, t, over) {
      if (!on) return null;
      var m = { t: now(t), kind: 'tap', n: 0, where: where, what: what };
      talk.marks.push(m);
      if (at) square(m, at, over);
      count();
      keep();
      return m;
    }
    function count() {   // 1, 2, 3, with no gap, also after one was taken back, and on from the taps of earlier talks
      var n = talk.before;
      talk.marks.forEach(function (m) { if (m.kind === 'tap') { m.n = ++n; if (m.dot) m.dot.firstChild.textContent = n; } });
    }
    function square(m, at, over) {   // the square around the place, with its number
      var dot = m.dot = document.createElement('span');
      dot.mark = m; dot.setAttribute('aria-hidden', 'true');
      dot.appendChild(document.createElement('b'));
      document.body.appendChild(dot);
      stand(dot, at, over);
    }
    function stand(dot, at, over) {
      dot.className = 'rv-dot' + (over ? ' rv-over' : '');
      dot.style.left = (at.x + window.scrollX) + 'px'; dot.style.top = (at.y + window.scrollY) + 'px';
    }

    // Safari on a phone gives no click for a tap on plain text, so a tap is read from the finger: down
    // and up in one place, quickly. It leaves a square with its number around the place. A tap on that
    // square takes the tap back, and a drag moves it to what was meant. Over something that answers a finger
    // only the number does, so that a slider or a figure can still be used.
    var USED = 'button, a, input, select, textarea, summary, label, svg, canvas, video';
    function takeBack(dot) {
      talk.marks = talk.marks.filter(function (m) { return m !== dot.mark; });
      if (latest && latest.mark === dot.mark) latest = null;
      dot.remove();
      count();
      kept = 0; keep();
    }
    function under(x, y) {   // the page's own element there, below the squares
      return document.elementsFromPoint(x, y).filter(function (el) { return root.contains(el) && !el.closest('[data-no-talk]'); })[0];
    }
    function meant(dot, x, y) {   // a square was dragged: its tap is about what is there now
      var el = under(x, y);
      if (!el) return false;
      dot.style.visibility = 'hidden';   // the word is looked for under it
      dot.mark.what = whatIs(el, x, y); dot.mark.where = options.where(el, y);
      dot.style.visibility = '';
      stand(dot, { x: x, y: y }, !!el.closest(USED));
      kept = 0; keep();
      return true;
    }
    var down = null, latest = null;
    document.addEventListener('pointerdown', function (e) {
      var dot = e.target.closest && e.target.closest('.rv-dot');
      if (on && e.isPrimary && dot) {
        var b = dot.getBoundingClientRect();
        down = { x: e.clientX, y: e.clientY, t: Date.now(), dot: dot, from: { x: b.left + b.width / 2, y: b.top + b.height / 2 } };
        e.preventDefault();
        return;
      }
      down = on && e.isPrimary && root.contains(e.target) && !e.target.closest('[data-no-talk]') ? { x: e.clientX, y: e.clientY, t: Date.now(), el: e.target } : null;
      if (down) { down.what = whatIs(e.target, e.clientX, e.clientY); down.where = options.where(e.target, e.clientY); }   // before the press changes it
    }, true);
    document.addEventListener('pointermove', function (e) {
      if (!down || !down.dot || !e.isPrimary || !on) return;
      var dx = e.clientX - down.x, dy = e.clientY - down.y;
      if (!down.moved && Math.hypot(dx, dy) < 8) return;
      down.moved = true;
      stand(down.dot, { x: down.from.x + dx, y: down.from.y + dy }, down.dot.classList.contains('rv-over'));
    }, true);
    document.addEventListener('pointercancel', function () {
      if (down && down.moved) stand(down.dot, down.from, down.dot.classList.contains('rv-over'));
      down = null;
    }, true);
    document.addEventListener('pointerup', function (e) {
      var d = down; down = null;
      if (d && d.dot && d.moved && on) {   // dropped off the page's text, it goes back
        if (!meant(d.dot, d.from.x + e.clientX - d.x, d.from.y + e.clientY - d.y)) stand(d.dot, d.from, d.dot.classList.contains('rv-over'));
        return;
      }
      if (!d || !on || Math.hypot(e.clientX - d.x, e.clientY - d.y) > 12 || Date.now() - d.t > 500) return;
      if (d.dot) { takeBack(d.dot); return; }
      latest = { mark: point(d.what, d.where, d, d.t, !!d.el.closest(USED)), el: d.el, t: Date.now() };
    }, true);
    root.addEventListener('change', function (e) {   // a slider that was moved, a choice that was made
      var el = e.target;
      if (!on || !el.matches('input, select') || el.closest('[data-no-talk]')) return;
      var chosen = el.tagName === 'SELECT' ? flat(el.selectedOptions[0] && el.selectedOptions[0].textContent) : /checkbox|radio/.test(el.type) ? (el.checked ? 'on' : 'off') : el.value;
      var what = whatIs(el, 0, 0) + ', now at ' + chosen;
      if (latest && latest.mark && (latest.el === el || (latest.el.closest('label') || {}).control === el) && Date.now() - latest.t < 1000) latest.mark.what = what;
      else {
        var b = el.getBoundingClientRect();
        point(what, options.where(el, b.top), { x: b.left + b.width / 2, y: b.top + b.height / 2 }, 0, true);
      }
    }, true);
    document.addEventListener('click', function (e) {   // while talking, a link is pointed at, not followed
      if (on && root.contains(e.target) && e.target.closest('a')) e.preventDefault();
    }, true);

    return { start: start, stop: stop, forget: forget, point: point, listening: function () { return on; }, nextLanguage: nextLanguage,
      talking: function () { return !!talk && !talk.ended; }, language: function () { return language; } };
  };
})();
