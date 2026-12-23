## The colour sudoku, as plain Nim: a 9×9 grid of colours 1..9 (0 = empty hole).
## Used both at build time (the code blocks of the page) and in the browser (`nim js`, app.nim):
## the same solver checks the setup, gives hints, animates the solution and makes new puzzles.
import std/[random, strutils]

type
  Grid* = array[81, int]          ## row-major, 0 = empty
  Mask* = int                     ## bit c set = colour c still possible (bits 1..9)
  StepKind* = enum
    skNakedSingle = "una sola possibilità nella casella"
    skHiddenSingle = "unico posto possibile nel gruppo"
    skGuess = "tentativo"
    skUndo = "passo indietro"
  Step* = object
    cell*, color*: int
    kind*: StepKind
    unit*: string                 ## for a hidden single: "riga 3", "colonna 5", "quadrato 7"
  Difficulty* = enum
    dEasy = "facile", dMedium = "media", dHard = "difficile", dGuess = "da tentativi", dBroken = "impossibile"

const allMask* = 0b11_1111_1110

func row*(i: int): int = i div 9
func col*(i: int): int = i mod 9
func box*(i: int): int = (row(i) div 3) * 3 + col(i) div 3

func popcount(m: Mask): int =
  var m = m
  while m != 0:
    m = m and (m - 1)
    inc result

func lowest(m: Mask): int =
  for c in 1..9:
    if (m and (1 shl c)) != 0: return c

func peers*(i: int): seq[int] =
  ## The 20 cells that share a row, a column or a 3×3 square with cell i.
  for j in 0..80:
    if j != i and (row(j) == row(i) or col(j) == col(i) or box(j) == box(i)):
      result.add j

func peerArray(): array[81, seq[int]] =
  for i in 0..80: result[i] = peers(i)

const peerTable = peerArray()

func unitCells*(kind, n: int): seq[int] =
  ## kind 0 = row, 1 = column, 2 = square; n = 0..8
  for j in 0..80:
    let k = case kind
      of 0: row(j)
      of 1: col(j)
      else: box(j)
    if k == n: result.add j

func unitName*(kind, n: int): string =
  ["riga ", "colonna ", "quadrato "][kind] & $(n + 1)

proc parseGrid*(s: string): Grid =
  ## 81 characters: 1-9 a colour, anything else in ".0-_" an empty hole; whitespace ignored.
  var k = 0
  for ch in s:
    if ch in Whitespace or ch == '|': continue
    if k >= 81: break
    result[k] = if ch in '1'..'9': ord(ch) - ord('0') else: 0
    inc k
  doAssert k == 81, "a grid has 81 cells, got " & $k

func `$`*(g: Grid): string =
  for i in 0..80:
    result.add(if g[i] == 0: '.' else: chr(ord('0') + g[i]))

func pretty*(g: Grid): string =
  for r in 0..8:
    if r > 0 and r mod 3 == 0: result.add "------+-------+------\n"
    for c in 0..8:
      if c > 0 and c mod 3 == 0: result.add "| "
      let v = g[r * 9 + c]
      result.add(if v == 0: ". " else: $v & " ")
    result.setLen result.len - 1
    result.add "\n"

func candidates*(g: Grid; i: int): Mask =
  if g[i] != 0: return 0
  result = allMask
  for j in peerTable[i]:
    if g[j] != 0: result = result and not (1 shl g[j])

func has*(m: Mask; c: int): bool = (m and (1 shl c)) != 0

func conflicts*(g: Grid): seq[int] =
  ## Cells whose colour repeats in their row, column or square.
  for i in 0..80:
    if g[i] == 0: continue
    for j in peerTable[i]:
      if g[j] == g[i]:
        result.add i
        break

func filled*(g: Grid): int =
  for v in g:
    if v != 0: inc result

