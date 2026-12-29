## "Twenty-four snowballs with eyes on a clay tray: they are the array A, and they hop to where
## A.T, a reshape and a flip put each of them. narry says where; the clay only follows. Loops."
import narry
import ../plastilina, ../palette, ../snowballs

const
  hold = 0.5                 # seconds each arrangement is held
  move = 1.0                 # seconds to hop to the next
  phase = hold + move

proc build(ctx: Ctx): Live =
  let fit = proc (a: float) = ctx.camera.frame(a, target = [0.0, 0.3, -0.35], dir = [0.0, 0.85, 1], width = 5.0, height = 4.0)
  fit(ctx.aspect)

  let A = arange(24.0).reshape([4, 6])
  let shapes = [A, A.T, A.reshape([3, 8]), flip(A, axis = 1)]
  var steps: seq[seq[Vec3]]
  for m in shapes: steps.add places(m)
  steps.add steps[0]                         # and back to A, so the loop closes

  ctx.scene.add tray()
  let balls = snowballs()
  for b in balls: ctx.scene.add b

  # One caption for each arrangement, standing behind the tray; only the current one shows (replacement animation).
  var captions: seq[Obj]
  for i, words in ["A", "A.T", "RESHAPE", "FLIP", "A"]:
    let cap = text(words, [porphyry], size = 0.42, seed = 60 + i)
    cap.at = [0.0, 0.0, -2.35]
    ctx.scene.add cap
    captions.add cap

  live(proc (t: float) =
    let i = min(int(t / phase), shapes.len - 1)
    let local = t - i.float * phase
    let swap = local >= hold + move / 2
    for c, cap in captions: cap.visible = (c == i and not swap) or (c == i + 1 and swap)
    for k, b in balls:
      # Each ball sets off a little after the one before it: a ripple through the array.
      b.pose(steps[i][k], steps[i + 1][k], (local - hold - k.float * 0.012) / (move - 0.3))
  , fit)

clayScene(meta(seconds = phase * 4, light = "snow", backdrop = sky, floor = 0xeef3f8, focus = 0.45, band = 0.45, blur = 1.2), build)
