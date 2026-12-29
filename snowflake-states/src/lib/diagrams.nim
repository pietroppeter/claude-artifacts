## The page's drawings, written as SVG at build time: the pot of Synthesis's water example (the
## app in app/water.nim lights it up), the table of states.nim, and the app as a statechart.
## Classes only: colours are in style.nim.
import std/[strformat, strutils, math]
import states, layout

func arrowHead(x, y, ux, uy: float): string =
  &"""<path class="dg-arrow" d="M{x + ux*6:.1f},{y + uy*6:.1f} L{x - uy*4:.1f},{y + ux*4:.1f} L{x + uy*4:.1f},{y - ux*4:.1f} Z"/>"""

func curve(ax, ay, bx, by, bend: float; cls = "dg-edge"): (string, float, float, float, float) =
  ## A quadratic arc from a to b bent sideways by `bend`; returns the path, the mid point and the
  ## direction at the end (for the arrow head).
  let (mx, my) = ((ax + bx) / 2, (ay + by) / 2)
  let d = max(hypot(bx - ax, by - ay), 1e-6)
  let (nx, ny) = (-(by - ay) / d, (bx - ax) / d)
  let (cx, cy) = (mx + nx * bend, my + ny * bend)
  let (tx, ty) = (bx - cx, by - cy)
  let t = hypot(tx, ty)
  (&"""<path class="{cls}" d="M{ax:.1f},{ay:.1f} Q{cx:.1f},{cy:.1f} {bx:.1f},{by:.1f}"/>""",
   (mx + cx) / 2, (my + cy) / 2, tx / t, ty / t)

# ---------------------------------------------------------------- the pot

proc waterSvg*(): string =
  ## Ice, water and steam, and the six moves of the example, each with its event's test.
  ## Ids and data-e attributes are what app/water.nim lights up.
  let pos = {"ice": (62.0, 175.0), "water": (170.0, 58.0), "steam": (278.0, 175.0)}
  proc at(n: string): (float, float) =
    for (k, v) in pos:
      if k == n: return v
  var s = """<svg viewBox="0 0 340 285" role="img" aria-label="The water machine: ice, water and steam, and the moves between them">"""
  let moves = [("ice", "water", "0&lt;t&lt;100", 26.0), ("water", "ice", "t&lt;0", 26.0), ("water", "steam", "100&lt;t", 26.0),
               ("steam", "water", "0&lt;t&lt;100", 26.0), ("ice", "steam", "100&lt;t", 22.0), ("steam", "ice", "t&lt;0", 22.0)]
  for (a, b, test, bend) in moves:
    let (ax, ay) = at(a)
    let (bx, by) = at(b)
    let d = hypot(bx - ax, by - ay)
    let (ux, uy) = ((bx - ax) / d, (by - ay) / d)
    let (p, mx, my, tx, ty) = curve(ax + ux * 34, ay + uy * 34, bx - ux * 40, by - uy * 40, bend, "")
    s.add &"""<g class="wt-edge" data-e="{a}-{b}">{p}{arrowHead(bx - ux * 40, by - uy * 40, tx, ty).replace("dg-arrow", "")}<text x="{mx:.1f}" y="{my + 3:.1f}" text-anchor="middle">{test}</text></g>"""
  # steady: a loop under each phase
  for (n, xy) in pos:
    let (x, y) = xy
    let up = if n == "water": -1.0 else: 1.0
    s.add &"""<g class="wt-edge" data-e="{n}-{n}"><path d="M{x - 14:.1f},{y + up*30:.1f} C{x - 30:.1f},{y + up*62:.1f} {x + 30:.1f},{y + up*62:.1f} {x + 14:.1f},{y + up*30:.1f}"/><text x="{x:.1f}" y="{y + up*58 + (if up > 0: 8.0 else: -2.0):.1f}" text-anchor="middle">steady</text></g>"""
  for (n, xy) in pos:
    let (x, y) = xy
    let em = case n
      of "ice": "🧊"
      of "water": "💧"
      else: "☁️"
    let id = case n
      of "ice": "Solid"
      of "water": "Liquid"
      else: "Gas"
    s.add &"""<g class="wt-node" id="wt-node-{id}"><circle cx="{x}" cy="{y}" r="30"/><text class="em" x="{x}" y="{y + 2}">{em}</text><text x="{x}" y="{y + 18}">{n}</text></g>"""
  s.add """<g class="wt-node never" id="wt-node-Plasma"><circle cx="170" cy="232" r="22"/><text class="em" x="170" y="234">⚡</text></g>"""
  s.add """<text class="dg-small" x="170" y="278" text-anchor="middle">⚡ plasma: declared, but no move leads to it</text>"""
  s & "</svg>"

