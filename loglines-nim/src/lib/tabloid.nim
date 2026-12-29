## Tabloid, the clickbait headline programming language (Linus Lee, 2020), ported to Nim from
## its one-file JavaScript interpreter (github.com/thesephist/tabloid, static/js/lang.js, MIT).
## Same four layers: words, tokens, syntax tree, tree-walking evaluator. Values follow the
## JavaScript semantics the original inherits (`+` joins strings, AND/OR return an operand).
## Plain Nim: the page runs it natively at build time and, compiled to JS, in the playground.
import std/[strutils, parseutils, tables, math]

type
  TabloidError* = object of CatchableError

  TokKind = enum
    tkWord, tkNum, tkLParen, tkRParen, tkComma, tkDiscoverHowTo, tkWith, tkOf, tkRumorHasIt,
    tkWhatIf, tkLies, tkEndOfStory, tkExpertsClaim, tkToBe, tkYouWontWantToMiss, tkLatestNewsOn,
    tkTotallyRight, tkCompletelyWrong, tkIsActually, tkAnd, tkOr, tkPlus, tkMinus, tkTimes,
    tkDividedBy, tkModulo, tkBeats, tkSmallerThan, tkShockingDevelopment, tkPleaseLikeAndSubscribe
  Tok = object
    kind: TokKind
    word: string   ## tkWord: an identifier, or a string literal if it starts with '"'
    num: float

  NodeKind = enum
    nNum, nStr, nBool, nFnDecl, nFnCall, nIdent, nAssign, nBinary, nIf, nGroup, nReturn, nEnd,
    nPrint, nInput
  Node = ref object
    case kind: NodeKind
    of nNum: num: float
    of nStr, nIdent: str: string
    of nBool: b: bool
    of nFnDecl:
      name: string
      params: seq[string]
      body: Node
    of nFnCall:
      fn: Node
      args: seq[Node]
    of nAssign:
      target: string
      val: Node
    of nBinary:
      op: TokKind
      left, right: Node
    of nIf: cond, then, otherwise: Node
    of nGroup: exprs: seq[Node]
    of nReturn, nPrint, nInput: arg: Node
    of nEnd: discard

  ValKind* = enum vUndefined, vNum, vStr, vBool, vFn
  Value* = object
    case kind*: ValKind
    of vNum: num*: float
    of vStr: str*: string
    of vBool: b*: bool
    of vFn: fn: Node
    of vUndefined: discard

  Runtime* = object
    print*: proc (s: string)
    input*: proc (prompt: string): string

  ReturnSignal = object of CatchableError
    value: Value

proc fail(msg: string) {.noreturn.} = raise newException(TabloidError, msg)

# ---------------------------------------------------------------- words

proc wordify(src: string): seq[string] =
  ## First pass: words, with a string literal as one word (marked by a leading '"') and
  ## parentheses and commas on their own.
  let s = src.strip
  var i = 0
  while i < s.len:
    let c = s[i]
    case c
    of '(', ')', ',':
      result.add $c
      inc i
    of '"', '\'':
      inc i
      var acc = ""
      while i < s.len and s[i] != c:
        if s[i] == '\\' and i + 1 < s.len and s[i + 1] == c:
          acc.add c
          i += 2
        else:
          acc.add s[i]
          inc i
      inc i   # the closing quote
      result.add "\"" & acc
    else:
      var w = ""
      while i < s.len and s[i] notin Whitespace and s[i] notin {'(', ')', ','}:
        w.add s[i]
        inc i
      result.add w
    while i < s.len and s[i] in Whitespace: inc i

# ---------------------------------------------------------------- tokens

