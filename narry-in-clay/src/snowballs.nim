## The 24 snowballs and their tray, shared by the dance (a film) and the playground (live in the page).
## narry says where each ball goes; this module only sculpts them and turns places into positions.
import narry
import plastilina, palette

const
  gap* = 0.5      ## from one ball to the next
  r* = 0.19       ## a ball's radius
  count* = 24

proc places*(m: Array): seq[Vec3] =
  ## Where each ball stands when the balls are laid out as m: ball k goes where the value k is.
  let c = m.shape[1].float
  let rows = m.shape[0].float
  let at = argsort(reshape(m, [-1]))        # at[k]: the place of value k, in reading order
  let col = remainder(at, asarray(c))
  let row = floor((at - col) / c)
  let x = (col - (c - 1) / 2) * gap         # broadcasting: one line for every ball
  let z = (row - (rows - 1) / 2) * gap
  let xs = values(x).f
  let zs = values(z).f
  for k in 0 ..< xs.len: result.add [xs[k], 0.16, zs[k]]

proc ballColor*(k: int): Color =
  ## Which value a ball is, as a colour: blue glass, through porphyry, to gold.
  let u = k / (count - 1)
  if u < 0.5: mix(glass, porphyry, u * 2) else: mix(porphyry, gold, u * 2 - 1)

proc tray*(halfX = 2.15, halfZ = 1.6): Obj =
  piece(box(0, 0.08, 0, halfX, 0.08, halfZ, 0.07), [-halfX - 0.2, -0.05, -halfZ - 0.2, halfX + 0.2, 0.3, halfZ + 0.2],
        0xe9eef5, opts(seed = 3, dents = 3, flats = 6, detail = 40, wax = 0.3))

proc snowballs*(): seq[Obj] =
  ## Each ball is a group: the clay and two eyes, so it can hop, squash and turn as one.
  for k in 0 ..< count:
    let b = newGroup()
    b.add piece(sphere(0, r, 0, r), [-r - 0.06, -0.05, -r - 0.06, r + 0.06, 2 * r + 0.06, r + 0.06], ballColor(k),
                opts(seed = 40 + k, detail = 70))
    for side in [-1.0, 1.0]:
      let e = eye(0.045)
      e.at = [side * 0.07, r * 1.25, r * 0.85]
      e.rotation.x = -0.35
      b.add e
    result.add b

proc pose*(b: Obj, a, z: Vec3, p: float) =
  ## A ball p of the way on its hop from a to z: an arc, stretched in the air, squashed on landing.
  let e = easeInOut(clamp(p, 0, 1))
  b.at = [a[0] + (z[0] - a[0]) * e, a[1] + 0.45 * sin(PI * e), a[2] + (z[2] - a[2]) * e]
  squash(b, if p > 0 and p < 1: 1.12 elif p >= 1 and p < 1.25: 0.85 else: 1.0)
  b.rotation.y = if p > 0 and p < 1 and (a[0] != z[0] or a[2] != z[2]): arctan2(z[0] - a[0], z[2] - a[2]) * 0.4 else: 0.0
