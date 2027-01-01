## A source view for nimib pages: the page, inside out.
## This notebook is an ordinary nimib page. `build.nim` compiles it watched (lib/sourceview.nim),
## and every statement below shows up in the source view with its lines and its blocks.
import std/[strutils, strformat, sequtils, json]
import nimib
import nimib/highlight
import markdown
import tabelline, tabelline/nimib as tabnimib
import nimaki
import style
import icons

nbInit(theme = useVetrino)
nb.doc.context["title"] = %"The page, inside out"

# ---------------------------------------------------------------------------- this page's blocks
func mdRender(text: string): string =
  {.cast(noSideEffect).}: markdown(text, config = initGfmConfig())

# The blocks of this page, made with nimib's newNbBlock. They make nothing where they are
# written: in the source view they are code between blocks, and the blocks they make come later.

newNbBlock(NbTitle):
  title: string
  lede: string
  toHtml:
    &"<h1 id=\"top\">{blk.title}</h1>\n<p class=\"lede\">{blk.lede}</p>"

newNbBlock(NbSection):
  title: string
  level: int
  toHtml:
    let id = blk.title.toLowerAscii.multiReplace((" ", "-"), (",", ""), ("?", ""), ("'", ""))
    &"<h{blk.level} id=\"{id}\">{blk.title}<a class=\"anchor\" href=\"#contents\" title=\"back to the contents\">↑</a></h{blk.level}>"

newNbBlock(NbToc):
  toHtml:
    # the contents are read from the page itself, when it is rendered: every section after this block
    var items = ""
    for b in nb.doc.blocks:
      if b of NbSection and b.NbSection.level == 2:
        let t = b.NbSection.title
        let id = t.toLowerAscii.multiReplace((" ", "-"), (",", ""), ("?", ""), ("'", ""))
        items.add &"<li><a href=\"#{id}\">{t}</a></li>"
    &"<nav class=\"toc\" id=\"contents\"><b>Contents</b><ol>{items}</ol></nav>"

newNbBlock(NbCallout):
  tone: string
  title: string
  text: string
  toHtml:
    &"<div class=\"callout c-{blk.tone}\"><b>{blk.title}</b>{mdRender(blk.text)}</div>"

template nbSection(t: string) = nb.add newNbSection(title = t, level = 2)
template nbSub(t: string) = nb.add newNbSection(title = t, level = 3)
template nbCallout(k, t, body: string) = nb.add newNbCallout(tone = k, title = t, text = body)

newNbBlock(NbFigure):
  svg: string
  caption: string
  toHtml:
    &"<figure class=\"figure\"><div class=\"frame diagram\">{blk.svg}</div><figcaption>{mdRender(blk.caption)}</figcaption></figure>"

newNbBlock(NbListing):
  code: string
  caption: string
  toHtml:
    &"<figure class=\"figure\"><pre><code class=\"nim\">{highlightNim(blk.code)}</code></pre><figcaption>{mdRender(blk.caption)}</figcaption></figure>"

newNbBlock(NbLab):
  toHtml:
    # the buttons are read by the source view's script (lib/sourceview.js): data-launcher, data-mode
    """<div class="lab sv-lab"><div class="label">The launcher</div><div class="row">
<button data-launcher="header">header row</button><button data-launcher="pill">pill</button><button data-launcher="fab">round button</button>
<button data-launcher="edge">edge tab</button><button data-launcher="gutter">gutter dots</button>
<button data-launcher="minimap">minimap</button></div><p class="about" data-launcher-about></p>
<div class="label">The mode</div><div class="row"><button data-mode="page">page</button>
<button data-mode="source">source</button><button data-mode="follow">follow</button><button data-mode="map">map</button></div></div>"""

newNbBlock(NbIcons):
  toHtml:
    # the icons of lib/icons.nim: the one picked first, in both states, then the others
    var h = "<div class=\"icons\">"
    for k, ic in allIcons:
      h.add (if k == 0: "<div class=\"ic picked\"><div class=\"pics\">" else: "<div class=\"ic\"><div class=\"pics\">")
      if ic.closed.len > 0:
        for open in [false, true]:
          h.add "<div class=\"state\"><span class=\"two\">" & svgOf(ic, (if k == 0: 64 else: 48), open) & svgOf(ic, 20, open) & "</span><div class=\"st\">" & (if open: "open" else: "closed") & "</div></div>"
      else:
        h.add svgOf(ic, 56) & svgOf(ic, 20)
      h.add &"</div><b>{ic.key}. {ic.name}</b><p>{ic.why}</p></div>"
    h & "</div>"

