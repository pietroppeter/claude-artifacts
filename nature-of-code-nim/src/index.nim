## The Nature of Code, in Nim: how the book's examples are ported to other languages, which Nim
## pieces a port would use (p5nim, nimib, the planned nimarray and more), six examples ported and
## running live (sketches/, compiled to JS at build time), benefits, risks, rough edges, a plan.
## Build: sh deps.sh && nim r -d:release index.nim   (from this folder; writes ../index.html)
import std/[os, strutils, strformat]
import nimib
import tabelline, tabelline/nimib
import lib/[blocks, toc]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)
import sketches/[noc, brain]

nbInit
nb.doc.filename = src.parentDir / "index.html"
nb.title = "The Nature of Code, in Nim"
nb.useNotebookStyle
nbReview(tpage = "nature-of-code-nim", tsource = "nature-of-code-nim/src/index.nim")

const
  nocSite = "https://natureofcode.com/"
  nocRepo = "https://github.com/nature-of-code/noc-book-2"
  nocExamples = "https://github.com/nature-of-code/noc-book-2/tree/main/content/examples"
  nocIssues = "https://github.com/nature-of-code/noc-book-2/issues"
  nocResources = "https://natureofcode.com/resources/#ports-of-code-examples-to-other-languages"
  nocCredits = "https://natureofcode.com/credits/"
  ccByNcSa = "https://creativecommons.org/licenses/by-nc-sa/4.0/"
  codingTrain = "https://thecodingtrain.com/tracks/the-nature-of-code-2"
  processingPort = "https://github.com/nature-of-code/noc-2-processing-port"
  pygamePort = "https://github.com/Hohnik/noc-examples-pygame"
  py5Port = "https://github.com/tabreturn/py5-nature-of-code"
  ofPort = "https://github.com/jackbdu/nature-of-code-2024-openframeworks"
  sdlPort = "https://github.com/alcides-schulz/NatureOfCode_CPP_SDL"
  ebitenPort = "https://github.com/philyawj/nature-of-code-ebiten"
  ccFest = "https://github.com/tabreturn/cc-fest-noc-py5"
  p5nim = "https://github.com/pietroppeter/p5nim"
  p5nimGallery = "https://pietroppeter.github.io/p5nim/"
  drawim = "https://github.com/GabrielLasso/drawim"
  nimibook = "https://github.com/pietroppeter/nimibook"
  vmath = "https://github.com/treeform/vmath"
  naylib = "https://github.com/planetis-m/naylib"
  chipmunk = "https://github.com/avahe-kellenberger/nim-chipmunk"
  box2d = "https://github.com/jon-edward/box2d.nim"
  echon = "https://github.com/eXodiquas/Echon"
  nimga = "https://github.com/toshikiohnogi/nimga"
  arraymancer = "https://github.com/mratsim/Arraymancer"
  arrayPage = "https://pietroppeter.github.io/claude-artifacts/nim-array-api/"
  p52 = "https://github.com/processing/p5.js/releases"

# ====================================================================== top
nbText: """
# The Nature of Code, in Nim <span class="crown">♛</span>
"""

nbLede &"""
Daniel Shiffman's [The Nature of Code]({nocSite}) teaches how to simulate nature in code: random
walks, forces, particles, flocks, cellular automata, fractals, evolution and neural networks, all
in p5.js. This page looks at how other people ported its examples, which Nim pieces a port would
use, and ports six of them to Nim with [p5nim]({p5nim}). They run live below, on your phone.
"""

nbPrompt("Pietro", "24 Dec 2026", &"""
Explore a port of nature of code. Would nimarray be useful? (Maybe need since the idea is to be
educational and teach code) p5nim would of course be useful. What other pieces of the ecosystem
could be used? I see there is a process for ports and there are other ports, look up how they
approached porting. What could be the benefits? Risks? PoC something be playful and respectful, go
wild! [natureofcode.com]({nocSite})
""")

