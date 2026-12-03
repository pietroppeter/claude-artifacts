## The style module of the phone code editing article: every colour and CSS rule, from named tokens.
## The look of a phone keyboard at night and day: warm paper, graphite ink, the system's selection
## blue for "select mode" and a caret amber for "insert mode"; keys drawn as keycaps.
## System fonts only, so the page loads nothing remote.
import std/json
import nimib

const
  tokens = {
    "--paper": "#f6f5f0", "--ink": "#17191f", "--muted": "#5d616c", "--line": "#d9d7cf",
    "--card": "#ffffff", "--sel": "#1f63e0", "--sel-soft": "#dbe6fb", "--caret": "#c96f00", "--caret-soft": "#fbecd6",
    "--err": "#b42318", "--err-soft": "#fbe4e1", "--ok": "#2f7d43", "--ok-soft": "#e0f1e4",
    "--key": "#ffffff", "--key-edge": "#b9bcc4", "--board": "#d3d6dc", "--phone": "#22252c",
    "--code-bg": "#ffffff", "--out-bg": "#f0efe9",
    "--kw": "#8a1f5c", "--str": "#2d6e3a", "--num": "#9a5300", "--com": "#8a857b", "--type": "#1f5f8a",
    # the names the review mode (shared/review, tabelline's) reads, from this page's own
    "--surface": "#ffffff", "--shade": "#ecebe5", "--secondary": "#7ea3ee", "--secondary-soft": "#dbe6fb",
    "--primary-text": "#1a4fb5", "--neutral-1": "#ecebe5",
    "--font": "system-ui, -apple-system, \"Segoe UI\", Roboto, sans-serif",
    "--round": "ui-rounded, \"SF Pro Rounded\", system-ui, -apple-system, sans-serif",
    "--mono": "ui-monospace, \"SF Mono\", Menlo, Consolas, monospace"}

  css = """
html{-webkit-text-size-adjust:100%}
body{margin:0 auto;max-width:44rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  background:var(--paper);color:var(--ink);font:400 17px/1.6 var(--font)}
[hidden]{display:none!important}
h1{font:800 2rem/1.15 var(--round);margin:1.2rem 0 .4rem;letter-spacing:-.015em}
h1 .caret{display:inline-block;width:3px;height:.95em;background:var(--caret);margin-left:4px;vertical-align:-.08em;animation:blink 1.1s steps(1) infinite}
@keyframes blink{50%{opacity:0}}
@media (prefers-reduced-motion:reduce){h1 .caret{animation:none}}
h2{font:800 1.4rem/1.25 var(--round);margin:2.6rem 0 .6rem;padding-top:.7rem;border-top:2px solid var(--ink)}
h2::before{content:"";display:inline-block;width:.5em;height:.9em;margin-right:.45em;border-radius:2px;background:var(--sel-soft);border-left:3px solid var(--sel);vertical-align:-.1em}
h3{font:700 1.12rem/1.3 var(--round);margin:1.8rem 0 .4rem}
h4{margin:.2rem 0 .4rem;font:700 1rem/1.3 var(--round)}
a{color:var(--ink);text-decoration-color:var(--sel);text-underline-offset:2px}
code{font:13px/1.45 var(--mono);background:var(--sel-soft);padding:0 .25em;border-radius:3px}
kbd{display:inline-block;font:600 12.5px/1.5 var(--mono);background:var(--key);color:var(--ink);border:1px solid var(--key-edge);
  border-bottom-width:2px;border-radius:5px;padding:0 .4em;min-width:1.2em;text-align:center}
header,footer{font-size:.85rem;color:var(--muted)}
header a,footer a{color:var(--muted)}
header code{background:none;font:inherit;padding:0}
hr{border:0;border-top:1px solid var(--line)}
blockquote{margin:1rem 0;padding:.2rem 1rem;border-left:4px solid var(--caret);background:var(--caret-soft)}
table{border-collapse:collapse;width:100%;font-size:.88rem;margin:.8rem 0;display:block;overflow-x:auto}
th,td{border-bottom:1px solid var(--line);padding:.35rem .5rem .35rem 0;text-align:left;vertical-align:top}
th{border-bottom:2px solid var(--ink)}
td code,th code{font-size:12px}
.tabella{overflow-x:auto}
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
.lede{font-size:1.12rem;color:var(--muted);margin:.2rem 0 1rem}
.tldr{background:var(--card);border:1px solid var(--line);border-left:6px solid var(--sel);padding:.4rem 1rem;margin:1rem 0;border-radius:0 8px 8px 0}
.tldr-label,.toc-label{display:block;font-weight:700;font-size:.78rem;letter-spacing:.06em;text-transform:uppercase;color:var(--muted);margin-top:.4rem}
.tldr ul{padding-left:1.1rem;margin:.4rem 0}
.tldr li{margin:.3rem 0}
.toc{margin:1rem 0;padding:.3rem 1rem;border:1px solid var(--line);background:var(--card);border-radius:8px}
.toc ol{margin:.4rem 0;padding-left:1.3rem}
.toc li{margin:.2rem 0}
h2 .ch-sub{display:block;font:400 .85rem/1.4 var(--font);color:var(--muted);margin-top:.2rem}
h2 .ch-top{display:inline-block;font:600 .78rem/1.4 var(--font);color:var(--sel);text-decoration:none;margin-top:.2rem}
h3 .sec-top{font:600 .8rem var(--font);color:var(--sel);text-decoration:none;margin-left:.5em}
.prompt{margin:1.4rem 0 1.6rem}
.prompt figcaption{font-size:.78rem;color:var(--muted);margin:0 0 .35rem .2rem}
.prompt .prompt-who{font-weight:700;color:var(--ink)}
.prompt blockquote{margin:0;padding:.8rem 1rem;background:var(--sel);color:#fff;border:0;border-radius:18px 18px 18px 4px;font-size:1.02rem;line-height:1.55;max-width:34rem}
.prompt blockquote p{margin:0}
.prompt blockquote p + p{margin-top:.6rem}
aside.note{background:var(--card);border:1px solid var(--line);border-left:5px solid var(--muted);padding:.5rem .9rem;margin:1rem 0;font-size:.95rem;border-radius:0 8px 8px 0}
aside.note.lesson{border-left-color:var(--sel);background:var(--sel-soft)}
aside.note.careful{border-left-color:var(--err);background:var(--err-soft)}
aside.note.aoc{border-left-color:var(--caret);background:var(--caret-soft)}
aside.note .note-label{display:block;font-weight:700;font-size:.8rem;letter-spacing:.06em;text-transform:uppercase;color:var(--muted)}
aside.note p{margin:.3rem 0}
aside.note ul{margin:.3rem 0;padding-left:1.1rem}
/* phone mock-ups */
.mocks{display:grid;grid-template-columns:repeat(auto-fit,minmax(15rem,1fr));gap:1rem;margin:1.2rem 0}
figure.mock{margin:0}
.phone{background:var(--phone);border-radius:22px;padding:10px 8px 12px;max-width:21rem;margin:0 auto}
.ph-top{color:#c9ccd3;font:600 11px/1.4 var(--font);text-align:center;padding:0 0 6px}
.ph-code{background:var(--code-bg);border-radius:10px 10px 0 0;padding:8px 0;overflow-x:auto}
.ln{font:12.5px/1.75 var(--mono);white-space:pre;padding:0 10px;color:var(--ink)}
.ln.sel{background:var(--sel-soft);box-shadow:inset 3px 0 0 var(--sel)}
.ln.dim{color:var(--com)}
.ln.err{text-decoration:underline wavy var(--err);text-decoration-skip-ink:none;text-underline-offset:3px}
.ln.ghost{color:var(--com);font-style:italic}
.ln.ins{box-shadow:inset 3px 0 0 var(--caret);background:var(--caret-soft)}
.ph-bar{background:var(--board);border-radius:0 0 10px 10px;padding:6px;display:flex;flex-wrap:wrap;gap:5px;justify-content:center}
.ph-bar kbd{font-size:12px;padding:2px .5em}
figure.mock figcaption{font-size:.85rem;color:var(--muted);margin:.5rem .3rem 0;text-align:center}
/* candidate branches */
section.branch{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:.6rem .9rem .4rem;margin:1rem 0}
section.branch header{display:flex;justify-content:space-between;align-items:center;gap:.5rem;font-size:.8rem}
section.branch .url{background:none;padding:0;color:var(--muted);font-size:12px}
.mode{font:700 11px/1.6 var(--font);text-transform:uppercase;letter-spacing:.06em;padding:0 .5em;border-radius:20px}
.mode.select{background:var(--sel-soft);color:var(--sel)}
.mode.suggest{background:var(--caret-soft);color:var(--caret)}
.mode.both{background:var(--ok-soft);color:var(--ok)}
section.branch p{margin:.3rem 0}
section.branch dl{margin:.4rem 0;font-size:.9rem}
section.branch dt{font-weight:700;font-size:.75rem;text-transform:uppercase;letter-spacing:.06em;color:var(--muted);margin-top:.35rem}
section.branch dd{margin:0}
"""

proc usePhoneStyle*(nb: var Nb) =
  ## Replace nimib's default theme (water.css and highlight.js from CDNs) with this page's own
  ## CSS, so the page is self-contained. Code is highlighted at build time.
  var root = ":root{"
  for (name, value) in tokens:
    root.add name & ":" & value & ";"
  root.add "}"
  nb.doc.context["stylesheet"] = %("<style>" & root & css & "</style>")
  nb.doc.context["highlight"] = %""
  nb.doc.context["highlightJs"] = %""
  nb.doc.context["disableHighlightJs"] = %true
