## nimshot: Bloodshot films written in Nim, and in Python and TypeScript through Nim, with the
## scenes for narry's announcement. Split from the blood-bloodshot study on 29 Dec 2026.
## Build: sh deps.sh && nim r -d:nimibQuiet index.nim   (writes ../index.html; see README.md)
import std/[os, strformat, strutils]
import nimib
import tabelline, tabelline/nimib
import nimaki
import lib/[style, blocks]
import review          # tabelline's review mode, from claude-artifacts shared/review (unchanged copy)

nbInit
nb.doc.filename = currentSourcePath().parentDir.parentDir / "index.html"
nb.title = "nimshot: Bloodshot films from Nim, Python and TypeScript"
nb.useExplainerStyle
nbReview(tpage = "nimshot", tsource = "nimshot/src/index.nim")

const
  shot = "https://github.com/anomalyco/bloodshot"
  study = "https://pietroppeter.github.io/claude-artifacts/blood-bloodshot/"

template chap(tid, ttitle, tspan: string) = nbChapter(tid, ttitle, tspan)

template nbDiagram(tcaption, tmermaid: string) =
  ## A diagram written as Mermaid text, drawn at build time by nimaki in the page's colours.
  nbRawHtml "<figure class=\"fig\">" & render(tmermaid).svg & "<figcaption>" & tcaption & "</figcaption></figure>"

# The films' sources, read at compile time, shown in pieces in the code chapters.
const
  filmSrc = staticRead("../../blood-bloodshot/src/narry_snow.blood")
  shotSrc = staticRead("nimshot/nimshot.nim")
  titleSrc = staticRead("nimshot/narry_film.nim")
  opsSrc = staticRead("nimshot/narry_ops.nim")
  playerSrc = staticRead("nimshot/nimfilm.blood")
  pySrc = staticRead("pyshot/narry_title.py")
  shotPySrc = staticRead("pyshot/shot.py")
  bridgeSrc = staticRead("pyshot/pybridge.nim")
  tsSrc = staticRead("tsshot/narry_title.ts")
  tsApiSrc = staticRead("tsshot/tsshot.ts")
  tsBridgeSrc = staticRead("tsshot/tsbridge.nim")

proc between(a, b: string; src = filmSrc): string =
  ## Lines of `src` from the first one starting with `a` up to (not including) the one starting with `b`.
  var on = false
  for line in src.splitLines:
    if not on and line.startsWith(a): on = true
    elif on and line.startsWith(b): break
    if on: result.add line & "\n"
  result = result.strip(leading = false)


nbText: "# nimshot: Bloodshot films from Nim, Python and TypeScript"

nbLede: &"""
[Bloodshot]({shot}) is Anomaly's film studio where a film is a program, written in Blood. This page
is what came after [studying Blood and Bloodshot]({study}): **nimshot**, a small Nim library that lets
you write that program in Nim, and through Nim in Python and TypeScript, with scenes for the narry
announcement made along the way. Every film here was rendered in a Linux cloud container.
"""
nbVersion(1, "29 Dec 2026")

nbTldr: &"""
- **You can write a Bloodshot film in Nim.** [nimshot](#nimshot) is a Nim library plus one generic
  Blood player: your `draw(t)` says what is where at each instant, and Bloodshot still does motion
  blur, its frame verifier, sound and encoding. The snowy narry title is [73 lines of Nim](#nimcode)
  instead of 176 of Blood.
- **For the narry announcement**, a [15 s scene](#scenes) in Nim: transpose, broadcast and sum on a
  4 x 8 array of snow, then the name. The verifier passed it on the first run.
- **Python and TypeScript come through Nim.** [pyshot](#python) (nimpy) and [tsshot](#typescript)
  (QuickJS inside the Nim library) make the same title from Python and TypeScript, with the same
  frames. Nobody had bound Bloodshot to another language before; [which way is best](#pyways)
  depends on whether Nim users share the library.
- **Announcing it** is worth doing [after three fixes](#announce): a name that is not "Bloodshot
  for ...", one command to render, and paths and gradients. About a session each.
- How Blood, Bloodshot, Unison and Effect fit together, and what Nim can learn from them, is in
  the [study]({study}).
"""