# ---------------------------------------------------------------- the table of states.nim

func short(h: Happening): string =
  case h
  of evGrown: "crystal"
  of evBatch: "batch"
  of evSnow: "snow"
  of evBehind: "behind"
  of evFront: "front"
  of evStop: "stop"

proc tableSvg*(): string =
  ## The seven states and the twelve rows of `moves`, in the explorer's layout.
  const (w, h) = (92.0, 40.0)
  var s = &"""<svg viewBox="0 {-4} {mapW} 454" role="img" aria-label="The seven states of the snowflake app and the moves of its table">"""
  var loops: array[State, seq[string]]
  for (a, e, b) in moves:
    if a == b:
      loops[a].add short(e)
      continue
    let (ax, ay) = centre[a]
    let (bx, by) = centre[b]
    if a == stBehind and b == stNone:
      s.add &"""<path class="dg-edge" d="M{ax - 40},{ay - 17} C4,330 4,140 {bx - 20},{by + 22}"/>"""
      s.add arrowHead(bx - 20, by + 22 + 6, 0.05, -1)
      s.add &"""<text class="dg-small" x="9" y="330">stop</text>"""
      continue
    let d = hypot(bx - ax, by - ay)
    let (ux, uy) = ((bx - ax) / d, (by - ay) / d)
    # leave and enter each box at its edge
    func edgeOf(ux, uy: float): float = min(abs(w / 2 / (if ux == 0: 1e-9 else: ux)), abs(h / 2 / (if uy == 0: 1e-9 else: uy)))
    let (ra, rb) = (edgeOf(ux, uy) + 2, edgeOf(ux, uy) + 8)
    let bend = if {a, b} == {stSnow, stBehind}: (if a == stSnow: 16.0 else: 16.0) else: 0.0
    let (p, mx, my, tx, ty) = curve(ax + ux * ra, ay + uy * ra, bx - ux * rb, by - uy * rb, bend)
    s.add p & arrowHead(bx - ux * rb, by - uy * rb, tx, ty)
    let vertical = abs(uy) > 0.9
    let lx = if vertical: mx + 6 else: mx
    let ly = if vertical: my - 5 else: ay - h / 2 - 5     # above the row, clear of the boxes
    let anchor = if vertical: "start" else: "middle"
    s.add &"""<text class="dg-small" x="{lx:.1f}" y="{ly:.1f}" text-anchor="{anchor}">{short(e)}</text>"""
  for st in State:
    let (x, y) = centre[st]
    let cx = min(max(x, w / 2 + 2), mapW - w / 2 - 2)
    s.add &"""<rect class="dg-node" x="{cx - w/2}" y="{y - h/2}" width="{w}" height="{h}" rx="9"/>"""
    let words = ($st).split(' ')
    if ($st).len > 10:
      let half = (words.len + 1) div 2
      s.add &"""<text class="dg-label" x="{cx}" y="{y - 2}" text-anchor="middle">{words[0 ..< half].join(" ")}</text>"""
      s.add &"""<text class="dg-label" x="{cx}" y="{y + 12}" text-anchor="middle">{words[half .. ^1].join(" ")}</text>"""
    else:
      s.add &"""<text class="dg-label" x="{cx}" y="{y + 4}" text-anchor="middle">{$st}</text>"""
    if loops[st].len > 0:
      s.add &"""<text class="dg-small" x="{cx}" y="{y + h/2 + 13}" text-anchor="middle">↺ {loops[st].join(", ")}</text>"""
  s & "</svg>"

# ---------------------------------------------------------------- the statechart

