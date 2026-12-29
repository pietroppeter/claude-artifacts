## narry, in clay: claymation (fournarin, #1 on Hacker News on 28 Dec 2026) driven from Nim.
## A wrapper (plastilina.nim) binds the JavaScript clay kit for `nim js`; three scenes for the narry
## announcement are rendered headless into films, and a playground runs live: buttons call narry,
## the clay snowballs hop to the new array.
## Build: sh deps.sh && nim r make.nim films && nim r -d:release index.nim   (from this folder; writes ../index.html)
import std/[os, strutils, strformat, json, math]
import nimib
import tabelline, tabelline/nimib
import narry
import lib/[blocks, toc]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)

nbInit
nb.doc.filename = src.parentDir / "index.html"
nb.title = "narry, in clay"
nb.useSnowStyle
nb.doc.context["stylesheet"] = newJString("""<meta name="claude:search" content="An explainer page that drives claymation, a three.js kit for stop-motion clay scenes, from Nim: a small Nim wrapper, three snowy films for the launch of narry (an array library for Nim) with clay letters, a snowman, snowballs with eyes that hop to where an array transpose or reshape puts them, and a snow crystal sculpted from a Nim distance function. A live playground lets you press buttons that call narry and watch the clay balls rearrange.">""" & nb.doc.context["stylesheet"].getStr)
nbReview(tpage = "narry-in-clay", tsource = "narry-in-clay/src/index.nim")

const
  repo = "https://github.com/fournarin/claymation"
  site = "https://fournarin.github.io/claymation/"
  hn = "https://news.ycombinator.com/item?id=51090336"
  narrySite = "https://pietroppeter.github.io/narry/"
  narryRepo = "https://github.com/pietroppeter/narry"
  sideQuests = "https://pietroppeter.github.io/narry/side-quests/"
  valley = "https://pietroppeter.github.io/narry/devlog/drawing-with-distances/"
  crystals = "https://pietroppeter.github.io/narry/devlog/how-snow-crystals-grow/"
  surfaceNets = "https://0fps.net/2012/07/12/smooth-voxel-terrain-part-2/"


let outDir = src.parentDir / "out"
let kitCommit = readFile(src.parentDir / "kit" / "COMMIT").strip

proc kb(path: string): string =
  let b = getFileSize(path)
  if b > 1_000_000: &"{b.float / 1e6:.1f} MB" else: &"{b div 1000} KB"

proc filmSeconds(name: string): string =
  ## The wall time of a film's render, as make.nim measured it.
  for line in readFile(outDir / "film-times.txt").splitLines:
    let parts = line.split(' ')
    if parts.len == 2 and parts[0] == name: return $int(round(parseInt(parts[1]).float / 1000)) & " s"
  "?"

proc stat(name, key: string): string =
  ## A line of the kit's `--stats` for a scene, such as "build" or "triangles".
  for line in readFile(outDir / name & "-stats.txt").splitLines:
    if line.strip.toLowerAscii.startsWith(key): return line.strip
  ""

proc slowest(name: string): string =
  ## The time of the slowest piece to sculpt in a scene, from the kit's `--stats`.
  let lines = readFile(outDir / name & "-stats.txt").splitLines
  for i, line in lines:
    if line.startsWith("slowest"): return lines[i + 1].strip.split(' ')[0] & " s"

let
  crystalSlowest = slowest("crystal")
  letterSlowest = slowest("title")

let lineCount = proc (path: string): int = source(path).splitLines.len

# ====================================================================== top
nbText: """
# narry, in clay <span class="flake">❄</span>
"""

nbLede &"""
Yesterday a clay kit for three.js went to the top of Hacker News: [claymation]({repo}). Every
shape is made in code, so a scene is a program. Here it is driven from Nim, for a playful
announcement of [narry]({narrySite}): a clay title with a snowman, 24 snowballs that hop to wherever
an array operation puts them, a snow crystal that is only a Nim function, and a playground where
you press narry and the clay follows.
"""

nbFilm("title", "`scenes/title.nim`: rolled clay letters, firs, a snowman with a porphyry scarf, snow on twos. Rendered headless in the cloud with the kit's own command line.")

nbPrompt("Pietro", "29 Dec 2026", &"""
[{repo}]({repo}) Wow, this is so cool. Go wild, nimib, whatever. [...] show me also the code in
some ways. Show me what it takes, what kind of control we can have on this kind of things. I guess
the first thing, this is a JS library. Let's do a wrapper in nim [...]

Try to do something playful for the narry announcement [...] which has a snow theme. It has arrays.
""")

