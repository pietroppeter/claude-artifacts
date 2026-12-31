## nanuq behind narwy: a query is translated, and Polars runs it.
import std/options
from pkg/nanuq as nq import nil
import ../narwy

type NanuqFrame* = ref object of Frame
  native*: nq.DataFrame

proc fromNative*(df: nq.DataFrame): Frame = NanuqFrame(native: df)
proc toNative*(f: Frame, T: typedesc[nq.DataFrame]): nq.DataFrame = NanuqFrame(f).native

proc bare(e: Expr): nq.Expr
proc query*(e: Expr): nq.Expr =
  if e.alias.len > 0: nq.alias(bare(e), e.alias) else: bare(e)
proc bare(e: Expr): nq.Expr =
  template a: nq.Expr = query(e.args[0])
  template b: nq.Expr = query(e.args[1])
  case e.op
  of oCol: nq.`()`(nq.col, e.name)
  of oInt: nq.lit(e.i)
  of oFloat: nq.lit(e.f)
  of oBool: nq.lit(e.i != 0)
  of oStr: nq.lit(e.name)
  of oAdd: nq.`+`(a, b)
  of oSub: nq.`-`(a, b)
  of oMul: nq.`*`(a, b)
  of oDiv: nq.`/`(a, b)
  of oEq: nq.`==`(a, b)
  of oNe: nq.`!=`(a, b)
  of oLt: nq.`<`(a, b)
  of oLe: nq.`<=`(a, b)
  of oAnd: nq.`and`(a, b)
  of oOr: nq.`or`(a, b)
  of oNot: nq.`not`(a)
  of oIsNull: nq.isNull(a)
  of oFillNull: nq.fillNull(a, b)
  of oSum: nq.sum(a)
  of oMean: nq.mean(a)
  of oMin: nq.min(a)
  of oMax: nq.max(a)
  of oCount: nq.count(a)
  of oLen: nq.len()
  of oOver: nq.over(a, e.args[1].name)
proc queries(e: seq[Expr]): seq[nq.Expr] =
  for x in e: result.add query(x)
proc wrap(f: nq.DataFrame): Frame = NanuqFrame(native: f)

method names*(f: NanuqFrame): seq[string] = nq.columns(f.native)
method height*(f: NanuqFrame): int = nq.height(f.native)
method column*(f: NanuqFrame, name: string): Column =
  let t = nq.dtype(f.native, name)
  template take(T, zero) =
    let v = nq.toList(f.native, name, Option[T])
    var s = newSeq[T](v.len)
    for i in 0 ..< v.len: s[i] = if v[i].isSome: v[i].get else: zero
    result = column(s)
    for i in 0 ..< v.len:
      if v[i].isNone: result.setMiss(i)
  if nq.isInteger(t): take(int, 0)
  elif nq.isFloat(t): take(float, 0.0)
  elif t.kind == nq.DataTypeKind.Boolean: take(bool, false)
  else: take(string, "")
method build*(f: NanuqFrame, c: Columns): Frame =
  var made: seq[nq.Series]
  for k, x in c.data:
    template series(v, T) =
      var cells = newSeq[Option[T]](x.len)
      for i in 0 ..< x.len: cells[i] = if x.miss(i): none(T) else: some(v[i])
      made.add nq.series(c.names[k], cells)
    case x.kind
    of kInt: series(x.ints, int)
    of kFloat: series(x.floats, float)
    of kBool: series(x.bools, bool)
    of kStr: series(x.strs, string)
  NanuqFrame(native: nq.newDataFrame(made))
method doSelect*(f: NanuqFrame, e: seq[Expr]): Frame = wrap nq.select(f.native, queries(e))
method doWithColumns*(f: NanuqFrame, e: seq[Expr]): Frame = wrap nq.withColumns(f.native, queries(e))
method doFilter*(f: NanuqFrame, e: Expr): Frame = wrap nq.filter(f.native, query(e))
method doSort*(f: NanuqFrame, by: seq[string], descending: bool): Frame =
  var down = newSeq[bool](by.len)
  for d in down.mitems: d = descending
  wrap nq.sort(f.native, by, descending = down, maintainOrder = true)
method doAgg*(f: NanuqFrame, by: seq[string], e: seq[Expr]): Frame =
  wrap nq.agg(nq.groupBy(f.native, by), queries(e))
method doJoin*(f: NanuqFrame, other: Frame, on: string): Frame =
  wrap nq.join(f.native, NanuqFrame(other).native, [on])
