## magro/decls: adding declarations to the environment, each one checked first. This is where
## the kernel's rules live: a theorem's type must be a proposition, a definition's value must
## have its declared type, and an inductive type must be well formed, with its recursor
## (the principle of induction) re-derived here and compared with the one in the file.
import std/[json, tables, sequtils]
import expr, env, check

proc fresh(env: Env, n: string) =
  if n in env.consts: reject "declared twice: " & n

proc height(j: JsonNode): int =
  if j.kind == JString:
    (if j.getStr == "abbrev": 1_000_000 else: -1)
  else: j["regular"].getInt

proc checkType(c: var Checker, t: Expr): Level = c.ensureSort(c.infer(t))

proc checkValue(c: var Checker, v, t: Expr, what: string) =
  let vt = c.infer(v)
  if not c.isDefEq(vt, t): reject what & ": the value has type " & c.show(vt) & ", not " & c.show(t)

# ------------------------------------------------------------------ quotients
proc expectedQuot(c: var Checker, kind: string, ls: seq[string]): Expr =
  ## the four constants of the quotient type, written out by hand as in the C++ kernel (quot.cpp)
  let u = lparam(ls[0])
  let alpha = c.mkLocal("α", sort(u))
  let rel = pi("a", alpha, pi("b", alpha, sort(lzero)))
  let r = c.mkLocal("r", rel)
  let quotAR = app(cnst("Quot", @[u]), [alpha, r])
  case kind
  of "type": c.mkPi([alpha, r], sort(u))
  of "ctor":
    let a = c.mkLocal("a", alpha)
    c.mkPi([alpha, r, a], quotAR)
  of "lift":
    let v = lparam(ls[1])
    let beta = c.mkLocal("β", sort(v))
    let f = c.mkLocal("f", pi("a", alpha, beta))
    let a = c.mkLocal("a", alpha)
    let b = c.mkLocal("b", alpha)
    let h = c.mkLocal("h", c.mkPi([a, b], pi("p", app(r, [a, b]),
      app(cnst("Eq", @[v]), [beta, app(f, a), app(f, b)]))))
    let q = c.mkLocal("q", quotAR)
    c.mkPi([alpha, r, beta, f, h, q], beta)
  of "ind":
    let beta = c.mkLocal("β", pi("q", quotAR, sort(lzero)))
    let a = c.mkLocal("a", alpha)
    let mk = c.mkLocal("mk", c.mkPi([a], app(beta, app(cnst("Quot.mk", @[u]), [alpha, r, a]))))
    let q = c.mkLocal("q", quotAR)
    c.mkPi([alpha, r, beta, mk, q], app(beta, q))
  else: reject "unknown quotient kind " & kind

proc addQuot(env: var Env, ex: Export, j: JsonNode) =
  let n = ex.name(j["name"])
  env.fresh(n)
  let kind = j["kind"].getStr
  let want = {"type": ("Quot", 1), "ctor": ("Quot.mk", 1), "lift": ("Quot.lift", 2), "ind": ("Quot.ind", 1)}.toTable
  if kind notin want or want[kind][0] != n: reject "unexpected quotient constant " & n
  let ls = ex.lparams(j["levelParams"])
  if ls.len != want[kind][1]: reject n & ": wrong number of universe parameters"
  if "Eq" notin env.consts: reject "quotients need Eq first"
  var c = newChecker(env, ls)
  let t = ex.expr(j["type"])
  discard c.checkType(t)
  if not c.isDefEq(t, c.expectedQuot(kind, ls)): reject n & " does not have the type of " & n
  env.consts[n] = ConstInfo(kind: ckQuot, name: n, lparams: ls, typ: t, quotKind: kind)

# ------------------------------------------------------------------ inductive types
proc names(ex: Export, j: JsonNode): seq[string] =
  for x in j: result.add ex.name(x)

proc telescope(c: var Checker, t: Expr, n: int, xs: var seq[Expr]): Expr =
  ## open n binders of t as new locals
  result = t
  for i in 0 ..< n:
    let p = c.ensurePi(result)
    let x = c.mkLocal(p.bname, p.btype)
    xs.add x
    result = instantiate(p.body, x)

