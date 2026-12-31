## The style module of the narwy page: every colour and CSS rule, from named tokens.
## An arctic night: deep sea ink, ice, the ivory of a tusk, aurora green for answers that agree, coral for ones that don't.
## Fonts: Bricolage Grotesque (headings), Atkinson Hyperlegible (text), JetBrains Mono (code).
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:wght@600;800&family=Atkinson+Hyperlegible:ital,wght@0,400;0,700;1,400&family=JetBrains+Mono:wght@400;600&display=swap" rel="stylesheet">"""

  tokens = {
    "--bg": "#f4f9fb", "--ink": "#0c2a3a", "--muted": "#4d6875", "--line": "#cfe0e7", "--card": "#ffffff",
    "--ice": "#0b6e8a", "--ice-soft": "#ddeff5", "--frost": "#eaf4f8",
    "--bug": "#c8402f", "--bug-soft": "#fde9e5",
    "--ok": "#1b7f5c", "--ok-soft": "#ddf4ea",
    "--gold": "#8a6100", "--gold-soft": "#fbf1d8",
    "--dot": "#b5ccd6",
    # code
    "--code-bg": "#ffffff", "--out-bg": "#eaf4f8",
    "--kw": "#7a3fa8", "--str": "#1b7f5c", "--num": "#a04a12", "--com": "#7d8b99", "--type": "#1f7fc4",
    # the names the review mode (shared/review, tabelline's) reads, from this page's own
    "--surface": "#ffffff", "--shade": "#eaf4f8", "--secondary": "#0b6e8a", "--secondary-soft": "#ddeff5",
    "--primary-text": "#0c2a3a", "--neutral-1": "#eaf4f8",
    "--serif": "\"Bricolage Grotesque\", system-ui, sans-serif",
    "--font": "\"Atkinson Hyperlegible\", system-ui, sans-serif",
    "--mono": "\"JetBrains Mono\", ui-monospace, Menlo, Consolas, monospace"}

  css = """
html{-webkit-text-size-adjust:100%}
body{margin:0 auto;max-width:46rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  color:var(--ink);font:400 16.5px/1.6 var(--font);background:var(--bg);
  border-top:6px solid var(--ink)}
[hidden]{display:none!important}
h1{font:800 2.35rem/1.08 var(--serif);margin:1.2rem 0 .4rem;letter-spacing:-.01em;color:var(--ink)}
h2{font:800 1.55rem/1.25 var(--serif);color:var(--ink);margin:2.8rem 0 .7rem;padding-bottom:.25rem;border-bottom:2px solid var(--ink)}
h3{font:600 1.18rem/1.3 var(--serif);color:var(--ice);margin:1.8rem 0 .3rem}
a{color:var(--ice);text-underline-offset:2px}
code,pre{font-variant-ligatures:none;font-feature-settings:"calt" 0,"liga" 0}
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
figure.fig svg.pele{padding:.4rem;box-sizing:border-box}
figure.fig.hero{margin:.6rem 0 0}
figure.fig.hero svg{border:0;border-radius:14px}
.h-sky{fill:#0c2a3a}.h-sea{fill:#0f4a60}.h-front{fill:#0b3a4d;opacity:.82}
.h-aurora{opacity:.4}.h-aurora.a1{fill:#3fd39a}.h-aurora.a2{fill:#7fb8ff;opacity:.28}
.h-star circle{fill:#fff}.h-ice{fill:#f4fbfd}.h-iceshade{fill:#b9dbe6}
.h-paper{fill:#fffdf4;stroke:#0c2a3a;stroke-width:1.5}.h-head{fill:#f0b83c}.h-cell{fill:#9fc3d0}.h-cell.c1{fill:#7fd0b0}.h-cell.c2{fill:#f0a58f}
.h-body,.h-fin{fill:#8fb7cb}.h-fin{fill:#6e9bb2}.h-belly{fill:#dcebf1}.h-spot circle{fill:#5f8ba2}
.h-tusk{fill:#fff3cf}.h-twist{fill:none;stroke:#c9a75a;stroke-width:1.6}.h-smile{fill:none;stroke:#0c2a3a;stroke-width:1.8;stroke-linecap:round}
.h-pupil{fill:#0c2a3a}.h-eye{fill:#fff}.h-fur{fill:#fffaf0;stroke:#cfdde2;stroke-width:1}.h-snout{fill:#e9e3d4}
.h-hat{fill:#6a4bb0}.h-band{fill:#f0b83c}.h-spark{fill:#f0b83c}
.row{display:flex;flex-wrap:wrap;gap:.35rem;margin:.4rem 0}
.app{background:var(--card);border:1.5px solid var(--ink);border-radius:12px;padding:.7rem .8rem .8rem;margin:1.3rem 0}
.app-title{font:800 1.05rem/1.3 var(--serif);margin:0 0 .3rem}
.app p{margin:.35rem 0;font-size:.92rem}
.app .label{font:700 .8rem/1.4 var(--font);color:var(--muted);margin:.65rem 0 .2rem}
.app button{font:700 13.5px/1.2 var(--font);padding:.5rem .7rem;border-radius:8px;border:1.5px solid var(--ink);background:var(--card);color:var(--ink);cursor:pointer}
.app button.go,.app button[aria-pressed="true"]{background:var(--ink);color:#fff}
.app input[type=range]{width:100%;height:2.2rem;margin:0;accent-color:var(--ice)}
.app pre{margin:.3rem 0}
.app .out{overflow-x:auto;background:var(--frost);border-radius:8px;padding:.2rem .6rem;min-height:2.4rem}
.app .out table{display:table;width:auto;min-width:min(100%,16rem);margin:.2rem 0;font:13px/1.4 var(--mono)}
.app .out th,.app .out td{padding:.22rem .9rem .22rem 0;white-space:nowrap}
.app .out td.null{color:var(--bug);font-style:italic}
.app .out td.bar{min-width:9rem;background:linear-gradient(90deg,#a9dfcb var(--w),transparent var(--w))}
.app .out .none{margin:.3rem 0}
.stamps{display:flex;flex-wrap:wrap;gap:.35rem;margin:.5rem 0 0}
.stamp{font-size:.82rem;padding:.25rem .55rem;border-radius:99px;border:1.5px solid}
.stamp.ok{color:var(--ok);border-color:var(--ok);background:var(--ok-soft)}
.stamp.no{color:var(--bug);border-color:var(--bug);background:var(--bug-soft)}
.two{display:grid;grid-template-columns:repeat(auto-fit,minmax(13rem,1fr));gap:.6rem}
.two>*{min-width:0}
details.fold{border:1px solid var(--line);border-radius:8px;background:var(--card);padding:.4rem .8rem;margin:.8rem 0}
details.fold summary{cursor:pointer;font-weight:700}
@media (pointer:coarse){.app button{min-height:2.4rem}}
"""

proc useArcticStyle*(nb: var Nb) =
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
