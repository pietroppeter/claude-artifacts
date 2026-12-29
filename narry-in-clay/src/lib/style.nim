## The style module of the narry-in-clay page: every colour and CSS rule, from named tokens.
## A snow day on a craft table: pale sky paper, night-blue ink, and narry's own colours
## (porphyry purple, blue glass, gold leaf, malachite) as rolled clay: round, fat borders, soft
## shadows. Fonts from Google Fonts: Fredoka (round, like the clay letters), Nunito, JetBrains Mono.
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Fredoka:wght@500;600&family=Nunito:ital,wght@0,400;0,700;1,400&family=JetBrains+Mono:wght@400;600&display=swap" rel="stylesheet">"""

  importMap* = """<script type="importmap">{ "imports": {
  "three": "https://cdn.jsdelivr.net/npm/three@0.162.0/build/three.module.min.js",
  "three/addons/": "https://cdn.jsdelivr.net/npm/three@0.162.0/examples/jsm/" } }</script>"""
    ## three.js for the live scene, the one release the kit renders headless with too

  light = {
    "--bg": "#e9f0f7", "--ink": "#1d2433", "--muted": "#58637a", "--line": "#c9d6e4", "--card": "#ffffff",
    "--snow": "#f7f9fc",
    "--porphyry": "#8e3a93", "--porphyry-soft": "#f3e6f4", "--glass": "#0e6e9e", "--glass-soft": "#e1eff7",
    "--gold": "#9a6c00", "--gold-soft": "#fbf1d4", "--malachite": "#2f8a57",
    "--code-bg": "#ffffff", "--out-bg": "#f2f6fa",
    "--kw": "#8e3a93", "--str": "#2f8a57", "--num": "#9a6c00", "--com": "#7d879a", "--type": "#0e6e9e",
    "--clay-shadow": "rgba(29,36,51,.14)"}
  dark = {
    "--bg": "#121722", "--ink": "#e8edf4", "--muted": "#9aa6bb", "--line": "#2d3748", "--card": "#1b2230",
    "--snow": "#1b2230",
    "--porphyry": "#d68be0", "--porphyry-soft": "#33223a", "--glass": "#6fc3ec", "--glass-soft": "#18303f",
    "--gold": "#ebc44e", "--gold-soft": "#332b14", "--malachite": "#7fcf9b",
    "--code-bg": "#171d29", "--out-bg": "#151a24",
    "--kw": "#d68be0", "--str": "#7fcf9b", "--num": "#ebc44e", "--com": "#8792a6", "--type": "#6fc3ec",
    "--clay-shadow": "rgba(0,0,0,.45)"}
  common = {
    # the names the review mode (shared/review, tabelline's) reads, from this page's own
    "--surface": "var(--card)", "--shade": "var(--out-bg)", "--secondary": "var(--porphyry)",
    "--secondary-soft": "var(--porphyry-soft)", "--primary-text": "var(--glass)", "--neutral-1": "var(--out-bg)",
    "--round": "Fredoka, \"Nunito\", system-ui, sans-serif",
    "--font": "Nunito, system-ui, sans-serif",
    "--mono": "\"JetBrains Mono\", ui-monospace, Menlo, Consolas, monospace"}

  css = """
html{-webkit-text-size-adjust:100%;color-scheme:light dark}
*{box-sizing:border-box;min-width:0}
body{margin:0 auto;max-width:46rem;padding:1rem max(1rem,env(safe-area-inset-right)) 3rem max(1rem,env(safe-area-inset-left));
  color:var(--ink);font:400 16.5px/1.62 var(--font);background:var(--bg);overflow-x:clip}
[hidden]{display:none!important}
h1{font:600 2.6rem/1.05 var(--round);margin:1.2rem 0 .4rem;color:var(--porphyry)}
h1 .flake{color:var(--glass)}
h2{font:600 1.6rem/1.2 var(--round);color:var(--ink);margin:2.8rem 0 .7rem}
h2::before{content:"";display:inline-block;width:.62em;height:.62em;border-radius:50%;background:var(--glass);margin-right:.45em;
  box-shadow:inset -.12em -.12em 0 rgba(0,0,0,.18);vertical-align:.02em}
h3{font:600 1.2rem/1.3 var(--round);color:var(--porphyry);margin:1.8rem 0 .3rem}
a{color:var(--glass);text-underline-offset:2px}
code,pre{font-variant-ligatures:none}
code{font:13px/1.45 var(--mono);background:var(--glass-soft);padding:.05em .3em;border-radius:4px;overflow-wrap:anywhere}
header,footer{font-size:.85rem;color:var(--muted)}
header a,footer a{color:var(--muted)}
header code{background:none;font:inherit;padding:0}
hr{border:0;border-top:2px dotted var(--line)}
blockquote{margin:1rem 0;padding:.3rem 1rem;border-left:4px solid var(--glass);background:var(--card);border-radius:0 10px 10px 0}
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
.tldr{background:var(--card);border:2px solid var(--glass);padding:.4rem 1rem;margin:1.2rem 0;border-radius:18px;box-shadow:5px 6px 0 var(--clay-shadow)}
.tldr-label,.toc-label{display:block;font:600 .8rem/1.4 var(--round);letter-spacing:.06em;color:var(--porphyry);margin-top:.4rem}
.tldr ul{padding-left:1.1rem;margin:.4rem 0}
.tldr li{margin:.35rem 0}
.toc{margin:1rem 0;padding:.3rem 1rem;border:1px solid var(--line);background:var(--card);border-radius:14px}
.toc ol{margin:.4rem 0;padding-left:1.3rem}
.toc li{margin:.2rem 0}
.toc ol ol{margin:.1rem 0 .3rem;padding-left:1.1rem;font-size:.92rem}
.toc-up{font:500 .72rem/1.4 var(--round);color:var(--porphyry);text-decoration:none;margin-left:.4em;white-space:nowrap;vertical-align:middle}
.prompt{margin:1.4rem 0 1.6rem}
.prompt figcaption{font-size:.78rem;color:var(--muted);margin:0 0 .35rem .2rem}
.prompt .prompt-who{font-weight:700;color:var(--ink)}
.prompt blockquote{margin:0;padding:.8rem 1rem;background:var(--porphyry);color:#fff;border:0;border-radius:18px 18px 18px 5px;font-size:.95rem;line-height:1.55;max-width:38rem}
.prompt blockquote p{margin:.3rem 0}
.prompt blockquote a{color:#fff}
aside.note{background:var(--card);border:1px solid var(--line);border-left-width:6px;padding:.5rem .9rem;margin:1rem 0;font-size:.95rem;border-radius:4px 12px 12px 4px}
aside.note.idea{border-left-color:var(--glass);background:var(--glass-soft)}
aside.note.nim{border-left-color:var(--gold);background:var(--gold-soft)}
aside.note.careful{border-left-color:var(--porphyry);background:var(--porphyry-soft)}
aside.note .note-label{display:block;font:600 .78rem/1.4 var(--round);letter-spacing:.05em;color:var(--muted)}
aside.note p{margin:.3rem 0}
aside.note ul{margin:.3rem 0;padding-left:1.1rem}
figure.file{margin:1rem 0}
figure.file figcaption,figure.film figcaption{font:500 .86rem/1.4 var(--round);color:var(--muted);margin:.2rem .3rem}
details.file{margin:1rem 0;background:var(--card);border:1px solid var(--line);border-radius:12px;padding:.3rem .7rem}
details.file summary{cursor:pointer;font:500 .95rem/1.6 var(--round);color:var(--glass)}
details.file pre{margin:.4rem 0 .5rem}
/* films and the live stage */
figure.film{margin:1.2rem 0}
figure.film video,.stage canvas{display:block;width:100%;aspect-ratio:16/9;border-radius:16px;background:#dfe9f3;
  box-shadow:6px 7px 0 var(--clay-shadow)}
figure.film{position:relative}
figure.film .sound{position:absolute;top:.6rem;right:.6rem;font:600 .9rem/1 var(--round);padding:.6rem .9rem;min-height:44px;
  border-radius:99px;border:0;background:var(--porphyry);color:#fff;cursor:pointer;box-shadow:2px 3px 0 var(--clay-shadow)}
figure.film .sound[aria-pressed=true]{background:var(--glass)}
figure.film .sound:focus-visible{outline:3px solid var(--gold);outline-offset:2px}
.stage{margin:1.2rem 0}
.stage canvas{aspect-ratio:1/1;max-height:80vh;background:#dfe9f3 url(media/dance.jpg) center/cover}
.stage .start{display:block;margin:.6rem 0;font:600 1rem/1 var(--round);padding:.8rem 1.2rem;border-radius:99px;border:0;
  background:var(--porphyry);color:#fff;cursor:pointer;min-height:44px;box-shadow:3px 4px 0 var(--clay-shadow)}
.stage .moves{display:flex;flex-wrap:wrap;gap:.45rem;margin:.7rem 0}
.stage .moves button{font:13px/1.2 var(--mono);padding:.55rem .7rem;min-height:44px;border-radius:99px;border:2px solid var(--glass);
  background:var(--card);color:var(--ink);cursor:pointer}
.stage .moves button:active{transform:translateY(2px)}
.stage .moves button:focus-visible,.stage .start:focus-visible{outline:3px solid var(--gold);outline-offset:2px}
.stage .readout{display:grid;grid-template-columns:repeat(auto-fit,minmax(14rem,1fr));gap:.6rem}
.stage .readout span{display:block;font:500 .8rem/1.4 var(--round);color:var(--muted)}
.stage .readout pre{margin:.2rem 0}
@media (prefers-reduced-motion:reduce){.stage .moves button:active{transform:none}}
"""

func vars(pairs: openArray[(string, string)]): string =
  for (name, value) in pairs: result.add name & ":" & value & ";"

proc useSnowStyle*(nb: var Nb) =
  ## Replace nimib's default theme (water.css and highlight.js from CDNs) with this page's own
  ## CSS, in light and dark. Code is highlighted at build time.
  let root = ":root{" & vars(light) & vars(common) & "}" &
    "@media (prefers-color-scheme:dark){:root:not([data-theme=light]){" & vars(dark) & "}}" &
    ":root[data-theme=dark]{" & vars(dark) & "}"
  nb.doc.context["stylesheet"] = %(fonts & importMap & "<style>" & root & css & "</style>")
  nb.doc.context["highlight"] = %""
  nb.doc.context["highlightJs"] = %""
  nb.doc.context["disableHighlightJs"] = %true
