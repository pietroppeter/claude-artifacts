## One snowball, the same one Bloodshot path-traces: three.js and the kit's waxy shader, through the plastilina wrapper of narry-in-clay.
import "../../narry-in-clay/src/plastilina", "../../narry-in-clay/src/palette"

proc build(ctx: Ctx): Live =
  let fit = proc (a: float) = ctx.camera.frame(a, target = [0.0, 0.2, 0], dir = [0.42, 0.18, 0.95], width = 1.0, height = 0.56)
  fit(ctx.aspect)
  let pal = newGroup()
  pal.add piece(ellipsoid(0, 0.2, 0, 0.21, 0.19, 0.21), [-0.3, -0.05, -0.3, 0.3, 0.5, 0.3], glass, opts(seed = 7, detail = 90))
  for side in [-1.0, 1.0]:
    let e = eye(0.042)
    e.at = [side * 0.07, 0.25, 0.165]
    pal.add e
  ctx.scene.add pal
  live(proc (t: float) = discard, fit)

clayScene(meta(seconds = 1, light = "snow", backdrop = 0xcfdeee, floor = 0xeef3f8, focus = 0.5, band = 0.4, blur = 1.0), build)