nbTldr &"""
- **The port process is light**: the book's site lists community ports, and you get listed by
  [opening an issue]({nocIssues}) with the links. Seven ports are listed today (Processing, three
  Python, two C++, Go).
- **Two ways to port**: mirror the p5.js code line by line (the official Processing port), or
  rewrite it idiomatically in the new language (pygame, py5). A Nim port can mirror the
  structure and use Nim where Nim teaches something: values instead of shared references, code
  run at compile time, the same file natively and in the browser.
- **p5nim works** for this: the six examples are p5nim code in nimib blocks. Six rough edges
  (instance mode especially) are fixed here in one small module, `p5sketch`, written to go
  upstream into p5nim later.
- **nimarray: not for the core of the book**, whose lesson is writing the loop yourself. It earns
  its place in chapters 10 and 11 (neural networks, where the book uses ml5.js) and as a second
  take on chapter 7. The book would also be a good small test bed for nimarray on the JS backend.
- **The real risks**: the licence (CC BY-NC-SA, and translation rights are reserved, so port
  code, not prose), chapter 6 (physics engines) and chapters 10 and 11 (ml5.js) with no drop-in
  Nim equivalent, and p5nim targeting p5.js 1.x while the book moved to p5.js 2.
"""

nbTocHere

# ====================================================================== book
nbText: &"""
## The book, and how people port it

The 2024 edition is written for p5.js, published by No Starch Press and free to read online. Its
[repository]({nocRepo}) holds the text (imported from Notion, so pull requests are not accepted)
and every example as a folder with `index.html`, `sketch.js` and its classes. I counted **165
example folders** across 13 chapters: 0 Randomness, 1 Vectors, 2 Forces, 3 Oscillation,
4 Particle Systems, 5 Autonomous Agents, 6 Physics Libraries, 7 Cellular Automata, 8 Fractals,
9 Evolutionary Computing, 10 Neural Networks, 11 Neuroevolution, plus the introduction.
Most load p5.js 2.2 (139 folders), the rest still p5.js 1.7.

The process for ports is one line in the README: the website keeps a
[page of ports]({nocResources}), and to be added you open an issue on GitHub with the links and
information about your port. The same goes for exercise solutions (as p5.js web editor sketches,
640×240 canvas), and creative takes go to the [Coding Train showcase]({codingTrain}).
"""

proc portsTable(): Tabella =
  type Row = tuple[port, toolkit, approach, licence: string]
  let rows: seq[Row] = @[
    (&"[Processing]({processingPort})", "Processing (Java)", "Community effort under the book's own GitHub organisation. Mirror: \"keep the functionality and code structure as close to the original as possible\", folders `chapter1/Example_1_1`. Shiffman ported Example 0.1 on a livestream to set the tone.", "own LICENSE"),
    (&"[pygame]({pygamePort})", "Python, pygame-ce", "Every example, rewritten \"in a pythonic way\" with pygame's own idioms; tells readers how to find each p5.js original.", "MIT, as a derivative of the 2014 examples (MIT); book text not included"),
    (&"[py5]({py5Port})", "Python, py5", "\"A few liberties\": balance faithfulness with Python best practice; substitutes for p5.js-only libraries; each sketch links its p5.js original. Became a [CC Fest 2026 session]({ccFest}) on what translates directly and what needs rethinking.", "not stated"),
    (&"[openFrameworks]({ofPort})", "C++, openFrameworks", "Ported from the 2024 p5.js examples, one project per example.", "MIT for the code; book copyright via the credits page"),
    (&"[SDL]({sdlPort})", "C++, SDL", "Writes its own small p5 subset over SDL, \"not a complete p5.js clone\", one menu app for all chapters. A learning project.", "CC BY-NC-SA 4.0"),
    (&"[Ebitengine]({ebitenPort})", "Go, Ebitengine", "\"No additional libraries\": its own ported p5 maths and physics functions. Chapters 0 to 2 so far; proudly \"featured\" on the book's site.", "CC BY-NC-SA 4.0, non-commercial")]
  tabella(rows, rownameCol = "port"):
    optCssTheme()
    optRowStriping()
    tabHeader "The ports listed on natureofcode.com", "read from each README, 24 Dec 2026 (a second pygame port, Ecosystem, is listed too)"
    colsLabel {"toolkit": "Toolkit", "approach": "How they ported", "licence": "Licence"}
    fmtMarkdown cols("port", "approach", "licence")

nbTable portsTable()

