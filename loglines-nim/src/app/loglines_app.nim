## Stacked loglines, in the browser: Nim compiled to JS by the page build (`nim js`).
## Four loglines side by side, each eight times longer than the one on its left: a day, eight
## days, 64 days, 512 days. Each one is the scrollbar of the one on its left. Drag a logline to
## move through time, tap one to jump its neighbours there, search to see where things happened.
## The time logic (calendar, tints, marks, snapping, sessions) is lib/timeline.nim, shared with
## the page build; this file only draws and listens.
import std/[dom, jsffi, math, strutils]
from std/unicode import runeLen, runeSubStr
import ../lib/timeline

# ---------------------------------------------------------------- a few browser bindings

type Ctx = JsObject

proc ctx2d(c: Element): Ctx {.importjs: "#.getContext('2d')".}
proc setWidth(c: Element, w: int) {.importjs: "#.width = #".}
proc setHeight(c: Element, h: int) {.importjs: "#.height = #".}
proc fillRect(c: Ctx, x, y, w, h: float) {.importjs: "#.fillRect(@)".}
proc strokeRect(c: Ctx, x, y, w, h: float) {.importjs: "#.strokeRect(@)".}
proc fillText(c: Ctx, s: cstring, x, y: float) {.importjs: "#.fillText(@)".}
proc measure(c: Ctx, s: cstring): float {.importjs: "#.measureText(#).width".}
proc beginPath(c: Ctx) {.importjs: "#.beginPath()".}
proc moveTo(c: Ctx, x, y: float) {.importjs: "#.moveTo(@)".}
proc lineTo(c: Ctx, x, y: float) {.importjs: "#.lineTo(@)".}
proc arc(c: Ctx, x, y, r: float) {.importjs: "#.arc(#, #, #, 0, 2 * Math.PI)".}
proc fill(c: Ctx) {.importjs: "#.fill()".}
proc stroke(c: Ctx) {.importjs: "#.stroke()".}
proc save(c: Ctx) {.importjs: "#.save()".}
proc restore(c: Ctx) {.importjs: "#.restore()".}
proc rect(c: Ctx, x, y, w, h: float) {.importjs: "#.rect(@)".}
proc clip(c: Ctx) {.importjs: "#.clip()".}
proc setTransform(c: Ctx, sx, sy: float) {.importjs: "#.setTransform(#, 0, 0, #, 0, 0)".}
proc `fillStyle=`(c: Ctx, s: cstring) {.importjs: "#.fillStyle = #".}
proc `strokeStyle=`(c: Ctx, s: cstring) {.importjs: "#.strokeStyle = #".}
proc `lineWidth=`(c: Ctx, w: float) {.importjs: "#.lineWidth = #".}
proc `font=`(c: Ctx, s: cstring) {.importjs: "#.font = #".}
proc `globalAlpha=`(c: Ctx, a: float) {.importjs: "#.globalAlpha = #".}
proc dpr(): float {.importjs: "(window.devicePixelRatio || 1)".}
proc nowSecs(): float {.importjs: "(Date.now() / 1000)".}
proc tzOffset(t: float): float {.importjs: "(-new Date(# * 1000).getTimezoneOffset() * 60)".}
proc cssVar(name: cstring): cstring {.importjs: "getComputedStyle(document.body).getPropertyValue(#).trim()".}
proc capture(e: Element, id: JsObject) {.importjs: "#.setPointerCapture(#)".}
proc pointerId(e: Event): JsObject {.importjs: "#.pointerId".}
proc offsetY(e: Event): float {.importjs: "#.offsetY".}
proc offsetX(e: Event): float {.importjs: "#.offsetX".}
proc deltaY(e: Event): float {.importjs: "#.deltaY".}
proc loglinesData(): JsObject {.importjs: "(window.LOGLINES)".}
proc inputValue(e: Element): cstring {.importjs: "#.value".}
proc onResize(cb: proc ()) {.importjs: "window.addEventListener('resize', #)".}
proc requestFrame(cb: proc ()) {.importjs: "requestAnimationFrame(#)".}

# ---------------------------------------------------------------- data

