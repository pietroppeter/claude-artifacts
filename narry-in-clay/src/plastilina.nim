## plastilina: write claymation scenes in Nim.
##
## claymation (github.com/fournarin/claymation) is a JavaScript clay kit for three.js. A scene is an ES module
## that exports `meta` and `build(ctx)`; `build` sculpts pieces and returns `update(t)`, which poses them
## twelve times a second. This module binds the kit for Nim's JavaScript backend, and `clayScene` writes the
## two exports, so `nim js` turns a Nim file into a scene that both the headless renderer and a web page load.
import std/[jsffi, math]
export jsffi, math

type
  Shape* = proc (x, y, z: float): float
    ## A signed distance function, negative inside. The kit's own shapes are JavaScript functions that carry
    ## a little tree, so the kit can sculpt them in WebAssembly; a Nim proc is a plain function and is
    ## sculpted in JavaScript, slower but anything goes.
  Vec3* = array[3, float]
  Bounds* = array[6, float]   ## x0, y0, z0, x1, y1, z1: the box a piece is sculpted in
  Color* = int                ## 0xRRGGBB
  V3* = ref object of JsRoot  ## a three.js Vector3 or Euler
    x*, y*, z*: float
  Obj* = ref object of JsRoot ## a three.js Object3D: a mesh, a group, an eye
    position*, rotation*, scale*: V3
    visible*: bool
    children*: seq[Obj]
    name*: cstring
  Camera* = ref object of JsRoot
  Ctx* = ref object of JsRoot ## what `build` is given
    scene*: Obj
    camera*: Camera
    aspect*: float
    headless*: bool
    kit*, THREE*: JsObject
  Live* = ref object of JsRoot
  Hop* = ref object of JsRoot
    y*, s*: float

# The kit and three.js live in module globals, set by `build` before the scene's own code runs.
{.emit: "var __kit, __THREE;".}

func arr[T](a: openArray[T]): seq[T] = @a   ## a JavaScript Array: Nim's `array[N, float]` is a Float64Array

# ---- shapes: kit.sd
proc sphere*(cx, cy, cz, r: float): Shape {.importjs: "__kit.sd.sphere(@)".}
proc ellipsoid*(cx, cy, cz, rx, ry, rz: float): Shape {.importjs: "__kit.sd.ellipsoid(@)".}
proc box*(cx, cy, cz, hx, hy, hz, r: float): Shape {.importjs: "__kit.sd.box(@)".}
proc torus*(cx, cy, cz, big, r: float): Shape {.importjs: "__kit.sd.torus(@)".}
proc cylinder*(cx, cy, cz, radius, halfHeight, r: float): Shape {.importjs: "__kit.sd.cylinder(@)".}
proc cone*(cx, cy, cz, rb, rt, h: float): Shape {.importjs: "__kit.sd.cone(@)".}
proc drop*(cx, cy, cz, rb, rt, h: float): Shape {.importjs: "__kit.sd.drop(@)".}
proc capsuleJs(a, b: seq[float], ra, rb: float): Shape {.importjs: "__kit.sd.capsule(@)".}
proc capsule*(a, b: Vec3, ra: float, rb = -1.0): Shape =
  ## A rolled coil from a to b, radius ra at a and rb at b.
  capsuleJs(arr a, arr b, ra, if rb < 0: ra else: rb)
proc coilJs(points: seq[seq[float]], r0, r1: float): Shape {.importjs: "__kit.sd.coil(@)".}
proc coil*(points: openArray[Vec3], r0: float, r1 = -1.0): Shape =
  var ps: seq[seq[float]]
  for p in points: ps.add arr(p)
  coilJs(ps, r0, if r1 < 0: r0 else: r1)

# ---- operators: kit.op
proc blendJs(k: float, f: seq[Shape]): Shape {.importjs: "__kit.op.blend(#, ...#)".}
proc unionJs(f: seq[Shape]): Shape {.importjs: "__kit.op.union(...#)".}
proc blend*(k: float, f: varargs[Shape]): Shape = blendJs(k, @f)  ## melted together over a width k
proc union*(f: varargs[Shape]): Shape = unionJs(@f)
proc carve*(k: float, a, b: Shape): Shape {.importjs: "__kit.op.carve(@)".}
proc intersect*(a, b: Shape): Shape {.importjs: "__kit.op.intersect(@)".}
proc skin*(base, region: Shape, thickness = 0.03, k = 0.02): Shape {.importjs: "__kit.op.skin(@)".}
proc move*(f: Shape, dx, dy, dz: float): Shape {.importjs: "__kit.op.move(@)".}
proc rotateX*(f: Shape, a: float): Shape {.importjs: "__kit.op.rotateX(@)".}
proc rotateY*(f: Shape, a: float): Shape {.importjs: "__kit.op.rotateY(@)".}
proc rotateZ*(f: Shape, a: float): Shape {.importjs: "__kit.op.rotateZ(@)".}
proc noise*(f: Shape, scale, amount: float, seed = 1): Shape {.importjs: "__kit.op.noise(@)".}

# ---- pieces
type PieceOpts* = object
  seed*: int
  lumps*, dents*, flats*, detail*, hand*, shine*, prints*, wax*: float
  floor*: float
  floating*: bool   ## sits on nothing: no darkening at a floor

