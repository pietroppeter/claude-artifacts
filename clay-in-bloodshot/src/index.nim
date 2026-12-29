## Clay, path-traced: a claymation-like kit across Nim and Bloodshot. Nim sculpts (argilla.nim: a
## distance field on a narry grid, lumps, thumb dents, fingerprints, Surface Nets); Bloodshot
## path-traces the mesh with light under the surface (bloodshot/clayball.blood). The same snowball in
## three.js (oneball.nim, through narry-in-clay's wrapper) is the comparison.
## Build: sh deps.sh && nim r make.nim renders && nim r -d:release index.nim   (from this folder; writes ../index.html)
import std/[os, strutils, strformat, json, math, monotimes, times]
import nimib
import tabelline, tabelline/nimib
import nimaki
import lib/[blocks, toc]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)

nbInit
nb.doc.filename = src.parentDir / "index.html"
nb.title = "Clay, path-traced"
nb.useStudioStyle
nb.doc.context["stylesheet"] = newJString("""<meta name="claude:search" content="An explainer page on making stop-motion clay in code with Nim and Bloodshot: a snowball sculpted in Nim as a distance field on a narry array grid, with lumps, thumb dents, fingerprints and the boil, meshed with Surface Nets, then path-traced in Bloodshot with subsurface light, compared side by side with the three.js claymation kit, with render times and what a full kit would take.">""" & nb.doc.context["stylesheet"].getStr)
nbReview(tpage = "clay-in-bloodshot", tsource = "clay-in-bloodshot/src/index.nim")

const
  claymation = "https://github.com/fournarin/claymation"
  bloodshotRepo = "https://github.com/anomalyco/bloodshot"
  narrySite = "https://pietroppeter.github.io/narry/"
  surfaceNets = "https://0fps.net/2012/07/12/smooth-voxel-terrain-part-2/"
  smoothMin = "https://iquilezles.org/articles/smin/"
  burley = "https://graphics.pixar.com/library/ApproxBSSRDF/"
  inClay = "../narry-in-clay/index.html"
  bloodPage = "../blood-bloodshot/index.html"

let outDir = src.parentDir / "out"

proc took(key: string): float =
  ## A wall time that make.nim measured, in seconds.
  for line in readFile(outDir / "times.txt").splitLines:
    let p = line.split(' ')
    if p.len == 2 and p[0] == key: return parseFloat(p[1])
  NaN

proc secs(x: float): string = (if x < 10: &"{x:.1f} s" else: $int(round(x)) & " s")

proc counts(obj: string): (int, int) =
  for line in lines(outDir / obj & ".obj"):
    if line.startsWith("v "): inc result[0]
    elif line.startsWith("f "): inc result[1]

proc thousands(n: int): string = $int(round(n.float / 1000)) & "k"

let
  hero = took("bloodshot-hero")
  small = took("bloodshot-full")
  three = took("threejs-still")
  sculpt = took("sculpt-full")
  (verts, tris) = counts("full")
  lineCount = proc (path: string): int = source(path).splitLines.len
  # A 10 s film at 24 fps, on twos: 120 poses. Path tracing is per pose; three.js, per frame.
  filmHours = 120 * hero / 3600

# ====================================================================== top
nbText: """
# Clay, path-traced <span class="lamp">●</span>
"""

nbLede &"""
The [claymation kit]({claymation}) makes clay in three.js, live in a page. Could the same kind of clay
come out of [Bloodshot]({bloodshotRepo}), the code-first film studio that path-traces light? Here is a
first answer: one snowball, sculpted in Nim and lit in Bloodshot, next to the same snowball from the kit.
"""

nbShots(@[("threejs.jpg", "three.js kit: " & secs(three) & " a frame"),
          ("hero.jpg", "Nim + Bloodshot: " & secs(hero) & " a frame")],
        "The same snowball, the same seed, from the same side. Each made on a cloud machine with four cores and no GPU.", tcols = 1)

nbPrompt("Pietro", "29 Dec 2026", """
So let's explore how we can mix together Bloodshot, Claymotion, and Nim. So is there a way to do
Claymotion stuff like in Bloodshot? Maybe taking advantage of Nim. So the fact that we do it, we can
study the 3JS. I don't know. The way would be to make a Claymotion like framework in Bloodshot?
""")

nbTldr &"""
- **It works.** Nim sculpts the clay as array code on a [narry]({narrySite}) grid, and Surface Nets
  turns it into a mesh of {thousands(verts)} vertices in {secs(sculpt)}. Bloodshot loads the mesh and lights it.
- **It looks more like clay.** Light sinks a millimetre or two into the surface, the shadows come from
  softboxes, and the lens has real depth of field. The three.js ball looks more like plastic, but it is live.
- **It costs {int(round(hero / three))} times more.** A 1080p frame takes {secs(hero)} here, against {secs(three)} in three.js.
  A 10 s film on twos is about {filmHours:.1f} hours on this machine, or a few minutes on a Mac GPU.
- **Each knob is a line of Nim**: lumps, thumb dents, fingerprints, the boil, the light under the skin.
  You can see each one below, rendered.
"""