proc sliceOf(file, first, last: string): string =
  ## The lines of `file` from the one that holds `first` to the one that holds `last`.
  let lines = readFile(file).splitLines
  let a = lines.find(lines.filterIt(first in it)[0])
  let b = lines.find(lines.filterIt(last in it)[0])
  lines[a .. b].join("\n")

# ---------------------------------------------------------------------------- the page
nb.add newNbTitle(title = "The page, inside out",
  lede = "A source view for nimib pages: every block in place with the Nim that made it, the code between the blocks, the whole file beside the page, and a map of it all.")

nbCallout "try", "Try it first", """
Tap the eye in the header, at the top right. Every statement of this page's Nim file
appears above what it made, and a row opens under the eye. Then try **Follow** (the file beside the page, following your scroll)
and **Map** (the structure of the whole page), and **?** says it all again. On a keyboard: <span class="kbd">.</span> source,
<span class="kbd">f</span> follow, <span class="kbd">m</span> map, <span class="kbd">Esc</span> back to the page.
"""

nb.add newNbToc()

nbSection "What a nimib page is made of"

nbText: """
A nimib page is a Nim program. Its top-level statements run one after the other, and some of them
add **blocks** to the page: `nbText` adds a block of Markdown, `nbCode` a block of code with what it
printed. When the program ends, `nbSave` turns the list of blocks into HTML.

So a statement can make one block, several, or none. This paragraph is one `nbText`: one block.
The four lines below are one statement, a `for`, that makes four blocks:
"""

for (what, made) in [("`nbText`", "a block of Markdown"), ("`nbCode`", "a block of code and its output"),
                     ("`newNbBlock`", "a new kind of block, with its own HTML"), ("`proc`, `import`, `let`", "nothing at all")]:
  nbText &"- {what} makes {made}"

nbText: """
The last line is the interesting one. A page is full of Nim that makes **no block**: the imports,
the helpers, the data read from a file, the definition of a new block. nimib's *Show Source* button,
at the foot of every nimib page since the beginning, shows the whole file at once, away from the
page. The blocks and the code between them are never seen together.

This page tries the other way. Its source view puts each statement **in place**, above what it
made, and shows the statements that made nothing as grey cells between the blocks. The grey cell
just above the title of this page holds the definitions of this page's own blocks (the title, the
sections, these callouts): open it to see where they come from.
"""

nbCallout "idea", "Where the idea comes from", """
[Observable](https://observablehq.com/notebook-kit/kit)'s notebooks are cells, and a cell's
code can be *pinned*, so it shows with its output; in Notebooks 2.0 a cell that displays nothing
shows a small grey `<empty>` in place of its code
([Observable forum](https://talk.observablehq.com/t/try-the-new-observable-today/10698?page=2)).
A nimib page has no cells, but its top-level statements play their part: each statement here is a
cell, pinned all at once by **Source** or one at a time with the gutter dots (section 4).
"""

nbSection "All kinds of blocks"

nbText: """
The rest of this section is a tour of what a statement can make, so that the source view has
something to show. Open **Source** and scroll through it: the colour of each cell says what its
statement made. Blue is text, orange is code, violet is any other block, grey is nothing.
"""

nbSub "Code, and what it printed"

nbCode:
  let lines = nb.doc.source.splitLines
  let makers = lines.filterIt(it.startsWith("nb"))
  echo &"This page is {lines.len} lines of Nim."
  echo &"{makers.len} of them start with `nb`, a rough count of the statements that make blocks."

nbText: """
That count is rough on purpose: it misses the `for` above and the `nb.add` calls, and it would
count a line of a string that starts with `nb`. The map (**Map**, under the eye) counts properly,
because it counts blocks, not lines: it knows which statement made each one.
"""

# a helper for the next blocks: no block of its own
proc fizz(n: int): string =
  if n mod 15 == 0: "FizzBuzz" elif n mod 3 == 0: "Fizz" elif n mod 5 == 0: "Buzz" else: $n

nbCode:
  echo (1 .. 15).mapIt(fizz(it)).join(" ")

