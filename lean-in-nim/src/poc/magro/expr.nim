## magro/expr: the terms of Lean's type theory, as the kernel sees them.
## Universe levels, expressions (de Bruijn indices for bound variables, free variables for the
## ones we opened), and the few operations on them every other module needs.
import std/[strutils, hashes, tables]
import bigints

type
  CheckError* = object of CatchableError   ## the input is wrong: the checker rejects it
  Decline* = object of CatchableError      ## the input uses something magro does not handle

  LevelKind* = enum lkZero, lkSucc, lkMax, lkIMax, lkParam
  Level* = ref object
    case kind*: LevelKind
    of lkZero: discard
    of lkSucc: l*: Level
    of lkMax, lkIMax: a*, b*: Level
    of lkParam: name*: string

  ExprKind* = enum eBVar, eFVar, eSort, eConst, eApp, eLam, ePi, eLet, eNat, eStr, eProj
  Expr* = ref object
    uid: int                      ## identity for hash tables, given on first use
    lbr*: int                     ## loose bound variable range: no bvar >= lbr is loose
    case kind*: ExprKind
    of eBVar: idx*: int
    of eFVar: fid*: int
    of eSort: lvl*: Level
    of eConst:
      cname*: string
      lvls*: seq[Level]
    of eApp: fn*, arg*: Expr
    of eLam, ePi, eLet:
      bname*: string
      btype*, body*: Expr
      val*: Expr                  ## the value, for eLet
    of eNat: nat*: BigInt
    of eStr: str*: string
    of eProj:
      sname*: string
      pidx*: int
      struct*: Expr

proc reject*(msg: string) {.noreturn.} = raise newException(CheckError, msg)
proc decline*(msg: string) {.noreturn.} = raise newException(Decline, msg)

# ------------------------------------------------------------------ levels
let lzero* = Level(kind: lkZero)
proc succ*(l: Level): Level = Level(kind: lkSucc, l: l)
proc lmax*(a, b: Level): Level = Level(kind: lkMax, a: a, b: b)
proc limax*(a, b: Level): Level = Level(kind: lkIMax, a: a, b: b)
proc lparam*(n: string): Level = Level(kind: lkParam, name: n)

proc `$`*(l: Level): string =
  case l.kind
  of lkZero: "0"
  of lkSucc:
    var k = 1
    var x = l.l
    while x.kind == lkSucc: inc k; x = x.l
    if x.kind == lkZero: $k else: $x & "+" & $k
  of lkMax: "max " & $l.a & " " & $l.b
  of lkIMax: "imax " & $l.a & " " & $l.b
  of lkParam: l.name

proc `==`*(a, b: Level): bool =
  if system.`==`(a, b): return true
  if a.isNil or b.isNil or a.kind != b.kind: return false
  case a.kind
  of lkZero: true
  of lkSucc: a.l == b.l
  of lkMax, lkIMax: a.a == b.a and a.b == b.b
  of lkParam: a.name == b.name

proc substLevel*(l: Level, s: Table[string, Level]): Level =
  case l.kind
  of lkZero: l
  of lkSucc: succ(substLevel(l.l, s))
  of lkMax: lmax(substLevel(l.a, s), substLevel(l.b, s))
  of lkIMax: limax(substLevel(l.a, s), substLevel(l.b, s))
  of lkParam: s.getOrDefault(l.name, l)

proc params*(l: Level, acc: var seq[string]) =
  case l.kind
  of lkZero: discard
  of lkSucc: params(l.l, acc)
  of lkMax, lkIMax: params(l.a, acc); params(l.b, acc)
  of lkParam:
    if l.name notin acc: acc.add l.name

proc neverZero*(l: Level): bool =
  ## true when l is at least 1 for every value of its parameters
  case l.kind
  of lkZero, lkParam: false
  of lkSucc: true
  of lkMax: neverZero(l.a) or neverZero(l.b)
  of lkIMax: neverZero(l.b)

proc isZero*(l: Level): bool =
  ## true when l is 0 for every value of its parameters
  case l.kind
  of lkZero: true
  of lkSucc, lkParam: false
  of lkMax: isZero(l.a) and isZero(l.b)
  of lkIMax: isZero(l.b)

proc undecided(l: Level): Level =
  ## an `imax a b` inside l whose b is neither surely 0 nor surely positive
  case l.kind
  of lkZero, lkParam: nil
  of lkSucc: undecided(l.l)
  of lkMax:
    let x = undecided(l.a)
    if x != nil: x else: undecided(l.b)
  of lkIMax:
    let x = undecided(l.a)
    if x != nil: return x
    let y = undecided(l.b)
    if y != nil: return y
    if not neverZero(l.b) and not isZero(l.b): l else: nil