var
  repos: seq[string]
  notes: seq[Entry]        ## every commit, in local time, sorted
  shown: seq[Entry]        ## the ones that pass the search and the toggles
  events: seq[Entry]       ## Pietro's sittings (from his commits)
  bookmarks: seq[Bookmark]
  query = ""
  whoOn = [true, true, true]
  lat = 45.0               ## sun times: 45°N, longitude from your time zone
  tzh = 1.0

proc load =
  let d = loglinesData()
  for r in d["repos"]: repos.add $r.to(cstring)
  let cs = d["c"]
  for i in 0 ..< cs.length.to(int):
    let e = cs[i]
    let t = e[0].to(float)
    notes.add Entry(t: t + tzOffset(t), who: Who(e[2].to(int)), repo: repos[e[1].to(int)],
                    text: $e[3].to(cstring))
  let ts = d["tags"]
  for i in 0 ..< ts.length.to(int):
    let e = ts[i]
    let t = e[0].to(float)
    bookmarks.add Bookmark(t: t + tzOffset(t), repo: repos[e[1].to(int)], name: $e[2].to(cstring))
  var mine: seq[Entry]
  for n in notes:
    if n.who == wPietro: mine.add n
  events = sessions(mine)
  tzh = tzOffset(nowSecs()) / hour

proc refilter =
  shown.setLen 0
  let q = query.toLowerAscii
  for n in notes:
    if not whoOn[n.who.ord]: continue
    if q.len > 0 and q notin n.text.toLowerAscii and q notin n.repo.toLowerAscii: continue
    shown.add n

# ---------------------------------------------------------------- the view

var
  canvas: Element
  g: Ctx
  W, H: float
  centers: array[4, float]
  colours: array[Who, cstring]
  tintColour: array[Tint, cstring]
  ink, muted, line, paper, accent, sessionColour, windowColour: cstring

const frac = [0.40, 0.20, 0.20, 0.20]
const gap = 5.0

proc colX(k: int): (float, float) =
  ## Left edge and width of logline k.
  var x = 0.0
  let usable = W - gap * 3
  for j in 0 ..< k: x += usable * frac[j] + gap
  (x, usable * frac[k])

proc bounds(k: int): (float, float) = (centers[k] - spans[k] / 2, centers[k] + spans[k] / 2)
proc yOf(k: int, t: float): float = (t - bounds(k)[0]) / spans[k] * H
proc tOf(k: int, y: float): float = bounds(k)[0] + y / H * spans[k]

proc fit(k: int) =
  ## Staying in view: after logline k moved, the ones to its right follow just enough to keep
  ## its window inside them (with a margin: hysteresis), and the ones to its left move just
  ## enough to stay inside it.
  for j in k + 1 .. 3:
    let (a, b) = bounds(j - 1)
    let m = spans[j] * 0.06
    let (lo, hi) = bounds(j)
    if a < lo + m: centers[j] -= lo + m - a
    elif b > hi - m: centers[j] += b - (hi - m)
  for j in countdown(k - 1, 0):
    let (a, b) = bounds(j)
    let (lo, hi) = bounds(j + 1)
    if a < lo: centers[j] += lo - a
    elif b > hi: centers[j] -= b - hi

proc tintAt(k: int, t: float): (Tint, Tint) =
  let c = civil(t)
  case k
  of 0: (sunTint(sunElevation(c, lat, tzh * 15, tzh)), tNone)
  of 1: (sunTint(sunElevation(c, lat, tzh * 15, tzh)), weekendTint(c))
  of 2: (weekendTint(c), tNone)
  else: (season(c), tNone)

proc drawTints(k: int, x, w: float) =
  ## Periodic tinting, sampled every 2 px; runs of the same tint are one rectangle (overlapping
  ## translucent strips would show as stripes).
  const step = 2.0
  for layer in 0 .. 1:
    var runStart = 0.0
    var runTint = tNone
    var y = 0.0
    while y <= H:
      let t = if y < H: (let (t1, t2) = tintAt(k, tOf(k, y + step / 2)); (if layer == 0: t1 else: t2))
              else: tNone
      if t != runTint:
        if runTint != tNone:
          g.globalAlpha = (if k == 1 and runTint in {tNight, tGolden}: 0.55 else: 1.0)
          g.fillStyle = tintColour[runTint]
          g.fillRect(x, runStart, w, y - runStart)
        runStart = y
        runTint = t
      y += step
  g.globalAlpha = 1