nbText: """
Three patterns come out of these:

- **Mirror or idiom.** The official port mirrors the book so a reader can follow the text with
  the other language open; the Python ports go idiomatic and say so. The ones that read best do
  both: keep the book's structure (one folder per example, same names, link to the original) and
  change only what the language does better, with a note saying why.
- **Bring your own p5.** Ports to languages without a p5 either pick a close library (pygame,
  openFrameworks, Ebitengine) or write the small part of p5 the book needs. Nim has a direct
  binding, p5nim, which makes the mirror easy.
- **Licences disagree.** Ports derived from the 2014 Processing examples (MIT) use MIT; ports of
  the 2024 book use CC BY-NC-SA, the licence the book's credits page states. See the risks.
"""

# ====================================================================== toolbox
nbText: """
## The Nim toolbox, chapter by chapter

What each chapter's examples lean on in JavaScript, and what a Nim port would use. "Here" means
this page uses it below.
"""

proc toolboxTable(): Tabella =
  type Row = tuple[chapter, js, nim: string]
  let rows: seq[Row] = @[
    ("all", "p5.js (drawing, input, the loop)", &"[p5nim]({p5nim}) (here), Pietro's binding; [drawim]({drawim}) is a pure Nim p5-like that also runs natively; a p5-style layer over [naylib]({naylib}) (raylib) would give native apps from the same code"),
    ("all", "the book's web pages", &"nimib (here) for pages with live sketches; [nimibook]({nimibook}) for a whole book site with a sidebar"),
    ("0 Randomness", "`random`, `randomGaussian`, `noise`", "`std/random` (`rand`, `gauss`); Perlin noise from the `perlin` or `noise` packages, or a port of p5's 100-line `noise`"),
    ("1–3 Vectors, forces, oscillation", "`p5.Vector` (a mutable reference)", &"a 30-line value type with operators (here, `noc.nim`), or [vmath]({vmath}) (float32, fuller, not tried here)"),
    ("4–5 Particles, agents", "classes, inheritance, arrays of objects", "objects, `seq[T]`, methods or object variants; quadtree and binning written by hand, as the book does"),
    ("6 Physics libraries", "matter.js (13 examples), toxiclibs.js (9)", &"no drop-in: [Chipmunk]({chipmunk}) and [Box2D]({box2d}) bindings are native only; on the JS backend bind matter.js the way p5nim binds p5, or write the small Verlet integrator toxiclibs uses in pure Nim"),
    ("7 Cellular automata", "2D arrays", "fixed-size arrays (here); nimarray for a second, array-at-a-time take"),
    ("8 Fractals", "recursion, strings, turtle", &"recursion, strings, `const` evaluated at compile time (here); [Echon]({echon}) is an L-system package"),
    ("9 Evolution", "DNA arrays, mating pools", &"`seq`, `std/random`; [nimga]({nimga}) exists, but the book has you write the algorithm"),
    ("10 Neural networks", "a perceptron by hand, then ml5.js (4 examples)", &"the perceptron in pure Nim (here, also run natively); for ml5's networks a small MLP in Nim, nimarray when it exists, [Arraymancer]({arraymancer}) natively"),
    ("11 Neuroevolution", "ml5.js networks copied and mutated", "the same small MLP, with `copy` and `mutate` as plain procs")]
  tabella(rows, rownameCol = "chapter"):
    optCssTheme()
    optRowStriping()
    tabHeader "From p5.js to Nim", "what each part of the book needs"
    colsLabel {"js": "In the book (JS)", "nim": "In Nim"}
    fmtMarkdown cols("js", "nim")

nbTable toolboxTable()

nbText: """
The sketches below share one small pure-Nim file, `noc.nim`: the canvas size, a `Vec` and the
helpers the examples use. It imports no p5, so the page build can run the same code natively.
"""
nbFile("`sketches/noc.nim`", "nim", sketchSource("sketches/noc.nim"))

# ====================================================================== sketches
nbText: """
## Six sketches, ported

Each sketch is written in this page's source, in p5nim's global-mode style (`setup:`, `draw:`,
`ellipse(...)`), and nimib compiles all of them to JavaScript when it builds the page. Each runs
in its own p5 instance, through `nbSketch`, a small improvement on p5nim's nimib helper
`nbP5Instance` (see [Rough edges](#rough-edges-found-in-p5nim-and-a-local-fix)). Under each canvas:
the Nim code, and the book's p5.js original folded. Touch works as the mouse.
"""
nbUseP5Sketches

