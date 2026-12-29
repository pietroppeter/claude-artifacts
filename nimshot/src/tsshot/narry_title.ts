// The narry snow title, in TypeScript. Same film as ../narry_snow.blood, ../nimshot/narry_film.nim
// and ../pyshot/narry_title.py.
import { W, H, type Color, panel, disc, text, label, mix, ramp, easeOut, easeOutCubic, flash, rnd,
         beat, chime, riser, tick, film } from "./tsshot"

const [ROWS, COLS, CELL, GAP, GRID_Y, FLAKES] = [4, 8, 34, 10, 105, 420]
const NIGHT: Color = "#0a1226", SNOW: Color = "#ecf4ff", ICE: Color = "#96cdff", GOLD: Color = "#ffc45c"

const title = label("narry", 72, "medium")
const tagline = label("one array library for Nim 2 and Nimony", 18)

/** Where cell i of the 4 x 8 array sits. */
function slot(i: number): [number, number] {
  const r = Math.floor(i / COLS), c = i % COLS
  const w = COLS * CELL + (COLS - 1) * GAP
  return [W / 2 - w / 2 + c * (CELL + GAP) + CELL / 2, GRID_Y + r * (CELL + GAP) + CELL / 2]
}

const landAt = (i: number) => beat(3) + 0.05 * i // one cell every 50 ms from 1.5 s

/** A flake that will become a cell: drifts down gently in the upper half. */
const hero = (i: number, t: number): [number, number] => [
  40 + 880 * rnd(i, 0) + 12 * Math.sin(t * (0.6 + rnd(i, 3)) + 6.28 * rnd(i, 4)),
  30 + 240 * rnd(i, 1) + (14 + 10 * rnd(i, 2)) * t,
]

function snowfall(t: number, groundTop: number) {
  for (let i = 0; i < FLAKES; i++) {
    const k = i + 100
    const x = 20 + 920 * rnd(k, 0) + 14 * Math.sin(t * (0.6 + rnd(k, 3)) + 6.28 * rnd(k, 4))
    const y = 1020 * rnd(k, 1) - 480 + (22 + 46 * rnd(k, 2)) * t
    const size = 1.2 + 2.8 * rnd(k, 5)
    const edge = Math.min(1, (y - size - 2) / 40, (groundTop - y) / 12) // fade in, melt
    disc(["flake", i], x, y, size, { fill: SNOW, alpha: (0.35 + 0.6 * rnd(k, 6)) * edge })
  }
}

film(beat(14), (t) => {
  panel(["sky", 0], { x: 0, y: 0, w: W, h: H }, { fill: NIGHT })
  const ground = 26 + 10 * ramp(t, 0, beat(12))
  panel(["ground", 0], { x: 0, y: H - ground, w: W, h: ground }, { fill: SNOW, alpha: 0.92 })
  snowfall(t, H - ground)
  for (let i = 0; i < ROWS * COLS; i++) {
    const land = landAt(i), start = land - 1.2
    const u = easeOutCubic(ramp(t, start, 1.2)) // 0 falling ... 1 seated in its slot
    const [fx, fy] = hero(i, Math.min(t, start))
    const [sx, sy] = slot(i)
    const half = 3 + (CELL / 2 - 3) * u // a 3 pt dot grows to a 17 pt half-cell
    const fill = mix(mix(SNOW, `${ICE}47`, u), SNOW, flash(t, land, 0.5)) // "47": ice at 28% alpha
    panel(["cell", i], { x: fx + (sx - fx) * u - half, y: fy + (sy - fy) * u - half, w: 2 * half, h: 2 * half },
          { fill, radius: half * (1 - 0.75 * u) })
  }
  const titleAt = landAt(ROWS * COLS - 1) + 0.3
  const a = ramp(t, titleAt, 0.5)
  text("title", title, { x: W / 2, y: 318 + 18 * (1 - easeOut(a)), center: true }, { fill: SNOW, alpha: a })
  const grow = easeOut(ramp(t, titleAt + 0.25, 0.6))
  panel(["line", 0], { x: W / 2 - 80 * grow, y: 406, w: 160 * grow, h: 2 }, { fill: GOLD, alpha: grow })
  text("tagline", tagline, { x: W / 2, y: 420, center: true }, { fill: ICE, alpha: ramp(t, titleAt + 0.6, 0.5) })
})

// The soundtrack: a chime per cell up a pentatonic scale, a riser and a tick for the title.
const SCALE = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.51]
for (let i = 0; i < ROWS * COLS; i++) {
  const c = i % COLS
  chime(landAt(i), SCALE[c], { pan: (c / (COLS - 1)) * 1.2 - 0.6, gain: 0.1 })
}
riser(landAt(ROWS * COLS - 1) + 0.3)
tick(landAt(ROWS * COLS - 1) + 0.3, 392.0)
