## A trial of narwy: columns, expressions, and the engine that runs them on plain columns.
import std/[algorithm, math, strutils]
when not defined(js): import std/tables

type
  NarwyError* = object of CatchableError
  Kind* = enum kInt = "int", kFloat = "float", kBool = "bool", kStr = "str"
  Column* = ref object
    len*: int
    missing*: seq[bool]            ## empty when nothing is missing
    kind*: Kind
    ints*: seq[int]
    floats*: seq[float]
    bools*: seq[bool]
    strs*: seq[string]
  Op* = enum
    oCol, oInt, oFloat, oBool, oStr,
    oAdd, oSub, oMul, oDiv, oEq, oNe, oLt, oLe, oAnd, oOr, oNot, oIsNull, oFillNull,
    oSum, oMean, oMin, oMax, oCount, oLen, oOver
  Expr* = ref object
    op*: Op
    name*: string                  ## a column's name, or a text
    i*: int
    f*: float
    args*: seq[Expr]
    alias*: string

proc fail*(msg: string) = raise newException(NarwyError, msg)

# ---- expressions
proc col*(name: string): Expr = Expr(op: oCol, name: name)
proc lit*(x: Expr): Expr = x
proc lit*(x: int): Expr = Expr(op: oInt, i: x)
proc lit*(x: float): Expr = Expr(op: oFloat, f: x)
proc lit*(x: bool): Expr = Expr(op: oBool, i: ord(x))
proc lit*(x: string): Expr = Expr(op: oStr, name: x)
proc node*(op: Op, args: seq[Expr]): Expr = Expr(op: op, args: args)

template infixOp(sym, o) =
  proc sym*(a, b: Expr): Expr = node(o, @[a, b])
  proc sym*(a: Expr, b: int): Expr = node(o, @[a, lit(b)])
  proc sym*(a: Expr, b: float): Expr = node(o, @[a, lit(b)])
  proc sym*(a: Expr, b: string): Expr = node(o, @[a, lit(b)])
infixOp(`+`, oAdd)
infixOp(`-`, oSub)
infixOp(`*`, oMul)
infixOp(`/`, oDiv)
infixOp(`==`, oEq)
infixOp(`!=`, oNe)
infixOp(`<`, oLt)
infixOp(`<=`, oLe)
proc `>`*(a, b: Expr): Expr = b < a
proc `>`*(a: Expr, b: int): Expr = lit(b) < a
proc `>`*(a: Expr, b: float): Expr = lit(b) < a
proc `>=`*(a: Expr, b: int): Expr = lit(b) <= a
proc `>=`*(a: Expr, b: float): Expr = lit(b) <= a
proc `and`*(a, b: Expr): Expr = node(oAnd, @[a, b])
proc `or`*(a, b: Expr): Expr = node(oOr, @[a, b])
proc `not`*(a: Expr): Expr = node(oNot, @[a])
proc isNull*(a: Expr): Expr = node(oIsNull, @[a])
proc fillNull*(a: Expr, x: int): Expr = node(oFillNull, @[a, lit(x)])
proc sum*(a: Expr): Expr = node(oSum, @[a])
proc mean*(a: Expr): Expr = node(oMean, @[a])
proc min*(a: Expr): Expr = node(oMin, @[a])
proc max*(a: Expr): Expr = node(oMax, @[a])
proc count*(a: Expr): Expr = node(oCount, @[a])
proc len*(): Expr = node(oLen, @[])
proc over*(a: Expr, key: string): Expr = node(oOver, @[a, col(key)])
proc alias*(a: Expr, name: string): Expr =
  Expr(op: a.op, name: a.name, i: a.i, f: a.f, args: a.args, alias: name)

proc outName*(e: Expr): string =
  ## Polars' rule: the alias, or the name of the leftmost column.
  if e.alias.len > 0: return e.alias
  if e.op == oCol: return e.name
  if e.op == oLen: return "len"
  for a in e.args:
    let n = outName(a)
    if n != "literal": return n
  "literal"

