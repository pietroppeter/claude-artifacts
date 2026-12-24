## p5sketch: a few improvements on p5nim's instance mode, to upstream to p5nim later.
## The JS side: import it instead of `p5` in nbJsFromCode blocks (lib/blocks.nim's nbSketch does).
##
## - `sketch(id): body` puts a p5 instance in the div `id`, like p5nim's `instance`, but
##   - wraps it in a proc, so Nim 2.2.4's JS backend does not crash on a top-level closure
##     (`jsgen.nim(1236) env is missing`);
##   - rewrites the WHOLE body, helper procs included, not only `setup` and `draw`: `ellipse(...)`
##     becomes `ellipse(p5Inst, ...)` and `mouseX` becomes `p5Inst.mouseX` wherever they appear,
##     also inside calls to procs that are not p5's (`vec(mouseX, mouseY)`);
##   - knows the instance properties `width`, `height`, `frameCount` and the event handlers
##     (`mousePressed:`, `keyPressed:`, ...), not only `setup`, `draw` and `preload`.
## - Bindings p5nim lacks: `circle`, `square`, `frameRate`, `noise`, `random`, `randomGaussian`,
##   `text`, `textSize` (instance versions).
## - `scale(x, y)` without the ambiguous `scale(s, y)` / `scale(s, z)` pair.
## - p5's `PI`, `TAU`, `sin`, `cos`, ... are not imported: they are undefined in instance mode and
##   clash with `std/math`, which is exported instead. Mode constants are Nim strings (`CLOSE`).
import std/[macros, macrocache, math, jsffi]
# what p5nim's p5.nim imports for the JS backend, minus the names replaced below
import p5/p5js except PI, HALF_PI, QUARTER_PI, TAU, TWO_PI, sin, cos, tan, asin, acos, atan,
  scale, CLOSE, OPEN, CENTER, CORNER, CORNERS, RADIUS, LEFT, RIGHT, TOP, BOTTOM, RGB, HSB, RADIANS, DEGREES
import p5/[p5sugar, p5instance_logic, p5types]
import std/lenientops
export p5js except PI, HALF_PI, QUARTER_PI, TAU, TWO_PI, sin, cos, tan, asin, acos, atan,
  scale, CLOSE, OPEN, CENTER, CORNER, CORNERS, RADIUS, LEFT, RIGHT, TOP, BOTTOM, RGB, HSB, RADIANS, DEGREES
export p5sugar, p5instance_logic, p5types, lenientops, math

converter toFloat*(n: int): float = float(n)

const
  HALF_PI* = PI / 2
  QUARTER_PI* = PI / 4
  TWO_PI* = TAU
  CLOSE* = cstring"close"
  OPEN* = cstring"open"
  CENTER* = cstring"center"
  CORNER* = cstring"corner"
  CORNERS* = cstring"corners"
  RADIUS* = cstring"radius"
  LEFT* = cstring"left"
  RIGHT* = cstring"right"
  TOP* = cstring"top"
  BOTTOM* = cstring"bottom"
  RGB* = cstring"rgb"
  HSB* = cstring"hsb"
  RADIANS* = cstring"radians"
  DEGREES* = cstring"degrees"

# instance bindings p5nim does not have
proc circle*(p: P5Instance, x, y, d: float) {.importjs: "#.circle(@)".}
proc square*(p: P5Instance, x, y, s: float) {.importjs: "#.square(@)".}
proc scale*(p: P5Instance, s: float) {.importjs: "#.scale(@)".}
proc scale*(p: P5Instance, x, y: float) {.importjs: "#.scale(@)".}
proc frameRate*(p: P5Instance, fps: float) {.importjs: "#.frameRate(@)".}
proc noise*(p: P5Instance, x: float): float {.importjs: "#.noise(@)".}
proc noise*(p: P5Instance, x, y: float): float {.importjs: "#.noise(@)".}
proc noise*(p: P5Instance, x, y, z: float): float {.importjs: "#.noise(@)".}
proc random*(p: P5Instance, hi: float): float {.importjs: "#.random(@)".}
proc random*(p: P5Instance, lo, hi: float): float {.importjs: "#.random(@)".}
proc randomGaussian*(p: P5Instance, mean = 0.0, sd = 1.0): float {.importjs: "#.randomGaussian(@)".}
proc text*(p: P5Instance, s: cstring, x, y: float) {.importjs: "#.text(@)".}
proc textSize*(p: P5Instance, size: float) {.importjs: "#.textSize(@)".}
# instance properties, read as `width` (rewritten to `width(p5Inst)`)
proc width*(p: P5Instance): float {.importjs: "#.width".}
proc height*(p: P5Instance): float {.importjs: "#.height".}
proc frameCount*(p: P5Instance): int {.importjs: "#.frameCount".}

