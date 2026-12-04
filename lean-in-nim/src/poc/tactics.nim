## A toy front end for magro: a parser for a tiny surface syntax, an elaborator that fills
## implicit arguments by unification, and tactics that build a proof term through
## metavariables. It is the shape of Lean's front end (Parser, Elab, Meta, Tactic) in a few
## hundred lines, and like Lean's it is untrusted: the kernel checks the term it produces.
import std/[tables, strutils, sequtils]
import magro/[expr, env, check, writer, pp]

# ------------------------------------------------------------------ parsing
type
  SyntaxKind* = enum sIdent, sProp, sApp, sArrow, sAnd, sOr, sForall
  Syntax* = ref object
    case kind*: SyntaxKind
    of sIdent: id*: string
    of sProp: discard
    of sApp, sArrow, sAnd, sOr: l*, r*: Syntax
    of sForall:
      vars*: seq[string]
      dom*, body*: Syntax

proc tokens(s: string): seq[string] =
  var i = 0
  while i < s.len:
    if s[i] in Whitespace: inc i
    elif s.continuesWith("∀", i): result.add "∀"; i += "∀".len
    elif s.continuesWith("→", i): result.add "→"; i += "→".len
    elif s.continuesWith("∧", i): result.add "∧"; i += "∧".len
    elif s.continuesWith("∨", i): result.add "∨"; i += "∨".len
    elif s.continuesWith("->", i): result.add "→"; i += 2
    elif s.continuesWith("/\\", i): result.add "∧"; i += 2      # ASCII, for phone keyboards
    elif s.continuesWith("\\/", i): result.add "∨"; i += 2
    elif s.continuesWith("forall ", i): result.add "∀"; i += 7
    elif s[i] in "(),:": result.add $s[i]; inc i
    elif s[i] in IdentStartChars:
      var j = i
      while j < s.len and s[j] in IdentChars + {'.', '\''}: inc j
      result.add s[i ..< j]; i = j
    else: raise newException(ValueError, "unexpected character: " & s[i])

type Parser = object
  toks: seq[string]
  pos: int

proc peek(p: Parser): string = (if p.pos < p.toks.len: p.toks[p.pos] else: "")
proc expect(p: var Parser, t: string) =
  if p.peek != t: raise newException(ValueError, "expected " & t & ", got " & p.peek)
  inc p.pos

proc term(p: var Parser): Syntax
proc atom(p: var Parser): Syntax =
  let t = p.peek
  if t == "(":
    inc p.pos
    result = p.term
    p.expect ")"
  elif t == "Prop": inc p.pos; result = Syntax(kind: sProp)
  elif t.len > 0 and t[0] in IdentStartChars: inc p.pos; result = Syntax(kind: sIdent, id: t)
  else: raise newException(ValueError, "unexpected " & t)

proc application(p: var Parser): Syntax =
  result = p.atom
  while p.peek == "(" or (p.peek.len > 0 and p.peek[0] in IdentStartChars):
    result = Syntax(kind: sApp, l: result, r: p.atom)

proc conj(p: var Parser): Syntax =
  result = p.application
  if p.peek == "∧": inc p.pos; result = Syntax(kind: sAnd, l: result, r: p.conj)

proc disj(p: var Parser): Syntax =
  result = p.conj
  if p.peek == "∨": inc p.pos; result = Syntax(kind: sOr, l: result, r: p.disj)

proc term(p: var Parser): Syntax =
  if p.peek == "∀":
    inc p.pos
    var vars: seq[string]
    while p.peek != ":": vars.add p.peek; inc p.pos
    p.expect ":"
    let dom = p.application
    p.expect ","
    return Syntax(kind: sForall, vars: vars, dom: dom, body: p.term)
  result = p.disj
  if p.peek == "→": inc p.pos; result = Syntax(kind: sArrow, l: result, r: p.term)

proc parse*(s: string): Syntax =
  var p = Parser(toks: tokens(s))
  result = p.term
  if p.pos != p.toks.len: raise newException(ValueError, "unexpected " & p.peek)

# ------------------------------------------------------------------ the session
type
  Goal* = object
    id*: int                      ## the metavariable ?m<id> this goal stands for
    ctx*: seq[(string, Expr)]     ## the hypotheses in scope: names and free variables
    target*: Expr
  Assignment = object
    xs: seq[Expr]                 ## delayed: abstract these locals once the body is complete
    body: Expr
  State* = object
    goals*: seq[Goal]
    assigned: Table[int, Assignment]
  Session* = object
    env*: Env
    c*: Checker
    implicits*: Table[string, int] ## how many implicit arguments a constant takes
    axioms*: seq[string]          ## the library, in order: what auto may try
    w*: Writer
    nextMVar: int
    log*: seq[string]             ## what the tactics did, step by step

