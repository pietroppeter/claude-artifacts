## The narry snow title, written in Nim with nimshot. Same film as ../narry_snow.blood.
import std/math
import nimshot

const
  Rows = 4
  Cols = 8
  Cell = 34.0
  Gap = 10.0
  GridY = 105.0
  Flakes = 420
let
  night = rgb(10, 18, 38)
  snow = rgb(236, 244, 255)
  ice = rgb(150, 205, 255)
  gold = rgb(255, 196, 92)
  title = label("narry", 72, FaceMedium)
  tagline = label("one array library for Nim 2 and Nimony", 18)

proc slot(i: int): (float, float) =
  ## Where cell `i` of the 4 x 8 array sits.
  let (r, c) = (i div Cols, i mod Cols)
  let w = Cols * Cell + (Cols - 1) * Gap
  (StageW / 2 - w / 2 + c.float * (Cell + Gap) + Cell / 2, GridY + r.float * (Cell + Gap) + Cell / 2)

proc landAt(i: int): Time = beat(3) + ms(50.0 * i.float)   ## one cell every 50 ms from 1.5 s

proc hero(i: int; t: Time): (float, float) =
  ## A flake that will become a cell: drifts down gently in the upper half.
  (40 + 880 * rnd(i, 0) + 12 * sin(t * (0.6 + rnd(i, 3)) + 6.28 * rnd(i, 4)),
   30 + 240 * rnd(i, 1) + (14 + 10 * rnd(i, 2)) * t)

proc snowfall(t: Time; groundTop: float) =
  for i in 0 ..< Flakes:
    let k = i + 100
    let x = 20 + 920 * rnd(k, 0) + 14 * sin(t * (0.6 + rnd(k, 3)) + 6.28 * rnd(k, 4))
    let y = 1020 * rnd(k, 1) - 480 + (22 + 46 * rnd(k, 2)) * t
    let size = 1.2 + 2.8 * rnd(k, 5)
    if y < size + 2 or y > groundTop: continue
    let edge = min(1.0, min((y - size - 2) / 40, (groundTop - y) / 12))   # fade in, melt
    disc("flake", i, x, y, size, snow.alpha((0.35 + 0.6 * rnd(k, 6)) * edge))

proc draw(t: Time) =
  panel("sky", 0, 0, 0, StageW, StageH, night)
  let groundH = 26 + 10 * ramp(t, 0, beat(12))
  panel("ground", 0, 0, StageH - groundH, StageW, groundH, snow.alpha(0.92))
  snowfall(t, StageH - groundH)
  for i in 0 ..< Rows * Cols:
    let land = landAt(i)
    let start = land - 1.2
    let u = easeOutCubic(ramp(t, start, 1.2))       # 0 falling ... 1 seated in its slot
    let (fx, fy) = hero(i, min(t, start))
    let (sx, sy) = slot(i)
    let half = 3 + (Cell / 2 - 3) * u                # a 3 pt dot grows to a 17 pt half-cell
    let fill = mix(mix(snow, ice.alpha(0.28), u), snow, flash(t, land, 0.5))
    panel("cell", i, fx + (sx - fx) * u - half, fy + (sy - fy) * u - half, 2 * half, 2 * half,
          fill, radius = half * (1 - 0.75 * u))
  let titleAt = landAt(Rows * Cols - 1) + 0.3
  let a = ramp(t, titleAt, 0.5)
  textCentered("title", title, StageW / 2, 318 + 18 * (1 - easeOut(a)), snow.alpha(a))
  let grow = easeOut(ramp(t, titleAt + 0.25, 0.6))
  panel("line", 0, StageW / 2 - 80 * grow, 406, 160 * grow, 2, gold.alpha(grow))
  textCentered("tagline", tagline, StageW / 2, 420, ice.alpha(ramp(t, titleAt + 0.6, 0.5)))

# The soundtrack: a chime per cell walking up a pentatonic scale, a riser and a tick for the title.
const scale = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.51]
for i in 0 ..< Rows * Cols:
  let c = i mod Cols
  chime(landAt(i), scale[c], pan = c / (Cols - 1) * 1.2 - 0.6, gain = 0.10)
riser(landAt(Rows * Cols - 1) + 0.3)
tick(landAt(Rows * Cols - 1) + 0.3, 392.0)

film(seconds = beat(14), draw)
