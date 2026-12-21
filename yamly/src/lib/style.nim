## The style module of the yamly page: every colour and CSS rule, from named tokens.
## Candy: a cream background with sprinkles, bubblegum pink, mint, lemon, lilac and sky,
## striped like a candy cane under each heading, round corners everywhere.
## Fonts: Fredoka (headings), Nunito (text), JetBrains Mono (Google Fonts, the one remote
## host artifacts allow).
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Fredoka:wght@500;600;700&family=Nunito:ital,wght@0,400;0,700;1,400&family=JetBrains+Mono:wght@400;600&display=swap" rel="stylesheet">"""

  tokens = {
    "--bg": "#fff7fb", "--ink": "#3b2340", "--muted": "#7a6680", "--line": "#f1d3e2", "--card": "#ffffff",
    "--pink": "#e0307f", "--pink-hi": "#ff6fae", "--pink-soft": "#ffe3f0",
    "--mint": "#0f8a64", "--mint-hi": "#3fd6a5", "--mint-soft": "#daf6ec",
    "--lemon": "#8a6500", "--lemon-hi": "#ffd84d", "--lemon-soft": "#fff4c7",
    "--lilac": "#6a3fd0", "--lilac-hi": "#a98bff", "--lilac-soft": "#eee6ff",
    "--sky": "#16739f", "--sky-hi": "#5ec8f2", "--sky-soft": "#ddf2fc",
    "--code-bg": "#ffffff", "--out-bg": "#fdf0f6",
    "--kw": "#c0266d", "--str": "#0f8a64", "--num": "#6a3fd0", "--com": "#9a8aa0", "--type": "#16739f",
    # the names the review mode (shared/review, tabelline's) reads, from this page's own
    "--surface": "#ffffff", "--shade": "#fdf0f6", "--secondary": "#ff9cc8", "--secondary-soft": "#ffe3f0",
    "--primary-text": "#c0266d", "--neutral-1": "#fdf0f6",
    "--round": "Fredoka, \"Baloo 2\", system-ui, sans-serif",
    "--font": "Nunito, system-ui, sans-serif",
    "--mono": "\"JetBrains Mono\", ui-monospace, Menlo, Consolas, monospace"}

  css = """
html{-webkit-text-size-adjust:100%}
body{margin:0 auto;max-width:44rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  color:var(--ink);font:400 17px/1.62 var(--font);background-color:var(--bg);
  background-image:radial-gradient(circle at 12px 14px,var(--pink-soft) 3px,transparent 4px),
    radial-gradient(circle at 46px 40px,var(--mint-soft) 3px,transparent 4px),
    radial-gradient(circle at 30px 70px,var(--lemon-soft) 3px,transparent 4px),
    radial-gradient(circle at 70px 18px,var(--sky-soft) 3px,transparent 4px);
  background-size:84px 84px;background-attachment:local}
[hidden]{display:none!important}
h1{font:700 2.4rem/1.1 var(--round);color:var(--pink);margin:1.2rem 0 .4rem;letter-spacing:-.01em}
h1 em{font-style:normal;color:var(--lilac)}
h2{font:600 1.6rem/1.25 var(--round);color:var(--ink);margin:2.8rem 0 .7rem;padding-bottom:.45rem;
  background:repeating-linear-gradient(-45deg,var(--pink-hi) 0 7px,#fff 7px 14px) bottom/100% 6px no-repeat}
h3{font:600 1.2rem/1.3 var(--round);color:var(--lilac);margin:1.8rem 0 .3rem}
a{color:var(--pink);text-underline-offset:2px}
strong{color:var(--ink)}
code,pre{font-variant-ligatures:none}
code{font:13px/1.45 var(--mono);background:var(--pink-soft);padding:.05em .3em;border-radius:5px;overflow-wrap:anywhere}
header,footer{font-size:.85rem;color:var(--muted)}
header a,footer a{color:var(--muted)}
header code{background:none;font:inherit;padding:0}
hr{border:0;border-top:2px dotted var(--line)}
blockquote{margin:1rem 0;padding:.2rem 1rem;border-left:5px solid var(--pink-hi);background:var(--pink-soft);border-radius:0 14px 14px 0}
table{border-collapse:collapse;width:100%;font-size:.88rem;margin:.8rem 0;display:block;overflow-x:auto}
th,td{border-bottom:1px solid var(--line);padding:.35rem .5rem .35rem 0;text-align:left;vertical-align:top}
th{border-bottom:2px solid var(--ink)}
td code,th code{font-size:12px}
.tabella{overflow-x:auto;background:var(--card);border-radius:14px;padding:.2rem .5rem;border:2px solid var(--line)}
.tabella table{display:table;width:auto;min-width:100%}
.tabella td,.tabella th{min-width:7rem}
.tabella td:nth-child(n+2){min-width:9rem}
/* code: small, scrolling inside its box, highlighted at build time (nimib-theme) */
body pre{overflow-x:auto;background:var(--code-bg);border:2px solid var(--line);border-radius:12px;padding:.6rem .75rem;margin:.6rem 0}
body pre > code{display:block;overflow-x:auto;font:13px/1.45 var(--mono);background:transparent;padding:0;white-space:pre;overflow-wrap:normal}
body pre.nb-output,body pre.out{font:12.5px/1.45 var(--mono);background:var(--out-bg);color:var(--ink);white-space:pre;overflow-x:auto;border-style:dashed}
.hljs-keyword,.hljs-selector-tag{color:var(--kw);font-weight:600}
.hljs-string,.hljs-template-string{color:var(--str)}
.hljs-number,.hljs-literal{color:var(--num)}
.hljs-comment,.hljs-meta{color:var(--com);font-style:italic}
.hljs-type,.hljs-built_in,.hljs-title,.hljs-attr{color:var(--type)}
/* blocks (blocks.nim) */
.lede{font-size:1.12rem;color:var(--muted);margin:.2rem 0 1rem}
.tldr{background:var(--card);border:2px solid var(--pink-hi);padding:.4rem 1rem;margin:1.2rem 0;border-radius:18px;
  box-shadow:6px 6px 0 var(--pink-soft)}
.tldr-label,.toc-label,.checklist-title{display:block;font:600 .8rem/1.4 var(--round);letter-spacing:.06em;text-transform:uppercase;color:var(--pink);margin-top:.4rem}
.tldr ul{padding-left:1.1rem;margin:.4rem 0}
.tldr li{margin:.35rem 0}
.toc{margin:1rem 0;padding:.3rem 1rem;border:2px solid var(--line);background:var(--card);border-radius:16px}
.toc ol{margin:.4rem 0;padding-left:1.3rem}
.toc li{margin:.2rem 0}
.toc ol ol{margin:.1rem 0 .3rem;padding-left:1.1rem;font-size:.92rem}
.toc-up{font:600 .72rem/1.4 var(--round);color:var(--pink);text-decoration:none;margin-left:.4em;white-space:nowrap;vertical-align:middle}
.prompt{margin:1.4rem 0 1.6rem}
.prompt figcaption{font-size:.78rem;color:var(--muted);margin:0 0 .35rem .2rem}
.prompt .prompt-who{font-weight:700;color:var(--ink)}
.prompt blockquote{margin:0;padding:.8rem 1rem;background:var(--lilac);color:#fff;border:0;border-radius:20px 20px 20px 4px;font-size:.96rem;line-height:1.55;max-width:38rem}
.prompt blockquote p{margin:0}
aside.note{background:var(--card);border:2px solid var(--line);border-left-width:8px;padding:.5rem .9rem;margin:1rem 0;font-size:.95rem;border-radius:6px 16px 16px 6px}
aside.note.idea{border-color:var(--mint-hi);background:var(--mint-soft)}
aside.note.sour{border-color:var(--lemon-hi);background:var(--lemon-soft)}
aside.note.nim{border-color:var(--lilac-hi);background:var(--lilac-soft)}
aside.note.careful{border-color:var(--sky-hi);background:var(--sky-soft)}
aside.note .note-label{display:block;font:600 .78rem/1.4 var(--round);letter-spacing:.06em;text-transform:uppercase;color:var(--muted)}
aside.note p{margin:.3rem 0}
aside.note ul{margin:.3rem 0;padding-left:1.1rem}
details.fold{margin:.8rem 0;border:2px solid var(--line);border-radius:14px;background:var(--card);padding:.3rem .8rem}
details.fold summary{cursor:pointer;font:600 .98rem/1.5 var(--round)}
figure.yamldoc{margin:1rem 0}
figure.yamldoc figcaption{font:600 .85rem/1.4 var(--round);color:var(--muted);margin:0 0 .2rem .3rem}
figure.yamldoc pre{border-color:var(--mint-hi);background:#fbfffd}
/* the shelf: one jar per library */
.shelf{display:grid;grid-template-columns:1fr;gap:.8rem;margin:1rem 0}
@media (min-width:600px){.shelf{grid-template-columns:1fr 1fr}}
.jar{background:var(--card);border:2px solid var(--line);border-top:12px solid var(--line);border-radius:10px 10px 22px 22px;padding:.55rem .8rem .7rem}
.jar.us{border-top-color:var(--pink-hi);background:var(--pink-soft)}
.jar.full{border-top-color:var(--sky-hi)}
.jar.subset{border-top-color:var(--mint-hi)}
.jar.wrap{border-top-color:var(--lemon-hi)}
.jar.other{border-top-color:var(--lilac-hi)}
.jar.gone{border-top-color:#ddd;opacity:.75}
.jar-name{display:block;font:600 1.1rem/1.3 var(--round);color:var(--ink);text-decoration:none}
.jar-by{display:block;font-size:.8rem;color:var(--muted)}
.jar-what{display:block;font-size:.9rem;margin-top:.3rem}
.legend{display:flex;flex-wrap:wrap;gap:.4rem .9rem;font-size:.82rem;color:var(--muted);margin:.2rem 0 .6rem}
.legend span::before{content:"";display:inline-block;width:.8rem;height:.8rem;border-radius:3px;margin-right:.3rem;vertical-align:-1px}
.legend .us::before{background:var(--pink-hi)}.legend .full::before{background:var(--sky-hi)}
.legend .subset::before{background:var(--mint-hi)}.legend .wrap::before{background:var(--lemon-hi)}
.legend .other::before{background:var(--lilac-hi)}.legend .gone::before{background:#ddd}
/* checklists */
.checklist{background:var(--card);border:2px solid var(--line);border-radius:16px;padding:.3rem 1rem .5rem;margin:1rem 0}
.checklist ul{list-style:none;padding:0;margin:.3rem 0}
.checklist li{position:relative;padding-left:1.7rem;margin:.35rem 0}
.checklist li::before{position:absolute;left:0;top:0}
.checklist li.done::before{content:"🍬"}
.checklist li.todo::before{content:"○";color:var(--pink);font-weight:700;left:.2rem}
"""

proc useCandyStyle*(nb: var Nb) =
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