nbTldr &"""
- **claymation** ([repo]({repo}), [site]({site})) is a JavaScript kit, MIT, by fournarin and 30
  contributors: shapes are signed distance functions, sculpted into lumpy meshes with thumb dents,
  shaded as waxy plasticine under a lamp and a macro lens, posed twelve times a second. A scene is a
  module that exports `meta` and `build`. Number one on [Hacker News]({hn}) on 28 December 2026.
- **The wrapper** is one Nim file, [plastilina](#a-wrapper-in-nim-plastilina), about 200 lines:
  `importjs` for the kit's calls, and one `{{.emit.}}` that writes the module's two exports. `nim js`
  then turns a Nim file into a scene that both the headless renderer and a web page load.
- **Three films**, all in Nim: the title, the [array dance](#the-snowballs-are-an-array) where
  narry computes where each ball goes (`A.T`, `reshape`, `flip`), and a [crystal](#a-crystal-that-is-only-nim)
  whose shape is a Nim proc, not the kit's.
- **Music**, synthesized in Nim from the scenes' own timing: in the dance every ball [plays its own
  note](#the-music-also-in-nim) as it lands. Tap ♪ Sound on.
- **Control**: from tweaking `meta` to writing your own distance functions and keeping state in
  Nim. The [playground](#play-with-the-array) is the far end: Nim owns the array, the buttons and
  the scene. What it costs, in lines, bytes and seconds, is [in a table](#what-it-takes).
"""

nbTocHere

# ====================================================================== claymation
nbText: &"""
## What claymation is

A real clay model reads as clay because of four things together, and the kit's
[skill file]({repo}/blob/main/skills/claymation/SKILL.md) is a good read on why: lumpy, pressed
shapes whose joins melt; a matte, waxy material that lets a little light in at the edges; stop-motion
time, twelve poses a second, with the whole surface shifting a hair between frames ("the boil"); and a
miniature set, with a sweep of paper, a warm lamp and a lens that keeps only a band in focus.

The kit does the last three. You do the first: every piece is a **signed distance function**, a
function that says how far a point is from the surface, negative inside. `sd.sphere`, `sd.capsule`,
`sd.box` and a dozen more make shapes; `op.blend` melts them together, `op.carve` scoops one out of
another. `kit.piece(shape, box, colour)` then samples the function on a grid inside the box, builds a
mesh with [Surface Nets]({surfaceNets}), presses lumps and thumb dents into it and bakes the contact
shading. Words come from `kit.text`, eyes from `kit.eye`, hops from `kit.hop`.

A scene is a plain ES module:

- `meta`: seconds, light (`studio`, `snow`, `candle`...), the backdrop, the lens.
- `build(ctx)`: sculpts the pieces into `ctx.scene`, frames `ctx.camera`, and returns `update(t)`,
  which poses everything for the time `t`. For a loop it is a pure function of `t`; for a game it can
  keep state, and the stage calls it frame after frame.

The same file plays in a page (`mountStage` on a canvas) or renders to MP4, WebP or GIF from the
command line, headless, with no browser: three.js 0.162 on the `gl` package. That is how the films on
this page were made, on a cloud machine with no GPU.
"""

nbText: &"""
### What Hacker News said

The [thread]({hn}) (873 points) split in a familiar way. On one side, delight: parents whose children
played with it and then [went on to real clay]({hn}), a five-year-old's review ("fun as hell"), and the
drawing tool's UX called "nothing short of delightful". On the other, the soul question: claymation was
always about the hundreds of hours of loving craft, and this breaks that link. Some looked closer: the
motion is "too perfect", "fingerprints in the clay would add to the realism", the narrow pieces would fall
over in real life.

The comment that matters most for this page came from someone answering the "just use a video model"
question: the point of the kit is that **a scene is source code**, so it can be edited, reused and built
on: libraries of characters, of props. That is exactly the door a Nim wrapper walks through.
"""

nbNote(nkIdea, """
Clay that is code has one more property a video model lacks: it can be **driven by data**. Below, the
positions of the snowballs are not keyframes anyone animated; narry computes them, and the clay
only follows.
""")