nbText: """
The `proc fizz` that this code calls is not in the code block: it is a statement of its own just
above, which makes no block. On the page it is invisible; in the source view it is the grey cell
between the paragraph and the code.
"""

nbSub "A block inside a block"

nbCode:
  # an nbCode is a container: blocks made inside it are its children
  for name in ["nbText", "nbCode"]:
    nbText &"Made inside the code block: a `{name}` mentioned by name."
  echo "and the code block's own output"

nbText: """
Since nimib 0.4, `nbCode` is a container: a block made while its code runs belongs to it. The
chip of that statement says `Code ⊃ Text Text`. Press the chip to see the block as nimib keeps it,
as JSON: the inspector shows its fields (the code, the output) and its children.
"""

nbSub "Code that is shown and not run, and output alone"

nbCodeSkip:
  # nbCodeSkip shows code without running it
  while true: discard "this never ends, and never runs"

nbCapture:
  echo "nbCapture runs code and shows only what it printed."

nbSub "A table"

type Launcher = object
  launcher, where, reach, says: string

let launcherRows = @[
  Launcher(launcher: "header row", where: "header, under the eye", reach: "top, one tap to open", says: "the mode, while the source shows"),
  Launcher(launcher: "pill", where: "bottom, centre", reach: "thumb", says: "the mode, always"),
  Launcher(launcher: "round button", where: "bottom, right", reach: "thumb", says: "source on or off"),
  Launcher(launcher: "edge tab", where: "right edge", reach: "thumb", says: "the mode, sideways"),
  Launcher(launcher: "gutter dots", where: "beside each statement", reach: "a small target", says: "which statements are open"),
  Launcher(launcher: "minimap", where: "right edge, full height", reach: "thumb", says: "where you are in the file")]

let launcherTable = tabella(launcherRows):
  tabHeader("The six launchers", "what each puts in sight, and where")
  colsLabel {"launcher": "launcher", "where": "where", "reach": "reach", "says": "what it says"}
  optCssTheme()
nbTable launcherTable

nbText: """
The rows of that table are a `let` of their own and the table another `let`: two grey cells, then
one violet cell, `nbTable`, which made the table. Data and the block that shows it are apart in the
file, and the source view shows them apart too.
"""

nbSub "A picture the page draws of itself"

proc fileStrip(source: string): string =
  ## Every line of the file as a bar as long as the line, coloured by the statement it belongs to.
  let lines = source.splitLines
  var kind = "g"
  var bars = ""
  for i, line in lines:
    if line.len > 0 and line[0] notin {' ', '#'}:
      kind = if line.startsWith("nbCode") or line.startsWith("nbCapture"): "c"
             elif line.startsWith("nb"): "b" else: "g"
    let k = if line.strip.len == 0: "e" elif line.strip.startsWith("#"): "g" else: kind
    let w = min(line.len, 100) * 3
    bars.add &"<rect class=\"{k}\" x=\"0\" y=\"{i * 3}\" width=\"{max(w, 2)}\" height=\"2\"/>"
  &"<svg class=\"strip\" viewBox=\"0 0 300 {lines.len * 3}\" width=\"150\" role=\"img\" aria-label=\"the lines of this file\">{bars}</svg>"

nb.add newNbFigure(svg = fileStrip(nb.doc.source),
  caption = "**This file, from far away.** A bar for each line, as long as the line: blue where a statement makes text, orange where it makes code, grey for the Nim between blocks. The page drew it from its own source (`nb.doc.source`) when it was built.")

nbSub "A figure that answers"

nbJsFromCodeGlobal:
  import std/dom

nbRawHtml: """<div class="counter"><button id="tap">tap</button><output id="taps">0</output><span>taps, counted by Nim compiled to JavaScript</span></div>"""

nbJsFromCode:
  var taps = 0
  getElementById("tap").addEventListener("click", proc (e: Event) =
    inc taps
    getElementById("taps").innerHTML = cstring($taps))

nbText: """
Three statements make that counter: `nbJsFromCodeGlobal` imports `std/dom` for the browser,
`nbRawHtml` writes the button, and `nbJsFromCode` holds the Nim that nimib compiles to JavaScript
when the page is saved. In the source view the first and the last show as blocks with no visible
output: they made a script.
"""

nbSection "How it works"

