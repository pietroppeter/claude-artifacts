## A tiny, classical "computer vision" for a photo of the wooden board, in plain Nim:
## no model, no OpenCV. It runs in the browser (app.nim passes the canvas pixels) and at build
## time (the page runs it on the photo in the post, to show what it finds).
##
## 1. `findBoard`: the board is the biggest blob of wood-coloured pixels; its four extreme
##    points are the corners, and the holes sit a fixed fraction inside them.
## 2. `sampleCells`: a perspective map (homography) from the 9×9 grid to the four corners of
##    the holes; the colour of each hole is the average of a small disc around its centre.
## 3. `classify`: most holes are empty, so the typical colour is "empty"; the holes far from it
##    have a peg, and k-means with the nine peg colours as seeds says which.
import std/[math, algorithm]
import colorsudoku

type
  Img* = object
    w*, h*: int
    data*: seq[uint8]     ## RGBA, row-major (what canvas getImageData gives)
  Pt* = tuple[x, y: float]
  Quad* = array[4, Pt]    ## top-left, top-right, bottom-right, bottom-left
  Rgb* = tuple[r, g, b: float]
  Lab* = tuple[l, a, b: float]
  Reading* = object
    colors*: array[81, Rgb]   ## mean colour of each hole
    labs*: array[81, Lab]
    grid*: array[81, int]     ## 0 empty, 1..9 colour
    score*: array[81, float]  ## how sure: distance margin, bigger = surer

const
  ## The nine peg colours, as they look in a photo (index = colour number of colorsudoku).
  ## The nine peg colours as they look after `whiteBalance` (measured on the photo of the box
  ## and rounded; index = colour number of colorsudoku).
  pegRgb*: array[1..9, Rgb] = [
    (160.0, 120.0, 180.0),  # 1 viola
    (245.0, 240.0, 40.0),   # 2 giallo
    (195.0, 75.0, 50.0),    # 3 rosso
    (220.0, 95.0, 125.0),   # 4 fucsia
    (245.0, 135.0, 50.0),   # 5 arancione
    (70.0, 150.0, 225.0),   # 6 blu
    (85.0, 150.0, 135.0),   # 7 verde
    (175.0, 225.0, 220.0),  # 8 acquamarina
    (235.0, 195.0, 215.0)]  # 9 rosa
  ## The median hole (empty) after white balance.
  emptyRgb*: Rgb = (190.0, 140.0, 80.0)
  ## Where the centres of the corner holes are, as a fraction of the board's side.
  holeInset* = 0.105

func px(img: Img; x, y: int): Rgb {.inline.} =
  let k = (y * img.w + x) * 4
  (img.data[k].float, img.data[k+1].float, img.data[k+2].float)

func toLab*(c: Rgb): Lab =
  ## sRGB (0..255) to CIE L*a*b*, D65.
  func lin(v: float): float =
    let v = v / 255
    if v <= 0.04045: v / 12.92 else: pow((v + 0.055) / 1.055, 2.4)
  let (r, g, b) = (lin(c.r), lin(c.g), lin(c.b))
  let x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
  let y = 0.2126 * r + 0.7152 * g + 0.0722 * b
  let z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
  func f(t: float): float =
    if t > 0.008856: cbrt(t) else: 7.787 * t + 16 / 116
  (116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z)))

func dist*(a, b: Lab): float = sqrt((a.l - b.l)^2 + (a.a - b.a)^2 + (a.b - b.b)^2)

# --- perspective -----------------------------------------------------------------------------

type Homography* = array[9, float]

