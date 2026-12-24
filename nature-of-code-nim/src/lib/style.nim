## The style module of the nature-of-code-nim page: every colour and CSS rule, from named tokens.
## A naturalist's field notebook: warm paper, pressed-leaf green ink, the book's pink as the first
## accent and the Nim crown's gold as the second. Sketches sit on white cards like taped-in plates.
## Fonts: Fraunces (headings), Atkinson Hyperlegible (text, made for readability), JetBrains Mono
## (Google Fonts, the one remote host artifacts allow).
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,600;9..144,700&family=Atkinson+Hyperlegible:ital,wght@0,400;0,700;1,400&family=JetBrains+Mono:wght@400;600&display=swap" rel="stylesheet">"""

  tokens = {
    "--bg": "#fbf7ef", "--paper-line": "#efe6d4",
    "--ink": "#1f2a22", "--muted": "#5e6a5f", "--line": "#dcd3c1", "--card": "#ffffff",
    "--leaf": "#2f6b3a", "--leaf-hi": "#5fa36b", "--leaf-soft": "#e6f2e3",
    "--pink": "#b0125b", "--pink-hi": "#ec4f93", "--pink-soft": "#fde7f1",
    "--gold": "#8a6400", "--gold-hi": "#ffd60a", "--gold-soft": "#fff6cc",
    "--sky": "#1f5f8b", "--sky-hi": "#6aa9d6", "--sky-soft": "#e5f0f8",
    "--code-bg": "#ffffff", "--out-bg": "#f5f1e8",
    "--kw": "#b0125b", "--str": "#2f6b3a", "--num": "#8a6400", "--com": "#8a8f86", "--type": "#1f5f8b",
    # the names the review mode (shared/review, tabelline's) reads, from this page's own
    "--surface": "#ffffff", "--shade": "#f5f1e8", "--secondary": "#ec4f93", "--secondary-soft": "#fde7f1",
    "--primary-text": "#2f6b3a", "--neutral-1": "#f5f1e8",
    "--serif": "Fraunces, Georgia, serif",
    "--font": "\"Atkinson Hyperlegible\", system-ui, sans-serif",
    "--mono": "\"JetBrains Mono\", ui-monospace, Menlo, Consolas, monospace"}

  css = """
html{-webkit-text-size-adjust:100%}
body{margin:0 auto;max-width:46rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  color:var(--ink);font:400 17px/1.62 var(--font);background-color:var(--bg);
  background-image:linear-gradient(var(--paper-line) 1px,transparent 1px);background-size:100% 1.62rem;background-attachment:local}
[hidden]{display:none!important}
h1{font:700 2.4rem/1.08 var(--serif);color:var(--ink);margin:1.2rem 0 .4rem;letter-spacing:-.01em}
h1 .crown{color:var(--gold-hi);text-shadow:0 1px 0 var(--gold)}
h2{font:600 1.55rem/1.25 var(--serif);color:var(--leaf);margin:2.8rem 0 .7rem;padding-bottom:.3rem;border-bottom:2px solid var(--leaf)}
h3{font:600 1.18rem/1.3 var(--serif);color:var(--pink);margin:1.8rem 0 .3rem}
a{color:var(--leaf);text-underline-offset:2px}
code,pre{font-variant-ligatures:none}
code{font:13px/1.45 var(--mono);background:var(--leaf-soft);padding:.05em .3em;border-radius:3px;overflow-wrap:anywhere}
header,footer{font-size:.85rem;color:var(--muted)}
header a,footer a{color:var(--muted)}
header code{background:none;font:inherit;padding:0}
hr{border:0;border-top:1px dashed var(--line)}
blockquote{margin:1rem 0;padding:.2rem 1rem;border-left:4px solid var(--pink-hi);background:var(--pink-soft)}
table{border-collapse:collapse;width:100%;font-size:.88rem;margin:.8rem 0;display:block;overflow-x:auto}
th,td{border-bottom:1px solid var(--line);padding:.35rem .5rem .35rem 0;text-align:left;vertical-align:top}
th{border-bottom:2px solid var(--ink)}
td code,th code{font-size:12px}
.tabella{overflow-x:auto;background:var(--card);border:1px solid var(--line);border-radius:4px;padding:.2rem .5rem}
.tabella table{display:table;width:auto;min-width:100%}
.tabella td,.tabella th{min-width:7rem}
.tabella td:nth-child(3){min-width:15rem}
.tabella td:first-child{min-width:6.5rem}
/* code: small, scrolling inside its box, highlighted at build time (nimib-theme) */
body pre{overflow-x:auto;background:var(--code-bg);border:1px solid var(--line);border-radius:4px;padding:.6rem .75rem;margin:.6rem 0}
body pre > code{display:block;overflow-x:auto;font:13px/1.45 var(--mono);background:transparent;padding:0;white-space:pre;overflow-wrap:normal}
body pre.nb-output,body pre.out{font:12.5px/1.45 var(--mono);background:var(--out-bg);color:var(--ink);white-space:pre;overflow-x:auto;border-style:dashed}
.hljs-keyword,.hljs-selector-tag{color:var(--kw);font-weight:600}
.hljs-string,.hljs-template-string{color:var(--str)}
.hljs-number,.hljs-literal{color:var(--num)}
.hljs-comment,.hljs-meta{color:var(--com);font-style:italic}
.hljs-type,.hljs-built_in,.hljs-title,.hljs-attr{color:var(--type)}
/* blocks (blocks.nim) */
.lede{font-size:1.1rem;color:var(--muted);margin:.2rem 0 1rem}
.tldr{background:var(--card);border:2px solid var(--leaf);padding:.4rem 1rem;margin:1.2rem 0;border-radius:6px;box-shadow:5px 5px 0 var(--gold-soft)}
.tldr-label,.toc-label{display:block;font:700 .78rem/1.4 var(--font);letter-spacing:.08em;text-transform:uppercase;color:var(--pink);margin-top:.4rem}
.tldr ul{padding-left:1.1rem;margin:.4rem 0}
.tldr li{margin:.35rem 0}
.toc{margin:1rem 0;padding:.3rem 1rem;border:1px solid var(--line);background:var(--card);border-radius:6px}
.toc ol{margin:.4rem 0;padding-left:1.3rem}
.toc li{margin:.2rem 0}
.toc ol ol{margin:.1rem 0 .3rem;padding-left:1.1rem;font-size:.92rem}
.toc-up{font:700 .72rem/1.4 var(--font);color:var(--pink);text-decoration:none;margin-left:.4em;white-space:nowrap;vertical-align:middle}
.prompt{margin:1.4rem 0 1.6rem}
.prompt figcaption{font-size:.78rem;color:var(--muted);margin:0 0 .35rem .2rem}
.prompt .prompt-who{font-weight:700;color:var(--ink)}
.prompt blockquote{margin:0;padding:.8rem 1rem;background:var(--leaf);color:#fff;border:0;border-radius:16px 16px 16px 4px;font-size:.95rem;line-height:1.55;max-width:38rem}
.prompt blockquote p{margin:0}
.prompt blockquote a{color:#fff}
aside.note{background:var(--card);border:1px solid var(--line);border-left-width:6px;padding:.5rem .9rem;margin:1rem 0;font-size:.95rem;border-radius:3px}
aside.note.idea{border-color:var(--leaf-hi);background:var(--leaf-soft)}
aside.note.rock{border-color:var(--pink-hi);background:var(--pink-soft)}
aside.note.nim{border-color:var(--gold-hi);background:var(--gold-soft)}
aside.note.careful{border-color:var(--sky-hi);background:var(--sky-soft)}
aside.note .note-label{display:block;font:700 .76rem/1.4 var(--font);letter-spacing:.08em;text-transform:uppercase;color:var(--muted)}
aside.note p{margin:.3rem 0}
aside.note ul{margin:.3rem 0;padding-left:1.1rem}
figure.file{margin:1rem 0}
figure.file figcaption{font:700 .82rem/1.4 var(--font);color:var(--muted);margin:0 0 .2rem .2rem}
/* a live sketch: a plate taped into the notebook */
figure.sketch{margin:1.2rem 0 1rem;background:var(--card);border:1px solid var(--line);border-radius:6px;padding:.5rem;box-shadow:0 2px 0 var(--paper-line)}
figure.sketch .canvas-box{touch-action:pan-y}
figure.sketch canvas{display:block;width:100%!important;height:auto!important;border-radius:3px;border:1px solid var(--paper-line)}
figure.sketch figcaption{font-size:.85rem;color:var(--muted);margin:.45rem .2rem .1rem}
figure.sketch figcaption b{color:var(--pink)}
details.original{margin:.4rem 0 1rem;border:1px dashed var(--line);border-radius:6px;padding:.2rem .7rem;background:var(--out-bg)}
details.original summary{cursor:pointer;font:700 .85rem/1.6 var(--font);color:var(--muted)}
details.original[open]{padding-bottom:.5rem}
"""

proc useNotebookStyle*(nb: var Nb) =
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