proc drawMarks(k: int, x, w: float) =
  let (a, b) = bounds(k)
  g.font = cstring("10px " & $cssVar("--mono"))
  for m in marks(k, a, b):
    let y = yOf(k, m.local)
    g.fillStyle = line
    if m.major:
      g.fillRect(x, y, w, 1)
      if m.label.len > 0:
        g.fillStyle = muted
        g.fillText(cstring(m.label), x + 2, y + 11)
    else:
      g.fillRect(x, y, 5, 1)

proc label(s: string, x, y, maxW: float) =
  ## Text cut with an ellipsis to fit maxW.
  if maxW < 12: return
  var t = s
  var n = s.runeLen
  while n > 1 and g.measure(cstring(t)) > maxW:
    n = max(1, n - max(1, n div 8))
    t = s.runeSubStr(0, n) & "…"
  g.fillText(cstring(t), x, y)

proc drawDetailed(x, w: float) =
  let (a, b) = bounds(0)
  if query.len == 0:
    for e in events:
      if e.t + e.dur < a or e.t > b: continue
      let y0 = yOf(0, e.t)
      let y1 = yOf(0, e.t + e.dur)
      g.fillStyle = sessionColour
      g.globalAlpha = 0.85
      g.fillRect(x + 40, y0, 6, max(2.0, y1 - y0))
      g.globalAlpha = 1
  var lastY = -100.0
  g.font = cstring("10.5px " & $cssVar("--font"))
  for i in lowerBound(shown, a) ..< shown.len:
    let n = shown[i]
    if n.t > b: break
    let y = yOf(0, n.t)
    g.fillStyle = colours[n.who]
    g.beginPath()
    g.arc(x + 54, y, 3)
    g.fill()
    if y - lastY >= 12:
      g.fillStyle = ink
      label(n.repo & " · " & n.text, x + 61, y + 3.5, w - 63)
      lastY = y

proc drawCategorical(x, w: float) =
  ## One track each: Pietro's sittings, then commits by Pietro, Claude and friends.
  let (a, b) = bounds(1)
  let left = x + 34
  let tw = (w - 36) / 4
  const step = 2.0
  var y = 0.0
  var i = lowerBound(shown, a)
  while y < H:
    let t0 = tOf(1, y)
    let t1 = tOf(1, y + step)
    if query.len == 0:
      let occ = occupancy(events, t0, t1)
      if occ > 0:
        g.globalAlpha = min(1.0, 0.25 + occ)
        g.fillStyle = sessionColour
        g.fillRect(left, y, tw - 1, step)
    var counts: array[Who, int]
    while i < shown.len and shown[i].t < t1:
      inc counts[shown[i].who]
      inc i
    for who in Who:
      if counts[who] > 0:
        g.globalAlpha = min(1.0, 0.35 + 0.22 * counts[who].float)
        g.fillStyle = colours[who]
        g.fillRect(left + tw * float(1 + who.ord), y, tw - 1, step)
    y += step
  g.globalAlpha = 1
  discard b

proc drawCompact(k: int, x, w: float) =
  ## A vertical histogram: on the left, how much of each slice of time Pietro spent in sittings;
  ## on the right, how many commits (log scale), stacked by who.
  let (a, _) = bounds(k)
  let left = x + 30
  let barW = (w - 32) * 0.45
  let freqX = left + barW + 2
  let freqW = (w - 32) - barW - 2
  let step = if k == 2: 3.0 else: 2.0
  var y = 0.0
  var i = lowerBound(shown, a)
  let maxLog = ln(1.0 + (if k == 2: 30.0 else: 120.0))
  while y < H:
    let t0 = tOf(k, y)
    let t1 = tOf(k, y + step)
    if query.len == 0:
      let occ = occupancy(events, t0, t1)
      if occ > 0:
        g.fillStyle = sessionColour
        g.fillRect(left + barW * (1 - min(1.0, occ * 3)), y, barW * min(1.0, occ * 3), step - 0.5)
    var counts: array[Who, int]
    var total = 0
    while i < shown.len and shown[i].t < t1:
      inc counts[shown[i].who]
      inc total
      inc i
    if total > 0:
      let len = min(1.0, ln(1.0 + total.float) / maxLog) * freqW
      var cx = freqX
      for who in Who:
        let part = len * counts[who].float / total.float
        g.fillStyle = colours[who]
        g.fillRect(cx, y, part, step - 0.5)
        cx += part
    y += step