# ---- columns
proc column*(x: seq[int]): Column = Column(kind: kInt, len: x.len, ints: x)
proc column*(x: seq[float]): Column = Column(kind: kFloat, len: x.len, floats: x)
proc column*(x: seq[bool]): Column = Column(kind: kBool, len: x.len, bools: x)
proc column*(x: seq[string]): Column = Column(kind: kStr, len: x.len, strs: x)
proc blank(kind: Kind, n: int): Column =
  result = Column(kind: kind, len: n)
  case kind
  of kInt: result.ints = newSeq[int](n)
  of kFloat: result.floats = newSeq[float](n)
  of kBool: result.bools = newSeq[bool](n)
  of kStr: result.strs = newSeq[string](n)
proc miss*(c: Column, i: int): bool {.inline.} = c.missing.len > 0 and c.missing[i]
proc setMiss*(c: Column, i: int) =
  if c.missing.len == 0: c.missing = newSeq[bool](c.len)
  c.missing[i] = true

proc take*(c: Column, at: seq[int]): Column =
  ## The items at these places; a place of -1 is a missing value.
  result = blank(c.kind, at.len)
  for k in 0 ..< at.len:
    let i = at[k]
    if i < 0 or c.miss(i): result.setMiss(k)
    else:
      case c.kind
      of kInt: result.ints[k] = c.ints[i]
      of kFloat: result.floats[k] = c.floats[i]
      of kBool: result.bools[k] = c.bools[i]
      of kStr: result.strs[k] = c.strs[i]

proc asFloat(c: Column): Column =
  if c.kind == kFloat: return c
  if c.kind != kInt: fail("a column of " & $c.kind & " is not a number")
  result = blank(kFloat, c.len)
  result.missing = c.missing
  for i in 0 ..< c.len: result.floats[i] = float(c.ints[i])

proc compare(a, b: Column, i, j: int): int =
  case a.kind
  of kInt: cmp(a.ints[i], b.ints[j])
  of kFloat: cmp(a.floats[i], b.floats[j])
  of kBool: ord(a.bools[i]) - ord(b.bools[j])
  of kStr: cmp(a.strs[i], b.strs[j])

# ---- groups: a number for every row
when defined(js):
  # Nim's own tables hash every key in JavaScript, which took most of a query's time: a page uses the browser's Map
  type Seen = ref object of JsRoot
  proc newSeen(): Seen {.importjs: "new Map()".}
  proc numberOf(m: Seen, key: cstring | int | float | bool, next: int): int =
    {.emit: [result, " = ", m, ".get(", key, "); if (", result, " === undefined) { ", result, " = ", next, "; ", m, ".set(", key, ", ", next, "); }"].}
type Groups* = object
  ids*: seq[int]
  first*: seq[int]                 ## the row where each group is met first
proc oneGroup(n: int): Groups =
  Groups(ids: newSeq[int](n), first: @[0])
proc groupsOf*(keys: seq[Column], n: int): Groups =
  result = Groups(ids: newSeq[int](n), first: @[])
  for c in keys:
    # each column gives a number to its value; two numbers become one
    var own = newSeq[int](n)
    var last = 0                   # a missing value has number 0: missing values are one group
    template number(T, field) =
      when defined(js):
        let seen = newSeen()
        for i in 0 ..< n:
          if not c.miss(i):
            own[i] = seen.numberOf((when T is string: cstring(c.field[i]) else: c.field[i]), last + 1)
            last = max(last, own[i])
      else:
        var seen = initTable[T, int]()
        for i in 0 ..< n:
          if not c.miss(i):
            own[i] = seen.mgetOrPut(c.field[i], last + 1)
            last = max(last, own[i])
    case c.kind
    of kInt: number(int, ints)
    of kFloat: number(float, floats)
    of kBool: number(bool, bools)
    of kStr: number(string, strs)
    # `result.ids[i] * (last + 1) + own[i]` is another number for every pair of the two
    result.first = @[]
    when defined(js):
      let both = newSeen()
      for i in 0 ..< n:
        let g = both.numberOf(result.ids[i] * (last + 1) + own[i], result.first.len)
        if g == result.first.len: result.first.add i
        result.ids[i] = g
    else:
      var both = initTable[int, int]()
      for i in 0 ..< n:
        let g = both.mgetOrPut(result.ids[i] * (last + 1) + own[i], result.first.len)
        if g == result.first.len: result.first.add i
        result.ids[i] = g

