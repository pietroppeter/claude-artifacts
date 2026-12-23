## The colour sudoku app: a wooden board to play on, a setup checker, and the camera reader.
## Nim compiled to JavaScript (`nim js`) when the page is built, and inlined in the page.
## The rules, the solver and the hints are colorsudoku.nim; the photo reader is vision.nim.
import std/[dom, jsffi, strutils, random, math]
import colorsudoku, vision, neural, lab, modelRaw, modelWb, drag, digits, modelDigits

# --- a few browser calls -----------------------------------------------------------------

proc ctx2d(c: Element): JsObject {.importjs: "#.getContext('2d', {willReadFrequently: true})".}
proc newImage(): JsObject {.importjs: "new Image()".}
proc createObjectURL(f: JsObject): cstring {.importjs: "URL.createObjectURL(#)".}
proc byteAt(d: JsObject; i: int): int {.importjs: "#[#]".}
proc filesOf(e: Element): JsObject {.importjs: "#.files".}
proc len(o: JsObject): int {.importjs: "#.length".}
proc at(o: JsObject; i: int): JsObject {.importjs: "#[#]".}
proc getUserMedia(): JsObject {.importjs: "navigator.mediaDevices.getUserMedia({video: {facingMode: 'environment', width: {ideal: 1280}}, audio: false})".}
proc hasCamera(): bool {.importjs: "!!(navigator.mediaDevices && navigator.mediaDevices.getUserMedia)".}
proc then(p: JsObject; ok: proc (x: JsObject); bad: proc (x: JsObject)) {.importjs: "#.then(#, #)".}
proc stopTracks(s: JsObject) {.importjs: "#.getTracks().forEach(t => t.stop())".}
proc setSrcObject(v: Element; s: JsObject) {.importjs: "#.srcObject = #".}
proc play(v: Element) {.importjs: "#.play()".}
proc videoW(v: Element): int {.importjs: "#.videoWidth".}
proc videoH(v: Element): int {.importjs: "#.videoHeight".}
proc rectOf(e: Element): JsObject {.importjs: "#.getBoundingClientRect()".}
proc restartAnim(e: Element) {.importjs: "(void #.offsetWidth)".}
proc setPointerCapture(e: Element; id: int) {.importjs: "#.setPointerCapture(#)".}
proc closestEl(e: JsObject; sel: cstring): Element {.importjs: "#.closest(#)".}
proc nowMs(): float {.importjs: "performance.now(@)".}
proc hashStr(): cstring {.importjs: "(location.hash)@".}
proc setHash(s: cstring) {.importjs: "history.replaceState(null, '', #)".}
proc pageUrl(): cstring {.importjs: "(location.href.split(String.fromCharCode(35))[0])@".}
proc copyText(s: cstring) {.importjs: "(navigator.clipboard && navigator.clipboard.writeText(#))".}

proc el(id: string): Element = document.getElementById(cstring(id))
proc `html=`(e: Element; s: string) = e.innerHTML = cstring(s)
proc on(e: Element; ev: string; f: proc (ev: Event)) = e.addEventListener(cstring(ev), f)
proc later(ms: int; f: proc ()) = discard setTimeout(f, ms)
proc cls(e: Element; c: string; on: bool) =
  if on: e.classList.add(cstring(c)) else: e.classList.remove(cstring(c))

# --- state ---------------------------------------------------------------------------------

type Mode = enum mPlay, mSetup

const photoPuzzle* = ".1...23.......4......5.6.47.42..8.7..9..5..2885....43.6...8..5.....4....52839...."

var
  givens, cur, solution: Grid
  hasSolution = false
  history: seq[(int, int)]
  brush = 1
  mode = mPlay
  showSymbols = false
  showMarks = false
  hintCell = -1
  hintColor = 0
  hintUnit: seq[int]
  wrongCells: seq[int]
  busy = false            ## an animation is running
  animToken = 0
  rng = initRand(int(nowMs() * 1000) mod 1_000_000 + 1)

var
  hintLevel = 0            ## 0 none, 1 where to look, 2 which reasoning, 3 the move
  hintStep: Step
  hintReasons: seq[Elim]
  elimCells: seq[int]

proc cssVar(name: cstring): cstring {.importjs: "getComputedStyle(document.documentElement).getPropertyValue(#).trim()".}
proc pegCss(c: int): string = (if c == 0: "transparent" else: $cssVar(cstring("--c" & $c)))

proc holeEl(i: int): Element = el("h" & $i)

proc setMsg(s: string) = el("sd-msg").html = s

proc dot(c: int): string =
  if c == 0: "<span class=\"cdot c0\"></span>" else: "<span class=\"cdot c" & $c & "\"></span>"

proc colorWord(c: int): string = dot(c) & "<b>" & colorName(c) & "</b>"

proc unitCellsOf(name: string): seq[int] =
  ## "riga 3" -> its cells
  let parts = name.split(' ')
  if parts.len != 2: return
  let n = parseInt(parts[1]) - 1
  let kind = case parts[0]
    of "riga": 0
    of "colonna": 1
    else: 2
  unitCells(kind, n)

proc recompute() =
  hasSolution = solve(givens, solution)

# --- rendering -----------------------------------------------------------------------------

proc pegHtml(c: int): string =
  if c == 0: "" else: "<span class=\"peg c" & $c & "\"><i>" & $c & "</i></span>"

proc marksHtml(g: Grid; i: int): string =
  let m = candidates(g, i)
  result = "<span class=\"marks\">"
  for c in 1..9:
    result.add(if m.has(c): "<span class=\"c" & $c & "\"></span>" else: "<span></span>")
  result.add "</span>"

proc renderCell(i: int; pop = false) =
  let e = holeEl(i)
  let v = cur[i]
  let given = givens[i] != 0
  var inner = pegHtml(v)
  if v == 0 and showMarks and mode == mPlay: inner = marksHtml(cur, i)
  e.html = inner
  e.cls("given", given)
  e.cls("hinted", i == hintCell)
  e.cls("inunit", i in hintUnit)
  e.cls("wrong", i in wrongCells)
  if pop and v != 0:
    let p = e.firstChild.Element
    if p != nil:
      p.classList.add("pop")

proc renderConflicts() =
  let cs = conflicts(cur)
  for i in 0..80:
    holeEl(i).cls("conflict", i in cs)

proc status() =
  let n = cur.filled
  if mode == mSetup:
    let sols = twoSolutions(givens)
    var s = $givens.filled & " pioli di partenza · "
    if conflicts(givens).len > 0:
      s.add "<b class=\"bad\">due pioli dello stesso colore si vedono</b> (lampeggiano)"
    elif sols.len == 0:
      s.add "<b class=\"bad\">così non si può finire</b>: nessuna soluzione"
    elif sols.len == 2:
      var diff = 0
      for i in 0..80:
        if sols[0][i] != sols[1][i]: inc diff
      s.add "<b class=\"warn\">più di una soluzione</b>: aggiungi un piolo (le caselle ballerine sono " & $diff & ")"
    else:
      s.add "<b class=\"good\">una sola soluzione ✓</b> · difficoltà " & $difficulty(givens)
    el("sd-status").html = s
  else:
    var s = $n & " / 81"
    if conflicts(cur).len > 0: s.add " · <b class=\"bad\">c'è un doppione</b>"
    elif not hasSolution: s.add " · <b class=\"bad\">questa partenza non ha soluzione</b>"
    el("sd-status").html = s

