## argilla: clay sculpted in Nim, as array code. A shape is a distance field on a narry grid;
## lumps, thumb dents and fingerprints are arrays added to it; Surface Nets turns it into a mesh.
## The mesh then goes to Bloodshot, which path-traces it with subsurface light.
import std/[math, random, strformat]
import narry

type
  Grid* = object
    n*: int                    ## cells a side
    lo*, step*: array[3, float]
    x*, y*, z*: Array          ## shape [n,1,1], [1,n,1], [1,1,n]: broadcasting makes the whole grid
  Mesh* = object
    p*, nrm*: seq[array[3, float32]]
    tri*: seq[array[3, uint32]]

proc grid*(lo, hi: array[3, float], n: int): Grid =
  result.n = n
  result.lo = lo
  for a in 0 .. 2: result.step[a] = (hi[a] - lo[a]) / (n - 1).float
  result.x = linspace(lo[0], hi[0], n).reshape([n, 1, 1])
  result.y = linspace(lo[1], hi[1], n).reshape([1, n, 1])
  result.z = linspace(lo[2], hi[2], n).reshape([1, 1, n])

# ---- shapes: each is one line of array arithmetic over the grid
proc sphere*(g: Grid, c: array[3, float], r: float): Array =
  sqrt(square(g.x - c[0]) + square(g.y - c[1]) + square(g.z - c[2])) - r

proc ellipsoid*(g: Grid, c, r: array[3, float]): Array =
  ## A bound, not exact, but good near the surface.
  let k = sqrt(square((g.x - c[0]) / r[0]) + square((g.y - c[1]) / r[1]) + square((g.z - c[2]) / r[2]))
  (k - 1.0) * min(r[0], min(r[1], r[2]))

proc blend*(a, b: Array, k: float): Array =
  ## The smooth minimum: a and b melted together over a width k, as a thumb smooths a join.
  let h = clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
  b + (a - b) * h - k * h * (1.0 - h)

proc carve*(a, b: Array, k: float): Array =
  ## a with b scooped out, its edge rolled over k.
  -blend(-a, b, k)

# ---- the hand
proc hash3(x, y, z: Array, seed: float): Array =
  let s = sin(x * 127.1 + y * 311.7 + z * 74.7 + seed * 13.13) * 43758.5453
  s - floor(s)

proc noise*(g: Grid, freq: float, seed: float): Array =
  ## Value noise in -1..1: random numbers at the corners of a lattice, blended smoothly between.
  let (px, py, pz) = (g.x * freq, g.y * freq, g.z * freq)
  let (ix, iy, iz) = (floor(px), floor(py), floor(pz))
  let (fx, fy, fz) = (px - ix, py - iy, pz - iz)
  let (ux, uy, uz) = (fx * fx * (3.0 - 2.0 * fx), fy * fy * (3.0 - 2.0 * fy), fz * fz * (3.0 - 2.0 * fz))
  var acc: Array
  var first = true
  for c in 0 .. 7:
    let (dx, dy, dz) = ((c and 1).float, ((c shr 1) and 1).float, ((c shr 2) and 1).float)
    let wx = if dx == 1: ux else: 1.0 - ux
    let wy = if dy == 1: uy else: 1.0 - uy
    let wz = if dz == 1: uz else: 1.0 - uz
    let term = hash3(ix + dx, iy + dy, iz + dz, seed) * wx * wy * wz
    if first: (acc = term; first = false) else: acc = acc + term
  acc * 2.0 - 1.0

proc handmade*(g: Grid, d: Array, centre: array[3, float], radius: float, seed = 1,
               lumps = 0.012, dents = 5, dentSize = 0.09, prints = 3, boil = 0): Array =
  ## Pressed by hand: uneven pressure (lumps), thumb dents, and fingerprints, the whorls of
  ## concentric ridges a finger leaves (Hacker News asked for them).
  var r = initRand(seed)
  let ls = float(seed + 101 * boil)
  result = d + noise(g, 7.0, ls) * lumps + noise(g, 15.0, ls + 7) * (lumps * 0.35) + noise(g, 38.0, ls + 3) * (lumps * 0.22)
  proc onSurface(r: var Rand): array[3, float] =
    let (u, v) = (r.rand(1.0), r.rand(1.0))
    let th = TAU * u
    let ph = arccos(2 * v - 1)
    [centre[0] + radius * sin(ph) * cos(th), centre[1] + radius * cos(ph), centre[2] + radius * sin(ph) * sin(th)]
  for i in 0 ..< dents:
    let c = onSurface(r)
    let s = dentSize * (0.7 + 0.6 * r.rand(1.0))
    let pushed = [centre[0] + (c[0] - centre[0]) * (1 + s * 0.55), centre[1] + (c[1] - centre[1]) * (1 + s * 0.55),
                  centre[2] + (c[2] - centre[2]) * (1 + s * 0.55)]
    result = carve(result, sphere(g, pushed, s), 0.04)
  for i in 0 ..< prints:
    let c = onSurface(r)
    let dist = sqrt(square(g.x - c[0]) + square(g.y - c[1]) + square(g.z - c[2]))
    let fall = clip(1.0 - dist / 0.07, 0.0, 1.0)
    result = result + sin(dist * 260.0) * fall * 0.0035

