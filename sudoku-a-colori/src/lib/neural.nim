## The neural reader: a tiny convolutional network that looks at a 16×16 crop of one hole and
## says "empty" or which of the nine colours. ~10 thousand weights, stored as int8 (≈10 KB),
## run with integer arithmetic in the browser (`nim js`) and at build time.
##
## Trained by tools/train.nim, on *synthetic* crops only (real empty holes from the photo of the
## empty board, with pegs painted on them under random light), so the photo of the box is a
## true test set: the network never saw it.
##
##   crop 3×16×16 ─conv3×3─▶ 8×16×16 ─ReLU, max 2×2─▶ 8×8×8 ─conv3×3─▶ 16×8×8 ─ReLU, max 2×2─▶
##   16×4×4 = 256 ─dense─▶ 32 ─ReLU─▶ 10 scores (0 = empty, 1..9 colours)
import std/[math, base64, algorithm]
import vision

const
  P* = 16                  ## crop side, pixels
  C1* = 8
  C2* = 16
  H1* = 32
  NC* = 10                 ## classes
  cropSpan* = 0.9          ## crop side, in hole spacings

type
  Crop* = array[3 * P * P, float32]     ## CHW, 0..1
  Net* = object                          ## float weights, for training
    w1*: seq[float32]   ## C1×3×3×3
    b1*: seq[float32]
    w2*: seq[float32]   ## C2×C1×3×3
    b2*: seq[float32]
    w3*: seq[float32]   ## H1×(C2·4·4)
    b3*: seq[float32]
    w4*: seq[float32]   ## NC×H1
    b4*: seq[float32]
  QNet* = object                         ## int8 weights + one float scale per tensor
    q*: array[4, seq[int8]]
    ws*: array[4, float32]     ## weight scales
    b*: array[4, seq[float32]]
    act*: array[4, float32]    ## activation scales (input of layer k), calibrated

func sizes*(): array[8, int] =
  [C1 * 3 * 9, C1, C2 * C1 * 9, C2, H1 * C2 * 16, H1, NC * H1, NC]

# --- crops ----------------------------------------------------------------------------------

func bilinear(img: Img; x, y: float): Rgb =
  let x = clamp(x, 0.0, float(img.w - 1) - 0.001)
  let y = clamp(y, 0.0, float(img.h - 1) - 0.001)
  let (x0, y0) = (int(x), int(y))
  let (fx, fy) = (x - float(x0), y - float(y0))
  template at(xx, yy: int; ch: int): float = float(img.data[(yy * img.w + xx) * 4 + ch])
  var o: array[3, float]
  for ch in 0..2:
    o[ch] = at(x0, y0, ch) * (1 - fx) * (1 - fy) + at(x0 + 1, y0, ch) * fx * (1 - fy) +
            at(x0, y0 + 1, ch) * (1 - fx) * fy + at(x0 + 1, y0 + 1, ch) * fx * fy
  (o[0], o[1], o[2])

proc boardGain*(img: Img; holes: Quad): array[3, float] =
  ## The white balance of vision.nim, as a gain per channel: the median hole becomes `emptyRgb`.
  ## The "hybrid" network gets its crops through this, the "raw" one does not.
  let rd = sampleCells(img, holes)
  var ch: array[3, seq[float]]
  for c in rd.colors: ch[0].add c.r; ch[1].add c.g; ch[2].add c.b
  for k in 0..2: ch[k].sort
  [emptyRgb.r / max(1.0, ch[0][40]), emptyRgb.g / max(1.0, ch[1][40]), emptyRgb.b / max(1.0, ch[2][40])]

func cropAt*(img: Img; holes: Quad; r, c: int; du = 0.0, dv = 0.0, zoom = 1.0, rot = 0.0;
             gain = [1.0, 1.0, 1.0]): Crop =
  ## The 16×16 crop of hole (r, c), straightened by the homography. du, dv, zoom, rot nudge it
  ## (used to make training crops a little different each time).
  let m = squareToQuad(holes)
  let u0 = (c.float + du) / 8
  let v0 = (r.float + dv) / 8
  let (cs, sn) = (cos(rot), sin(rot))
  for j in 0..<P:
    for i in 0..<P:
      let a = ((i.float + 0.5) / P - 0.5) * cropSpan * zoom
      let b = ((j.float + 0.5) / P - 0.5) * cropSpan * zoom
      let p = m.apply(u0 + (cs * a - sn * b) / 8, v0 + (sn * a + cs * b) / 8)
      let q = bilinear(img, p.x, p.y)
      result[0 * P * P + j * P + i] = float32(min(1.0, q.r * gain[0] / 255))
      result[1 * P * P + j * P + i] = float32(min(1.0, q.g * gain[1] / 255))
      result[2 * P * P + j * P + i] = float32(min(1.0, q.b * gain[2] / 255))

