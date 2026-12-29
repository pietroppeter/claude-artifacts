## "A snow crystal grows on a clay stand, one replacement piece at a time, while a snowball watches. Loops."
## The crystal is not made of the kit's shapes: its distance function is a Nim proc, six-fold, written here.
import ../plastilina, ../palette

func segment(px, py, ax, ay, bx, by, r: float): float =
  ## Distance from (px, py) to a rod from a to b of radius r, in the plane.
  let (pax, pay, bax, bay) = (px - ax, py - ay, bx - ax, by - ay)
  let h = clamp((pax * bax + pay * bay) / (bax * bax + bay * bay), 0, 1)
  hypot(pax - bax * h, pay - bay * h) - r

func crystal(size: float): Shape =
  ## A six-armed crystal in the xy plane, `size` long arms, each with side branches that shrink to the tip.
  let width = 0.045 + 0.02 * size
  result = proc (x, y, z: float): float =
    # Fold the plane: every point goes to the first twelfth of the circle, so one arm draws all six,
    # mirrored on both sides.
    let sector = PI / 3
    var a = arctan2(y, x)
    a = a - sector * floor(a / sector + 0.5)
    a = abs(a)
    let rad = hypot(x, y)
    let (px, py) = (rad * cos(a), rad * sin(a))
    var d = segment(px, py, 0, 0, size, 0, width)                       # the arm
    d = min(d, rad - (0.12 + 0.05 * size))                              # the hexagon in the middle, round
    for i in 1 .. 3:                                                    # three pairs of branches
      let at = size * (0.25 + 0.22 * i.float)
      if at < size:
        let l = (size - at) * 0.55
        d = min(d, segment(px, py, at, 0, at + l * cos(sector), l * sin(sector), width * 0.8))
    # From the flat shape to a slab with rolled edges: thick in the middle, thinner at the tips.
    let h = 0.05 - 0.02 * rad
    let rim = 0.03
    hypot(max(d + rim, 0), max(abs(z) - h, 0)) + min(max(d + rim, abs(z) - h), 0) - rim

proc build(ctx: Ctx): Live =
  let fit = proc (a: float) = ctx.camera.frame(a, target = [0.3, 0.95, 0], dir = [0.0, 0.2, 1], width = 3.6, height = 2.4)
  fit(ctx.aspect)

  # The stand: a cone of clay on the snow, with the crystal's stalk in its top.
  ctx.scene.add piece(blend(0.06, cylinder(0, 0.06, 0, 0.36, 0.06, 0.04), cone(0, 0.08, 0, 0.16, 0.04, 0.4)),
                      [-0.45, -0.05, -0.45, 0.45, 0.5, 0.45], glass, opts(seed = 4, dents = 3))

  # Replacement animation: six crystals, each a little bigger, sculpted once. Each frame shows one.
  const stages = 6
  var grown: seq[Obj]
  for s in 1 .. stages:
    let size = 0.2 + 0.55 * s.float / stages
    let reach = size + 0.15
    let m = piece(crystal(size), [-reach, -reach, -0.1, reach, reach, 0.1], snow,
                  opts(seed = 70 + s, lumps = 0.4, dents = 1, detail = 64, floating = true, shine = 0.6))
    m.at = [0.0, 0.4 + size, 0]     # one arm points down, its tip in the stalk
    ctx.scene.add m
    grown.add m

  # The watcher: the first ball of the array, blue glass, with big eyes.
  let pal = newGroup()
  pal.add piece(sphere(0, 0.22, 0, 0.22), [-0.3, -0.05, -0.3, 0.3, 0.5, 0.3], glass, opts(seed = 90, detail = 70))
  for side in [-1.0, 1.0]:
    let e = eye(0.055)
    e.at = [side * 0.08, 0.3, 0.18]
    e.rotation.x = 0.35             # looks up at the crystal
    e.rotation.y = 0.4
    pal.add e
  pal.at = [1.15, 0, 0.35]
  ctx.scene.add pal

  let seconds = 6.0
  live(proc (t: float) =
    # Grow for three seconds (half a second a stage), hold, then melt back in the last half second.
    let s = if t < 3: int(t / 0.5) elif t < 5.5: stages - 1 else: int((seconds - t) / 0.1)
    for i, m in grown:
      m.visible = i == clamp(s, 0, stages - 1)
      m.rotation.z = PI / 2 + 0.04 * sin(TAU * t / seconds)   # an arm down, and a slow sway
    # The watcher hops twice when the crystal is whole.
    let h = if t >= 3 and t < 4.2: hop(t - 3, 0.6, 0.25) else: hop(0, 0.6, 0)
    pal.position.y = h.y
    squash(pal, h.s)
  , fit)

clayScene(meta(seconds = 6, light = "snow", backdrop = 0xcfdeee, floor = 0xeef3f8, focus = 0.5, band = 0.4, blur = 1.6), build)