nbToc @[
  ("nimshot", "Films in Nim: nimshot"),
  ("nimcode", "The same title, in Nim"),
  ("scenes", "More for the announcement"),
  ("player", "How the Blood side works"),
  ("python", "Films in Python, through Nim"),
  ("pyways", "Bloodshot for Python: which way?"),
  ("typescript", "Films in TypeScript, through Nim"),
  ("announce", "Announcing it?"),
  ("launch", "Toward a narry launch video"),
  ("sources", "Sources"),
]

# =========================================================================================== 6c
chap("nimshot", "Films in Nim: nimshot", "a Nim wrapper for Bloodshot, 29 Dec 2026")

nbText: """
Can Blood and Nim talk? Yes, through C, which both speak well. Blood calls C with an
`extern service` (a block of function signatures, each bound to a C symbol), and Nim can build
itself into a C static library with exported functions. So the wrapper is two small pieces:

- **nimshot.nim**, a Nim library. A film is a Nim proc `draw(t)` that, for an instant `t` in
  seconds, calls `panel`, `disc` and `text`. nimshot collects those shapes in a list and hands the
  list to C callers.
- **nimfilm.blood**, one generic Blood film (the *player*). It knows nothing about snow or
  arrays: it asks Nim for the shapes and draws them with Bloodshot's own panels and text.

Bloodshot still does all the hard parts: motion blur, the verifier, the sound synthesis and
mastering, the encoding. Nim only says what is where, when. Here is the path from your Nim file to
an mp4:
"""

nbDiagram("From a Nim film to an mp4. Python and TypeScript films join at the static library (below).", """
flowchart TD
  F["film.nim: draw(t)"] -->|nim c --app:staticlib| L["libnimfilm.a: nine bloodshot_nf_* C functions"]
  L -->|linked by a one-word package.blood patch| P["nimfilm.blood, the generic player"]
  P -->|asks Nim for every shape, 240 times a second| T["a tape of shapes"]
  T --> V{"verifier: clip, teleport, pop-in, blur"}
  V -->|CLEAN| R["render: motion blur, sound, encoding"]
  V -->|a frame number and a fix| F
  R --> M["film.mp4"]
""")

nbText: """
Each step is one command in [build.nims](#nimcode) (`nim e build.nims narry_ops render`). The
one rough edge: in Bloodshot 0.1 a film must live inside a Bloodshot checkout, and the C library
has to be named in Bloodshot's own package file. Both are fine for a fork; an upstream "extra
libs" field would make it clean.
"""

nbNote(nkNim2, """
Nothing here needs Nimony or anything unusual: Nim 2 with `--mm:arc` builds the library, and
`NimMain()` runs once, when Blood calls `bloodshot_nf_init`, which executes the film module's top
level (declaring labels, scheduling sounds, registering `draw`). The same file would compile with
Nimony once its `exportc` and static-library output are in place.
""")

# =========================================================================================== 6d
chap("nimcode", "The same title, in Nim", "narry_film.nim, 73 lines")

nbText: """
The snowy title from [the Blood chapter](#code), rewritten with nimshot. Same timings, same
colours, same sound, and the verifier gives the same result (one "jiggle" at frame 18, as for the
Blood version, so that one is in the motion itself, not in either language). The frames are
compared, with a Python version too, in [Films in Python](#python).
"""

nbText: """
**Why it reads easier.** The Blood version spends many lines on things that are not the film:
nanosecond `u64` times (`bloodshot.ms(1200)`, `.to_f64().to_f32()`), a `Painter` impl with
`mut stage, mut v`, a `build_scene` that measures text and builds a sound track, a `run` that
parses the CLI. In Nim the time is a `float` of seconds, text centring is one call, and all the
plumbing lives once in nimshot and the player. Here are the hero flakes, first in Blood:
"""
nbBlood between("            // Hero flakes", "            // Title lands")
nbText: "and in Nim:"
nbText: "```nim\n" & between("  for i in 0 ..< Rows * Cols:", "  let titleAt", titleSrc) & "\n```"