nbText: """
### Example 0.1: a random walk

The first example of the book, ported line for line. The class becomes an object and two procs;
`step` takes the walker as `var` because it changes it, which Nim makes you say.
"""
nbSketch("**Example 0.1** a traditional random walk (four steps a frame)"):
  type Walker = object
    x, y: float

  proc step(w: var Walker) =
    case rand(3)
    of 0: w.x += 1
    of 1: w.x -= 1
    of 2: w.y += 1
    else: w.y -= 1

  proc show(w: Walker) =
    stroke(0)
    point(w.x, w.y)

  var walker: Walker
  setup:
    createCanvas(640, 240)
    randomize()
    walker = Walker(x: width / 2, y: height / 2)
    background(255)
  draw:
    for _ in 1..4:   # four steps a frame: a phone reader is less patient than the book's
      walker.step()
      walker.show()
nbOriginal("walker.js")

nbText: """
### Examples 1.10 and 1.11: movers that follow you

Movers accelerate towards the mouse (or your finger). This is where Nim changes the lesson a
little. A `p5.Vector` is a reference: `let b = a` gives a second name for the same vector, and
`b.mult(10)` changes `a` too. The book has to teach static methods (`p5.Vector.sub(a, b)`) partly
to work around this. A Nim object is a value, so assignment copies:
"""
nbCode:
  var a = vec(1, 2)
  var b = a        # a copy, not a second name
  b *= 10
  echo "a = ", a, "   b = ", b
nbText: """
The same code with `p5.Vector` would print `a = (10, 20)`. With values, the four steps of the
book (direction, normalise, scale, accelerate) are one line each, with operators. `Vec` comes
from the page's small `noc.nim`, shown in the toolbox section.
"""
nbSketch("**Examples 1.10–1.11** twelve movers, each with its own top speed"):
  type Mover = object
    pos, vel, acc: Vec
    topSpeed: float

  proc update(m: var Mover) =
    let mouse = vec(mouseX, mouseY)
    let dir = (mouse - m.pos).normalize       # steps 1 and 2: direction, unit length
    m.acc = dir * 0.2                         # step 3: scale
    m.vel = (m.vel + m.acc).limit(m.topSpeed) # step 4: accelerate
    m.pos += m.vel

  proc show(m: Mover) =
    stroke(0)
    strokeWeight(2)
    fill(127, 100)
    circle(m.pos.x, m.pos.y, 24)

  var movers: seq[Mover]
  setup:
    createCanvas(640, 240)
    randomize()
    for _ in 1..12:
      movers.add Mover(pos: vec(rand(width), rand(height)), topSpeed: rand(3.0..6.0))
  draw:
    background(255)
    for m in movers.mitems:
      m.update()
      m.show()
nbOriginal("mover.js")

nbText: """
### Example 7.2: the Game of Life

The board is `array[80, array[30, int]]`, a value of fixed size known to the compiler. The book
needs a `create2DArray` helper and a fresh array every frame; here `generation` returns the next
board and `board = generation(board)` replaces it. It runs at 8 generations a second, slower than
the book's 60, so you can watch patterns live and die. Tap the board to sow it again.
"""
nbSketch("**Example 7.2** the Game of Life, 80 × 30 cells, 8 generations a second"):
  const
    w = 8
    cols = 640 div w
    rows = 240 div w
  type Board = array[cols, array[rows, int]]

  proc sow(): Board =
    for i in 1 ..< cols - 1:
      for j in 1 ..< rows - 1:
        result[i][j] = rand(1)

  func generation(board: Board): Board =
    for i in 1 ..< cols - 1:       # skipping the edge cells, as the book does
      for j in 1 ..< rows - 1:
        var neighbors = -board[i][j]
        for k in -1..1:
          for l in -1..1:
            neighbors += board[i + k][j + l]
        result[i][j] =
          if board[i][j] == 1 and neighbors < 2: 0      # loneliness
          elif board[i][j] == 1 and neighbors > 3: 0    # overpopulation
          elif board[i][j] == 0 and neighbors == 3: 1   # birth
          else: board[i][j]                             # stasis

  var board: Board
  setup:
    createCanvas(640, 240)
    frameRate(8)
    randomize()
    board = sow()
  draw:
    stroke(0)
    for i in 0 ..< cols:
      for j in 0 ..< rows:
        fill(255 - board[i][j] * 255)
        square(i * w, j * w, w)
    board = generation(board)
  mousePressed:
    if mouseX in 0.0..width and mouseY in 0.0..height:   # a tap on the board, not the page
      board = sow()
