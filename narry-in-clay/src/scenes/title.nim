## "NARRY in rolled clay on a snowy table: the letters hop in turn, a snowman waves, snow falls on twos. Loops."
import ../plastilina, ../palette

proc build(ctx: Ctx): Live =
  let fit = proc (a: float) = ctx.camera.frame(a, target = [0.2, 0.7, 0.3], dir = [0.0, 0.3, 1], width = 6.8, height = 3.0)
  fit(ctx.aspect)

  # The word: five letters, each its own mesh, so each can hop.
  let word = text("NARRY", [porphyry, glass, gold, malachite, porphyry], size = 0.92, seed = 3)
  word.at = [-0.75, 0, 0.1]
  ctx.scene.add word
  # The line under it, smaller and flat on the snow: slabs cut from a sheet, so they read as a caption.
  let line = text("ARRAYS FOR NIM", [glass], size = 0.24, style = "slab", seed = 5, spacing = 0.18)
  line.at = [-0.75, 0, 0.95]
  ctx.scene.add line
  # Firs behind, paler and softer because they are far: depth.
  for i, x in [-3.0, -1.6, 0.9, 3.4]:
    let h = 1.0 + 0.25 * (i mod 2).float
    let fir = blend(0.05, cone(0, 0.15, 0, 0.42, 0.04, h), cylinder(0, 0.1, 0, 0.08, 0.12, 0.03))
    let m = piece(fir, [-0.55, -0.05, -0.55, 0.55, h + 0.3, 0.55], 0x6f9a86, opts(seed = 30 + i, dents = 2))
    m.at = [x, 0, -1.6 - 0.3 * (i mod 2).float]
    ctx.scene.add m

  # A snowman: three balls melted into each other, coal eyes, a carrot, a scarf in porphyry.
  let man = newGroup()
  man.at = [2.35, 0, -0.1]
  man.rotation.y = -0.35
  let body = blend(0.12, sphere(0, 0.42, 0, 0.44), sphere(0, 1.0, 0, 0.32))
  man.add piece(body, [-0.6, -0.05, -0.6, 0.6, 1.4, 0.6], snow, opts(seed = 7, dents = 3))
  let head = newGroup()
  head.at = [0.0, 1.45, 0]
  head.add piece(sphere(0, 0, 0, 0.24), [-0.32, -0.32, -0.32, 0.32, 0.32, 0.32], snow, opts(seed = 8, floating = true))
  for side in [-1.0, 1.0]:
    let e = eye(0.055)
    e.at = [side * 0.09, 0.06, 0.21]
    head.add e
  head.add piece(capsule([0.0, -0.01, 0.17], [0.0, -0.04, 0.46], 0.05, 0.012), [-0.09, -0.12, 0.08, 0.09, 0.08, 0.52], carrot,
                 opts(seed = 9, floating = true))
  man.add head
  man.add piece(torus(0, 1.22, 0, 0.27, 0.07), [-0.4, 1.1, -0.4, 0.4, 1.34, 0.4], porphyry, opts(seed = 10, floating = true))
  man.add piece(capsule([0.22, 1.25, 0.02], [0.18, 0.95, 0.28], 0.06, 0.05), [0.05, 0.85, -0.1, 0.35, 1.35, 0.4], porphyry,
                opts(seed = 11, floating = true))
  # The arm that waves turns about the shoulder: the group sits there, the twig points out of it.
  let arm = newGroup()
  arm.at = [-0.28, 1.0, 0]
  arm.add piece(blend(0.03, capsule([0.0, 0, 0], [-0.55, 0.3, 0], 0.035, 0.025), capsule([-0.4, 0.22, 0], [-0.5, 0.42, 0.02], 0.022, 0.018)),
                [-0.7, -0.1, -0.1, 0.1, 0.55, 0.12], twig, opts(seed = 12, floating = true))
  man.add arm
  man.add piece(capsule([0.28, 1.0, 0], [0.75, 0.75, 0.05], 0.035, 0.025), [0.15, 0.6, -0.1, 0.85, 1.1, 0.15], twig,
                opts(seed = 13, floating = true))
  ctx.scene.add man

  # Snow: one flake sculpted, cloned. Each falls from its own height at its own pace and wraps around,
  # so the loop closes: after `seconds` every flake has fallen a whole number of times.
  const flakes = 40
  let flake = piece(sphere(0, 0, 0, 0.05), [-0.08, -0.08, -0.08, 0.08, 0.08, 0.08], snow, opts(seed = 20, floating = true, detail = 70))
  var snowfall: seq[Obj]
  for i in 0 ..< flakes:
    let f = flake.clone
    let s = 0.6 + 0.8 * frac(sin(i.float * 12.9898) * 43758.5453)
    f.scale.set(s, s, s)
    ctx.scene.add f
    snowfall.add f

  let seconds = 4.0
  live(proc (t: float) =
    # The letters hop one after another, a quarter of a second apart, then rest.
    for i, l in word.children:
      let local = t - 0.25 * i.float
      if local >= 0 and local < 0.6:
        let h = hop(local, 0.6, 0.38)
        l.position.y = h.y
        squash(l, h.s)
      else:
        l.position.y = 0
        squash(l, 1)
    # Wave: three swings in the second half of the loop.
    let w = t - 2.0
    arm.rotation.z = if w > 0: -0.5 * sin(w * 1.5 * TAU / 1.0) * sin(PI * w / 2.0) else: 0.0
    head.rotation.z = if w > 0: 0.08 * sin(PI * w / 2.0) else: 0.0
    for i, f in snowfall:
      let r = frac(sin(i.float * 78.233) * 9631.17)
      let laps = 1.0 + floor(r * 2)                     # 1 or 2 falls per loop
      let p = frac(t / seconds * laps + r)
      let x = -3.2 + 6.8 * frac(r * 7.31)
      f.at = [x + 0.12 * sin(TAU * p * 2 + r * 9), 3.4 - 3.4 * p, -1.0 + 2.2 * frac(r * 3.7)]
  , fit)

clayScene(meta(seconds = 4, light = "snow", backdrop = sky, floor = 0xeef3f8, focus = 0.5, band = 0.35, blur = 1.4), build)
