## The style module of the clay-in-bloodshot page: every colour and CSS rule, from named tokens.
## A photo studio: grey seamless paper, a charcoal set at night, the warm amber of a key light and
## the cool blue of the fill, with a clay-blue accent from the snowball. Fonts from Google Fonts:
## Fraunces (a soft serif, like a darkroom label), IBM Plex Sans, IBM Plex Mono.
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,500;9..144,650&family=IBM+Plex+Sans:ital,wght@0,400;0,600;1,400&family=IBM+Plex+Mono:wght@400;600&display=swap" rel="stylesheet">"""

  light = {
    "--bg": "#eceae6", "--ink": "#1f1d1b", "--muted": "#5f5a54", "--line": "#cfcac2", "--card": "#f8f7f4",
    "--key": "#a85a00", "--key-soft": "#f6e7d3", "--fill": "#2d6c9c", "--fill-soft": "#e1ebf3",
    "--clay": "#3f87b8", "--clay-soft": "#dde9f2",
    "--code-bg": "#fbfaf8", "--out-bg": "#f1efeb",
    "--kw": "#a85a00", "--str": "#3e7a3a", "--num": "#8b3f8f", "--com": "#7f786f", "--type": "#2d6c9c",
    "--shadow": "rgba(31,29,27,.16)"}
  dark = {
    "--bg": "#181716", "--ink": "#ece8e2", "--muted": "#a39c93", "--line": "#3a3733", "--card": "#22201e",
    "--key": "#f2b25e", "--key-soft": "#3a2c1a", "--fill": "#8cbde3", "--fill-soft": "#1c2a35",
    "--clay": "#7fb9e0", "--clay-soft": "#1d2c37",
    "--code-bg": "#1e1c1a", "--out-bg": "#1b1a18",
    "--kw": "#f2b25e", "--str": "#9fd09a", "--num": "#d9a0dc", "--com": "#8f887f", "--type": "#8cbde3",
    "--shadow": "rgba(0,0,0,.5)"}
  common = {
    # the names the review mode (shared/review, tabelline's) reads, from this page's own
    "--surface": "var(--card)", "--shade": "var(--out-bg)", "--secondary": "var(--key)",
    "--secondary-soft": "var(--key-soft)", "--primary-text": "var(--fill)", "--neutral-1": "var(--out-bg)",
    "--round": "Fraunces, Georgia, serif",
    "--font": "\"IBM Plex Sans\", system-ui, sans-serif",
    "--mono": "\"IBM Plex Mono\", ui-monospace, Menlo, Consolas, monospace"}

  css = """
html{-webkit-text-size-adjust:100%;color-scheme:light dark}
*{box-sizing:border-box;min-width:0}
body{margin:0 auto;max-width:46rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  color:var(--ink);font:400 16.5px/1.62 var(--font);background:var(--bg);overflow-x:clip}
[hidden]{display:none!important}
h1{font:650 2.5rem/1.08 var(--round);margin:1.2rem 0 .4rem;color:var(--ink);letter-spacing:-.01em}
h1 .lamp{color:var(--key)}
h2{font:650 1.55rem/1.2 var(--round);color:var(--ink);margin:2.8rem 0 .7rem;padding-top:.6rem;border-top:3px solid var(--key)}
h3{font:600 1.18rem/1.3 var(--round);color:var(--key);margin:1.8rem 0 .3rem}
a{color:var(--fill);text-underline-offset:2px}
code,pre{font-variant-ligatures:none}
code{font:13px/1.45 var(--mono);background:var(--fill-soft);padding:.05em .3em;border-radius:4px;overflow-wrap:anywhere}
header,footer{font-size:.85rem;color:var(--muted)}
header a,footer a{color:var(--muted)}
header code{background:none;font:inherit;padding:0}
hr{border:0;border-top:2px dotted var(--line)}
blockquote{margin:1rem 0;padding:.3rem 1rem;border-left:4px solid var(--fill);background:var(--card);border-radius:0 10px 10px 0}
table{border-collapse:collapse;width:100%;font-size:.88rem;margin:.8rem 0}
th,td{border-bottom:1px solid var(--line);padding:.35rem .5rem .35rem 0;text-align:left;vertical-align:top}
th{border-bottom:2px solid var(--ink)}
.tabella{overflow-x:auto;background:var(--card);border:1px solid var(--line);border-radius:10px;padding:.2rem .6rem;margin:.8rem 0}
.tabella table{width:auto;min-width:100%;margin:.3rem 0}
/* code: small, scrolling inside its box, highlighted at build time (nimib-theme) */
body pre{overflow-x:auto;background:var(--code-bg);border:1px solid var(--line);border-radius:10px;padding:.6rem .75rem;margin:.6rem 0}
body pre > code{display:block;overflow-x:auto;font:13px/1.45 var(--mono);background:transparent;padding:0;white-space:pre;overflow-wrap:normal}
body pre.nb-output,body pre.out{font:12.5px/1.45 var(--mono);background:var(--out-bg);color:var(--ink);white-space:pre;overflow-x:auto;border-style:dashed}
.hljs-keyword,.hljs-selector-tag{color:var(--kw);font-weight:600}
.hljs-string,.hljs-template-string{color:var(--str)}
.hljs-number,.hljs-literal{color:var(--num)}
.hljs-comment,.hljs-meta{color:var(--com);font-style:italic}
.hljs-type,.hljs-built_in,.hljs-title,.hljs-attr{color:var(--type)}
/* blocks (blocks.nim) */
.lede{font-size:1.1rem;color:var(--muted);margin:.2rem 0 1rem}
.tldr{background:var(--card);border:1px solid var(--line);border-top:4px solid var(--key);padding:.4rem 1rem;margin:1.2rem 0;border-radius:6px;box-shadow:0 8px 24px var(--shadow)}
.tldr-label,.toc-label{display:block;font:600 .8rem/1.4 var(--round);letter-spacing:.06em;color:var(--key);margin-top:.4rem}
.tldr ul{padding-left:1.1rem;margin:.4rem 0}
.tldr li{margin:.35rem 0}
.toc{margin:1rem 0;padding:.3rem 1rem;border:1px solid var(--line);background:var(--card);border-radius:14px}
.toc ol{margin:.4rem 0;padding-left:1.3rem}
.toc li{margin:.2rem 0}
.toc ol ol{margin:.1rem 0 .3rem;padding-left:1.1rem;font-size:.92rem}
.toc-up{font:500 .72rem/1.4 var(--round);color:var(--key);text-decoration:none;margin-left:.4em;white-space:nowrap;vertical-align:middle}
.prompt{margin:1.4rem 0 1.6rem}
.prompt figcaption{font-size:.78rem;color:var(--muted);margin:0 0 .35rem .2rem}
.prompt .prompt-who{font-weight:700;color:var(--ink)}
.prompt blockquote{margin:0;padding:.8rem 1rem;background:var(--key);color:#fff;border:0;border-radius:14px 14px 14px 3px;font-size:.95rem;line-height:1.55;max-width:38rem}
.prompt blockquote p{margin:.3rem 0}
.prompt blockquote a{color:#fff}
aside.note{background:var(--card);border:1px solid var(--line);border-left-width:6px;padding:.5rem .9rem;margin:1rem 0;font-size:.95rem;border-radius:4px 12px 12px 4px}
aside.note.idea{border-left-color:var(--fill);background:var(--fill-soft)}
aside.note.nim{border-left-color:var(--clay);background:var(--clay-soft)}
aside.note.careful{border-left-color:var(--key);background:var(--key-soft)}
aside.note .note-label{display:block;font:600 .78rem/1.4 var(--round);letter-spacing:.05em;color:var(--muted)}
aside.note p{margin:.3rem 0}
aside.note ul{margin:.3rem 0;padding-left:1.1rem}
figure.file{margin:1rem 0}
figure.file figcaption,figure.film figcaption{font:500 .86rem/1.4 var(--round);color:var(--muted);margin:.2rem .3rem}
details.file{margin:1rem 0;background:var(--card);border:1px solid var(--line);border-radius:12px;padding:.3rem .7rem}
details.file summary{cursor:pointer;font:500 .95rem/1.6 var(--round);color:var(--fill)}
details.file pre{margin:.4rem 0 .5rem}
/* renders and loops */
.shots{display:grid;gap:.5rem;margin:1rem 0 .3rem}
.shots.cols2{grid-template-columns:1fr 1fr}
.shots.cols1{grid-template-columns:1fr}
.shots figure{margin:0}
.shots img,figure.loop video{display:block;width:100%;height:auto;aspect-ratio:16/9;object-fit:cover;border-radius:6px;background:#c9c6c0;
  box-shadow:0 6px 18px var(--shadow)}
.shots figcaption{font:600 .8rem/1.35 var(--font);color:var(--muted);margin:.3rem .1rem 0}
.shots-caption,figure.loop figcaption{font:400 .86rem/1.45 var(--font);color:var(--muted);margin:.3rem .1rem 1rem}
figure.loop{margin:1rem 0}
figure.fig{margin:1.2rem 0}
figure.fig svg{display:block;width:auto;margin:0 auto;height:auto;background:var(--card);border:1px solid var(--line);border-radius:6px;padding:.4rem}
figure.fig figcaption{font:400 .86rem/1.45 var(--font);color:var(--muted);margin:.3rem .1rem}
.fig svg.pele{--pele-bg:var(--card);--pele-fg:var(--ink);--pele-muted:var(--muted);--pele-line:var(--ink);--pele-surface:var(--key-soft);--pele-surface-alt:var(--fill-soft);--pele-border:var(--key);--pele-accent:var(--key);--pele-font:var(--font)}
"""

func vars(pairs: openArray[(string, string)]): string =
  for (name, value) in pairs: result.add name & ":" & value & ";"

proc useStudioStyle*(nb: var Nb) =
  ## Replace nimib's default theme (water.css and highlight.js from CDNs) with this page's own
  ## CSS, in light and dark. Code is highlighted at build time.
  let root = ":root{" & vars(light) & vars(common) & "}" &
    "@media (prefers-color-scheme:dark){:root:not([data-theme=light]){" & vars(dark) & "}}" &
    ":root[data-theme=dark]{" & vars(dark) & "}"
  nb.doc.context["stylesheet"] = %(fonts & "<style>" & root & css & "</style>")
  nb.doc.context["highlight"] = %""
  nb.doc.context["highlightJs"] = %""
  nb.doc.context["disableHighlightJs"] = %true