nbText: """
The whole Nim film, top to bottom. **Setup:** sizes, colours, and the two lines of text.
`label` declares text before the first frame, because Bloodshot measures it in the real font
(Inter) and tells Nim the width, so `textCentered` can centre it.
"""
nbText: "```nim\n" & between("import std/math", "proc slot", titleSrc) & "\n```"

nbText: """
**Where things are**, as pure functions of time, exactly as in Blood: `slot` is a cell's place in
the 4 x 8 array, `landAt` when it lands (from beat 3, one every 50 ms), `hero` the flake's drift
before it glides, and `snowfall` the 420 background flakes. `rnd(i, k)` is the same sine hash, so
any instant can be drawn alone.
"""
nbText: "```nim\n" & between("proc slot", "proc draw", titleSrc) & "\n```"

nbText: """
**The draw proc** paints one instant: sky, a ground that slowly fills up with snow, the snowfall,
the 32 cells (each glides for 1.2 s, grows from a dot to a square and glows when it lands), and
the title with its gold line. Each shape has a name and an index (`"cell", i`), which becomes the
key Bloodshot follows from frame to frame for motion blur and for its checks.
"""
nbText: "```nim\n" & between("proc draw", "# The soundtrack", titleSrc) & "\n```"

nbText: """
**Sound and registration.** Sounds are cues at a time: a chime per cell walking up a pentatonic
scale, panned by column, then a riser and a tick under the title. Bloodshot synthesizes them and
masters the mix to -21.5 LUFS. The last line registers the film: 7 seconds (14 beats at 120 BPM)
and the proc to draw it.
"""
nbText: "```nim\n" & between("# The soundtrack", "<end>", titleSrc) & "\n```"

nbText: """
**The library itself** is 142 lines. The part a film uses is a handful of procs; the rest is the
C side. A shape is a plain C struct that both languages agree on:
"""
nbText: "```nim\n" & between("  CmdKind", "  CueKind", shotSrc) & "\n```"
nbText: """
and this is the function Blood calls for every instant: clear the list, run your `draw`, copy the
shapes into Blood's buffer.
"""
nbText: "```nim\n" & between("proc bloodshot_nf_frame", "proc bloodshot_nf_cue_count", shotSrc) & "\n```"

# =========================================================================================== 6e
chap("scenes", "More for the announcement", "narry_ops.nim, 15 s")

nbText: """
With the plumbing done, a new scene is just Nim. This one shows three things narry does on the
same 4 x 8 array, in the same snow, with the line of code under each:

- **`a.T`**: every cell (r, c) travels to (c, r), turning the 4 x 8 array into an 8 x 4 one, and
  back. Cells are coloured by column, so you can see the columns become rows.
- **`a + row`**: a gold row appears above the array, and a copy of it slides onto each row in
  turn, which then glows and turns a little gold. That is broadcasting: the row is stretched along
  the first axis without being copied in memory.
- **`a.sum(axis = 0)`**: every column falls into one cell below the array, which grows as each
  cell lands, with a falling note per row.

Then the name and tagline. The verifier passed it on the first run (900 frames, 0 findings).
"""

nbVideo("narry_ops.mp4", "narry_ops_poster.jpg",
  "narry: transpose, broadcast, sum. 15 s, 1080p60, written in Nim with nimshot, rendered on this cloud box.")

nbText: """
**How the transpose works.** One number, `flip`, goes from 0 to 1 and back. Each cell sits at
`lerp(at(r, c), at(c, r, 8, 4), flip)`: its place in the 4 x 8 grid blended with its place in the
8 x 4 grid. A small lag by `r + c` makes the cells peel off from the top-left corner instead of
all moving at once, and `easeInOut` makes each one start and stop softly. The sum is the same
trick a second time: blend the result with the cell's place in the sum row.
"""
nbText: "```nim\n" & between("  # Scene 1: transpose", "  # Scene 2: broadcast", opsSrc) & "\n```"

