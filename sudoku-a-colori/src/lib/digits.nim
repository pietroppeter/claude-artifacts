## Reading a sudoku *with digits* from a screenshot or a photo, to turn it into a colour one.
##
## 1. `findGrid`: the grid lines are dark and all connected to each other, so the biggest
##    connected blob of dark pixels that does not touch the picture's edge is the grid; its
##    four extreme points are its corners.
## 2. `cellInk`: the homography of vision.nim gives each of the 81 cells; the inside of a cell
##    (without its border lines) becomes an "ink" map, 1 = dark, relative to the cell's paper.
## 3. `normalise`: little ink = empty; otherwise the ink's bounding box is scaled into a 16×16
##    square, so a digit looks the same whatever its size or position in the cell.
## 4. Which digit: `classicDigit` compares with digits drawn by the browser's own fonts
##    (template matching, no learning); `neuralDigit` asks the small network of neural.nim,
##    trained on 17 fonts (tools/train_digits.nim).
import std/[math, algorithm]
import vision, neural

const
  inner* = 0.16        ## fraction of the cell cut away on each side (the grid lines)
  W* = 28              ## side of the cell's ink map
  emptyInk* = 0.025    ## less ink than this (as a fraction of the cell) = empty

type
  Ink* = array[W * W, float32]
  Glyph* = array[P * P, float32]   ## the normalised digit, 16×16, 0..1

func gray(img: Img; x, y: int): float {.inline.} =
  let k = (y * img.w + x) * 4
  0.299 * img.data[k].float + 0.587 * img.data[k+1].float + 0.114 * img.data[k+2].float

func grayAt(img: Img; x, y: float): float =
  let x = clamp(x, 0.0, float(img.w - 1) - 0.001)
  let y = clamp(y, 0.0, float(img.h - 1) - 0.001)
  let (x0, y0) = (int(x), int(y))
  let (fx, fy) = (x - float(x0), y - float(y0))
  gray(img, x0, y0) * (1 - fx) * (1 - fy) + gray(img, x0 + 1, y0) * fx * (1 - fy) +
    gray(img, x0, y0 + 1) * (1 - fx) * fy + gray(img, x0 + 1, y0 + 1) * fx * fy

proc findGrid*(img: Img): Quad =
  ## Corners of the biggest connected blob of dark pixels (the grid lines).
  var g = newSeq[float](img.w * img.h)
  for y in 0..<img.h:
    for x in 0..<img.w: g[y * img.w + x] = gray(img, x, y)
  var s = g
  s.sort
  let paper = s[int(0.9 * float(s.high))]      # the light background
  let thr = paper * 0.62
  var label = newSeq[int32](img.w * img.h)
  var best, bestSize = 0
  var next = 0'i32
  var stack: seq[int]
  for p0 in 0..<g.len:
    if g[p0] < thr and label[p0] == 0:
      inc next
      label[p0] = next
      stack.add p0
      var size = 0
      var edge = false
      while stack.len > 0:
        let p = stack.pop
        inc size
        let (x, y) = (p mod img.w, p div img.w)
        if x == 0 or y == 0 or x == img.w - 1 or y == img.h - 1: edge = true
        for (nx, ny) in [(x+1, y), (x-1, y), (x, y+1), (x, y-1)]:
          if nx >= 0 and ny >= 0 and nx < img.w and ny < img.h:
            let q = ny * img.w + nx
            if g[q] < thr and label[q] == 0:
              label[q] = next
              stack.add q
      # a blob touching the edge of the picture is the table or a shadow, not the grid
      if not edge and size > bestSize: bestSize = size; best = int(next)
  var tl, tr, br, bl: Pt
  var sTl, sBr, sTr, sBl = -Inf
  for y in 0..<img.h:
    for x in 0..<img.w:
      if label[y * img.w + x] == best:
        let (fx, fy) = (float(x), float(y))
        if -fx - fy > sTl: sTl = -fx - fy; tl = (fx, fy)
        if fx + fy > sBr: sBr = fx + fy; br = (fx, fy)
        if fx - fy > sTr: sTr = fx - fy; tr = (fx, fy)
        if fy - fx > sBl: sBl = fy - fx; bl = (fx, fy)
  [tl, tr, br, bl]

