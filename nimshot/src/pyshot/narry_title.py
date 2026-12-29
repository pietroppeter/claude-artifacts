"""The narry snow title, in Python. Same film as ../narry_snow.blood and ../nimshot/narry_film.nim."""
from math import sin
from shot import *

ROWS, COLS, CELL, GAP, GRID_Y, FLAKES = 4, 8, 34.0, 10.0, 105.0, 420
NIGHT, SNOW, ICE, GOLD = "#0a1226", "#ecf4ff", "#96cdff", "#ffc45c"

title = label("narry", 72, face="medium")
tagline = label("one array library for Nim 2 and Nimony", 18)


def slot(i):
    """Where cell i of the 4 x 8 array sits."""
    r, c = divmod(i, COLS)
    w = COLS * CELL + (COLS - 1) * GAP
    return (W / 2 - w / 2 + c * (CELL + GAP) + CELL / 2, GRID_Y + r * (CELL + GAP) + CELL / 2)


def land_at(i):
    return beat(3) + 0.05 * i  # one cell every 50 ms from 1.5 s


def hero(i, t):
    """A flake that will become a cell: drifts down gently in the upper half."""
    return (40 + 880 * rnd(i, 0) + 12 * sin(t * (0.6 + rnd(i, 3)) + 6.28 * rnd(i, 4)),
            30 + 240 * rnd(i, 1) + (14 + 10 * rnd(i, 2)) * t)


def snowfall(t, ground_top):
    for i in range(FLAKES):
        k = i + 100
        x = 20 + 920 * rnd(k, 0) + 14 * sin(t * (0.6 + rnd(k, 3)) + 6.28 * rnd(k, 4))
        y = 1020 * rnd(k, 1) - 480 + (22 + 46 * rnd(k, 2)) * t
        size = 1.2 + 2.8 * rnd(k, 5)
        edge = min(1.0, (y - size - 2) / 40, (ground_top - y) / 12)  # fade in, melt
        disc("flake", i, x, y, size, SNOW, alpha=(0.35 + 0.6 * rnd(k, 6)) * edge)


@film(beat(14))
def draw(t):
    panel("sky", 0, 0, 0, W, H, NIGHT)
    ground = 26 + 10 * ramp(t, 0, beat(12))
    panel("ground", 0, 0, H - ground, W, ground, SNOW, alpha=0.92)
    snowfall(t, H - ground)
    for i in range(ROWS * COLS):
        land = land_at(i)
        start = land - 1.2
        u = ease_out_cubic(ramp(t, start, 1.2))  # 0 falling ... 1 seated in its slot
        fx, fy = hero(i, min(t, start))
        sx, sy = slot(i)
        half = 3 + (CELL / 2 - 3) * u  # a 3 pt dot grows to a 17 pt half-cell
        fill = mix(mix(SNOW, ICE + "47", u), SNOW, flash(t, land, 0.5))  # "47": ice at 28% alpha
        panel("cell", i, fx + (sx - fx) * u - half, fy + (sy - fy) * u - half, 2 * half, 2 * half,
              fill, radius=half * (1 - 0.75 * u))
    title_at = land_at(ROWS * COLS - 1) + 0.3
    a = ramp(t, title_at, 0.5)
    text("title", title, W / 2, 318 + 18 * (1 - ease_out(a)), SNOW, alpha=a, center=True)
    grow = ease_out(ramp(t, title_at + 0.25, 0.6))
    panel("line", 0, W / 2 - 80 * grow, 406, 160 * grow, 2, GOLD, alpha=grow)
    text("tagline", tagline, W / 2, 420, ICE, alpha=ramp(t, title_at + 0.6, 0.5), center=True)


# The soundtrack: a chime per cell up a pentatonic scale, a riser and a tick for the title.
SCALE = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.51]
for i in range(ROWS * COLS):
    c = i % COLS
    chime(land_at(i), SCALE[c], pan=c / (COLS - 1) * 1.2 - 0.6, gain=0.10)
riser(land_at(ROWS * COLS - 1) + 0.3)
tick(land_at(ROWS * COLS - 1) + 0.3, 392.0)