nbTocHere()

# ====================================================================== two ways
nbText: &"""
## Two ways to make clay in code

The kit and this experiment split the work in the same place. A **shape** is a distance function: for any
point in space it says how far the surface is, negative inside. A **mesh** is the surface found by
sampling that function on a grid. Then the mesh is **lit**.

The kit does all three in the browser: JavaScript (or WASM) samples the shapes, and three.js lights them
with a shader that fakes wax. Here Nim does the first two steps natively, and Bloodshot does the
third by tracing light rays, bounce by bounce, including under the surface.
"""

nbFigure(render("""
flowchart TD
  A["argilla.nim<br/>shape on a narry grid"] --> B["lumps, dents,<br/>fingerprints"]
  B --> C["Surface Nets<br/>mesh"]
  C --> D["ball.obj"]
  D --> E["clayball.blood<br/>Bloodshot"]
  E --> F["path-traced<br/>frame"]
""").svg, "The pipeline, drawn by nimaki. The OBJ file in the middle is the seam. A real kit would pass the mesh through Bloodshot's C interface instead, as the [nimshot]({bloodPage}) films do.")

# ====================================================================== sculpt
nbText: &"""
## Sculpting in Nim, as array code

The sculptor is `argilla.nim` ({lineCount("argilla.nim")} lines). It works the way narry draws
its valleys: three axes, each a narry array along one dimension, and broadcasting makes the whole grid.
A sphere is then one line of arithmetic over 170³ points, about five million:
"""

nbFile("`argilla.nim`: the grid, and a shape on it", "nim", source("argilla.nim").lines("proc grid*", "result.z = ") & "\n\n" &
  source("argilla.nim").lines("proc sphere*", "- r"))

nbText: &"""
Joining two shapes the way a thumb smooths a join is the [smooth minimum]({smoothMin}), also a few
array operations. Carving is the same thing turned inside out:
"""

nbFile("`argilla.nim`: blend and carve", "nim", source("argilla.nim").lines("proc blend*", "-blend(-a, b, k)"))

nbText: """
Then there's the hand. Clay looks made by hand when the pressure is uneven, so the code adds three things:
value noise at three sizes (the lumps); spheres pressed into the surface and carved out with a rolled
edge (the thumb dents); and a few whorls of concentric ridges that fade out from a point (the
fingerprints, which people on Hacker News asked the kit for).
"""

nbFile("`argilla.nim`: by hand", "nim", source("argilla.nim").lines("proc handmade*", "result = result + sin("))

nbText: &"""
Last comes the mesh. [Surface Nets]({surfaceNets}) puts one vertex in every cell that the surface crosses,
at the average of the crossings, and one quad for every crossed edge of the grid. The normals are the
gradient of the field. This part is plain loops over the values that narry computed. Here it is run
when this page was built, on a coarser grid:
"""

nbCode:
  import argilla
  let g = grid([-0.32, -0.02, -0.32], [0.32, 0.46, 0.32], 90)
  let t0 = getMonoTime()
  var d = ellipsoid(g, [0.0, 0.2, 0.0], [0.21, 0.19, 0.21])
  d = handmade(g, d, [0.0, 0.2, 0.0], 0.2, seed = 7, lumps = 0.02, dents = 4, dentSize = 0.065, prints = 5)
  let m = mesh(g, d)
  echo m.p.len, " vertices, ", m.tri.len, " triangles, in ", (getMonoTime() - t0).inMilliseconds, " ms"

nbText: &"""
The renders on this page use 170 cells a side: {thousands(verts)} vertices and {thousands(tris)} triangles,
in {secs(sculpt)} (the kit samples on a grid too, with 48 to 90 cells for a piece).
"""

nbNote(nkNim, """
narry does the field: every shape, the noise, the dents and the prints are whole-array expressions,
with no loop over points. The mesh is a loop, because Surface Nets looks at neighbours. In narry that
would be slicing and comparing shifted views, and it would be a nice test of the library.
""")

# ====================================================================== knobs
nbText: """
## The knobs, one at a time

The same ball, with one more thing added in each frame. Each is a single argument of `argilla`:
"""

nbShots(@[("plain.jpg", "a squashed sphere"), ("lumps.jpg", "with lumps (noise at three sizes)"),
          ("dents.jpg", "and four thumb dents"), ("full.jpg", "and five fingerprints")],
        &"Each frame: {secs(small)}, 960 by 540, 64 samples a pixel. Look for the whorl on the right cheek in the last one.")

nbNote(nkCareful, """
The finest noise makes the lumps look a little rocky, like pressed snow more than smoothed clay. That
is one number to tune (the amplitude of the 38-cells noise), not a limit.
""")

