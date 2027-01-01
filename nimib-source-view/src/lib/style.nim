## The look of this page, **Vetrino** (a microscope slide): paper, ink, and the four colours the
## source view gives to what a statement makes (text blue, code orange, other blocks violet,
## between blocks grey), so the page and its source view speak the same colours.
## Every CSS rule of the page is here; the page itself holds none.
import std/[json, strutils]
import nimib, nimib/themes

const css* = """
:root { --paper:#fbfaf7; --ink:#1d232b; --muted:#6b7280; --line:#e3e0d8; --panel:#f4f2ec;
  --text:#2f6fde; --code:#d9822b; --other:#8e5bd6; --glue:#8a8f98; --link:#2f6fde;
  --sans: system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
  --serif: "Iowan Old Style", "Charter", Georgia, serif;
  --mono: ui-monospace, "SF Mono", "JetBrains Mono", Menlo, Consolas, monospace; color-scheme: light dark; }
@media (prefers-color-scheme: dark) { :root:not([data-theme=light]) { --paper:#15181d; --ink:#e6e4de; --muted:#9aa1ab; --line:#2c3139; --panel:#1c2027;
  --text:#6f9dff; --code:#f0a35a; --other:#b48cf2; --glue:#7b828c; --link:#8fb2ff; } }
:root[data-theme=dark] { --paper:#15181d; --ink:#e6e4de; --muted:#9aa1ab; --line:#2c3139; --panel:#1c2027;
  --text:#6f9dff; --code:#f0a35a; --other:#b48cf2; --glue:#7b828c; --link:#8fb2ff; }
:root[data-theme=light] { color-scheme: light; } :root[data-theme=dark] { color-scheme: dark; }
* { box-sizing: border-box; }
body { margin: 0 auto; max-width: 720px; padding: 18px 26px 120px; background: var(--paper); color: var(--ink);
  font: 17px/1.62 var(--serif); -webkit-text-size-adjust: 100%; }
@media (max-width: 480px) { body { padding: 12px 22px 120px 26px; font-size: 16.5px; } }
header .nb-box, footer .nb-box { display: flex; justify-content: space-between; align-items: center; gap: 10px;
  font: 13px var(--sans); color: var(--muted); }
header hr { border: 0; border-top: 1px solid var(--line); }
header code { font: 12.5px var(--mono); }
a { color: var(--link); text-underline-offset: 2px; }
h1, h2, h3 { font-family: var(--sans); line-height: 1.2; letter-spacing: -.01em; }
h1 { font-size: 2.1em; margin: .6em 0 .2em; }
h2 { font-size: 1.35em; margin: 2em 0 .5em; padding-top: .6em; border-top: 1px solid var(--line); }
h3 { font-size: 1.08em; margin: 1.5em 0 .4em; }
.lede { font-size: 1.15em; color: var(--muted); margin-top: 0; }
code { font: .86em var(--mono); background: var(--panel); padding: .05em .3em; border-radius: 3px; }
body pre { background: var(--panel); border: 1px solid var(--line); border-radius: 6px; padding: 10px 12px; overflow-x: auto; }
body pre > code { display: block; font: 12.5px/1.55 var(--mono); background: none; padding: 0; white-space: pre; overflow-x: auto; }
body pre.nb-output { font: 12.5px/1.5 var(--mono); margin-top: -8px; border-top: 0; border-radius: 0 0 6px 6px; background: var(--paper);
  white-space: pre; overflow-x: auto; }
body pre.nb-output::before { content: "output"; display: block; font: 10.5px var(--sans); color: var(--muted); text-transform: uppercase; letter-spacing: .08em; }
body pre:has(+ pre.nb-output) { border-radius: 6px 6px 0 0; margin-bottom: 8px; }
.hljs-keyword { color: #a2306a; } .hljs-string { color: #3c7a2b; } .hljs-number { color: #b35c00; }
.hljs-comment { color: var(--glue); font-style: italic; } .hljs-built_in, .hljs-type, .hljs-literal { color: var(--text); }
@media (prefers-color-scheme: dark) { :root:not([data-theme=light]) .hljs-keyword { color: #f07fb7; } :root:not([data-theme=light]) .hljs-string { color: #8fcf76; } :root:not([data-theme=light]) .hljs-number { color: #f0a35a; } }
:root[data-theme=dark] .hljs-keyword { color: #f07fb7;} :root[data-theme=dark] .hljs-string { color: #8fcf76;} :root[data-theme=dark] .hljs-number { color: #f0a35a;}
table { border-collapse: collapse; font: 14px/1.4 var(--sans); }
blockquote { margin: 1em 0; padding: .2em 1em; border-left: 3px solid var(--line); color: var(--muted); }
ul, ol { padding-left: 1.3em; } li { margin: .2em 0; }
img, svg { max-width: 100%; height: auto; }
#source { display: none; }
footer { margin-top: 3em; } footer button { font: 12px var(--sans); }
/* the blocks of this page */
.callout { margin: 1.2em 0; padding: .7em 1em; border: 1px solid var(--line); border-left: 4px solid var(--c); background: var(--panel);
  border-radius: 0 8px 8px 0; font: 15px/1.5 var(--sans); }
.callout > b:first-child { display: block; font-size: 12px; text-transform: uppercase; letter-spacing: .08em; color: var(--c); margin-bottom: .2em; }
.callout p { margin: .3em 0; }
.c-try { --c: var(--code); } .c-idea { --c: var(--other); } .c-how { --c: var(--text); } .c-ask { --c: var(--glue); }
.figure { margin: 1.4em 0; } .figure figcaption { font: 13px/1.4 var(--sans); color: var(--muted); margin-top: .4em; }
.figure figcaption b { color: var(--ink); }
.figure .frame { border: 1px solid var(--line); border-radius: 6px; padding: 10px; background: var(--paper); overflow-x: auto; }
.strip rect.b { fill: var(--text); } .strip rect.c { fill: var(--code); } .strip rect.g { fill: var(--glue); opacity: .55; }
.strip rect.e { fill: var(--line); }
.kbd { font: 12px var(--mono); border: 1px solid var(--line); border-bottom-width: 2px; border-radius: 4px; padding: 0 .35em; background: var(--panel); }
.lab { margin: 1.2em 0; padding: 12px; border: 1px solid var(--line); border-radius: 10px; background: var(--panel); font: 14px/1.45 var(--sans); }
.lab .row { display: flex; flex-wrap: wrap; gap: 6px; margin: 6px 0; }
.lab button { font: 13px var(--sans); color: var(--ink); background: var(--paper); border: 1px solid var(--line); border-radius: 99px; padding: 6px 12px; cursor: pointer; }
.lab button.on { background: var(--ink); color: var(--paper); border-color: var(--ink); }
.lab .about { color: var(--muted); min-height: 2.9em; margin: 4px 2px 0; }
.icons { display: grid; grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); gap: 10px; margin: 1.2em 0; }
.icons .ic { padding: 12px; border: 1px solid var(--line); border-radius: 10px; background: var(--panel); font: 13px/1.4 var(--sans); }
.icons .ic .pics { display: flex; flex-wrap: wrap; align-items: flex-end; gap: 10px; margin-bottom: 8px; color: var(--ink); }
.icons .ic .two { display: flex; align-items: flex-end; gap: 6px; }
.icons .ic b { display: block; font-size: 14px; }
.icons .ic p { margin: 3px 0 0; color: var(--muted); }
.icons .ic.picked { grid-column: 1 / -1; border-color: var(--ink); }
.icons .ic.picked .pics { gap: 18px; }
.icons .ic .st { font-size: 11.5px; color: var(--muted); text-align: center; }
.lab .label { font-size: 11.5px; text-transform: uppercase; letter-spacing: .08em; color: var(--muted); margin-top: 8px; }
.counter { display: flex; align-items: center; gap: 12px; font: 15px var(--sans); }
.counter button { font: 600 15px var(--sans); padding: 8px 16px; border-radius: 8px; border: 1px solid var(--line); background: var(--paper); color: var(--ink); cursor: pointer; }
.counter output { font: 600 22px var(--mono); min-width: 2ch; }
.diagram svg { display: block; margin: 0 auto; }
.toc { font: 14.5px/1.5 var(--sans); border: 1px solid var(--line); border-radius: 8px; padding: 8px 14px; background: var(--panel); }
.toc ol { margin: .2em 0; } .toc b { font-size: 12px; text-transform: uppercase; letter-spacing: .08em; color: var(--muted); }
.hbtn { background: none; border: 0; color: var(--muted); padding: 4px; cursor: pointer; }
header .nb-box { min-height: 36px; }
/* the header stays at the top of the screen; the corner of tools/backlink.py is not needed, the header has both */
body > header { position: sticky; top: 0; z-index: 70; background: var(--paper); margin: -18px -26px 0; padding: 6px 26px 0;
  padding-top: max(6px, env(safe-area-inset-top)); }
@media (max-width: 480px) { body > header { margin: -12px -22px 0 -26px; padding-left: 26px; padding-right: 22px; } }
body > header hr { margin: 6px 0 0; }
html { scroll-padding-top: 64px; }
header .back { color: var(--muted); text-decoration: none; white-space: nowrap; } header .back:hover { color: var(--ink); }
header .tools { display: inline-flex; align-items: center; gap: 2px; }
header .hbtn.review { display: inline-flex; align-items: center; justify-content: center; min-width: 40px; min-height: 40px; }
header .hbtn.review svg { width: 21px; height: 21px; }
header .hbtn.review[hidden] { display: none; }
header .hbtn.review[aria-pressed="true"] { color: var(--ink); }
#ca-corner { display: none !important; }
@media (max-width: 480px) { header .nb-box > span:nth-child(2) { display: none; } }
.bs-line { margin: 0; }
h2 .anchor, h3 .anchor { margin-left: .3em; color: var(--line); text-decoration: none; font-weight: 400; }
"""

