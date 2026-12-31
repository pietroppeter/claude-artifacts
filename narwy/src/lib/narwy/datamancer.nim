## Datamancer behind narwy: it hands its columns over and takes columns back. The verbs are narwy's.
import std/sequtils
import pkg/datamancer as dm
import ../narwy

type DatamancerFrame* = ref object of Frame
  native*: dm.DataFrame

proc fromNative*(df: dm.DataFrame): narwy.Frame = DatamancerFrame(native: df)
proc toNative*(f: narwy.Frame, T: typedesc[dm.DataFrame]): dm.DataFrame = DatamancerFrame(f).native

method names*(f: DatamancerFrame): seq[string] = f.native.getKeys
method height*(f: DatamancerFrame): int = f.native.len
method column*(f: DatamancerFrame, name: string): core.Column =
  let c = f.native[name]
  if f.native.len == 0:          # Arraymancer's empty tensor has no rank, and toSeq1D refuses it
    return case c.kind
      of colFloat: column(newSeq[float]())
      of colBool: column(newSeq[bool]())
      of colString: column(newSeq[string]())
      else: column(newSeq[int]())
  case c.kind
  of colInt: column(c.iCol.toSeq1D)
  of colFloat: column(c.fCol.toSeq1D)
  of colBool: column(c.bCol.toSeq1D)
  of colString: column(c.sCol.toSeq1D)
  of colObject, colConstant:
    let v = c.toTensor(Value).toSeq1D
    var kind = VNull
    for x in v:
      if x.kind != VNull:
        if kind == VNull: kind = x.kind
        elif kind != x.kind:
          if {kind, x.kind} == {VInt, VFloat}: kind = VFloat
          else: fail("column " & name & " mixes " & $kind & " and " & $x.kind)
    let made = case kind
      of VInt: column(v.mapIt(if it.kind == VNull: 0 else: it.toInt))
      of VFloat: column(v.mapIt(if it.kind == VNull: 0.0 else: it.toFloat))
      of VBool: column(v.mapIt(if it.kind == VNull: false else: it.toBool))
      else: column(v.mapIt(if it.kind == VNull: "" else: it.toStr))
    for i in 0 ..< v.len:
      if v[i].kind == VNull: made.setMiss(i)
    made
  else: (fail("a column of " & $c.kind); nil)
method build*(f: DatamancerFrame, c: Columns): narwy.Frame =
  var df = dm.newDataFrame(c.names.len)
  for k in 0 ..< c.names.len:
    let x = c.data[k]
    template native(s) =
      if x.missing.anyIt(it):
        var v = newSeq[Value](x.len)
        for i in 0 ..< x.len: v[i] = if x.missing[i]: null() else: %~ s[i]
        df[c.names[k]] = toColumn(v)
      else: df[c.names[k]] = toColumn(s)
    case x.kind
    of kInt: native(x.ints)
    of kFloat: native(x.floats)
    of kBool: native(x.bools)
    of kStr: native(x.strs)
  df.len = c.len
  DatamancerFrame(native: df)
