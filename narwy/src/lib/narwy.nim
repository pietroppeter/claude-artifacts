## A trial of narwy: the frame a program sees, and its own backend.
import narwy/core
export core

type
  Frame* = ref object of RootObj       ## a backend inherits it
  Plain* = ref object of Frame         ## narwy's own backend
    cols*: Columns
  Grouped* = object
    frame: Frame
    by: seq[string]

# ---- what a backend answers: three requests...
method names*(f: Frame): seq[string] {.base.} = (fail("no names"); @[])
method column*(f: Frame, name: string): Column {.base.} = (fail("no column"); nil)
method build*(f: Frame, c: Columns): Frame {.base.} = (fail("no build"); nil)   # a frame of the same library

method names*(f: Plain): seq[string] = f.cols.names
method column*(f: Plain, name: string): Column =
  for k in 0 ..< f.cols.names.len:
    if f.cols.names[k] == name: return f.cols.data[k]
  fail("no column named " & name)
method build*(f: Plain, c: Columns): Frame = Plain(cols: c)

method height*(f: Frame): int {.base.} = f.column(f.names[0]).len
method height*(f: Plain): int = f.cols.len

# ---- ... and the verbs, written once with them; a backend may answer a verb itself
proc look(f: Frame): Lookup = (proc(name: string): Column = f.column(name))
proc takeRows(f: Frame, at: seq[int]): Columns =
  result = Columns(names: f.names, len: at.len)
  for n in result.names: result.data.add f.column(n).take(at)

method doSelect*(f: Frame, e: seq[Expr]): Frame {.base.} = f.build runSelect(e, f.look, f.height)
method doWithColumns*(f: Frame, e: seq[Expr]): Frame {.base.} =
  let made = runRows(e, f.look, f.height)
  var all = Columns(names: f.names, len: f.height)
  for n in all.names: all.data.add f.column(n)
  for k in 0 ..< made.names.len:
    let at = all.names.find(made.names[k])
    if at >= 0: all.data[at] = made.data[k]
    else:
      all.names.add made.names[k]
      all.data.add made.data[k]
  f.build all
method doFilter*(f: Frame, e: Expr): Frame {.base.} = f.build f.takeRows(rowsWhere(e, f.look, f.height))
method doSort*(f: Frame, by: seq[string], descending: bool): Frame {.base.} =
  var keys: seq[Column] = @[]
  for b in by: keys.add f.column(b)
  f.build f.takeRows(rowsSorted(keys, f.height, descending))
method doAgg*(f: Frame, by: seq[string], e: seq[Expr]): Frame {.base.} = f.build runAgg(by, e, f.look, f.height)
method doJoin*(f, other: Frame, on: string): Frame {.base.} =
  let (l, r) = rowsJoined(f.column(on), other.column(on))
  var all = f.takeRows(l)
  for n in other.names:
    if n != on:
      all.names.add n
      all.data.add other.column(n).take(r)
  f.build all

proc select*(f: Frame, e: varargs[Expr]): Frame = f.doSelect(@e)
proc withColumns*(f: Frame, e: varargs[Expr]): Frame = f.doWithColumns(@e)
proc filter*(f: Frame, e: Expr): Frame = f.doFilter(e)
proc sort*(f: Frame, by: varargs[string]): Frame = f.doSort(@by, false)
proc sortDown*(f: Frame, by: varargs[string]): Frame = f.doSort(@by, true)
proc groupBy*(f: Frame, by: varargs[string]): Grouped = Grouped(frame: f, by: @by)
proc agg*(g: Grouped, e: varargs[Expr]): Frame = g.frame.doAgg(g.by, @e)
proc join*(f, other: Frame, on: string): Frame = f.doJoin(other, on)

proc plain*(names: openArray[string], data: openArray[Column]): Frame =
  Plain(cols: Columns(names: @names, data: @data, len: data[0].len))

proc `$`*(f: Frame): string =
  result = ""
  let ns = f.names
  var cs: seq[Column] = @[]
  for n in ns:
    let c = f.column(n)
    cs.add c
    result.add n & ":" & $c.kind & "\t"
  for i in 0 ..< f.height:
    result.add "\n"
    for c in cs: result.add c.text(i) & "\t"
  result.add "\n"
