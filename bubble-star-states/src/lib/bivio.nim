## bivio ("fork in the road"): a tiny framework for reasoning about the states of an app.
##
## You give it a Machine: where the app starts, every move that can happen next (split into what
## *you* can do and what *the world* does: timers, replies, loads), a few rules, and one or more
## ways to look at a state from far away (views: the phase, a region). It gives back:
## - every state the app can reach (breadth first, so each is found by a shortest path);
## - for each rule, true in all states, or the shortest list of moves to one where it fails;
## - a picture for each view, drawn from the states it walked, never by hand;
## - a tour: short paths from the start that use every arrow of a picture, to replay as tests.
## No browser code: the page build runs it natively, the explorer runs the same code in JS.
import std/[tables, deques, algorithm, strutils]

type
  Who* = enum you = "you", world = "the world"
  Move*[S] = object
    label*: string
    who*: Who
    to*: S
  RuleKind* = enum
    always = "always"           ## true in every reachable state
    canStill = "can still"      ## from every reachable state, a state where it is true can be reached
  Rule*[S] = object
    name*, said*: string
    kind*: RuleKind
    test*: proc (s: S): bool {.noSideEffect.}
  View*[S] = object
    name*: string
    see*: proc (s: S): string {.noSideEffect.}   ## the box a state falls in
  Machine*[S] = object
    name*: string
    start*: S
    key*: proc (s: S): string {.noSideEffect.}              ## equal states, equal keys
    moves*: proc (s: S): seq[Move[S]] {.noSideEffect.}
    rules*: seq[Rule[S]]
    views*: seq[View[S]]                                  ## the first is the default picture
    show*: proc (s: S): seq[(string, string)] {.noSideEffect.}   ## the state, as a card

  Edge* = object
    label*: string
    who*: Who
    to*: int
  Space*[S] = object
    states*: seq[S]
    ids*: Table[string, int]
    edges*: seq[seq[Edge]]
    came*: seq[(int, int)]        ## how each state was first reached: (from, edge index there)
    truncated*: bool

  Verdict* = object
    ok*: bool
    bad*: int                     ## how many states break it
    first*: int                   ## the nearest state that breaks it, or -1

  Box* = object
    name*: string
    count*: int                   ## states in it
    start*: bool                  ## the start state is in it
  Arrow* = object
    a*, b*: int                   ## boxes
    labels*: seq[string]          ## the moves that make it, each once
    who*: set[Who]
    example*: int                 ## a state where it starts (for the tour)
    exampleEdge*: int
  Picture* = object
    view*: string
    boxes*: seq[Box]
    arrows*: seq[Arrow]
    boxOf*: seq[int]              ## for each state, its box

# ------------------------------------------------------------------ walk

proc walk*[S](m: Machine[S]; limit = 300_000): Space[S] =
  result.states.add m.start
  result.ids[m.key(m.start)] = 0
  result.edges.add @[]
  result.came.add (-1, -1)
  var todo = initDeque[int]()
  todo.addLast 0
  while todo.len > 0:
    let i = todo.popFirst()
    for mv in m.moves(result.states[i]):
      let k = m.key(mv.to)
      var j = result.ids.getOrDefault(k, -1)
      if j < 0:
        if result.states.len >= limit:
          result.truncated = true
          continue
        j = result.states.len
        result.ids[k] = j
        result.states.add mv.to
        result.edges.add @[]
        result.came.add (i, result.edges[i].len)
        todo.addLast j
      result.edges[i].add Edge(label: mv.label, who: mv.who, to: j)

proc moveCount*[S](sp: Space[S]): int =
  for e in sp.edges: result += e.len

proc pathTo*[S](sp: Space[S]; id: int): seq[int] =
  ## The states from the start to `id`, along the first (shortest) way found.
  var i = id
  while i >= 0:
    result.insert i, 0
    i = sp.came[i][0]

proc labelsTo*[S](sp: Space[S]; id: int): seq[string] =
  var i = id
  while sp.came[i][0] >= 0:
    let (p, e) = sp.came[i]
    result.insert sp.edges[p][e].label, 0
    i = p

# ------------------------------------------------------------------ rules

