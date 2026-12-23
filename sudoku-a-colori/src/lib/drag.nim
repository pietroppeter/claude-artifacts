## Declarative dragging, the small engine of the "Declarative Dragging, in Nim" page (after
## Horowitz, Blinn and Heer's Dragology): a drag does not move things by hand. It lists the
## states the model can reach, renders each one speculatively to see where the grabbed peg
## would land, and shows the one that lands closest to the finger. No DOM in here.
import std/math

type
  Vec* = object
    x*, y*: float
  Item* = object          ## one keyed element of a rendered view
    key*: string
    pos*: Vec
  Render*[S] = proc (s: S): seq[Item]
  Choice*[S] = object
    ok*: bool
    state*: S
    land*: Vec
    dist*: float
    index*: int           ## which of the listed states (-1 = the fallback)
  Picker*[S] = object
    lands*: seq[Vec]      ## every place the peg could land (the machinery)
    pick*: proc (p: Vec): Choice[S]
  Behavior*[S] = proc (render: Render[S]; key: string): Picker[S]

func vec*(x, y: float): Vec = Vec(x: x, y: y)
func `-`*(a, b: Vec): Vec = vec(a.x - b.x, a.y - b.y)
func norm*(a: Vec): float = hypot(a.x, a.y)

proc locate*[S](render: Render[S]; s: S; key: string): Vec =
  ## Speculative rendering: draw `s` without painting it, and say where `key` would be.
  for it in render(s):
    if it.key == key: return it.pos
  vec(NaN, NaN)

proc closest*[S](states: seq[S]): Behavior[S] =
  ## Snap to the state that lands the grabbed element nearest to the finger.
  result = proc (render: Render[S]; key: string): Picker[S] =
    var lands: seq[Vec]
    for s in states: lands.add render.locate(s, key)
    result.lands = lands
    result.pick = proc (p: Vec): Choice[S] =
      result.dist = Inf
      for i, s in states:
        let d = norm(lands[i] - p)
        if d < result.dist:
          result = Choice[S](ok: true, state: s, land: lands[i], dist: d, index: i)

proc within*[S](b: Behavior[S]; radius: float): Behavior[S] =
  ## Only accept a landing spot closer than `radius`.
  result = proc (render: Render[S]; key: string): Picker[S] =
    let inner = b(render, key)
    result.lands = inner.lands
    result.pick = proc (p: Vec): Choice[S] =
      result = inner.pick(p)
      if result.dist > radius: result.ok = false

proc orElse*[S](a: Behavior[S]; fallback: S): Behavior[S] =
  ## If `a` declines, the fallback state (here: the peg goes back, or away).
  result = proc (render: Render[S]; key: string): Picker[S] =
    let pa = a(render, key)
    result.lands = pa.lands
    result.pick = proc (p: Vec): Choice[S] =
      result = pa.pick(p)
      if not result.ok:
        result = Choice[S](ok: true, state: fallback, land: render.locate(fallback, key), dist: Inf, index: -1)