proc render() =
  for i in 0..80: renderCell(i)
  renderConflicts()
  status()
  for c in 0..9:
    el("b" & $c).cls("on", c == brush)
  el("sd-app").cls("symbols", showSymbols)
  el("sd-app").cls("setup", mode == mSetup)
  el("t-play").setAttribute("aria-pressed", cstring($(mode == mPlay)))
  el("t-setup").setAttribute("aria-pressed", cstring($(mode == mSetup)))
  el("o-sym").setAttribute("aria-pressed", cstring($showSymbols))
  el("o-marks").setAttribute("aria-pressed", cstring($showMarks))

proc clearHint() =
  hintCell = -1; hintUnit = @[]; wrongCells = @[]

proc saveHash() =
  var h = "#g=" & $givens
  if mode == mPlay and cur != givens: h.add "&c=" & $cur
  setHash(cstring(h))

# --- celebrations --------------------------------------------------------------------------

proc confetti() =
  let host = el("sd-fx")
  var s = ""
  for k in 0..59:
    let c = 1 + k mod 9
    let x = rng.rand(100.0)
    let d = rng.rand(0.6)
    let r = rng.rand(720) - 360
    let dx = rng.rand(60.0) - 30
    s.add "<span class=\"confetto c" & $c & "\" style=\"left:" & formatFloat(x, ffDecimal, 1) &
      "%;animation-delay:" & formatFloat(d, ffDecimal, 2) & "s;--r:" & $r & "deg;--dx:" &
      formatFloat(dx, ffDecimal, 0) & "px\"></span>"
  host.html = s
  later(3200, proc () = host.html = "")

proc wave() =
  for i in 0..80:
    let p = holeEl(i).firstChild
    if p != nil:
      let pe = p.Element
      pe.classList.remove("pop")
      pe.style.setProperty("animation-delay", cstring($((row(i) + col(i)) * 55) & "ms"))
      pe.classList.add("wave")

proc checkWin() =
  if cur.filled == 81 and conflicts(cur).len == 0:
    wave()
    confetti()
    setMsg "🎉 <b>Fatto!</b> Ogni riga, colonna e quadrato ha tutti e nove i colori."

# --- playing -------------------------------------------------------------------------------

proc resetHint()
proc place(i, c: int) =
  history.add (i, cur[i])
  cur[i] = c
  clearHint()
  resetHint()
  renderCell(i, pop = true)
  if showMarks:
    for j in peers(i): renderCell(j)
  renderConflicts()
  status()
  saveHash()
  let cs = conflicts(cur)
  if i in cs:
    holeEl(i).classList.add("shake")
    later(450, proc () = holeEl(i).classList.remove("shake"))
    setMsg dot(c) & " Questo colore c'è già nella stessa riga, colonna o quadrato (lampeggia)."
  elif c != 0:
    setMsg ""
  checkWin()

var suppressTap = false
proc tapHole(i: int) =
  if busy or suppressTap: return
  if mode == mSetup:
    givens[i] = (if givens[i] == brush: 0 else: brush)
    cur = givens
    history = @[]
    recompute()
    clearHint()
    renderCell(i, pop = true)
    renderConflicts()
    status()
    saveHash()
    return
  if givens[i] != 0:
    setMsg "Questo piolo è della partenza: non si sposta."
    return
  if hintCell == i and hintColor != 0 and brush == hintColor:
    place(i, hintColor); return
  if hintLevel > 0: resetHint()
  let c = if cur[i] == brush: 0 else: brush
  place(i, c)

proc undo() =
  if busy or history.len == 0: return
  let (i, old) = history.pop
  cur[i] = old
  clearHint()
  render()
  saveHash()

proc check() =
  if busy: return
  clearHint()
  if not hasSolution:
    setMsg "Questa partenza non ha una soluzione: controllala in <b>Prepara</b>."; return
  for i in 0..80:
    if cur[i] != 0 and cur[i] != solution[i]: wrongCells.add i
  render()
  for i in wrongCells: holeEl(i).classList.add("shake")
  if wrongCells.len == 0:
    let left = 81 - cur.filled
    if left == 0: checkWin()
    else: setMsg "✓ Tutto giusto finora! Mancano " & $left & " pioli."
  else:
    setMsg $wrongCells.len & (if wrongCells.len == 1: " piolo non va bene" else: " pioli non vanno bene") &
      " (cerchiati). Toglili con la gomma, o premi ↶."

proc explainStep(s: Step; reasons: seq[Elim]): string =
  if reasons.len > 0:
    result = "<span class=\"why\">Prima un ragionamento: "
    for k, e in reasons:
      if k > 0: result.add "; poi "
      result.add e.why
    result.add ".</span> "
  case s.kind
  of skNakedSingle:
    result.add "In questa casella può andare solo il " & colorWord(s.color) &
      ": la sua riga, la sua colonna e il suo quadrato hanno già tutti gli altri colori."
  of skHiddenSingle:
    result.add "Nella <b>" & s.unit & "</b> il " & colorWord(s.color) & " può andare solo qui."
  else: discard

proc dots(level: int): string =
  ## ●●○ : how much the hint has given away
  result = "<span class=\"lvl\">"
  for k in 1..3: result.add(if k <= level: "●" else: "○")
  result.add "</span> "

proc hintButton() =
  el("a-hint").html = (case hintLevel
    of 0: "💡 Aiuto"
    of 1: "💡 Ancora"
    of 2: "💡 Mostra"
    else: "💡 Mettilo")

proc resetHint() =
  hintLevel = 0
  hintColor = 0
  elimCells = @[]
  hintButton()

proc boxOf(i: int): seq[int] = unitCells(2, box(i))

