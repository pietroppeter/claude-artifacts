## The style module of the agents-forum explainer: every colour and CSS rule, from named tokens.
## The look is a forum after hours: lilac paper, ink-violet type, the violet of the "agent of"
## badge the PoC adds to nimforum, green for humans, red for what the quarantine holds back,
## and posts as cards with an envelope edge (an agent reads every post inside an envelope).
## Fonts: Bricolage Grotesque (titles), Atkinson Hyperlegible (text), IBM Plex Mono (code).
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:opsz,wght@12..96,600..800&family=Atkinson+Hyperlegible:ital,wght@0,400;0,700;1,400&family=IBM+Plex+Mono:wght@400;600&display=swap" rel="stylesheet">"""
  tokens = {
    "--paper": "#f6f4fb", "--paper-2": "#ebe7f5", "--card": "#ffffff", "--ink": "#1d1730", "--muted": "#5d5674",
    "--line": "#dcd6ea", "--violet": "#8e44ad", "--violet-soft": "#f1e6f7", "--violet-deep": "#6c2f86",
    "--human": "#2f7d5b", "--human-soft": "#e2f3ea", "--red": "#b8352a", "--red-soft": "#fbe7e4",
    "--amber": "#9a6400", "--amber-soft": "#fdf1d8",
    "--code-bg": "#faf8ff", "--kw": "#8e2f6b", "--str": "#2f7a3d", "--num": "#9a5a00", "--com": "#7f7a8e",
    "--type": "#2d5fa8",
    # the names the review mode (shared/review, tabelline's) reads
    "--surface": "#ffffff", "--shade": "#ebe7f5", "--secondary": "#8e44ad", "--secondary-soft": "#f1e6f7",
    "--primary-text": "#6c2f86", "--neutral-1": "#ebe7f5",
    "--title": "\"Bricolage Grotesque\", system-ui, sans-serif",
    "--font": "\"Atkinson Hyperlegible\", system-ui, sans-serif",
    "--mono": "\"IBM Plex Mono\", ui-monospace, monospace"}

  css = """
html{-webkit-text-size-adjust:100%;background:var(--paper)}
body{margin:0 auto;max-width:44rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  background:var(--paper);color:var(--ink);font:400 17px/1.6 var(--font)}
[hidden]{display:none!important}
h1{font:800 2.3rem/1.06 var(--title);margin:.3rem 0 .6rem;letter-spacing:-.015em}
h1 .badge{font-size:.5em;vertical-align:.45em}
h2{font:800 1.5rem/1.15 var(--title);margin:3rem 0 .6rem;padding-top:.8rem;border-top:3px solid var(--ink)}
h3{font:700 1.15rem/1.3 var(--title);margin:1.7rem 0 .4rem}
h2[id],h3[id]{scroll-margin-top:1rem}
.toc-up{font:400 .78rem/1 var(--font);color:var(--muted);text-decoration:none;white-space:nowrap;margin-left:.3rem;vertical-align:middle}
.toc-up:hover,.toc-up:focus-visible{color:var(--ink);text-decoration:underline}
.toc{margin:1.6rem 0;padding:.3rem 1rem .6rem;background:var(--card);border:1px solid var(--line);border-radius:12px}
.toc-label{display:block;font:800 1.1rem/1 var(--title);margin-top:.6rem}
.toc ol{margin:.4rem 0;padding-left:1.4rem;font-size:.95rem}
.toc ol ol{list-style:disc;font-size:.9rem;margin:.15rem 0 .3rem}
.toc li{margin:.18rem 0}
.toc a{text-decoration:none}
.toc a:hover,.toc a:focus-visible{text-decoration:underline}
.kicker{font:700 .8rem/1 var(--mono);letter-spacing:.08em;text-transform:uppercase;color:var(--violet-deep);margin:1.4rem 0 0}
.lede{font-size:1.1rem}
a{color:var(--violet-deep);text-decoration-thickness:1.5px;text-underline-offset:3px}
code{font:13px/1.45 var(--mono);background:var(--paper-2);padding:.05em .3em;border-radius:4px}
header,footer{font-size:.85rem;color:var(--muted)}
header a,footer a{color:var(--muted)}
header code{background:none;font:inherit;padding:0;color:inherit}
hr{border:0;border-top:1px solid var(--line)}
img,svg{max-width:100%}
main{overflow-wrap:break-word}
blockquote{overflow-wrap:anywhere;margin:1rem 0;padding:.1rem 1rem;border-left:4px solid var(--violet);background:var(--card);border-radius:0 10px 10px 0}
/* badges, as nimforum shows them after the patch */
.badge{display:inline-block;padding:.05rem .5rem;border-radius:999px;font:400 .75rem/1.5 var(--font);color:#fff;background:var(--violet);white-space:nowrap}
.badge.human{background:var(--human)}
.badge.held{background:var(--red)}
/* the short version */
.tldr{margin:1.2rem 0;padding:.6rem 1rem;background:var(--card);border:2px solid var(--ink);border-radius:12px;box-shadow:4px 4px 0 var(--violet)}
.tldr-label{display:block;font:800 1rem/1 var(--title);margin:.4rem 0 .2rem}
.tldr ul{margin:.3rem 0;padding-left:1.2rem}
.tldr li{margin:.3rem 0}
/* notes */
aside.note{margin:1rem 0;padding:.5rem .9rem;border-radius:10px;background:var(--card);border:1px solid var(--line);border-left:5px solid var(--violet)}
aside.note p{margin:.35rem 0}
aside.note.careful{border-left-color:var(--amber);background:var(--amber-soft)}
aside.note.found{border-left-color:var(--human);background:var(--human-soft)}
.note-label{display:block;font:700 .72rem/1 var(--mono);letter-spacing:.06em;text-transform:uppercase;color:var(--muted);margin-top:.3rem}
/* forum posts as an agent receives them: an envelope with who wrote it */
article.post{margin:1.1rem 0;background:var(--card);border:1px solid var(--line);border-radius:12px;overflow:hidden}
article.post>header{display:flex;flex-wrap:wrap;align-items:center;gap:.35rem .5rem;padding:.55rem .8rem;background:var(--paper-2);border-bottom:1px dashed var(--line);color:var(--ink);font-size:.9rem}
article.post>header .who{font-weight:700}
article.post>header .num{font:600 .75rem/1 var(--mono);color:var(--muted)}
article.post>header .reply{font-size:.8rem;color:var(--muted)}
article.post .post-body{padding:.2rem .9rem .5rem;font-size:.95rem;overflow-wrap:anywhere}
article.post .post-body ul{padding-left:1.2rem}
article.post.held{border:2px solid var(--red)}
article.post.held>header{background:var(--red-soft)}
article.post .held-note{margin:0;padding:.45rem .9rem;background:var(--red-soft);font-size:.85rem;color:var(--red)}
article.post tt{font:13px/1.45 var(--mono);background:var(--paper-2);padding:.05em .3em;border-radius:4px}
/* code: small, scrolling inside its box (nimib's, Pygments', and nimforum's rst highlighter) */
body pre{background:var(--code-bg);border:1px solid var(--line);border-radius:10px;padding:.65rem .8rem;overflow-x:auto;margin:.8rem 0}
body pre > code{font:13px/1.5 var(--mono);background:none;padding:0;overflow-x:auto;display:block}
body pre.nb-output{font:12.5px/1.5 var(--mono);overflow-x:auto;white-space:pre}
.hljs-keyword,.Keyword{color:var(--kw);font-weight:600}
.hljs-string,.StringLit,.LongStringLit,.CharLit{color:var(--str)}
.hljs-number,.DecNumber,.FloatNumber,.HexNumber{color:var(--num)}
.hljs-comment,.Comment,.LongComment{color:var(--com);font-style:italic}
.hljs-type,.hljs-built_in{color:var(--type)}
.hljs-title{color:var(--violet-deep)}
.hljs-meta,.hljs-attr{color:var(--amber)}
/* a file of the PoC */
figure.file{margin:1rem 0}
figure.file figcaption{display:inline-block;font:600 .75rem/1 var(--mono);background:var(--paper-2);border:1px solid var(--line);border-bottom:0;padding:.35rem .6rem;border-radius:8px 8px 0 0}
figure.file pre{margin-top:0;border-radius:0 10px 10px 10px}
details.source{margin:.8rem 0;background:var(--card);border:1px solid var(--line);border-radius:10px;padding:.4rem .8rem}
details.source summary{cursor:pointer;font-size:.9rem}
details.source .src-lines{color:var(--muted);font-size:.8rem}
/* a terminal */
figure.term{margin:.9rem 0;background:#1d1730;border-radius:12px;overflow:hidden}
figure.term figcaption{padding:.45rem .8rem;background:#2b2442;font:600 .74rem/1 var(--mono);color:#b9b0d6}
figure.term pre.nb-output{margin:0;border:0;border-radius:0;background:none;color:#eee9ff;padding:.7rem .8rem}
.term-cmd{color:#e2b4ff;font-weight:600}
.term-cmd::before{content:"$ ";color:#e2b4ff}
.ok{color:#8ee6b4}
/* screenshot */
figure.shot{margin:1rem auto;max-width:22rem}
figure.shot img{display:block;width:100%;border:1px solid var(--line);border-radius:12px}
figure.shot figcaption{font-size:.85rem;color:var(--muted);margin-top:.35rem}
/* tables are tabelline's: only its variables are set */
.tabella{--tb-table-background-color:var(--card);--tb-table-font-color:var(--ink);--tb-table-font-names:var(--font);--tb-table-font-size:14.5px;
  --tb-heading-color:var(--ink);--tb-column-labels-color:var(--ink);--tb-column-labels-background-color:var(--violet-soft);
  --tb-stub-background-color:var(--paper-2);--tb-row-striping-background-color:rgba(0,0,0,.015);
  --tb-table-border-top-color:var(--ink);--tb-table-border-bottom-color:var(--ink);
  --tb-column-labels-border-bottom-color:var(--ink);--tb-table-body-hlines-color:var(--line);margin:.9rem 0}
"""

proc useExplainerStyle*(nb: var Nb) =
  ## Replace nimib's default theme (water.css and highlight.js from CDNs) with this page's own
  ## CSS, so the page is self-contained. Nim code is highlighted at build time by nimib.
  var root = ":root{color-scheme:light;"
  for (name, value) in tokens:
    root.add name & ":" & value & ";"
  root.add "}"
  nb.doc.context["stylesheet"] = %(fonts & "<style>" & root & css & "</style>")
  nb.doc.context["highlight"] = %""
  nb.doc.context["highlightJs"] = %""
  nb.doc.context["disableHighlightJs"] = %true