proc statechartSvg*(): string =
  ## The same app as three regions that run side by side (Harel's orthogonal regions), and the
  ## hint that all three write to. The broken check is the dashed red line.
  var s = """<svg viewBox="0 0 360 560" role="img" aria-label="The snowflake app as a statechart with three parallel regions">"""
  proc box(x, y, w, h: float; label: string; small = ""): string =
    result = &"""<rect class="dg-node" x="{x}" y="{y}" width="{w}" height="{h}" rx="9"/><text class="dg-label" x="{x + w/2}" y="{y + (if small.len > 0: h/2 - 1 else: h/2 + 4)}" text-anchor="middle">{label}</text>"""
    if small.len > 0:
      result.add &"""<text class="dg-small" x="{x + w/2}" y="{y + h/2 + 12}" text-anchor="middle">{small}</text>"""
  proc arrow(ax, ay, bx, by: float; label = ""; bend = 0.0; lx = 0.0; ly = 0.0): string =
    let (p, mx, my, tx, ty) = curve(ax, ay, bx, by, bend)
    result = p & arrowHead(bx, by, tx, ty)
    if label.len > 0:
      result.add &"""<text class="dg-small" x="{mx + lx:.1f}" y="{my + ly:.1f}" text-anchor="middle">{label}</text>"""
  # region A: the phase
  s.add """<rect class="dg-region" x="4" y="4" width="352" height="200" rx="12"/><text class="dg-title" x="16" y="22">A · the phase (states.nim)</text>"""
  let ph = [("none", 14.0, 34.0), ("one", 100.0, 34.0), ("two", 186.0, 34.0), ("three+", 272.0, 34.0)]
  for (n, x, y) in ph: s.add box(x, y, 74, 30, n)
  for i in 0 .. 2: s.add arrow(ph[i][1] + 74, 49, ph[i + 1][1] - 6, 49)
  s.add box(258, 100, 88, 30, "ready")
  s.add arrow(309, 64, 303, 94, "batch", 0, 18, 4)
  s.add box(132, 100, 88, 30, "it snows")
  s.add arrow(258, 115, 226, 115, "", 0)
  s.add &"""<text class="dg-small" x="240" y="108" text-anchor="middle">snow</text>"""
  s.add box(132, 160, 88, 30, "behind")
  s.add arrow(160, 130, 160, 154, "", -6)
  s.add arrow(192, 160, 192, 136, "", -6)
  s.add box(14, 130, 90, 34, "form hidden", "while it snows")
  s.add arrow(132, 120, 56, 70, "stop", 10, -8, 0)
  # region B: the big crystal
  s.add """<rect class="dg-region" x="4" y="214" width="352" height="134" rx="12"/><text class="dg-title" x="16" y="232">B · the big crystal (growing, next)</text>"""
  s.add box(20, 250, 96, 34, "idle", "shows “name”")
  s.add box(200, 250, 120, 34, "growing", "next: a queue")
  s.add arrow(116, 260, 194, 260, "you type, grow", 0, 0, -4)
  s.add arrow(200, 278, 122, 278, "done", 0, 0, 12)
  s.add box(70, 302, 150, 34, "done, but grown before", "writes the hint")
  # region C: the small crystals
  s.add """<rect class="dg-region" x="4" y="358" width="352" height="110" rx="12"/><text class="dg-title" x="16" y="376">C · the small crystals (waiting, littleOn)</text>"""
  s.add box(20, 392, 96, 34, "idle", "batch: none/some")
  s.add box(220, 392, 110, 34, "one growing")
  s.add arrow(116, 402, 214, 402, "if some, or it snows", 0, 0, -4)
  s.add arrow(220, 420, 122, 420, "it falls", 0, 0, 12)
  s.add """<text class="dg-small" x="180" y="458" text-anchor="middle">runs only while B is idle</text>"""
  # the shared hint
  s.add box(80, 488, 200, 40, "the hint (one line of text)", "A, B and C all write it")
  s.add arrow(58, 164, 100, 482, "", -30)
  s.add arrow(145, 336, 160, 482, "")
  # the bug
  s.add """<path class="dg-bug" d="M220,318 C340,330 345,190 104,150"/>"""
  s.add """<text class="dg-bugtext" x="350" y="300" text-anchor="end">“Try another text”</text><text class="dg-bugtext" x="350" y="313" text-anchor="end">while the form</text><text class="dg-bugtext" x="350" y="326" text-anchor="end">is hidden</text>"""
  s.add """<text class="dg-small" x="180" y="550" text-anchor="middle">7 + 2 + 2 boxes, plus a queue and a row: not 126,116</text>"""
  s & "</svg>"