proc reachesWhere*[S](sp: Space[S]; goal: proc (s: S): bool {.noSideEffect.}): seq[bool] =
  ## For each state, whether a state where `goal` holds can still be reached from it.
  result = newSeq[bool](sp.states.len)
  var back = newSeq[seq[int]](sp.states.len)
  for i, outs in sp.edges:
    for e in outs: back[e.to].add i
  var todo = initDeque[int]()
  for i, s in sp.states:
    if goal(s):
      result[i] = true
      todo.addLast i
  while todo.len > 0:
    let j = todo.popFirst()
    for i in back[j]:
      if not result[i]:
        result[i] = true
        todo.addLast i

proc broken*[S](sp: Space[S]; r: Rule[S]): seq[bool] =
  ## For each state, whether it breaks the rule.
  result = newSeq[bool](sp.states.len)
  case r.kind
  of always:
    for i, s in sp.states: result[i] = not r.test(s)
  of canStill:
    let ok = sp.reachesWhere(r.test)
    for i in 0 ..< ok.len: result[i] = not ok[i]

proc judge*[S](sp: Space[S]; r: Rule[S]): Verdict =
  result.first = -1
  for i, b in sp.broken(r):
    if b:
      inc result.bad
      if result.first < 0: result.first = i
  result.ok = result.bad == 0

# ------------------------------------------------------------------ pictures

proc picture*[S](sp: Space[S]; v: View[S]): Picture =
  ## The walked states seen through a view: one box per value of the view, one arrow per pair of
  ## boxes that a move connects (a move that stays in its box is drawn on the box, as a loop).
  result.view = v.name
  var boxIds = initTable[string, int]()
  result.boxOf = newSeq[int](sp.states.len)
  for i, s in sp.states:
    let name = v.see(s)
    var b = boxIds.getOrDefault(name, -1)
    if b < 0:
      b = result.boxes.len
      boxIds[name] = b
      result.boxes.add Box(name: name)
    result.boxOf[i] = b
    inc result.boxes[b].count
  result.boxes[result.boxOf[0]].start = true
  var arrowIds = initTable[(int, int), int]()
  for i, outs in sp.edges:
    for k, e in outs:
      let (a, b) = (result.boxOf[i], result.boxOf[e.to])
      var x = arrowIds.getOrDefault((a, b), -1)
      if x < 0:
        x = result.arrows.len
        arrowIds[(a, b)] = x
        result.arrows.add Arrow(a: a, b: b, example: i, exampleEdge: k)
      if e.label notin result.arrows[x].labels: result.arrows[x].labels.add e.label
      result.arrows[x].who.incl e.who

proc tour*[S](sp: Space[S]; pic: Picture): seq[seq[string]] =
  ## Paths from the start that, together, use every arrow of the picture at least once: a test
  ## suite that covers the diagram. Each is the shortest way to the arrow's first example, plus
  ## that move; paths that are the start of a longer one are dropped.
  var paths: seq[seq[string]]
  for ar in pic.arrows:
    var p = sp.labelsTo(ar.example)
    p.add sp.edges[ar.example][ar.exampleEdge].label
    paths.add p
  paths.sort(proc (x, y: seq[string]): int = cmp(y.len, x.len))
  for p in paths:
    var covered = false
    for q in result:
      if q.len >= p.len and q[0 ..< p.len] == p:
        covered = true
        break
    if not covered: result.add p

# ------------------------------------------------------------------ Mermaid

func short(s: string; n: int): string =
  if s.len <= n: s else: s[0 ..< n - 1] & "…"

proc mermaid*(pic: Picture; most = 3): string =
  ## The picture as Mermaid state-diagram text, for nimaki to draw. Box k is `bk`, and arrow k is
  ## nimaki's `edge(k+1)` (edge0 is the start arrow): the explorer lights them by these ids. An
  ## arrow lists up to `most` of its moves; one made only by the world is marked "⏱".
  result = "stateDiagram-v2\n"
  for k, b in pic.boxes:
    result.add "  state \"" & b.name & " · " & $b.count & "\" as b" & $k & "\n"
  result.add "  [*] --> b" & $pic.boxOf[0] & "\n"
  for ar in pic.arrows:
    var labels = ar.labels[0 ..< min(most, ar.labels.len)]
    var text = ""
    for i, l in labels:
      if i > 0: text.add ", "
      text.add short(l, 34)
    if ar.labels.len > most: text.add " +" & $(ar.labels.len - most)
    if ar.who == {world}: text = "⏱ " & text
    result.add "  b" & $ar.a & " --> b" & $ar.b & ": " & text.replace(":", "").replace(";", ",") & "\n"