# --- float forward (training and reference) -------------------------------------------------

proc conv3*(inp: openArray[float32]; cin, n: int; w, b: openArray[float32]; cout: int; o: var seq[float32]) =
  ## 3×3 convolution, padding 1, then ReLU. inp is cin×n×n, o is cout×n×n.
  o.setLen cout * n * n
  for co in 0..<cout:
    for y in 0..<n:
      for x in 0..<n:
        var s = b[co]
        for ci in 0..<cin:
          for ky in 0..2:
            let yy = y + ky - 1
            if yy < 0 or yy >= n: continue
            for kx in 0..2:
              let xx = x + kx - 1
              if xx < 0 or xx >= n: continue
              s += w[((co * cin + ci) * 3 + ky) * 3 + kx] * inp[(ci * n + yy) * n + xx]
        o[(co * n + y) * n + x] = max(0'f32, s)

proc pool2*(inp: openArray[float32]; ch, n: int; o: var seq[float32]; arg: var seq[int]) =
  let h = n div 2
  o.setLen ch * h * h
  arg.setLen ch * h * h
  for c in 0..<ch:
    for y in 0..<h:
      for x in 0..<h:
        var best = -Inf.float32
        var bi = 0
        for dy in 0..1:
          for dx in 0..1:
            let k = (c * n + 2 * y + dy) * n + 2 * x + dx
            if inp[k] > best: best = inp[k]; bi = k
        o[(c * h + y) * h + x] = best
        arg[(c * h + y) * h + x] = bi

proc dense*(inp: openArray[float32]; w, b: openArray[float32]; nout: int; relu: bool; o: var seq[float32]) =
  let nin = inp.len
  o.setLen nout
  for j in 0..<nout:
    var s = b[j]
    for i in 0..<nin: s += w[j * nin + i] * inp[i]
    o[j] = if relu: max(0'f32, s) else: s

type Acts* = object
  a1*, p1*, a2*, p2*, h*, z*: seq[float32]
  g1*, g2*: seq[int]

proc forward*(net: Net; x: Crop; t: var Acts) =
  conv3(x, 3, P, net.w1, net.b1, C1, t.a1)
  pool2(t.a1, C1, P, t.p1, t.g1)
  conv3(t.p1, C1, P div 2, net.w2, net.b2, C2, t.a2)
  pool2(t.a2, C2, P div 2, t.p2, t.g2)
  dense(t.p2, net.w3, net.b3, H1, true, t.h)
  dense(t.h, net.w4, net.b4, NC, false, t.z)

func argmax*(z: openArray[float32]): int =
  for i in 1..<z.len:
    if z[i] > z[result]: result = i

func softmax*(z: openArray[float32]): seq[float32] =
  var m = z[0]
  for v in z: m = max(m, v)
  var s = 0'f32
  for v in z: result.add exp(v - m); s += result[^1]
  for v in result.mitems: v /= s

# --- int8 ----------------------------------------------------------------------------------

proc quantize*(t: seq[float32]): (seq[int8], float32) =
  ## Symmetric, one scale per tensor: w ≈ q · s, q in -127..127.
  var m = 1e-8'f32
  for v in t: m = max(m, abs(v))
  let s = m / 127
  var q = newSeq[int8](t.len)
  for i, v in t: q[i] = int8(clamp(round(v / s), -127, 127))
  (q, s)

proc qconv3(inp: seq[int32]; inScale: float32; cin, n: int; w: seq[int8]; ws: float32; b: seq[float32];
            cout: int; outScale: float32): seq[int32] =
  ## Integer convolution: int8 × int8 summed in an int32, then rescaled to the next layer's
  ## int8 range (that one multiply is the only float per output).
  result = newSeq[int32](cout * n * n)
  let k = inScale * ws / outScale
  for co in 0..<cout:
    let bias = int32(round(b[co] / (inScale * ws)))
    for y in 0..<n:
      for x in 0..<n:
        var s = bias
        for ci in 0..<cin:
          for ky in 0..2:
            let yy = y + ky - 1
            if yy < 0 or yy >= n: continue
            for kx in 0..2:
              let xx = x + kx - 1
              if xx < 0 or xx >= n: continue
              s += int32(w[((co * cin + ci) * 3 + ky) * 3 + kx]) * inp[(ci * n + yy) * n + xx]
        result[(co * n + y) * n + x] = int32(clamp(round(float32(s) * k), 0, 127))

proc qpool(inp: seq[int32]; ch, n: int): seq[int32] =
  let h = n div 2
  result = newSeq[int32](ch * h * h)
  for c in 0..<ch:
    for y in 0..<h:
      for x in 0..<h:
        var m = 0'i32
        for dy in 0..1:
          for dx in 0..1: m = max(m, inp[(c * n + 2 * y + dy) * n + 2 * x + dx])
        result[(c * h + y) * h + x] = m

proc qdense(inp: seq[int32]; inScale: float32; w: seq[int8]; ws: float32; b: seq[float32]; nout: int;
            outScale: float32; relu: bool): seq[int32] =
  let nin = inp.len
  result = newSeq[int32](nout)
  let k = inScale * ws / outScale
  for j in 0..<nout:
    var s = int32(round(b[j] / (inScale * ws)))
    for i in 0..<nin: s += int32(w[j * nin + i]) * inp[i]
    let v = round(float32(s) * k)
    result[j] = int32(if relu: clamp(v, 0, 127) else: clamp(v, -32767, 32767))

proc qforward*(q: QNet; x: Crop): array[NC, float32] =
  ## The whole network in integers. Input pixels become 0..127 (scale act[0]).
  var inp = newSeq[int32](x.len)
  for i, v in x: inp[i] = int32(clamp(round(v / q.act[0]), 0, 127))
  let a1 = qpool(qconv3(inp, q.act[0], 3, P, q.q[0], q.ws[0], q.b[0], C1, q.act[1]), C1, P)
  let a2 = qpool(qconv3(a1, q.act[1], C1, P div 2, q.q[1], q.ws[1], q.b[1], C2, q.act[2]), C2, P div 2)
  let h = qdense(a2, q.act[2], q.q[2], q.ws[2], q.b[2], H1, q.act[3], true)
  let outScale = 1'f32 / 64
  let z = qdense(h, q.act[3], q.q[3], q.ws[3], q.b[3], NC, outScale, false)
  for i in 0..<NC: result[i] = float32(z[i]) * outScale

# --- (de)serialising the int8 model: one base64 string -------------------------------------

proc toBytes(f: float32): array[4, char] = cast[array[4, char]](f)

proc encodeQ*(q: QNet): string =
  var s = ""
  for k in 0..3:
    for c in toBytes(q.ws[k]): s.add c
    for c in toBytes(q.act[k]): s.add c
    for v in q.q[k]: s.add char(cast[uint8](v))
    for v in q.b[k]:
      for c in toBytes(v): s.add c
  encode(s)

proc decodeQ*(b64: string): QNet =
  let s = decode(b64)
  var i = 0
  proc f32(): float32 =
    var a: array[4, uint8]
    for k in 0..3: a[k] = uint8(ord(s[i + k]))
    i += 4
    # little-endian IEEE 754, decoded by hand so it works in JavaScript too
    let bits = uint32(a[0]) or (uint32(a[1]) shl 8) or (uint32(a[2]) shl 16) or (uint32(a[3]) shl 24)
    let sign = if (bits shr 31) == 1: -1.0 else: 1.0
    let e = int((bits shr 23) and 0xff)
    let m = float(bits and 0x7fffff)
    if e == 0: return float32(sign * m * pow(2.0, -149))
    float32(sign * (1 + m / 8388608) * pow(2.0, float(e - 127)))
  let sz = sizes()
  for k in 0..3:
    result.ws[k] = f32()
    result.act[k] = f32()
    result.q[k] = newSeq[int8](sz[2 * k])
    for j in 0..<sz[2 * k]:
      let u = ord(s[i]); inc i
      result.q[k][j] = int8(if u > 127: u - 256 else: u)
    result.b[k] = newSeq[float32](sz[2 * k + 1])
    for j in 0..<sz[2 * k + 1]: result.b[k][j] = f32()

proc readBoardNeural*(q: QNet; img: Img; holes: Quad; balance: bool): tuple[grid: array[81, int], conf: array[81, float]] =
  let gain = if balance: boardGain(img, holes) else: [1.0, 1.0, 1.0]
  for i in 0..80:
    let z = qforward(q, cropAt(img, holes, i div 9, i mod 9, gain = gain))
    let p = softmax(z)
    let k = argmax(z)
    result.grid[i] = k
    result.conf[i] = p[k]
