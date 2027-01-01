// Makes every move of cases/bubble.nim in the real Bubble Star, in Chromium at the size of an iPhone, and compares what the bar
// shows, and whether the microphone is on, with what the machine says after each one. The voice is a stand-in: once its microphone
// was closed it hears nothing more, as Pietro's iPhone did (bubble-star's docs/mic-test.html). The clock is a stand-in too, so that
// five minutes pass at once. A JavaScript program, because it works inside a browser.
//   nim r -d:release walk.nim OUT && node replay.mjs PATH_TO_BUBBLE_STAR OUT/iphone.json [PART PARTS]
// With PART and PARTS it checks every PARTS-th move, and only walks over the others.
import { createRequire } from 'node:module';
import { readFileSync } from 'node:fs';
const { chromium, devices } = createRequire(import.meta.url)('playwright');
const [repo, file, part = 0, parts = 1] = process.argv.slice(2), iphone = /iphone/.test(file), m = JSON.parse(readFileSync(file));
const browser = await chromium.launch();
const context = await browser.newContext({ ...devices['iPhone 13'], ...(iphone ? {} : { userAgent: devices['Pixel 7'].userAgent }) });
await context.addInitScript(iphone => {
  // what a page keeps a few milliseconds before a reload may not be there after it, which no reader is fast enough to see
  if (window.name) {
    const [local, session] = JSON.parse(window.name); window.name = '';
    for (const [store, had] of [[localStorage, local], [sessionStorage, session]]) { store.clear(); Object.entries(had).forEach(([k, v]) => store.setItem(k, v)); }
  }
  localStorage.setItem('bubble-star-explained', '1');
  if (sessionStorage.used) sessionStorage.cut = '1';   // a reload closes the microphone
  // the clock
  const real = setTimeout, RealDate = Date; let now = RealDate.now(), ids = 0; const timers = new Map();
  window.setTimeout = (f, ms = 0) => { timers.set(++ids, { at: now + ms, f }); return ids; };
  window.clearTimeout = id => timers.delete(id);
  window.requestAnimationFrame = f => window.setTimeout(() => f(now), 16);
  window.Date = class extends RealDate { constructor(...a) { if (a.length) super(...a); else super(now); } static now() { return now; } };
  const settle = slow => new Promise(ok => { if (slow) return real(ok, 5); const c = new MessageChannel(); c.port1.onmessage = ok; c.port2.postMessage(0); });   // the browser's own events come in between
  const pass = ms => {
    const end = now + ms;
    for (;;) {
      let id = 0, t = null;
      timers.forEach((x, i) => { if (x.at <= end && (!t || x.at < t.at)) { id = i; t = x; } });
      if (!t) break;
      timers.delete(id); now = Math.max(now, t.at); t.f();
    }
    now = end;
  };
  // the voice
  const voices = [];
  Object.defineProperty(navigator, 'clipboard', { value: { writeText: async () => {} } });
  Object.defineProperty(navigator, 'mediaDevices', { value: { getUserMedia: async () => ({ getTracks: () => [{ stop() {} }] }) } });
  window.SpeechRecognition = window.webkitSpeechRecognition = class extends EventTarget {
    start() { voices.push(this); this.res = []; this.deaf = iphone && sessionStorage.cut; window.setTimeout(() => { if (!this.gone) { this.on = true; sessionStorage.used = '1'; this.dispatchEvent(new Event('start')); this.onstart?.(); } }, 5); }
    end() { this.gone = true; this.on = false; sessionStorage.cut = '1'; }
    stop() { this.end(); }   // no end is told: talk.js waits for the last words by itself
    abort() { this.end(); }
    hear(t) { if (this.deaf || this.gone) return; const i = this.res.length; this.res[i] = Object.assign([{ transcript: t }], { isFinal: true }); this.onresult({ resultIndex: i, results: this.res }); }
  };
  // the moves
  const click = s => document.querySelector(s).click(), bar = s => click(`.bs-bar [data-do="${s}"]`);
  const inBar = { Talk: 'talk', Stop: 'talk', Pause: 'talk', 'Stop a second time': 'talk', 'the button twice': 'talk', OK: 'told', 'Mic on': 'mic', Note: 'add', 'Comment ✓': 'add', Export: 'export', Clear: 'clear', 'Clear all?': 'clear', 'the number': 'next' };
  const LINES = [[/^Listening, but/, 'Listening, but this phone may not hear you …'], [/^(Listening|Starting the)/, 'Listening: scroll, speak, tap'], [/^Waiting/, 'Waiting for the last words…'],
    [/^Paused\. The/, 'Paused. The microphone stays on, … Nothing you say now is kept. Mic on turns it off.'], [/^Paused\. What/, 'Paused. What you said is kept. Closing the review turns the microphone off.'], [/^Paused\. Clos/, 'Paused. Closing the review turns the microphone off.'],
    [/^The microphone went off/, 'The microphone went off after five minutes. …'], [/^No words yet|^No words are coming\. If/, 'No words yet. If you are speaking, the microphone does not hear you.'],
    [/^No words are coming\. This/, 'No words are coming. … Close the browser and open the page again'], [/^No words were heard/, 'No words were heard. …'], [/^these are words/, '(your words)'], [/^Copied ✓/, 'Export']];
  let turn = 0;
  window.make = async (label, ending) => {
    let ms = 30;
    if (/select|Note|Comment|number/.test(label)) ms = 450;      // the bar looks at a selection again 400 ms after it went
    if (ending && label === 'press Talk') pass(450);             // sooner, it is one press that came twice
    if (/^(open|close) the review/.test(label)) click('[data-bubble-star]');
    else if (label === 'select some words') getSelection().selectAllChildren(document.querySelectorAll('main p')[3 + turn++ % 2]);
    else if (label === 'write in the box') { const n = document.querySelector('.bs-note'); n.textContent = 'a comment'; n.dispatchEvent(new Event('input')); }
    else if (label === 'press the number, then ‹') { bar('next'); click('.bs-head [data-do="prev"]'); }
    else if (label === 'press Done' || label === 'press Delete') click(`.bs-head [data-do="${label.slice(6).toLowerCase()}"]`);
    else if (label === 'say something') voices.at(-1).hear('these are words');
    else if (/^five seconds/.test(label)) ms = 5500;
    else if (/^a second or two/.test(label)) ms = 2100;
    else if (/^five minutes/.test(label)) ms = 301000;
    else if (/^the phone turns/.test(label)) { const v = voices.at(-1); v.end(); v.onend(); }
    else bar(inBar[label.slice(6)]);
    await settle(/select|Note|Comment|Talk|close/.test(label)); pass(ms);
    if (!iphone && /Talk|second/.test(label)) for (let i = 0; i < 3; i++) { await settle(); pass(250); }   // after a silent talk the microphone is opened in two steps
    await settle();
  };
  window.seen = () => [[...document.querySelectorAll('.bs-bar > *')].filter(e => e.getClientRects().length).map(e => e.textContent.trim()).filter(Boolean).map(t => (LINES.find(([r]) => r.test(t)) || [0, t])[1]), voices.some(v => v.on)];
  window.go = async moves => {   // [label, ending, bar, mic] each; stops at the first that differs
    for (let i = 0; i < moves.length; i++) {
      const [label, ending, want, mic] = moves[i];
      if (label) await window.make(label, ending);
      const got = window.seen();
      if (JSON.stringify(got) !== JSON.stringify([want, mic])) return { i, got };
    }
  };
}, iphone);
const page = await context.newPage(), errors = [];
page.on('pageerror', e => errors.push(e.message));
await page.goto('file://' + repo + '/tests/header.html');
async function restart() { await page.evaluate(() => { window.name = '[{},{}]'; }); await page.reload(); }