nbOriginal("life.js")

nbText: """
### Example 8.9: an L-system, grown by the compiler

The L-system rewrites `F` into `FF+[+F-F-F]-[-F+F+F]` four times. In Nim, `const sentence =
generate("F", 4)` runs `generate` while compiling: the browser receives the finished sentence as a
string, already grown. To play, the sketch then draws a little more of it each frame, so the plant
grows, and lets the angle sway in a breeze.
"""
nbSketch("**Example 8.9** an L-system, four generations, computed at compile time"):
  func rule(c: char): string =
    case c
    of 'F': "FF+[+F-F-F]-[-F+F+F]"
    else: $c

  func generate(axiom: string, generations: int): string =
    result = axiom
    for _ in 1..generations:
      var next = ""
      for c in result: next.add rule(c)
      result = next

  const sentence = generate("F", 4)   # computed while compiling

  proc render(s: string, len, angle: float) =
    stroke(36, 80, 40)
    for c in s:
      case c
      of 'F':
        line(0, 0, 0, -len)
        translate(0, -len)
      of 'G': translate(0, -len)
      of '+': rotate(angle)
      of '-': rotate(-angle)
      of '[': push()
      of ']': pop()
      else: discard

  setup:
    createCanvas(640, 240)
  draw:
    background(255)
    translate(width / 2, height)
    let grown = min(sentence.len, frameCount * 40)   # grow: more of the sentence each frame
    let breeze = degToRad(25.0) + 0.03 * sin(frameCount / 40)
    render(sentence[0 ..< grown], 4, breeze)
nbOriginal("lsystem.js")

nbText: """
### Example 10.1: a perceptron, trained twice

The perceptron learns which side of the line `y = 0.5x + 1` a point is on. Its code is in
`brain.nim`, which imports no p5:
"""
nbFile("`sketches/brain.nim`", "nim", sketchSource("sketches/brain.nim"))
nbText: """
So the page build trains it first, natively, as C, and prints how well it does after each pass
over 2,000 points:
"""
nbCode:
  randomize(2024)
  var p = newPerceptron(3, 0.0001)
  let training = trainingSet(2000)
  let test = trainingSet(1000)
  proc accuracy(p: Perceptron): float =
    var right = 0
    for pt in test:
      if p.feedforward(pt) == answer(pt): inc right
    right / test.len
  echo "before training: ", formatFloat(accuracy(p) * 100, ffDecimal, 1), "%"
  for pass in 1..5:
    for pt in training: p.train(pt, answer(pt))
    echo "after pass ", pass, ": ", formatFloat(accuracy(p) * 100, ffDecimal, 1), "%"
nbText: """
And here is the same `brain.nim`, compiled to JavaScript, learning live a few points at a time as
in the book. Grey dots are points it thinks are above the line.
"""
nbSketch("**Example 10.1** a perceptron finding the line (600 of the 2,000 points drawn)"):
  var perceptron: Perceptron
  var training: seq[array[3, float]]
  var count = 0
  setup:
    createCanvas(640, 240)
    randomize()
    perceptron = newPerceptron(3, 0.0001)
    training = trainingSet(2000)
  draw:
    background(255)
    translate(width / 2, height / 2)
    scale(1, -1)                 # y up, as in a maths book
    stroke(0)
    strokeWeight(2)
    line(-width / 2, f(-width / 2), width / 2, f(width / 2))
    for _ in 1..5:               # five points a frame, one at a time as in the book
      perceptron.train(training[count], answer(training[count]))
      count = (count + 1) mod training.len
    strokeWeight(1)
    for pt in training[0 ..< 600]:
      if perceptron.feedforward(pt) > 0: fill(127) else: fill(255)
      circle(pt[0], pt[1], 7)