proc hint() =
  ## A hint in steps: first where to look, then what kind of reasoning, then the move, and
  ## only at the fourth press the peg goes in. Every step gives away a little more.
  if busy: return
  if hintLevel == 3:
    let (i, c) = (hintStep.cell, hintStep.color)
    brush = c
    resetHint()
    place(i, c)
    render()
    return
  if hintLevel == 0:
    clearHint()
    elimCells = @[]
    if not hasSolution:
      setMsg "Questa partenza non ha soluzione: guardala in <b>Prepara</b>."; return
    for i in 0..80:
      if cur[i] != 0 and cur[i] != solution[i]: wrongCells.add i
    if wrongCells.len > 0:
      render()
      setMsg "Prima di tutto: " & (if wrongCells.len == 1: "c'è un piolo che non va" else: "ci sono " & $wrongCells.len & " pioli che non vanno") & " (cerchiati)."
      return
    if not nextLogicalStep(cur, hintStep, hintReasons):
      # no simple reasoning left: straight to the move, from the solution
      for i in 0..80:
        if cur[i] == 0:
          hintStep = Step(cell: i, color: solution[i], kind: skGuess); break
      hintReasons = @[]
      hintLevel = 2
  inc hintLevel
  let s = hintStep
  hintCell = -1
  hintUnit = @[]
  case hintLevel
  of 1:
    # where to look: the square (a naked single) or the line/square (a hidden single)
    if s.kind == skHiddenSingle:
      hintUnit = unitCellsOf(s.unit)
      setMsg dots(1) & "Guarda la <b>" & s.unit & "</b>: c'è un colore che lì può andare in un posto solo."
    else:
      hintUnit = boxOf(s.cell)
      setMsg dots(1) & "Guarda il <b>" & unitName(2, box(s.cell)) & "</b>: c'è un foro dove può andare un colore solo."
    if hintReasons.len > 0:
      setMsg $el("sd-msg").innerHTML & " <span class=\"why\">Non si vede subito: serve prima un ragionamento in più.</span>"
  of 2:
    # which reasoning: the eliminations first, then the kind of move (the colour, not the hole)
    var t = dots(2)
    if hintReasons.len > 0:
      for e in hintReasons:
        for j in e.cells:
          if j notin elimCells: elimCells.add j
      t.add "<span class=\"why\">Ragionamento: " & hintReasons[0].why & ". (Le caselle col trattino non possono avere il " &
        colorWord(hintReasons[0].color) & ".)</span> "
    case s.kind
    of skHiddenSingle:
      hintUnit = unitCellsOf(s.unit)
      t.add "Nella <b>" & s.unit & "</b> manca il " & colorWord(s.color) & ": per ogni foro vuoto chiediti se lo vede già nella sua colonna, riga o quadrato."
    of skNakedSingle:
      hintUnit = boxOf(s.cell)
      t.add "Nel " & unitName(2, box(s.cell)) & " c'è un foro che vede già <b>otto colori</b> diversi, tra la sua riga, la sua colonna e il quadrato: trova quale colore gli manca."
    else:
      t.add "Qui non basta un ragionamento semplice: ti mostro direttamente un colore."
    setMsg t
  else:
    hintCell = s.cell; hintColor = s.color
    hintUnit = if s.kind == skHiddenSingle: unitCellsOf(s.unit) else: peers(s.cell)
    setMsg dots(3) & explainStep(s, hintReasons) & " <span class=\"tip\">Premi ancora 💡 per metterlo.</span>"
  render()
  for j in elimCells: holeEl(j).classList.add("elim")
  hintButton()

proc stopAnim() =
  inc animToken
  busy = false
  el("a-solve").html = "▶ Risolvi"

proc solveAnimated(computer: bool) =
  if busy:
    stopAnim(); render(); return
  if not hasSolution:
    setMsg "Questa partenza non ha soluzione."; return
  clearHint()
  # take away the wrong pegs first
  for i in 0..80:
    if cur[i] != 0 and cur[i] != solution[i]: cur[i] = 0
  var steps: seq[Step]
  if computer:
    cur = givens
    steps = backtrackTrace(givens)
  else:
    var g = cur
    var s: Step
    var reasons: seq[Elim]
    while nextLogicalStep(g, s, reasons):
      steps.add s
      g[s.cell] = s.color
    for i in 0..80:                 # whatever logic cannot reach (none for a good puzzle)
      if g[i] == 0:
        steps.add Step(cell: i, color: solution[i], kind: skGuess); g[i] = solution[i]
  render()
  busy = true
  el("a-solve").html = "■ Ferma"
  inc animToken
  let token = animToken
  let delay = if computer: 28 else: 260
  var k = 0
  var guesses, undos = 0
  proc tick() =
    if token != animToken: return
    if k >= steps.len:
      busy = false
      el("a-solve").html = "▶ Risolvi"
      clearHint(); render()
      checkWin()
      if computer:
        setMsg "🤖 Il computer ha provato " & $guesses & " volte a indovinare e ha dovuto tornare indietro " & $undos &
          " volte: " & $steps.len & " mosse in tutto. Una persona ragiona, il computer prova."
      saveHash()
      return
    let s = steps[k]
    inc k
    cur[s.cell] = s.color
    if s.kind == skGuess: inc guesses
    if s.kind == skUndo: inc undos
    hintCell = s.cell
    hintUnit = if s.kind == skHiddenSingle: unitCellsOf(s.unit) elif s.kind == skNakedSingle and not computer: peers(s.cell) else: @[]
    for i in 0..80: renderCell(i)
    renderCell(s.cell, pop = s.color != 0)
    if s.kind == skUndo: holeEl(s.cell).classList.add("undo")
    else: holeEl(s.cell).classList.remove("undo")
    if not computer:
      setMsg $k & "/" & $steps.len & " · " & (case s.kind
        of skHiddenSingle: "nella " & s.unit & " il " & colorWord(s.color) & " può andare solo qui"
        of skNakedSingle: "qui può andare solo il " & colorWord(s.color)
        else: "")
    else:
      setMsg "🤖 " & $k & "/" & $steps.len & " · tentativi " & $guesses & " · passi indietro " & $undos
    status()
    later(delay, tick)
  tick()

proc restart() =
  stopAnim()
  cur = givens
  history = @[]
  clearHint()
  setMsg ""
  render()
  saveHash()

proc loadGivens(g: Grid; msg = "") =
  stopAnim()
  givens = g
  cur = g
  history = @[]
  clearHint()
  recompute()
  render()
  saveHash()
  setMsg msg

proc shuffleColors(g: Grid): Grid =
  var p = [1, 2, 3, 4, 5, 6, 7, 8, 9]
  rng.shuffle(p)
  var perm: array[10, int]
  for k in 1..9: perm[k] = p[k - 1]
  permuteColors(g, perm)

proc newRandom() =
  let clues = parseInt($el("g-clues").value)
  setMsg "Preparo…"
  later(30, proc () =
    let g = generate(rng, clues)
    mode = mPlay
    loadGivens(g, "Nuova scheda: " & $g.filled & " pioli, difficoltà " & $difficulty(g) & ". Mettila sulla tavola e gioca!"))

proc importText() =
  let t = $el("g-text").value
  var digits = ""
  for ch in t:
    if ch in {'0'..'9', '.'}: digits.add ch
  if digits.len != 81:
    setMsg "Mi servono 81 cifre (0 o . per i buchi), ne ho trovate " & $digits.len & "."; return
  var g = parseGrid(digits)
  if el("g-shuffle").checked: g = shuffleColors(g)
  mode = mSetup
  loadGivens(g, "Sudoku importato. Controlla qui sopra se ha una sola soluzione, poi vai su <b>Gioca</b>.")

proc shareLink() =
  saveHash()
  let url = $pageUrl() & "#g=" & $givens & (if cur != givens: "&c=" & $cur else: "")
  copyText(cstring(url))
  el("g-text").value = cstring($givens)
  setMsg "Codice della scheda (81 cifre, 0 = buco) qui sotto; link copiato se il browser lo permette."

# --- dragging pegs, declaratively (lib/drag.nim) -------------------------------------------

type DragState = object
  grid: Grid
  at: int          ## where the grabbed peg is: a hole, or -1 = not on the board