nbText: """
**The broadcast** is a row of 8 gold cells and 32 smaller copies. Copy (r, c) starts under row
cell c and slides down to cell (r, c) at `tCopy + 0.35 r`, fading in at the start and out on
arrival, the moment the cell above starts to glow.
"""
nbText: "```nim\n" & between("  # Scene 2: broadcast", "  # The sums", opsSrc) & "\n```"

nbText: """
**The snow never jumps.** The verifier flags any shape that moves too far between two frames, so
a flake that reaches the ground cannot simply restart at the top. Instead it becomes a *new*
flake (index `i + Flakes * lap`), which fades in at the top while the old one has already melted:
"""
nbText: "```nim\n" & between("proc snowfall", "proc draw", opsSrc) & "\n```"

nbText: """
The timeline is a block of constants at the top, so moving a scene is changing one number.
Captions use Bloodshot's mono face (JetBrains Mono). The code lines are what the scenes show;
narry's real API may spell them differently, which is a one-line change per caption.
"""
nbText: "```nim\n" & between("# ------------------------------------------------------------------ the timeline", "proc at(", opsSrc) & "\n```"

nbNote(nkCareful, """
The code in the captions (`a.T`, `a + row`, `a.sum(axis = 0)`) is NumPy-style and my guess at
narry's spelling: I have not looked at the narry repo. The tagline is the same placeholder as in
the title.
""")

# =========================================================================================== 6f
chap("player", "How the Blood side works", "nimfilm.blood, 186 lines")

nbText: """
You never have to touch this file to make a Nim film, but it is where the two languages meet.
First, the C functions, declared as an `extern service`. This is Blood's FFI: each line is a
signature and the C symbol behind it. `mut out: [NfCmd]` passes a pointer and a length, which on
the Nim side is `ptr UncheckedArray[Cmd]` and `csize_t`. `NfCmd` is `@repr(C)`, laid out exactly
like Nim's `Cmd`.
"""
nbBlood between("/// One shape for one instant", "priv const MAX_CMDS", playerSrc)

nbText: """
**The surprise: `draw` cannot call Nim.** Because C calls are a *service*, any function that
calls Nim must say `needs { NimFilm }`, and Bloodshot's `Painter.draw` has no `needs` at all: it
must be a pure function of time, so frames can be drawn in any order. The compiler refused both
my attempts (calling Nim from `draw`, and `provide`-ing the service inside it), with the error
naming the exact fix. That is the [Effect idea](#effect) doing its job.

So the player records a **tape**: in `build_scene`, which may hold services, it asks Nim for
every shape at 240 instants per second (3,600 calls for 15 s, under a second) and stores them.
`draw` then plays the tape back, blending each shape between the two nearest instants, so the
8 motion-blur samples per frame stay smooth.
"""
nbBlood between("    let dur = NimFilm.duration_ns()", "    let seq = bloodshot.Seq.new()", playerSrc)

nbText: """
Playback finds the same shape (by key) in the next instant and blends position, size, radius
and alpha. Panels become Bloodshot panels, text becomes Bloodshot text in the face and size Nim
declared:
"""
nbBlood between("impl bloodshot.Painter for Film", "priv fn label(i: u32)", playerSrc)

nbTable toTableData(@[
  (what: "Nim wrapper (nimshot.nim)", lines: "142", note: "shapes, text, sound cues, time helpers, the C ABI"),
  (what: "Blood player (nimfilm.blood)", lines: "186", note: "generic: written once, never edited per film"),
  (what: "Snow title in Nim", lines: "73", note: "same film as the 176-line Blood one"),
  (what: "Transpose, broadcast, sum", lines: "138", note: "15 s, verifier clean on the first run"),
  (what: "Build script (build.nims)", lines: "30", note: "staticlib, patch, verify / render / still"),
]):
  tabHeader "What the wrapper took"
  colsLabel:
    what: "piece"
    lines: "lines"
    note: "note"