nbOriginal("perceptron.js")

nbText: """
### Example 5.9, gone wild: a flock of crowns

Craig Reynolds' boids from chapter 5, each one a small Nim crown. Press and hold to scare them.
There is a quiet fix in here, too. In the JavaScript, each boid moves as soon as it is updated, so
the boids later in the array steer by neighbours that already moved this frame. In Nim,
`let before = flock` copies the whole flock, so every crown steers by where the others *were*:
the simultaneous update the model describes, for the price of one line.
"""
nbSketch("**Example 5.9** flocking: separation, alignment, cohesion, and a finger to flee"):
  type Boid = object
    pos, vel: Vec

  const
    maxSpeed = 3.0
    maxForce = 0.05
    r = 7.0

  func steer(b: Boid, desired: Vec): Vec =
    (desired.setMag(maxSpeed) - b.vel).limit(maxForce)   # Reynolds: desired minus velocity

  func flockForce(b: Boid, others: openArray[Boid]): Vec =
    var sep, ali, coh: Vec
    var nSep, nNear = 0
    for o in others:
      let d = dist(b.pos, o.pos)
      if d > 0 and d < 25:
        sep += (b.pos - o.pos).normalize / d
        inc nSep
      if d > 0 and d < 50:
        ali += o.vel
        coh += o.pos
        inc nNear
    if nSep > 0 and sep.mag > 0: result += b.steer(sep) * 1.5   # separation
    if nNear > 0:
      result += b.steer(ali)                                    # alignment
      result += b.steer(coh / nNear.float - b.pos)              # cohesion

  proc wrap(v: Vec): Vec =
    result = v
    if result.x < -r: result.x = width + r
    if result.y < -r: result.y = height + r
    if result.x > width + r: result.x = -r
    if result.y > height + r: result.y = -r

  proc show(b: Boid) =
    push()
    translate(b.pos.x, b.pos.y)
    rotate(b.vel.heading + PI / 2)   # the crown points where it flies
    fill(255, 214, 10)
    stroke(60, 40, 0)
    strokeWeight(1)
    beginShape()
    for (x, y) in [(-r, r), (r, r), (r, -r), (r / 2, 0.0), (0.0, -r * 1.4),
                   (-r / 2, 0.0), (-r, -r)]:
      vertex(x, y)
    endShape(CLOSE)
    pop()

  var flock: seq[Boid]
  setup:
    createCanvas(640, 240)
    randomize()
    for _ in 1..90:
      flock.add Boid(pos: vec(width / 2, height / 2), vel: randomUnit())
  draw:
    background(24, 32, 48)
    let before = flock               # a copy: the snapshot every crown reads
    let finger = vec(mouseX, mouseY)
    for b in flock.mitems:
      var force = b.flockForce(before)
      if mouseIsPressed and dist(b.pos, finger) < 80:
        force += b.steer(b.pos - finger) * 4   # flee the finger
      b.vel = (b.vel + force).limit(maxSpeed)
      b.pos = wrap(b.pos + b.vel)
      b.show()
nbOriginal("boid.js")

# ====================================================================== nimarray
nbText: &"""
## Would nimarray help?

"nimarray" here is the array library planned for the SciPy and scikit-learn work (see
[An array for scientific Nim]({arrayPage}); its name is not settled, and no package by that name
is on nimble today). Both sides:

**Against, for most of the book.** The Nature of Code teaches by having you write the loop: sum
the neighbours, step every particle, add up the forces. An array library replaces those loops with
one call, which is the opposite of the lesson. Its vectors are 2D, and a `Vec` of two floats is a
better fit than a general array. Its data are small: 80 × 30 cells, a few hundred boids.

**For, in three places:**

- **Chapters 10 and 11.** After the hand-written perceptron the book switches to ml5.js for
  multilayer networks and neuroevolution. That is the biggest dependency gap of a Nim port, and
  matrices are exactly what nimarray is for. A small MLP on nimarray, readable and running in the
  browser, would replace ml5 and be a showcase for the library.
- **A second take on chapter 7.** After the loop version, the Game of Life as array operations
  (the neighbour count is a sum of eight shifted copies of the board) is a good "now see it
  another way" exercise, the way the book itself returns to ideas.
- **Dogfooding.** A port is a set of small, visual programs that must run on the **JS backend**.
  That is a requirement the SciPy plan does not have yet, and the book would test it early.
"""
nbFile("chapter 7 with an array library: an imagined API, not code that runs today", "nim", """
let neighbors = sum(for (di, dj) in around: board.roll(di, dj))  # eight shifted copies
board = where((board == 1 and neighbors in 2..3) or (board == 0 and neighbors == 3), 1, 0)""")
nbNote nkIdea, """
So: not a dependency of the port, but a natural guest in its last two chapters, and the port a
natural test bed for it.
"""