nb.add newNbFigure(svg = nimaki.render("""
flowchart TD
  A[index.nim, as written] --> B[parseStmt: its top-level statements]
  B --> C[the same program, with a count of blocks around each statement]
  C --> D[blocks, each tagged with the statement that made it]
  D --> E[HTML with a comment before each statement, and the source map]
  E --> F[the source view, in the browser]
""").svg, caption = "**From the file to the view.** The page is not changed: a second file, `build.nim`, compiles it with the counts added around its statements.")

nbText: """
The notebook does not know it is watched. `build.nim` is two lines, `import sourceview` and
`sourceView("index.nim")`, and the macro `sourceView` reads the notebook, parses it with Nim's own
parser (`parseStmt`, which keeps the line of every statement in the file) and writes the same
program back with two calls around each statement. They read how many blocks the page has before
and after it:
"""

nb.add newNbListing(code = sliceOf("lib/sourceview.nim", "# ---- the counts", "# ---- end of the counts"),
  caption = "**The heart of the macro** (`lib/sourceview.nim`). A statement before `nbInit` runs as it is: there is no page yet to count.")

nbText: """
If statement 12 leaves the page with blocks 7 to 9 that were not there before, statement 12 made them: that is the whole source map. When the notebook calls `nbSave`,
the macro calls `svFinish` in its place, which does three things before saving:

1. it puts an HTML comment, `<!--sv:12-->`, before the blocks of statement 12. A comment is not an
   element, so the page looks exactly the same: CSS rules that join a block to the one after it
   (a code block and its output) still match;
2. it writes the source map as JSON into the page: for each statement its lines, the word it starts
   with, the kinds of the blocks it made, and its code, highlighted by nimib's own highlighter;
3. it adds what each block holds, as nimib serialises it (`jsony`), for the inspector.

In the browser, `lib/sourceview.js` finds the comments, collects the elements between one and
the next, and builds the panels only when they are asked for. The page as it loads is the page
nimib made, with one control more.
"""

nbCallout "how", "Why not ask nimib?", """
nimib already reads the source of each `nbCode` by its lines (that is how it shows the code as
written). It does not keep the lines of the other blocks, nor the statements that make none. If
every block remembered the lines that made it, no macro would be needed and every nimib page would
have this view for free. That is the change this page would propose to nimib (section 8).
"""

nbSection "The launchers"

nbText: """
The view needs a control that is always in sight, and there are many ways to draw one. Six are
built; pick one here and it replaces the header row at once (the page remembers your choice):
"""

nb.add newNbLab()

nbText: """
- **Header row**: the eye, and nothing else, while you read. Open, the header grows a row above
  its line, with *Source*, *Follow*, *Map* and a **?** that explains them. Nothing covers the
  page, and the control is where a reader looks for the page's tools. The default, since
  Pietro's review: the pill came first.
- **Pill**: the four modes at the bottom, in reach of a thumb, with the one in use filled. It says
  where you are and takes one tap to change, and it is always over the text.
- **Round button**: one tap shows the source; the small arrow above it opens the other modes. The
  least in the way, and the slowest to reach *Follow* and *Map*.
- **Edge tab**: three bookmarks on the right edge, written sideways. Always there, never over the
  text, a little hard to read.
- **Gutter dots**: a dot in the margin beside every statement, hollow for the ones that make no
  block, as in a notebook's margin. A tap opens that statement alone. It is the closest to
  Observable's pinned cells, and the dots are small targets on a phone.
- **Minimap**: a strip down the right edge, the page as a column of statements in their colours,
  with a frame where you are. A tap on a segment goes there and opens it. It shows the structure
  even when the source is closed.
"""

nbCallout "ask", "My pick", """
The header row for the modes and the minimap for the structure. They could live together: the
minimap is the one launcher that tells you something before you press it.
"""

nbSection "The four modes"

