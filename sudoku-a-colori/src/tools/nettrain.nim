## Training the network of lib/neural.nim: initialisation, backpropagation (by hand) and Adam.
## Shared by tools/train.nim (pegs) and tools/train_digits.nim (digits).
import std/[random, math, algorithm]
import ../lib/neural

proc initNet*(rng: var Rand): Net =
  proc he(n, fanIn: int; rng: var Rand): seq[float32] =
    for i in 0..<n: result.add float32(gauss(rng, 0.0, sqrt(2.0 / fanIn.float)))
  let sz = sizes()
  result.w1 = he(sz[0], 27, rng); result.b1 = newSeq[float32](sz[1])
  result.w2 = he(sz[2], C1 * 9, rng); result.b2 = newSeq[float32](sz[3])
  result.w3 = he(sz[4], C2 * 16, rng); result.b3 = newSeq[float32](sz[5])
  result.w4 = he(sz[6], H1, rng); result.b4 = newSeq[float32](sz[7])

proc params*(n: var Net): array[8, ptr seq[float32]] =
  [addr n.w1, addr n.b1, addr n.w2, addr n.b2, addr n.w3, addr n.b3, addr n.w4, addr n.b4]

proc backward*(net: Net; inp: Crop; t: Acts; label: int; g: var Net): float =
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


proc zerosLike*(n: Net): Net =
  result = n
  for p in params(result): (for x in p[].mitems: x = 0)

proc adamStep*(net: var Net; g: var Net; m, v: var Net; step: int; lr: float; batch: int) =
  let (b1, b2) = (0.9, 0.999)
  let pn = params(net)
  let pg = params(g)
  let pm = params(m)
  let pv = params(v)
  for k in 0..7:
    for i in 0..<pn[k][].len:
      let gi = pg[k][][i] / float32(batch)
      pm[k][][i] = float32(b1 * pm[k][][i] + (1 - b1) * gi)
      pv[k][][i] = float32(b2 * pv[k][][i] + (1 - b2) * gi * gi)
      let mh = pm[k][][i] / (1 - pow(b1, step.float))
      let vh = pv[k][][i] / (1 - pow(b2, step.float))
      pn[k][][i] -= float32(lr * mh / (sqrt(vh) + 1e-8))

proc calibrate*(net: Net; samples: seq[Crop]): QNet =
  ## int8 weights per tensor, activation scales from the samples (99.9th percentile).
  let ws = [net.w1, net.w2, net.w3, net.w4]
  let bs = [net.b1, net.b2, net.b3, net.b4]
  for k in 0..3:
    (result.q[k], result.ws[k]) = quantize(ws[k])
    result.b[k] = bs[k]
  var a1s, a2s, hs: seq[float32]
  var t: Acts
  for x in samples:
    net.forward(x, t)
    for v in t.p1: a1s.add v
    for v in t.p2: a2s.add v
    for v in t.h: hs.add v
  proc pct(s: var seq[float32]): float32 =
    s.sort(); s[int(0.999 * float(s.len - 1))]
  result.act = [1'f32 / 127, pct(a1s) / 127, pct(a2s) / 127, pct(hs) / 127]
