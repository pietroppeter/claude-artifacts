## magro/check: the type checker. `infer` finds the type of a term (checking it on the way),
## `whnf` reduces a term until its head is visible, `isDefEq` decides definitional equality.
## Together they are what "the kernel" means: everything else in Lean only produces terms.
import std/[tables, options]
import bigints
import expr, env, pp
let zero = initBigInt(0)
let one = initBigInt(1)

type
  Local = object
    name: string
    typ: Expr
    value: Expr               ## nil unless the local is a `let`
  Checker* = object
    env*: ptr Env
    locals: Table[int, Local]
    lparams*: seq[string]     ## the level parameters of the declaration being checked
    inferCache: Table[Expr, Expr]
    whnfCache: Table[Expr, Expr]
    fuel*: int

var fresh = 0

proc newChecker*(env: var Env, lparams: seq[string]): Checker =
  Checker(env: addr env, lparams: lparams, fuel: 2_000_000)

proc tick(c: var Checker) =
  dec c.fuel
  if c.fuel <= 0: decline "out of fuel (the term is too big for this naive checker)"

proc mkLocal*(c: var Checker, name: string, typ: Expr, value: Expr = nil): Expr =
  inc fresh
  c.locals[fresh] = Local(name: name, typ: typ, value: value)
  fvar(fresh)

proc localType*(c: Checker, x: Expr): Expr = c.locals[x.fid].typ

proc mkPi*(c: Checker, xs: openArray[Expr], body: Expr): Expr =
  ## close a telescope: Π (x1 : T1) ... (xn : Tn), body
  result = body
  for i in countdown(xs.high, 0):
    let l = c.locals[xs[i].fid]
    result = pi(l.name, l.typ, abstract(result, xs[i].fid))

proc mkLam*(c: Checker, xs: openArray[Expr], body: Expr): Expr =
  result = body
  for i in countdown(xs.high, 0):
    let l = c.locals[xs[i].fid]
    result = lam(l.name, l.typ, abstract(result, xs[i].fid))

proc lookup*(c: Checker, n: string): ConstInfo =
  if n notin c.env.consts: reject "unknown constant " & n
  c.env.consts[n]

proc instType*(c: Checker, ci: ConstInfo, ls: seq[Level]): Expr =
  if ci.lparams.len != ls.len: reject "wrong number of universe levels for " & ci.name
  var s: Table[string, Level]
  for i, p in ci.lparams: s[p] = ls[i]
  substLevels(ci.typ, s)

proc instValue(ci: ConstInfo, ls: seq[Level]): Expr =
  var s: Table[string, Level]
  for i, p in ci.lparams: s[p] = ls[i]
  substLevels(ci.value, s)

proc checkLevel(c: Checker, l: Level) =
  var ps: seq[string]
  params(l, ps)
  for p in ps:
    if p notin c.lparams: reject "undeclared universe parameter " & p

proc show*(c: Checker, e: Expr): string =
  ## print e with the names of its free variables
  var fv: Table[int, string]
  for id, l in c.locals: fv[id] = l.name
  pp(e, fv)

proc whnf*(c: var Checker, e: Expr): Expr
proc infer*(c: var Checker, e: Expr, inferOnly = false): Expr
proc isDefEq*(c: var Checker, a, b: Expr): bool

proc ensureSort*(c: var Checker, t: Expr): Level =
  let w = c.whnf(t)
  if w.kind != eSort: reject "expected a type, got " & c.show(t)
  w.lvl

proc ensurePi*(c: var Checker, t: Expr): Expr =
  let w = c.whnf(t)
  if w.kind != ePi: reject "expected a function type, got " & c.show(t)
  w

proc isProp*(c: var Checker, t: Expr): bool =
  ## t is a proposition: its type is Prop
  let s = c.whnf(c.infer(t, inferOnly = true))
  s.kind == eSort and s.lvl.isZero

# ------------------------------------------------------------------ reduction
proc natOf(c: var Checker, e: Expr): (bool, BigInt) =
  let w = c.whnf(e)
  if w.kind == eNat: return (true, w.nat)
  if w.kind == eConst and w.cname == "Nat.zero": return (true, zero)
  (false, zero)

proc natToCtor(e: Expr): Expr =
  if e.nat == zero: cnst("Nat.zero") else: app(cnst("Nat.succ"), natLit(e.nat - one))

