// --- the bar chart: lines by part, in thousands (measured, see Sources) ---
(function () {
  var max = 6588;
  var rows = [
    ['h', 'Rattle: 13.3 million lines'],
    ['math', 'Mathlib translated to AnTT (antt/mathlib)', 6588],
    ['proof', 'Compiler: specifications and proofs (.antt)', 2175],
    ['', 'Compiler: Rattle code (.rt)', 1017],
    ['', 'AnTT, the proof assistant (Rust)', 1225],
    ['', 'Standard library, code and proofs', 591],
    ['proof', 'Program logic (rattle/logic)', 389],
    ['', 'x86 and Linux model', 234],
    ['other', 'Tests, examples, fixtures, the rest', 1062],
    ['h', 'Nimony: 0.32 million lines'],
    ['nim', 'Compiler and tools (src/)', 237],
    ['nim', 'Standard library (lib/)', 81]
  ];
  var el = document.getElementById('bars'), html = '';
  rows.forEach(function (r) {
    if (r[0] === 'h') { html += '<h4>' + r[1] + '</h4>'; return; }
    var n = r[2] >= 1000 ? (r[2] / 1000).toFixed(1) + 'M' : r[2] + 'k';
    html += '<div class="bar"><div class="bar-label"><span>' + r[1] + '</span><span>' + n +
      '</span></div><div class="track"><div class="fill ' + r[0] + '" style="width:' +
      (100 * r[2] / max).toFixed(2) + '%"></div></div></div>';
  });
  el.innerHTML = html;
})();