nbText: """
**Limits, today.** nimshot draws rounded panels and text, which covers most 2D motion graphics,
but not yet Bloodshot's paths, gradients, images, 3D scenes or its `Score` music: each would be one
more command kind in `Cmd` and one more branch in the player. The tape is recorded at 240 Hz,
so motion faster than that would need a higher rate. And `--set` overrides from the CLI do not
reach Nim yet.
"""

# =========================================================================================== 6g
chap("python", "Films in Python, through Nim", "pyshot: 72 lines of Nim, 13 of Python")

nbText: """
Once the film is a Nim library behind a C ABI, Python is one more layer. **pyshot** is nimshot
turned into a Python module with [nimpy](https://github.com/yglukhov/nimpy): each `{.exportpy.}`
proc becomes a Python function, keyword arguments and defaults included. The snow title in Python
then reads like this (the whole draw function):
"""
nbText: "```python\n" & between("@film(beat(14))", "# The soundtrack", pySrc) & "\n```"

nbText: """
That is the same film a third time, and it gives the same pixels: the Nim and Python frames match
to 67 dB PSNR (identical to the eye), and the verifier reports the same single "jiggle" at frame
18 for all three. The Blood frames differ by a hair of colour (48 dB), from how Blood and Nim blend
colours.
"""
nbPicture("blood_nim_python.jpg", "The same title three ways, at 2.5 s (top) and 6.7 s (bottom). Left Blood, middle Nim, right Python.")

nbText: """
**How it runs.** Python cannot be the library that Bloodshot links, so a second small Nim file,
**pybridge**, takes nimshot's place in `libnimfilm.a`. When Blood calls `bloodshot_nf_init`,
pybridge starts Python (nimpy loads libpython at run time), imports the film named by
`NIMSHOT_FILM`, and from then on answers every `bloodshot_nf_*` call by calling into pyshot.
For each instant, Python's `draw` runs and pyshot fills its shape buffer in Nim; pybridge copies
that buffer straight into Blood's memory, with no Python objects in between. Recording the
7 s tape (1,680 instants, about 240 shapes each) takes 1.4 s.
"""

nbDiagram("A Python film, played by Bloodshot. The TypeScript path is the same with QuickJS in place of CPython, and no copy.", """
flowchart TD
  F["film.py: draw(t) calls panel, disc, text, chime"] --> S["pyshot.so (Nim, nimpy): nimshot shapes, easing and colours in Nim"]
  S --> B["pybridge, inside libnimfilm.a: embeds Python, copies the shape buffer"]
  B -->|bloodshot_nf_* C ABI| P["nimfilm.blood: tape, verifier, blur, sound"]
  P --> M["film.mp4"]
""")

nbText: """
The bridge's frame function, the only interesting one:
"""
nbText: "```nim\n" & between("proc bloodshot_nf_frame", "proc bloodshot_nf_cue_count", bridgeSrc) & "\n```"

nbText: """
and the "Pythonic" part is a decorator in plain Python, since nimpy gives functions, not
decorators:
"""
nbText: "```python\n" & between("def film", "<end>", shotPySrc) & "\n```"

nbNote(nkCareful, """
One bite from Nim's style insensitivity: in pyshot, `proc ease_out(u)` calling `easeOut(u)` calls
*itself*, because Nim treats `ease_out` and `easeOut` as the same name. The first Python test hung
forever on it. Qualifying the call (`nimshot.easeOut(u)`) fixed it; it is worth a lint for any
nimpy module that mirrors Nim names in snake case.
""")

# =========================================================================================== 6h
chap("pyways", "Bloodshot for Python: which way?", "a short debate, 29 Dec 2026")

