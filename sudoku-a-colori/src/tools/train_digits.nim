## Train the network of lib/neural.nim to read sudoku digits (0 = empty cell, 1..9), on cells
## drawn with 17 fonts by tools/digitcells.js, through the same pipeline the page uses
## (lib/digits.nim: ink map, bounding box, 16×16). Test on a screenshot and a fake photo of
## sudokus set in Inter, a font the network never saw. Writes lib/modelDigits.nim.
##   node tools/digitcells.js data/digitcells.bin 30000
##   nim c -d:release -r tools/train_digits.nim data/digitcells.bin assets/digits-screen.ppm assets/digits-photo.ppm
import std/[random, math, os, strutils, strformat, base64]
import ../lib/[vision, neural, digits, colorsudoku]
import ppm, nettrain

const
  S = 48
  screenAnswer* = "530070000600195000098000060800060003400803001700020006060000280000419005000080079"
  photoAnswer* = "000260701680070090190004500820100040004602900050003028009300074040050036703018000"

proc cellImg(bytes: string; k: int; rng: var Rand; augment: bool): (Img, int) =
  let o = k * (1 + S * S)
  let label = ord(bytes[o])
  var img = Img(w: S, h: S, data: newSeq[uint8](S * S * 4))
  let contrast = if augment: rng.rand(0.6..1.0) else: 1.0
  let noise = if augment: rng.rand(0.0..14.0) else: 0.0
  var v = newSeq[float](S * S)
  for i in 0..<S * S: v[i] = ord(bytes[o + 1 + i]).float
  if augment and rng.rand(1.0) < 0.5:           # a little blur
    var b = v
    for y in 1..<S - 1:
      for x in 1..<S - 1:
        var s = 0.0
        for dy in -1..1:
          for dx in -1..1: s += v[(y + dy) * S + x + dx]
        b[y * S + x] = s / 9
    v = b
  for i in 0..<S * S:
    let g = clamp((v[i] - 128) * contrast + 128 + gauss(rng, 0.0, noise), 0, 255)
    for ch in 0..2: img.data[i * 4 + ch] = uint8(g)
    img.data[i * 4 + 3] = 255
  (img, label)

proc cellQuad(rng: var Rand; augment: bool): Quad =
  ## The cell's corners, a little off (perspective, a grid found a few pixels wrong).
  let j = if augment: 2.5 else: 0.0
  template r(): float = (if augment: rng.rand(-j..j) else: 0.0)
  [(0.0 + r(), 0.0 + r()), (S.float + r(), 0.0 + r()), (S.float + r(), S.float + r()), (0.0 + r(), S.float + r())]

proc glyphOf(img: Img; q: Quad): (Glyph, float) =
  var amount: float
  let g = normalise(cellInk(img, q, 0, 0, n = 1), amount)
  (g, amount)

proc testOn(path, answer: string; net: Net; q: ptr QNet = nil): int =
  let img = loadPpm(path)
  let grid = findGrid(img)
  let a = parseGrid(answer)
  var t: Acts
  for i in 0..80:
    var amount: float
    let g = normalise(cellInk(img, grid, i div 9, i mod 9), amount)
    var d = 0
    if amount >= emptyInk:
      if q != nil: d = argmax(qforward(q[], toCrop(g)))
      else:
        net.forward(toCrop(g), t)
        d = argmax(t.z)
    if d == a[i]: inc result

proc main() =
  let bytes = readFile(paramStr(1))
  let n = bytes.len div (1 + S * S)
  var rng = initRand(11)
  var net = initNet(rng)
  var m = zerosLike(net)
  var v = zerosLike(net)
  let epochs = parseInt(getEnv("EPOCHS", "8"))
  const batch = 32
  var step = 0
  var t: Acts
  var order: seq[int]
  for k in 0..<n: order.add k
  for ep in 1..epochs:
    rng.shuffle(order)
    var loss = 0.0
    var seen = 0
    let lr = 2e-3 * (if ep > epochs * 2 div 3: 0.3 else: 1.0)
    var g = zerosLike(net)
    var inBatch = 0
    for k in order:
      let (img, label) = cellImg(bytes, k, rng, true)
      let (gl, amount) = glyphOf(img, cellQuad(rng, true))
      if amount < emptyInk and label != 0: continue    # (the page calls these empty anyway)
      let x = toCrop(gl)
      net.forward(x, t)
      loss += backward(net, x, t, label, g)
      inc seen; inc inBatch
      if inBatch == batch:
        inc step
        adamStep(net, g, m, v, step, lr, batch)
        g = zerosLike(net)
        inBatch = 0
    echo &"epoch {ep}: loss {loss / seen.float:.4f}  screenshot {testOn(paramStr(2), screenAnswer, net)}/81  photo {testOn(paramStr(3), photoAnswer, net)}/81"
  var cal: seq[Crop]
  for k in 0..499:
    let (img, _) = cellImg(bytes, k, rng, true)
    cal.add toCrop(glyphOf(img, cellQuad(rng, true))[0])
  var q = calibrate(net, cal)
  let s1 = testOn(paramStr(2), screenAnswer, net, addr q)
  let s2 = testOn(paramStr(3), photoAnswer, net, addr q)
  echo "int8: screenshot ", s1, "/81, photo ", s2, "/81"
  let enc = encodeQ(q)
  let outp = currentSourcePath().parentDir.parentDir / "lib" / "modelDigits.nim"
  writeFile(outp, "## Written by tools/train_digits.nim: the int8 digit network, base64 (" & $decode(enc).len & " bytes).\n" &
    "## Inter (never seen): screenshot " & $s1 & "/81, fake photo " & $s2 & "/81.\n" &
    "const modelDigitsB64* = \"" & enc & "\"\n")
  echo "wrote ", outp

main()
