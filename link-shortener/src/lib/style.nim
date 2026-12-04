## The style module of the link shortener page: every colour and CSS rule, from named tokens.
## The look of a cloakroom ticket: you hand in something long (a coat, a URL) and get back a
## small numbered stub. Manila card, black ink, the ticket's red, a perforated edge on the
## asides. Green for "keeps working", amber for "careful", red for "gone".
## Fonts: Bricolage Grotesque, Source Serif 4 and IBM Plex Mono (Google Fonts, the one remote
## host artifacts allow).
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:opsz,wght@12..96,500;12..96,800&family=Source+Serif+4:ital,opsz,wght@0,8..60,400;0,8..60,600;1,8..60,400&family=IBM+Plex+Mono:wght@400;600&display=swap" rel="stylesheet">"""

  tokens = {
    "--card": "#f7f1e3", "--card-2": "#fffdf7", "--ink": "#1f1c17", "--muted": "#625a4c", "--line": "#d9cfb8",
    "--ticket": "#c23b2a", "--ticket-soft": "#f6ddd6",
    "--keep": "#2c6b4a", "--keep-soft": "#dcefe3", "--warn": "#9a6100", "--warn-soft": "#f6e9c9",
    "--gone": "#8d2b20", "--gone-soft": "#f1d9d3", "--nim": "#2d4f8a", "--nim-soft": "#dfe7f5",
    "--code-bg": "#fffdf7", "--out-bg": "#efe7d4",
    "--kw": "#8a2b6d", "--str": "#2c6b4a", "--num": "#a2560a", "--com": "#8a8170", "--type": "#2d4f8a",
    # the names the review mode (shared/review, tabelline's) reads, from this page's own
    "--surface": "#fffdf7", "--shade": "#efe7d4", "--secondary": "#e29a8f", "--secondary-soft": "#f6ddd6",
    "--primary-text": "#c23b2a", "--neutral-1": "#efe7d4",
    "--head": "\"Bricolage Grotesque\", system-ui, sans-serif",
    "--font": "\"Source Serif 4\", Georgia, serif",
    "--mono": "\"IBM Plex Mono\", ui-monospace, Menlo, Consolas, monospace"}

  css = """
html{-webkit-text-size-adjust:100%}
body{margin:0 auto;max-width:44rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  background:var(--card);color:var(--ink);font:400 17px/1.62 var(--font);counter-reset:stub}
[hidden]{display:none!important}
h1{font:800 2.1rem/1.1 var(--head);margin:1.2rem 0 .4rem;letter-spacing:-.02em}
h1 em{font-style:normal;color:var(--ticket)}
h2{font:800 1.4rem/1.25 var(--head);margin:2.6rem 0 .6rem;padding-top:.7rem;border-top:2px dashed var(--ink);counter-increment:stub}
h2::before{content:"№ " counter(stub, decimal-leading-zero);display:inline-block;font:600 .8rem/1 var(--mono);color:var(--card-2);
  background:var(--ticket);padding:.3rem .45rem;border-radius:3px;margin-right:.55em;vertical-align:.2em}
h3{font:800 1.1rem/1.3 var(--head);margin:1.8rem 0 .4rem}
a{color:var(--ticket);text-underline-offset:2px}
code{font:13px/1.45 var(--mono);background:var(--out-bg);padding:0 .25em;border-radius:3px;overflow-wrap:anywhere}
header,footer{font-size:.85rem;color:var(--muted)}
header a,footer a{color:var(--muted)}
header code{background:none;font:inherit;padding:0}
hr{border:0;border-top:1px solid var(--line)}
blockquote{margin:1rem 0;padding:.2rem 1rem;border-left:4px solid var(--ticket);background:var(--ticket-soft)}
table{border-collapse:collapse;width:100%;font-size:.88rem;margin:.8rem 0;display:block;overflow-x:auto}
th,td{border-bottom:1px solid var(--line);padding:.35rem .5rem .35rem 0;text-align:left;vertical-align:top}
th{border-bottom:2px solid var(--ink)}
td code,th code{font-size:12px}
.tabella{overflow-x:auto;background:var(--card-2)}
.tabella table{display:table;width:auto;min-width:100%}
.tabella td,.tabella th{min-width:6.5rem}
.tabella td:nth-child(5),.tabella td:nth-child(4){min-width:11rem}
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
.tldr{background:var(--card-2);border:1px solid var(--line);border-left:6px solid var(--ticket);padding:.4rem 1rem;margin:1rem 0;border-radius:0 8px 8px 0}
.tldr-label,.toc-label{display:block;font:600 .74rem/1.4 var(--mono);letter-spacing:.06em;text-transform:uppercase;color:var(--muted);margin-top:.4rem}
.tldr ul{padding-left:1.1rem;margin:.4rem 0}
.tldr li{margin:.35rem 0}
.toc{margin:1rem 0;padding:.3rem 1rem;border:1px solid var(--line);background:var(--card-2);border-radius:8px}
.toc ol{margin:.4rem 0;padding-left:1.3rem}
.toc li{margin:.2rem 0}
.toc ol ol{margin:.1rem 0 .3rem;padding-left:1.1rem;font-size:.92rem}
.toc-up{font:600 .72rem/1.4 var(--mono);color:var(--ticket);text-decoration:none;margin-left:.4em;white-space:nowrap}
.prompt{margin:1.4rem 0 1.6rem}
.prompt figcaption{font-size:.78rem;color:var(--muted);margin:0 0 .35rem .2rem}
.prompt .prompt-who{font-weight:700;color:var(--ink)}
.prompt blockquote{margin:0;padding:.8rem 1rem;background:var(--ink);color:var(--card-2);border:0;border-radius:18px 18px 18px 4px;font-size:1rem;line-height:1.55;max-width:34rem}
.prompt blockquote p{margin:0}
aside.note{background:var(--card-2);border:1px solid var(--line);border-left:5px dotted var(--muted);padding:.5rem .9rem;margin:1rem 0;font-size:.95rem;border-radius:0 8px 8px 0}
aside.note.idea{border-left-color:var(--ticket);background:var(--ticket-soft)}
aside.note.gone{border-left-color:var(--gone);background:var(--gone-soft)}
aside.note.nim{border-left-color:var(--nim);background:var(--nim-soft)}
aside.note.careful{border-left-color:var(--warn);background:var(--warn-soft)}
aside.note .note-label{display:block;font:600 .74rem/1.4 var(--mono);letter-spacing:.06em;text-transform:uppercase;color:var(--muted)}
aside.note p{margin:.3rem 0}
aside.note ul{margin:.3rem 0;padding-left:1.1rem}
details.fold{margin:.8rem 0;border:1px solid var(--line);border-radius:8px;background:var(--card-2);padding:.3rem .8rem}
details.fold summary{cursor:pointer;font-weight:600;font-size:.95rem}
/* the stubs: a short link next to the long thing it stands for */
figure.stubs{margin:1.2rem 0}
.stub{display:grid;grid-template-columns:auto 1fr;gap:.1rem .7rem;background:var(--card-2);border:1px solid var(--line);
  border-radius:8px;padding:.55rem .8rem;margin:0 0 .6rem;position:relative}
.stub::before{content:"";position:absolute;left:-1px;top:50%;width:12px;height:12px;margin-top:-6px;border-radius:50%;
  background:var(--card);border:1px solid var(--line);transform:translateX(-50%)}
.stub-n{font:600 .72rem/1.5 var(--mono);color:var(--card-2);background:var(--ticket);border-radius:3px;padding:.1rem .4rem;align-self:start}
.stub-what{font-weight:600}
.stub-url{grid-column:2;font:12.5px/1.45 var(--mono);color:var(--muted);overflow-wrap:anywhere}
.stub-len{grid-column:2;font:600 .74rem/1.4 var(--mono);color:var(--ticket)}
figure.stubs figcaption,figure.meter figcaption,figure.flow figcaption{font-size:.85rem;color:var(--muted);margin-top:.3rem}
/* the flow: a request, step by step */
figure.flow{margin:1.2rem 0}
figure.flow ol{list-style:none;margin:0;padding:0}
.step{position:relative;background:var(--card-2);border:1px solid var(--line);border-radius:8px;padding:.5rem .8rem;margin:0 0 1.3rem}
.step:not(:last-child)::after{content:"↓";position:absolute;left:50%;bottom:-1.25rem;color:var(--muted);font-size:.95rem}
.step-who{display:block;font:600 .72rem/1.4 var(--mono);text-transform:uppercase;letter-spacing:.05em;color:var(--ticket)}
.step-what{display:block;font-size:.95rem}
/* the meter: how long a share link is (widget.nim fills it in) */
figure.meter{margin:1.2rem 0;background:var(--card-2);border:1px solid var(--line);border-radius:10px;padding:.7rem .9rem}
figure.meter label{display:block;font:600 .74rem/1.4 var(--mono);text-transform:uppercase;letter-spacing:.05em;color:var(--muted);margin:.2rem 0}
figure.meter textarea{box-sizing:border-box;width:100%;white-space:pre;overflow-x:auto;font:14px/1.45 var(--mono);color:var(--ink);background:var(--card);
  border:1px solid var(--line);border-radius:6px;padding:.4rem .5rem;resize:vertical}
.meter-row{display:grid;grid-template-columns:7.5rem 1fr;gap:.2rem .6rem;align-items:center;margin:.45rem 0}
.meter-name{font:600 .74rem/1.3 var(--mono);color:var(--muted)}
.meter-bar{height:.8rem;border-radius:3px;background:var(--ticket);min-width:2px}
.meter-bar.short{background:var(--keep)}
.meter-n{grid-column:2;font:12px/1.3 var(--mono);color:var(--muted);overflow-wrap:anywhere}
"""

proc useTicketStyle*(nb: var Nb) =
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