nbText: """
**Has anyone done it?** Not that I could find, on 29 Dec 2026: no Python, TypeScript or other
binding of Anomaly's Bloodshot. The project points the other way. Its ARCHITECTURE.md has a
"Zero Python" rule (`tools/python_files.blood` rejects any Python file, shebang or inline Python
in the repo), and its skill says every engine module, tool and test is Blood. On the Blood side
there is an open proposal, issue #6526 "Embed Python in Blood", about calling Python *from*
Blood (I could only read its search summary: GitHub refused the page from here). Several
unrelated projects share the name (a code-screenshot tool, a terminal recorder, a network
monitor), and the "port to Blood" tools (blood-anything, paint2blood) go from Python *into* Blood.

So, four ways to get a "Bloodshot in Python":
"""

nbTable toTableData(@[
  (way: "**A. Python → Nim → Blood** (pyshot, this page)", how: "nimpy module + a Nim bridge linked into the generic Blood player", good: "works today; Nim and Python films share one library and one C ABI; heavy helpers run compiled", bad: "two small Nim pieces to build; Python still runs `draw` for every instant"),
  (way: "**B. Python writes a tape file**", how: "plain Python records shapes to a file; a Blood player reads it with the `Fs` service", good: "no FFI, no Nim, any language can write the file", bad: "no live measuring of text (two passes), and every shape crosses a file; a format to keep in step"),
  (way: "**C. Bind Bloodshot itself**", how: "export Bloodshot's API from Blood as C, wrap it with cffi or ctypes", good: "the whole studio: paths, 3D, `Score`, editing", bad: "a huge, unstable 0.1 API; `draw` must be pure, so Python would still need a tape; upstream bans Python"),
  (way: "**D. A Python-native tool**", how: "Manim (Python), or Motion Canvas / Remotion in TypeScript", good: "mature, big communities, documented", bad: "no frame verifier, not agent-first, slower renders, a different look"),
]):
  tabHeader "Four ways to make films from Python"
  colsLabel:
    way: "way"
    how: "how"
    good: "good"
    bad: "bad"
  fmtMarkdown ["way", "how", "good", "bad"]

nbText: """
**My take.** If the goal were *only* Python, B is the simplest and Nim adds little: Python
writes a file, Blood plays it. Nim earns its place when the same core serves **both** Nim and
Python, which is narry's own story (one array library, used from Nim and maybe from Python). Then
A gives three things B does not:

- **one library**, so a new primitive (a gradient, a path, a `snowfall(...)` particle field)
  is written once in Nim and appears in Nim films and Python films the same day;
- **speed where it matters**: push the bulk (hundreds of flakes, an array of cells) into Nim
  procs and Python only describes the scene, which is the NumPy pattern applied to video;
- **almost no binding code**: pyshot is 72 lines, mostly one-line `exportpy` wrappers. Writing the
  same by hand against the C API would be ctypes structs and a lot of care.

C is the "real" Bloodshot-for-Python, and the wrong first step: most of the API would be wrapped
before the first film, against a moving target. D is the honest answer for someone who just
wants Python videos today. A is the fun one, and it is the one that already renders.
"""

# =========================================================================================== 6i
chap("typescript", "Films in TypeScript, through Nim", "tsshot: 145 lines of Nim, 54 of TypeScript")

nbText: """
The same trick works for TypeScript, and it is even tidier than Python. **tsbridge** is one Nim
file that compiles [QuickJS](https://github.com/quickjs-ng/quickjs) (a small JavaScript engine
written in C, about 1.9 MB in the library) into nimshot's own static library. Your film is
TypeScript, type-checked by `tsc` and bundled to one JavaScript file by `bun build`; at start the
bridge runs it, and every `panel(...)` lands directly in nimshot. There is no second Nim runtime
and no buffer copy, unlike the Python path: the JavaScript engine lives inside the Nim library.

The draw function, now with typed option objects instead of keyword arguments:
"""
nbText: "```typescript\n" & between("film(beat(14)", "// The soundtrack", tsSrc) & "\n```"