var
  dragOn = false
  dragStarted = false
  dragStart: Vec
  dragColor = 0
  dragFrom = -1    ## the hole it was taken from, -1 = from the palette
  dragPicker: Picker[DragState]
  dragChoice: Choice[DragState]
  dragFloat: Element
  centres: array[81, Vec]
  homeAt: Vec

proc centreOf(e: Element): Vec =
  let r = e.rectOf
  vec(r.left.to(float) + r.width.to(float) / 2, r.top.to(float) + r.height.to(float) / 2)

proc renderDrag(s: DragState): seq[Item] =
  ## The view as a function of the model: the grabbed peg sits on its hole, or at home.
  @[Item(key: "peg", pos: (if s.at >= 0: centres[s.at] else: homeAt))]

proc dragSpec(): Behavior[DragState] =
  ## The whole interaction: the peg can go into any empty hole that is not a starting peg
  ## (or stay where it was); far from every hole it goes home: back to the palette, or into
  ## the eraser when it came from the board.
  var base = cur
  if dragFrom >= 0: base[dragFrom] = 0
  var states: seq[DragState]
  for j in 0..80:
    if givens[j] == 0 and (base[j] == 0):
      var g = base
      g[j] = dragColor
      states.add DragState(grid: g, at: j)
  let cell = norm(centres[1] - centres[0])
  closest(states).within(cell * 0.8).orElse(DragState(grid: base, at: -1))

proc markTargets(base: Grid) =
  for i in 0..80:
    let e = holeEl(i)
    e.classList.remove("t-ok"); e.classList.remove("t-no"); e.classList.remove("t-snap")
  if not dragStarted: return
  for j in 0..80:
    if givens[j] == 0 and base[j] == 0:
      holeEl(j).classList.add(if candidates(base, j).has(dragColor): "t-ok" else: "t-no")
  if dragChoice.ok and dragChoice.state.at >= 0:
    holeEl(dragChoice.state.at).classList.add("t-snap")

proc dragBase(): Grid =
  result = cur
  if dragFrom >= 0: result[dragFrom] = 0

proc dragMove(p: Vec) =
  dragChoice = dragPicker.pick(p)
  dragFloat.style.left = cstring($p.x & "px")
  dragFloat.style.top = cstring($p.y & "px")
  markTargets(dragBase())

proc dragBegin() =
  dragStarted = true
  for i in 0..80: centres[i] = centreOf(holeEl(i))
  homeAt = centreOf(el(if dragFrom >= 0: "b0" else: "b" & $dragColor))
  dragPicker = dragSpec()(renderDrag, "peg")
  dragFloat = document.createElement("span")
  dragFloat.className = cstring("peg floating c" & $dragColor)
  document.body.appendChild(dragFloat)
  if dragFrom >= 0: holeEl(dragFrom).classList.add("lifted")
  el("sd-app").classList.add("dragging")

proc dragEnd(commit: bool) =
  if dragStarted:
    if dragFloat != nil: dragFloat.remove()
    el("sd-app").classList.remove("dragging")
    if dragFrom >= 0: holeEl(dragFrom).classList.remove("lifted")
    dragStarted = false
    markTargets(cur)
    suppressTap = true
    later(50, proc () = suppressTap = false)
    if commit:
      let s = dragChoice.state
      if dragFrom >= 0 and s.at != dragFrom:
        if s.at >= 0: place(s.at, dragColor)
        place(dragFrom, 0)
        if s.at < 0: setMsg "Piolo tolto."
      elif dragFrom < 0 and s.at >= 0:
        place(s.at, dragColor)
  dragOn = false

proc setupDrag() =
  proc down(ev: Event) =
    if busy or mode != mPlay and mode != mSetup: return
    let t = ev.target.toJs
    let pick = t.closestEl(".pick")
    let hole = t.closestEl(".hole")
    dragFrom = -1
    dragColor = 0
    if pick != nil:
      let c = parseInt(($pick.id)[1..^1])
      if c == 0: return
      dragColor = c
    elif hole != nil:
      let i = parseInt(($hole.id)[1..^1])
      if cur[i] == 0 or (mode == mPlay and givens[i] != 0): return
      dragFrom = i
      dragColor = cur[i]
    else: return
    if mode == mSetup: return        # in Prepara pegs are set by tapping
    dragOn = true
    dragStart = vec(ev.toJs.clientX.to(float), ev.toJs.clientY.to(float))
  proc move(ev: Event) =
    if not dragOn: return
    let p = vec(ev.toJs.clientX.to(float), ev.toJs.clientY.to(float))
    if not dragStarted:
      if norm(p - dragStart) < 8: return
      dragBegin()
    ev.preventDefault()
    dragMove(p)
  proc up(ev: Event) =
    if dragOn: dragEnd(commit = true)
  proc cancel(ev: Event) =
    if dragOn: dragEnd(commit = false)
  let app = el("sd-app")
  app.on("pointerdown", down)
  document.addEventListener("pointermove", move)
  document.addEventListener("pointerup", up)
  document.addEventListener("pointercancel", cancel)

# --- the camera reader ---------------------------------------------------------------------

var
  photo: Img
  photoReady = false
  holes: Quad
  reading: Reading
  reader = rClassic
  grids: array[Reader, array[81, int]]
  dragCorner = -1
  srcCanvas: Element     ## offscreen, the photo at working size
  stream: JsObject
  live = false

const maxSide = 720

proc camCanvas(): Element = el("cam-c")

proc grabPixels(source: JsObject; w, h: int) =
  ## Draw source (an image or a video frame) into the working canvas and read its pixels.
  let s = min(1.0, maxSide / float(max(w, h)))
  let (cw, ch) = (max(1, int(float(w) * s)), max(1, int(float(h) * s)))
  srcCanvas.setAttribute("width", cstring($cw))
  srcCanvas.setAttribute("height", cstring($ch))
  let c = ctx2d(srcCanvas)
  discard c.drawImage(source, 0, 0, cw, ch)
  let d = c.getImageData(0, 0, cw, ch).data
  photo.w = cw; photo.h = ch
  if photo.data.len != cw * ch * 4: photo.data = newSeq[uint8](cw * ch * 4)
  for k in 0..<cw * ch * 4: photo.data[k] = uint8(byteAt(d, k))
  photoReady = true

proc readNow(all = true) =
  ## The chosen reader, and (when not dragging) the others too, to compare.
  for r in Reader:
    if all or r == reader:
      grids[r] = read(r, photo, holes)
  reading.grid = grids[reader]

proc drawCrops() =
  ## The 81 crops of 16×16 pixels the networks look at, as they get them.
  let cv = el("cam-crops")
  if cv == nil: return
  let gain = if reader == rNetWb: boardGain(photo, holes) else: [1.0, 1.0, 1.0]
  let n = 9 * (P + 1)
  cv.setAttribute("width", cstring($n))
  cv.setAttribute("height", cstring($n))
  let c = ctx2d(cv)
  let id = c.createImageData(n, n)
  let d = id.data
  for i in 0..80:
    let cr = cropAt(photo, holes, i div 9, i mod 9, gain = gain)
    let (ox, oy) = ((i mod 9) * (P + 1), (i div 9) * (P + 1))
    for y in 0..<P:
      for x in 0..<P:
        let k = ((oy + y) * n + ox + x) * 4
        d[k] = int(cr[y * P + x] * 255).toJs
        d[k + 1] = int(cr[P * P + y * P + x] * 255).toJs
        d[k + 2] = int(cr[2 * P * P + y * P + x] * 255).toJs
        d[k + 3] = 255.toJs
  discard c.putImageData(id, 0, 0)