const bubbleIcon = staticRead("../../../shared/review/icon.svg").strip.replace("#000", "currentColor")

proc useVetrino*(nb: var Nb) =
  ## nimib's default theme, with this page's style inlined and nothing loaded from elsewhere.
  nb.useDefault
  nb.doc.context["stylesheet"] = %("<meta name=\"claude:search\" content=\"An explainer that is also a demo: a nimib page with a source view. Press Source to see every block with the Nim statement that made it, Follow to read the file beside the page, Map for the structure of the page. A notebook inspector, like Observable's pinned cells, for Nim.\">\n<style>" & css & "</style>")
  nb.doc.context["highlight"] = %""
  nb.doc.context["disableHighlightJs"] = %true
  nb.doc.context["favicon"] = %""
  # left: back to the index of the pages; right: the source view's eye, then Bubble Star. The review script
  # (tools/review.py) takes the first [data-review-button] of the page, so this one, not the one in the corner.
  nb.backend.partials["header_left"] = proc (blk: JsonNode, nb: Nb): string {.noSideEffect.} =
    "<a class=\"back\" href=\"https://pietroppeter.github.io/claude-artifacts/\" title=\"All Claude artifacts\">&larr; Claude artifacts</a>"
  nb.backend.partials["header_right"] = proc (blk: JsonNode, nb: Nb): string {.noSideEffect.} =
    "<span class=\"tools\"><span data-sv-eye></span><button type=\"button\" class=\"hbtn review\" data-review-button hidden>" & bubbleIcon & "</button></span>"
