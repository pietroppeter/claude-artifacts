## Read a binary PPM (P6) into a vision.Img: the tools work on photos converted to PPM, so they
## need no image library.
import std/strutils
import ../lib/vision

proc loadPpm*(path: string): Img =
  let s = readFile(path)
  var parts: seq[string]
  var i = 0
  while parts.len < 4:
    while s[i] in Whitespace: inc i
    var t = ""
    while s[i] notin Whitespace: t.add s[i]; inc i
    parts.add t
  inc i
  doAssert parts[0] == "P6" and parts[3] == "255"
  result.w = parseInt(parts[1]); result.h = parseInt(parts[2])
  result.data = newSeq[uint8](result.w * result.h * 4)
  for k in 0..<result.w * result.h:
    for ch in 0..2: result.data[k*4+ch] = uint8(s[i + k*3 + ch])
    result.data[k*4+3] = 255

proc writeBmp*(path: string; w, h: int; rgb: seq[uint8]) =
  ## A 24-bit BMP (browsers show it as an <img>): rows bottom-up, padded to 4 bytes.
  let row = (w * 3 + 3) div 4 * 4
  var s = newString(54 + row * h)
  proc put32(at: int; v: int) =
    for k in 0..3: s[at + k] = char((v shr (8 * k)) and 0xff)
  s[0] = 'B'; s[1] = 'M'
  put32(2, s.len); put32(10, 54); put32(14, 40); put32(18, w); put32(22, h)
  s[26] = char(1); s[28] = char(24)
  put32(34, row * h)
  for y in 0..<h:
    for x in 0..<w:
      let src = ((h - 1 - y) * w + x) * 3
      let dst = 54 + y * row + x * 3
      s[dst] = char(rgb[src + 2]); s[dst + 1] = char(rgb[src + 1]); s[dst + 2] = char(rgb[src])
  writeFile(path, s)