proc countSolutions*(g: Grid; limit = 2; first: ptr Grid = nil): int =
  ## Backtracking with the most-constrained cell first. Stops at `limit`.
  var g = g
  if conflicts(g).len > 0: return 0
  proc go(g: var Grid; count: var int; limit: int; first: ptr Grid) =
    var best = -1
    var bestMask = 0
    var bestN = 10
    for i in 0..80:
      if g[i] == 0:
        let m = candidates(g, i)
        let n = popcount(m)
        if n == 0: return
        if n < bestN:
          best = i; bestMask = m; bestN = n
          if n == 1: break
    if best < 0:
      if count == 0 and first != nil: first[] = g
      inc count
      return
    for c in 1..9:
      if bestMask.has(c):
        g[best] = c
        go(g, count, limit, first)
        g[best] = 0
        if count >= limit: return
  go(g, result, limit, first)

proc searchStats*(g: Grid; limit = 2): tuple[solutions, nodes, maxDepth: int] =
  ## The same search as countSolutions, counting how many positions it visits and how deep it
  ## goes (= how many guesses are open at once).
  var g = g
  if conflicts(g).len > 0: return
  var st: tuple[solutions, nodes, maxDepth: int]
  proc go(g: var Grid; depth: int; st: var tuple[solutions, nodes, maxDepth: int]; limit: int) =
    inc st.nodes
    st.maxDepth = max(st.maxDepth, depth)
    var best = -1
    var bestMask = 0
    var bestN = 10
    for i in 0..80:
      if g[i] == 0:
        let m = candidates(g, i)
        let n = popcount(m)
        if n == 0: return
        if n < bestN: best = i; bestMask = m; bestN = n
    if best < 0:
      inc st.solutions
      return
    for c in 1..9:
      if bestMask.has(c):
        g[best] = c
        go(g, (if bestN > 1: depth + 1 else: depth), st, limit)
        g[best] = 0
        if st.solutions >= limit: return
  go(g, 0, st, limit)
  st

proc twoSolutions*(g: Grid): seq[Grid] =
  ## Up to two different solutions: if there are two, the holes where they differ are where
  ## the setup needs one more peg.
  var g = g
  if conflicts(g).len > 0: return
  proc go(g: var Grid; acc: var seq[Grid]) =
    var best = -1
    var bestMask = 0
    var bestN = 10
    for i in 0..80:
      if g[i] == 0:
        let m = candidates(g, i)
        let n = popcount(m)
        if n == 0: return
        if n < bestN: best = i; bestMask = m; bestN = n
    if best < 0:
      acc.add g
      return
    for c in 1..9:
      if bestMask.has(c):
        g[best] = c
        go(g, acc)
        g[best] = 0
        if acc.len >= 2: return
  go(g, result)

proc solve*(g: Grid; sol: var Grid): bool =
  countSolutions(g, 1, addr sol) == 1

type Elim* = object
  ## A step that removes possibilities without placing a colour yet.
  color*: int
  cells*: seq[int]          ## where the colour is no longer possible
  why*: string

func colorName*(c: int): string =
  ["", "viola", "giallo", "rosso", "fucsia", "arancione", "blu", "verde", "acquamarina", "rosa"][c]

proc findSingle(g: Grid; m: array[81, Mask]; s: var Step): bool =
  for i in 0..80:
    if g[i] == 0 and popcount(m[i]) == 1:
      s = Step(cell: i, color: lowest(m[i]), kind: skNakedSingle)
      return true
  for kind in 0..2:
    for n in 0..8:
      let cells = unitCells(kind, n)
      for c in 1..9:
        var where = -1
        var count = 0
        var present = false
        for j in cells:
          if g[j] == c: present = true; break
          if g[j] == 0 and m[j].has(c):
            inc count; where = j
        if not present and count == 1:
          s = Step(cell: where, color: c, kind: skHiddenSingle, unit: unitName(kind, n))
          return true
  false