nbText: """
The API is a typed TypeScript module, `tsshot.ts`, over the natives the bridge installs. Colours
are template-literal types, faces a union, and shapes take a `Box` and a `Paint`, so `tsc`
catches a misspelt face or a missing height before anything renders:
"""
nbText: "```typescript\n" & between("/** A colour", "/** A round dot", tsApiSrc) & "\n```"

nbText: """
On the Nim side each native is a few lines: read the JavaScript arguments, call nimshot. A
template hides the C signature QuickJS wants:
"""
nbText: "```nim\n" & between("native(nPanel)", "native(nLabel)", tsBridgeSrc) & "\n```"

nbText: """
**Result.** The TypeScript title gives the same frames as the Python one (67 dB PSNR against
Nim, the same number as Python, since both write colours as hex while Nim used a float alpha)
and the same single verifier finding. So the snow title now exists four times: Blood, Nim,
Python, TypeScript, and all three non-Blood versions go through one Nim library and one Blood
player.
"""

nbTable toTableData(@[
  (lang: "Blood", file: "narry_snow.blood", lines: "176", through: "Bloodshot directly"),
  (lang: "Nim", file: "nimshot/narry_film.nim", lines: "73", through: "nimshot (staticlib)"),
  (lang: "Python", file: "pyshot/narry_title.py", lines: "69", through: "pyshot (nimpy) + pybridge (embeds CPython)"),
  (lang: "TypeScript", file: "tsshot/narry_title.ts", lines: "68", through: "tsshot.ts + tsbridge (embeds QuickJS)"),
]):
  tabHeader "One snowy title, four languages"
  colsLabel:
    lang: "language"
    file: "file"
    lines: "lines"
    through: "how it reaches Bloodshot"

nbNote(nkAside, """
Why QuickJS and not Node? Node would be the natural host for a TypeScript user, but then Node is
the main program and Bloodshot is not, so the film would have to go the other way (Node writes a
tape file, way B below). Embedding an engine keeps one shape for every language: something
answers the nine `bloodshot_nf_*` calls. QuickJS has no JIT, which does not matter here: the
whole 7 s tape is a few thousand calls into `draw`.
""")

# =========================================================================================== 6j
chap("announce", "Announcing it?", "an idea to prepare, not posted anywhere")

nbText: """
"Bloodshot for Python and TypeScript, in Nim" makes a good headline, and the demo is real: one
film, four languages, identical frames. Before announcing, three things are worth being honest
about, and fixing where we can:

- **The name.** Bloodshot is Anomaly's project, and its repo keeps a "Zero Python" rule.
  "Bloodshot for Python" would read as official. Better: **nimshot, films for Bloodshot from Nim,
  Python and TypeScript**, with a clear "not affiliated" line.
- **The setup.** Today you need a Bloodshot checkout, a one-word patch to its `package.blood`, a
  Linux toolchain recipe, and an environment variable naming the film. To announce, it should be
  one command: a `nimshot` CLI (in Nim) that clones and pins Bloodshot, applies the patch, builds
  the right bridge and renders: `nimshot render film.ts`.
- **The coverage.** Panels, text and synthesized sound cover the snow title and the array scenes,
  but not paths, gradients, images, 3D or `Score` music. One or two of those (paths and gradients)
  would make the demo films look less like rectangles.

Effort to get there: the CLI and packaging are about **one session**; paths and gradients another;
a short launch film showing the same scene from all four files, side by side, a third (it is made
with nimshot itself, which is the best demo). A draft of the post:
"""

nbQuote("""
**nimshot: films for Bloodshot, from Nim, Python and TypeScript.** Bloodshot (by Anomaly) made
"a film is a program" real, in Blood. nimshot lets you write that program in Nim, Python or
TypeScript: your `draw(t)` describes one instant, Bloodshot still does motion blur, its frame
verifier, sound and encoding. Python goes through nimpy, TypeScript through an embedded QuickJS,
both into one small Nim library, so a new primitive written once in Nim shows up in all three.
Here is the same snowy title in four languages, with identical frames. Not affiliated with
Anomaly.
""", "#announce", "draft, 29 Dec 2026", "a possible post")
# =========================================================================================== 7
chap("launch", "Toward a narry launch video", "to be made later, in the narry repo")