func squareToQuad*(q: Quad): Homography =
  ## The projective map taking the unit square (0,0) (1,0) (1,1) (0,1) to q (Heckbert 1989).
  let (x0, y0) = q[0]
  let (x1, y1) = q[1]
  let (x2, y2) = q[2]
  let (x3, y3) = q[3]
  let sx = x0 - x1 + x2 - x3
  let sy = y0 - y1 + y2 - y3
  if abs(sx) < 1e-9 and abs(sy) < 1e-9:
    return [x1 - x0, x2 - x1, x0, y1 - y0, y2 - y1, y0, 0.0, 0.0, 1.0]
  let dx1 = x1 - x2
  let dx2 = x3 - x2
  let dy1 = y1 - y2
  let dy2 = y3 - y2
  let den = dx1 * dy2 - dx2 * dy1
  let g = (sx * dy2 - dx2 * sy) / den
  let h = (dx1 * sy - sx * dy1) / den
  [x1 - x0 + g * x1, x3 - x0 + h * x3, x0,
   y1 - y0 + g * y1, y3 - y0 + h * y3, y0,
   g, h, 1.0]

func apply*(m: Homography; u, v: float): Pt =
  let w = m[6] * u + m[7] * v + m[8]
  ((m[0] * u + m[1] * v + m[2]) / w, (m[3] * u + m[4] * v + m[5]) / w)

func holeCentre*(holes: Quad; r, c: int): Pt =
  ## Centre of hole (row r, column c) when `holes` are the centres of the four corner holes.
  squareToQuad(holes).apply(c / 8, r / 8)

func insetQuad*(board: Quad; f = holeInset): Quad =
  ## From the four corners of the board to the centres of its four corner holes.
  let m = squareToQuad(board)
  [m.apply(f, f), m.apply(1 - f, f), m.apply(1 - f, 1 - f), m.apply(f, 1 - f)]

# --- finding the board -----------------------------------------------------------------------

func isWood(c: Rgb): bool =
  ## Warm, fairly saturated, not dark: the bamboo of the board (and the inside of its holes).
  let mx = max(c.r, max(c.g, c.b))
  let mn = min(c.r, min(c.g, c.b))
  if mx < 70 or mx - mn < 0.28 * mx: return false
  if mx != c.r: return false
  let hue = 60 * (c.g - c.b) / (mx - mn)     # red is the max: hue in -60..60
  hue > 15 and hue < 48

proc findBoard*(img: Img): Quad =
  ## The four corners of the biggest wood-coloured blob (top-left, top-right, bottom-right,
  ## bottom-left), from a coarse grid of the picture.
  let step = max(1, max(img.w, img.h) div 200)
  let gw = img.w div step
  let gh = img.h div step
  var mask = newSeq[bool](gw * gh)
  for y in 0..<gh:
    for x in 0..<gw:
      mask[y * gw + x] = isWood(img.px(x * step, y * step))
  # biggest 4-connected component
  var label = newSeq[int](gw * gh)
  var best, bestSize = 0
  var next = 0
  var stack: seq[int]
  for s in 0..<gw * gh:
    if mask[s] and label[s] == 0:
      inc next
      var size = 0
      stack.add s
      label[s] = next
      while stack.len > 0:
        let p = stack.pop
        inc size
        let (x, y) = (p mod gw, p div gw)
        for (nx, ny) in [(x+1, y), (x-1, y), (x, y+1), (x, y-1)]:
          if nx >= 0 and ny >= 0 and nx < gw and ny < gh:
            let q = ny * gw + nx
            if mask[q] and label[q] == 0:
              label[q] = next
              stack.add q
      if size > bestSize: bestSize = size; best = next
  # extreme points along the two diagonals
  var tl, tr, br, bl: Pt
  var sTl, sBr, sTr, sBl = (-Inf)
  for y in 0..<gh:
    for x in 0..<gw:
      if label[y * gw + x] == best:
        let (fx, fy) = (float(x * step), float(y * step))
        if -fx - fy > sTl: sTl = -fx - fy; tl = (fx, fy)
        if fx + fy > sBr: sBr = fx + fy; br = (fx, fy)
        if fx - fy > sTr: sTr = fx - fy; tr = (fx, fy)
        if fy - fx > sBl: sBl = fy - fx; bl = (fx, fy)
  [tl, tr, br, bl]

# --- reading the holes -----------------------------------------------------------------------