proc findElim(g: Grid; m: var array[81, Mask]; e: var Elim): bool =
  ## Locked candidates (a colour confined to one line inside a square, or to one square inside
  ## a line) and naked pairs. Applies the elimination to `m`.
  # square -> line ("pointing") and line -> square ("claiming")
  for kind in 0..1:
    for c in 1..9:
      for b in 0..8:
        let inBox = unitCells(2, b)
        var lines: seq[int]
        for j in inBox:
          if g[j] == 0 and m[j].has(c):
            let l = if kind == 0: row(j) else: col(j)
            if l notin lines: lines.add l
        if lines.len == 1:
          var removed: seq[int]
          for j in unitCells(kind, lines[0]):
            if box(j) != b and g[j] == 0 and m[j].has(c):
              removed.add j
          if removed.len > 0:
            for j in removed: m[j] = m[j] and not (1 shl c)
            e = Elim(color: c, cells: removed, why: "nel " & unitName(2, b) & " il " & colorName(c) &
              " può stare solo nella " & unitName(kind, lines[0]) & ", quindi non altrove in quella " &
              ["riga", "colonna"][kind])
            return true
      for l in 0..8:
        var boxes: seq[int]
        for j in unitCells(kind, l):
          if g[j] == 0 and m[j].has(c) and box(j) notin boxes: boxes.add box(j)
        if boxes.len == 1:
          var removed: seq[int]
          for j in unitCells(2, boxes[0]):
            let jl = if kind == 0: row(j) else: col(j)
            if jl != l and g[j] == 0 and m[j].has(c): removed.add j
          if removed.len > 0:
            for j in removed: m[j] = m[j] and not (1 shl c)
            e = Elim(color: c, cells: removed, why: "nella " & unitName(kind, l) & " il " & colorName(c) &
              " può stare solo nel " & unitName(2, boxes[0]) & ", quindi non altrove in quel quadrato")
            return true
  # naked pairs
  for kind in 0..2:
    for n in 0..8:
      let cells = unitCells(kind, n)
      for a in 0..8:
        let i = cells[a]
        if g[i] != 0 or popcount(m[i]) != 2: continue
        for b in a+1..8:
          let j = cells[b]
          if g[j] == 0 and m[j] == m[i]:
            var removed: seq[int]
            for k in cells:
              if k != i and k != j and g[k] == 0 and (m[k] and m[i]) != 0: removed.add k
            if removed.len > 0:
              for k in removed: m[k] = m[k] and not m[i]
              let c1 = lowest(m[i])
              let c2 = lowest(m[i] and not (1 shl c1))
              e = Elim(color: c1, cells: removed, why: "nella " & unitName(kind, n) & " due caselle possono essere solo " &
                colorName(c1) & " o " & colorName(c2) & ", quindi quei due colori non vanno altrove")
              return true
  false

proc nextLogicalStep*(g: Grid; s: var Step; reasons: var seq[Elim]): bool =
  ## The easiest next move a person would see: a hole with one possible colour, or a colour
  ## with one possible hole in a row, column or square; if there is none, the eliminations
  ## (`reasons`) that make one appear.
  var m: array[81, Mask]
  for i in 0..80: m[i] = candidates(g, i)
  reasons.setLen 0
  while true:
    if findSingle(g, m, s): return true
    var e: Elim
    if not findElim(g, m, e): return false
    reasons.add e

proc nextLogicalStep*(g: Grid; s: var Step): bool =
  var reasons: seq[Elim]
  nextLogicalStep(g, s, reasons)

proc logicalSolve*(g: Grid; steps: var seq[Step]; maxElims: var int): Grid =
  ## Apply logical steps until stuck; returns the grid reached. maxElims = the longest chain
  ## of eliminations a single step needed.
  result = g
  var s: Step
  var reasons: seq[Elim]
  maxElims = 0
  while nextLogicalStep(result, s, reasons):
    maxElims = max(maxElims, reasons.len)
    steps.add s
    result[s.cell] = s.color