proc drawBookmarks(k: int, x, w: float) =
  let (a, b) = bounds(k)
  g.font = cstring("600 9.5px " & $cssVar("--font"))
  var lastY = -100.0
  for bm in bookmarks:
    if bm.t < a or bm.t > b: continue
    let y = yOf(k, bm.t)
    g.fillStyle = accent
    g.beginPath()
    g.moveTo(x + w, y - 4)
    g.lineTo(x + w - 7, y)
    g.lineTo(x + w, y + 4)
    g.fill()
    if k == 0 and y - lastY > 11:
      let s = cstring(bm.repo & " " & bm.name)
      g.fillText(s, x + w - 9 - g.measure(s), y + 3)
      lastY = y

proc draw =
  g.setTransform(dpr(), dpr())
  g.fillStyle = paper
  g.fillRect(0, 0, W, H)
  let now = nowSecs() + tzOffset(nowSecs())
  for k in 0 .. 3:
    let (x, w) = colX(k)
    g.save()
    g.beginPath()
    g.rect(x, 0, w, H)
    g.clip()
    g.fillStyle = "#ffffff"
    g.fillRect(x, 0, w, H)
    drawTints(k, x, w)
    drawMarks(k, x, w)
    case k
    of 0: drawDetailed(x, w)
    of 1: drawCategorical(x, w)
    else: drawCompact(k, x, w)
    drawBookmarks(k, x, w)
    if k > 0:   # the window of the logline on the left
      let (a, b) = bounds(k - 1)
      let y0 = yOf(k, a)
      let y1 = yOf(k, b)
      g.fillStyle = windowColour
      g.fillRect(x, y0, w, max(2.0, y1 - y0))
      g.strokeStyle = ink
      g.lineWidth = 1.5
      g.strokeRect(x + 1, y0, w - 2, max(2.0, y1 - y0))
    let (a, b) = bounds(k)
    if now >= a and now <= b:
      g.fillStyle = accent
      g.fillRect(x, yOf(k, now), w, 2)
    g.restore()
    g.strokeStyle = line
    g.lineWidth = 1
    g.strokeRect(x + 0.5, 0.5, w - 1, H - 1)

# ---------------------------------------------------------------- feed and summary