proc sampleCells*(img: Img; holes: Quad; radius = 0.26): Reading =
  ## Mean colour of a disc in each hole; `radius` is a fraction of the distance between holes.
  ## The disc is moved up a little: the pegs stand up and lean towards the camera's top.
  let m = squareToQuad(holes)
  for r in 0..8:
    for c in 0..8:
      let p = m.apply(c / 8, r / 8)
      let pr = m.apply((c + 1) / 8, r / 8)
      let pd = m.apply(c / 8, (r + 1) / 8)
      let cell = (hypot(pr.x - p.x, pr.y - p.y) + hypot(pd.x - p.x, pd.y - p.y)) / 2
      let rad = max(1.0, radius * cell)
      let cy = p.y - 0.08 * cell
      var acc: Rgb
      var n = 0.0
      for y in int(cy - rad)..int(cy + rad):
        for x in int(p.x - rad)..int(p.x + rad):
          if x >= 0 and y >= 0 and x < img.w and y < img.h and
              (float(x) - p.x)^2 + (float(y) - cy)^2 <= rad * rad:
            let q = img.px(x, y)
            acc = (acc.r + q.r, acc.g + q.g, acc.b + q.b)
            n += 1
      let i = r * 9 + c
      if n > 0: result.colors[i] = (acc.r / n, acc.g / n, acc.b / n)
      result.labs[i] = toLab(result.colors[i])

proc whiteBalance*(rd: var Reading) =
  ## Most holes are empty: scale each channel so that the median hole has the colour of
  ## `emptyRgb`. That takes away most of the light's colour and the camera's exposure.
  var rs, gs, bs: seq[float]
  for c in rd.colors: rs.add c.r; gs.add c.g; bs.add c.b
  rs.sort; gs.sort; bs.sort
  let k = (emptyRgb.r / max(1.0, rs[40]), emptyRgb.g / max(1.0, gs[40]), emptyRgb.b / max(1.0, bs[40]))
  for i in 0..80:
    let c = rd.colors[i]
    rd.colors[i] = (min(255.0, c.r * k[0]), min(255.0, c.g * k[1]), min(255.0, c.b * k[2]))
    rd.labs[i] = toLab(rd.colors[i])

proc classify*(rd: var Reading; emptyThreshold = 22.0; palette = pegRgb; emptyRef = emptyRgb) =
  ## Empty or which colour, for each hole (after `whiteBalance`).
  let empty = toLab(emptyRef)
  var centres: array[1..9, Lab]
  for c in 1..9: centres[c] = toLab(palette[c])
  var isPeg: array[81, bool]
  for i in 0..80:
    isPeg[i] = dist(rd.labs[i], empty) > emptyThreshold
  # k-means, seeded with the nine peg colours, a few rounds
  for round in 0..4:
    for i in 0..80:
      rd.grid[i] = 0
      if not isPeg[i]: continue
      var bestC = 1
      var bestD = Inf
      for c in 1..9:
        let d = dist(rd.labs[i], centres[c])
        if d < bestD: bestD = d; bestC = c
      rd.grid[i] = bestC
    if round == 4: break
    for c in 1..9:
      var acc: Lab
      var n = 0.0
      for i in 0..80:
        if rd.grid[i] == c:
          acc = (acc.l + rd.labs[i].l, acc.a + rd.labs[i].a, acc.b + rd.labs[i].b); n += 1
      if n > 0:
        # move half way towards the mean: keeps clusters near their seed colour
        let mean: Lab = (acc.l / n, acc.a / n, acc.b / n)
        centres[c] = ((centres[c].l + mean.l) / 2, (centres[c].a + mean.a) / 2, (centres[c].b + mean.b) / 2)
  for i in 0..80:
    if rd.grid[i] == 0:
      rd.score[i] = emptyThreshold - dist(rd.labs[i], empty)
    else:
      var d1, d2 = Inf
      for c in 1..9:
        let d = dist(rd.labs[i], centres[c])
        if d < d1: d2 = d1; d1 = d
        elif d < d2: d2 = d
      rd.score[i] = min(d2 - d1, dist(rd.labs[i], empty) - emptyThreshold)

