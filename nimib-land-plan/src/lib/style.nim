## The style module of the nimib-land plan: every colour and CSS rule, from named tokens.
## A shipyard by the sea (nimib: "nim driven sailing publishing"): white sails, deep-sea ink,
## the teal of the water, a coral buoy for what needs a decision, Nim's crown yellow for Nim.
## Fonts: Fraunces (headings), Source Sans 3 (text), JetBrains Mono (Google Fonts).
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,600;9..144,700&family=Source+Sans+3:ital,wght@0,400;0,600;1,400&family=JetBrains+Mono:wght@400;600&display=swap" rel="stylesheet">"""

  tokens = {
    "--bg": "#ffffff", "--grid": "#e6f3f5", "--grid-major": "#cfe7eb",
    "--ink": "#0b2a3a", "--muted": "#4f6875", "--line": "#cddfe4", "--card": "#ffffff",
    "--blue": "#0f6f7e", "--blue-hi": "#2aa3b3", "--blue-soft": "#e3f4f6",
    "--orange": "#c23d22", "--orange-hi": "#ff6a4a", "--orange-soft": "#ffece7",
    "--green": "#1d7a4a", "--green-hi": "#4bb37a", "--green-soft": "#e2f5ea",
    "--red": "#b3261e", "--red-hi": "#e0655e", "--red-soft": "#fdeceb",
    "--violet": "#5a3fa0", "--violet-hi": "#9a83d8", "--violet-soft": "#efeafb",
    "--crown": "#e0a800", "--crown-soft": "#fff6d6", "--sea": "#0b2a3a",
    "--code-bg": "#ffffff", "--out-bg": "#f2f8f9",
    "--kw": "#0f6f7e", "--str": "#1d7a4a", "--num": "#c23d22", "--com": "#7d8a99", "--type": "#5a3fa0",
    # the names the review mode (shared/review, tabelline's) reads, from this page's own
    "--surface": "#ffffff", "--shade": "#f2f8f9", "--secondary": "#ff6a4a", "--secondary-soft": "#ffece7",
    "--primary-text": "#0f6f7e", "--neutral-1": "#f2f8f9",
    "--serif": "Fraunces, Georgia, serif",
    "--font": "\"Source Sans 3\", system-ui, sans-serif",
    "--mono": "\"JetBrains Mono\", ui-monospace, Menlo, Consolas, monospace"}

  css = """
html{-webkit-text-size-adjust:100%}
body{margin:0 auto;max-width:46rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  color:var(--ink);font:400 17px/1.6 var(--font);background:var(--bg)}
html{background:var(--bg)}
[hidden]{display:none!important}
h1{font:700 2.5rem/1.08 var(--serif);color:var(--ink);margin:1.2rem 0 .4rem;letter-spacing:-.01em}
h1 .land{color:var(--blue)}
h2{font:600 1.55rem/1.25 var(--serif);color:var(--ink);margin:2.8rem 0 .7rem;padding-bottom:.35rem;
  border-bottom:3px solid var(--ink);box-shadow:0 4px 0 -1px var(--blue-hi)}
h3{font:600 1.18rem/1.3 var(--serif);color:var(--blue);margin:1.8rem 0 .3rem}
a{color:var(--blue);text-underline-offset:2px}
code,pre{font-variant-ligatures:none}
code{font:13px/1.45 var(--mono);background:var(--blue-soft);padding:.05em .3em;border-radius:3px;overflow-wrap:anywhere}
header,footer{font-size:.85rem;color:var(--muted)}
header a,footer a{color:var(--muted)}
header code{background:none;font:inherit;padding:0}
hr{border:0;border-top:1px dashed var(--line)}
blockquote{margin:1rem 0;padding:.2rem 1rem;border-left:4px solid var(--blue-hi);background:var(--blue-soft)}
table{border-collapse:collapse;width:100%;font-size:.88rem;margin:.8rem 0;display:block;overflow-x:auto}
th,td{border-bottom:1px solid var(--line);padding:.35rem .5rem .35rem 0;text-align:left;vertical-align:top}
th{border-bottom:2px solid var(--ink)}
td code,th code{font-size:12px}
.tabella{overflow-x:auto;background:var(--card);border:1px solid var(--line);border-radius:4px;padding:.2rem .5rem;box-shadow:3px 3px 0 var(--grid)}
.tabella table{display:table;width:auto;min-width:100%}
.tabella td,.tabella th{min-width:4.5rem}
.tabella td:first-child{min-width:7rem}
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
.tldr{background:var(--card);border:2px solid var(--ink);padding:.4rem 1rem;margin:1.2rem 0;border-radius:3px;box-shadow:6px 6px 0 var(--blue-soft)}
.tldr-label,.toc-label{display:block;font:600 .78rem/1.4 var(--font);letter-spacing:.08em;text-transform:uppercase;color:var(--orange);margin-top:.4rem}
.tldr ul{padding-left:1.1rem;margin:.4rem 0}
.tldr li{margin:.35rem 0}
.toc{margin:1rem 0;padding:.3rem 1rem;border:1px solid var(--line);background:var(--card);border-radius:3px}
.toc ol{margin:.4rem 0;padding-left:1.3rem}
.toc li{margin:.2rem 0}
.toc ol ol{margin:.1rem 0 .3rem;padding-left:1.1rem;font-size:.92rem}
.toc-up{font:600 .72rem/1.4 var(--font);color:var(--orange);text-decoration:none;margin-left:.4em;white-space:nowrap;vertical-align:middle}
.prompt{margin:1.4rem 0 1.6rem}
.prompt figcaption{font-size:.78rem;color:var(--muted);margin:0 0 .35rem .2rem}
.prompt .prompt-who{font-weight:600;color:var(--ink)}
.prompt blockquote{margin:0;padding:.8rem 1rem;background:var(--blue);color:#fff;border:0;border-radius:16px 16px 16px 4px;font-size:.95rem;line-height:1.55;max-width:38rem}
.prompt blockquote p{margin:0}
aside.note{background:var(--card);border:1px solid var(--line);border-left-width:6px;padding:.5rem .9rem;margin:1rem 0;font-size:.95rem;border-radius:2px}
aside.note.idea{border-color:var(--green-hi);background:var(--green-soft)}
aside.note.rock{border-color:var(--red-hi);background:var(--red-soft)}
aside.note.nim{border-color:var(--orange-hi);background:var(--orange-soft)}
aside.note.careful{border-color:var(--violet-hi);background:var(--violet-soft)}
aside.note .note-label{display:block;font:600 .76rem/1.4 var(--font);letter-spacing:.08em;text-transform:uppercase;color:var(--muted)}
aside.note p{margin:.3rem 0}
aside.note ul{margin:.3rem 0;padding-left:1.1rem}
figure.file{margin:1rem 0}
figure.file figcaption{font:600 .82rem/1.4 var(--font);color:var(--muted);margin:0 0 .2rem .2rem}
/* the proposed repositories */
.repos{display:grid;grid-template-columns:1fr;gap:.7rem;margin:1rem 0}
@media (min-width:600px){.repos{grid-template-columns:1fr 1fr}}
.repo{background:var(--card);border:1px solid var(--line);border-top:8px solid var(--line);border-radius:3px;padding:.5rem .8rem .7rem}
.repo.land{border-top-color:var(--blue-hi)}
.repo.home{border-top-color:var(--crown)}
.repo.decide{border-top-color:var(--orange-hi)}
.repo.away{border-top-color:var(--violet-hi)}
.repo-tag{float:right;font:600 .72rem/1.6 var(--font);color:var(--muted)}
/* the sea band at the top: the drawing of nbHero (blocks.nim), from src/hero.svg */
.hero{margin:0 -1rem 1rem;background:var(--sea);color:#fff;padding:1rem 1rem .2rem;border-radius:0 0 6px 6px}
.hero svg{display:block;width:100%;height:auto}
.hero p{margin:.3rem 0 .6rem;font-size:.9rem;color:#cfe7eb}
/* phases */
.phases{list-style:none;padding:0;margin:1rem 0;display:grid;gap:.6rem}
.phase{display:grid;grid-template-columns:2.6rem minmax(0,1fr);gap:.2rem .8rem;background:var(--card);border:1px solid var(--line);border-radius:4px;padding:.6rem .8rem}
.phase-n{grid-row:span 3;font:700 1.8rem/1 var(--serif);color:var(--blue);text-align:center;padding-top:.2rem}
.phase-title{font:600 1.05rem/1.3 var(--font)}
.phase-goal{font-size:.92rem}
.phase-mile{font-size:.85rem;color:var(--muted)}
.phase-mile b{color:var(--orange)}
.repo-name{display:block;font:600 1.05rem/1.3 var(--mono);color:var(--ink)}
.repo-size{display:block;font-size:.8rem;color:var(--muted)}
.repo-what{display:block;font-size:.9rem;margin-top:.3rem}
/* bars */
figure.bars{margin:1.2rem 0;background:var(--card);border:1px solid var(--line);border-radius:3px;padding:.6rem .8rem}
figure.bars figcaption{font:600 .9rem/1.4 var(--font);margin-bottom:.5rem}
.bar-row{display:grid;grid-template-columns:7.5rem minmax(0,1fr) 3rem;align-items:center;gap:.5rem;margin:.3rem 0;font-size:.85rem}
.bar-label{font-family:var(--mono);font-size:.8rem;overflow-wrap:anywhere}
.bar-track{display:flex;height:.9rem;background:var(--out-bg);border-radius:2px;overflow:hidden}
.bar{display:block;height:100%}
.bar.port{background:var(--blue-hi)}
.bar.wrap{background:var(--green-hi)}
.bar-num{text-align:right;font-family:var(--mono);font-size:.8rem;color:var(--muted)}
.legend{display:flex;flex-wrap:wrap;gap:.3rem 1rem;font-size:.8rem;color:var(--muted);margin-top:.5rem}
.legend span::before{content:"";display:inline-block;width:.8rem;height:.8rem;border-radius:2px;margin-right:.3rem;vertical-align:-1px}
.legend .port::before{background:var(--blue-hi)}
.legend .wrap::before{background:var(--green-hi)}
"""

proc useLabStyle*(nb: var Nb) =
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
