## The style module of the colour sudoku page: every colour and CSS rule, from named tokens.
## The motif is the toy itself: warm paper like the box, a bamboo board with round holes and
## grooves between the 3×3 squares, and the nine painted wooden pegs. Fonts: Fredoka (round,
## like the pegs) for titles, Nunito for text, JetBrains Mono for code.
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Fredoka:wght@400;500;600&family=Nunito:ital,wght@0,400;0,700;1,400&family=JetBrains+Mono:wght@400;600&display=swap" rel="stylesheet">"""
  ## The nine peg colours (index = colour number of colorsudoku.nim).
  pegs* = ["", "#7d52b8", "#f6d422", "#d9302c", "#e23d86", "#f27c2a", "#2e7fd3", "#14795b", "#9fdad3", "#f5b9cc"]
  tokens* = {
    "--paper": "#fbf8f2", "--card": "#ffffff", "--ink": "#2b2420", "--muted": "#76685c", "--line": "#e7ddd0",
    "--wood": "#d9a45f", "--wood-2": "#c98d45", "--wood-3": "#b4772f", "--hole": "#9a6227",
    "--accent": "#e23d86", "--accent-soft": "#fde6ef", "--blue": "#2e7fd3", "--blue-soft": "#e3effb",
    "--good": "#14795b", "--bad": "#d9302c", "--warn": "#b8650f",
    "--link": "#b02a66", "--code-bg": "#f5efe6", "--out-bg": "#2b2420", "--out-ink": "#fbf1e3",
    "--kw": "#a8336b", "--str": "#2d7a3e", "--num": "#b4521c", "--com": "#8b7d70", "--type": "#1f6c8c",
    # the names the review mode (tabelline's) reads
    "--surface": "#ffffff", "--shade": "#efe6da",
    "--secondary": "#2e7fd3", "--secondary-soft": "#e3effb", "--primary-text": "#b02a66", "--neutral-1": "#f5efe6",
    "--title": "\"Fredoka\", \"Nunito\", system-ui, sans-serif",
    "--font": "\"Nunito\", system-ui, sans-serif", "--mono": "\"JetBrains Mono\", ui-monospace, monospace"}

  css = """
html{-webkit-text-size-adjust:100%;background:var(--paper)}
body{margin:0 auto;max-width:44rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  background:var(--paper);color:var(--ink);font:400 17px/1.6 var(--font)}
h1{font:600 2.5rem/1.05 var(--title);margin:1.2rem 0 .5rem;letter-spacing:-.01em}
h1 .rainbow span{display:inline-block}
h2{font:500 1.75rem/1.15 var(--title);margin:3rem 0 .7rem;padding-bottom:.6rem;position:relative}
h2::after{content:"";position:absolute;left:0;bottom:0;width:9.5rem;height:10px;
  background:radial-gradient(circle,var(--c1) 4px,transparent 5px) 0 0/10px 10px no-repeat,
    radial-gradient(circle,var(--c2) 4px,transparent 5px) 12px 0/10px 10px no-repeat,
    radial-gradient(circle,var(--c3) 4px,transparent 5px) 24px 0/10px 10px no-repeat,
    radial-gradient(circle,var(--c4) 4px,transparent 5px) 36px 0/10px 10px no-repeat,
    radial-gradient(circle,var(--c5) 4px,transparent 5px) 48px 0/10px 10px no-repeat,
    radial-gradient(circle,var(--c6) 4px,transparent 5px) 60px 0/10px 10px no-repeat,
    radial-gradient(circle,var(--c7) 4px,transparent 5px) 72px 0/10px 10px no-repeat,
    radial-gradient(circle,var(--c8) 4px,transparent 5px) 84px 0/10px 10px no-repeat,
    radial-gradient(circle,var(--c9) 4px,transparent 5px) 96px 0/10px 10px no-repeat}
h3{font:600 1.1rem/1.3 var(--title);margin:1.8rem 0 .4rem}
a{color:var(--link);text-underline-offset:2px}
code{font:13px/1.45 var(--mono);background:var(--code-bg);padding:0 .25em;border-radius:3px}
header,footer{font-size:.85rem;color:var(--muted)}
header a,footer a{color:var(--muted)}
header code{background:none;font:inherit;padding:0;color:inherit}
hr{border:0;border-top:1px solid var(--line)}
.lede{font-size:1.12rem;line-height:1.55}
.toc{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:.7rem 1rem;margin:1.2rem 0}
.toc-label{font:600 .75rem/1 var(--mono);letter-spacing:.06em;text-transform:uppercase;color:var(--muted)}
.toc ol{margin:.4rem 0 0;padding-left:1.3rem}
.toc ol ol{margin:0}
.toc-up{font:400 .7rem var(--font);color:var(--muted);text-decoration:none;margin-left:.4rem;vertical-align:middle}
figure{margin:1.2rem 0}
figcaption{margin:.5rem .2rem 0;font-size:.88rem;line-height:1.45;color:var(--muted)}
.cdot{display:inline-block;width:.8em;height:.8em;border-radius:50%;vertical-align:-.05em;margin-right:.2em;
  box-shadow:inset 0 -2px 0 rgba(0,0,0,.18)}
.cdot.c0{background:var(--hole)}

/* the peg colours */
.c1{--p:var(--c1)}.c2{--p:var(--c2)}.c3{--p:var(--c3)}.c4{--p:var(--c4)}.c5{--p:var(--c5)}
.c6{--p:var(--c6)}.c7{--p:var(--c7)}.c8{--p:var(--c8)}.c9{--p:var(--c9)}
.cdot,.marks span[class],.mini,.confetto{background:var(--p)}

/* the app */
.app{margin:1rem -.5rem;padding:.7rem .7rem .9rem;background:var(--card);border:1px solid var(--line);border-radius:16px}
.tabs{display:flex;gap:.4rem;margin-bottom:.5rem}
.tabs button,.btns button,.btns .file,.gen button{font:600 .88rem var(--font);padding:.55rem .85rem;min-height:2.75rem;border-radius:999px;
  border:1px solid var(--line);background:var(--paper);color:var(--ink);cursor:pointer;display:inline-flex;align-items:center;gap:.25rem}
.tabs button{flex:1;justify-content:center;font:500 1rem var(--title)}
.tabs button[aria-pressed=true],.btns button[aria-pressed=true]{background:var(--ink);color:var(--paper);border-color:var(--ink)}
.btns{display:flex;gap:.4rem;flex-wrap:wrap;margin:.55rem 0 0}
.btns .file input{display:none}
.status{margin:.1rem .2rem .5rem;font-size:.92rem;min-height:1.4em}
.good{color:var(--good)}.bad{color:var(--bad)}.warn{color:var(--warn)}
.msg{margin:.6rem .2rem 0;min-height:2.8em;font-size:.95rem;line-height:1.45}
.msg .why{color:var(--muted)}
.msg .tip{display:block;font-size:.82rem;color:var(--muted)}
.sd .setup-only{display:none}
.sd.setup .setup-only{display:block}
.sd.setup .play-only{display:none}

.board-wrap{position:relative;padding:4.2%;border-radius:18px;
  background:radial-gradient(ellipse at 30% 20%,rgba(255,255,255,.25),transparent 60%),
    repeating-linear-gradient(92deg,rgba(120,70,20,.06) 0 3px,transparent 3px 11px),
    linear-gradient(160deg,var(--wood),var(--wood-2));
  box-shadow:inset 0 0 0 2px rgba(255,255,255,.25),0 3px 0 var(--wood-3),0 8px 18px rgba(80,40,0,.18)}
.board{display:grid;grid-template-columns:repeat(9,1fr);grid-template-rows:repeat(9,1fr);aspect-ratio:1;position:relative;
  background:linear-gradient(90deg,transparent calc(33.33% - 1px),rgba(110,60,15,.5) calc(33.33% - 1px) calc(33.33% + 1px),transparent calc(33.33% + 1px) calc(66.66% - 1px),rgba(110,60,15,.5) calc(66.66% - 1px) calc(66.66% + 1px),transparent calc(66.66% + 1px)),
    linear-gradient(0deg,transparent calc(33.33% - 1px),rgba(110,60,15,.5) calc(33.33% - 1px) calc(33.33% + 1px),transparent calc(33.33% + 1px) calc(66.66% - 1px),rgba(110,60,15,.5) calc(66.66% - 1px) calc(66.66% + 1px),transparent calc(66.66% + 1px))}
.hole{width:76%;height:76%;align-self:center;justify-self:center;border:0;padding:0;margin:0;border-radius:50%;cursor:pointer;position:relative;
  background:radial-gradient(circle at 50% 60%,var(--hole) 30%,#7c4a18 72%);
  box-shadow:inset 0 3px 4px rgba(60,25,0,.55),0 1px 0 rgba(255,255,255,.35);transition:box-shadow .2s}
.hole.inunit{box-shadow:inset 0 3px 4px rgba(60,25,0,.55),0 0 0 3px rgba(255,255,255,.55)}
.hole.hinted{box-shadow:0 0 0 3px #fff,0 0 0 6px var(--accent);animation:pulse 1s ease-in-out infinite}
.hole.wrong{box-shadow:0 0 0 3px #fff,0 0 0 6px var(--bad)}
.hole.elim::after{content:"";position:absolute;left:22%;right:22%;top:46%;height:8%;border-radius:4px;background:rgba(255,255,255,.85)}
.msg .lvl{color:var(--accent);letter-spacing:.1em}
.hole.undo{box-shadow:0 0 0 3px var(--bad)}
.peg{position:absolute;inset:-6%;border-radius:50%;display:flex;align-items:center;justify-content:center;
  background:radial-gradient(circle at 38% 32%,rgba(255,255,255,.55),transparent 42%),var(--p);
  box-shadow:inset 0 -3px 0 rgba(0,0,0,.18),0 3px 0 rgba(0,0,0,.18),0 4px 6px rgba(60,25,0,.35)}
.peg i{font:600 clamp(9px,3vw,15px) var(--title);font-style:normal;color:rgba(0,0,0,.6);display:none}
.c1 i,.c3 i,.c6 i,.c7 i{color:rgba(255,255,255,.9)}
.sd.symbols .peg i{display:block}
.hole.given .peg::after{content:"";position:absolute;inset:30%;border-radius:50%;background:rgba(255,255,255,.28)}
.sd.symbols .hole.given .peg::after{display:none}
.hole.conflict .peg{animation:blink .9s ease-in-out infinite}
.hole.shake{animation:shake .4s}
.peg.pop{animation:pop .35s cubic-bezier(.3,1.6,.6,1)}
.peg.wave{animation:hop .6s ease-out both}
.hole .peg,.pick{touch-action:none}
.peg.floating{position:fixed;width:2.6rem;height:2.6rem;inset:auto;transform:translate(-50%,-62%) scale(1.15);pointer-events:none;z-index:50;
  box-shadow:inset 0 -3px 0 rgba(0,0,0,.18),0 10px 14px rgba(60,25,0,.35)}
.hole.lifted .peg{opacity:.25}
.sd.dragging .hole.t-ok::before,.sd.dragging .hole.t-no::before{content:"";position:absolute;inset:36%;border-radius:50%;background:#ff7a59;opacity:.85}
.sd.dragging .hole.t-no::before{background:rgba(255,255,255,.35)}
.hole.t-snap{box-shadow:0 0 0 3px #fff,0 0 0 6px #ff7a59}
.marks{position:absolute;inset:14%;display:grid;grid-template-columns:repeat(3,1fr);gap:8%}
.marks span{border-radius:50%}
@keyframes pop{0%{transform:scale(.2) translateY(-40%)}100%{transform:none}}
@keyframes hop{0%,100%{transform:none}40%{transform:translateY(-55%) scale(1.12)}}
@keyframes blink{50%{filter:brightness(1.35);box-shadow:0 0 0 3px var(--bad)}}
@keyframes shake{25%{transform:translateX(-12%)}75%{transform:translateX(12%)}}
@keyframes pulse{50%{box-shadow:0 0 0 3px #fff,0 0 0 9px var(--accent)}}
.fx{position:absolute;inset:0;pointer-events:none;overflow:hidden;border-radius:18px}
.confetto{position:absolute;top:-6%;width:3.2%;aspect-ratio:1;border-radius:50%;animation:fall 2.4s ease-in both}
@keyframes fall{0%{transform:translate(0,0) rotate(0)}100%{transform:translate(var(--dx),118vw) rotate(var(--r));opacity:.2}}

.palette{display:grid;grid-template-columns:repeat(10,1fr);gap:.3rem;margin:.8rem 0 0}
.pick{aspect-ratio:1;border:0;border-radius:50%;padding:12%;background:var(--paper);position:relative;cursor:pointer;
  box-shadow:inset 0 0 0 1px var(--line);font-size:1.1rem;color:var(--muted)}
.pick .peg{position:absolute;inset:14%}
.pick.on{box-shadow:0 0 0 3px var(--ink);background:#fff}
.pick.on .peg{transform:translateY(-8%)}
.gen{display:flex;flex-wrap:wrap;align-items:center;gap:.5rem;margin:.7rem 0 0}
.gen label{font-size:.9rem;flex-basis:100%}
.gen input[type=range]{flex:1;min-width:8rem;height:2.2rem;accent-color:var(--accent)}
.gen output{font:13px var(--mono);min-width:2rem}
.lbl{display:block;font-size:.9rem;margin:.8rem 0 .3rem}
textarea{width:100%;box-sizing:border-box;font:12.5px/1.4 var(--mono);border:1px solid var(--line);border-radius:10px;padding:.5rem;background:var(--paper)}
.chk{font-size:.9rem;display:inline-flex;align-items:center;gap:.3rem;margin-right:.4rem}

/* the camera */
.cam{margin:1rem -.5rem;padding:.7rem;background:var(--card);border:1px solid var(--line);border-radius:16px}
.cam canvas{display:block;width:100%;height:auto;border-radius:10px;background:var(--code-bg);touch-action:none;margin-top:.6rem;min-height:3rem}
.cam .hint{font-size:.8rem;color:var(--muted);margin:.35rem .2rem 0}
.cam .out{margin:.5rem .2rem 0;font-size:.95rem}
.mini-grid{display:grid;grid-template-columns:repeat(9,1fr);gap:2px;width:min(60%,14rem);margin:.5rem .2rem 0}
.mini{aspect-ratio:1;border-radius:50%}
.mini.c0{background:var(--line)}
.cam:not(.ready) .cam-pair,.cam:not(.ready) .hint{display:none}
.readers button{font-size:.8rem;min-height:2.4rem;padding:.4rem .7rem}
.cam-pair{display:flex;gap:.8rem;flex-wrap:wrap;margin-top:.5rem}
.cam-pair>div{flex:1;min-width:8rem}
.cam-pair .mini-grid{width:100%;margin:.2rem 0 0}
.cap{font:600 .7rem/1.2 var(--mono);letter-spacing:.04em;text-transform:uppercase;color:var(--muted)}
canvas.crops{display:block;width:100%;height:auto;image-rendering:pixelated;margin-top:.2rem;border-radius:6px}
.lab{margin:1rem -.5rem;padding:.7rem;background:var(--card);border:1px solid var(--line);border-radius:16px}
.lab canvas{display:block;width:62%;margin:.6rem auto 0;height:auto;border-radius:10px}
.ctl{display:flex;align-items:center;gap:.5rem;margin:.35rem .2rem 0;flex-wrap:wrap}
.ctl label{font-size:.88rem;min-width:9.5rem}
.ctl input[type=range]{flex:1;min-width:8rem;height:2.2rem;accent-color:var(--accent)}
.ctl output{font:13px var(--mono);min-width:2.5rem;text-align:right}
.lab-row{display:grid;grid-template-columns:1fr 4.5rem 3.2rem;align-items:center;gap:.4rem;margin:.6rem .2rem 0;font-size:.88rem}
.lab-row .mini-grid.small{grid-column:1/-1;width:min(50%,10rem);margin:.1rem 0 0}
.lab-bar{height:.6rem;background:var(--line);border-radius:999px;overflow:hidden}
.lab-bar span{display:block;height:100%;background:var(--good)}
.mini.err{outline:2px solid var(--bad);outline-offset:-1px}
.digits canvas{max-height:70vh;object-fit:contain}
.digits .cap{display:block;margin:.8rem .2rem .3rem}
.chips{display:grid;grid-template-columns:repeat(9,1fr);gap:.25rem}
.chip{border:1px solid var(--line);background:var(--paper);border-radius:10px;padding:.3rem 0;min-height:2.75rem;display:flex;flex-direction:column;align-items:center;gap:.15rem;font:600 .95rem var(--title);color:var(--ink);cursor:pointer}
.chip .peg{position:relative;inset:auto;width:1.1rem;height:1.1rem}
.chip.on{background:var(--ink);color:var(--paper)}
.palette.nine{grid-template-columns:repeat(9,1fr)}
.digits:not(.ready) .hint{display:none}
.sheet{display:block;width:100%;height:auto;image-rendering:pixelated;border-radius:10px}

/* notes */
.note{margin:1.2rem 0;padding:.75rem 1rem;border-left:4px solid var(--blue);background:var(--blue-soft);border-radius:0 10px 10px 0}
.note.careful{border-color:var(--bad);background:#fde8e6}
.note.nim{border-color:var(--wood-3);background:#f8ecdb}
.note-label{display:block;font:600 .72rem/1 var(--mono);letter-spacing:.06em;text-transform:uppercase;color:var(--muted);margin-bottom:.35rem}
.note p{margin:.3rem 0}

/* code: small, scrolls inside its box, highlighted at build time */
body pre{overflow-x:auto;background:var(--code-bg);border:1px solid var(--line);border-radius:10px;padding:.7rem .8rem;margin:.8rem 0}
body pre > code{display:block;overflow-x:auto;font:13px/1.5 var(--mono);background:none;padding:0;color:var(--ink)}
body pre.nb-output{background:var(--out-bg);color:var(--out-ink);font:13px/1.5 var(--mono);border:0;margin-top:-.4rem}
.hljs-keyword,.hljs-built_in,.hljs-literal{color:var(--kw)}
.hljs-string{color:var(--str)}
.hljs-number{color:var(--num)}
.hljs-comment{color:var(--com);font-style:italic}
.hljs-type,.hljs-title{color:var(--type)}
details{margin:.6rem 0}
details summary{cursor:pointer;font-weight:600}

.tabella{--tb-table-background-color:var(--card);--tb-table-font-color:var(--ink);--tb-table-font-names:var(--font);--tb-table-font-size:14.5px;
  --tb-heading-color:var(--ink);--tb-column-labels-color:var(--ink);
  --tb-row-striping-background-color:var(--paper);
  --tb-table-border-top-color:var(--wood-3);--tb-table-border-bottom-color:var(--wood-3);
  --tb-column-labels-border-bottom-color:var(--wood-3);--tb-table-body-hlines-color:var(--line);margin:.9rem 0}
.tabella td,.tabella th{vertical-align:top;line-height:1.4}
.table-wrap{overflow-x:auto}
td code,th code{font-size:12px}
"""

proc useSudokuStyle*(nb: var Nb) =
  ## Replace nimib's default theme with this page's own CSS, so the page is self-contained.
  var root = ":root{color-scheme:light;"
  for (name, value) in tokens:
    root.add name & ":" & value & ";"
  for c in 1..9:
    root.add "--c" & $c & ":" & pegs[c] & ";"
  root.add "}"
  nb.doc.context["stylesheet"] = %(fonts & "<style>" & root & css & "</style>")
  nb.doc.context["highlight"] = %""
  nb.doc.context["highlightJs"] = %""
  nb.doc.context["disableHighlightJs"] = %true
