## The playground: the 24 snowballs live in the page, and buttons that call narry on the array they are.
## One Nim file is the scene (sculpt, pose) and the page around it (buttons, the array printed).
## Built with `nim js`; the page loads three.js from jsDelivr and the clay kit from kit/.
import std/[dom, strutils, sugar]
import narry
import ../plastilina, ../palette, ../snowballs

let A = arange(24.0).reshape([4, 6])
var
  m = A                      # the array the balls are now
  said = "m = A"             # how we got here, in narry
  balls: seq[Obj]
  was, goal, now: seq[Vec3]  # where each ball set off from, where it goes, where it is
  since = -10.0              # when the last move began
  clock = 0.0
  rng = randomState(2026)

proc fits(m: Array): bool = m.ndim == 2 and m.shape[1] <= 8 and m.shape[0] <= 8

proc show() =
  document.getElementById("play-said").textContent = cstring said
  # The array as narry holds it: one line a row, the values as whole numbers.
  let v = values(m).f
  let cols = m.shape[1]
  var lines: seq[string]
  for i in 0 ..< m.shape[0]:
    var line = ""
    for j in 0 ..< cols: line.add align($int(v[i * cols + j]), 3)
    lines.add line
  document.getElementById("play-array").textContent = cstring("shape " & $m.shape & "\n" & lines.join("\n"))

proc go(next: Array, how: string) =
  ## Lay the balls out as `next`: each hops from where it is now.
  var next = next
  if next.ndim == 1: next = next.reshape([m.shape[0], m.shape[1]])
  if not fits(next): return
  m = next
  said.add "\nm = " & how
  let lines = said.splitLines
  if lines.len > 6: said = lines[^6 .. ^1].join("\n")
  was = now
  goal = places(m)
  since = clock
  show()

proc build(ctx: Ctx): Live =
  let fit = proc (a: float) = ctx.camera.frame(a, target = [0.0, 0.2, 0.0], dir = [0.0, 1.1, 1], width = 4.6, height = 4.6)
  fit(ctx.aspect)
  ctx.scene.add tray(2.15, 2.15)
  balls = snowballs()
  for b in balls: ctx.scene.add b
  goal = places(m)
  was = goal
  now = goal
  live(proc (t: float) =
    clock = t
    for k, b in balls:
      let p = (t - since - k.float * 0.015) / 0.7
      b.pose(was[k], goal[k], p)
      now[k] = [b.position.x, 0.16, b.position.z]
  , fit)

# The buttons: what each does to m, in narry.
let moves: seq[(string, proc (): Array)] = @[
  ("m.T", proc (): Array = m.T),
  ("flip(m, axis = 0)", proc (): Array = flip(m, axis = 0)),
  ("flip(m, axis = 1)", proc (): Array = flip(m, axis = 1)),
  ("roll(m, 1, axis = 1)", proc (): Array = roll(m, 1, axis = 1)),
  ("m.reshape([3, 8])", proc (): Array = m.reshape([3, 8])),
  ("m.reshape([4, 6])", proc (): Array = m.reshape([4, 6])),
  ("m.reshape([8, 3])", proc (): Array = m.reshape([8, 3])),
  ("rng.permutation(m.reshape([-1]))", proc (): Array = rng.permutation(m.reshape([-1]))),
  ("sort(m, axis = 1)", proc (): Array = sort(m, axis = 1)),
  ("A", proc (): Array = A)]

let box = document.getElementById("play-moves")
for (label, f) in moves:
  let b = document.createElement("button")
  b.textContent = cstring label
  capture label, f:     # each button keeps its own label and move (a closure in a loop shares one otherwise)
    b.addEventListener("click", proc (e: Event) = go(f(), label))
  box.appendChild b
show()

# The kit's stage, a copy beside the page (kit/, pinned to a commit: the snow light is newer than npm's 1.6.0).
{.emit: "const __stage = new URL('kit/stage/stage.js', document.baseURI).href;".}
proc mount(scene: JsObject, canvas: Element) {.importjs: "import(__stage).then(({ mountStage }) => mountStage({ scene: #, canvas: # }))".}

let start = document.getElementById("play-start")
start.addEventListener("click", proc (e: Event) =
  start.style.display = "none"
  let scene = newJsObject()
  var mt = meta(light = "snow", backdrop = sky, floor = 0xeef3f8, focus = 0.5, band = 0.6, blur = 0.8, loop = false, seconds = 1e6)
  scene.meta = toJs(mt)
  scene.build = proc (ctx: Ctx): Live =
    enter(ctx)
    build(ctx)
  mount(scene, document.getElementById("play-canvas")))
