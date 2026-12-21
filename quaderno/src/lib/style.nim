## The style module of the quaderno page: every colour and CSS rule, from named tokens.
## The look of an Italian school exercise book (a quaderno a quadretti): squared paper,
## a red margin line, blue ballpoint ink, pencil-grey notes. Green for "works", amber for
## "careful", red for "you lose this".
## Fonts: Kalam (handwriting, headings only), Literata and JetBrains Mono (Google Fonts, the
## one remote host artifacts allow).
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Kalam:wght@400;700&family=Literata:ital,opsz,wght@0,7..72,400;0,7..72,600;1,7..72,400&family=JetBrains+Mono:wght@400;600&display=swap" rel="stylesheet">"""

  tokens = {
    "--paper": "#fdfcf8", "--grid": "#e3eaf3", "--margin": "#e46a6a", "--ink": "#1f2a44", "--blue": "#2546a8",
    "--blue-soft": "#e3e9f8", "--muted": "#5d6477", "--line": "#d5dbe5", "--card": "#ffffff",
    "--keep": "#26704f", "--keep-soft": "#ddf0e5", "--warn": "#94600a", "--warn-soft": "#f7ebcf",
    "--lose": "#a83232", "--lose-soft": "#f6dede", "--nim": "#6b3fa0", "--nim-soft": "#ece3f6",
    "--ann": "#2546a8", "--ann-soft": "#dde5fa", "--bob": "#b4501d", "--bob-soft": "#f8e3d6",
    "--code-bg": "#ffffff", "--out-bg": "#eef1f6",
    "--kw": "#6b3fa0", "--str": "#26704f", "--num": "#b4501d", "--com": "#7d8494", "--type": "#2546a8",
    # the names the review mode (shared/review, tabelline's) reads, from this page's own
    "--surface": "#ffffff", "--shade": "#eef1f6", "--secondary": "#9fb2e6", "--secondary-soft": "#e3e9f8",
    "--primary-text": "#2546a8", "--neutral-1": "#eef1f6",
    "--hand": "Kalam, \"Comic Neue\", cursive",
    "--font": "Literata, Georgia, serif",
    "--mono": "\"JetBrains Mono\", ui-monospace, Menlo, Consolas, monospace"}

  css = """
html{-webkit-text-size-adjust:100%}
body{margin:0 auto;max-width:44rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1.6rem,env(safe-area-inset-left));
  color:var(--ink);font:400 17px/1.62 var(--font);
  background-color:var(--paper);
  background-image:linear-gradient(90deg,transparent calc(.7rem - 1px),var(--margin) calc(.7rem - 1px),var(--margin) .7rem,transparent .7rem),
    linear-gradient(var(--grid) 1px,transparent 1px),linear-gradient(90deg,var(--grid) 1px,transparent 1px);
  background-size:100% 100%,20px 20px,20px 20px;background-attachment:local}
[hidden]{display:none!important}
h1{font:700 2.3rem/1.1 var(--hand);color:var(--blue);margin:1.2rem 0 .4rem}
h1 em{font-style:normal;color:var(--margin)}
h2{font:700 1.55rem/1.25 var(--hand);color:var(--blue);margin:2.6rem 0 .5rem;padding-bottom:.1rem;
  background:linear-gradient(transparent 82%,var(--blue-soft) 82%) no-repeat;background-size:100% 100%}
h3{font:700 1.2rem/1.3 var(--hand);color:var(--ink);margin:1.8rem 0 .3rem}
a{color:var(--blue);text-underline-offset:2px}
code{font:13px/1.45 var(--mono);background:var(--out-bg);padding:0 .25em;border-radius:3px;overflow-wrap:anywhere}
header,footer{font-size:.85rem;color:var(--muted)}
header a,footer a{color:var(--muted)}
header code{background:none;font:inherit;padding:0}
hr{border:0;border-top:1px solid var(--line)}
blockquote{margin:1rem 0;padding:.2rem 1rem;border-left:4px solid var(--blue);background:var(--blue-soft)}
table{border-collapse:collapse;width:100%;font-size:.88rem;margin:.8rem 0;display:block;overflow-x:auto}
th,td{border-bottom:1px solid var(--line);padding:.35rem .5rem .35rem 0;text-align:left;vertical-align:top}
th{border-bottom:2px solid var(--ink)}
td code,th code{font-size:12px}
.tabella{overflow-x:auto;background:var(--card)}
.tabella table{display:table;width:auto;min-width:100%}
.tabella td,.tabella th{min-width:7rem}
.tabella td:nth-child(n+2){min-width:10rem}
/* code: small, scrolling inside its box, highlighted at build time (nimib-theme) */
body pre{overflow-x:auto;background:var(--code-bg);border:1px solid var(--line);border-radius:6px;padding:.6rem .7rem;margin:.6rem 0}
body pre > code{display:block;overflow-x:auto;font:13px/1.45 var(--mono);background:transparent;padding:0;white-space:pre;overflow-wrap:normal}
body pre.nb-output,body pre.out{font:12.5px/1.45 var(--mono);background:var(--out-bg);color:var(--ink);white-space:pre;overflow-x:auto}
.hljs-keyword,.hljs-selector-tag{color:var(--kw);font-weight:600}
.hljs-string,.hljs-template-string{color:var(--str)}
.hljs-number,.hljs-literal{color:var(--num)}
.hljs-comment,.hljs-meta{color:var(--com);font-style:italic}
.hljs-type,.hljs-built_in,.hljs-title{color:var(--type)}
/* blocks (blocks.nim) */
.lede{font-size:1.1rem;color:var(--muted);margin:.2rem 0 1rem}
.tldr{background:var(--card);border:1px solid var(--line);border-left:6px solid var(--blue);padding:.4rem 1rem;margin:1rem 0;border-radius:0 8px 8px 0}
.tldr-label,.toc-label{display:block;font:600 .74rem/1.4 var(--mono);letter-spacing:.06em;text-transform:uppercase;color:var(--muted);margin-top:.4rem}
.tldr ul{padding-left:1.1rem;margin:.4rem 0}
.tldr li{margin:.35rem 0}
.toc{margin:1rem 0;padding:.3rem 1rem;border:1px solid var(--line);background:var(--card);border-radius:8px}
.toc ol{margin:.4rem 0;padding-left:1.3rem}
.toc li{margin:.2rem 0}
.toc ol ol{margin:.1rem 0 .3rem;padding-left:1.1rem;font-size:.92rem}
.toc-up{font:600 .72rem/1.4 var(--mono);color:var(--blue);text-decoration:none;margin-left:.4em;white-space:nowrap}
.prompt{margin:1.4rem 0 1.6rem}
.prompt figcaption{font-size:.78rem;color:var(--muted);margin:0 0 .35rem .2rem}
.prompt .prompt-who{font-weight:700;color:var(--ink)}
.prompt blockquote{margin:0;padding:.8rem 1rem;background:var(--ink);color:var(--paper);border:0;border-radius:18px 18px 18px 4px;font-size:.98rem;line-height:1.55;max-width:36rem}
.prompt blockquote p{margin:0}
aside.note{background:var(--card);border:1px solid var(--line);border-left:5px dotted var(--muted);padding:.5rem .9rem;margin:1rem 0;font-size:.95rem;border-radius:0 8px 8px 0}
aside.note.idea{border-left:5px solid var(--blue);background:var(--blue-soft)}
aside.note.gone{border-left:5px solid var(--lose);background:var(--lose-soft)}
aside.note.nim{border-left:5px solid var(--nim);background:var(--nim-soft)}
aside.note.careful{border-left:5px solid var(--warn);background:var(--warn-soft)}
aside.note .note-label{display:block;font:600 .74rem/1.4 var(--mono);letter-spacing:.06em;text-transform:uppercase;color:var(--muted)}
aside.note p{margin:.3rem 0}
aside.note ul{margin:.3rem 0;padding-left:1.1rem}
details.fold{margin:.8rem 0;border:1px solid var(--line);border-radius:8px;background:var(--card);padding:.3rem .8rem}
details.fold summary{cursor:pointer;font-weight:600;font-size:.95rem}
/* the flow: one edit, step by step */
figure.flow{margin:1.2rem 0}
figure.flow ol{list-style:none;margin:0;padding:0}
.step{position:relative;background:var(--card);border:1px solid var(--line);border-radius:8px;padding:.5rem .8rem;margin:0 0 1.3rem}
.step:not(:last-child)::after{content:"↓";position:absolute;left:50%;bottom:-1.25rem;color:var(--muted);font-size:.95rem}
.step-who{display:block;font:600 .72rem/1.4 var(--mono);text-transform:uppercase;letter-spacing:.05em;color:var(--blue)}
.step-what{display:block;font-size:.95rem}
figure.flow figcaption,figure.pg figcaption{font-size:.85rem;color:var(--muted);margin-top:.3rem}
/* the playground: two editors over a network you can cut */
figure.pg{margin:1.2rem 0;background:var(--card);border:1px solid var(--line);border-radius:10px;padding:.7rem .8rem}
.pg-sides{display:grid;grid-template-columns:1fr;gap:.7rem}
@media (min-width:600px){.pg-sides{grid-template-columns:1fr 1fr}}
.pg-side{border:1px solid var(--line);border-radius:8px;padding:.5rem .6rem}
.pg-side.ann{border-top:4px solid var(--ann)}
.pg-side.bob{border-top:4px solid var(--bob)}
.pg-head{display:flex;align-items:center;justify-content:space-between;gap:.5rem;margin-bottom:.3rem}
.pg-who{font:700 1.1rem/1 var(--hand)}
.ann .pg-who{color:var(--ann)}.bob .pg-who{color:var(--bob)}
.pg-net{font:600 .78rem/1 var(--mono);border-radius:999px;padding:.35rem .7rem;border:1px solid;cursor:pointer;background:var(--card)}
.pg-net.on{color:var(--keep);border-color:var(--keep);background:var(--keep-soft)}
.pg-net.off{color:var(--lose);border-color:var(--lose);background:var(--lose-soft)}
.pg-side textarea{box-sizing:border-box;width:100%;min-height:7.5rem;font:14px/1.45 var(--mono);color:var(--ink);background:var(--paper);
  border:1px solid var(--line);border-radius:6px;padding:.4rem .5rem;resize:vertical}
.pg-flight{font:12px/1.4 var(--mono);color:var(--muted);margin-top:.2rem}
.pg-bar{display:flex;flex-wrap:wrap;gap:.6rem;align-items:center;margin:.7rem 0 .3rem}
.pg-bar button{font:600 .9rem/1 var(--font);border:1px solid var(--blue);background:var(--blue);color:#fff;border-radius:6px;padding:.5rem .8rem;cursor:pointer}
.pg-bar label{font-size:.9rem}
.pg-state{font:600 .85rem/1.4 var(--mono);padding:.15rem .5rem;border-radius:4px}
.pg-state.same{color:var(--keep);background:var(--keep-soft)}
.pg-state.differ{color:var(--warn);background:var(--warn-soft)}
.pg-label{display:block;font:600 .72rem/1.4 var(--mono);text-transform:uppercase;letter-spacing:.05em;color:var(--muted);margin:.6rem 0 .2rem}
.pg-items{display:flex;flex-wrap:wrap;gap:2px;max-height:9.5rem;overflow-y:auto;padding:.3rem;background:var(--paper);border:1px solid var(--line);border-radius:6px}
.pg-ch{display:inline-flex;flex-direction:column;align-items:center;min-width:1.15rem;font:13px/1.1 var(--mono);padding:.1rem .1rem 0;border-radius:3px;background:var(--out-bg)}
.pg-ch small{font-size:8px;color:var(--muted)}
.pg-ch.c-ann{background:var(--ann-soft)}.pg-ch.c-bob{background:var(--bob-soft)}
.pg-ch.del{text-decoration:line-through;opacity:.45}
"""

proc useQuadernoStyle*(nb: var Nb) =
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