proc reduceNat(c: var Checker, e: Expr): Expr =
  ## Nat arithmetic on literals is done with big integers, not by unfolding Nat.add.
  ## (The official kernel does the same with GMP: it is part of the trusted code.)
  let f = e.getAppFn
  if f.kind != eConst: return nil
  let args = e.getAppArgs
  if args.len == 1 and f.cname == "Nat.succ":
    let (ok, n) = c.natOf(args[0])
    if ok: return natLit(n + one)
    return nil
  if args.len != 2: return nil
  const binops = ["Nat.add", "Nat.sub", "Nat.mul", "Nat.div", "Nat.mod", "Nat.gcd", "Nat.beq",
                  "Nat.ble", "Nat.pow", "Nat.land", "Nat.lor", "Nat.xor", "Nat.shiftLeft", "Nat.shiftRight"]
  if f.cname notin binops: return nil
  let (oka, a) = c.natOf(args[0])
  if not oka: return nil
  let (okb, b) = c.natOf(args[1])
  if not okb: return nil
  proc boolE(x: bool): Expr = cnst(if x: "Bool.true" else: "Bool.false")
  case f.cname
  of "Nat.add": natLit(a + b)
  of "Nat.sub": natLit(if a < b: zero else: a - b)
  of "Nat.mul": natLit(a * b)
  of "Nat.div": natLit(if b == zero: zero else: a div b)
  of "Nat.mod": natLit(if b == zero: a else: a mod b)
  of "Nat.gcd": natLit(gcd(a, b))
  of "Nat.beq": boolE(a == b)
  of "Nat.ble": boolE(a <= b)
  of "Nat.pow":
    if b > initBigInt(1 shl 24): decline "Nat.pow exponent too large"
    natLit(pow(a, toInt[int](b).get))
  of "Nat.land": natLit(a and b)
  of "Nat.lor": natLit(a or b)
  of "Nat.xor": natLit(a xor b)
  of "Nat.shiftLeft":
    if b > initBigInt(1 shl 24): decline "shift too large"
    natLit(a shl toInt[int](b).get)
  of "Nat.shiftRight":
    if b > initBigInt(1 shl 24): return natLit(zero)
    natLit(a shr toInt[int](b).get)
  else: nil

proc structLike(c: Checker, ind: string): ConstInfo =
  ## the inductive, if it is a structure: one constructor, no indices, not recursive
  if ind notin c.env.consts: return nil
  let ci = c.env.consts[ind]
  if ci.kind == ckInduct and ci.ctors.len == 1 and ci.numIndices == 0 and not ci.isRec: ci else: nil

proc whnfCore*(c: var Checker, e: Expr): Expr

proc toCtorWhenK(c: var Checker, rec: ConstInfo, major: Expr): Expr =
  ## K-like recursors (Eq.rec): any proof of `I params indices` acts as the constructor
  let t = c.whnf(c.infer(major, inferOnly = true))
  let ind = t.getAppFn
  if ind.kind != eConst or ind.cname notin c.env.consts: return major
  let ici = c.env.consts[ind.cname]
  if ici.kind != ckInduct or ici.ctors.len != 1: return major
  let args = t.getAppArgs
  let ctorApp = app(cnst(ici.ctors[0], ind.lvls), args[0 ..< ici.numParams])
  let ct = c.infer(ctorApp, inferOnly = true)
  if c.isDefEq(t, ct): ctorApp else: major

proc toCtorWhenStruct(c: var Checker, major: Expr): Expr =
  ## structure eta for the recursor: x becomes ⟨x.1, ..., x.n⟩
  let t = c.whnf(c.infer(major, inferOnly = true))
  let ind = t.getAppFn
  if ind.kind != eConst: return major
  let ici = c.structLike(ind.cname)
  if ici == nil or c.isProp(t): return major
  let ctor = c.lookup(ici.ctors[0])
  result = app(cnst(ctor.name, ind.lvls), t.getAppArgs[0 ..< ici.numParams])
  for i in 0 ..< ctor.numFields: result = app(result, proj(ici.name, i, major))