proc validIndApp(c: var Checker, t: Expr, ind: string, lvls: seq[Level], params: seq[Expr], ni: int): seq[Expr] =
  ## t is `ind params indices`: return the indices, or reject
  let f = t.getAppFn
  let args = t.getAppArgs
  if f.kind != eConst or f.cname != ind or f.lvls != lvls or args.len != params.len + ni:
    reject "constructor of " & ind & " must return " & ind & " applied to its parameters, not " & c.show(t)
  for i, p in params:
    if not eqv(args[i], p): reject "constructor of " & ind & " changes a parameter"
  for x in args[params.len .. ^1]:
    if x.mentions(ind): reject "index mentions the inductive type " & ind
  args[params.len .. ^1]

type Field = object
  x: Expr                 ## the local standing for the field
  rec: bool
  ys: seq[Expr]           ## for a recursive field b : Π ys, I params idx
  idx: seq[Expr]

proc addInductive(env: var Env, ex: Export, j: JsonNode) =
  if j["types"].len != 1: decline "mutual inductive types"
  let tj = j["types"][0]
  if tj{"numNested"}.getInt > 0: decline "nested inductive types"
  if tj["isUnsafe"].getBool: decline "unsafe inductive types"
  let I = ex.name(tj["name"])
  env.fresh(I)
  if ex.names(tj["all"]) != @[I]: reject I & ": `all` must list exactly the type itself"
  let lps = ex.lparams(tj["levelParams"])
  let lvls = lps.mapIt(lparam(it))
  let np = tj["numParams"].getInt
  let ni = tj["numIndices"].getInt
  let T = ex.expr(tj["type"])
  var c = newChecker(env, lps)
  discard c.checkType(T)
  var params, indices: seq[Expr]
  let afterParams = c.telescope(T, np, params)
  let res = c.whnf(c.telescope(afterParams, ni, indices))
  if res.kind != eSort: reject I & ": the type must end in a Sort"
  let lvl = res.lvl
  let ctorNames = ex.names(tj["ctors"])
  # the constructors are checked while I is only an axiom (as in the C++ kernel): nothing may
  # compute with I before it is accepted
  env.consts[I] = ConstInfo(kind: ckAxiom, name: I, lparams: lps, typ: T)
  # --- constructors
  if j["ctors"].len != ctorNames.len: reject I & ": constructor list does not match"
  var isRec = false
  var allFields: seq[seq[Field]]
  var ctorIdx: seq[seq[Expr]]
  for k, cj in j["ctors"].getElems:
    let cn = ex.name(cj["name"])
    env.fresh(cn)
    if cn != ctorNames[k] or cj["cidx"].getInt != k: reject cn & " is not constructor " & $k & " of " & I
    if ex.name(cj["induct"]) != I: reject cn & " claims another inductive type"
    if ex.lparams(cj["levelParams"]) != lps: reject cn & ": universe parameters differ from " & I
    if cj["numParams"].getInt != np: reject cn & ": wrong number of parameters"
    if cj["isUnsafe"].getBool: decline "unsafe constructor"
    let ct = ex.expr(cj["type"])
    discard c.checkType(ct)
    # the telescope of a constructor is read as written (no unfolding), like the C++ kernel does
    var t = ct
    for p in params:
      if t.kind != ePi: reject cn & ": fewer arguments than the parameters of " & I
      if not c.isDefEq(t.btype, c.localType(p)): reject cn & ": parameter types differ from " & I
      t = instantiate(t.body, p)
    var fields: seq[Field]
    while t.kind == ePi:
      let w = t
      let ft = w.btype
      let fl = c.checkType(ft)
      if not lvl.isZero and not leq(fl, lvl):
        reject cn & ": a field lives in a universe above the type's"
      var f = Field(x: c.mkLocal(w.bname, ft))
      var ft2 = c.whnf(ft)
      if ft2.mentions(I):
        # strict positivity: I may only appear as the final result of the field's type
        while ft2.kind == ePi:
          if ft2.btype.mentions(I): reject cn & ": " & I & " occurs in a non-positive position"
          let y = c.mkLocal(ft2.bname, ft2.btype)
          f.ys.add y
          ft2 = c.whnf(instantiate(ft2.body, y))
        f.idx = c.validIndApp(ft2, I, lvls, params, ni)
        f.rec = true
        isRec = true
      fields.add f
      t = instantiate(w.body, f.x)
    if fields.len != cj["numFields"].getInt: reject cn & ": wrong number of fields"
    let cidx = c.validIndApp(t, I, lvls, params, ni)
    allFields.add fields
    ctorIdx.add cidx
    env.consts[cn] = ConstInfo(kind: ckCtor, name: cn, lparams: lps, typ: ct, induct: I, cidx: k,
                               cParams: np, numFields: fields.len)
  if tj["isRec"].getBool != isRec: reject I & ": isRec is wrong"
  env.consts[I] = ConstInfo(kind: ckInduct, name: I, lparams: lps, typ: T, numParams: np,
                            numIndices: ni, ctors: ctorNames, isRec: isRec)
  # --- which universes the recursor may eliminate into
  var large = neverZero(lvl) or ctorNames.len == 0
  if not large and ctorNames.len == 1:
    large = true
    for f in allFields[0]:
      if c.isProp(c.localType(f.x)): continue
      if ctorIdx[0].anyIt(eqv(it, f.x)): continue
      large = false
  # K-like (Eq): a proposition with one constructor and no fields. The flag is an optimization the
  # file may leave off; it may not claim it wrongly. (No constructor at all is harmless: K never fires.)
  let kOk = lvl.isZero and ctorNames.len <= 1 and (ctorNames.len == 0 or allFields[0].len == 0)
  # --- the recursor
  if j["recs"].len != 1: reject I & ": expected exactly one recursor"
  let rj = j["recs"][0]
  let rn = ex.name(rj["name"])
  env.fresh(rn)
  if rn != I & ".rec": reject rn & " is not the recursor of " & I
  if ex.names(rj["all"]) != @[I]: reject rn & ": `all` must list exactly " & I
  let rls = ex.lparams(rj["levelParams"])
  var elim = lzero
  if large:
    if rls.len != lps.len + 1 or rls[1 .. ^1] != lps: reject rn & ": wrong universe parameters"
    if rls[0] in lps: reject rn & ": motive universe clashes"
    elim = lparam(rls[0])
  elif rls != lps: reject rn & ": " & I & " only eliminates into Prop"
  let rlvls = rls.mapIt(lparam(it))
  if rj["numParams"].getInt != np or rj["numIndices"].getInt != ni or rj["numMotives"].getInt != 1 or
     rj["numMinors"].getInt != ctorNames.len:
    reject rn & ": wrong counts"
  let kFlag = rj["k"].getBool
  if kFlag and not kOk: reject rn & ": " & I & " is marked K-like but is not"
  if rj["isUnsafe"].getBool: decline "unsafe recursor"
  c.lparams = rls
  # motive : Π (js : indices) (t : I params js), Sort elim
  var js: seq[Expr]
  discard c.telescope(afterParams, ni, js)
  let tm = c.mkLocal("t", app(cnst(I, lvls), params & js))
  let motive = c.mkLocal("motive", c.mkPi(js & tm, sort(elim)))
  var minors: seq[Expr]
  var ihs: seq[seq[Expr]]
  for k, cn in ctorNames:
    var ihk: seq[Expr]
    for f in allFields[k]:
      if f.rec:
        ihk.add c.mkLocal("ih", c.mkPi(f.ys, app(motive, f.idx & app(f.x, f.ys))))
    ihs.add ihk
    let xs = allFields[k].mapIt(it.x)
    let target = app(motive, ctorIdx[k] & app(cnst(cn, lvls), params & xs))
    minors.add c.mkLocal("minor", c.mkPi(xs & ihk, target))
  var is2: seq[Expr]
  discard c.telescope(afterParams, ni, is2)
  let major = c.mkLocal("t", app(cnst(I, lvls), params & is2))
  let recType = c.mkPi(params & motive & minors & is2 & major, app(motive, is2 & major))
  let rt = ex.expr(rj["type"])
  discard c.checkType(rt)
  if not c.isDefEq(rt, recType): reject rn & " does not have the type of the recursor of " & I
  # the computation rules: rec ... (c fields) reduces to minor fields ihs
  let rules = rj["rules"]
  if rules.len != ctorNames.len: reject rn & ": one rule per constructor"
  var rr: seq[RecRule]
  let recC = cnst(rn, rlvls)
  for k, cn in ctorNames:
    let r = rules[k]
    if ex.name(r["ctor"]) != cn or r["nfields"].getInt != allFields[k].len: reject rn & ": rule " & $k & " is for another constructor"
    var ihv: seq[Expr]
    for f in allFields[k]:
      if f.rec:
        ihv.add c.mkLam(f.ys, app(recC, params & motive & minors & f.idx & app(f.x, f.ys)))
    let xs = allFields[k].mapIt(it.x)
    let want = c.mkLam(params & motive & minors & xs, app(minors[k], xs & ihv))
    let rhs = ex.expr(r["rhs"])
    if rhs.lbr > 0 or not c.isDefEq(rhs, want): reject rn & ": the rule for " & cn & " is wrong"
    rr.add RecRule(ctor: cn, nfields: allFields[k].len, rhs: rhs)
  env.consts[rn] = ConstInfo(kind: ckRec, name: rn, lparams: rls, typ: rt, rParams: np, rIndices: ni,
                             numMotives: 1, numMinors: ctorNames.len, rules: rr, k: kFlag, recOf: I)

