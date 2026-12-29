## Three things narry does, shown on a 4 x 8 array in the snow: transpose, broadcast, sum.
## A second film written with nimshot (see narry_film.nim for the title).
import std/math
import nimshot

const
  Rows = 4
  Cols = 8
  Cell = 34.0
  Gap = 10.0
  Step = Cell + Gap
  CenterY = 236.0
  Flakes = 160
let
  night = rgb(10, 18, 38)
  snow = rgb(236, 244, 255)
  ice = rgb(150, 205, 255)
  teal = rgb(92, 214, 196)
  gold = rgb(255, 196, 92)
  codeT = label("let b = a.T", 22, FaceMono)
  codeRow = label("let c = a + row     # broadcast", 22, FaceMono)
  codeSum = label("let s = a.sum(axis = 0)", 22, FaceMono)
  title = label("narry", 72, FaceMedium)
  tagline = label("one array library for Nim 2 and Nimony", 18)

# ------------------------------------------------------------------ the timeline (seconds)
const
  tIn = 0.4         # the array fades in
  tT = 1.6          # transpose ...
  tBack = 3.6       # ... and back
  tRow = 4.8        # a row appears above the array
  tCopy = 5.6       # copies of it slide down, one array row at a time
  tSum = 8.8        # columns fall into their sums
  tOut = 11.6       # sums fade, title comes in
  tEnd = 15.0

proc at(r, c: int; rows = Rows; cols = Cols): (float, float) =
  ## Centre of cell (r, c) in a rows x cols grid centred on the stage.
  (StageW / 2 + (c.float - (cols - 1) / 2) * Step, CenterY + (r.float - (rows - 1) / 2) * Step)

proc lerp(a, b: (float, float); u: float): (float, float) = (a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u)

proc colour(c: int): Color = mix(ice, teal, c / (Cols - 1))   ## cells are coloured by column

proc caption(name: string; l: Label; start, stop: Time; t: Time) =
  let a = min(ramp(t, start, 0.4), 1 - ramp(t, stop, 0.4))
  textCentered(name, l, StageW / 2, 452 + 8 * (1 - easeOut(ramp(t, start, 0.4))), snow.alpha(0.9 * a))

proc snowfall(t: Time) =
  ## Light snow. A flake that reaches the ground comes back at the top as a new flake (new key),
  ## so nothing ever jumps.
  for i in 0 ..< Flakes:
    let k = i + 300
    let speed = 18 + 30 * rnd(k, 2)
    let travel = 640.0
    let s = 640 * rnd(k, 1) + speed * t
    let lap = int(s / travel)
    let y = s - lap.float * travel - 60
    let x = 20 + 920 * rnd(k + 7 * lap, 0) + 12 * sin(t * (0.6 + rnd(k, 3)) + 6.28 * rnd(k, 4))
    let size = 1.0 + 2.2 * rnd(k, 5)
    let edge = clamp(min((y + 40) / 60, (StageH - 30 - y) / 20), 0, 1)
    disc("flake", i + Flakes * lap, x, y, size, snow.alpha((0.25 + 0.45 * rnd(k, 6)) * edge))