proc mvar(id: int): Expr = cnst("?m" & $id)
proc isMVar(e: Expr): bool = e.kind == eConst and e.cname.startsWith("?m")

proc newSession*(): Session =
  result.w = newWriter()
  result.c = newChecker(result.env, @[])

proc fixChecker(s: var Session) = s.c.env = addr s.env   # the session may have moved

proc axiom*(s: var Session, name, typ: string, implicits = 0)

proc elab(s: var Session, stx: Syntax, ctx: seq[(string, Expr)]): Expr

proc elabType(s: var Session, stx: Syntax, ctx: seq[(string, Expr)]): Expr =
  case stx.kind
  of sProp: sort(lzero)
  of sForall:
    let dom = s.elabType(stx.dom, ctx)
    var ctx2 = ctx
    var xs: seq[Expr]
    for v in stx.vars:
      let x = s.c.mkLocal(v, dom)
      xs.add x
      ctx2.add (v, x)
    s.c.mkPi(xs, s.elabType(stx.body, ctx2))
  of sArrow: pi("h", s.elabType(stx.l, ctx), s.elabType(stx.r, ctx))
  of sAnd: app(cnst("And"), [s.elabType(stx.l, ctx), s.elabType(stx.r, ctx)])
  of sOr: app(cnst("Or"), [s.elabType(stx.l, ctx), s.elabType(stx.r, ctx)])
  else: s.elab(stx, ctx)

# ------------------------------------------------------------------ unification
proc unify(s: var Session, pat, t: Expr, pvars: seq[int], sol: var Table[int, Expr]): bool =
  ## first-order matching: find values for the pattern variables (free variables in pvars)
  ## that make pat and t the same term; whatever has no pattern variable is left to isDefEq
  if pat.kind == eFVar and pat.fid in pvars:
    if pat.fid in sol: return s.c.isDefEq(sol[pat.fid], t)
    sol[pat.fid] = t
    return true
  if pat.kind == eApp and t.kind == eApp:
    return s.unify(pat.fn, t.fn, pvars, sol) and s.unify(pat.arg, t.arg, pvars, sol)
  if pat.kind == ePi and t.kind == ePi:
    if not s.unify(pat.btype, t.btype, pvars, sol): return false
    let x = s.c.mkLocal(t.bname, t.btype)
    return s.unify(instantiate(pat.body, x), instantiate(t.body, x), pvars, sol)
  var p = pat
  for id, v in sol:
    p = instantiate(abstract(p, id), v)
  for id in pvars:
    var probe = p
    probe = abstract(probe, id)
    if probe.lbr > 0: return false        # still has an unsolved pattern variable
  s.c.isDefEq(p, t)

proc subst(e: Expr, sol: Table[int, Expr]): Expr =
  result = e
  for id, v in sol: result = instantiate(abstract(result, id), v)

# ------------------------------------------------------------------ elaboration
proc lookupName(s: var Session, n: string, ctx: seq[(string, Expr)]): Expr =
  for i in countdown(ctx.high, 0):
    if ctx[i][0] == n: return ctx[i][1]
  if n in s.env.consts: return cnst(n)
  raise newException(ValueError, "unknown identifier " & n)

proc elab(s: var Session, stx: Syntax, ctx: seq[(string, Expr)]): Expr =
  ## an application f a1 ... an: implicit arguments become pattern variables, solved by
  ## unifying each parameter type with the type of the argument given for it
  case stx.kind
  of sIdent, sApp:
    var args: seq[Syntax]
    var h = stx
    while h.kind == sApp: args.insert(h.r, 0); h = h.l
    if h.kind != sIdent: return s.elabType(stx, ctx)
    let f = s.lookupName(h.id, ctx)
    var ft = s.c.infer(f)
    var pvars: seq[int]
    var sol: Table[int, Expr]
    var head = f
    for i in 0 ..< s.implicits.getOrDefault(h.id, 0):
      let p = s.c.ensurePi(ft)
      let pv = s.c.mkLocal("?" & p.bname, p.btype)
      pvars.add pv.fid
      head = app(head, pv)
      ft = instantiate(p.body, pv)
    for a in args:
      let p = s.c.ensurePi(ft)
      let ea = s.elab(a, ctx)
      if not s.unify(p.btype, s.c.infer(ea), pvars, sol):
        raise newException(ValueError, "type mismatch at argument " & s.c.show(ea))
      head = app(head, ea)
      ft = instantiate(p.body, ea)
    for id in pvars:
      if id notin sol: raise newException(ValueError, "cannot infer an implicit argument of " & h.id)
    subst(head, sol)
  else: s.elabType(stx, ctx)