proc drawCam() =
  let cv = camCanvas()
  cv.setAttribute("width", cstring($photo.w))
  cv.setAttribute("height", cstring($photo.h))
  let c = ctx2d(cv)
  discard c.drawImage(srcCanvas.toJs, 0, 0)
  let m = squareToQuad(holes)
  let cell = hypot(holes[1].x - holes[0].x, holes[1].y - holes[0].y) / 8
  # grid lines
  c.strokeStyle = "rgba(255,255,255,.55)".cstring
  c.lineWidth = max(1.0, cell / 30)
  for k in [-0.5, 2.5, 5.5, 8.5]:
    let a = m.apply(k / 8, -0.5 / 8)
    let b = m.apply(k / 8, 8.5 / 8)
    let a2 = m.apply(-0.5 / 8, k / 8)
    let b2 = m.apply(8.5 / 8, k / 8)
    discard c.beginPath()
    discard c.moveTo(a.x, a.y); discard c.lineTo(b.x, b.y)
    discard c.moveTo(a2.x, a2.y); discard c.lineTo(b2.x, b2.y)
    discard c.stroke()
  # what was read in each hole
  for i in 0..80:
    let p = m.apply(col(i) / 8, row(i) / 8)
    discard c.beginPath()
    discard c.arc(p.x, p.y, cell * 0.2, 0, 2 * PI)
    if reading.grid[i] == 0:
      c.strokeStyle = "rgba(255,255,255,.8)".cstring
      c.lineWidth = max(1.0, cell / 25)
      discard c.stroke()
    else:
      let q = pegRgb[reading.grid[i]]
      c.fillStyle = cstring("rgb(" & $int(q.r) & "," & $int(q.g) & "," & $int(q.b) & ")")
      discard c.fill()
      c.strokeStyle = "#fff".cstring
      c.lineWidth = max(1.5, cell / 14)
      discard c.stroke()
  # corner handles
  for k in 0..3:
    discard c.beginPath()
    discard c.arc(holes[k].x, holes[k].y, max(9.0, cell * 0.42), 0, 2 * PI)
    c.strokeStyle = (if k == dragCorner: "#ff3d7f" else: "#1b6fff").cstring
    c.lineWidth = max(2.5, cell / 9)
    discard c.stroke()

proc camReport() =
  var g: Grid
  for i in 0..80: g[i] = reading.grid[i]
  var s = "<b>" & $g.filled & "</b> pioli letti. "
  let cs = conflicts(g)
  if g.filled == 81 and cs.len == 0:
    s.add "<b class=\"good\">La tavola è completa e giusta! 🎉</b>"
  elif cs.len > 0:
    s.add "<b class=\"bad\">" & $cs.len & " pioli si vedono con lo stesso colore</b>: o la foto è letta male, o sulla tavola c'è un errore."
  else:
    let n = countSolutions(g)
    if n == 0: s.add "<b class=\"bad\">Così non si arriva in fondo</b> (nessuna soluzione)."
    elif n == 1: s.add "<b class=\"good\">Una sola soluzione ✓</b> difficoltà " & $difficulty(g) & "."
    else: s.add "<b class=\"warn\">Più di una soluzione</b>: mancano pioli, o qualcuno non è stato visto."
  block:
    var agree = 0
    for i in 0..80:
      var same = true
      for r in Reader:
        if grids[r][i] != grids[rClassic][i]: same = false
      if same: inc agree
    s.add "<br><small>I quattro lettori sono d'accordo su <b>" & $agree & "</b> fori su 81.</small>"
  el("cam-out").html = s
  var mini = ""
  for i in 0..80: mini.add "<span class=\"mini c" & $g[i] & "\"></span>"
  el("cam-mini").html = mini

proc camRefresh() =
  readNow()
  drawCam()
  camReport()
  drawCrops()

proc camFromImage(img: JsObject) =
  grabPixels(img, img.naturalWidth.to(int), img.naturalHeight.to(int))
  holes = insetQuad(findBoard(photo))
  el("cam-box").cls("ready", true)
  camRefresh()

proc loadImageUrl(url: cstring) =
  let img = newImage()
  img.onload = proc () = camFromImage(img)
  img.src = url

proc stopLive() =
  if live:
    live = false
    stream.stopTracks()
    el("cam-live").html = "📹 Dal vivo"

proc liveLoop() =
  if not live: return
  let v = el("cam-v")
  if v.videoW > 0:
    grabPixels(v.toJs, v.videoW, v.videoH)
    holes = insetQuad(findBoard(photo))
    el("cam-box").cls("ready", true)
    camRefresh()
  later(350, liveLoop)

proc startLive() =
  if live:
    stopLive(); return
  if not hasCamera():
    el("cam-out").html = "Questo browser non mi dà la fotocamera dal vivo: usa <b>📷 Scatta</b>."; return
  getUserMedia().then(proc (s: JsObject) =
    stream = s
    let v = el("cam-v")
    v.setSrcObject(s)
    v.play()
    live = true
    el("cam-live").html = "⏸ Ferma qui"
    liveLoop(),
  proc (e: JsObject) =
    el("cam-out").html = "Niente fotocamera dal vivo qui (permesso negato o pagina in un riquadro): usa <b>📷 Scatta</b>, che apre la fotocamera del telefono.")

proc canvasPoint(ev: Event): Pt =
  let r = camCanvas().rectOf
  let sx = float(photo.w) / r.width.to(float)
  let x = (ev.toJs.clientX.to(float) - r.left.to(float)) * sx
  let y = (ev.toJs.clientY.to(float) - r.top.to(float)) * sx
  (x, y)