proc esc(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"))

proc updateText =
  let (a, b) = bounds(0)
  var html = ""
  var n = 0
  for i in lowerBound(shown, a) ..< shown.len:
    let e = shown[i]
    if e.t > b: break
    inc n
    if n <= 60:
      html.add "<li class=\"who-" & $e.who & "\"><time>" & hhmm(civil(e.t)) & "</time> <b>" &
               esc(e.repo) & "</b> " & esc(e.text) & "</li>"
  for bm in bookmarks:
    if bm.t >= a and bm.t <= b:
      html.add "<li class=\"bookmark\"><time>" & hhmm(civil(bm.t)) & "</time> <b>" & esc(bm.repo) &
               "</b> released " & esc(bm.name) & "</li>"
  if n > 60: html.add "<li class=\"more\">and " & $(n - 60) & " more</li>"
  if html.len == 0: html = "<li class=\"more\">Nothing on this day. Drag or tap a logline.</li>"
  document.getElementById("ll-feed").innerHTML = cstring(html)
  document.getElementById("ll-day").innerHTML = cstring(dateLabel(civil(centers[0])) & " " &
                                                        $civil(centers[0]).year)
  let (ya, yb) = bounds(3)
  var counts: array[Who, int]
  for i in lowerBound(shown, ya) ..< shown.len:
    if shown[i].t > yb: break
    inc counts[shown[i].who]
  document.getElementById("ll-sum").innerHTML = cstring(
    "In the 512 days on the right: <b class=\"who-pietro\">" & $counts[wPietro] & "</b> by Pietro, " &
    "<b class=\"who-claude\">" & $counts[wClaude] & "</b> by Claude, <b class=\"who-friend\">" &
    $counts[wFriend] & "</b> by friends" & (if query.len > 0: " matching “" & esc(query) & "”" else: "") & ".")

var pending = false
proc redraw =
  if pending: return
  pending = true
  requestFrame(proc () =
    pending = false
    draw()
    updateText())

proc resize =
  let box = document.getElementById("ll-box")
  W = box.getBoundingClientRect().width
  H = 520
  canvas.setWidth(int(W * dpr()))
  canvas.setHeight(int(H * dpr()))
  canvas.style.height = cstring($H & "px")
  canvas.style.width = cstring($W & "px")
  redraw()

proc colAt(x: float): int =
  for k in 0 .. 3:
    let (cx, w) = colX(k)
    if x >= cx and x <= cx + w + gap: return k
  3

proc jumpTo(local: float) =
  ## Centre every logline on a time (the day logline on the snapped instant).
  for k in 0 .. 3: centers[k] = local
  fit(0)
  redraw()

# ---------------------------------------------------------------- input

var
  dragK = -1
  startY, startCenter: float
  moved = false

proc onDown(e: Event) =
  dragK = colAt(e.offsetX)
  startY = e.offsetY
  startCenter = centers[dragK]
  moved = false
  canvas.capture(e.pointerId)

proc onMove(e: Event) =
  if dragK < 0: return
  let dy = e.offsetY - startY
  if abs(dy) > 6: moved = true
  if moved:
    centers[dragK] = startCenter - dy / H * spans[dragK]
    fit(dragK)
    redraw()

proc onUp(e: Event) =
  if dragK < 0: return
  if not moved and dragK > 0:
    # a tap: the loglines on the left jump there, snapped to this logline's precision
    let t = snap(dragK, tOf(dragK, e.offsetY))
    for j in 0 ..< dragK: centers[j] = t
    fit(dragK - 1)
    fit(0)
    redraw()
  dragK = -1

proc onWheel(e: Event) =
  let k = colAt(e.offsetX)
  centers[k] += e.deltaY / H * spans[k] * 0.5
  fit(k)
  redraw()
  e.preventDefault()

proc main =
  canvas = document.getElementById("ll-canvas")
  if canvas == nil: return
  g = canvas.ctx2d
  load()
  refilter()
  colours = [cssVar("--c-pietro"), cssVar("--c-claude"), cssVar("--c-friend")]
  tintColour = [cstring"", cssVar("--t-night"), cssVar("--t-golden"), cssVar("--t-weekend"),
                cssVar("--t-winter"), cssVar("--t-spring"), cssVar("--t-summer"), cssVar("--t-autumn")]
  ink = cssVar("--ink"); muted = cssVar("--muted"); line = cssVar("--line"); paper = cssVar("--bg")
  accent = cssVar("--accent"); sessionColour = cssVar("--c-session"); windowColour = cssVar("--window")
  let last = notes[^1].t
  jumpTo(snap(0, last))
  canvas.addEventListener("pointerdown", onDown)
  canvas.addEventListener("pointermove", onMove)
  canvas.addEventListener("pointerup", onUp)
  canvas.addEventListener("pointercancel", proc (e: Event) = dragK = -1)
  canvas.addEventListener("wheel", onWheel, AddEventListenerOptions(passive: false))
  document.getElementById("ll-search").addEventListener("input", proc (e: Event) =
    query = $document.getElementById("ll-search").inputValue
    refilter()
    redraw())
  for who in Who:
    let w = who
    document.getElementById(cstring("ll-who-" & $w)).addEventListener("click", proc (e: Event) =
      whoOn[w.ord] = not whoOn[w.ord]
      document.getElementById(cstring("ll-who-" & $w)).classList.toggle("off")
      refilter()
      redraw())
  for (id, t) in [("ll-latest", last), ("ll-now", nowSecs() + tzOffset(nowSecs()))]:
    let at = t
    document.getElementById(cstring(id)).addEventListener("click", proc (e: Event) = jumpTo(snap(0, at)))
  onResize(resize)
  resize()

main()