proc cellInk*(img: Img; grid: Quad; r, c: int; n = 9): Ink =
  ## The inside of cell (r, c) of an n×n grid as ink (1 = darkest), relative to its own paper.
  let m = squareToQuad(grid)
  var v: array[W * W, float]
  for j in 0..<W:
    for i in 0..<W:
      let u = (c.float + inner + (1 - 2 * inner) * (i.float + 0.5) / W) / n.float
      let w = (r.float + inner + (1 - 2 * inner) * (j.float + 0.5) / W) / n.float
      let p = m.apply(u, w)
      v[j * W + i] = grayAt(img, p.x, p.y)
  var s = @v
  s.sort
  let paper = s[int(0.85 * float(s.high))]
  let dark = s[0]
  # too little contrast in the whole cell: it is empty paper (and noise)
  let span = max(paper - dark, 1.0)
  let enough = paper - dark > 0.3 * paper
  for k in 0..<W * W:
    result[k] = if enough: float32(clamp((paper - v[k]) / span, 0, 1)) else: 0

proc normalise*(ink: Ink; amount: var float): Glyph =
  ## Scale the digit's bounding box into the middle of a 16×16 square (aspect kept).
  ## `amount` = how much ink there is, as a fraction of the cell.
  var x0, y0 = W
  var x1, y1 = -1
  var total = 0.0
  for y in 0..<W:
    for x in 0..<W:
      let a = ink[y * W + x]
      if a > 0.4:
        total += 1
        x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y)
  amount = total / float(W * W)
  if x1 < 0 or amount < emptyInk: return
  let side = float(max(x1 - x0 + 1, y1 - y0 + 1))
  let cx = (x0 + x1 + 1).float / 2
  let cy = (y0 + y1 + 1).float / 2
  const box = 13.0         # the digit's longer side, in the 16×16 square
  for j in 0..<P:
    for i in 0..<P:
      let sx = cx + (i.float + 0.5 - P / 2) * side / box
      let sy = cy + (j.float + 0.5 - P / 2) * side / box
      if sx < 0 or sy < 0 or sx >= W or sy >= W: continue
      result[j * P + i] = ink[int(sy) * W + int(sx)]

func toCrop*(g: Glyph): Crop =
  ## The network of neural.nim takes three channels: the glyph three times.
  for ch in 0..2:
    for k in 0..<P * P: result[ch * P * P + k] = g[k]

# --- classic: template matching ------------------------------------------------------------

type Templates* = seq[tuple[digit: int, glyph: Glyph]]

func similarity(a, b: Glyph): float =
  ## Cosine similarity of the two ink maps.
  var ab, aa, bb = 0.0
  for k in 0..<P * P:
    ab += a[k] * b[k]; aa += a[k] * a[k]; bb += b[k] * b[k]
  ab / max(1e-9, sqrt(aa * bb))

func classicDigit*(t: Templates; g: Glyph): tuple[digit: int, score: float] =
  result.score = -1
  for (d, tg) in t:
    let s = similarity(g, tg)
    if s > result.score: result = (d, s)

# --- the whole board -----------------------------------------------------------------------

type DigitReader* = enum drClassic = "classico: confronto con i font", drNeural = "rete"

proc readDigits*(img: Img; grid: Quad; reader: DigitReader; t: Templates; q: QNet): array[81, int] =
  for i in 0..80:
    var amount: float
    let g = normalise(cellInk(img, grid, i div 9, i mod 9), amount)
    if amount < emptyInk: continue
    case reader
    of drClassic: result[i] = classicDigit(t, g).digit
    of drNeural:
      let z = qforward(q, toCrop(g))
      result[i] = argmax(z)