nbText: """
**Page** is the page as nimib made it. **Source** opens every statement in place: this is the
view for understanding how a page is built, top to bottom. A cell of Nim between blocks longer
than three lines starts folded, with a line that says how many lines it holds; its line numbers
lead to the same lines in the file.

**Follow** puts the whole file beside the page (below it, on a phone) and scrolls it as you
read: the statement of what is on your screen is lit in the file, and what it made is lit on the
page. A tap on a statement in the file takes the page there. It is the view for reading a page and
its source together, as two columns of one text.

**Map** is the page as a list of its statements: their lines, a bar as long as each, what they
made. On top, how much of the file makes text, code, other blocks, or nothing; and which kinds of
block the page uses, how many times. A filter keeps only the statements that make blocks, or only
the ones between. A tap takes the page there.

Every chip of a statement opens the **inspector**: the block as nimib keeps it, as JSON.

**Peek** needs no mode. In *Page*, rest the mouse on a block, or press and hold it with a finger:
a card shows the statement that made it, with its lines and its blocks, and the block gets a frame
in the statement's colour. *open in place* pins it to the page as *Source* would. A scroll, a tap
elsewhere or Esc closes it. Links and buttons keep their own long press, and while the review is
open peek is off, because there a long press selects the text you comment on.
"""

nbSection "On a page it was not made for"

nbText: """
This page was written for the source view, so it is no proof. The real test is a page that knows
nothing about it: [narry's post *A Mandelbrot set without a loop*](narry/index.html), with the same view
added by the same two-line `build.nim`, and its notebook not changed by a byte. It has narry's
own look, header, figures that answer and folds; the source view brings its own colours and sits
on top. Open **Map** there first: the post is a long file, and most of it is text, with the code
that draws the figures between its blocks.
"""

nbCallout "how", "What it took", """
Nothing in the post. The driver has to sit beside the notebook (`docs/devlog/svmandel.nim`), because
a notebook's imports are found from the file that compiles it; and the page is built with
`-d:singleFile` so that it works as one file.
"""

nbSection "What it costs"

# the numbers of this section: data/cost.json, written by cost.nim (it builds cost/tiny.nim twice and reads
# the built pages); each piece gzipped alone (gzip -9), which is what a server sends
let cost = parseFile("data/cost.json")
proc kb(n: JsonNode): string = formatFloat(n.getInt.float / 1000, ffDecimal, 1) & " KB"
proc secs(n: JsonNode): string = formatFloat(n.getFloat, ffDecimal, 1) & " s"
let (tiny, art, nar) = (cost["tiny"], cost["article"], cost["narry"])
let fixedGz = tiny["jsGz"].getInt + tiny["cssGz"].getInt
let times = int(tiny["pageGz"].getInt.float / tiny["plainGz"].getInt.float + 0.5)
let dumpShare = int(100 * art["dumpsGz"].getInt / (art["stmtsGz"].getInt + art["dumpsGz"].getInt))

nbText &"""
The view is paid in bytes, not in time. Every page carries one script and one style, the same on every
page: **{kb(tiny["jsGz"])}** and **{kb(tiny["cssGz"])}** gzipped, about {fixedGz div 1000} KB together. Then comes
the source map, which grows with the file: **{kb(art["dataGz"])}** for this page's {cost["lines"]["article"]} lines,
{kb(nar["dataGz"])} for the narry post, {kb(tiny["dataGz"])} for a page of three blocks. The markers
are a few bytes each ({art["markers"]} on this page).
"""

type CostRow = object
  page, nimib, view, share: string

let costRows = @[
  CostRow(page: &"a small page, {cost[\"lines\"][\"tiny\"]} lines (cost/tiny.nim)", nimib: kb(tiny["plainGz"]),
    view: kb(tiny["viewGz"]), share: &"{int(100 * tiny[\"viewGz\"].getInt / tiny[\"pageGz\"].getInt)} %"),
  CostRow(page: &"this page, {cost[\"lines\"][\"article\"]} lines", nimib: kb(%(art["pageGz"].getInt - art["viewGz"].getInt)) & " (about)",
    view: kb(art["viewGz"]), share: &"{int(100 * art[\"viewGz\"].getInt / art[\"pageGz\"].getInt)} %"),
  CostRow(page: "narry's Mandelbrot post", nimib: kb(%(nar["pageGz"].getInt - nar["viewGz"].getInt)) & " (about)",
    view: kb(nar["viewGz"]), share: &"{int(100 * nar[\"viewGz\"].getInt / nar[\"pageGz\"].getInt)} %")]

let costTable = tabella(costRows):
  tabHeader("What the source view weighs", "gzipped; the page without the view is the whole page less the view's pieces, except for the small page, built both ways")
  colsLabel {"page": "page", "nimib": "without the view", "view": "the view", "share": "of the whole page"}
  optCssTheme()
nbTable costTable

