## Random programs over a random diary of a whale. The same seed gives the same program in C and in JavaScript.
import narwy

type
  Dice = object
    s: int
  Program* = object
    diary*, boats*: Columns
    code*: string
    run*: proc (diary, boats: Frame): Frame

proc roll(d: var Dice, n: int): int =
  ## 0 ..< n. A small generator whose numbers fit a 32-bit integer (Park and Miller's, by Schrage's method).
  d.s = 48271 * (d.s mod 44488) - 3399 * (d.s div 44488)
  if d.s <= 0: d.s += 2147483647
  (d.s div 64) mod n

const seas = ["Baffin", "Kara", "Disko"]

proc diary(d: var Dice; n: int; holes: bool): Columns =
  var day, fish, pod: seq[int]
  var depth: seq[float]
  var sea: seq[string]
  for i in 0 ..< n:
    day.add i + 1
    fish.add d.roll(10)
    depth.add d.roll(40) / 4 - 2
    sea.add seas[d.roll(3)]
    pod.add d.roll(3)
  result = Columns(names: @["day", "fish", "depth", "sea", "pod"], len: n,
    data: @[column(day), column(fish), column(depth), column(sea), column(pod)])
  if holes:
    for k in 1 .. 4:
      for i in 1 ..< n:            # the first row is whole, so every column shows its type
        if d.roll(5) == 0: result.data[k].setMiss(i)

# Two rolls in one expression may happen in either order (C and JavaScript differ), so each roll has a line of its own.
proc number(d: var Dice; deep: int): Expr
template two(make, op: untyped): Expr =
  let a = make(d, deep - 1)
  let b = make(d, deep - 1)
  op(a, b)
proc truth(d: var Dice; deep: int): Expr =
  let kind = d.roll(if deep > 0: 7 else: 4)
  case kind
  of 0: two(number, `<`)
  of 1: two(number, `<=`)
  of 2: col("sea") == seas[d.roll(3)]
  of 3: number(d, deep - 1).isNull
  of 4: two(truth, `and`)
  of 5: two(truth, `or`)
  else: not truth(d, deep - 1)
proc number(d: var Dice; deep: int): Expr =
  let kind = d.roll(if deep > 0: 9 else: 4)
  case kind
  of 0: col("fish")
  of 1: col("depth")
  of 2: col("pod")
  of 3: lit(1 + d.roll(4))
  of 4: two(number, `+`)
  of 5: two(number, `-`)
  of 6: two(number, `*`)
  of 7: number(d, deep - 1) / 2
  else: col("fish").fillNull(7)
proc total(d: var Dice; deep: int): Expr =
  let some = number(d, deep)
  let e = some + col(["fish", "depth", "pod"][d.roll(3)])
  let kind = d.roll(6)             # not inside `case`: nim js 2.4.4 would roll again for every branch it tries
  case kind
  of 0: e.sum
  of 1: e.mean
  of 2: e.min
  of 3: e.max
  of 4: e.count
  else: e.max - e.min

proc invent*(seed: int; small: bool): Program =
  var d = Dice(s: seed * 7919 + 13)
  for k in 1 .. 5: discard d.roll(2)
  let holes = d.roll(3) > 0
  let rows = if small: 3 + d.roll(4) else: 1 + d.roll(30)
  let deep = if small: 1 + d.roll(2) else: 3
  let mine = diary(d, rows, holes)
  let boatRows = if small: 3 else: 1 + d.roll(12)
  result = Program(diary: mine, boats: diary(d, boatRows, holes))
  let kind = d.roll(6)             # not inside `case`: nim js 2.4.4 would roll again for every branch it tries
  case kind
  of 0:
    let e = number(d, deep).alias("new")
    result.code = "diary.withColumns(" & code(e) & ")"
    result.run = proc (f, g: Frame): Frame = f.withColumns(e)
  of 1:
    let e = (col("fish") - total(d, deep - 1).over("sea")).alias("new")
    result.code = "diary.withColumns(" & code(e) & ")"
    result.run = proc (f, g: Frame): Frame = f.withColumns(e)
  of 2:
    let e = truth(d, deep)
    result.code = "diary.filter(" & code(e) & ")"
    result.run = proc (f, g: Frame): Frame = f.filter(e)
  of 3:
    let down = d.roll(2) == 0
    result.code = "diary." & (if down: "sortDown" else: "sort") & "(\"sea\", \"depth\")"
    result.run = proc (f, g: Frame): Frame = (if down: f.sortDown("sea", "depth") else: f.sort("sea", "depth"))
  of 4:
    let a = total(d, deep).alias("a")
    let b = total(d, deep - 1).alias("b")
    result.code = "diary.groupBy(\"sea\")\n  .agg(" & code(a) & ",\n       " & code(b) & ", len())\n  .sort(\"sea\")"
    result.run = proc (f, g: Frame): Frame = f.groupBy("sea").agg(a, b, len()).sort("sea")
  else:
    result.code = "diary.select(col(\"day\"), col(\"pod\"))\n  .join(boats.select(col(\"pod\"), col(\"day\").alias(\"boat\")), \"pod\")\n  .sort(\"day\", \"boat\")"
    result.run = proc (f, g: Frame): Frame =
      f.select(col("day"), col("pod")).join(g.select(col("pod"), col("day").alias("boat")), "pod").sort("day", "boat")