# ====================================================================== the wrapper
nbText: """
## A wrapper in Nim: plastilina

*Plastilina* is Italian for plasticine. The plan is the smallest one that works: Nim's JavaScript backend
compiles a scene file to JavaScript, and the kit's functions are bound with `importjs`, so a Nim call
turns into the very JavaScript call a hand-written scene would make. The kit and three.js are handed to
`build` in `ctx`; the wrapper keeps them in two module globals, so the bindings can name them.
"""

nbFile("`plastilina.nim`: shapes and operators are one line each", "nim",
  source("plastilina.nim").lines("# ---- shapes: kit.sd", "proc capsuleJs"))

nbText: """
The only part that is not a binding is the end of a scene: an ES module needs `export const meta` and
`export function build`, and Nim's JavaScript backend has no `export`. A top-level `{.emit.}` writes them,
with Nim's symbols spliced in by backticks:
"""

nbFile("`plastilina.nim`: `clayScene` writes the module's exports", "nim",
  source("plastilina.nim").lines("template clayScene", "{.emit: \"export"))

nbText: """
So a scene ends with `clayScene(meta(...), build)`, and `nim js -o:title.mjs scenes/title.nim` makes a
file the kit's command line renders like any of its own: `node scripts/render.mjs title.mjs --mp4`.
"""

nbNote(nkNim, """
Four things bit, each worth knowing for any Nim to JavaScript wrapper:

- **Nim's `array[N, float]` becomes a `Float64Array`**, not an `Array`. The kit checks
  `Array.isArray(bounds)` before it sculpts in WebAssembly, and a typed array would silently send every
  piece down the slower path. The wrapper converts every box and point to a `seq`, which is a plain `Array`.
- **`@` in an `importjs` pattern means "all the arguments"**, also inside a string: the address
  `claymation@1.6.0` turned into `claymationscene_16777519, document...`. The address went into a constant
  of its own.
- **Closures made in a loop share one environment.** Ten buttons, each with its own label, all did what
  the last one does, until `capture label, f:` from `std/sugar`.
- **The npm release is behind.** The `snow` light, which keeps white clay white, came after 1.6.0 (pull
  request #170), and 1.6.0 reads the name "snow" as a list of colours "s", "n", "o", "w". The page carries
  its own copy of the kit, at a pinned commit.
""")

# ====================================================================== title
nbText: """
## The title

The film at the top. The word is `text("NARRY", ...)`, one mesh per letter, so each letter can hop on its
own; the snowman is three spheres melted with `blend`, two `eye`s, a carrot `capsule` and a `torus` scarf.
The snow is one flake sculpted once and cloned forty times: each falls from its own height one or two
times a loop, so after four seconds every flake is back where it started and the loop closes.
"""

nbFile("`scenes/title.nim`: the snowman, then the pose", "nim",
  source("scenes/title.nim").lines("# A snowman", "head.add piece(capsule"))

nbFile("`scenes/title.nim`: `update(t)`, a pure function of the time", "nim",
  source("scenes/title.nim").lines("live(proc (t: float)", ", fit)"))

nbFile(&"`scenes/title.nim`, all {lineCount(\"scenes/title.nim\")} lines", "nim", source("scenes/title.nim"), tfolded = true)

# ====================================================================== dance
nbText: """
## The snowballs are an array

Twenty-four snowballs with eyes, coloured from blue glass through porphyry to gold, so you can see which
value each one is. They start as `A = arange(24.0).reshape([4, 6])`. Then narry transposes, reshapes and
flips the array, and each ball hops to wherever its value went.
"""

nbFilm("dance", "`scenes/dance.nim`: A, then A.T, a reshape to 3 by 8, a flip along the rows, and back. The captions are replacement pieces: one is shown at a time.")

nbText: """
The whole trick is one function. Where does ball `k` go when the balls are laid out as an array `m`?
Wherever the value `k` is in `m`. `argsort` of the flattened array answers that for every ball at once:
"""

nbCode:
  let A = arange(24.0).reshape([4, 6])
  echo A.T
  let at = argsort(reshape(A.T, [-1]))   # at[k]: the place of value k, in reading order
  echo at

nbText: """
Ball 1 is at place 4 of `A.T`: row 1, column 0. Then broadcasting turns places into positions on the tray,
for all the balls in one line each. This runs inside the scene, compiled to JavaScript; the same code ran
just above, natively, to print those arrays while this page was built.
"""

nbFile("`snowballs.nim`: narry says where", "nim", source("snowballs.nim").lines("proc places", "for k in 0 ..< xs.len"))

nbFile("`scenes/dance.nim`: each ball sets off a little after the one before it", "nim",
  source("scenes/dance.nim").lines("live(proc (t: float)", ", fit)"))