# ====================================================================== rough edges
nbText: """
## Rough edges found in p5nim, and a local fix

p5nim and its nimib helpers did the job: the sketches above are p5nim calls, written as in
p5nim's global mode. But a page of several sketches needs p5's instance mode, and that is where
six things bit. Rather than work around them in every sketch, the page fixes them in one small
module, `lib/p5sketch.nim`, and one nimib helper, `nbSketch` (in `lib/blocks.nim`), written so
that they can move into p5nim later.
"""
nbNote nkRock, """
1. **Instance mode crashes the Nim 2.2.4 JS compiler** when `instance(...)` is at the top level of
   a module (`jsgen.nim(1236, 7) env is missing`), which is where p5nim's `nbP5Instance` puts it.
   *Fix*: `sketch(id)` wraps the instance in a proc.
2. **The instance rewrite reaches only `setup` and `draw`**, and only direct p5 calls there. A
   helper proc that draws had to take the instance as a parameter, and `mouseX` inside a call to a
   non-p5 proc (`vec(mouseX, mouseY)`) failed at run time with "mouseX is not defined".
   *Fix*: `sketch` rewrites the whole body, helper procs included, using the list of wrapped procs
   that p5nim already keeps; it also knows `width`, `height`, `frameCount` and the event handlers
   (`mousePressed:` and the rest), so the sketches read like the book.
3. **`scale(1, -1)` is ambiguous**: two overloads, `scale(s, y)` and `scale(s, z)`, have the same
   types. *Fix*: one `scale(x, y)`.
4. **p5's `PI`, `TAU`, `sin` clash with `std/math`**, and in instance mode p5's globals do not
   exist (they live on the instance), so `CLOSE` or `PI` failed at run time. *Fix*: those names
   come from `std/math`, and the mode constants are plain Nim strings.
5. **Missing bindings**: no `circle`, `square`, `frameRate`, `noise`, `random`, `randomGaussian`,
   `text` in instance mode. *Fix*: added.
6. **p5.js 1.5 from cdnjs**: p5nim's `nbUseP5` loads p5.js 1.5.0. The book's examples now load
   p5.js 2.2, whose [2.0 release]({p52}) changed loading (no `preload`, async `setup`) among
   other things. *Fix for now*: `nbUseP5Sketches` pins p5.js 1.11.13, the last 1.x, from
   jsDelivr's npm mirror (which artifacts allow). Moving p5nim to p5.js 2 is real work.
""".replace("{p52}", p52)
nbFolded("`lib/p5sketch.nim`: the improved instance mode, to upstream", "nim", sketchSource("lib/p5sketch.nim"))

# ====================================================================== benefits and risks
nbText: """
## What a port would give

- **For learners**: a well-loved course in a typed, compiled language, where the compiler catches
  what JavaScript lets through, and where values make the vector and flock lessons clearer
  (two examples above). The same code runs in the browser and as a native program, so the
  perceptron can be trained natively and shown on the web.
- **For Nim**: an onramp from the creative coding community, a place on natureofcode.com's list of
  ports (seen by the book's readers and the Coding Train audience), and a gallery of short,
  pretty programs that show the JS backend at work.
- **For the ecosystem**: a real workload for p5nim (six rough edges in six sketches), for nimib and
  nimibook as the medium, and for nimarray on the JS backend in chapters 10 and 11.
- **For nimib**: every chapter as a nimib page with live sketches is the kind of page nimib was
  made for, and a strong demo of it.
"""

