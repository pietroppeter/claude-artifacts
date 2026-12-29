## The explorer: the snowflake app's model (lib/snowmodel.nim) and its checks (lib/snowchecks.nim),
## walked by bivio in the browser. Play the app press by press, see every state it can be in as a
## dot, and replay the shortest way to each state that breaks a check.
import std/[dom, strutils, math, sugar]
import ../lib/[states, bivio, snowmodel, snowchecks, layout]
import canvas

alphabet = @["ana", "bo", "cy"]
let sp = space()
let verdicts = block:
  var vs: seq[Verdict]
  for c in checks: vs.add sp.judge(c)
  vs

# where each state is drawn
var spot = newSeq[(float, float)](sp.states.len)
var inPhase: array[State, int]
for i, s in sp.states:
  spot[i] = dotAt(s.state, inPhase[s.state])
  inc inPhase[s.state]

var
  cur = 0
  trail: seq[(string, int)]           ## the moves made, and where each led
  seen = newSeq[bool](sp.states.len)
  seenCount = 0
  marked = -1                          ## the check whose broken states are drawn in red
  timer = -1
  ctx: Ctx

proc visit(i: int) =
  cur = i
  if not seen[i]:
    seen[i] = true
    inc seenCount

# ---------------------------------------------------------------- the map

proc drawMap() =
  let x = ctx
  x.clearRect(0, 0, mapW, mapH)
  let (ink, dot, bug, accent, muted) = (cssVar("--ink"), cssVar("--dot"), cssVar("--bug"), cssVar("--ice"), cssVar("--muted"))
  # the table's moves, between the phases
  x.setStroke(dot)
  x.setLine(1.2)
  for (a, _, b) in states.moves:
    if a == b: continue
    let (ax, ay) = centre[a]
    let (bx, by) = centre[b]
    let d = hypot(bx - ax, by - ay)
    let (ra, rb) = (radius(inPhase[a]) + 3, radius(inPhase[b]) + 6)
    let (ux, uy) = ((bx - ax) / d, (by - ay) / d)
    # two arrows between the same phases bend to either side
    let bend = if (b, a) in [(stSnow, stBehind), (stBehind, stSnow)]: 14.0 else: 0.0
    let (sx, sy, ex, ey) = (ax + ux * ra - uy * bend * 0.4, ay + uy * ra + ux * bend * 0.4, bx - ux * rb - uy * bend * 0.4, by - uy * rb + ux * bend * 0.4)
    x.beginPath()
    if a == stBehind and b == stNone:
      # stop from behind: around the left edge
      x.moveTo(ax - ra, ay)
      x.quadTo(4, 230, bx - 20, by + radius(inPhase[b]) + 4)
      x.stroke()
      continue
    x.moveTo(sx, sy)
    x.lineTo(ex, ey)
    x.stroke()
    let (hx, hy) = (ex, ey)
    x.beginPath()
    x.moveTo(hx + ux * 5, hy + uy * 5)
    x.lineTo(hx - uy * 3.5, hy + ux * 3.5)
    x.lineTo(hx + uy * 3.5, hy - ux * 3.5)
    x.setFill(dot)
    x.fill()
  # the states
  let bad = if marked >= 0: checks[marked] else: Check()
  let reach = if marked >= 0 and checks[marked].kind == stillPossible: sp.canStill(checks[marked].holds) else: @[]
  for i, s in sp.states:
    let (px, py) = spot[i]
    var colour = if seen[i]: ink else: dot
    if marked >= 0:
      let broken = (if bad.kind == always: not bad.holds(s) else: not reach[i])
      if broken: colour = bug
    x.beginPath()
    x.arc(px, py, (if seen[i]: 1.9 else: 1.6), 0, 2 * PI)
    x.setFill(colour)
    x.fill()
  # labels
  x.setFont(cstring("600 10.5px " & $cssVar("--font")))
  x.setAlign("center")
  for p in State:
    let (cx, cy) = centre[p]
    x.setFill(if sp.states[cur].state == p: accent else: muted)
    let text = $p & " · " & $inPhase[p]
    let half = float(text.len) * 2.9 + 4      # about half the label's width
    x.fillText(cstring(text), min(max(cx, half), mapW - half), cy + radius(inPhase[p]) + 12)
  # where you are
  let (px, py) = spot[cur]
  x.beginPath()
  x.arc(px, py, 6, 0, 2 * PI)
  x.setStroke(accent)
  x.setLine(2.5)
  x.stroke()
  x.setLine(1)

# ---------------------------------------------------------------- the state, the moves

proc yesNo(b: bool): string = (if b: "yes" else: "no")

