## The laboratory: change the light of a photo, then let every reader try. Shared by the page's
## lab widget (app.nim, in the browser) and tools/compare.nim (the table, at build time).
import std/[random, math]
import vision, neural, colorsudoku

const
  boxAnswer* = ".1...23.......4......5.6.47.42..8.7..9..5..2885....43.6...8..5.....4....52839...."
  ## nominal paint colours (the ones tools/train.nim paints), for the classic reader *without*
  ## the calibration on the box photo
  paint*: array[1..9, Rgb] = [(125.0, 82.0, 184.0), (247.0, 212.0, 33.0), (217.0, 48.0, 43.0),
    (227.0, 61.0, 135.0), (242.0, 125.0, 41.0), (46.0, 128.0, 212.0), (20.0, 120.0, 92.0),
    (158.0, 217.0, 212.0), (245.0, 186.0, 204.0)]

type
  Change* = object
    name*: string
    gain*: array[3, float]   ## per channel: the colour of the light and the exposure
    blur*: int               ## horizontal blur radius, pixels: a shaky hand
    noise*: float            ## standard deviation, 0..255
  Reader* = enum
    rClassicRaw = "classico, colori nominali"
    rClassic = "classico, calibrato"
    rNetRaw = "rete, pixel grezzi"
    rNetWb = "rete + bilanciamento"

func temperature*(t, exposure: float): array[3, float] =
  ## t > 0 warmer (more red, less blue), t < 0 colder.
  [exposure * (1 + 0.12 * t), exposure * (1 - 0.03 * abs(t)), exposure * (1 - 0.28 * t)]

proc perturb*(img: Img; ch: Change; seed = 1): Img =
  result = img
  var rng = initRand(seed)
  for k in 0..<img.w * img.h:
    for c in 0..2:
      var v = float(img.data[k * 4 + c]) * ch.gain[c]
      if ch.noise > 0: v += gauss(rng, 0.0, ch.noise)
      result.data[k * 4 + c] = uint8(clamp(v, 0, 255))
  if ch.blur > 0:
    let src = result
    let r = ch.blur
    for y in 0..<img.h:
      for c in 0..2:
        var s = 0
        for t in -r..r: s += int(src.data[(y * img.w + clamp(t, 0, img.w - 1)) * 4 + c])
        for x in 0..<img.w:
          result.data[(y * img.w + x) * 4 + c] = uint8(s div (2 * r + 1))
          let xo = clamp(x - r, 0, img.w - 1)
          let xi = clamp(x + r + 1, 0, img.w - 1)
          s += int(src.data[(y * img.w + xi) * 4 + c]) - int(src.data[(y * img.w + xo) * 4 + c])

proc score*(g: array[81, int]; answer = boxAnswer): int =
  let a = parseGrid(answer)
  for i in 0..80:
    if g[i] == a[i]: inc result

var nets: array[2, QNet]
var netsReady = false

proc loadNets*(raw, wb: string) =
  nets = [decodeQ(raw), decodeQ(wb)]
  netsReady = true

proc read*(r: Reader; img: Img; holes: Quad): array[81, int] =
  case r
  of rClassicRaw:
    var rd = sampleCells(img, holes)
    classify(rd, palette = paint, emptyRef = medianColor(rd))
    rd.grid
  of rClassic:
    var rd = readBoard(img, holes)
    discard repair(rd)
    rd.grid
  of rNetRaw: readBoardNeural(nets[0], img, holes, false).grid
  of rNetWb: readBoardNeural(nets[1], img, holes, true).grid