proc draw(t: Time) =
  panel("sky", 0, 0, 0, StageW, StageH, night)
  panel("ground", 0, 0, StageH - 30, StageW, 30, snow.alpha(0.92))
  snowfall(t)

  # Scene 1: transpose. Cell (r, c) of the 4 x 8 array goes to (c, r) of an 8 x 4 one, and back.
  # Scene 3: sum. Every cell of a column falls into that column's sum below the array.
  for r in 0 ..< Rows:
    for c in 0 ..< Cols:
      let i = r * Cols + c
      let lag = 0.04 * (r + c).float
      let flip = easeInOut(ramp(t, tT + lag, 1.1)) - easeInOut(ramp(t, tBack + lag, 1.1))
      var p = lerp(at(r, c), at(c, r, Cols, Rows), flip)
      let fall = easeInOut(ramp(t, tSum + 0.18 * (Rows - 1 - r).float, 0.7))
      p = lerp(p, at(Rows + 1, c), fall)
      # After the broadcast the cell holds a + row: it turns a little gold.
      let added = ramp(t, tCopy + 0.35 * r.float + 0.6, 0.3)
      var fill = mix(colour(c).alpha(0.55), gold.alpha(0.6), 0.45 * added)
      fill = mix(fill, snow, flash(t, tCopy + 0.35 * r.float + 0.6, 0.45))
      let a = ramp(t, tIn + 0.02 * i.float, 0.5) * (1 - ramp(t, tSum + 0.18 * (Rows - 1 - r).float + 0.6, 0.15))
      panel("cell", i, p[0] - Cell / 2, p[1] - Cell / 2, Cell, Cell, fill.alpha(a), radius = 6)

  # Scene 2: broadcast. One row shows up above the array, then a copy of it slides down
  # onto every row (it is "stretched" along axis 0 without being copied in memory).
  let rowA = ramp(t, tRow, 0.4) * (1 - ramp(t, tSum - 0.6, 0.4))
  for c in 0 ..< Cols:
    let (x, y) = at(-1, c)
    panel("row", c, x - Cell / 2, y - 18 - Cell / 2, Cell, Cell, gold.alpha(0.85 * rowA), radius = 6)
    for r in 0 ..< Rows:
      let go = tCopy + 0.35 * r.float
      let u = easeInOut(ramp(t, go, 0.6))
      let a = ramp(t, go, 0.12) * (1 - ramp(t, go + 0.6, 0.25))
      let (tx, ty) = at(r, c)
      let py = y - 18 + (ty - y + 18) * u
      panel("copy", r * Cols + c, tx - Cell / 2 + 4, py - Cell / 2 + 4, Cell - 8, Cell - 8,
            gold.alpha(0.9 * a), radius = 4)

  # The sums: one taller cell per column, which grows as each cell lands in it.
  for c in 0 ..< Cols:
    let (x, y) = at(Rows + 1, c)
    var h = 0.0
    var glow = 0.0
    for r in 0 ..< Rows:
      let land = tSum + 0.18 * (Rows - 1 - r).float + 0.7
      h += 8 * easeOut(ramp(t, land - 0.1, 0.3))
      glow = max(glow, flash(t, land, 0.4))
    let a = ramp(t, tSum + 0.5, 0.3) * (1 - ramp(t, tOut, 0.5))
    let hh = Cell + h
    panel("sum", c, x - Cell / 2, y + Cell / 2 - hh, Cell, hh,
          mix(mix(colour(c), gold, 0.45), snow, glow).alpha(0.8 * a), radius = 6)

  caption("capT", codeT, tT - 0.3, tBack + 0.9, t)
  caption("capRow", codeRow, tRow, tSum - 0.6, t)
  caption("capSum", codeSum, tSum, tOut, t)

  # The title, as at the end of the first film.
  let a = ramp(t, tOut + 0.6, 0.5)
  textCentered("title", title, StageW / 2, 200 + 18 * (1 - easeOut(a)), snow.alpha(a))
  let grow = easeOut(ramp(t, tOut + 0.85, 0.6))
  panel("line", 0, StageW / 2 - 80 * grow, 288, 160 * grow, 2, gold.alpha(grow))
  textCentered("tagline", tagline, StageW / 2, 302, ice.alpha(ramp(t, tOut + 1.2, 0.5)))

# ------------------------------------------------------------------ sound
const scale = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.51]
tick(tT, 330.0)
tick(tT + 1.1, 440.0, pan = 0.3)
tick(tBack + 1.1, 330.0, pan = -0.3)
for r in 0 ..< Rows:                       # one chord-ish chime per broadcast row landing
  chime(tCopy + 0.35 * r.float + 0.6, scale[r + 2], gain = 0.09)
for r in 0 ..< Rows:                       # sums: falling notes
  chime(tSum + 0.18 * (Rows - 1 - r).float + 0.7, scale[7 - r], durMs = 600, gain = 0.07)
riser(tOut + 0.6)
tick(tOut + 0.6, 392.0)

film(seconds = tEnd, draw)