proc tokenize(src: string): seq[Tok] =
  ## Second pass: multi-word keywords (DISCOVER HOW TO is three words) become one token.
  let words = wordify(src)
  var i = 0
  proc expect(w: string) =
    if i >= words.len or words[i] != w:
      fail "Parsing error: expected " & w & ", got " & (if i < words.len: words[i] else: "the end")
    inc i
  template tok(k: TokKind, rest: varargs[string]) =
    for w in rest: expect(w)
    result.add Tok(kind: k)
  while i < words.len:
    let w = words[i]
    inc i
    case w
    of "DISCOVER": tok(tkDiscoverHowTo, "HOW", "TO")
    of "WITH": tok(tkWith)
    of "OF": tok(tkOf)
    of "RUMOR": tok(tkRumorHasIt, "HAS", "IT")
    of "WHAT": tok(tkWhatIf, "IF")
    of "LIES!": tok(tkLies)
    of "END": tok(tkEndOfStory, "OF", "STORY")
    of "EXPERTS": tok(tkExpertsClaim, "CLAIM")
    of "TO": tok(tkToBe, "BE")
    of "YOU": tok(tkYouWontWantToMiss, "WON'T", "WANT", "TO", "MISS")
    of "LATEST": tok(tkLatestNewsOn, "NEWS", "ON")
    of "IS": tok(tkIsActually, "ACTUALLY")
    of "AND": tok(tkAnd)
    of "OR": tok(tkOr)
    of "PLUS": tok(tkPlus)
    of "MINUS": tok(tkMinus)
    of "TIMES": tok(tkTimes)
    of "DIVIDED": tok(tkDividedBy, "BY")
    of "MODULO": tok(tkModulo)
    of "BEATS": tok(tkBeats)
    of "SMALLER": tok(tkSmallerThan, "THAN")
    of "SHOCKING": tok(tkShockingDevelopment, "DEVELOPMENT")
    of "PLEASE": tok(tkPleaseLikeAndSubscribe, "LIKE", "AND", "SUBSCRIBE")
    of "TOTALLY": tok(tkTotallyRight, "RIGHT")
    of "COMPLETELY": tok(tkCompletelyWrong, "WRONG")
    of "(": tok(tkLParen)
    of ")": tok(tkRParen)
    of ",": tok(tkComma)
    else:
      var x: float
      # like JavaScript's parseFloat: a number if the word starts with one
      if not w.startsWith("\"") and w.parseFloat(x) > 0: result.add Tok(kind: tkNum, num: x)
      else: result.add Tok(kind: tkWord, word: w)

# ---------------------------------------------------------------- parser

const binaryOps = {tkIsActually, tkAnd, tkOr, tkPlus, tkMinus, tkTimes, tkDividedBy, tkModulo,
                   tkBeats, tkSmallerThan}

type Parser = object
  toks: seq[Tok]
  i: int

proc more(p: Parser): bool = p.i < p.toks.len
proc peekKind(p: Parser): TokKind = (if p.more: p.toks[p.i].kind else: tkWord)
proc peekIs(p: Parser, k: TokKind): bool = p.more and p.toks[p.i].kind == k
proc next(p: var Parser): Tok =
  if not p.more: fail "Parsing error: unexpected end of the story"
  result = p.toks[p.i]
  inc p.i
proc expect(p: var Parser, k: TokKind) =
  let t = p.next
  if t.kind != k: fail "Parsing error: expected " & $k & ", got " & $t.kind

proc expectIdent(p: var Parser): string =
  let t = p.next
  if t.kind == tkWord and not t.word.startsWith("\""): return t.word
  fail "Parsing error: expected identifier, got " & (if t.kind == tkWord: t.word else: $t.kind)

proc expr(p: var Parser): Node

proc fnCall(p: var Parser, fn: Node): Node =
  p.expect tkOf
  result = Node(kind: nFnCall, fn: fn, args: @[p.expr])
  while p.peekIs(tkComma):
    discard p.next
    result.args.add p.expr

proc group(p: var Parser, close: TokKind): Node =
  result = Node(kind: nGroup)
  while p.more and not p.peekIs(close): result.exprs.add p.expr
  p.expect close