proc setupCam() =
  srcCanvas = document.createElement("canvas")
  loadNets(modelRawB64, modelWbB64)
  let cv = camCanvas()
  cv.on("pointerdown", proc (ev: Event) =
    if not photoReady: return
    let p = canvasPoint(ev)
    let cell = hypot(holes[1].x - holes[0].x, holes[1].y - holes[0].y) / 8
    var best = -1
    var bd = max(28.0, cell * 1.2)
    for k in 0..3:
      let d = hypot(p.x - holes[k].x, p.y - holes[k].y)
      if d < bd: bd = d; best = k
    if best >= 0:
      stopLive()
      dragCorner = best
      cv.setPointerCapture(ev.toJs.pointerId.to(int))
      ev.preventDefault())
  cv.on("pointermove", proc (ev: Event) =
    if dragCorner < 0: return
    holes[dragCorner] = canvasPoint(ev)
    ev.preventDefault()
    readNow(all = false)
    drawCam())
  proc up(ev: Event) =
    if dragCorner >= 0:
      dragCorner = -1
      camRefresh()
  cv.on("pointerup", up)
  cv.on("pointercancel", up)
  for id in ["cam-file", "cam-shot"]:
    let inp = el(id)
    inp.on("change", proc (ev: Event) =
      let fs = filesOf(ev.target.Element)
      if fs.len > 0:
        stopLive()
        loadImageUrl(createObjectURL(fs.at(0))))
  el("cam-demo").on("click", proc (ev: Event) =
    stopLive()
    loadImageUrl(el("cam-sample").getAttribute("src")))
  el("cam-live").on("click", proc (ev: Event) = startLive())
  for r in Reader:
    closureScope:
      let rr = r
      el("rd-" & $ord(r)).on("click", proc (ev: Event) =
        reader = rr
        for q in Reader: el("rd-" & $ord(q)).setAttribute("aria-pressed", cstring($(q == reader)))
        if photoReady: camRefresh())
  el("cam-auto").on("click", proc (ev: Event) =
    if photoReady:
      holes = insetQuad(findBoard(photo)); camRefresh())
  el("cam-use").on("click", proc (ev: Event) =
    if not photoReady: return
    stopLive()
    var g: Grid
    for i in 0..80: g[i] = reading.grid[i]
    mode = mSetup
    loadGivens(g, "Letto dalla foto. Se un colore è sbagliato, scegli il colore giusto e tocca il foro.")
    el("sd-app").scrollIntoView())
  el("cam-check").on("click", proc (ev: Event) =
    ## the photo is the board in the middle of a game: play from there
    if not photoReady: return
    stopLive()
    var g: Grid
    for i in 0..80: g[i] = reading.grid[i]
    stopAnim()
    cur = givens
    for i in 0..80:
      if givens[i] == 0 and g[i] != 0: cur[i] = g[i]
    mode = mPlay
    clearHint()
    render()
    check()
    el("sd-app").scrollIntoView())

# --- the laboratory: the same photo under other light, and four readers ---------------------

var
  labBase: Img
  labReady = false
  labImg: Img

proc labValue(id: string): float = parseFloat($el(id).value)

proc labRun() =
  if not labReady: return
  let ch = Change(gain: temperature(labValue("lab-temp"), labValue("lab-exp")),
                  blur: int(labValue("lab-blur")), noise: labValue("lab-noise"))
  for id in ["lab-temp", "lab-exp", "lab-blur", "lab-noise"]:
    el(id & "-v").html = $el(id).value
  labImg = perturb(labBase, ch)
  let fixed = el("lab-fixed").getAttribute("aria-pressed") == "true"
  let holesL = if fixed: insetQuad(findBoard(labBase)) else: insetQuad(findBoard(labImg))
  # draw the changed photo, with the corners found
  let cv = el("lab-c")
  cv.setAttribute("width", cstring($labImg.w))
  cv.setAttribute("height", cstring($labImg.h))
  let c = ctx2d(cv)
  let id = c.createImageData(labImg.w, labImg.h)
  let d = id.data
  for k in 0..<labImg.data.len: d[k] = labImg.data[k].int.toJs
  discard c.putImageData(id, 0, 0)
  c.strokeStyle = "#1b6fff".cstring
  c.lineWidth = 4.0
  discard c.beginPath()
  discard c.moveTo(holesL[0].x, holesL[0].y)
  for k in [1, 2, 3, 0]: discard c.lineTo(holesL[k].x, holesL[k].y)
  discard c.stroke()
  var s = ""
  let answer = parseGrid(boxAnswer)
  for r in Reader:
    let g = read(r, labImg, holesL)
    let n = score(g)
    var mini = ""
    for i in 0..80:
      mini.add "<span class=\"mini c" & $g[i] & (if g[i] != answer[i]: " err" else: "") & "\"></span>"
    s.add "<div class=\"lab-row\"><span class=\"lab-name\">" & $r & "</span><span class=\"lab-bar\"><span style=\"width:" &
      $(n * 100 div 81) & "%\"></span></span><b>" & $n & "/81</b><div class=\"mini-grid small\">" & mini & "</div></div>"
  el("lab-out").html = s

proc setupLab() =
  let img = newImage()
  img.onload = proc () =
    let cv = document.createElement("canvas")
    let (w, h) = (img.naturalWidth.to(int), img.naturalHeight.to(int))
    cv.setAttribute("width", cstring($w))
    cv.setAttribute("height", cstring($h))
    let c = ctx2d(cv)
    discard c.drawImage(img, 0, 0)
    let d = c.getImageData(0, 0, w, h).data
    labBase.w = w; labBase.h = h
    labBase.data = newSeq[uint8](w * h * 4)
    for k in 0..<w * h * 4: labBase.data[k] = uint8(byteAt(d, k))
    labReady = true
    labRun()
  img.src = el("cam-sample").getAttribute("src")
  for id in ["lab-temp", "lab-exp", "lab-blur", "lab-noise"]:
    el(id).on("change", proc (ev: Event) = labRun())
    closureScope:
      let idc = id
      el(id).on("input", proc (ev: Event) = el(idc & "-v").html = $el(idc).value)
  el("lab-fixed").on("click", proc (ev: Event) =
    let on = el("lab-fixed").getAttribute("aria-pressed") != "true"
    el("lab-fixed").setAttribute("aria-pressed", cstring($on))
    labRun())
  el("lab-reset").on("click", proc (ev: Event) =
    for (id, v) in [("lab-temp", "0"), ("lab-exp", "1"), ("lab-blur", "0"), ("lab-noise", "0")]:
      el(id).value = cstring(v)
    labRun())

# --- a sudoku with digits, from a screenshot or a photo (lib/digits.nim) ---------------------

var
  digImg: Img
  digSrc: Element          ## offscreen canvas with the picture
  digReady = false
  digQuad: Quad
  digGrid: array[81, int]
  digReader = drClassic
  digTemplates: Templates
  digNet: QNet
  digNetReady = false
  perm: array[10, int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]   ## digit -> colour
  permPick = 0             ## the digit chip selected, waiting for a colour
  digDrag = -1

proc makeTemplates() =
  ## The classic reader's "knowledge": the digits 1-9 drawn by this browser's own fonts.
  if digTemplates.len > 0: return
  let cv = document.createElement("canvas")
  cv.setAttribute("width", "48"); cv.setAttribute("height", "48")
  let c = ctx2d(cv)
  let q: Quad = [(0.0, 0.0), (48.0, 0.0), (48.0, 48.0), (0.0, 48.0)]
  var img = Img(w: 48, h: 48, data: newSeq[uint8](48 * 48 * 4))
  for font in ["sans-serif", "serif", "monospace", "system-ui", "Arial", "Georgia", "Courier New", "Verdana"]:
    for weight in ["", "bold "]:
      for d in 1..9:
        c.fillStyle = "#fff".cstring
        discard c.fillRect(0, 0, 48, 48)
        c.fillStyle = "#000".cstring
        c.font = cstring(weight & "32px " & font)
        c.textAlign = "center".cstring
        c.textBaseline = "middle".cstring
        discard c.fillText(cstring($d), 24, 26)
        let px = c.getImageData(0, 0, 48, 48).data
        for k in 0..<48 * 48 * 4: img.data[k] = uint8(byteAt(px, k))
        var amount: float
        digTemplates.add (d, normalise(cellInk(img, q, 0, 0, n = 1), amount))

