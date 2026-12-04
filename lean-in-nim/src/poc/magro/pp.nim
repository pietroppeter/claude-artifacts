## magro/pp: print terms the way Lean would, more or less: binder names instead of de Bruijn
## indices, `→` when a binder is not used, `∧` for And, names for free variables.
import std/[tables, strutils]
import bigints
import expr

proc usesBVar(e: Expr, i: int): bool =
  if e.lbr <= i: return false
  case e.kind
  of eBVar: e.idx == i
  of eApp: usesBVar(e.fn, i) or usesBVar(e.arg, i)
  of eLam, ePi: usesBVar(e.btype, i) or usesBVar(e.body, i + 1)
  of eLet: usesBVar(e.btype, i) or usesBVar(e.val, i) or usesBVar(e.body, i + 1)
  of eProj: usesBVar(e.struct, i)
  else: false

proc pp*(e: Expr, fv: Table[int, string] = initTable[int, string](), bound: seq[string] = @[], prec = 0): string =
  ## prec: 0 anywhere, 1 left of an arrow, 2 left of ∧, 3 argument of an application
  template paren(p: int, s: string): string = (if prec >= p: "(" & s & ")" else: s)
  case e.kind
  of eBVar: (if e.idx < bound.len: bound[bound.len - 1 - e.idx] else: "#" & $e.idx)
  of eFVar: fv.getOrDefault(e.fid, "x" & $e.fid)
  of eSort: (if e.lvl.kind == lkZero: "Prop" elif e.lvl.kind == lkSucc and e.lvl.l.kind == lkZero: "Type" else: "Sort " & $e.lvl)
  of eConst: (if e.lvls.len == 0: e.cname else: e.cname & ".{" & e.lvls.join(", ") & "}")
  of eApp:
    let f = e.getAppFn
    let args = e.getAppArgs
    if f.kind == eConst and f.cname in ["And", "Or"] and args.len == 2:
      let op = if f.cname == "And": " ∧ " else: " ∨ "
      return paren(2, pp(args[0], fv, bound, 2) & op & pp(args[1], fv, bound, 1))
    var parts = @[pp(f, fv, bound, 3)]
    for a in args: parts.add pp(a, fv, bound, 3)
    paren(3, parts.join(" "))
  of eLam:
    var b = bound
    var x = e
    var s = "fun"
    while x.kind == eLam:
      s.add " (" & x.bname & " : " & pp(x.btype, fv, b) & ")"
      b.add x.bname
      x = x.body
    paren(1, s & " => " & pp(x, fv, b))
  of ePi:
    if not usesBVar(e.body, 0):
      return paren(1, pp(e.btype, fv, bound, 1) & " → " & pp(e.body, fv, bound & "_", 0))
    var b = bound
    var x = e
    var groups: seq[(seq[string], string)]
    while x.kind == ePi and usesBVar(x.body, 0):
      let t = pp(x.btype, fv, b)
      if groups.len > 0 and groups[^1][1] == t:
        groups[^1][0].add x.bname
      else: groups.add (@[x.bname], t)
      b.add x.bname
      x = x.body
    var s = "∀"
    for (ns, t) in groups: s.add " (" & ns.join(" ") & " : " & t & ")"
    paren(1, s & ", " & pp(x, fv, b))
  of eLet: paren(1, "let " & e.bname & " := " & pp(e.val, fv, bound) & "; " & pp(e.body, fv, bound & e.bname))
  of eNat: $e.nat
  of eStr: "\"" & e.str & "\""
  of eProj: pp(e.struct, fv, bound, 3) & "." & $(e.pidx + 1)