proc pivot(l: Level): string =
  ## a parameter that decides whether l is zero
  case l.kind
  of lkParam: l.name
  of lkSucc, lkZero: ""
  of lkMax:
    if not neverZero(l.a) and not isZero(l.a): pivot(l.a) else: pivot(l.b)
  of lkIMax: pivot(l.b)

proc noIMax(l: Level): Level =
  ## once every imax is decided: imax a b is 0 when b is 0, max a b otherwise
  case l.kind
  of lkZero, lkParam: l
  of lkSucc: succ(noIMax(l.l))
  of lkMax: lmax(noIMax(l.a), noIMax(l.b))
  of lkIMax:
    if isZero(l.b): lzero else: lmax(noIMax(l.a), noIMax(l.b))

type Term = tuple[p: string, k: int]   ## p + k, or just k when p is ""

proc terms(l: Level, k: int, acc: var seq[Term]) =
  case l.kind
  of lkZero: acc.add ("", k)
  of lkParam: acc.add (l.name, k)
  of lkSucc: terms(l.l, k + 1, acc)
  of lkMax: terms(l.a, k, acc); terms(l.b, k, acc)
  of lkIMax: doAssert false

proc leqNoIMax(a, b: Level): bool =
  var ta, tb: seq[Term]
  terms(a, 0, ta); terms(b, 0, tb)
  for x in ta:
    var ok = false
    for y in tb:
      if (x.p == "" and x.k <= y.k) or (x.p != "" and x.p == y.p and x.k <= y.k):
        ok = true; break
    if not ok: return false
  true

proc leq*(a, b: Level): bool =
  ## a <= b for every value of the parameters. Complete: an undecided `imax` splits its
  ## parameter p into the cases p = 0 and p = p'+1 (and p' is called p again).
  var u = undecided(a)
  if u == nil: u = undecided(b)
  if u == nil: return leqNoIMax(noIMax(a), noIMax(b))
  let p = pivot(u.b)
  doAssert p != ""
  let z = {p: lzero}.toTable
  let s = {p: succ(lparam(p))}.toTable
  leq(substLevel(a, z), substLevel(b, z)) and leq(substLevel(a, s), substLevel(b, s))

proc levelEq*(a, b: Level): bool = a == b or (leq(a, b) and leq(b, a))

# ------------------------------------------------------------------ expressions
proc bvar*(i: int): Expr = Expr(kind: eBVar, idx: i, lbr: i + 1)
proc fvar*(id: int): Expr = Expr(kind: eFVar, fid: id)
proc sort*(l: Level): Expr = Expr(kind: eSort, lvl: l)
proc cnst*(n: string, ls: seq[Level] = @[]): Expr = Expr(kind: eConst, cname: n, lvls: ls)
proc app*(f, a: Expr): Expr = Expr(kind: eApp, fn: f, arg: a, lbr: max(f.lbr, a.lbr))
proc app*(f: Expr, args: openArray[Expr]): Expr =
  result = f
  for a in args: result = app(result, a)
proc lam*(n: string, t, b: Expr): Expr =
  Expr(kind: eLam, bname: n, btype: t, body: b, lbr: max(t.lbr, b.lbr - 1))
proc pi*(n: string, t, b: Expr): Expr =
  Expr(kind: ePi, bname: n, btype: t, body: b, lbr: max(t.lbr, b.lbr - 1))
proc letE*(n: string, t, v, b: Expr): Expr =
  Expr(kind: eLet, bname: n, btype: t, val: v, body: b, lbr: max(max(t.lbr, v.lbr), b.lbr - 1))
proc natLit*(n: BigInt): Expr = Expr(kind: eNat, nat: n)
proc strLit*(s: string): Expr = Expr(kind: eStr, str: s)
proc proj*(s: string, i: int, e: Expr): Expr = Expr(kind: eProj, sname: s, pidx: i, struct: e, lbr: e.lbr)

proc `$`*(e: Expr): string =
  case e.kind
  of eBVar: "#" & $e.idx
  of eFVar: "x" & $e.fid
  of eSort:
    if e.lvl.kind == lkZero: "Prop" else: "Sort " & $e.lvl
  of eConst:
    if e.lvls.len == 0: e.cname else: e.cname & ".{" & e.lvls.join(", ") & "}"
  of eApp: "(" & $e.fn & " " & $e.arg & ")"
  of eLam: "(fun " & e.bname & " : " & $e.btype & " => " & $e.body & ")"
  of ePi:
    if e.body.lbr == 0 or e.body.lbr <= 0: "(" & $e.btype & " → " & $e.body & ")"
    else: "((" & e.bname & " : " & $e.btype & ") → " & $e.body & ")"
  of eLet: "(let " & e.bname & " := " & $e.val & "; " & $e.body & ")"
  of eNat: $e.nat
  of eStr: "\"" & e.str & "\""
  of eProj: $e.struct & "." & $(e.pidx + 1)