# ---- Surface Nets: one vertex in each cell the surface crosses, a quad for each crossed edge
proc mesh*(g: Grid, d: Array): Mesh =
  let v = values(d).f
  let n = g.n
  template at(i, j, k: int): float = v[(i * n + j) * n + k]
  var index = newSeq[int32](n * n * n)
  for q in index.mitems: q = -1
  proc pos(i, j, k: float): array[3, float32] =
    [float32(g.lo[0] + i * g.step[0]), float32(g.lo[1] + j * g.step[1]), float32(g.lo[2] + k * g.step[2])]
  for i in 0 ..< n - 1:
    for j in 0 ..< n - 1:
      for k in 0 ..< n - 1:
        var sx, sy, sz = 0.0
        var count = 0
        for e in 0 .. 11:
          # the 12 edges of the cell, as pairs of corners
          const edges = [(0, 1), (2, 3), (4, 5), (6, 7), (0, 2), (1, 3), (4, 6), (5, 7), (0, 4), (1, 5), (2, 6), (3, 7)]
          let (a, b) = edges[e]
          let (ai, aj, ak) = (a and 1, (a shr 1) and 1, (a shr 2) and 1)
          let (bi, bj, bk) = (b and 1, (b shr 1) and 1, (b shr 2) and 1)
          let da = at(i + ai, j + aj, k + ak)
          let db = at(i + bi, j + bj, k + bk)
          if (da < 0) != (db < 0):
            let t = da / (da - db)
            sx += ai.float + (bi - ai).float * t
            sy += aj.float + (bj - aj).float * t
            sz += ak.float + (bk - ak).float * t
            inc count
        if count > 0:
          index[(i * n + j) * n + k] = int32(result.p.len)
          let (fi, fj, fk) = (i.float + sx / count.float, j.float + sy / count.float, k.float + sz / count.float)
          result.p.add pos(fi, fj, fk)
          # the normal: the gradient of the field, by central differences at the cell
          let (ci, cj, ck) = (clamp(int(fi + 0.5), 1, n - 2), clamp(int(fj + 0.5), 1, n - 2), clamp(int(fk + 0.5), 1, n - 2))
          var nr = [at(ci + 1, cj, ck) - at(ci - 1, cj, ck), at(ci, cj + 1, ck) - at(ci, cj - 1, ck), at(ci, cj, ck + 1) - at(ci, cj, ck - 1)]
          let l = sqrt(nr[0] * nr[0] + nr[1] * nr[1] + nr[2] * nr[2]) + 1e-12
          result.nrm.add [float32(nr[0] / l), float32(nr[1] / l), float32(nr[2] / l)]
  # Quads: for every grid edge the surface crosses, join the four cells around it.
  template cell(i, j, k: int): int32 = index[(i * n + j) * n + k]
  proc quad(m: var Mesh, a, b, c, d: int32, flip: bool) =
    if a < 0 or b < 0 or c < 0 or d < 0: return
    if flip:
      m.tri.add [a.uint32, c.uint32, b.uint32]; m.tri.add [a.uint32, d.uint32, c.uint32]
    else:
      m.tri.add [a.uint32, b.uint32, c.uint32]; m.tri.add [a.uint32, c.uint32, d.uint32]
  for i in 1 ..< n - 1:
    for j in 1 ..< n - 1:
      for k in 1 ..< n - 1:
        let d0 = at(i, j, k) < 0
        if d0 != (at(i + 1, j, k) < 0):
          result.quad(cell(i, j - 1, k - 1), cell(i, j, k - 1), cell(i, j, k), cell(i, j - 1, k), d0)
        if d0 != (at(i, j + 1, k) < 0):
          result.quad(cell(i - 1, j, k - 1), cell(i - 1, j, k), cell(i, j, k), cell(i, j, k - 1), d0)
        if d0 != (at(i, j, k + 1) < 0):
          result.quad(cell(i - 1, j - 1, k), cell(i, j - 1, k), cell(i, j, k), cell(i - 1, j, k), d0)

proc writeObj*(m: Mesh, path: string) =
  var f = open(path, fmWrite)
  defer: f.close()
  for p in m.p: f.writeLine &"v {p[0]:.5f} {p[1]:.5f} {p[2]:.5f}"
  for q in m.nrm: f.writeLine &"vn {q[0]:.4f} {q[1]:.4f} {q[2]:.4f}"
  for t in m.tri: f.writeLine &"f {t[0]+1}//{t[0]+1} {t[1]+1}//{t[1]+1} {t[2]+1}//{t[2]+1}"

when isMainModule:
  ## nim r argilla.nim out.obj [lumps dents prints seed boil]: the knobs, from the command line.
  import std/[os, strutils]
  let a = commandLineParams()
  let arg = proc (i: int, d: float): float = (if a.len > i: parseFloat(a[i]) else: d)
  let outPath = if a.len > 0: a[0] else: "ball.obj"
  # The snowball of the playground, eyes left to Bloodshot: a ball squashed a little on the floor.
  let g = grid([-0.32, -0.02, -0.32], [0.32, 0.46, 0.32], 170)
  var d = ellipsoid(g, [0.0, 0.2, 0.0], [0.21, 0.19, 0.21])
  # The boil: the same dents and prints, the lumps re-seeded, as a hand pressing a new frame.
  d = handmade(g, d, [0.0, 0.2, 0.0], 0.2, seed = int(arg(4, 7)), lumps = arg(1, 0.02),
               dents = int(arg(2, 4)), dentSize = 0.065, prints = int(arg(3, 5)), boil = int(arg(5, 0)))
  let m = mesh(g, d)
  echo m.p.len, " vertices, ", m.tri.len, " triangles"
  m.writeObj(outPath)
