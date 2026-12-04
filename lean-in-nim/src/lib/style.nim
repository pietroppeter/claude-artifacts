## The style module of the Lean in Nim page: every colour and CSS rule, from named tokens.
## The look of a proof written in a squared exercise book: cream paper with a faint grid, ink
## blue, the turnstile ⊢ before each chapter, and the kernel's three verdicts as the only
## other colours: accept (green), reject (red), decline (amber).
## Fonts: Literata and JetBrains Mono (Google Fonts, the one remote host artifacts allow).
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Literata:ital,opsz,wght@0,7..72,400;0,7..72,600;0,7..72,800;1,7..72,400&family=JetBrains+Mono:wght@400;600&display=swap" rel="stylesheet">"""

  tokens = {
    "--paper": "#fbf9f2", "--grid": "rgba(60,80,140,.06)", "--ink": "#1d2433", "--muted": "#5b6273", "--line": "#dcd8cb",
    "--card": "#ffffff", "--blue": "#2f45a3", "--blue-soft": "#e3e7f7",
    "--accept": "#2e7d4f", "--accept-soft": "#e1f1e6", "--reject": "#b3261e", "--reject-soft": "#f9e1df",
    "--decline": "#9a6200", "--decline-soft": "#f8ecd2",
    "--code-bg": "#ffffff", "--out-bg": "#f1efe6",
    "--kw": "#7a2a8c", "--str": "#2d6e3a", "--num": "#a2560a", "--com": "#8a867a", "--type": "#2f45a3",
    # the names the review mode (shared/review, tabelline's) reads, from this page's own
    "--surface": "#ffffff", "--shade": "#eeebe0", "--secondary": "#8c9be0", "--secondary-soft": "#e3e7f7",
    "--primary-text": "#2f45a3", "--neutral-1": "#eeebe0",
    "--font": "\"Literata\", Georgia, serif",
    "--mono": "\"JetBrains Mono\", ui-monospace, Menlo, Consolas, monospace"}

  css = """
html{-webkit-text-size-adjust:100%}
body{margin:0 auto;max-width:44rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  background-color:var(--paper);background-image:linear-gradient(var(--grid) 1px,transparent 1px),linear-gradient(90deg,var(--grid) 1px,transparent 1px);
  background-size:22px 22px;color:var(--ink);font:400 17px/1.62 var(--font)}
[hidden]{display:none!important}
h1{font:800 2rem/1.15 var(--font);margin:1.2rem 0 .4rem;letter-spacing:-.01em;color:var(--blue)}
h2{font:800 1.38rem/1.25 var(--font);margin:2.6rem 0 .6rem;padding-top:.7rem;border-top:2px solid var(--ink)}
h2::before{content:"⊢";color:var(--blue);margin-right:.4em;font-weight:400}
h3{font:600 1.12rem/1.3 var(--font);margin:1.8rem 0 .4rem}
a{color:var(--blue);text-underline-offset:2px}
code{font:13px/1.45 var(--mono);background:var(--blue-soft);padding:0 .25em;border-radius:3px}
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
/* code: small, scrolling inside its box, highlighted at build time (nimib-theme) */
body pre{overflow-x:auto;background:var(--code-bg);border:1px solid var(--line);border-radius:6px;padding:.6rem .7rem;margin:.6rem 0}
body pre > code{display:block;overflow-x:auto;font:13px/1.45 var(--mono);background:transparent;padding:0;white-space:pre}
body pre.nb-output,body pre.out{font:12.5px/1.45 var(--mono);background:var(--out-bg);color:var(--ink);white-space:pre;overflow-x:auto}
.hljs-keyword,.hljs-selector-tag{color:var(--kw);font-weight:600}
.hljs-string,.hljs-template-string{color:var(--str)}
.hljs-number,.hljs-literal{color:var(--num)}
.hljs-comment,.hljs-meta{color:var(--com);font-style:italic}
.hljs-type,.hljs-built_in,.hljs-title{color:var(--type)}
/* blocks (blocks.nim) */
.lede{font-size:1.1rem;color:var(--muted);margin:.2rem 0 1rem}
.tldr{background:var(--card);border:1px solid var(--line);border-left:6px solid var(--blue);padding:.4rem 1rem;margin:1rem 0;border-radius:0 8px 8px 0}
.tldr-label,.toc-label{display:block;font:700 .74rem/1.4 var(--mono);letter-spacing:.06em;text-transform:uppercase;color:var(--muted);margin-top:.4rem}
.tldr ul{padding-left:1.1rem;margin:.4rem 0}
.tldr li{margin:.35rem 0}
.toc{margin:1rem 0;padding:.3rem 1rem;border:1px solid var(--line);background:var(--card);border-radius:8px}
.toc ol{margin:.4rem 0;padding-left:1.3rem}
.toc li{margin:.2rem 0}
h2 .ch-sub{display:block;font:400 .85rem/1.4 var(--font);color:var(--muted);margin-top:.2rem}
h2 .ch-top{display:inline-block;font:600 .74rem/1.4 var(--mono);color:var(--blue);text-decoration:none;margin-top:.2rem}
h3 .sec-top{font:600 .8rem var(--mono);color:var(--blue);text-decoration:none;margin-left:.5em}
.prompt{margin:1.4rem 0 1.6rem}
.prompt figcaption{font-size:.78rem;color:var(--muted);margin:0 0 .35rem .2rem}
.prompt .prompt-who{font-weight:700;color:var(--ink)}
.prompt blockquote{margin:0;padding:.8rem 1rem;background:var(--blue);color:#fff;border:0;border-radius:18px 18px 18px 4px;font-size:1rem;line-height:1.55;max-width:34rem}
.prompt blockquote p{margin:0}
aside.note{background:var(--card);border:1px solid var(--line);border-left:5px solid var(--muted);padding:.5rem .9rem;margin:1rem 0;font-size:.95rem;border-radius:0 8px 8px 0}
aside.note.idea{border-left-color:var(--blue);background:var(--blue-soft)}
aside.note.lean{border-left-color:var(--ink)}
aside.note.nim{border-left-color:var(--decline);background:var(--decline-soft)}
aside.note.careful{border-left-color:var(--reject);background:var(--reject-soft)}
aside.note .note-label{display:block;font:700 .74rem/1.4 var(--mono);letter-spacing:.06em;text-transform:uppercase;color:var(--muted)}
aside.note p{margin:.3rem 0}
aside.note ul{margin:.3rem 0;padding-left:1.1rem}
details.fold{margin:.8rem 0;border:1px solid var(--line);border-radius:8px;background:var(--card);padding:.3rem .8rem}
details.fold summary{cursor:pointer;font-weight:600;font-size:.95rem}
/* the pipeline */
figure.pipeline{margin:1.2rem 0}
figure.pipeline ol{list-style:none;margin:0;padding:0}
.stage{position:relative;background:var(--card);border:1px solid var(--line);border-radius:8px;padding:.5rem .8rem;margin:0 0 1.3rem}
.stage:not(:last-child)::after{content:"↓";position:absolute;left:50%;bottom:-1.25rem;color:var(--muted);font-size:.95rem}
.stage.trusted{border:2px solid var(--accept);background:var(--accept-soft)}
.st-name{display:block;font-weight:800}
.st-tag{display:block;font:600 .72rem/1.4 var(--mono);text-transform:uppercase;letter-spacing:.05em;color:var(--muted)}
.stage.trusted .st-tag{color:var(--accept)}
.st-what{display:block;font-size:.92rem;margin-top:.15rem}
figure.pipeline figcaption,figure.playground figcaption{font-size:.85rem;color:var(--muted);margin-top:.3rem}
/* the playground */
figure.playground{margin:1.2rem 0;background:var(--card);border:1px solid var(--line);border-radius:10px;padding:.7rem .9rem}
figure.playground label{display:block;font:700 .74rem/1.4 var(--mono);text-transform:uppercase;letter-spacing:.05em;color:var(--muted);margin:.6rem 0 .2rem}
figure.playground select,figure.playground input,figure.playground textarea{box-sizing:border-box;width:100%;font:15px/1.45 var(--mono);
  color:var(--ink);background:var(--paper);border:1px solid var(--line);border-radius:6px;padding:.4rem .5rem}
figure.playground textarea{resize:vertical}
figure.playground button{margin:.7rem 0 .3rem;font:600 15px/1.3 var(--font);color:#fff;background:var(--blue);border:0;border-radius:8px;padding:.55rem .9rem}
.pg-h{font:700 .74rem/1.4 var(--mono);text-transform:uppercase;letter-spacing:.05em;color:var(--muted);margin:.8rem 0 .2rem}
.verdict{padding:.45rem .7rem;border-radius:6px;font-size:.95rem;margin:.6rem 0}
.verdict.accept{background:var(--accept-soft);color:var(--accept)}
.verdict.reject,.verdict.err{background:var(--reject-soft);color:var(--reject)}
.verdict.decline{background:var(--decline-soft);color:var(--decline)}
figure.playground details summary{cursor:pointer;font-size:.9rem;color:var(--muted)}
"""

proc useProofStyle*(nb: var Nb) =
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