# ---- the engine: one walk of an expression, for select, agg and over alike
type Level = enum lOne, lGroup, lRow   ## one number; a number for each group; for each row
type Part = object
  level: Level
  c: Column

type Lookup* = proc(name: string): Column

proc spread(p: Part, level: Level, g: Groups): Column =
  if p.level == level: return p.c
  let n = if level == lRow: g.ids.len else: g.first.len
  if p.level == lOne: p.c.take(newSeq[int](n))
  else: p.c.take(g.ids)

proc binary(op: Op, x, y: Column): Column =
  var a = x
  var b = y
  let n = a.len
  if op in {oAnd, oOr}:
    if a.kind != kBool or b.kind != kBool: fail("`and` and `or` need two bools")
    result = blank(kBool, n)
    let decides = op == oOr         # false decides an `and`, true an `or`
    for i in 0 ..< n:
      let ma = a.miss(i)
      let mb = b.miss(i)
      if (not ma and a.bools[i] == decides) or (not mb and b.bools[i] == decides):
        result.bools[i] = decides
      elif ma or mb: result.setMiss(i)
      else: result.bools[i] = not decides
    return
  if a.kind != b.kind or op == oDiv:
    a = asFloat(a)
    b = asFloat(b)
  let compares = op in {oEq, oNe, oLt, oLe}
  result = blank(if compares: kBool else: a.kind, n)
  for i in 0 ..< n:
    if a.miss(i) or b.miss(i): result.setMiss(i)
    elif compares:
      let c = compare(a, b, i, i)
      result.bools[i] =
        case op
        of oEq: c == 0
        of oNe: c != 0
        of oLt: c < 0
        else: c <= 0
    elif a.kind == kInt:
      result.ints[i] =
        case op
        of oAdd: a.ints[i] + b.ints[i]
        of oSub: a.ints[i] - b.ints[i]
        else: a.ints[i] * b.ints[i]
    elif a.kind == kFloat:
      result.floats[i] =
        case op
        of oAdd: a.floats[i] + b.floats[i]
        of oSub: a.floats[i] - b.floats[i]
        of oMul: a.floats[i] * b.floats[i]
        else: a.floats[i] / b.floats[i]
    elif a.kind == kStr and op == oAdd: result.strs[i] = a.strs[i] & b.strs[i]
    else: fail("no arithmetic on " & $a.kind)

proc reduce(op: Op, x: Column, g: Groups): Column =
  let n = g.first.len
  var seen = newSeq[int](n)
  for i in 0 ..< x.len:
    if not x.miss(i): inc seen[g.ids[i]]
  case op
  of oCount: result = column(seen)
  of oSum, oMean:
    if op == oSum and x.kind in {kInt, kBool}:
      result = blank(kInt, n)
      for i in 0 ..< x.len:
        if not x.miss(i):
          result.ints[g.ids[i]] += (if x.kind == kInt: x.ints[i] else: ord(x.bools[i]))
    else:
      let c = asFloat(x)
      result = blank(kFloat, n)
      for i in 0 ..< c.len:
        if not c.miss(i): result.floats[g.ids[i]] += c.floats[i]
      if op == oMean:
        for k in 0 ..< n:
          if seen[k] == 0: result.setMiss(k)
          else: result.floats[k] = result.floats[k] / float(seen[k])
  else:
    var best = newSeq[int](n)
    for k in 0 ..< n: best[k] = -1
    for i in 0 ..< x.len:
      if not x.miss(i):
        let k = g.ids[i]
        if best[k] < 0: best[k] = i
        else:
          let c = compare(x, x, i, best[k])
          if (op == oMin and c < 0) or (op == oMax and c > 0): best[k] = i
    result = x.take(best)

