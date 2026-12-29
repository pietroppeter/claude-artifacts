## pyshot: nimshot as a Python module, built with nimpy.
##   nim c --app:lib --mm:arc -d:release --path:../nimshot -o:pyshot.so pyshot.nim
## Careful: Nim ignores underscores and case after the first letter, so `ease_out` here IS
## `easeOut`; call nimshot.easeOut explicitly or it calls itself forever (it did).
## A film is then a Python file (see narry_title.py); pybridge.nim plays it in Bloodshot.
import std/[strutils, math]
import nimpy
import nimshot

var pyDraw: PyObject

proc parse(hex: string; alpha: float): Color =
  ## "#rrggbb" or "#rrggbbaa", times `alpha`.
  let h = hex.strip(chars = {'#'})
  result = rgb(parseHexInt(h[0..1]), parseHexInt(h[2..3]), parseHexInt(h[4..5]))
  if h.len >= 8: result = result.alpha(parseHexInt(h[6..7]) / 255)
  result = result.alpha(alpha)

proc hexOf(c: Color): string = "#" & toHex(c.r.int, 2) & toHex(c.g.int, 2) & toHex(c.b.int, 2) &
  toHex(int(round(c.a * 255)), 2)

# ---------------------------------------------------------------- shapes and text
proc panel(name: string; i: int; x, y, w, h: float; fill: string; alpha: float = 1.0; radius: float = 0.0) {.exportpy.} =
  nimshot.panel(name, i, x, y, w, h, parse(fill, alpha), radius)
proc disc(name: string; i: int; x, y, r: float; fill: string; alpha: float = 1.0) {.exportpy.} =
  nimshot.disc(name, i, x, y, r, parse(fill, alpha))
proc label(text: string; size: float; face: string = "regular"): int {.exportpy.} =
  let f = case face
    of "medium": FaceMedium
    of "bold": FaceBold
    of "mono": FaceMono
    else: FaceRegular
  nimshot.label(text, size, f).labelId
proc label_width(id: int): float {.exportpy.} = nimshot.width(labelOf(id))
proc text(name: string; label: int; x, y: float; fill: string; alpha: float = 1.0; center: bool = false) {.exportpy.} =
  if center: textCentered(name, labelOf(label), x, y, parse(fill, alpha))
  else: nimshot.text(name, labelOf(label), x, y, parse(fill, alpha))

# ---------------------------------------------------------------- colour and time, at Nim speed
proc mix(a, b: string; u: float): string {.exportpy.} = hexOf(nimshot.mix(parse(a, 1), parse(b, 1), u))
proc ramp(t, start, dur: float): float {.exportpy.} = nimshot.ramp(t, start, dur)
proc ease_out(u: float): float {.exportpy.} = nimshot.easeOut(u)
proc ease_out_cubic(u: float): float {.exportpy.} = nimshot.easeOutCubic(u)
proc ease_in_out(u: float): float {.exportpy.} = nimshot.easeInOut(u)
proc flash(t, at, decay: float): float {.exportpy.} = nimshot.flash(t, at, decay)
proc rnd(i, k: int): float {.exportpy.} = nimshot.rnd(i, k)
proc beat(n: float; bpm: float = 120.0): float {.exportpy.} = nimshot.beat(n, bpm)

# ---------------------------------------------------------------- sound
proc chime(at, freq: float; dur_ms: float = 900.0; pan: float = 0.0; gain: float = 0.1) {.exportpy.} =
  nimshot.chime(at, freq, dur_ms, pan, gain)
proc riser(hit: float; lead: float = 0.6; db: float = -30.0) {.exportpy.} = nimshot.riser(hit, lead, db)
proc tick(at, freq: float; pan: float = 0.0; db: float = -14.0) {.exportpy.} = nimshot.tick(at, freq, pan, db)

# ---------------------------------------------------------------- the film
proc callDraw(t: Time) {.nimcall.} = discard pyDraw.callMethod("__call__", t)
proc film(seconds: float; draw: PyObject) {.exportpy.} =
  ## Register the film. From Python: `film(7.0, draw)`, or the `@shot.film(7.0)` decorator.
  pyDraw = draw
  nimshot.film(seconds, callDraw)

# ---------------------------------------------------------------- for pybridge (same process)
proc bridge_frame(t: float): (int, int) {.exportpy.} =
  let (p, n) = runFrame(t)
  (cast[int](p), n)
proc bridge_cues(): (int, int) {.exportpy.} =
  let (p, n) = cueBuffer()
  (cast[int](p), n)
proc bridge_label_count(): int {.exportpy.} = labelCount()
proc bridge_label(i: int): (string, float, int) {.exportpy.} = labelInfo(i)
proc bridge_set_label_width(i: int; w: float) {.exportpy.} = setLabelWidth(i, w)
proc bridge_duration(): float {.exportpy.} = duration()