nbText &"""
In time it costs nothing that can be measured. Compiled from scratch and run, the small page takes
{secs(tiny["buildPlain"])} as nimib makes it and {secs(tiny["buildWatched"])} watched; this page
{secs(cost["build"]["articlePlain"])} and {secs(cost["build"]["articleWatched"])} (Nim {cost["nim"].getStr}, in the cloud
sandbox that builds these pages, {cost["measured"].getStr}). The differences go either way from one run to the next:
the macro only adds two counts around each statement, and nimib already kept the source.

**If nimib did this by default**, as it is now, a small page would weigh {times} times
what it weighs today: the fixed {fixedGz div 1000} KB are the problem, not the map. Three changes would make it cheap:

1. **The script and the style in one file** beside the pages, or where nimib already takes highlight.js
   from. A reader's browser fetches it once for a whole site; a page carries only a link.
2. **The source map fetched when the eye is first tapped**, as a file beside the page. A reader who
   never opens the source pays nothing, and every page pays one link and its markers.
3. **The blocks for the inspector on request**: they are {dumpShare} % of this page's map.

The price is that a page is no longer one file: a claude.ai artifact, a page sent by mail, a page read
offline want everything inside, as these pages have it. So the default in nimib would be the light
one, with the view outside the page, and everything inline as an option, as narry's `-d:singleFile`
already does for its own scripts. With blocks that remember their lines (section 8), the macro would go too.
"""

nbCallout "ask", "My pick", &"""
In nimib, on by default in the light form (a link, a lazy map, no inspector unless asked); inline,
as here, with an option. In the pages of Nim Go Wild, inline, as now: {kb(art["viewGz"])} gzipped for a
page that explains itself is a price worth paying.
"""

nbSection "What could come next"

nbText: """
This is a view, not an editor, as asked. What would make it more:

1. **Blocks that remember their lines, in nimib.** A field for the source position of every
   block, filled by the templates that make blocks, and the statements between them kept in the
   document. Then the source view needs no macro and works on every nimib page, and other tools
   can use the map (a linter that finds a block made twice, a diff of two versions by block).
2. **An edit mode, with a nimib server.** The panels are where an editor would go: change a
   statement, send it, get back the blocks it makes. The source map already says which blocks to
   replace.
3. **The source view in a book.** nimibook's pages are nimib pages: the launcher could sit beside
   the book's own controls.
"""

nbSection "An icon for the source view"

nbText: """
To sit in a page's header, as a fourth tool beside the contents, Bubble Star and the repository, the
view needs a small picture. We drew ten, and picked **A**: an eye in angle brackets, closed while you
read the page and open while its source shows. It is in the header of this page and of the narry
post: tap it to open the source, tap again to close it. Each is drawn on a 24 by 24 grid with one
stroke width, large and at the size of a header tool:
"""

nb.add newNbIcons()

nbText: """
The first four are variations on the eye: in curly braces it is more like Nim, whose pragmas use
them, and busier; with a star it joins Bubble Star's family, and the star is lost when small. The
last six came first: they say more about the mode, and say it less clearly at 20 pixels.
"""

nbSection "Sources"

nbText: """
- [nimib](https://github.com/pietroppeter/nimib), at the commit narry's pages use (`7118b3a`):
  `newNbBlock`, the containers of 0.4, `getCode` in `sources.nim` (how nimib reads a block's lines),
  `jsons.nim` (how a block becomes JSON), and the *Show Source* button of the default theme.
- [Observable Notebook Kit](https://observablehq.com/notebook-kit/kit): pinned cells; and the
  forum post where Notebooks 2.0 shows `<empty>` for a cell with no output:
  [Try the new Observable today](https://talk.observablehq.com/t/try-the-new-observable-today/10698?page=2).
- [narry](https://github.com/pietroppeter/narry)'s pages, for the idea of a page that shows how it
  was made (its *How this picture was made* folds, its notebook in the footer), and for the
  dependencies this page is built with.
- [tabelline](https://github.com/pietroppeter/tabelline) drew the table, [nimaki](https://github.com/pietroppeter/nimaki) the diagram.
- This page's own files: `index.nim` (the page), `build.nim` (two lines), `lib/sourceview.nim`
  (the macro and the source map), `lib/sourceview.js` and `lib/sourceview.css` (the view), `lib/style.nim` (the look).
"""

nbSave