proc atom(p: var Parser): Node =
  let t = p.next
  case t.kind
  of tkNum: Node(kind: nNum, num: t.num)
  of tkWord:
    if t.word.startsWith("\""): Node(kind: nStr, str: t.word[1 .. ^1])
    else:
      let id = Node(kind: nIdent, str: t.word)
      if p.peekIs(tkOf): p.fnCall(id) else: id
  of tkTotallyRight: Node(kind: nBool, b: true)
  of tkCompletelyWrong: Node(kind: nBool, b: false)
  of tkDiscoverHowTo:
    let name = p.next.word
    var params: seq[string]
    if p.peekIs(tkWith):   # the original checks only that a token follows (see the page)
      discard p.next
      params.add p.expectIdent
      while p.peekIs(tkComma):
        discard p.next
        params.add p.expectIdent
    Node(kind: nFnDecl, name: name, params: params, body: p.expr)
  of tkRumorHasIt: p.group(tkEndOfStory)
  of tkLParen: p.group(tkRParen)
  else: fail "Parsing error: expected ident, literal, or block, got " & $t.kind

proc expr(p: var Parser): Node =
  case p.peekKind
  of tkWhatIf:
    discard p.next
    result = Node(kind: nIf, cond: p.expr, then: p.expr)
    if p.peekIs(tkLies):
      discard p.next
      result.otherwise = p.expr
  of tkExpertsClaim:
    discard p.next
    let name = p.expectIdent
    p.expect tkToBe
    result = Node(kind: nAssign, target: name, val: p.expr)
  of tkShockingDevelopment:
    discard p.next
    result = Node(kind: nReturn, arg: p.expr)
  of tkPleaseLikeAndSubscribe:
    discard p.next
    result = Node(kind: nEnd)
  of tkYouWontWantToMiss:
    discard p.next
    result = Node(kind: nPrint, arg: p.expr)
  of tkLatestNewsOn:
    discard p.next
    result = Node(kind: nInput, arg: p.expr)
  else:
    let a = p.atom
    if p.more and p.peekKind in binaryOps:
      let op = p.next.kind
      result = Node(kind: nBinary, op: op, left: a, right: p.atom)
    else:
      result = a

proc parse(src: string): seq[Node] =
  var p = Parser(toks: tokenize(src))
  while p.more: result.add p.expr
  if result.len == 0 or result[^1].kind != nEnd:
    fail "Parsing error: A Tabloid program MUST end with PLEASE LIKE AND SUBSCRIBE"

# ---------------------------------------------------------------- values, the JavaScript way

func jsNum(x: float): string =
  if x.isNaN: "NaN"
  elif x == Inf: "Infinity"
  elif x == -Inf: "-Infinity"
  elif x == floor(x) and abs(x) < 1e21: $int64(x)
  else: $x

func `$`*(v: Value): string =
  case v.kind
  of vUndefined: "undefined"
  of vNum: jsNum(v.num)
  of vStr: v.str
  of vBool: (if v.b: "true" else: "false")
  of vFn: "[function " & v.fn.name & "]"

func truthy(v: Value): bool =
  case v.kind
  of vUndefined: false
  of vNum: v.num != 0 and not v.num.isNaN
  of vStr: v.str.len > 0
  of vBool: v.b
  of vFn: true

func toNum(v: Value): float =
  case v.kind
  of vNum: v.num
  of vBool: (if v.b: 1.0 else: 0.0)
  of vStr:
    var x: float
    let s = v.str.strip
    if s.len == 0: 0.0
    elif s.parseFloat(x) == s.len: x
    else: NaN
  else: NaN

func num(x: float): Value = Value(kind: vNum, num: x)
func boolean(b: bool): Value = Value(kind: vBool, b: b)

func strictEq(a, b: Value): bool =
  if a.kind != b.kind: return false
  case a.kind
  of vUndefined: true
  of vNum: a.num == b.num
  of vStr: a.str == b.str
  of vBool: a.b == b.b
  of vFn: a.fn == b.fn

func less(a, b: Value): bool =
  if a.kind == vStr and b.kind == vStr: a.str < b.str else: toNum(a) < toNum(b)

func shout(v: Value): string =
  ## Printing shims: booleans in Tabloid words, everything capitalised with an exclamation mark.
  if v.kind == vBool: (if v.b: "TOTALLY RIGHT" else: "COMPLETELY WRONG") else: $v