# ------------------------------------------------------------------ one declaration
proc addDecl*(env: var Env, ex: Export, d: Decl): string =
  ## check d and add it; returns its name
  let j = d.j
  case d.kind
  of "inductive":
    let n = ex.name(j["types"][0]["name"])
    env.addInductive(ex, j)
    return n
  of "quot":
    env.addQuot(ex, j)
    return ex.name(j["name"])
  else: discard
  let n = ex.name(j["name"])
  env.fresh(n)
  let ls = ex.lparams(j["levelParams"])
  let t = ex.expr(j["type"])
  var c = newChecker(env, ls)
  let tl = c.checkType(t)
  case d.kind
  of "axiom":
    if j["isUnsafe"].getBool: decline "unsafe axiom"
    env.consts[n] = ConstInfo(kind: ckAxiom, name: n, lparams: ls, typ: t)
  of "def":
    if j["safety"].getStr != "safe": decline j["safety"].getStr & " definition"
    let v = ex.expr(j["value"])
    c.checkValue(v, t, n)
    env.consts[n] = ConstInfo(kind: ckDef, name: n, lparams: ls, typ: t, value: v, height: height(j["hints"]))
  of "thm":
    if not tl.isZero: reject n & ": a theorem must state a proposition"
    let v = ex.expr(j["value"])
    c.checkValue(v, t, n)
    env.consts[n] = ConstInfo(kind: ckThm, name: n, lparams: ls, typ: t, value: v, height: 0)
  of "opaque":
    if j["isUnsafe"].getBool: decline "unsafe opaque"
    c.checkValue(ex.expr(j["value"]), t, n)
    env.consts[n] = ConstInfo(kind: ckOpaque, name: n, lparams: ls, typ: t)
  else: reject "unknown declaration " & d.kind
  n

type Verdict* = enum vAccept = "accept", vReject = "reject", vDecline = "decline"

proc checkExport*(text: string, why: var string, count: var int): Verdict =
  ## the whole file, as the Kernel Arena runs a checker: accept, reject or decline
  var env: Env
  try:
    let ex = readExport(text)
    for d in ex.decls:
      discard env.addDecl(ex, d)
      inc count
    vAccept
  except CheckError as e:
    why = e.msg; vReject
  except Decline as e:
    why = e.msg; vDecline
  except KeyError, JsonKindError, IndexDefect, ValueError, FieldDefect:
    why = "malformed export: " & getCurrentExceptionMsg(); vReject