nbText: &"""
### Light under the skin

What makes Bloodshot's ball look waxy is subsurface scattering: light enters the clay, wanders a
little, and leaves somewhere else, so shadows go soft and edges glow. Bloodshot's CPU tracer uses the
[Christensen–Burley]({burley}) diffusion profile; on a Mac with MetalRT it can follow a random walk
instead. One field of the material turns it on, and it costs nothing extra here:
"""

nbShots(@[("nosss.jpg", "no subsurface: " & secs(took("bloodshot-nosss"))),
          ("full.jpg", "subsurface on: " & secs(small))],
        "The same mesh and lights. With no light under the surface, the clay looks like painted plaster.")

nbFile("`clayball.blood`: the clay, the eyes and the lights", "blood", source("bloodshot/clayball.blood").lines("let clay = ", "v(12.0, 14.0, 18.0))"))

# ====================================================================== boil
nbText: """
## The boil

Real stop motion flickers: between two frames a hand touches the clay, so the surface is never the
same twice. The kit fakes this "boil" by re-seeding its noise on twos (12 poses a second). In Nim it
is one more argument: the dents and fingerprints stay, and only the lumps are seeded again.
"""

nbLoop("boil", "Three poses, re-sculpted and re-traced, on twos. Only the lumps change.")

nbText: &"""
Each pose costs a full sculpt and a full trace ({secs(sculpt)} plus {secs(small)} at this size). The
kit's boil is nearly free, because it moves vertices in the shader.
"""

# ====================================================================== cost
nbText: """
## What it costs

Measured while building this page, on the same cloud machine (four cores, no GPU).
"""

proc costs(): Tabella =
  type Row = tuple[what, threejs, bloodshot: string]
  let rows: seq[Row] = @[
    ("sculpt one ball", "under 0.1 s (WASM)", secs(sculpt) & " (Nim, " & thousands(verts) & " vertices)"),
    ("one frame, 960 × 540", "", secs(small)),
    ("one frame, full size", secs(three) & " (1280 × 720)", secs(hero) & " (1920 × 1080)"),
    ("a 10 s film on twos", $int(round(240 * three / 60)) & " min", &"{filmHours:.1f} h (120 poses)"),
    ("live in a page", "yes", "no")]
  tabella(rows, rownameCol = "what"):
    optCssTheme()
    optRowStriping()
    tabHeader "three.js kit and Nim + Bloodshot", "the same snowball"
    colsLabel {"threejs": "three.js kit", "bloodshot": "Nim + Bloodshot"}

nbTable costs()

nbText: """
On a Mac, Bloodshot traces on the GPU with MetalRT. Its own flagship 3D scenes take seconds a frame
there, so the same film would take minutes, not hours. That is where films like this should be made;
the cloud is good for stills and for checking the code.
"""

# ====================================================================== kit
nbText: &"""
## What a full kit would take

This is one ball. A kit like claymation, in Nim and Bloodshot, would need:

1. **The shapes the kit has**: capsules, tori, cones, letters, and the eyes as clay. Each is a line or
   two of narry, like the sphere above. The letters are the most work.
2. **No more OBJ files**: a Nim static library passing the mesh to Bloodshot through its C interface.
   The [nimshot]({bloodPage}) films already do this for 2D, so this is the same pattern with vertex buffers.
3. **Scenes as Nim programs**: a pose for each frame on twos. The wrapper in [narry, in clay]({inClay})
   already has the motion (hop, squash), and the same scene code could drive either renderer: three.js for the live preview, Bloodshot for the film.
4. **The boil, and cheaper re-sculpting**: only the noise changes between poses, so cache the field
   and add a new noise array each time.
5. **Squash that is physical** (optional): Bloodshot has an MPM solver that simulates soft solids, so a
   snowball could really squash on landing, not with a scale.

Items 1 to 4 are a few days of work. The rendering is already there.
"""

nbFile(&"`argilla.nim`, all {lineCount(\"argilla.nim\")} lines", "nim", source("argilla.nim"), tfolded = true)
nbFile(&"`bloodshot/clayball.blood`, all {lineCount(\"bloodshot/clayball.blood\")} lines", "blood", source("bloodshot/clayball.blood"), tfolded = true)
nbFile(&"`make.nim`, all {lineCount(\"make.nim\")} lines: sculpts, renders, makes the media", "nim", source("make.nim"), tfolded = true)

nbText: &"""
## Sources

- claymation by fournarin: [repository]({claymation}). The three.js ball is rendered by its command line,
  driven through the Nim wrapper of [narry, in clay]({inClay}).
- Bloodshot by Anomaly: [repository]({bloodshotRepo}), Blood 0.0.23, built from source on Linux. More on it
  in [Blood, Bloodshot and Nim]({bloodPage}).
- Surface Nets: Mikola Lysenko, [Smooth voxel terrain, part 2]({surfaceNets}). Smooth minimum:
  Inigo Quilez, [smooth minimum]({smoothMin}).
- This page's sources are in `clay-in-bloodshot/src/`: the sculptor, the Bloodshot player, the three.js
  scene, `make.nim` that runs them all, and this nimib page.
"""

nbSave
addToc(nb.doc.filename)