proc pieceJs(f: Shape, b: seq[float], color: Color, o: JsObject): Obj {.importjs: "__kit.piece(@)".}
proc piece*(f: Shape, b: Bounds, color: Color, o = PieceOpts(seed: 1, lumps: -1, dents: -1, flats: -1, detail: -1,
            hand: -1, shine: -1, prints: -1, wax: -1)): Obj =
  ## Sculpts f inside b: lumps, thumb dents and the clay material, as a three.js mesh.
  ## A negative option is left to the kit's default.
  let js = newJsObject()
  js.seed = o.seed
  if o.lumps >= 0: js.lumps = o.lumps
  if o.dents >= 0: js.dents = o.dents
  if o.flats >= 0: js.flats = o.flats
  if o.detail > 0: js.detail = o.detail
  if o.floating: js.floor = jsNull else: js.floor = o.floor
  let mat = newJsObject()
  if o.hand >= 0: mat.hand = o.hand
  if o.shine >= 0: mat.shine = o.shine
  if o.prints >= 0: mat.prints = o.prints
  if o.wax >= 0: mat.wax = o.wax
  js.material = mat
  pieceJs(f, arr b, color, js)

func opts*(seed = 1, lumps = -1.0, dents = -1.0, flats = -1.0, detail = -1.0, hand = -1.0, shine = -1.0,
           prints = -1.0, wax = -1.0, floor = 0.0, floating = false): PieceOpts =
  PieceOpts(seed: seed, lumps: lumps, dents: dents, flats: flats, detail: detail, hand: hand, shine: shine,
            prints: prints, wax: wax, floor: floor, floating: floating)

proc eye*(radius: float): Obj {.importjs: "__kit.eye(#)".}
proc textJs(s: cstring, colors: seq[Color], o: JsObject): Obj {.importjs: "__kit.text(@)".}
proc text*(s: string, colors: openArray[Color], size = 1.0, style = "puffy", seed = 1, spacing = 0.14): Obj =
  ## A word in clay, one mesh per letter (in `children`), each standing on its own foot.
  let o = newJsObject()
  o.size = size; o.style = cstring style; o.seed = seed; o.spacing = spacing
  textJs(cstring s, arr colors, o)

# ---- three.js
proc newGroup*(): Obj {.importjs: "new __THREE.Group()".}
proc add*(parent, child: Obj) {.importjs: "#.add(#)".}
proc clone*(o: Obj): Obj {.importjs: "#.clone()".}
proc set*(v: V3, x, y, z: float) {.importjs: "#.set(@)".}
proc `at=`*(o: Obj, p: Vec3) = o.position.set(p[0], p[1], p[2])
proc pointLight*(color: Color, intensity, distance: float): Obj {.importjs: "new __THREE.PointLight(@)".}

# ---- stop-motion time
proc hop*(t, dur, height: float): Hop {.importjs: "__kit.hop(@)".}
proc squash*(o: Obj, s: float) {.importjs: "__kit.squash(@)".}
proc easeInOut*(t: float): float {.importjs: "__kit.ease.inOut(#)".}
proc easeOut*(t: float): float {.importjs: "__kit.ease.out(#)".}
proc easeBack*(t: float): float {.importjs: "__kit.ease.back(#)".}

proc frameJs(c: Camera, aspect: float, o: JsObject) {.importjs: "__kit.frame(@)".}
proc frame*(c: Camera, aspect: float, target, dir: Vec3, width, height: float) =
  ## Points the camera so a width x height window around target fits any screen shape.
  let o = newJsObject()
  o.target = arr target; o.dir = arr dir; o.width = width; o.height = height
  frameJs(c, aspect, o)

# ---- the scene
type Meta* = object
  seconds*: float
  loop*: bool
  light*: string      ## studio, morning, golden, overcast, rainy, night, candle or snow
  backdrop*, floor*: Color
  setSize*: float
  focus*, band*, blur*: float
  still*: float
  size*: (int, int)

proc toJs*(m: Meta): JsObject =
  result = newJsObject()
  result.seconds = m.seconds
  result.loop = m.loop
  result.light = cstring m.light
  result.size = @[m.size[0], m.size[1]]
  let s = newJsObject()
  s.backdrop = m.backdrop
  if m.floor != 0: s.floor = m.floor
  if m.setSize > 0: s.size = m.setSize
  result.set = s
  let l = newJsObject()
  l.focus = m.focus; l.band = m.band; l.blur = m.blur
  result.lens = l
  if m.still > 0: result.still = m.still

func meta*(seconds = 4.0, light = "snow", backdrop: Color = 0xdfe9f3, floor: Color = 0, setSize = 0.0,
           focus = 0.5, band = 0.3, blur = 1.6, loop = true, still = 0.0, size = (1280, 720)): Meta =
  Meta(seconds: seconds, light: light, backdrop: backdrop, floor: floor, setSize: setSize, focus: focus,
       band: band, blur: blur, loop: loop, still: still, size: size)

proc live*(update: proc (t: float), resize: proc (aspect: float) = nil): Live =
  ## What `build` returns: `update(t)` poses the scene for time t (seconds, on twos).
  let o = newJsObject()
  o.update = update
  if resize != nil: o.resize = resize
  cast[Live](o)

proc enter*(ctx: Ctx) =
  ## Makes the kit and three.js the ones the bindings above call.
  {.emit: "__kit = `ctx`.kit; __THREE = `ctx`.THREE;".}

template clayScene*(m: Meta, build: proc (ctx: Ctx): Live) =
  ## Writes the scene module's two exports, `meta` and `build`.
  let sceneMeta {.inject.} = toJs(m)
  proc sceneBuild(ctx: Ctx): Live =
    enter(ctx)
    build(ctx)
  {.emit: "export const meta = `sceneMeta`; export function build(ctx) { return `sceneBuild`(ctx); }".}

func frac*(x: float): float = x - floor(x)   ## the part after the point, always in 0 ..< 1

func mix*(a, b: Color, u: float): Color =
  ## The colour u of the way from a to b, channel by channel.
  var c = 0
  for shift in [16, 8, 0]:
    let x = (a shr shift) and 0xff
    let y = (b shr shift) and 0xff
    c = c or (int(x.float + (y - x).float * u) shl shift)
  c