proc eqv*(a, b: Expr): bool =
  ## alpha equivalence: the same term, whatever the binder names
  if a == b: return true      # the same node (Expr has no `==` of its own: this is identity)
  if a.kind != b.kind: return false
  case a.kind
  of eBVar: a.idx == b.idx
  of eFVar: a.fid == b.fid
  of eSort: a.lvl == b.lvl
  of eConst: a.cname == b.cname and a.lvls == b.lvls
  of eApp: eqv(a.fn, b.fn) and eqv(a.arg, b.arg)
  of eLam, ePi: eqv(a.btype, b.btype) and eqv(a.body, b.body)
  of eLet: eqv(a.btype, b.btype) and eqv(a.val, b.val) and eqv(a.body, b.body)
  of eNat: a.nat == b.nat
  of eStr: a.str == b.str
  of eProj: a.pidx == b.pidx and a.sname == b.sname and eqv(a.struct, b.struct)

proc instantiate*(e: Expr, v: Expr, depth = 0): Expr =
  ## replace bound variable `depth` by the closed term v (one binder opened)
  if e.lbr <= depth: return e
  case e.kind
  of eBVar:
    if e.idx == depth: v elif e.idx > depth: bvar(e.idx - 1) else: e
  of eApp: app(instantiate(e.fn, v, depth), instantiate(e.arg, v, depth))
  of eLam: lam(e.bname, instantiate(e.btype, v, depth), instantiate(e.body, v, depth + 1))
  of ePi: pi(e.bname, instantiate(e.btype, v, depth), instantiate(e.body, v, depth + 1))
  of eLet: letE(e.bname, instantiate(e.btype, v, depth), instantiate(e.val, v, depth),
                instantiate(e.body, v, depth + 1))
  of eProj: proj(e.sname, e.pidx, instantiate(e.struct, v, depth))
  else: e

proc hasFVar(e: Expr, id: int): bool =
  case e.kind
  of eFVar: e.fid == id
  of eApp: hasFVar(e.fn, id) or hasFVar(e.arg, id)
  of eLam, ePi: hasFVar(e.btype, id) or hasFVar(e.body, id)
  of eLet: hasFVar(e.btype, id) or hasFVar(e.val, id) or hasFVar(e.body, id)
  of eProj: hasFVar(e.struct, id)
  else: false

proc abstract*(e: Expr, id: int, depth = 0): Expr =
  ## the inverse: free variable id becomes the bound variable of a new binder
  if not hasFVar(e, id): return e
  case e.kind
  of eFVar: bvar(depth)
  of eApp: app(abstract(e.fn, id, depth), abstract(e.arg, id, depth))
  of eLam: lam(e.bname, abstract(e.btype, id, depth), abstract(e.body, id, depth + 1))
  of ePi: pi(e.bname, abstract(e.btype, id, depth), abstract(e.body, id, depth + 1))
  of eLet: letE(e.bname, abstract(e.btype, id, depth), abstract(e.val, id, depth),
                abstract(e.body, id, depth + 1))
  of eProj: proj(e.sname, e.pidx, abstract(e.struct, id, depth))
  else: e

proc substLevels*(e: Expr, s: Table[string, Level]): Expr =
  if s.len == 0: return e
  case e.kind
  of eSort: sort(substLevel(e.lvl, s))
  of eConst:
    var ls: seq[Level]
    for l in e.lvls: ls.add substLevel(l, s)
    cnst(e.cname, ls)
  of eApp: app(substLevels(e.fn, s), substLevels(e.arg, s))
  of eLam: lam(e.bname, substLevels(e.btype, s), substLevels(e.body, s))
  of ePi: pi(e.bname, substLevels(e.btype, s), substLevels(e.body, s))
  of eLet: letE(e.bname, substLevels(e.btype, s), substLevels(e.val, s), substLevels(e.body, s))
  of eProj: proj(e.sname, e.pidx, substLevels(e.struct, s))
  else: e

proc getAppFn*(e: Expr): Expr =
  result = e
  while result.kind == eApp: result = result.fn

proc getAppArgs*(e: Expr): seq[Expr] =
  var x = e
  while x.kind == eApp:
    result.add x.arg
    x = x.fn
  for i in 0 ..< result.len div 2: swap(result[i], result[result.len - 1 - i])

proc mentions*(e: Expr, name: string): bool =
  case e.kind
  of eConst: e.cname == name
  of eApp: mentions(e.fn, name) or mentions(e.arg, name)
  of eLam, ePi: mentions(e.btype, name) or mentions(e.body, name)
  of eLet: mentions(e.btype, name) or mentions(e.val, name) or mentions(e.body, name)
  of eProj: mentions(e.struct, name)
  else: false

var uids = 0
proc hash*(e: Expr): Hash =
  ## identity hash (works with `nim js` too, where there are no pointers)
  if e.uid == 0:
    inc uids
    e.uid = uids
  hash(e.uid)