proc medianColor*(rd: Reading): Rgb =
  var rs, gs, bs: seq[float]
  for c in rd.colors: rs.add c.r; gs.add c.g; bs.add c.b
  rs.sort; gs.sort; bs.sort
  (rs[40], gs[40], bs[40])

proc secondChoice(rd: Reading; i: int): int =
  ## The next most likely reading of hole i (0 = empty).
  var best = 0
  var bestD = Inf
  for c in 1..9:
    if c == rd.grid[i]: continue
    let d = dist(rd.labs[i], toLab(pegRgb[c]))
    if d < bestD: bestD = d; best = c
  if rd.grid[i] != 0 and dist(rd.labs[i], toLab(emptyRgb)) < bestD: best = 0
  best

proc repair*(rd: var Reading): seq[int] =
  ## Use the rules: while two pegs of the same colour see each other, change the least sure of
  ## them to its second choice. Returns the holes that were changed.
  for round in 0..8:
    var worst = -1
    for i in 0..80:
      if rd.grid[i] == 0: continue
      for j in 0..80:
        if j != i and rd.grid[j] == rd.grid[i] and
            (row(i) == row(j) or col(i) == col(j) or box(i) == box(j)):
          if worst < 0 or rd.score[i] < rd.score[worst]: worst = i
    if worst < 0: break
    rd.grid[worst] = secondChoice(rd, worst)
    rd.score[worst] = Inf    # do not change it again
    result.add worst

proc readBoard*(img: Img; holes: Quad): Reading =
  result = sampleCells(img, holes)
  whiteBalance(result)
  classify(result)

when isMainModule:
  import std/[strutils, os]
  proc loadPpm(path: string): Img =
    let s = readFile(path)
    var parts: seq[string]
    var i = 0
    while parts.len < 4:
      while s[i] in Whitespace: inc i
      var t = ""
      while s[i] notin Whitespace: t.add s[i]; inc i
      parts.add t
    inc i
    result.w = parseInt(parts[1]); result.h = parseInt(parts[2])
    result.data = newSeq[uint8](result.w * result.h * 4)
    for k in 0..<result.w * result.h:
      for ch in 0..2: result.data[k*4+ch] = uint8(s[i + k*3 + ch])
      result.data[k*4+3] = 255
  let img = loadPpm(paramStr(1))
  let board = findBoard(img)
  echo "board: ", board
  let holes = insetQuad(board)
  echo "holes: ", holes
  var rd = sampleCells(img, holes)
  var raw = rd
  whiteBalance(rd)
  echo "median raw -> ", rd.colors[0]
  classify(rd)
  var g: Grid
  for i in 0..80: g[i] = rd.grid[i]
  echo pretty(g)
  echo "read: ", $g
  echo "expected: .1...23.......4......5.6.47.42..8.7..9..5..2885....43.6...8..5.....4....52839...."
  var low: seq[(float, int)]
  for i in 0..80: low.add (rd.score[i], i)
  low.sort
  echo "least sure: ", low[0..5]
  let exp = parseGrid(".1...23.......4......5.6.47.42..8.7..9..5..2885....43.6...8..5.....4....52839....")
  for i in 0..80:
    if exp[i] != 0 or rd.grid[i] != 0:
      let c = rd.colors[i]
      echo i, " exp ", exp[i], " got ", rd.grid[i], " rgb ", int(c.r), " ", int(c.g), " ", int(c.b)
  for c in 1..9:
    var a: Rgb
    var n = 0.0
    for i in 0..80:
      if exp[i] == c: a = (a.r + rd.colors[i].r, a.g + rd.colors[i].g, a.b + rd.colors[i].b); n += 1
    echo "mean ", c, ": ", int(a.r/n), ", ", int(a.g/n), ", ", int(a.b/n)