# ---------------------------------------------------------------- evaluator

type Env = object
  rt: Runtime
  scopes: seq[Table[string, Value]]
  depth: int

proc eval(env: var Env, n: Node): Value =
  case n.kind
  of nNum: result = num(n.num)
  of nStr: result = Value(kind: vStr, str: n.str)
  of nBool: result = boolean(n.b)
  of nFnDecl:
    result = Value(kind: vFn, fn: n)
    env.scopes[^1][n.name] = result
  of nFnCall:
    let f = env.eval(n.fn)
    if f.kind != vFn: fail "Runtime error: " & $f & " is not a function"
    var callee = initTable[string, Value]()
    for i, name in f.fn.params:
      callee[name] = if i < n.args.len: env.eval(n.args[i]) else: Value()
    inc env.depth
    if env.depth > 2000: fail "Runtime error: too much recursion (the news cycle never ends)"
    env.scopes.add callee
    try:
      discard env.eval(f.fn.body)
    except ReturnSignal as r:
      result = r.value
    finally:
      discard env.scopes.pop
      dec env.depth
  of nIdent:
    for i in countdown(env.scopes.high, 0):
      if n.str in env.scopes[i]: return env.scopes[i][n.str]
    fail "Runtime error: Undefined variable \"" & n.str & "\""
  of nAssign:
    result = env.eval(n.val)
    env.scopes[^1][n.target] = result
  of nBinary:
    let a = env.eval(n.left)
    let b = env.eval(n.right)
    result = case n.op
    of tkIsActually: boolean(strictEq(a, b))
    of tkAnd: (if truthy(a): b else: a)
    of tkOr: (if truthy(a): a else: b)
    of tkPlus:
      if a.kind == vStr or b.kind == vStr: Value(kind: vStr, str: $a & $b)
      else: num(toNum(a) + toNum(b))
    of tkMinus: num(toNum(a) - toNum(b))
    of tkTimes: num(toNum(a) * toNum(b))
    of tkDividedBy: num(toNum(a) / toNum(b))
    of tkModulo: num(toNum(a) mod toNum(b))
    of tkBeats: boolean(less(b, a))
    of tkSmallerThan: boolean(less(a, b))
    else: fail "Runtime error: Unknown binary op " & $n.op
  of nIf:
    result = if truthy(env.eval(n.cond)): env.eval(n.then)
             elif n.otherwise != nil: env.eval(n.otherwise)
             else: Value()
  of nGroup:
    if n.exprs.len == 0: fail "Runtime error: Empty expression group with no expressions"
    for e in n.exprs: result = env.eval(e)
  of nReturn:
    var r = newException(ReturnSignal, "SHOCKING DEVELOPMENT outside a function")
    r.value = env.eval(n.arg)
    raise r
  of nEnd: discard
  of nPrint:
    result = env.eval(n.arg)
    env.rt.print(shout(result).toUpperAscii & "!")
  of nInput:
    result = Value(kind: vStr, str: env.rt.input(shout(env.eval(n.arg))))

proc run*(src: string, rt: Runtime) =
  ## Runs a program; parse and runtime errors raise TabloidError.
  var env = Env(rt: rt, scopes: @[initTable[string, Value]()])
  for n in parse(src): discard env.eval(n)

proc runToString*(src: string, inputs: seq[string] = @[]): string =
  ## Runs a program and returns what it printed (one line each), an error as the last line.
  ## LATEST NEWS ON reads the inputs in order.
  var output = ""
  var queue = inputs
  proc say(s: string) = output.add s & "\n"
  proc ask(prompt: string): string =
    output.add "> " & prompt & "\n"
    if queue.len > 0:
      result = queue[0]
      queue.delete(0)
    output.add "< " & result & "\n"
  let rt = Runtime(print: say, input: ask)
  try:
    run(src, rt)
  except TabloidError as e:
    output.add "Error: " & e.msg & "\n"
  except ReturnSignal as e:
    output.add "Error: " & e.msg & "\n"
  output