const
  wrappedProcs = CacheSeq"p5Procs"   # filled by p5nim's globalAndLocal
  instanceFields = CacheSeq"p5Fields"  # the fields of P5Instance (mouseX, ...)
  extraProcs = ["circle", "square", "scale", "frameRate", "noise", "random", "randomGaussian",
                "text", "textSize"]
  properties = ["width", "height", "frameCount"]
  handlers = ["setup", "draw", "preload", "mousePressed", "mouseReleased", "mouseClicked",
              "mouseMoved", "mouseDragged", "doubleClicked", "mouseWheel", "keyPressed",
              "keyReleased", "keyTyped", "touchStarted", "touchMoved", "touchEnded", "windowResized"]

proc isIn(n: NimNode, cs: CacheSeq): bool =
  if n.kind notin {nnkIdent, nnkSym}: return false
  for x in cs:
    if eqIdent(x, n): return true

proc isIn(n: NimNode, names: openArray[string]): bool =
  n.kind in {nnkIdent, nnkSym} and names.contains(n.strVal)

proc isP5Proc(n: NimNode): bool = n.isIn(wrappedProcs) or n.isIn(extraProcs)
proc isField(n: NimNode): bool = n.isIn(instanceFields) and not n.isIn(handlers)

proc rw(n, p: NimNode): NimNode =
  ## the rewrite: p5 calls get the instance as first argument, instance fields and properties
  ## are read from it, `setup:` and the other handlers become closures set on it
  case n.kind
  of nnkIdent:
    result =
      if n.isField: newDotExpr(p, n)
      elif n.isIn(properties): newCall(n, p)
      else: n
  of nnkCall, nnkCommand:
    let head = n[0]
    if n.len == 2 and n[1].kind == nnkStmtList and head.isIn(handlers):
      # `setup: body` -> `p5Inst.toJs["setup"] = proc() = body` (with [], as p5nim's global
      # `setup` template would otherwise catch `x.setup`)
      let body = rw(n[1], p)
      let lambda = newProc(params = [newEmptyNode()], body = body, procType = nnkLambda)
      return newCall(bindSym"[]=", newCall(bindSym"toJs", p), newLit(head.strVal), lambda)
    var call: NimNode
    if head.isP5Proc:
      call = newCall(head, p)
    elif head.kind == nnkDotExpr and head[1].isP5Proc:
      call = newCall(head[1], p, rw(head[0], p))   # `x.fill()` -> `fill(p5Inst, x)`
    else:
      call = newNimNode(n.kind).add(rw(head, p))
    for i in 1 ..< n.len: call.add rw(n[i], p)
    result = call
  of nnkDotExpr:
    result =
      if n[1].isP5Proc: newCall(n[1], p, rw(n[0], p))  # `x.fill` -> `fill(p5Inst, x)`
      else: newDotExpr(rw(n[0], p), n[1])              # a field name is never rewritten
  of nnkExprColonExpr, nnkExprEqExpr:
    result = newNimNode(n.kind).add(n[0], rw(n[1], p))  # names of fields and named arguments
  of nnkIdentDefs:
    result = copyNimNode(n)
    for i in 0 ..< n.len - 1: result.add n[i]          # names and type as they are
    result.add rw(n[^1], p)
  of nnkProcDef, nnkFuncDef, nnkLambda, nnkIteratorDef, nnkTemplateDef:
    result = copy(n)
    result.body = rw(n.body, p)                        # parameters as they are
  of nnkTypeSection, nnkSym, nnkAccQuoted, nnkPragma, nnkCommentStmt:
    result = n
  else:
    result = copyNimNode(n)
    for c in n: result.add rw(c, p)

macro sketch*(id: string, body: untyped): untyped =
  ## a p5 instance in the div `id`; `body` is written as in p5nim's global mode
  let p = ident"p5Inst"
  let main = genSym(nskProc, "sketchMain")
  let rewritten = rw(body, p)
  result = quote do:
    proc `main`() =
      let s = proc(`p`: P5Instance) {.closure.} =
        `rewritten`
      discard newInstance(s, cstring(`id`))
    `main`()