proc logicalSolve*(g: Grid; steps: var seq[Step]): Grid =
  var e: int
  logicalSolve(g, steps, e)

proc difficulty*(g: Grid): Difficulty =
  if countSolutions(g) != 1: return dBroken
  var steps: seq[Step]
  var elims: int
  let after = logicalSolve(g, steps, elims)
  if after.filled < 81: return dBroken.pred   # needs guessing
  if elims > 0: return dHard
  for s in steps:
    if s.kind == skHiddenSingle: return dMedium
  dEasy

proc backtrackTrace*(g: Grid; maxSteps = 4000): seq[Step] =
  ## Every placement and undo of a plain backtracking search, to animate it.
  var g = g
  var trace: seq[Step]
  proc go(g: var Grid; trace: var seq[Step]; maxSteps: int): bool =
    if trace.len > maxSteps: return false
    var best = -1
    var bestMask = 0
    var bestN = 10
    for i in 0..80:
      if g[i] == 0:
        let m = candidates(g, i)
        let n = popcount(m)
        if n == 0: return false
        if n < bestN: best = i; bestMask = m; bestN = n
    if best < 0: return true
    for c in 1..9:
      if bestMask.has(c):
        g[best] = c
        trace.add Step(cell: best, color: c, kind: (if bestN == 1: skNakedSingle else: skGuess))
        if go(g, trace, maxSteps): return true
        g[best] = 0
        trace.add Step(cell: best, color: 0, kind: skUndo)
    false
  discard go(g, trace, maxSteps)
  trace

proc randomFull*(rng: var Rand): Grid =
  ## A random complete colour grid.
  proc go(g: var Grid; i: int; rng: var Rand): bool =
    if i == 81: return true
    var order = [1, 2, 3, 4, 5, 6, 7, 8, 9]
    rng.shuffle(order)
    let m = candidates(g, i)
    for c in order:
      if m.has(c):
        g[i] = c
        if go(g, i + 1, rng): return true
        g[i] = 0
    false
  discard go(result, 0, rng)

proc generate*(rng: var Rand; targetClues = 30; symmetric = true; logicOnly = true): Grid =
  ## Start from a full grid and empty holes (in symmetric pairs) while the solution stays unique
  ## (and, with `logicOnly`, while it can still be solved by reasoning, without guessing).
  result = randomFull(rng)
  var order: seq[int]
  for i in 0..80: order.add i
  rng.shuffle(order)
  for i in order:
    if result.filled <= targetClues: break
    if result[i] == 0: continue
    let j = 80 - i
    var trial = result
    trial[i] = 0
    if symmetric: trial[j] = 0
    if countSolutions(trial) == 1:
      if logicOnly:
        var steps: seq[Step]
        if logicalSolve(trial, steps).filled < 81: continue
      result = trial

proc permuteColors*(g: Grid; perm: array[10, int]): Grid =
  ## Same puzzle, colours renamed (perm[0] must be 0): a classic sudoku becomes a new colour one.
  for i in 0..80: result[i] = perm[g[i]]

when isMainModule:
  let p = parseGrid("""
    .1...23..  .....4...  ...5.6.47
    .42..8.7.  .9..5..28  85....43.
    6...8..5.  ....4....  52839....""")
  echo pretty(p)
  echo "clues: ", p.filled, "  solutions: ", countSolutions(p, 10), "  difficulty: ", difficulty(p)
  var sol: Grid
  if solve(p, sol): echo pretty(sol)
  var steps: seq[Step]
  let after = logicalSolve(p, steps)
  echo "logical steps: ", steps.len, " filled: ", after.filled
  echo "backtrack trace: ", backtrackTrace(p).len
  var rng = initRand(7)
  let q = generate(rng, 30)
  echo pretty(q), q.filled, " ", difficulty(q)
