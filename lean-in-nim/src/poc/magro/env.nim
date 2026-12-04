## magro/env: the environment (the constants already accepted) and the reader of Lean's export
## format, version 3.1 (newline-delimited JSON, written by `leanexport`/lean4export).
import std/[json, tables, strutils]
import bigints
import expr

type
  ConstKind* = enum ckAxiom, ckDef, ckThm, ckOpaque, ckQuot, ckInduct, ckCtor, ckRec
  RecRule* = object
    ctor*: string
    nfields*: int
    rhs*: Expr
  ConstInfo* = ref object
    name*: string
    lparams*: seq[string]
    typ*: Expr
    case kind*: ConstKind
    of ckDef, ckThm, ckOpaque:
      value*: Expr
      height*: int                 ## reducibility hint: abbrev = high, opaque = -1
    of ckQuot: quotKind*: string
    of ckInduct:
      numParams*, numIndices*: int
      ctors*: seq[string]
      isRec*: bool
    of ckCtor:
      induct*: string
      cidx*, cParams*, numFields*: int
    of ckRec:
      rParams*, rIndices*, numMotives*, numMinors*: int
      rules*: seq[RecRule]
      k*: bool
      recOf*: string
    else: discard

  Env* = object
    consts*: Table[string, ConstInfo]
    quotReady*: bool

  ## One declaration of the export, before it is checked (the exported JSON object).
  Decl* = object
    kind*: string               ## axiom, def, thm, opaque, quot, inductive
    j*: JsonNode

  Export* = object
    names*: Table[int, string]
    levels*: Table[int, Level]
    exprs*: Table[int, Expr]
    decls*: seq[Decl]
    meta*: JsonNode

proc nameOf(ex: Export, i: int): string =
  if i == 0: return ""
  if i notin ex.names: reject "unknown name index " & $i
  ex.names[i]

proc readExport*(text: string): Export =
  ## Parse the whole file. Names, levels and expressions refer to each other by index, so each
  ## must come after the ones it uses: the file is a DAG written leaves first.
  result.levels[0] = lzero
  for line in text.splitLines:
    if line.len == 0: continue
    let j = try: parseJson(line) except CatchableError: reject "bad JSON line"
    if j.hasKey("meta"):
      result.meta = j["meta"]
      let v = j["meta"]{"format", "version"}.getStr
      if not v.startsWith("3."): decline "export format " & v
    elif j.hasKey("in"):
      let i = j["in"].getInt
      if i == 0 or i in result.names: reject "name index reused: " & $i
      if j.hasKey("str"):
        let pre = result.nameOf(j["str"]["pre"].getInt)
        let s = j["str"]["str"].getStr
        result.names[i] = (if pre == "": s else: pre & "." & s)
      else:
        let pre = result.nameOf(j["num"]["pre"].getInt)
        result.names[i] = pre & "." & $j["num"]["i"].getInt
    elif j.hasKey("il"):
      let i = j["il"].getInt
      if i in result.levels: reject "level index reused: " & $i
      template lv(n: JsonNode): Level =
        (let k = n.getInt; if k notin result.levels: reject("unknown level " & $k); result.levels[k])
      result.levels[i] =
        if j.hasKey("succ"): succ(lv j["succ"])
        elif j.hasKey("max"): lmax(lv j["max"][0], lv j["max"][1])
        elif j.hasKey("imax"): limax(lv j["imax"][0], lv j["imax"][1])
        elif j.hasKey("param"): lparam(result.nameOf(j["param"].getInt))
        else: reject "unknown level kind"
    elif j.hasKey("ie"):
      let i = j["ie"].getInt
      if i in result.exprs: reject "expression index reused: " & $i
      template ex(n: JsonNode): Expr =
        (let k = n.getInt; if k notin result.exprs: reject("unknown expression " & $k); result.exprs[k])
      template lv(n: JsonNode): Level =
        (let k = n.getInt; if k notin result.levels: reject("unknown level " & $k); result.levels[k])
      result.exprs[i] =
        if j.hasKey("bvar"): bvar(j["bvar"].getInt)
        elif j.hasKey("sort"): sort(lv j["sort"])
        elif j.hasKey("const"):
          var ls: seq[Level]
          for l in j["const"]["us"]: ls.add lv(l)
          cnst(result.nameOf(j["const"]["name"].getInt), ls)
        elif j.hasKey("app"): app(ex j["app"]["fn"], ex j["app"]["arg"])
        elif j.hasKey("lam"):
          let b = j["lam"]
          lam(result.nameOf(b["name"].getInt), ex b["type"], ex b["body"])
        elif j.hasKey("forallE"):
          let b = j["forallE"]
          pi(result.nameOf(b["name"].getInt), ex b["type"], ex b["body"])
        elif j.hasKey("letE"):
          let b = j["letE"]
          letE(result.nameOf(b["name"].getInt), ex b["type"], ex b["value"], ex b["body"])
        elif j.hasKey("natVal"): natLit(initBigInt(j["natVal"].getStr))
        elif j.hasKey("strVal"): strLit(j["strVal"].getStr)
        elif j.hasKey("mdata"): ex j["mdata"]["expr"]
        elif j.hasKey("proj"):
          let p = j["proj"]
          proj(result.nameOf(p["typeName"].getInt), p["idx"].getInt, ex p["struct"])
        else: reject "unknown expression kind"
    else:
      var found = false
      for k in ["axiom", "def", "thm", "opaque", "quot", "inductive"]:
        if j.hasKey(k):
          let d = j[k]
          if k == "inductive" and d.hasKey("inductiveVals"):   # format 3.0 names these groups differently
            d["types"] = d["inductiveVals"]; d["ctors"] = d["constructorVals"]; d["recs"] = d["recursorVals"]
          if d.kind == JArray:            # format 3.0: a group of (mutual) definitions
            for x in d: result.decls.add Decl(kind: k, j: x)
          else: result.decls.add Decl(kind: k, j: d)
          found = true
          break
      if not found: reject "unknown record: " & line[0 ..< min(60, line.len)]

proc name*(ex: Export, j: JsonNode): string = ex.nameOf(j.getInt)
proc expr*(ex: Export, j: JsonNode): Expr =
  let k = j.getInt
  if k notin ex.exprs: reject "unknown expression " & $k
  ex.exprs[k]
proc lparams*(ex: Export, j: JsonNode): seq[string] =
  for n in j:
    let s = ex.name(n)
    if s in result: reject "level parameter twice: " & s
    result.add s