proc eval(e: Expr, look: Lookup, g: Groups): Part =
  case e.op
  of oCol: result = Part(level: lRow, c: look(e.name))
  of oInt: result = Part(level: lOne, c: column(@[e.i]))
  of oFloat: result = Part(level: lOne, c: column(@[e.f]))
  of oBool: result = Part(level: lOne, c: column(@[e.i != 0]))
  of oStr: result = Part(level: lOne, c: column(@[e.name]))
  of oNot, oIsNull:
    let a = eval(e.args[0], look, g)
    let c = blank(kBool, a.c.len)
    for i in 0 ..< c.len:
      if e.op == oIsNull: c.bools[i] = a.c.miss(i)
      elif a.c.miss(i): c.setMiss(i)
      else: c.bools[i] = not a.c.bools[i]
    result = Part(level: a.level, c: c)
  of oLen:
    var n = newSeq[int](g.first.len)
    for k in g.ids: inc n[k]
    result = Part(level: lGroup, c: column(n))
  of oSum .. oCount:
    let a = eval(e.args[0], look, g)
    result = Part(level: lGroup, c: reduce(e.op, spread(a, lRow, g), g))
  of oOver:
    let own = groupsOf(@[look(e.args[1].name)], g.ids.len)
    let a = eval(e.args[0], look, own)
    result = Part(level: lRow, c: spread(a, lRow, own))
  else:
    let a = eval(e.args[0], look, g)
    let b = eval(e.args[1], look, g)
    let level = if a.level > b.level: a.level else: b.level
    let x = spread(a, level, g)
    let y = spread(b, level, g)
    if e.op == oFillNull:
      let c = blank(x.kind, x.len)
      let filled = if x.kind == kFloat: asFloat(y) else: y
      for i in 0 ..< c.len:
        if x.kind == kInt: c.ints[i] = if x.miss(i): filled.ints[i] else: x.ints[i]
        elif x.kind == kFloat: c.floats[i] = if x.miss(i): filled.floats[i] else: x.floats[i]
        else: fail("fillNull here is for numbers")
      result = Part(level: level, c: c)
    else: result = Part(level: level, c: binary(e.op, x, y))

type Columns* = object
  names*: seq[string]
  data*: seq[Column]
  len*: int

proc runRows*(exprs: seq[Expr], look: Lookup, n: int): Columns =
  ## `withColumns`: a value for each row.
  let g = oneGroup(n)
  result = Columns(len: n)
  for e in exprs:
    result.names.add outName(e)
    result.data.add spread(eval(e, look, g), lRow, g)
proc runSelect*(exprs: seq[Expr], look: Lookup, n: int): Columns =
  ## `select`: rows, or one row when every expression is one number.
  let g = oneGroup(n)
  var parts: seq[Part] = @[]
  var rows = false
  for e in exprs:
    let p = eval(e, look, g)
    if p.level == lRow: rows = true
    parts.add p
  result = Columns(len: if rows: n else: 1)
  for k in 0 ..< parts.len:
    result.names.add outName(exprs[k])
    result.data.add spread(parts[k], if rows: lRow else: lGroup, g)
proc runAgg*(keys: seq[string], exprs: seq[Expr], look: Lookup, n: int): Columns =
  var ks: seq[Column] = @[]
  for k in keys: ks.add look(k)
  let g = groupsOf(ks, n)
  result = Columns(len: g.first.len)
  for k in 0 ..< keys.len:
    result.names.add keys[k]
    result.data.add ks[k].take(g.first)
  for e in exprs:
    let p = eval(e, look, g)
    if p.level == lRow: fail("`" & outName(e) & "` gives a value for each row, and agg wants one for each group")
    result.names.add outName(e)
    result.data.add spread(p, lGroup, g)
proc rowsWhere*(e: Expr, look: Lookup, n: int): seq[int] =
  let c = runRows(@[e], look, n).data[0]
  if c.kind != kBool: fail("filter wants a bool")
  result = @[]
  for i in 0 ..< n:
    if not c.miss(i) and c.bools[i]: result.add i