nbFile(&"`scenes/dance.nim`, all {lineCount(\"scenes/dance.nim\")} lines, and `snowballs.nim`", "nim",
  source("scenes/dance.nim") & "\n\n# ---- snowballs.nim\n" & source("snowballs.nim"), tfolded = true)

# ====================================================================== crystal
nbText: &"""
## A crystal that is only Nim

The kit's shapes are JavaScript functions, but a shape is just `(x, y, z) => distance`, and a Nim
`proc (x, y, z: float): float` compiles to exactly that. So the crystal below uses none of the kit's
shapes: it is a Nim function. It folds the plane into one twelfth of a circle, so one arm with three
pairs of branches draws all six arms, mirrored; then it turns the flat shape into a slab with rolled
edges. narry's own [snow crystals]({crystals}) grow by physics; this one grows by **replacement**, the
way real stop motion does it: six crystals, each a little bigger, are sculpted once, and each frame shows
one of them.
"""

nbFilm("crystal", "`scenes/crystal.nim`: six replacement crystals on a blue-glass stand, and ball number 0, watching.")

nbFile("`scenes/crystal.nim`: the distance function", "nim",
  source("scenes/crystal.nim").lines("func crystal", "hypot(max(d + rim"))

nbNote(nkCareful, &"""
This is where control has a price. The kit's shapes carry a small tree of what they are, so the kit can
compile a whole piece to WebAssembly SIMD and sculpt it in parallel; a Nim proc is opaque to it and gets
sampled in plain JavaScript, one point at a time. The kit's `--stats` shows what that costs: the biggest
crystal takes {crystalSlowest} to sculpt, a clay letter of the title about {letterSlowest}. For six crystals it
does not matter (the whole scene builds in {stat("crystal", "build").split(',')[0].replace("build ", "")}); for a whole set of
custom shapes it would, and the fix would be to give plastilina shapes a tree
too, which Nim's macros make easy: build the same node tree the kit's `sd` functions build.
""")

nbFile(&"`scenes/crystal.nim`, all {lineCount(\"scenes/crystal.nim\")} lines", "nim", source("scenes/crystal.nim"), tfolded = true)

# ====================================================================== playground
nbText: """
## Play with the array

The far end of control: one Nim file is the scene and the page around it. It holds `m`, a narry array;
each button calls narry on it, and the clay snowballs hop from where they are to where `m` now puts them.
The scene is not a loop any more (`loop = false`), so `update` keeps state: where each ball set off, where
it goes, when the move began. Moves compose: try `m.T`, then `flip`, then `roll`, then a random
`permutation` and `sort` to put the rows back in order.
"""

nbStage()

nbNote(nkCareful, """
It sculpts in your browser when you press the button, a few seconds on a phone, and the GPU then draws
the clay twelve times a second. The kit lowers the resolution on its own if frames run late.
""")

nbFile("`app/play.nim`: the moves are narry calls", "nim", source("app/play.nim").lines("# The buttons", "(\"A\", proc"))

nbFile(&"`app/play.nim`, all {lineCount(\"app/play.nim\")} lines", "nim", source("app/play.nim"), tfolded = true)

# ====================================================================== what it takes
nbText: """
## What it takes

All of it, measured while building this page. The lines are Nim; the bytes are the JavaScript `nim js`
wrote; the render is the kit's command line on a cloud machine with four cores and no GPU, 1280 by 720,
24 frames a second (twelve poses, each shown twice).
"""

proc costs(): Tabella =
  type Row = tuple[what, nim, js, render: string]
  var rows: seq[Row] = @[
    ("plastilina (the wrapper)", $lineCount("plastilina.nim") & " lines", "", ""),
    ("title film, 4 s", $lineCount("scenes/title.nim") & " lines", kb(outDir / "title.mjs"), filmSeconds("title")),
    ("snowball dance, 6 s", $(lineCount("scenes/dance.nim") + lineCount("snowballs.nim")) & " lines", kb(outDir / "dance.mjs"), filmSeconds("dance")),
    ("crystal, 6 s", $lineCount("scenes/crystal.nim") & " lines", kb(outDir / "crystal.mjs"), filmSeconds("crystal")),
    ("playground", $lineCount("app/play.nim") & " lines", kb(src.parentDir / "play.js"), "live"),
    ("music, all three films", $lineCount("music.nim") & " lines", "", "< 1 s")]
  tabella(rows, rownameCol = "what"):
    optCssTheme()
    optRowStriping()
    tabHeader "Nim, JavaScript and render time", "each scene, and the wrapper they share"
    colsLabel {"nim": "Nim", "js": "JavaScript", "render": "Render"}