nbText: """
**Mac or not?** For 2D motion graphics (type, shapes, particles, code on screen, synthesized
music) the cloud is enough, and you can drive it from your phone through a thread. The Mac pays off
for **3D**: Apple silicon gets hardware MetalRT and the OIDN denoiser, while here the tracer falls
back to the CPU at about a minute per 1080p frame. A 30 s 3D film at 30 fps is 900 frames, so
roughly 15 hours here, against minutes to an hour on an M-series Mac.
"""

nbTable toTableData(@[
  (option: "Title card (this page)", length: "7 s", where: "cloud", effort: "done: about an hour including setup"),
  (option: "2D launch video: snow, array forms, real narry code typed in, a broadcast or reshape shown as snow moving, title and URL", length: "30 to 45 s", where: "cloud, from your phone", effort: "1 to 2 sessions; render about 15 to 25 min"),
  (option: "Same, with a real score (Bloodshot `Score`, ducking) and voice-over timing", length: "45 to 60 s", where: "cloud", effort: "plus 1 session; you record the voice"),
  (option: "3D snowy scene: path-traced snow globe or a frozen array of ice cubes, depth of field", length: "30 s", where: "Mac (MetalRT)", effort: "several evenings; renders in minutes there, hours here"),
]):
  tabHeader "Ways to make a narry launch video"
  colsLabel:
    option: "option"
    length: "length"
    where: "where"
    effort: "effort"
  fmtMarkdown ["option", "effort"]

nbText: """
The real video will be made later, directly in the narry repo. With [nimshot](#nimshot) it can be
written in Nim: the two films on this page are a start (title, plus three array operations). What it will need there: a few lines of storyboard, the narry snippet to
show and its tagline, and the film's source next to a pinned Bloodshot checkout.

**Risks:** Bloodshot is 0.1 with no compatibility promise before 1.0, so pin the commit (I used the
one pinned to Blood `f3fc22cb0`); the Linux path needs the FFmpeg workaround above or FFmpeg 8; and
films live inside a Bloodshot checkout, so the film source would sit in a fork or a branch, not in
the narry repo.
"""


# =========================================================================================== 8
chap("sources", "Sources", "29 Dec 2026")

nbText: &"""
- [anomalyco/bloodshot]({shot}) v0.1.0 on Blood 0.0.23: README, `docs/setup.md`, `skills/bloodshot/`,
  ARCHITECTURE.md ("Zero Python"); the build recipe and timings are in the [study]({study}#bloodshot).
- Sources next to this page: `nimshot/src/nimshot/` (nimshot.nim, narry_film.nim, narry_ops.nim,
  nimfilm.blood, build.nims, package.blood.patch), `src/pyshot/` (pyshot.nim, pybridge.nim, shot.py,
  narry_title.py), `src/tsshot/` (tsbridge.nim, tsshot.ts, narry_title.ts). The Blood original is
  `blood-bloodshot/src/narry_snow.blood`.
- [nimpy](https://github.com/yglukhov/nimpy) at b95e7ca; [QuickJS-ng](https://github.com/quickjs-ng/quickjs)
  0.19.0 at f7a7f07; TypeScript checked with `tsc` (strict), bundled with `bun build --format=iife`.
- A web search on 29 Dec 2026 for Bloodshot bindings in other languages: none found; Blood issue
  #6526 "Embed Python in Blood" seen only as a search result.
- Diagrams drawn at build time by [nimaki](https://github.com/pietroppeter/nimaki); tables by
  [tabelline](https://pietroppeter.github.io/tabelline/).
- Everything timed here ran in a cloud container: 4 cores, 15 GB, no GPU, Ubuntu 24.04.
"""

nbSave