proc iota(c: var Checker, rec: ConstInfo, f: Expr, args: seq[Expr]): Expr =
  let majorIdx = rec.rParams + rec.numMotives + rec.numMinors + rec.rIndices
  if args.len <= majorIdx: return nil
  var major = c.whnf(args[majorIdx])
  if major.kind == eNat: major = natToCtor(major)
  if rec.k: major = c.toCtorWhenK(rec, major)
  var mf = major.getAppFn
  if mf.kind != eConst or mf.cname notin c.env.consts or c.env.consts[mf.cname].kind != ckCtor:
    major = c.toCtorWhenStruct(major)
    mf = major.getAppFn
  if mf.kind != eConst: return nil
  for r in rec.rules:
    if r.ctor == mf.cname:
      let margs = major.getAppArgs
      if margs.len != r.nfields + c.env.consts[r.ctor].cParams: return nil
      var s: Table[string, Level]
      for i, p in rec.lparams: s[p] = f.lvls[i]
      var res = substLevels(r.rhs, s)
      res = app(res, args[0 ..< rec.rParams + rec.numMotives + rec.numMinors])
      res = app(res, margs[margs.len - r.nfields .. ^1])
      return app(res, args[majorIdx + 1 .. ^1])
  nil

proc quotReduce(c: var Checker, ci: ConstInfo, args: seq[Expr]): Expr =
  let (mkPos, argPos) = if ci.quotKind == "lift": (5, 3) elif ci.quotKind == "ind": (4, 3) else: (-1, -1)
  if mkPos < 0 or args.len <= mkPos: return nil
  let mk = c.whnf(args[mkPos])
  let mf = mk.getAppFn
  if mf.kind != eConst or mf.cname != "Quot.mk" or mk.getAppArgs.len != 3: return nil
  app(app(args[argPos], mk.arg), args[mkPos + 1 .. ^1])

proc whnfCore*(c: var Checker, e: Expr): Expr =
  ## beta, zeta (let), iota (recursors), projections and quotients; no unfolding of definitions
  c.tick
  case e.kind
  of eFVar:
    let l = c.locals[e.fid]
    if l.value != nil: c.whnfCore(l.value) else: e
  of eLet: c.whnfCore(instantiate(e.body, e.val))
  of eProj:
    let s = c.whnf(e.struct)
    let sf = s.getAppFn
    if sf.kind == eConst and sf.cname in c.env.consts and c.env.consts[sf.cname].kind == ckCtor:
      let k = c.env.consts[sf.cname]
      let a = s.getAppArgs
      if k.cParams + e.pidx < a.len: return c.whnfCore(a[k.cParams + e.pidx])
    e
  of eApp:
    let f0 = e.getAppFn
    let f = c.whnfCore(f0)
    let args = e.getAppArgs
    if f.kind == eLam:
      var b = f
      var i = 0
      while b.kind == eLam and i < args.len:
        b = instantiate(b.body, args[i]); inc i
      return c.whnfCore(app(b, args[i .. ^1]))
    if f.kind == eConst and f.cname in c.env.consts:
      let ci = c.env.consts[f.cname]
      if ci.kind == ckRec:
        let r = c.iota(ci, f, args)
        if r != nil: return c.whnfCore(r)
      elif ci.kind == ckQuot:
        let r = c.quotReduce(ci, args)
        if r != nil: return c.whnfCore(r)
    if f == f0: e else: c.whnfCore(app(f, args))
  else: e

proc unfoldable(c: Checker, e: Expr): ConstInfo =
  let f = e.getAppFn
  if f.kind != eConst or f.cname notin c.env.consts: return nil
  let ci = c.env.consts[f.cname]
  if ci.kind in {ckDef, ckThm} and ci.lparams.len == f.lvls.len: ci else: nil

proc deltaStep(c: Checker, e: Expr): Expr =
  let ci = c.unfoldable(e)
  if ci == nil: return nil
  let f = e.getAppFn
  app(instValue(ci, f.lvls), e.getAppArgs)

proc whnf*(c: var Checker, e: Expr): Expr =
  if e in c.whnfCache: return c.whnfCache[e]
  var x = e
  while true:
    x = c.whnfCore(x)
    let n = c.reduceNat(x)
    if n != nil: x = n; continue
    let d = c.deltaStep(x)
    if d == nil: break
    x = d
  c.whnfCache[e] = x
  x

# ------------------------------------------------------------------ type inference
proc inferApp(c: var Checker, e: Expr, inferOnly: bool): Expr =
  let args = e.getAppArgs
  var ft = c.infer(e.getAppFn, inferOnly)
  for a in args:
    let p = c.ensurePi(ft)
    if not inferOnly:
      let at = c.infer(a)
      if not c.isDefEq(at, p.btype):
        reject "argument has type " & c.show(at) & " but the function expects " & c.show(p.btype)
    ft = instantiate(p.body, a)
  ft