nbText: &"""
## Risks, and how to respect the book

- **Licence.** The book and its 2024 examples are [CC BY-NC-SA 4.0]({ccByNcSa}) (the [credits
  page]({nocCredits})): credit "Daniel Shiffman, published by No Starch Press® Inc.", link the
  licence, say what changed, no commercial use, and share the port under the same licence. The two
  MIT ports derive from the 2014 examples, which were MIT; a port of the 2024 examples should not
  assume that. This page and its sketches are adaptations under CC BY-NC-SA 4.0.
- **Translation rights are reserved** by the publisher, and are not covered by the licence. A port
  should carry code and its own short notes, link to the book for the explanations, and not
  rewrite the book's prose in Nim terms.
- **Respect, in practice**: keep the book's numbering and names so readers can follow along, link
  every example to its original and its chapter, tell people to read and buy the book, and ask
  (by the issue the README describes) before calling it anything official.
- **Size.** 165 example folders. Chapters 0 to 5 are a straight port (about 100 folders);
  chapter 6 needs a physics engine on the JS backend; chapters 10 and 11 need a neural network
  library.
- **p5nim is a dependency to maintain**: last commit June 2023, p5.js 1.x, the six rough edges
  above (fixed here, not yet upstream). A port means taking p5nim seriously first, and later
  moving it to p5.js 2.
- **Mirror or idiom.** Too idiomatic and the port no longer follows the book; too literal and it
  is JavaScript with Nim syntax. The examples above mirror the structure and change only what
  Nim teaches better, saying so each time.
- **Phones and page weight.** Six live sketches on one page are fine on a recent phone; a chapter
  with twenty would want to start each sketch only when it scrolls into view.
"""

# ====================================================================== plan
nbText: &"""
## A plan, if you want one

1. **Upstream the fixes to p5nim first**: `lib/p5sketch.nim` and `nbSketch` as small pull
   requests (the instance rewrite, the missing bindings, `scale`, the constants, a pinned p5.js),
   then plan the move to p5.js 2.
2. **A repository, `nature-of-code-nim`**, laid out like the Processing port (`chapter0/`,
   `example_0_1_...`, the book's names) with a contributor guide that says "mirror the structure,
   Nim where it teaches, a note when you deviate". Licence CC BY-NC-SA 4.0.
3. **A [nimibook]({nimibook}) site**: one page per chapter, each example a live sketch with its Nim
   code and a link to the p5.js original and the book's section. Phone first.
4. **Chapters 0 and 1 first** (36 folders), then [open the issue]({nocIssues}) to be listed. The
   rest chapter by chapter; chapters 6, 10 and 11 last, with a matter.js binding and a small MLP
   (on nimarray when it is ready).
5. **Then go wild where it fits**: native builds of the same sketches, a Nimony build when its JS
   story allows, and the exercise solutions as a contributor on-ramp.
"""

nbText: &"""
## Sources

- The book's repository, [nature-of-code/noc-book-2]({nocRepo}) at commit 03b9a7e (6 May 2026):
  its README (ports process, errata, exercises), `content/xx_2_resources.html` (the list of ports),
  `content/xx_3_image_credits.html` (licence and translation rights), and
  [`content/examples`]({nocExamples}) (counts, the p5.js versions each example loads, and the six
  originals shown above, copied unchanged into `src/originals/`).
- The READMEs of the ports in the table, read 24 Dec 2026.
- p5nim at commit cee7207 (June 2023), used through `lib/p5sketch.nim`; the nimble package list
  for the Nim pieces.
- natureofcode.com itself was blocked in the environment that built this page; its content is
  the same repository.
- Built with Nim {NimVersion} and nimib; the sketches are compiled by nimib's `nbJsFromCode`
  (`nim js -d:danger`) and run on p5.js 1.11.13.
"""

nbSave
addToc(nb.doc.filename)

# a one-paragraph description for the artifact gallery's search (claude:search), after <title>
block:
  let path = nb.doc.filename
  const search = """<meta name="claude:search" content="The Nature of Code by Daniel Shiffman ported to the Nim programming language: how other ports were made, which Nim libraries a port would use (p5nim, nimib, nimibook, an array library), six examples running live (random walk, movers, Game of Life, L-system, perceptron, flocking as Nim crowns), rough edges in p5nim, benefits, licence and other risks, and a plan.">"""
  writeFile(path, readFile(path).replace("</title>", "</title>\n" & search))
