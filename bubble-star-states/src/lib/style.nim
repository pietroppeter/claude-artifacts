## The style module of the bubble-star-states page: every colour and CSS rule, from named tokens. The rules are app-states-nim's;
## the colours and typefaces are those of Bubble Star's own site: night violet, a yellow star. Red is a broken rule,
## amber what the world does, green what holds. Fonts: Bricolage Grotesque (headings), Atkinson Hyperlegible (text and code).
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:wght@600;800&family=Atkinson+Hyperlegible+Next:ital,wght@0,400;0,700;1,400&family=Atkinson+Hyperlegible+Mono:wght@400;600&display=swap" rel="stylesheet">"""

  tokens = {
    "--bg": "#f5f4fa", "--ink": "#201c33", "--muted": "#5f5a72", "--line": "#d9d6e6", "--card": "#ffffff",
    "--ice": "#5a3da6", "--ice-soft": "#ebe5fa", "--frost": "#efedf7",
    "--bug": "#d7263d", "--bug-soft": "#fde6e8",
    "--ok": "#23866a", "--ok-soft": "#e1f3ec",
    "--gold": "#b07800", "--gold-soft": "#fff3d6",
    "--dot": "#c9c4dc",
    # code
    "--code-bg": "#ffffff", "--out-bg": "#efedf7",
    "--kw": "#8a3ab9", "--str": "#23866a", "--num": "#a66a00", "--com": "#7d8b99", "--type": "#1f7fc4",
    # the names the review mode (shared/review, tabelline's) reads, from this page's own
    "--surface": "#ffffff", "--shade": "#efedf7", "--secondary": "#5a3da6", "--secondary-soft": "#ebe5fa",
    "--primary-text": "#201c33", "--neutral-1": "#efedf7",
    "--serif": "\"Bricolage Grotesque\", system-ui, sans-serif",
    "--font": "\"Atkinson Hyperlegible Next\", system-ui, sans-serif",
    "--mono": "\"Atkinson Hyperlegible Mono\", ui-monospace, Menlo, Consolas, monospace"}

  css = """
html{-webkit-text-size-adjust:100%}
body{margin:0 auto;max-width:46rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  color:var(--ink);font:400 16.5px/1.6 var(--font);background:var(--bg);
  border-top:6px solid #f2b632}
[hidden]{display:none!important}
h1{font:800 2.35rem/1.08 var(--serif);margin:1.2rem 0 .4rem;letter-spacing:-.01em;color:var(--ink)}
h1 .points{color:#d99a00}
h2{font:800 1.55rem/1.25 var(--serif);color:var(--ink);margin:2.8rem 0 .7rem;padding-bottom:.25rem;border-bottom:2px solid var(--ink)}
h3{font:600 1.18rem/1.3 var(--serif);color:var(--ice);margin:1.8rem 0 .3rem}
a{color:var(--ice);text-underline-offset:2px}
code,pre{font-variant-ligatures:none}
code{font:13px/1.45 var(--mono);background:var(--ice-soft);padding:.05em .3em;border-radius:3px;overflow-wrap:anywhere}
header,footer{font-size:.85rem;color:var(--muted)}
header a,footer a{color:var(--muted)}
header code{background:none;font:inherit;padding:0}
hr{border:0;border-top:1px dashed var(--line)}
blockquote{margin:1rem 0;padding:.2rem 1rem;border-left:3px solid var(--ice);background:var(--card)}
table{border-collapse:collapse;width:100%;font-size:.88rem;margin:.8rem 0;display:block;overflow-x:auto}
th,td{border-bottom:1px solid var(--line);padding:.35rem .5rem .35rem 0;text-align:left;vertical-align:top}
th{border-bottom:2px solid var(--ink)}
.tabella{overflow-x:auto;background:var(--card);border:1px solid var(--line);border-radius:6px;padding:.2rem .5rem}
.tabella table{display:table;width:auto;min-width:100%}
/* code: small, scrolling inside its box, highlighted at build time (nimib-theme) */
body pre{overflow-x:auto;background:var(--code-bg);border:1px solid var(--line);border-radius:6px;padding:.6rem .75rem;margin:.6rem 0}
body pre > code{display:block;overflow-x:auto;font:13px/1.45 var(--mono);background:transparent;padding:0;white-space:pre;overflow-wrap:normal}
body pre.nb-output,body pre.out{font:12.5px/1.45 var(--mono);background:var(--out-bg);color:var(--ink);white-space:pre;overflow-x:auto;border-style:dashed}
.hljs-keyword,.hljs-selector-tag{color:var(--kw);font-weight:600}
.hljs-string,.hljs-template-string{color:var(--str)}
.hljs-number,.hljs-literal{color:var(--num)}
.hljs-comment,.hljs-meta{color:var(--com);font-style:italic}
.hljs-type,.hljs-built_in,.hljs-title,.hljs-attr{color:var(--type)}
/* blocks (blocks.nim) */
.lede{font-size:1.1rem;color:var(--muted);margin:.2rem 0 1rem}
.tldr{background:var(--card);border:1.5px solid var(--ink);padding:.4rem 1rem;margin:1.2rem 0;border-radius:8px;box-shadow:5px 5px 0 var(--ice-soft)}
.tldr-label,.toc-label{display:block;font:700 .76rem/1.4 var(--font);letter-spacing:.09em;text-transform:uppercase;color:var(--ice);margin-top:.4rem}
.tldr ul{padding-left:1.1rem;margin:.4rem 0}
.tldr li{margin:.35rem 0}
.toc{margin:1rem 0;padding:.3rem 1rem;border:1px solid var(--line);background:var(--card);border-radius:8px}
.toc ol{margin:.4rem 0;padding-left:1.3rem}
.toc li{margin:.2rem 0}
.toc ol ol{margin:.1rem 0 .3rem;padding-left:1.1rem;font-size:.92rem}
.toc-up{font:700 .72rem/1.4 var(--font);color:var(--ice);text-decoration:none;margin-left:.4em;white-space:nowrap;vertical-align:middle}
.prompt{margin:1.4rem 0 1.6rem}
.prompt figcaption{font-size:.78rem;color:var(--muted);margin:0 0 .35rem .2rem}
.prompt .prompt-who{font-weight:700;color:var(--ink)}
.prompt blockquote{margin:0;padding:.8rem 1rem;background:var(--ink);color:#fff;border:0;border-radius:16px 16px 16px 4px;font-size:.95rem;line-height:1.55;max-width:38rem}
.prompt blockquote p{margin:0 0 .5rem}
.prompt blockquote p:last-child{margin:0}
aside.note{background:var(--card);border:1px solid var(--line);border-left-width:5px;padding:.5rem .9rem;margin:1rem 0;font-size:.95rem;border-radius:4px}
aside.note.idea{border-left-color:var(--ice);background:var(--ice-soft)}
aside.note.nim{border-left-color:var(--gold);background:var(--gold-soft)}
aside.note.careful{border-left-color:var(--bug);background:var(--bug-soft)}
aside.note .note-label{display:block;font:700 .74rem/1.4 var(--font);letter-spacing:.09em;text-transform:uppercase;color:var(--muted)}
aside.note p{margin:.3rem 0}
aside.note ul{margin:.3rem 0;padding-left:1.1rem}
figure.file{margin:1rem 0}
figure.file figcaption,figure.fig figcaption{font:700 .82rem/1.4 var(--font);color:var(--muted);margin:.25rem .2rem}
figure.fig{margin:1.2rem 0}
figure.fig svg,figure.fig img{display:block;width:100%;height:auto;background:var(--card);border:1px solid var(--line);border-radius:8px}
figure.fig img.shot{max-width:22rem;margin:0 auto}
.open-app{margin:1rem 0;font-size:.88rem;color:var(--muted)}
.open-app a:first-child{display:inline-block;font:700 15px/1.2 var(--font);background:var(--ice);color:#fff;text-decoration:none;padding:.6rem .9rem;border-radius:8px;margin:0 .5rem .3rem 0}
/* nimaki's drawings take the page's colours */
.fig svg.pele,.app svg.pele{--pele-bg:var(--card);--pele-fg:var(--ink);--pele-muted:var(--muted);--pele-line:var(--ink);--pele-surface:var(--frost);--pele-surface-alt:var(--ice-soft);--pele-border:var(--ice);--pele-accent:var(--ice);--pele-font:var(--font);margin:0 auto}
figure.fig svg.pele{padding:.4rem}
/* the explorer (app/explorer.nim) lights nimaki's drawing */
.bv .pele-node rect{transition:fill .25s}
.bv .pele-node.bad rect{fill:var(--bug-soft);stroke:var(--bug);stroke-width:2.5}
.bv .pele-node.on rect{fill:var(--ice);stroke:var(--ink);stroke-width:3}
.bv .pele-node.on text{fill:#fff;font-weight:700}
.bv .pele-edge.on path{stroke:var(--gold);stroke-width:3.5}
.bv .pele-edge.on .pele-marker{fill:var(--gold)}
.bv .pele-edge-label.on text{fill:var(--gold);font-weight:700}
.bv-pic{overflow-x:auto;background:var(--frost);border-radius:8px;padding:.3rem;margin:.3rem 0}
.bv-pic svg.pele,.pair figure svg.pele{min-width:640px;height:auto}.pair figure{overflow-x:auto}
.bv-views{display:flex;flex-wrap:wrap;gap:.3rem;margin:.2rem 0 .3rem}
.app .bv-views button{font-size:12.5px;padding:.4rem .6rem}
.pair{display:grid;grid-template-columns:minmax(0,1fr);gap:.6rem}
@media (min-width:700px){.pair{grid-template-columns:minmax(0,1fr) minmax(0,1fr)}}
.ideas{counter-reset:idea;list-style:none;padding:0}
.ideas li{counter-increment:idea;position:relative;padding:.55rem .7rem .55rem 2.6rem;margin:.45rem 0;background:var(--card);border:1px solid var(--line);border-radius:8px}
.ideas li::before{content:counter(idea);position:absolute;left:.7rem;top:.5rem;font:700 1.2rem/1.2 var(--serif);color:var(--bug)}
.row{display:flex;flex-wrap:wrap;gap:.35rem;margin:.4rem 0}
.app button,.ck-btn{font:700 13px/1.2 var(--font);padding:.5rem .7rem;border-radius:8px;border:1.5px solid var(--ink);background:var(--card);color:var(--ink);cursor:pointer}
.app button.go,.ck-btn.go{background:var(--ink);color:#fff}
.wt-log{list-style:none;margin:.5rem 0 0;padding:0;font-size:.84rem;max-height:13rem;overflow-y:auto;border-top:1px solid var(--line)}
.wt-log li{padding:.3rem 0;border-bottom:1px dotted var(--line)}
.wt-log li.steady{color:var(--muted)}
.wt-log li.exit{color:var(--gold)}
.wt-log .yes{color:var(--ok)}
.wt-log code{font-size:12px}
/* the explorer (app/explorer.nim) */
.ex-map{display:block;width:100%;background:var(--frost);border-radius:8px;touch-action:manipulation;cursor:crosshair}
.ex-seen{font:400 .8rem/1.4 var(--mono);color:var(--muted);margin:.35rem 0}
.ex-card{border:1px solid var(--line);border-radius:8px;padding:.3rem .6rem;font-size:.88rem;background:var(--card)}
.ex-row{display:flex;gap:.6rem;padding:.18rem 0;border-bottom:1px dotted var(--line)}
.ex-row:last-child{border-bottom:0}
.ex-k{flex:0 0 8.2rem;color:var(--muted)}
.ex-v{flex:1;font-weight:700;overflow-wrap:anywhere}
.ex-phase .ex-v{color:var(--ice)}
.ex-hint .ex-v{font-weight:400;font-style:italic}
.ex-label{font:700 .74rem/1.4 var(--font);letter-spacing:.08em;text-transform:uppercase;color:var(--muted);margin:.7rem 0 .2rem}
.ex-moves{display:flex;flex-wrap:wrap;gap:.35rem}
.app button.mv{font-weight:400;font-size:13px;padding:.42rem .6rem}
.app button.mv.you{border-color:var(--ice);color:var(--ice);font-weight:700}
.app button.mv.clock{border-style:dashed;color:var(--gold);border-color:var(--gold)}
.ex-trail{margin:.2rem 0 0;padding-left:1.6rem;font-size:.82rem;max-height:9rem;overflow-y:auto;color:var(--muted)}
.ex-legend{display:flex;flex-wrap:wrap;gap:.25rem .8rem;font-size:.8rem;color:var(--muted);margin:.3rem 0}
.ex-legend span::before{content:"";display:inline-block;width:.7em;height:.7em;border-radius:50%;margin-right:.3em;vertical-align:-.05em;background:var(--sw)}
.checks{list-style:none;padding:0;margin:.8rem 0}
.checks li{display:flex;gap:.6rem;padding:.6rem .7rem;margin:.45rem 0;border-radius:8px;border:1px solid var(--line);background:var(--card)}
.checks li.broken{border-color:var(--bug);background:var(--bug-soft)}
.checks li.ok{background:var(--ok-soft);border-color:#b9e0d2}
.ck-mark{font:800 1.3rem/1 var(--serif)}
.checks li.ok .ck-mark{color:var(--ok)}
.checks li.broken .ck-mark{color:var(--bug)}
.ck-body{flex:1;font-size:.92rem}
.ck-said{color:var(--ink)}
.ck-count{color:var(--muted);font-size:.85rem}
.ck-buttons{display:flex;flex-wrap:wrap;gap:.35rem;margin-top:.4rem}
.ck-btn{font-size:12.5px;padding:.4rem .6rem}
/* the pictures of the bar, and the bar in the explorer */
figure.fig img{border-color:var(--ink)}
.chip{display:inline-block;border:1px solid var(--ink);border-radius:4px;padding:.05rem .4rem;margin:.1rem .2rem .1rem 0;background:var(--card);font-size:.84rem}
.found h3{margin-bottom:.1rem}
@media (pointer:coarse){.app button{min-height:2.4rem}}
"""

proc useSignalStyle*(nb: var Nb) =
  ## Replace nimib's default theme (water.css and highlight.js from CDNs) with this page's own
  ## CSS. Code is highlighted at build time.
  var root = ":root{"
  for (name, value) in tokens:
    root.add name & ":" & value & ";"
  root.add "}"
  nb.doc.context["stylesheet"] = %(fonts & "<style>" & root & css & "</style>")
  nb.doc.context["highlight"] = %""
  nb.doc.context["highlightJs"] = %""
  nb.doc.context["disableHighlightJs"] = %true