proc infer*(c: var Checker, e: Expr, inferOnly = false): Expr =
  c.tick
  if inferOnly and e in c.inferCache: return c.inferCache[e]
  if e.lbr > 0: reject "loose bound variable"
  result =
    case e.kind
    of eBVar: reject "loose bound variable"
    of eFVar:
      if e.fid notin c.locals: reject "unknown free variable"
      c.locals[e.fid].typ
    of eSort:
      c.checkLevel(e.lvl)
      sort(succ(e.lvl))
    of eConst:
      let ci = c.lookup(e.cname)
      for l in e.lvls: c.checkLevel(l)
      c.instType(ci, e.lvls)
    of eApp: c.inferApp(e, inferOnly)
    of eLam:
      var xs: seq[Expr]
      var b = e
      while b.kind == eLam:
        let ty = b.btype
        if not inferOnly: discard c.ensureSort(c.infer(ty))
        let x = c.mkLocal(b.bname, ty)
        xs.add x
        b = instantiate(b.body, x)
      c.mkPi(xs, c.infer(b, inferOnly))
    of ePi:
      var xs: seq[Expr]
      var ls: seq[Level]
      var b = e
      while b.kind == ePi:
        ls.add c.ensureSort(c.infer(b.btype, inferOnly))
        let x = c.mkLocal(b.bname, b.btype)
        xs.add x
        b = instantiate(b.body, x)
      var l = c.ensureSort(c.infer(b, inferOnly))
      for i in countdown(ls.high, 0): l = limax(ls[i], l)
      sort(l)
    of eLet:
      if not inferOnly:
        discard c.ensureSort(c.infer(e.btype))
        let vt = c.infer(e.val)
        if not c.isDefEq(vt, e.btype): reject "let value does not have its declared type"
      c.infer(instantiate(e.body, e.val), inferOnly)
    of eNat:
      discard c.lookup("Nat")
      cnst("Nat")
    of eStr:
      discard c.lookup("String")
      cnst("String")
    of eProj:
      let st = c.whnf(c.infer(e.struct, inferOnly))
      let ind = st.getAppFn
      if ind.kind != eConst or ind.cname != e.sname: reject "projection of the wrong type"
      let ici = c.structLike(e.sname)
      if ici == nil: reject "projection of a non-structure"
      let params = st.getAppArgs
      if params.len != ici.numParams: reject "projection: wrong parameters"
      var ct = c.instType(c.lookup(ici.ctors[0]), ind.lvls)
      for p in params: ct = instantiate(c.ensurePi(ct).body, p)
      let propStruct = c.isProp(st)
      for i in 0 ..< e.pidx:
        let p = c.ensurePi(ct)
        if propStruct and not c.isProp(p.btype) and p.body.lbr > 0:
          reject "projection out of a proof into data"
        ct = instantiate(p.body, proj(e.sname, i, e.struct))
      let p = c.ensurePi(ct)
      if propStruct and not c.isProp(p.btype): reject "projection out of a proof into data"
      p.btype
  if inferOnly: c.inferCache[e] = result

# ------------------------------------------------------------------ definitional equality
proc isDefEqArgs(c: var Checker, a, b: Expr): bool =
  let xa = a.getAppArgs
  let xb = b.getAppArgs
  if xa.len != xb.len: return false
  for i in 0 ..< xa.len:
    if not c.isDefEq(xa[i], xb[i]): return false
  true

proc levelsEq(a, b: seq[Level]): bool =
  if a.len != b.len: return false
  for i in 0 ..< a.len:
    if not levelEq(a[i], b[i]): return false
  true

proc isDefEqBinders(c: var Checker, a, b: Expr): bool =
  var x = a
  var y = b
  while x.kind == y.kind and x.kind in {eLam, ePi}:
    if not c.isDefEq(x.btype, y.btype): return false
    let v = c.mkLocal(x.bname, x.btype)
    x = instantiate(x.body, v)
    y = instantiate(y.body, v)
  c.isDefEq(x, y)

proc tryEta(c: var Checker, a, b: Expr): bool =
  ## fun x => f x  ≡  f
  if a.kind == eLam and b.kind != eLam:
    let bt = c.whnf(c.infer(b, inferOnly = true))
    if bt.kind == ePi:
      return c.isDefEq(a, lam(bt.bname, bt.btype, app(b, bvar(0))))
  false