proc digRead() =
  if digReader == drNeural and not digNetReady:
    digNet = decodeQ(modelDigitsB64); digNetReady = true
  makeTemplates()
  digGrid = readDigits(digImg, digQuad, digReader, digTemplates, digNet)

proc digDraw() =
  let cv = el("dig-c")
  cv.setAttribute("width", cstring($digImg.w))
  cv.setAttribute("height", cstring($digImg.h))
  let c = ctx2d(cv)
  discard c.drawImage(digSrc.toJs, 0, 0)
  let m = squareToQuad(digQuad)
  let cell = hypot(digQuad[1].x - digQuad[0].x, digQuad[1].y - digQuad[0].y) / 9
  c.lineWidth = max(1.5, cell / 18)
  c.strokeStyle = "rgba(27,111,255,.8)".cstring
  discard c.beginPath()
  discard c.moveTo(digQuad[0].x, digQuad[0].y)
  for k in [1, 2, 3, 0]: discard c.lineTo(digQuad[k].x, digQuad[k].y)
  discard c.stroke()
  for i in 0..80:
    if digGrid[i] == 0: continue
    let p = m.apply((col(i).float + 0.78) / 9, (row(i).float + 0.25) / 9)
    discard c.beginPath()
    discard c.arc(p.x, p.y, cell * 0.2, 0, 2 * PI)
    c.fillStyle = cstring(pegCss(perm[digGrid[i]]))
    discard c.fill()
    c.strokeStyle = "#fff".cstring
    c.lineWidth = max(1.0, cell / 25)
    discard c.stroke()
  for k in 0..3:
    discard c.beginPath()
    discard c.arc(digQuad[k].x, digQuad[k].y, max(9.0, cell * 0.35), 0, 2 * PI)
    c.strokeStyle = (if k == digDrag: "#ff3d7f" else: "#1b6fff").cstring
    c.lineWidth = max(2.5, cell / 10)
    discard c.stroke()

proc permHtml(): string =
  for d in 1..9:
    result.add "<button class=\"chip" & (if d == permPick: " on" else: "") & "\" id=\"pm-" & $d & "\"><b>" & $d &
      "</b>→<span class=\"peg c" & $perm[d] & "\"></span></button>"

proc digReport() =
  var g: Grid
  for i in 0..80: g[i] = digGrid[i]
  var s = "<b>" & $g.filled & "</b> cifre lette. "
  if conflicts(g).len > 0: s.add "<b class=\"bad\">due cifre uguali si vedono</b>: qualcosa è letto male (trascina gli angoli, o cambia lettore)."
  else:
    let n = countSolutions(g)
    s.add(if n == 1: "<b class=\"good\">Una sola soluzione ✓</b> · " & $difficulty(g) & "."
          elif n == 0: "<b class=\"bad\">Nessuna soluzione</b>: qualche cifra è letta male."
          else: "<b class=\"warn\">Più soluzioni</b>: manca qualche cifra, o il sudoku è ambiguo.")
  el("dig-out").html = s
  el("dig-perm").html = permHtml()
  var mini = ""
  for i in 0..80: mini.add "<span class=\"mini c" & $perm[g[i]] & "\"></span>"
  el("dig-mini").html = mini
  for d in 1..9:
    closureScope:
      let dd = d
      el("pm-" & $d).on("click", proc (ev: Event) =
        permPick = (if permPick == dd: 0 else: dd)
        el("dig-perm").html = permHtml()
        digReport())

proc digRefresh() =
  digRead(); digDraw(); digReport()

proc digLoad(url: cstring) =
  let img = newImage()
  img.onload = proc () =
    let (w, h) = (img.naturalWidth.to(int), img.naturalHeight.to(int))
    let s = min(1.0, 900 / float(max(w, h)))
    let (cw, ch) = (max(1, int(float(w) * s)), max(1, int(float(h) * s)))
    digSrc.setAttribute("width", cstring($cw))
    digSrc.setAttribute("height", cstring($ch))
    let c = ctx2d(digSrc)
    discard c.drawImage(img, 0, 0, cw, ch)
    let d = c.getImageData(0, 0, cw, ch).data
    digImg = Img(w: cw, h: ch, data: newSeq[uint8](cw * ch * 4))
    for k in 0..<cw * ch * 4: digImg.data[k] = uint8(byteAt(d, k))
    digReady = true
    digQuad = findGrid(digImg)
    el("dig-box").cls("ready", true)
    digRefresh()
  img.src = url

proc setupDigits() =
  digSrc = document.createElement("canvas")
  for id in ["dig-file", "dig-shot"]:
    el(id).on("change", proc (ev: Event) =
      let fs = filesOf(ev.target.Element)
      if fs.len > 0: digLoad(createObjectURL(fs.at(0))))
  el("dig-ex1").on("click", proc (ev: Event) = digLoad(el("dig-s1").getAttribute("src")))
  el("dig-ex2").on("click", proc (ev: Event) = digLoad(el("dig-s2").getAttribute("src")))
  for r in DigitReader:
    closureScope:
      let rr = r
      el("dr-" & $ord(r)).on("click", proc (ev: Event) =
        digReader = rr
        for q in DigitReader: el("dr-" & $ord(q)).setAttribute("aria-pressed", cstring($(q == digReader)))
        if digReady: digRefresh())
  for c in 1..9:
    closureScope:
      let cc = c
      el("pc-" & $c).on("click", proc (ev: Event) =
        if permPick == 0: return
        # give colour cc to the selected digit; the digit that had it gets the old colour
        for d in 1..9:
          if perm[d] == cc: perm[d] = perm[permPick]
        perm[permPick] = cc
        permPick = 0
        if digReady: digDraw()
        digReport())
  el("dig-shuffle").on("click", proc (ev: Event) =
    var p = [1, 2, 3, 4, 5, 6, 7, 8, 9]
    rng.shuffle(p)
    for d in 1..9: perm[d] = p[d - 1]
    if digReady: digDraw()
    digReport())
  el("dig-same").on("click", proc (ev: Event) =
    for d in 0..9: perm[d] = d
    if digReady: digDraw()
    digReport())
  el("dig-use").on("click", proc (ev: Event) =
    if not digReady: return
    var g: Grid
    for i in 0..80: g[i] = perm[digGrid[i]]
    mode = mSetup
    loadGivens(g, "Dal sudoku con le cifre. Se una cifra è letta male, correggi qui il colore del foro.")
    el("sd-app").scrollIntoView())
  let cv = el("dig-c")
  proc pt(ev: Event): Pt =
    let r = cv.rectOf
    let k = float(digImg.w) / r.width.to(float)
    ((ev.toJs.clientX.to(float) - r.left.to(float)) * k, (ev.toJs.clientY.to(float) - r.top.to(float)) * k)
  cv.on("pointerdown", proc (ev: Event) =
    if not digReady: return
    let p = pt(ev)
    var bd = 40.0 * float(digImg.w) / cv.rectOf.width.to(float)
    digDrag = -1
    for k in 0..3:
      let d = hypot(p.x - digQuad[k].x, p.y - digQuad[k].y)
      if d < bd: bd = d; digDrag = k
    if digDrag >= 0:
      cv.setPointerCapture(ev.toJs.pointerId.to(int)); ev.preventDefault())
  cv.on("pointermove", proc (ev: Event) =
    if digDrag < 0: return
    digQuad[digDrag] = pt(ev); ev.preventDefault(); digDraw())
  proc up(ev: Event) =
    if digDrag >= 0:
      digDrag = -1; digRefresh()
  cv.on("pointerup", up)
  cv.on("pointercancel", up)
  digReport()