// --- a toy prover for facts of the shape a <= b + c (difference constraints) ---
// A fact "a - b <= c" is an edge; the tightest bound on a - b is a shortest path.
var Toy = (function () {
  var TERM = /^\s*(?:(-?\d+)|([A-Za-z_][\w.]*)(?:\s*([+-])\s*(\d+))?|(\d+)\s*\+\s*([A-Za-z_][\w.]*))\s*$/;
  function term(s) {                       // -> {v: name or '0', c: constant}
    var m = TERM.exec(s);
    if (!m) return null;
    if (m[1] !== undefined) return { v: '0', c: +m[1] };
    if (m[2] !== undefined) return { v: m[2], c: m[4] ? (m[3] === '-' ? -m[4] : +m[4]) : 0 };
    return { v: m[6], c: +m[5] };
  }
  function parse(line) {                   // -> list of {a, b, c} meaning a - b <= c, or null
    var m = /^(.*?)(<=|>=|==|<|>)(.*)$/.exec(line);
    if (!m) return null;
    var l = term(m[1]), r = term(m[3]), op = m[2];
    if (!l || !r) return null;
    var le = function (x, y, k) { return { a: x.v, b: y.v, c: y.c - x.c - k }; };  // x <= y - k
    if (op === '<=') return [le(l, r, 0)];
    if (op === '<') return [le(l, r, 1)];
    if (op === '>=') return [le(r, l, 0)];
    if (op === '>') return [le(r, l, 1)];
    return [le(l, r, 0), le(r, l, 0)];
  }
  function show(a, b, c) {                 // a - b <= c, written the way a person would
    if (a === b) return '0 <= ' + c;
    if (b === '0') return a + ' <= ' + c;
    if (a === '0') return b + ' >= ' + (-c);
    return a + ' <= ' + b + (c === 0 ? '' : c > 0 ? ' + ' + c : ' - ' + (-c));
  }
  function run(factsText, goalText) {
    var facts = [], bad = [];
    factsText.split('\n').forEach(function (line) {
      line = line.replace(/#.*$/, '').trim();
      if (!line) return;
      var p = parse(line);
      if (p) facts = facts.concat(p); else bad.push(line);
    });
    var goal = parse(goalText.trim());
    if (!goal) return { kind: 'outside', bad: bad };
    var names = { '0': 0 }, list = ['0'];
    facts.concat(goal).forEach(function (f) {
      [f.a, f.b].forEach(function (v) { if (!(v in names)) { names[v] = list.length; list.push(v); } });
    });
    var n = list.length, D = [], i, j, k;
    for (i = 0; i < n; i++) { D.push([]); for (j = 0; j < n; j++) D[i].push(i === j ? 0 : Infinity); }
    facts.forEach(function (f) { var x = names[f.a], y = names[f.b]; if (f.c < D[x][y]) D[x][y] = f.c; });
    for (k = 0; k < n; k++) for (i = 0; i < n; i++) for (j = 0; j < n; j++)
      if (D[i][k] + D[k][j] < D[i][j]) D[i][j] = D[i][k] + D[k][j];
    for (i = 0; i < n; i++) if (D[i][i] < 0) return { kind: 'bad', bad: bad };
    var parts = goal.map(function (g) {
      var x = names[g.a], y = names[g.b];
      return { g: g, known: D[x][y], proven: D[x][y] <= g.c, violated: D[y][x] <= -g.c - 1, back: D[y][x] };
    });
    var kind = parts.every(function (p) { return p.proven; }) ? 'proven'
      : parts.some(function (p) { return p.violated; }) ? 'violated' : 'undecided';
    return { kind: kind, parts: parts, bad: bad, show: show };
  }
  return { run: run, show: show };
})();

(function () {
  var presets = [
    ['Guarded index', 'i >= 0\ni < s.len', 'i + 1 <= s.len'],
    ['A chain of facts', '0 <= i\ni < n\nn <= s.len', 'i < s.len'],
    ['Fresh seq', '# var s = newSeq[int](4)\n# (the prover does not track the 4)', '0 < s.len'],
    ['needsPositive(0)', 'x == 0', 'x > 0'],
    ['Off by one', 'i >= 0\ni <= s.len', 'i < s.len'],
    ['Binary search', 'lo >= 0\nlo < hi\nhi <= s.len', '(lo + hi) / 2 < s.len']
  ];
  var facts = document.getElementById('facts'), goal = document.getElementById('goal');
  var out = document.getElementById('verdict'), box = document.getElementById('presets');
  function esc(s) { return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;'); }
  function update() {
    var r = Toy.run(facts.value, goal.value), h = '';
    if (r.kind === 'proven') {
      h = '<b class="tag">proven</b>No run-time check is emitted.';
      r.parts.forEach(function (p) {
        h += '<p>The facts give <code>' + esc(Toy.show(p.g.a, p.g.b, p.known)) + '</code>, and the goal only needs <code>' +
          esc(Toy.show(p.g.a, p.g.b, p.g.c)) + '</code>.</p>';
      });
    } else if (r.kind === 'violated') {
      h = '<b class="tag">violated</b>Compile-time error: the facts imply the opposite.';
      r.parts.forEach(function (p) {
        if (p.violated) h += '<p>The facts give <code>' + esc(Toy.show(p.g.b, p.g.a, p.back)) + '</code>, which rules out <code>' +
          esc(Toy.show(p.g.a, p.g.b, p.g.c)) + '</code>.</p>';
      });
    } else if (r.kind === 'undecided') {
      h = '<b class="tag">undecided</b>The run-time check stays in. Under <code>staticContracts</code> this is an error.';
      r.parts.forEach(function (p) {
        if (p.proven) return;
        h += '<p>Needed <code>' + esc(Toy.show(p.g.a, p.g.b, p.g.c)) + '</code>; ' +
          (p.known === Infinity ? 'the facts say nothing that links the two sides.'
            : 'the best the facts give is <code>' + esc(Toy.show(p.g.a, p.g.b, p.known)) + '</code>.') + '</p>';
      });
      h += '<p>Rattle has no such verdict: with no run-time check to fall back on, this is an open goal and the build fails until it is proven.</p>';
    } else if (r.kind === 'bad') {
      h = '<b class="tag">contradiction</b>These facts cannot all be true, so this path is dead code and anything follows.';
    } else {
      h = '<b class="tag">not my shape</b>The goal is not of the form <code>a &lt;= b + c</code> (one variable on each side, plus a constant), ' +
        'so the toy cannot even look at it: undecided, the check stays. This is the kind of goal Rattle would hand to an arithmetic tactic, or to you.';
    }
    if (r.bad && r.bad.length) h += '<p>Ignored (not of the shape <code>a &lt;= b + c</code>): <code>' + r.bad.map(esc).join('</code>, <code>') + '</code></p>';
    out.className = 'verdict ' + (r.kind === 'bad' ? 'bad' : r.kind);
    out.innerHTML = h;
  }
  presets.forEach(function (p, i) {
    var b = document.createElement('button');
    b.type = 'button'; b.className = 'chip'; b.textContent = p[0]; b.setAttribute('aria-pressed', i === 0);
    b.onclick = function () {
      facts.value = p[1]; goal.value = p[2];
      Array.prototype.forEach.call(box.children, function (c) { c.setAttribute('aria-pressed', c === b); });
      update();
    };
    box.appendChild(b);
  });
  function typed() { Array.prototype.forEach.call(box.children, function (c) { c.setAttribute('aria-pressed', false); }); update(); }
  facts.oninput = typed; goal.oninput = typed;
  facts.value = presets[0][1]; goal.value = presets[0][2]; update();
})();

// --- the ladder of claims ---
(function () {
  var rungs = [
    ['This index is in bounds, inside <code>for i in 0 ..&lt; s.len</code>',
      'Proven, free', 'The iterator\'s own <code>ensures</code> gives the range, the check disappears. You wrote nothing.',
      'An obligation, like every index', '<code>a[i]</code> always creates a goal. The default tactic exists for routine ones like this, so you would hope to write nothing here either.'],
    ['<code>s[0]</code> right after <code>newSeq[int](4)</code>',
      'Undecided: run-time check', 'The manual\'s own example: the prover “cannot yet track a container\'s length through its construction”. An error under <code>staticContracts</code>.',
      'Proven, or no build', 'There is no run-time check to keep. (In the Rust dialect, for getting started, it panics like Rust.)'],
    ['<code>a + b</code> does not overflow',
      'Proven where it can', 'Since Nov 2026 the prover reasons about overflow. Where it cannot show the result fits, the manual says the operation wraps.',
      'Proven, always', 'Every arithmetic operator is an obligation. Want wrapping? Say <code>wrapping_add</code>.'],
    ['This function never panics, and it terminates',
      'Cannot be said', 'The Contracts chapter has no clause for it.',
      'Statable: <code>#[total]</code>', 'You give each loop a measure, “a number that always decreases”. Total code does no IO, because a system call may block.'],
    ['<code>sort</code> returns the same elements, in order',
      'Cannot be said', 'Facts are “never about an element”, and there are no quantifiers to say “for every i”.',
      'Statable; you prove it', 'Contracts see a <code>Vec</code> as a mathematical list, so “is a sorted permutation of” is an ordinary definition in <code>specs/</code>.'],
    ['<code>cat</code>\'s output is always a prefix of its input, at most 4096 bytes behind',
      'Cannot be said', 'There is no model of the program\'s system calls to talk about.',
      'Proved, in the repo', '50 lines of code, 51 of specification, 301 of proof. The contract speaks about <code>io.log</code>, the list of system calls made so far.'],
    ['<code>decode(stream)</code> equals the 500-line reference decoder of zlib',
      'Cannot be said', 'You would test it and fuzz it, like almost everybody else.',
      'Proved, in the repo', 'Three implementations meet the same specification, including one with inline AVX-512 assembly.'],
    ['The bytes the CPU runs mean what the source means',
      'Trusted, and tested', 'Bootstraps on three OSes, a validator for every pass, TLA+ models of the backend\'s register binding. Evidence, not a theorem.',
      'Half proved', 'Each backend pass proves it preserves meaning, down to an x86 model. The front end is trusted, and the model\'s match with real silicon is “tested, not proved”.'],
    ['The specification says what I actually meant',
      'Nobody checks', 'A wrong <code>requires</code> is yours to keep.',
      'Nobody checks', 'The threat model lists “misleading contracts” as a known hole: a pattern <code>Some LIMIT</code> binds a new variable and matches any <code>Some</code>. A proof of the wrong statement is still a proof.']
  ];
  var ol = document.getElementById('rungs');
  rungs.forEach(function (r, i) {
    var li = document.createElement('li');
    li.innerHTML = '<button type="button" aria-expanded="' + (i === 0) + '"><span>' + r[0] + '</span></button>' +
      '<div class="corners"' + (i === 0 ? '' : ' hidden') + '>' +
      '<div class="corner n"><b>Nimony</b><span class="v">' + r[1] + '</span><br>' + r[2] + '</div>' +
      '<div class="corner r"><b>Rattle</b><span class="v">' + r[3] + '</span><br>' + r[4] + '</div></div>';
    var btn = li.firstChild, panel = li.lastChild;
    btn.onclick = function () {
      var open = btn.getAttribute('aria-expanded') === 'true';
      btn.setAttribute('aria-expanded', !open); panel.hidden = open;
    };
    ol.appendChild(li);
  });
})();