nbTable costs()

nbText: &"""
Two numbers stand out. A scene without narry is about 40 KB of JavaScript, most of it Nim's own runtime.
A scene with narry is about 3 MB (300 KB compressed): narry brings its whole dispatch, every dtype and
every function the Array API has, and `nim js` keeps what it cannot prove unused. For a page hero on
narry's site that is a reason to render the dance to a film and keep the live title. Sculpting is quick (each scene builds in under half a second);
rendering is the slow part, close to a second a frame on CPU, where a laptop with a GPU does a still in
about half a second by the kit's own count, and a page plays live.

### How much control

From the least to the most, each step above uses the one before:

1. **The kit's own knobs**, from Nim: `meta(light = "snow", blur = 1.4)`, the colours, `hop` and `squash`.
2. **The kit's shapes, composed in Nim**: `blend(0.12, sphere(...), sphere(...))`. Nim types check the
   calls; the shapes stay fast.
3. **Your own shapes**: any Nim proc of `(x, y, z)` is a shape, like the crystal. Slower, unlimited.
4. **Data drives the motion**: narry decides where things go, and the scene follows. The array is the
   storyboard.
5. **State and interaction**: the playground keeps state in Nim and takes input from the page.

The next step, not taken here, would be to bring the kit's core into Nim: sampling a distance function
on a grid is an array operation, so narry could hold the grid (as the [valley drawn with distances]({valley})
already does), and Surface Nets on a narry array would give the mesh natively, with no browser and no
Node. Then a Nim program could sculpt the clay, and only the drawing would stay in three.js.
"""

nbText: """
## The music, also in Nim

Every film has its own music, and it is not a track laid on top: `music.nim` synthesizes it from the
scenes' own timing, with no samples and no libraries, and writes a WAV that `make.nim` puts into the
MP4. A bell (two sines, one modulating the other, fading) plays each letter of the title as it hops,
N, A, R, R, Y going up a pentatonic scale; sleigh bells are a burst of high partials; a soft bass marks
the bars. In the dance each arrangement is one bar of 3/4, and **every ball plays its own note as it
lands**, pitched by its value: `A` is heard as a run going up, and after a transpose or a flip you hear
the same 24 notes in a new order. The crystal chimes once for each replacement piece, the watcher's
hops are two boings, and the notes fall back as it melts.
"""

nbFile("`music.nim`: the dance, heard", "nim", source("music.nim").lines("proc dance", "for k in 0 ..< 3"))

nbText: """
Each loop ends where it starts: the last notes ring past the end, and `wrap` folds that tail back onto
the beginning, so a film can play on a loop with no gap or click. Tap **♪ Sound on** on any film.
"""

nbFile(&"`music.nim`, all {lineCount(\"music.nim\")} lines", "nim", source("music.nim"), tfolded = true)

nbText: &"""
## For the narry announcement

Some ways these could be used, all cheap now that the scenes exist:

- **A hero for narry's home page**: the title scene live, with `mountStage(... clear: true)` so the
  clay floats on the page's own colour, 40 KB of scene plus the kit and three.js (about 240 KB).
- **A side quest**: "[Side quests]({sideQuests})" already has a snow globe and crystals; the snowball
  dance is one more, and it explains `reshape` and `.T` better than a diagram.
- **The playground on the guide's page about views and reshaping**, where the buttons are the code of the page.
- **A short film for the post**: the three films cut together with their music, below, 20 seconds and
  1 MB, made by `make.nim` with ffmpeg.
"""

nbFilm("launch", "The launch film: the title twice, the snowball dance, the crystal.")
nbSoundButtons()

nbText: &"""
## Sources

- claymation: [repository]({repo}) (MIT; the copy in `kit/` is at commit `{kitCommit.substr(0, 6)}`), [site]({site}), its
  [skill file]({repo}/blob/main/skills/claymation/SKILL.md) and [Hacker News thread]({hn}).
- narry: [site]({narrySite}), [repository]({narryRepo}). The colours are narry's "Tessere".
- This page's sources are in `narry-in-clay/src/` of this repository: the wrapper, the scenes, the
  playground, `make.nim` that builds and renders them, and this nimib page.
"""

nbSave
addToc(nb.doc.filename)
