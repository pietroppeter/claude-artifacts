## The style module of the string-copy-hint explainer: every colour and CSS rule, from named tokens.
## The look is a parrot's: cream paper, jungle green ink, macaw red, feather yellow and sky blue,
## a round playful title face (Baloo 2), Atkinson Hyperlegible for text, JetBrains Mono for code.
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Baloo+2:wght@600;800&family=Atkinson+Hyperlegible:ital,wght@0,400;0,700;1,400&family=JetBrains+Mono:wght@400;600&display=swap" rel="stylesheet">"""
  tokens = {
    "--paper": "#fbf8ef", "--paper-2": "#f1ecdc", "--card": "#fffefa", "--ink": "#13281f", "--muted": "#56655d",
    "--line": "#dcd6c2", "--green": "#1f6f4a", "--green-soft": "#e2f1e8", "--red": "#c8322a", "--red-soft": "#fbe4e1",
    "--yellow": "#f5b700", "--yellow-soft": "#fff2c4", "--blue": "#1d6fb8", "--blue-soft": "#e2edf8",
    "--term": "#10221a", "--term-2": "#1b3328", "--term-ink": "#e8efe9", "--term-dim": "#94a89c",
    "--code-bg": "#fffdf6", "--kw": "#b3261e", "--str": "#1f6f4a", "--num": "#9a6a00", "--com": "#7d867f", "--type": "#1d6fb8",
    # the names the review mode (shared/review, tabelline's) reads
    "--surface": "#fffefa", "--shade": "#f1ecdc", "--secondary": "#1f6f4a", "--secondary-soft": "#e2f1e8",
    "--primary-text": "#b3261e", "--neutral-1": "#f1ecdc",
    "--title": "\"Baloo 2\", system-ui, sans-serif", "--font": "\"Atkinson Hyperlegible\", system-ui, sans-serif",
    "--mono": "\"JetBrains Mono\", ui-monospace, monospace"}

  css = """
html{-webkit-text-size-adjust:100%;background:var(--paper)}
body{margin:0 auto;max-width:44rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  background:var(--paper);color:var(--ink);font:400 16.5px/1.6 var(--font)}
h1{font:800 2.3rem/1.05 var(--title);margin:.4rem 0 .6rem;color:var(--green)}
h1 .mark{color:var(--red)}
h2{font:800 1.5rem/1.15 var(--title);margin:3rem 0 .6rem;color:var(--green)}
h3{font:600 1.15rem/1.3 var(--title);margin:1.6rem 0 .4rem}
h2[id],h3[id]{scroll-margin-top:1rem}
.toc-up{font:400 .78rem/1 var(--font);color:var(--muted);text-decoration:none;white-space:nowrap;margin-left:.3rem;vertical-align:middle}
.toc-up:hover,.toc-up:focus-visible{color:var(--ink);text-decoration:underline}
.toc{margin:1.6rem 0;padding:.2rem 1rem .6rem;background:var(--card);border:1px solid var(--line);border-radius:14px}
.toc-label{display:block;font:800 1.1rem/1 var(--title);margin-top:.7rem;color:var(--green)}
.toc ol{margin:.4rem 0;padding-left:1.4rem;font-size:.95rem}
.toc li{margin:.18rem 0}
.toc a{text-decoration:none}
.toc a:hover,.toc a:focus-visible{text-decoration:underline}
a{color:var(--blue);text-decoration-thickness:2px;text-underline-offset:3px}
code{font:13px/1.45 var(--mono);background:var(--paper-2);padding:.05em .3em;border-radius:4px}
hr{border:0;border-top:1px solid var(--line)}
figure.prompt{margin:1rem 0;background:var(--blue-soft);border-radius:16px 16px 16px 4px;padding:.6rem .9rem}
figure.prompt figcaption{font-size:.82rem;color:var(--muted)}
figure.prompt blockquote{margin:.2rem 0;font-style:italic}
figure.prompt blockquote p{margin:.2rem 0}
.tldr{background:var(--yellow-soft);border:2px solid var(--yellow);border-radius:14px;padding:.3rem 1rem;margin:1.2rem 0}
.tldr-label{display:block;font:800 1rem/1 var(--title);margin-top:.7rem}
.tldr ul{padding-left:1.2rem;margin:.4rem 0 .5rem}
aside.note{background:var(--card);border:1px solid var(--line);border-left:5px solid var(--muted);padding:.5rem .9rem;margin:1rem 0;font-size:.95rem;border-radius:0 10px 10px 0}
aside.note.careful{border-left-color:var(--red);background:var(--red-soft)}
aside.note.aside{border-left-color:var(--blue);background:var(--blue-soft)}
aside.note .note-label{display:block;font:700 .74rem/1.2 var(--mono);letter-spacing:.06em;text-transform:uppercase;color:var(--muted)}
aside.note p{margin:.3rem 0}
/* code: small, scrolling inside its box, highlighted at build time (nimib-theme) */
body pre{overflow-x:auto;background:var(--code-bg);border:1px solid var(--line);border-radius:10px;padding:.65rem .75rem;margin:.6rem 0}
body pre > code{display:block;overflow-x:auto;font:13px/1.45 var(--mono);background:transparent;color:var(--ink);padding:0;white-space:pre}
body pre.nb-output{font:12.5px/1.5 var(--mono);background:var(--term);color:var(--term-ink);border:0;white-space:pre-wrap;overflow-wrap:anywhere;overflow-x:auto}
body code, body pre > code, body pre.nb-output{font-variant-ligatures:none}
.hljs-keyword,.hljs-selector-tag{color:var(--kw);font-weight:600}
.hljs-string,.hljs-template-string{color:var(--str)}
.hljs-number,.hljs-literal{color:var(--num)}
.hljs-comment,.hljs-meta{color:var(--com);font-style:italic}
.hljs-type,.hljs-built_in,.hljs-title,.hljs-attr,.hljs-section{color:var(--type)}
.hljs-addition{color:var(--green);background:var(--green-soft)}
.hljs-deletion{color:var(--red);background:var(--red-soft)}
figure.file{margin:.9rem 0}
figure.file figcaption,figure.parrot figcaption{display:flex;justify-content:space-between;gap:.5rem;flex-wrap:wrap;font:600 .75rem/1.3 var(--mono);background:var(--paper-2);border:1px solid var(--line);border-bottom:0;padding:.4rem .6rem;border-radius:8px 8px 0 0}
figure.file pre,figure.parrot pre{margin-top:0;border-radius:0 0 10px 10px}
figure.term{margin:.9rem 0;background:var(--term);border-radius:12px;overflow:hidden}
figure.term figcaption{padding:.45rem .7rem;background:var(--term-2);font:600 .74rem/1 var(--mono);color:var(--term-dim)}
figure.term pre.nb-output{margin:0;border-radius:0;padding:.7rem .8rem}
.term-cmd{color:var(--yellow)}
.term-cmd::before{content:"$ ";color:var(--term-dim)}
/* the parrot: source with the compiler's hints under the lines they point at */
figure.parrot{margin:1rem 0}
.squawks{font-weight:700;color:var(--red)}
.squawks.none{color:var(--green)}
.ln{display:block}
.ln.hit{background:var(--yellow-soft);box-shadow:inset 3px 0 0 var(--yellow)}
.squawk{display:block;font:italic 12px/1.4 var(--mono);color:var(--red);padding:.1rem 0 .3rem 1.2rem;white-space:pre-wrap}
.squawk::before{content:"🦜 ";font-style:normal}
"""

proc useExplainerStyle*(nb: var Nb) =
  ## Replace nimib's default theme (water.css and highlight.js from CDNs) with this page's own
  ## CSS, so the page is self-contained. Code is highlighted at build time.
  var root = ":root{color-scheme:light;"
  for (name, value) in tokens:
    root.add name & ":" & value & ";"
  root.add "}"
  nb.doc.context["stylesheet"] = %(fonts & "<style>" & root & css & "</style>")
  nb.doc.context["highlight"] = %""
  nb.doc.context["highlightJs"] = %""
  nb.doc.context["disableHighlightJs"] = %true
