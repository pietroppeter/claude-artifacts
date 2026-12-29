## The style module of the loglines-nim page: every colour and CSS rule, from named tokens.
## An almanac: cream paper, night-blue ink, the sky's tints (night, golden hour, seasons) as the
## loglines draw them, and a plum accent for bookmarks and "now". The Tabloid section borrows a
## newspaper masthead. Fonts: Newsreader (headings), IBM Plex Sans (text), IBM Plex Mono, Anton
## (the tabloid headlines), from Google Fonts (the one remote host artifacts allow).
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Newsreader:opsz,wght@6..72,500;6..72,700&family=IBM+Plex+Sans:ital,wght@0,400;0,600;1,400&family=IBM+Plex+Mono:wght@400;600&family=Anton&display=swap" rel="stylesheet">"""

  tokens = {
    "--bg": "#f7f4ec", "--ink": "#1b2233", "--muted": "#5d6475", "--line": "#ddd6c6", "--card": "#ffffff",
    "--night": "#27315c", "--night-soft": "#e7e9f3",
    "--accent": "#9b1c6b", "--accent-soft": "#f7e6f0",
    "--gold": "#9a5b00", "--gold-soft": "#fff1d6",
    # the loglines (read by app/loglines_app.nim)
    "--c-pietro": "#2f5fd0", "--c-claude": "#c8642e", "--c-friend": "#3f8f5a", "--c-session": "#93abe8",
    "--t-night": "rgba(39,49,92,.17)", "--t-golden": "rgba(255,170,50,.30)", "--t-weekend": "rgba(214,54,54,.11)",
    "--t-winter": "rgba(110,150,215,.20)", "--t-spring": "rgba(110,190,110,.20)",
    "--t-summer": "rgba(245,200,60,.26)", "--t-autumn": "rgba(215,120,50,.20)",
    "--window": "rgba(27,34,51,.07)",
    # code
    "--code-bg": "#ffffff", "--out-bg": "#f1ede3",
    "--kw": "#9b1c6b", "--str": "#3f7d4a", "--num": "#9a5b00", "--com": "#878b93", "--type": "#2f5fd0",
    # the names the review mode (shared/review, tabelline's) reads, from this page's own
    "--surface": "#ffffff", "--shade": "#f1ede3", "--secondary": "#9b1c6b", "--secondary-soft": "#f7e6f0",
    "--primary-text": "#27315c", "--neutral-1": "#f1ede3",
    "--serif": "Newsreader, Georgia, serif",
    "--font": "\"IBM Plex Sans\", system-ui, sans-serif",
    "--mono": "\"IBM Plex Mono\", ui-monospace, Menlo, Consolas, monospace",
    "--headline": "Anton, Impact, \"Arial Narrow\", sans-serif"}

  css = """
html{-webkit-text-size-adjust:100%}
body{margin:0 auto;max-width:46rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  color:var(--ink);font:400 16.5px/1.62 var(--font);background:var(--bg)}
[hidden]{display:none!important}
h1{font:700 2.5rem/1.05 var(--serif);margin:1.2rem 0 .4rem;letter-spacing:-.015em;color:var(--night)}
h1 .sun{color:var(--gold);font-size:.8em}
h2{font:700 1.6rem/1.25 var(--serif);color:var(--night);margin:2.8rem 0 .7rem;padding-bottom:.25rem;border-bottom:1px solid var(--night)}
h3{font:700 1.2rem/1.3 var(--serif);color:var(--accent);margin:1.8rem 0 .3rem}
a{color:var(--night);text-underline-offset:2px;text-decoration-color:var(--c-session)}
code,pre{font-variant-ligatures:none}
code{font:13px/1.45 var(--mono);background:var(--night-soft);padding:.05em .3em;border-radius:3px;overflow-wrap:anywhere}
header,footer{font-size:.85rem;color:var(--muted)}
header a,footer a{color:var(--muted)}
header code{background:none;font:inherit;padding:0}
hr{border:0;border-top:1px dashed var(--line)}
blockquote{margin:1rem 0;padding:.2rem 1rem;border-left:3px solid var(--night);background:var(--night-soft)}
table{border-collapse:collapse;width:100%;font-size:.88rem;margin:.8rem 0;display:block;overflow-x:auto}
th,td{border-bottom:1px solid var(--line);padding:.35rem .5rem .35rem 0;text-align:left;vertical-align:top}
th{border-bottom:2px solid var(--ink)}
.tabella{overflow-x:auto;background:var(--card);border:1px solid var(--line);border-radius:4px;padding:.2rem .5rem}
.tabella table{display:table;width:auto;min-width:100%}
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
.tldr{background:var(--card);border:1px solid var(--night);padding:.4rem 1rem;margin:1.2rem 0;border-radius:6px;box-shadow:4px 4px 0 var(--t-golden)}
.tldr-label,.toc-label{display:block;font:600 .76rem/1.4 var(--font);letter-spacing:.09em;text-transform:uppercase;color:var(--accent);margin-top:.4rem}
.tldr ul{padding-left:1.1rem;margin:.4rem 0}
.tldr li{margin:.35rem 0}
.toc{margin:1rem 0;padding:.3rem 1rem;border:1px solid var(--line);background:var(--card);border-radius:6px}
.toc ol{margin:.4rem 0;padding-left:1.3rem}
.toc li{margin:.2rem 0}
.toc ol ol{margin:.1rem 0 .3rem;padding-left:1.1rem;font-size:.92rem}
.toc-up{font:600 .72rem/1.4 var(--font);color:var(--accent);text-decoration:none;margin-left:.4em;white-space:nowrap;vertical-align:middle}
.prompt{margin:1.4rem 0 1.6rem}
.prompt figcaption{font-size:.78rem;color:var(--muted);margin:0 0 .35rem .2rem}
.prompt .prompt-who{font-weight:600;color:var(--ink)}
.prompt blockquote{margin:0;padding:.8rem 1rem;background:var(--night);color:#fff;border:0;border-radius:16px 16px 16px 4px;font-size:.95rem;line-height:1.55;max-width:38rem}
.prompt blockquote p{margin:0}
.prompt blockquote a{color:#fff}
aside.note{background:var(--card);border:1px solid var(--line);border-left-width:5px;padding:.5rem .9rem;margin:1rem 0;font-size:.95rem;border-radius:3px}
aside.note.idea{border-left-color:var(--c-session);background:var(--night-soft)}
aside.note.nim{border-left-color:var(--gold);background:var(--gold-soft)}
aside.note.careful{border-left-color:var(--accent);background:var(--accent-soft)}
aside.note .note-label{display:block;font:600 .74rem/1.4 var(--font);letter-spacing:.09em;text-transform:uppercase;color:var(--muted)}
aside.note p{margin:.3rem 0}
aside.note ul{margin:.3rem 0;padding-left:1.1rem}
figure.file{margin:1rem 0}
figure.file figcaption{font:600 .82rem/1.4 var(--font);color:var(--muted);margin:0 0 .2rem .2rem}
/* the loglines app */
.ll{margin:1.2rem -.4rem;background:var(--card);border:1px solid var(--line);border-radius:8px;padding:.6rem .4rem}
.ll-controls{display:flex;flex-wrap:wrap;gap:.4rem;align-items:center;margin:0 .2rem .5rem}
.ll-controls input{flex:1 1 9rem;min-width:0;font:15px var(--font);padding:.35rem .55rem;border:1px solid var(--line);border-radius:6px;background:var(--bg);color:var(--ink)}
.chip{font:600 13px/1 var(--font);padding:.42rem .6rem;border-radius:99px;border:1.5px solid currentColor;background:var(--card);cursor:pointer}
.chip.off{opacity:.38;text-decoration:line-through}
.chip.plain{color:var(--muted)}
.who-pietro{color:var(--c-pietro)}.who-claude{color:var(--c-claude)}.who-friend{color:var(--c-friend)}
#ll-box{touch-action:none;user-select:none;-webkit-user-select:none}
#ll-box canvas{display:block;border-radius:4px}
.ll-heads{display:grid;grid-template-columns:40fr 20fr 20fr 20fr;gap:5px;font:600 11px/1.3 var(--font);color:var(--muted);margin:0 0 .25rem;text-align:center}
.ll-sum{font-size:.86rem;color:var(--muted);margin:.5rem .2rem 0}
.ll-day{font:700 1.05rem/1.3 var(--serif);color:var(--night);margin:.8rem .2rem .2rem}
.ll-feed{list-style:none;margin:0 .2rem;padding:0;font-size:.86rem;max-height:16rem;overflow-y:auto;border-top:1px solid var(--line)}
.ll-feed li{padding:.22rem 0;border-bottom:1px dotted var(--line);color:var(--ink);overflow-wrap:anywhere}
.ll-feed li time{font:12px var(--mono);color:var(--muted);margin-right:.3rem}
.ll-feed li.who-pietro b{color:var(--c-pietro)}.ll-feed li.who-claude b{color:var(--c-claude)}.ll-feed li.who-friend b{color:var(--c-friend)}
.ll-feed li.bookmark b{color:var(--accent)}
.ll-feed li.more{color:var(--muted);font-style:italic}
.legend{display:flex;flex-wrap:wrap;gap:.3rem .9rem;font-size:.82rem;color:var(--muted);margin:.5rem .2rem 0}
.legend span::before{content:"";display:inline-block;width:.8em;height:.8em;border-radius:2px;margin-right:.3em;vertical-align:-.08em;background:var(--sw)}
@media (pointer:coarse){.tb textarea,.ll-controls input{font-size:16px}}   /* no zoom on focus (iOS) */
/* Tabloid */
figure.tabloid{margin:1.2rem 0;border-top:4px double var(--ink);padding-top:.3rem}
figure.tabloid figcaption{font:400 1.35rem/1.15 var(--headline);text-transform:uppercase;letter-spacing:.01em;color:var(--ink);margin:.2rem 0 .35rem}
figure.tabloid figcaption em{color:var(--accent);font-style:normal}
.masthead{font:400 2.6rem/1 var(--headline);text-transform:uppercase;text-align:center;border-top:3px solid var(--ink);border-bottom:3px solid var(--ink);padding:.3rem 0;margin:1rem 0 .3rem;letter-spacing:.02em}
.masthead-sub{text-align:center;font:600 .74rem/1.4 var(--font);letter-spacing:.12em;text-transform:uppercase;color:var(--muted);margin-bottom:1rem}
.tb{background:var(--card);border:1px solid var(--line);border-radius:8px;padding:.6rem;margin:1rem 0}
.tb textarea{display:block;box-sizing:border-box;width:100%;font:13px/1.45 var(--mono);color:var(--ink);background:var(--bg);border:1px solid var(--line);border-radius:4px;padding:.5rem;resize:vertical}
.tb label{display:block;font:600 .8rem/1.4 var(--font);color:var(--muted);margin:.5rem 0 .2rem}
.tb .row{display:flex;flex-wrap:wrap;gap:.4rem;margin:.5rem 0}
.tb button{font:600 13px/1 var(--font);padding:.5rem .8rem;border-radius:6px;border:1.5px solid var(--ink);background:var(--card);color:var(--ink);cursor:pointer}
.tb button.run{background:var(--ink);color:#fff}
/* read wear: the page's own scrollbar (app/readwear.nim) */
.rw{position:fixed;top:0;right:0;bottom:0;width:9px;z-index:5;background:rgba(247,244,236,.85);border-left:1px solid var(--line);touch-action:none}
.rw i{position:absolute;right:0;display:block}
.rw .rw-code{width:4px;background:var(--c-pietro);opacity:.55}
.rw .rw-out{width:4px;background:var(--line)}
.rw .rw-app{width:9px;background:var(--gold);opacity:.6}
.rw .rw-h2{width:9px;height:2px!important;background:var(--night)}
.rw .rw-wear{left:0;width:4px;background:var(--accent)}
.rw .rw-view{left:0;right:0;width:auto;border:1px solid var(--ink);background:rgba(27,34,51,.06)}
"""

proc useAlmanacStyle*(nb: var Nb) =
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