proc axiom*(s: var Session, name, typ: string, implicits = 0) =
  s.fixChecker
  let t = s.elabType(parse(typ), @[])
  discard s.c.ensureSort(s.c.infer(t))
  s.env.consts[name] = ConstInfo(kind: ckAxiom, name: name, typ: t)
  s.implicits[name] = implicits
  s.axioms.add name
  s.w.axiom(name, t)

# ------------------------------------------------------------------ tactics
proc newGoal(s: var Session, ctx: seq[(string, Expr)], target: Expr): Goal =
  inc s.nextMVar
  Goal(id: s.nextMVar, ctx: ctx, target: target)

proc show*(s: var Session, g: Goal): string =
  var fv: Table[int, string]
  for (n, x) in g.ctx:
    result.add n & " : " & pp(s.c.localType(x), fv) & "\n"
    fv[x.fid] = n
  result.add "⊢ " & pp(g.target, fv)

proc intro*(s: var Session, st: var State, names: seq[string]) =
  var g = st.goals[0]
  st.goals.delete(0)
  var ctx = g.ctx
  var t = g.target
  var xs: seq[Expr]
  for n in names:
    let p = s.c.ensurePi(t)
    let x = s.c.mkLocal(n, p.btype)
    xs.add x
    ctx.add (n, x)
    t = instantiate(p.body, x)
  let ng = s.newGoal(ctx, t)
  st.assigned[g.id] = Assignment(xs: xs, body: mvar(ng.id))   # ?g := fun xs => ?ng
  st.goals.insert(ng, 0)

proc exact*(s: var Session, st: var State, term: string) =
  let g = st.goals[0]
  let e = s.elab(parse(term), g.ctx)
  let t = s.c.infer(e)
  if not s.c.isDefEq(t, g.target):
    raise newException(ValueError, "exact: " & term & " proves " & s.c.show(t) & ", not " & s.c.show(g.target))
  st.goals.delete(0)
  st.assigned[g.id] = Assignment(body: e)

proc applyCore(s: var Session, st: var State, head, ftIn: Expr, pvars0: seq[Expr], sol0: Table[int, Expr]) =
  ## apply: find how many more arguments `head` needs to prove the goal. Arguments that
  ## unification cannot guess become new goals.
  let g = st.goals[0]
  let ft0 = subst(ftIn, sol0)
  var n = 0
  var t = ft0
  while true:
    let w = s.c.whnf(t)
    if w.kind != ePi: break
    inc n
    t = instantiate(w.body, s.c.mkLocal(w.bname, w.btype))
  for k in 0 .. n:
    var ft = ft0
    var pvs = pvars0
    var proof = head
    for i in 0 ..< k:
      let p = s.c.ensurePi(ft)
      let pv = s.c.mkLocal("?" & p.bname, p.btype)
      pvs.add pv
      proof = app(proof, pv)
      ft = instantiate(p.body, pv)
    var sol = sol0
    if not s.unify(ft, g.target, pvs.mapIt(it.fid), sol): continue
    st.goals.delete(0)
    var newGoals: seq[Goal]
    for pv in pvs:
      if pv.fid notin sol:
        let ng = s.newGoal(g.ctx, subst(s.c.localType(pv), sol))
        newGoals.add ng
        sol[pv.fid] = mvar(ng.id)
    st.assigned[g.id] = Assignment(body: subst(proof, sol))
    st.goals = newGoals & st.goals
    return
  raise newException(ValueError, "apply: cannot use " & s.c.show(head) & " to prove " & s.c.show(g.target))

proc applyE*(s: var Session, st: var State, f: Expr) =
  s.applyCore(st, f, s.c.infer(f), @[], initTable[int, Expr]())

proc forward(s: var Session, f: string, h: Expr): (Expr, Expr, seq[Expr], Table[int, Expr]) =
  ## `f h` with f's implicit arguments still open where h does not fix them
  ## (Or.elim h: a and b come from h's type, c is left for the goal to decide)
  var ft = s.c.infer(cnst(f))
  var head = cnst(f)
  var pvs: seq[Expr]
  for i in 0 ..< s.implicits.getOrDefault(f, 0):
    let p = s.c.ensurePi(ft)
    let pv = s.c.mkLocal("?" & p.bname, p.btype)
    pvs.add pv
    head = app(head, pv)
    ft = instantiate(p.body, pv)
  let p = s.c.ensurePi(ft)
  var sol: Table[int, Expr]
  if not s.unify(p.btype, s.c.localType(h), pvs.mapIt(it.fid), sol):
    raise newException(ValueError, "no")
  (app(head, h), instantiate(p.body, h), pvs, sol)

proc apply*(s: var Session, st: var State, term: string) =
  let stx = parse(term)
  # a bare name keeps its implicit arguments open: applyE's unification fills them in
  let f = if stx.kind == sIdent: s.lookupName(stx.id, st.goals[0].ctx) else: s.elab(stx, st.goals[0].ctx)
  s.applyE(st, f)

