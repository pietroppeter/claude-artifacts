## Train the tiny network of lib/neural.nim on synthetic crops, quantize it to int8, test it on
## the photo of the box (never used in training), and write lib/model.nim.
##
## Build/run (from src/):  nim c -d:release -r tools/train.nim assets/empty.ppm assets/scatola.ppm
## The two PPMs are the photos converted once (any converter; see README).
import std/[random, math, os, strutils, strformat, times, algorithm, base64]
import ../lib/[vision, neural, colorsudoku]
import ppm

const
  ## The nominal paint of each peg (sRGB), as a toy maker would pick it: the network sees these
  ## only through random light, blur and noise.
  paint: array[1..9, array[3, float32]] = [
    [0.49'f32, 0.32, 0.72],  # viola
    [0.97'f32, 0.83, 0.13],  # giallo
    [0.85'f32, 0.19, 0.17],  # rosso
    [0.89'f32, 0.24, 0.53],  # fucsia
    [0.95'f32, 0.49, 0.16],  # arancione
    [0.18'f32, 0.50, 0.83],  # blu
    [0.08'f32, 0.47, 0.36],  # verde
    [0.62'f32, 0.85, 0.83],  # acquamarina
    [0.96'f32, 0.73, 0.80]]  # rosa
  boxAnswer = ".1...23.......4......5.6.47.42..8.7..9..5..2885....43.6...8..5.....4....52839...."

# --- synthetic crops -------------------------------------------------------------------------

var balanced = false      ## MODE=wb: train the hybrid network (crops white-balanced first)
var bgGain = [1.0, 1.0, 1.0]

proc synth(rng: var Rand; bg: Img; holes: Quad; label: int): Crop =
  ## A real empty hole from the empty board, nudged; a peg painted on it; then random light.
  let (r, c) = (rng.rand(8), rng.rand(8))
  result = cropAt(bg, holes, r, c, rng.rand(-0.07..0.07), rng.rand(-0.07..0.07),
                  rng.rand(0.88..1.12), rng.rand(-0.12..0.12), gain = bgGain)
  if label > 0:
    let R = rng.rand(4.3..6.2)
    let cx = 7.5 + rng.rand(-2.2..1.6)
    let cy = 7.5 + rng.rand(-2.6..1.4)
    var col = paint[label]
    let bright = rng.rand(0.8..1.12).float32
    for ch in 0..2: col[ch] = clamp(col[ch] * bright + rng.rand(-0.04..0.04).float32, 0, 1)
    # shadow below-right, then the peg
    let (sx, sy) = (rng.rand(0.5..2.2), rng.rand(0.5..2.5))
    for y in 0..<P:
      for x in 0..<P:
        let ds = hypot(x.float - cx - sx, y.float - cy - sy)
        let a = clamp(R + 0.8 - ds, 0, 1) * 0.45
        for ch in 0..2:
          let k = ch * P * P + y * P + x
          result[k] *= float32(1 - a)
    for y in 0..<P:
      for x in 0..<P:
        let d = hypot(x.float - cx, y.float - cy)
        let a = clamp(R - d + 0.5, 0, 1)
        if a <= 0: continue
        let hl = max(0.0, 1 - hypot(x.float - cx + R * 0.35, y.float - cy + R * 0.35) / (R * 0.8))
        let shade = 1 + 0.35 * hl - 0.18 * (d / R)^2
        for ch in 0..2:
          let k = ch * P * P + y * P + x
          let v = clamp(col[ch] * shade + 0.25 * hl * (1 - col[ch]), 0, 1)
          result[k] = float32(result[k] * (1 - a) + v * a)
  # the light of the room and the camera: white balance, exposure, contrast
  # (the hybrid network sees white-balanced crops: only what the balance leaves, a little)
  let gains = if balanced: [rng.rand(0.9..1.1), rng.rand(0.9..1.1), rng.rand(0.85..1.15)]
              else: [rng.rand(0.8..1.2), rng.rand(0.72..1.1), rng.rand(0.45..1.1)]
  let expo = if balanced: rng.rand(0.85..1.15) else: rng.rand(0.6..1.25)
  let contrast = rng.rand(0.75..1.2)
  for ch in 0..2:
    for k in 0..<P * P:
      let i = ch * P * P + k
      result[i] = float32(clamp(((result[i] * gains[ch] * expo) - 0.5) * contrast + 0.5, 0, 1))
  # motion blur along a random direction, sometimes
  let len = rng.rand(0..3)
  if len > 0:
    let ang = rng.rand(PI)
    let (dx, dy) = (cos(ang), sin(ang))
    var o: Crop
    for ch in 0..2:
      for y in 0..<P:
        for x in 0..<P:
          var s = 0.0
          var n = 0.0
          for t in -len..len:
            let xx = clamp(int(round(x.float + t.float * dx)), 0, P - 1)
            let yy = clamp(int(round(y.float + t.float * dy)), 0, P - 1)
            s += result[ch * P * P + yy * P + xx]; n += 1
          o[ch * P * P + y * P + x] = float32(s / n)
    result = o
  let noise = rng.rand(0.0..0.035)
  for v in result.mitems: v = clamp(v + float32(gauss(rng, 0.0, noise)), 0, 1)

proc randomLabel(rng: var Rand): int =
  if rng.rand(1.0) < 0.25: 0 else: 1 + rng.rand(8)

# --- training --------------------------------------------------------------------------------

proc initNet(rng: var Rand): Net =
  proc he(n, fanIn: int; rng: var Rand): seq[float32] =
    for i in 0..<n: result.add float32(gauss(rng, 0.0, sqrt(2.0 / fanIn.float)))
  let sz = sizes()
  result.w1 = he(sz[0], 27, rng); result.b1 = newSeq[float32](sz[1])
  result.w2 = he(sz[2], C1 * 9, rng); result.b2 = newSeq[float32](sz[3])
  result.w3 = he(sz[4], C2 * 16, rng); result.b3 = newSeq[float32](sz[5])
  result.w4 = he(sz[6], H1, rng); result.b4 = newSeq[float32](sz[7])

proc params(n: var Net): array[8, ptr seq[float32]] =
  [addr n.w1, addr n.b1, addr n.w2, addr n.b2, addr n.w3, addr n.b3, addr n.w4, addr n.b4]

proc backward(net: Net; inp: Crop; t: Acts; label: int; g: var Net): float =
  ## Accumulate the gradients of the cross-entropy loss into g; returns the loss.
  let p = softmax(t.z)
  result = -ln(max(1e-9, p[label].float))
  var dz = p
  dz[label] -= 1
  # dense 2
  var dh = newSeq[float32](H1)
  for j in 0..<NC:
    g.b4[j] += dz[j]
    for i in 0..<H1:
      g.w4[j * H1 + i] += dz[j] * t.h[i]
      dh[i] += net.w4[j * H1 + i] * dz[j]
  for i in 0..<H1:
    if t.h[i] <= 0: dh[i] = 0
  # dense 1
  let nin = t.p2.len
  var dp2 = newSeq[float32](nin)
  for j in 0..<H1:
    if dh[j] == 0: continue
    g.b3[j] += dh[j]
    for i in 0..<nin:
      g.w3[j * nin + i] += dh[j] * t.p2[i]
      dp2[i] += net.w3[j * nin + i] * dh[j]
  # pool 2 + relu
  let n2 = P div 2
  var da2 = newSeq[float32](C2 * n2 * n2)
  for k in 0..<nin: da2[t.g2[k]] += dp2[k]
  for k in 0..<da2.len:
    if t.a2[k] <= 0: da2[k] = 0
  # conv 2
  var dp1 = newSeq[float32](C1 * n2 * n2)
  for co in 0..<C2:
    for y in 0..<n2:
      for x in 0..<n2:
        let d = da2[(co * n2 + y) * n2 + x]
        if d == 0: continue
        g.b2[co] += d
        for ci in 0..<C1:
          for ky in 0..2:
            let yy = y + ky - 1
            if yy < 0 or yy >= n2: continue
            for kx in 0..2:
              let xx = x + kx - 1
              if xx < 0 or xx >= n2: continue
              let wi = ((co * C1 + ci) * 3 + ky) * 3 + kx
              let ii = (ci * n2 + yy) * n2 + xx
              g.w2[wi] += d * t.p1[ii]
              dp1[ii] += net.w2[wi] * d
  # pool 1 + relu
  var da1 = newSeq[float32](C1 * P * P)
  for k in 0..<dp1.len: da1[t.g1[k]] += dp1[k]
  for k in 0..<da1.len:
    if t.a1[k] <= 0: da1[k] = 0
  # conv 1 (weights only)
  for co in 0..<C1:
    for y in 0..<P:
      for x in 0..<P:
        let d = da1[(co * P + y) * P + x]
        if d == 0: continue
        g.b1[co] += d
        for ci in 0..2:
          for ky in 0..2:
            let yy = y + ky - 1
            if yy < 0 or yy >= P: continue
            for kx in 0..2:
              let xx = x + kx - 1
              if xx < 0 or xx >= P: continue
              g.w1[((co * 3 + ci) * 3 + ky) * 3 + kx] += d * inp[(ci * P + yy) * P + xx]

proc main() =
  let bg = loadPpm(paramStr(1))
  let test = loadPpm(paramStr(2))
  let bgHoles = insetQuad(findBoard(bg))
  let testHoles = insetQuad(findBoard(test))
  balanced = getEnv("MODE", "raw") == "wb"
  let testGain = if balanced: boardGain(test, testHoles) else: [1.0, 1.0, 1.0]
  if balanced: bgGain = boardGain(bg, bgHoles)
  let name = if balanced: "modelWb" else: "modelRaw"
  if getEnv("SHEET") != "":
    # what the network learns from (top: synthetic, one row per class) and what it is tested on
    var rng = initRand(7)
    const z = 4
    const cols = 12
    let gap = 2
    let cell = P * z + gap
    let w = cols * cell
    let h = 10 * cell
    var img = newSeq[uint8](w * h * 3)
    for v in img.mitems: v = 255
    proc blit(img: var seq[uint8]; w: int; cr: Crop; ox, oy: int) =
      for y in 0..<P * z:
        for x in 0..<P * z:
          for ch in 0..2:
            img[((oy + y) * w + ox + x) * 3 + ch] = uint8(cr[ch * P * P + (y div z) * P + x div z] * 255)
    for label in 0..9:
      for k in 0..<cols:
        blit(img, w, synth(rng, bg, bgHoles, label), k * cell, label * cell)
    writeBmp(getEnv("SHEET") & "-synth.bmp", w, h, img)
    let w2 = 9 * cell
    var img2 = newSeq[uint8](w2 * w2 * 3)
    for v in img2.mitems: v = 255
    for i in 0..80:
      blit(img2, w2, cropAt(test, testHoles, i div 9, i mod 9, gain = testGain), (i mod 9) * cell, (i div 9) * cell)
    writeBmp(getEnv("SHEET") & "-real.bmp", w2, w2, img2)
    quit 0
  let answer = parseGrid(boxAnswer)
  var rng = initRand(42)
  var net = initNet(rng)
  var m, v: Net          # Adam moments
  m = net; v = net
  for p in params(m): (for x in p[].mitems: x = 0)
  for p in params(v): (for x in p[].mitems: x = 0)
  let epochs = parseInt(getEnv("EPOCHS", "10"))
  let perEpoch = parseInt(getEnv("PER_EPOCH", "20000"))
  const batch = 32
  var step = 0
  var t: Acts
  let t0 = cpuTime()
  proc testAcc(net: Net): int =
    var a: Acts
    for i in 0..80:
      net.forward(cropAt(test, testHoles, i div 9, i mod 9, gain = testGain), a)
      if argmax(a.z) == answer[i]: inc result
  for ep in 1..epochs:
    var lossSum = 0.0
    let lr = 2e-3 * (if ep > epochs * 2 div 3: 0.3 else: 1.0)
    for b in 0..<perEpoch div batch:
      var g = net
      for p in params(g): (for x in p[].mitems: x = 0)
      for k in 0..<batch:
        let label = randomLabel(rng)
        let x = synth(rng, bg, bgHoles, label)
        net.forward(x, t)
        lossSum += backward(net, x, t, label, g)
      inc step
      let (b1, b2) = (0.9, 0.999)
      let pn = params(net)
      let pg = params(g)
      let pm = params(m)
      let pv = params(v)
      for k in 0..7:
        for i in 0..<pn[k][].len:
          let gi = pg[k][][i] / batch
          pm[k][][i] = float32(b1 * pm[k][][i] + (1 - b1) * gi)
          pv[k][][i] = float32(b2 * pv[k][][i] + (1 - b2) * gi * gi)
          let mh = pm[k][][i] / (1 - pow(b1, step.float))
          let vh = pv[k][][i] / (1 - pow(b2, step.float))
          pn[k][][i] -= float32(lr * mh / (sqrt(vh) + 1e-8))
    echo &"epoch {ep}: loss {lossSum / perEpoch.float:.4f}  box photo {testAcc(net)}/81  ({cpuTime() - t0:.0f}s)"
  # synthetic validation
  var ok = 0
  for k in 0..1999:
    let label = randomLabel(rng)
    net.forward(synth(rng, bg, bgHoles, label), t)
    if argmax(t.z) == label: inc ok
  echo "synthetic validation: ", ok, "/2000"
  # quantize: weights per tensor; activation scales from synthetic crops (99.9th percentile)
  var q: QNet
  let ws = [net.w1, net.w2, net.w3, net.w4]
  let bs = [net.b1, net.b2, net.b3, net.b4]
  for k in 0..3:
    (q.q[k], q.ws[k]) = quantize(ws[k])
    q.b[k] = bs[k]
  var a1s, a2s, hs: seq[float32]
  for k in 0..499:
    net.forward(synth(rng, bg, bgHoles, randomLabel(rng)), t)
    for x in t.p1: a1s.add x
    for x in t.p2: a2s.add x
    for x in t.h: hs.add x
  proc pct(s: var seq[float32]): float32 =
    s.sort(); s[int(0.999 * float(s.len - 1))]
  q.act = [1'f32 / 127, pct(a1s) / 127, pct(a2s) / 127, pct(hs) / 127]
  # test the int8 network on the box photo
  var okQ = 0
  var wrong: seq[string]
  for i in 0..80:
    let z = qforward(q, cropAt(test, testHoles, i div 9, i mod 9, gain = testGain))
    if argmax(z) == answer[i]: inc okQ
    else: wrong.add &"r{i div 9 + 1}c{i mod 9 + 1}: {colorName(answer[i])} -> {colorName(argmax(z))}"
  echo "float32 on the box photo: ", testAcc(net), "/81;  int8: ", okQ, "/81  ", wrong
  let enc = encodeQ(q)
  let back = decodeQ(enc)
  doAssert back.q[2] == q.q[2] and back.act == q.act
  let outp = currentSourcePath().parentDir.parentDir / "lib" / (name & ".nim")
  writeFile(outp, "## Written by tools/train.nim: the int8 network, base64 (" & $decode(enc).len & " bytes).\n" &
    "## Box photo: float32 " & $testAcc(net) & "/81, int8 " & $okQ & "/81. Synthetic validation " & $ok & "/2000.\n" &
    "const " & name & "B64* = \"" & enc & "\"\n")
  echo "wrote ", outp, " (", decode(enc).len, " bytes)"


main()