proc rowsSorted*(keys: seq[Column], n: int, descending: bool): seq[int] =
  ## Missing values come first, both ways, as in Polars; rows that tie keep their order.
  result = newSeq[int](n)
  for i in 0 ..< n: result[i] = i
  proc order(i, j: int): int =
    for c in keys:
      let mi = c.miss(i)
      let mj = c.miss(j)
      if mi or mj:
        if mi != mj: return (if mi: -1 else: 1)
      else:
        let r = compare(c, c, i, j)
        if r != 0: return (if descending: -r else: r)
    i - j
  sort(result, order)
proc rowsJoined*(a, b: Column): (seq[int], seq[int]) =
  ## Every pair of rows whose keys are equal; a missing key matches nothing.
  var both = Column(kind: a.kind, len: a.len + b.len)
  if a.kind != b.kind: fail("the two keys are " & $a.kind & " and " & $b.kind)
  both.ints = a.ints & b.ints
  both.floats = a.floats & b.floats
  both.bools = a.bools & b.bools
  both.strs = a.strs & b.strs
  let g = groupsOf(@[both], both.len)
  var right = newSeq[seq[int]](g.first.len)
  for j in 0 ..< b.len:
    if not b.miss(j): right[g.ids[a.len + j]].add j
  result = (newSeq[int](0), newSeq[int](0))
  for i in 0 ..< a.len:
    if not a.miss(i):
      for j in right[g.ids[i]]:
        result[0].add i
        result[1].add j

proc decimals*(x: float): string =
  ## At most three decimals, rounded here, so that C and JavaScript write the same text.
  if x != x: return "NaN"
  let k = floor(abs(x) * 1000 + 0.5)
  let whole = floor(k / 1000)
  var rest = align($int(k - whole * 1000), 3, '0')
  while rest.len > 1 and rest[^1] == '0': rest.setLen(rest.len - 1)
  (if x < 0 and k > 0: "-" else: "") & $int(whole) & "." & rest

proc text*(c: Column, i: int): string =
  if c.miss(i): return "null"
  case c.kind
  of kInt: $c.ints[i]
  of kFloat: decimals(c.floats[i])
  of kBool: (if c.bools[i]: "true" else: "false")
  of kStr: c.strs[i]

proc code*(e: Expr): string =
  ## The expression as a program writes it.
  proc inner(e: Expr): string =
    if e.op in {oAdd .. oOr} and e.alias.len == 0: "(" & code(e) & ")" else: code(e)
  proc flipped(): bool =         # `x > 3` is kept as `3 < x`, and written as it was
    e.args[0].op in {oInt, oFloat} and e.args[1].op notin {oInt, oFloat}
  proc below(sign, other: string): string =
    if flipped(): inner(e.args[1]) & " " & other & " " & inner(e.args[0])
    else: inner(e.args[0]) & " " & sign & " " & inner(e.args[1])
  proc between(sign: string): string = inner(e.args[0]) & " " & sign & " " & inner(e.args[1])
  result =
    case e.op
    of oCol: "col(\"" & e.name & "\")"
    of oInt: $e.i
    of oFloat: decimals(e.f)
    of oBool: (if e.i != 0: "true" else: "false")
    of oStr: "\"" & e.name & "\""
    of oAdd: between("+")
    of oSub: between("-")
    of oMul: between("*")
    of oDiv: between("/")
    of oEq: between("==")
    of oNe: between("!=")
    of oLt: below("<", ">")
    of oLe: below("<=", ">=")
    of oAnd: between("and")
    of oOr: between("or")
    of oNot: "not " & inner(e.args[0])
    of oIsNull: inner(e.args[0]) & ".isNull"
    of oFillNull: inner(e.args[0]) & ".fillNull(" & code(e.args[1]) & ")"
    of oSum: inner(e.args[0]) & ".sum"
    of oMean: inner(e.args[0]) & ".mean"
    of oMin: inner(e.args[0]) & ".min"
    of oMax: inner(e.args[0]) & ".max"
    of oCount: inner(e.args[0]) & ".count"
    of oLen: "len()"
    of oOver: inner(e.args[0]) & ".over(\"" & e.args[1].name & "\")"
  if e.alias.len > 0:
    result = (if e.op in {oAdd .. oNot}: "(" & result & ")" else: result) & ".alias(\"" & e.alias & "\")"