proc showCard() =
  let a = sp.states[cur]
  let card = el("ex-card")
  card.innerHTML = ""
  var buttons: seq[string]
  for e in [evBatch, evSnow, evBehind, evFront, evStop]:
    if a.shown(e): buttons.add($e)
  let rows = [
    ("phase", $a.state, "the table of states.nim"),
    ("text field", (if a.formShown: "shown" else: "hidden"), ""),
    ("buttons", (if buttons.len == 0: "none" else: buttons.join(", ")), ""),
    ("big crystal", (if a.growing: "“" & a.name & "” is growing" else: "“" & a.name & "”, done"), ""),
    ("next in line", (if a.next.len == 0: "nobody" else: a.next.join(", ")), ""),
    ("the row", (if a.names.len == 0: "empty" else: a.names.join(", ")), ""),
    ("small ones to come", $a.waiting, ""),
    ("a small one growing", yesNo(a.littleOn), ""),
    ("the hint", (if a.hint.len == 0: "(nothing)" else: a.hint), "")]
  for (k, v, _) in rows:
    let row = tag("div", "ex-row" & (if k == "phase": " ex-phase" elif k == "the hint": " ex-hint" else: ""))
    row.appendChild tag("span", "ex-k", k)
    row.appendChild tag("span", "ex-v", v)
    card.appendChild row
  el("ex-seen").textContent = cstring("state " & $(cur + 1) & " of " & $sp.states.len & " · you have seen " &
    $seenCount & " · " & $trail.len & " moves")

proc stopPlaying() =
  if timer >= 0:
    clearTimeoutId(timer)
    timer = -1

proc render()

proc go(label: string; j: int) =
  trail.add (label, j)
  visit(j)
  render()

proc showMoves() =
  let box = el("ex-moves")
  box.innerHTML = ""
  for (label, j) in sp.edges[cur]:
    let isYou = label.startsWith("type") or label.startsWith("press")
    let b = tag("button", (if isYou: "mv you" else: "mv clock"), label)
    capture label, j:
      b.addEventListener("click", proc (ev: Event) =
        stopPlaying()
        go(label, j))
    box.appendChild b

proc showTrail() =
  let box = el("ex-trail")
  box.innerHTML = ""
  for i, (label, _) in trail:
    box.appendChild tag("li", "", label)
  box.scrollTop = 1_000_000

proc render() =
  showCard()
  showMoves()
  showTrail()
  drawMap()

proc reset() =
  trail.setLen 0
  visit(0)

proc play(ids: seq[int]; labels: seq[string]; ms: int) =
  ## Replay a path from the start, one move at a time.
  stopPlaying()
  reset()
  render()
  var k = 0
  proc step() =
    if k >= labels.len:
      timer = -1
      return
    go(labels[k], ids[k + 1])
    inc k
    timer = setTimeoutMs(step, ms)
  timer = setTimeoutMs(step, ms)

# ---------------------------------------------------------------- the checks

proc showChecks() =
  let box = el("ex-checks")
  for ci, c in checks:
    let v = verdicts[ci]
    let li = tag("li", (if v.ok: "ok" else: "broken"))
    li.appendChild tag("span", "ck-mark", (if v.ok: "✓" else: "✗"))
    let body = tag("div", "ck-body")
    body.appendChild tag("b", "", c.title)
    body.appendChild tag("span", "ck-said", " " & c.said & " ")
    body.appendChild tag("span", "ck-count",
      (if v.ok: "Holds in all " & $sp.states.len & " states." else: "Broken in " & $v.bad & " states."))
    let row = tag("div", "ck-buttons")
    let paint = tag("button", "ck-btn", "show on the map")
    capture ci:
      paint.addEventListener("click", proc (ev: Event) =
        marked = (if marked == ci: -1 else: ci)
        drawMap())
    if not v.ok:
      row.appendChild paint
      let ids = sp.pathStates(v.first)
      let labels = sp.path(v.first)
      let replayBtn = tag("button", "ck-btn go", "▶ the shortest way there (" & $labels.len & " moves)")
      capture ci, ids, labels:
        replayBtn.addEventListener("click", proc (ev: Event) =
          marked = ci
          el("explorer").scrollIntoView()
          play(ids, labels, 650))
      row.appendChild replayBtn
    body.appendChild row
    li.appendChild body
    box.appendChild li

# ---------------------------------------------------------------- start

let canvasEl = el("ex-map")
ctx = canvasEl.fitCanvas(mapW, mapH)
reset()
render()
showChecks()
el("ex-undo").addEventListener("click", proc (ev: Event) =
  stopPlaying()
  if trail.len > 0:
    discard trail.pop()
    cur = (if trail.len > 0: trail[^1][1] else: 0)
    render())
el("ex-reset").addEventListener("click", proc (ev: Event) =
  stopPlaying()
  reset()
  render())
canvasEl.addEventListener("click", proc (ev: Event) =
  # tap a dot: replay the shortest way to it from the start
  let s = mapW / canvasEl.boxWidth
  let (x, y) = ((ev.clientX - canvasEl.boxLeft) * s, (ev.clientY - canvasEl.boxTop) * s)
  var best = -1
  var bestD = 14.0 * 14.0
  for i, (px, py) in spot:
    let d = (px - x) * (px - x) + (py - y) * (py - y)
    if d < bestD: (best, bestD) = (i, d)
  if best >= 0: play(sp.pathStates(best), sp.path(best), 260))
window.addEventListener("resize", proc (ev: Event) =
  ctx = canvasEl.fitCanvas(mapW, mapH)
  drawMap())
