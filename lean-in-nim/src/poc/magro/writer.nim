## magro/writer: write declarations in Lean's export format 3.1, the same NDJSON that
## `leanexport` writes, so that magro (or any checker in the Kernel Arena) can read them back.
import std/[json, tables, strutils]
import bigints
import expr

type Writer* = object
  lines*: seq[string]
  names: Table[string, int]
  levels: Table[string, int]
  exprs: Table[string, int]

proc newWriter*(): Writer =
  result.lines.add $(%*{"meta": {"exporter": {"name": "magro", "version": "0.1.0"},
                                 "format": {"version": "3.1.0"}}})
  result.names[""] = 0
  result.levels["0"] = 0

proc name*(w: var Writer, n: string): int =
  if n in w.names: return w.names[n]
  let dot = n.rfind('.')
  let (pre, last) = if dot < 0: ("", n) else: (n[0 ..< dot], n[dot + 1 .. ^1])
  let p = w.name(pre)
  result = w.names.len
  w.names[n] = result
  w.lines.add $(%*{"in": result, "str": {"pre": p, "str": last}})

proc level*(w: var Writer, l: Level): int =
  let key = $l
  if key in w.levels: return w.levels[key]
  let body =
    case l.kind
    of lkZero: return 0
    of lkSucc: %*{"succ": w.level(l.l)}
    of lkMax: %*{"max": [w.level(l.a), w.level(l.b)]}
    of lkIMax: %*{"imax": [w.level(l.a), w.level(l.b)]}
    of lkParam: %*{"param": w.name(l.name)}
  result = w.levels.len
  w.levels[key] = result
  body["il"] = %result
  w.lines.add $body

proc expr*(w: var Writer, e: Expr): int =
  ## hash-consed: an expression that occurs twice is written once
  var key: string
  var body: JsonNode
  case e.kind
  of eBVar: body = %*{"bvar": e.idx}
  of eSort: body = %*{"sort": w.level(e.lvl)}
  of eConst:
    var us: seq[int]
    for l in e.lvls: us.add w.level(l)
    body = %*{"const": {"name": w.name(e.cname), "us": us}}
  of eApp: body = %*{"app": {"fn": w.expr(e.fn), "arg": w.expr(e.arg)}}
  of eLam, ePi:
    body = %*{(if e.kind == eLam: "lam" else: "forallE"): {"name": w.name(e.bname),
      "type": w.expr(e.btype), "body": w.expr(e.body), "binderInfo": "default"}}
  of eLet:
    body = %*{"letE": {"name": w.name(e.bname), "type": w.expr(e.btype), "value": w.expr(e.val),
                       "body": w.expr(e.body), "nondep": false}}
  of eNat: body = %*{"natVal": $e.nat}
  of eStr: body = %*{"strVal": e.str}
  of eProj: body = %*{"proj": {"typeName": w.name(e.sname), "idx": e.pidx, "struct": w.expr(e.struct)}}
  of eFVar: raise newException(ValueError, "a free variable cannot be exported")
  key = $body
  if key in w.exprs: return w.exprs[key]
  result = w.exprs.len
  w.exprs[key] = result
  body["ie"] = %result
  w.lines.add $body

proc axiom*(w: var Writer, n: string, t: Expr) =
  let ti = w.expr(t)
  w.lines.add $(%*{"axiom": {"name": w.name(n), "levelParams": [], "type": ti, "isUnsafe": false}})

proc theorem*(w: var Writer, n: string, t, v: Expr) =
  let ti = w.expr(t)
  let vi = w.expr(v)
  w.lines.add $(%*{"thm": {"name": w.name(n), "levelParams": [], "type": ti, "value": vi, "all": [w.name(n)]}})

proc text*(w: Writer): string = w.lines.join("\n") & "\n"
