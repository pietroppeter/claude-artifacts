## bivio ("fork in the road"): a tiny explicit-state model checker.
## Give it a first state and, for any state, the moves that leave it. It walks every state that can
## be reached (breadth first, so the first path it finds to a state is a shortest one), and then
## answers three kinds of questions:
## - always:  does something hold in every reachable state?  (an invariant)
## - witness: the shortest list of moves to a state where it does not.
## - canStill: from each state, can some kind of state still be reached?  (liveness, "AG EF")
## No browser code: the page build runs it natively, the explorer runs it in JS.
import std/[tables, deques]

type
  Move*[S] = tuple[label: string, to: S]
  Space*[S] = object
    states*: seq[S]                    ## every reachable state, in the order found
    ids*: Table[string, int]           ## a state's key -> its number
    edges*: seq[seq[(string, int)]]    ## the moves out of each state
    came*: seq[(int, string)]          ## how each state was first reached: (from, move)
    truncated*: bool                   ## true if `limit` stopped the walk

proc explore*[S](start: S; key: proc (s: S): string; moves: proc (s: S): seq[Move[S]];
                 limit = 200_000): Space[S] =
  result.states.add start
  result.ids[key(start)] = 0
  result.edges.add @[]
  result.came.add (-1, "")
  var todo = initDeque[int]()
  todo.addLast 0
  while todo.len > 0:
    let i = todo.popFirst()
    for (label, to) in moves(result.states[i]):
      let k = key(to)
      var j = result.ids.getOrDefault(k, -1)
      if j < 0:
        if result.states.len >= limit:
          result.truncated = true
          continue
        j = result.states.len
        result.ids[k] = j
        result.states.add to
        result.edges.add @[]
        result.came.add (i, label)
        todo.addLast j
      if j != i: result.edges[i].add (label, j)

proc path*[S](sp: Space[S]; id: int): seq[string] =
  ## The moves, from the start, that first reached state `id`: a shortest path.
  var i = id
  while sp.came[i][0] >= 0:
    result.insert sp.came[i][1], 0
    i = sp.came[i][0]

proc pathStates*[S](sp: Space[S]; id: int): seq[int] =
  var i = id
  while i >= 0:
    result.insert i, 0
    i = sp.came[i][0]

proc witness*[S](sp: Space[S]; bad: proc (s: S): bool): int =
  ## The first state found (so the nearest to the start) where `bad` holds, or -1.
  for i, s in sp.states:
    if bad(s): return i
  -1

proc count*[S](sp: Space[S]; what: proc (s: S): bool): int =
  for s in sp.states:
    if what(s): inc result

proc canStill*[S](sp: Space[S]; goal: proc (s: S): bool): seq[bool] =
  ## For each state, whether some state where `goal` holds can still be reached from it.
  result = newSeq[bool](sp.states.len)
  var back = newSeq[seq[int]](sp.states.len)
  for i, outs in sp.edges:
    for (_, j) in outs: back[j].add i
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

proc edgeCount*[S](sp: Space[S]): int =
  for outs in sp.edges: result += outs.len