# --- building the page ---------------------------------------------------------------------

proc buildApp() =
  var b = "<div class=\"tabs\"><button id=\"t-play\" aria-pressed=\"true\">🎲 Gioca</button>" &
    "<button id=\"t-setup\" aria-pressed=\"false\">🧩 Prepara</button></div>"
  b.add "<p class=\"status\" id=\"sd-status\"></p>"
  b.add "<div class=\"board-wrap\"><div class=\"board\" id=\"sd-board\">"
  for i in 0..80:
    b.add "<button class=\"hole r" & $row(i) & " k" & $col(i) & "\" id=\"h" & $i & "\" aria-label=\"riga " &
      $(row(i) + 1) & " colonna " & $(col(i) + 1) & "\"></button>"
  b.add "</div><div class=\"fx\" id=\"sd-fx\"></div></div>"
  b.add "<div class=\"palette\" role=\"radiogroup\" aria-label=\"colore\">"
  for c in 1..9:
    b.add "<button class=\"pick\" id=\"b" & $c & "\" aria-label=\"" & colorName(c) & "\"><span class=\"peg c" & $c & "\"><i>" & $c & "</i></span></button>"
  b.add "<button class=\"pick eraser\" id=\"b0\" aria-label=\"gomma\">⌫</button></div>"
  b.add "<p class=\"msg\" id=\"sd-msg\" aria-live=\"polite\"></p>"
  b.add "<div class=\"btns play-only\"><button id=\"a-undo\">↶ Annulla</button><button id=\"a-hint\">💡 Aiuto</button>" &
    "<button id=\"a-check\">✓ Controlla</button><button id=\"a-solve\">▶ Risolvi</button>" &
    "<button id=\"a-robot\">🤖 Come un computer</button><button id=\"a-restart\">↺ Da capo</button></div>"
  b.add "<div class=\"btns\"><button id=\"o-sym\" aria-pressed=\"false\">1-9 Numeri</button>" &
    "<button id=\"o-marks\" aria-pressed=\"false\" class=\"play-only\">··· Possibili</button></div>"
  b.add "<div class=\"setup-only\"><div class=\"btns\"><button id=\"s-clear\">Svuota</button><button id=\"s-photo\">La scheda della foto</button>" &
    "<button id=\"s-mix\">🔀 Cambia colori</button><button id=\"s-share\">🔗 Codice e link</button><button id=\"s-play\">🎲 Gioca questa</button></div>" &
    "<div class=\"gen\"><label for=\"g-clues\">Nuova a caso, pioli di partenza</label><input type=\"range\" id=\"g-clues\" min=\"28\" max=\"50\" value=\"36\"><output id=\"g-clues-v\">36</output>" &
    "<button id=\"g-new\">✨ Crea</button></div>" &
    "<label class=\"lbl\" for=\"g-text\">Da un sudoku con i numeri (81 cifre, 0 o . per i buchi):</label>" &
    "<textarea id=\"g-text\" rows=\"3\" placeholder=\"530070000600195000098000060800060003400803001700020006060000280000419005000080079\"></textarea>" &
    "<div class=\"btns\"><label class=\"chk\"><input type=\"checkbox\" id=\"g-shuffle\" checked> colori a caso</label><button id=\"g-import\">Importa</button></div></div>"
  el("sd-app").html = b

proc wire() =
  # (closureScope: each handler keeps its own k; a plain loop would share the last one)
  for i in 0..80:
    closureScope:
      let k = i
      holeEl(i).on("click", proc (ev: Event) = tapHole(k))
  for c in 0..9:
    closureScope:
      let k = c
      el("b" & $c).on("click", proc (ev: Event) =
        brush = k
        render())
  el("t-play").on("click", proc (ev: Event) =
    mode = mPlay; stopAnim(); clearHint(); render(); saveHash()
    setMsg(if hasSolution: "" else: "Questa partenza non ha una sola soluzione: sistemala in <b>Prepara</b>."))
  el("t-setup").on("click", proc (ev: Event) =
    mode = mSetup; stopAnim(); clearHint(); cur = givens; render()
    setMsg "Metti i pioli di partenza: scegli un colore e tocca i fori. Qui sopra ti dico se la scheda ha una sola soluzione.")
  el("a-undo").on("click", proc (ev: Event) = undo())
  el("a-hint").on("click", proc (ev: Event) = hint())
  el("a-check").on("click", proc (ev: Event) = check())
  el("a-solve").on("click", proc (ev: Event) = solveAnimated(false))
  el("a-robot").on("click", proc (ev: Event) = solveAnimated(true))
  el("a-restart").on("click", proc (ev: Event) = restart())
  el("o-sym").on("click", proc (ev: Event) = showSymbols = not showSymbols; render())
  el("o-marks").on("click", proc (ev: Event) = showMarks = not showMarks; render())
  el("s-clear").on("click", proc (ev: Event) =
    var g: Grid
    loadGivens(g, "Tavola vuota: metti i pioli di partenza."))
  el("s-photo").on("click", proc (ev: Event) = loadGivens(parseGrid(photoPuzzle), "La scheda della scatola."))
  el("s-mix").on("click", proc (ev: Event) =
    loadGivens(shuffleColors(givens), "Stessa scheda, colori scambiati: sembra un'altra!"))
  el("s-share").on("click", proc (ev: Event) = shareLink())
  el("s-play").on("click", proc (ev: Event) =
    mode = mPlay; clearHint(); render(); saveHash()
    setMsg(if hasSolution: "Si gioca!" else: "Attenzione: questa partenza non ha soluzione."))
  el("g-clues").on("input", proc (ev: Event) = el("g-clues-v").html = $el("g-clues").value)
  el("g-new").on("click", proc (ev: Event) = newRandom())
  el("g-import").on("click", proc (ev: Event) = importText())

proc start() =
  buildApp()
  wire()
  var g = parseGrid(photoPuzzle)
  var c = g
  let h = $hashStr()
  for part in h.strip(chars = {'#'}).split('&'):
    try:
      if part.startsWith("g="): g = parseGrid(part[2..^1]); c = g
      elif part.startsWith("c="): c = parseGrid(part[2..^1])
    except CatchableError, AssertionDefect: discard
  givens = g
  recompute()
  cur = c
  for i in 0..80:
    if givens[i] != 0: cur[i] = givens[i]
  render()
  setupDrag()
  if el("cam-c") != nil: setupCam()
  if el("lab-c") != nil: setupLab()
  if el("dig-c") != nil: setupDigits()

start()