proc assumption*(s: var Session, st: var State) =
  let g = st.goals[0]
  for i in countdown(g.ctx.high, 0):
    if s.c.isDefEq(s.c.localType(g.ctx[i][1]), g.target):
      st.goals.delete(0)
      st.assigned[g.id] = Assignment(body: g.ctx[i][1])
      return
  raise newException(ValueError, "assumption: no hypothesis proves " & s.c.show(g.target))

proc cheat*(s: var Session, st: var State) =
  ## a buggy tactic: it closes the goal with the latest hypothesis without checking its type.
  ## Nothing in the front end notices; the kernel will.
  let g = st.goals[0]
  st.goals.delete(0)
  st.assigned[g.id] = Assignment(body: (if g.ctx.len > 0: g.ctx[^1][1] else: cnst("And")))

proc auto*(s: var Session, st: var State, depth = 6): bool =
  ## a tiny proof search: intro what can be introduced, close with a hypothesis, or try to
  ## apply each hypothesis and each axiom, backtracking when a branch fails
  if st.goals.len == 0: return true
  if depth == 0: return false
  let g = st.goals[0]
  let w = s.c.whnf(g.target)
  if w.kind == ePi:
    var t2 = st
    s.intro(t2, @[(if w.bname != "h" and g.ctx.allIt(it[0] != w.bname): w.bname else: "h" & $g.ctx.len)])
    if s.auto(t2, depth): st = t2; return true
    return false
  # candidates: the hypotheses, the axioms, and each axiom applied to a hypothesis
  # (one step of forward reasoning: from h : p ∧ q, And.left h : p)
  var tries: seq[(Expr, Expr, seq[Expr], Table[int, Expr])]
  for i in countdown(g.ctx.high, 0):
    let h = g.ctx[i][1]
    tries.add (h, s.c.localType(h), newSeq[Expr](), initTable[int, Expr]())
  for n in s.axioms:
    tries.add (cnst(n), s.c.infer(cnst(n)), newSeq[Expr](), initTable[int, Expr]())
  for n in s.axioms:
    for (hn, h) in g.ctx:
      try: tries.add s.forward(n, h)
      except ValueError, CheckError: discard
  for (head, ft, pvs, sol) in tries:
    var t2 = st
    try: s.applyCore(t2, head, ft, pvs, sol)
    except ValueError, CheckError: continue
    # a goal that asks for a proposition itself (p : Prop) is a guess, not a proof: skip
    if t2.goals.len > st.goals.len - 1 and
       t2.goals[0 ..< t2.goals.len - st.goals.len + 1].anyIt(s.c.whnf(it.target).kind == eSort): continue
    if s.auto(t2, depth - 1): st = t2; return true
  false

proc expand(s: var Session, st: State, e: Expr): Expr =
  case e.kind
  of eConst:
    if e.isMVar:
      let id = parseInt(e.cname[2 .. ^1])
      if id notin st.assigned: raise newException(ValueError, "unsolved goal ?m" & $id)
      let a = st.assigned[id]
      return s.c.mkLam(a.xs, s.expand(st, a.body))
    e
  of eApp: app(s.expand(st, e.fn), s.expand(st, e.arg))
  else: e

proc close(s: var Session, st: State, root: Goal): Expr =
  ## instantiate the metavariables: replace each solved ?m by its value. A delayed assignment
  ## (from intro) closes its binders only now, when the value under them is complete.
  s.expand(st, mvar(root.id))

proc prove*(s: var Session, name, statement: string, script: seq[string]): Expr =
  ## run a tactic script on `statement`, return the proof term (and log the goals)
  s.fixChecker
  let target = s.elabType(parse(statement), @[])
  let root = s.newGoal(@[], target)
  var st = State(goals: @[root])
  s.log.setLen 0
  for line in script:
    s.log.add "-- " & (if st.goals.len > 0: s.show(st.goals[0]).replace("\n", "\n-- ") else: "no goals")
    s.log.add line
    let parts = line.splitWhitespace
    let rest = line[parts[0].len .. ^1].strip
    case parts[0]
    of "intro": s.intro(st, parts[1 .. ^1])
    of "exact": s.exact(st, rest)
    of "apply": s.apply(st, rest)
    of "assumption": s.assumption(st)
    of "cheat": s.cheat(st)
    of "auto":
      if not s.auto(st): raise newException(ValueError, "auto failed")
    else: raise newException(ValueError, "unknown tactic " & parts[0])
  if st.goals.len > 0:
    raise newException(ValueError, "unsolved goals:\n" & s.show(st.goals[0]))
  s.log.add "-- no goals"
  result = s.close(st, root)
  s.env.consts[name] = ConstInfo(kind: ckThm, name: name, typ: target, value: result)
  s.w.theorem(name, target, result)