proc tryEtaStruct(c: var Checker, a, b: Expr): bool =
  ## ⟨x.1, ..., x.n⟩  ≡  x
  let f = a.getAppFn
  if f.kind != eConst or f.cname notin c.env.consts: return false
  let k = c.env.consts[f.cname]
  if k.kind != ckCtor or c.structLike(k.induct) == nil: return false
  let args = a.getAppArgs
  if args.len != k.cParams + k.numFields: return false
  if not c.isDefEq(c.infer(a, inferOnly = true), c.infer(b, inferOnly = true)): return false
  for i in 0 ..< k.numFields:
    if not c.isDefEq(args[k.cParams + i], proj(k.induct, i, b)): return false
  true

proc unitLike(c: var Checker, a, b: Expr): bool =
  ## two values of a type with one constructor and no fields are equal
  let t = c.whnf(c.infer(a, inferOnly = true))
  let f = t.getAppFn
  if f.kind != eConst or f.cname notin c.env.consts: return false
  let ci = c.env.consts[f.cname]
  if ci.kind != ckInduct or ci.ctors.len != 1 or ci.numIndices != 0 or ci.isRec: return false
  if c.lookup(ci.ctors[0]).numFields != 0: return false
  c.isDefEq(t, c.infer(b, inferOnly = true))

proc quick(c: var Checker, a, b: Expr): int =
  ## 1 equal, 0 different, -1 unknown
  if eqv(a, b): return 1
  if a.kind == eSort and b.kind == eSort: return ord(levelEq(a.lvl, b.lvl))
  if a.kind == b.kind and a.kind in {eLam, ePi}: return ord(c.isDefEqBinders(a, b))
  -1

proc isDefEq*(c: var Checker, a, b: Expr): bool =
  c.tick
  var q = c.quick(a, b)
  if q >= 0: return q == 1
  # proof irrelevance: any two proofs of the same proposition are equal
  let ta = c.infer(a, inferOnly = true)
  if c.isProp(ta):
    return c.isDefEq(ta, c.infer(b, inferOnly = true))
  var x = c.whnfCore(a)
  var y = c.whnfCore(b)
  q = c.quick(x, y)
  if q >= 0: return q == 1
  # lazy delta: unfold the side that is "higher" first, try argument-wise on equal heads
  while true:
    let nx = c.reduceNat(x)
    if nx != nil: x = nx
    let ny = c.reduceNat(y)
    if ny != nil: y = ny
    if x.kind == eNat and y.kind == eNat: return x.nat == y.nat
    let dx = c.unfoldable(x)
    let dy = c.unfoldable(y)
    if dx == nil and dy == nil: break
    if dx != nil and dy != nil and dx.name == dy.name:
      if levelsEq(x.getAppFn.lvls, y.getAppFn.lvls) and c.isDefEqArgs(x, y): return true
    if dy == nil or (dx != nil and dx.height > dy.height): x = c.whnfCore(c.deltaStep(x))
    elif dx == nil or dy.height > dx.height: y = c.whnfCore(c.deltaStep(y))
    else:
      x = c.whnfCore(c.deltaStep(x)); y = c.whnfCore(c.deltaStep(y))
    q = c.quick(x, y)
    if q >= 0: return q == 1
  # both in weak head normal form
  if x.kind == eNat and y.kind != eNat: x = natToCtor(x)
  if y.kind == eNat and x.kind != eNat: y = natToCtor(y)
  if x.kind == eConst and y.kind == eConst:
    if x.cname == y.cname and levelsEq(x.lvls, y.lvls): return true
  if x.kind == eFVar and y.kind == eFVar and x.fid == y.fid: return true
  if x.kind == eApp and y.kind == eApp:
    let fx = x.getAppFn
    let fy = y.getAppFn
    if c.isDefEq(fx, fy) and c.isDefEqArgs(x, y): return true
  if x.kind == eProj and y.kind == eProj and x.pidx == y.pidx:
    if c.isDefEq(x.struct, y.struct): return true
  if c.tryEta(x, y) or c.tryEta(y, x): return true
  if c.tryEtaStruct(x, y) or c.tryEtaStruct(y, x): return true
  if x.kind == eStr or y.kind == eStr: decline "string literal comparison"
  c.unitLike(x, y)