let count = 0;
const todo = m.edges.map(es => new Set([...es.keys()].filter(() => count++ % parts == part))), total = todo.reduce((n, s) => n + s.size, 0);
function next(from) {   // the moves to the nearest state with a move not made yet, and that move
  const came = new Map([[from, null]]), queue = [from];
  for (const s of queue) {
    if (todo[s].size) { const path = [[s, [...todo[s]][0]]]; for (let x = s; came.get(x); x = came.get(x)[0]) path.unshift(came.get(x)); return path; }
    m.edges[s].forEach(([, to], k) => { if (!came.has(to)) { came.set(to, [s, k]); queue.push(to); } });
  }
  return null;
}
await restart();
let at = 0, steps = 0, wrong = 0, trail = [];
for (;;) {
  const path = []; let s = at, off = false;    // as many moves as can be made without a reload
  while (path.length < 400) {
    const more = next(s);
    if (!more) break;
    for (const [a, k] of more) { const [label, to] = m.edges[a][k]; path.push([a, k, label, to]); todo[a].delete(k); s = to; if (label === 'reload the page') { off = true; break; } }
    if (off) break;
  }
  if (!path.length) { if (at === 0) break; await restart(); at = 0; trail = []; if (!next(0)) break; continue; }
  const want = path.map(([a, , label, to]) => [label, m.bars[a].some(t => /^Waiting|^(No words were|Paused\. The)/.test(t)) && !m.bars[a].includes('OK'), m.bars[to].filter(Boolean), m.mics[to]]);
  if (off) want.pop();
  let bad = await page.evaluate(w => window.go(w), want);
  if (!bad && off) {
    await page.evaluate(() => { window.name = JSON.stringify([{ ...localStorage }, { ...sessionStorage }]); });
    await page.reload();
    const to = path.at(-1)[3];
    bad = await page.evaluate(w => window.go(w), [[null, false, m.bars[to].filter(Boolean), m.mics[to]]]);
    if (bad) bad.i = path.length - 1;
  }
  const good = bad ? bad.i : path.length;
  steps += good;
  trail = trail.concat(path.slice(0, good + 1).map(p => p[2])).slice(-12);
  at = s;
  if (bad) {
    const to = path[bad.i][3];
    if (++wrong <= 6) console.log(`\nafter ${trail.join(' → ')}\n  machine: ${m.bars[to].join(' | ')} (mic ${m.mics[to]})\n  real:    ${bad.got[0].join(' | ')} (mic ${bad.got[1]})`);
    path.slice(bad.i + 1).forEach(([a, k]) => { if (m.edges[a]) todo[a].add(k); });
    if (wrong > 30) break;
    await restart(); at = 0; trail = [];
  }
}
console.log(`${file.replace(/^.*\/|\.json$/g, '')}: ${total} moves checked, in ${steps} steps; ${wrong} differ; errors of the page: ${errors.length ? [...new Set(errors)].join('; ') : 'none'}`);
await browser.close();
process.exit(wrong ? 1 : 0);
