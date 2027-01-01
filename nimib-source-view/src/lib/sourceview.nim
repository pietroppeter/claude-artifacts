## sourceview: a nimib page that knows its own source.
##
## `sourceView("page.nim")` compiles a nimib notebook as it is, with one change: before and after
## each top-level statement it counts the blocks the page has. So when the page is saved, every
## statement knows its lines in the file and the blocks it made (none, for the code between
## blocks). `svFinish`, called in place of the notebook's `nbSave`, puts an HTML comment
## `<!--sv:N-->` before the blocks of statement N (a comment is not an element: the page looks the
## same, CSS sibling rules included), and appends the source map as JSON with the script and the
## style of the view (`sourceview.js`, `sourceview.css`, beside this file).
##
## The notebook needs nothing: it does not import this module and does not know it is watched.

import std/[macros, json, os, strutils, tables, sequtils]
import nimib
import nimib/highlight

const
  here = currentSourcePath().parentDir
  svJs = staticRead(here / "sourceview.js")
  svCss = staticRead(here / "sourceview.css")

type
  SvStmt* = object
    first*, code*, last*: int   ## 1-based lines: leading comments, the statement, its end
    head*: string               ## what the statement starts with: `nbText`, `proc`, `import`...
    watched*: bool              ## after `nbInit`, so its blocks were counted
    before*, after*: int        ## nb.doc.blocks[before ..< after] are its blocks

var svStmts*: seq[SvStmt]      ## every top-level statement of the notebook
var svSource*: string           ## the notebook's text
var svFile*: string             ## and its name

proc minLine(n: NimNode): int =
  result = n.lineInfoObj.line
  for c in n:
    if c.kind == nnkEmpty: continue
    let l = c.minLine
    if l > 0 and (result == 0 or l < result): result = l

proc short(s: string, most = 34): string =
  let s = s.replace("\n", " ")
  if s.len <= most: s else: s[0 ..< most] & "…"

proc headOf(n: NimNode): string =
  ## What a reader sees first, as a short label: the block template, the keyword and the name.
  case n.kind
  of nnkCall, nnkCommand, nnkCallStrLit:
    let h = n[0]
    if h.kind == nnkDotExpr:
      if n.len > 1 and n[1].kind in {nnkCall, nnkObjConstr} : short(h.repr & " " & n[1][0].repr)
      else: short(h.repr)
    elif h.kind in {nnkIdent, nnkSym} and h.eqIdent("newNbBlock") and n.len > 1:
      "newNbBlock " & (if n[1].kind == nnkInfix: n[1][1].repr else: n[1].repr)
    else: headOf(h)
  of nnkIdent, nnkSym: n.strVal
  of nnkDotExpr: n.repr
  of nnkImportStmt, nnkImportExceptStmt, nnkFromStmt, nnkIncludeStmt:
    (if n.kind == nnkIncludeStmt: "include " else: "import ") & short(n.repr.splitWhitespace[1 .. ^1].join(" "), 28)
  of nnkProcDef, nnkFuncDef, nnkTemplateDef, nnkMacroDef, nnkIteratorDef, nnkMethodDef:
    let kw = ($n.kind).replace("nnk", "").replace("Def", "").toLowerAscii
    kw & " " & n[0].repr.replace("*", "")
  of nnkTypeSection: "type " & n[0][0].repr.replace("*", "")
  of nnkLetSection, nnkVarSection, nnkConstSection:
    let kw = ($n.kind).replace("nnk", "").replace("Section", "").toLowerAscii
    kw & " " & n[0][0].repr.replace("*", "")
  of nnkForStmt: "for"
  of nnkWhileStmt: "while"
  of nnkIfStmt: "if"
  of nnkWhenStmt: "when"
  of nnkBlockStmt: "block"
  of nnkCaseStmt: "case"
  of nnkAsgn: short(n[0].repr & " =")
  of nnkCommentStmt: "##"
  of nnkPragma: "{.pragma.}"
  of nnkDiscardStmt: "discard"
  of nnkInfix: n[0].strVal
  else: ($n.kind).replace("nnk", "").toLowerAscii

proc isComment(s: string): bool = s.strip.startsWith("#")
proc isBlank(s: string): bool = s.strip.len == 0

proc svBefore*(nb: Nb, i: int) = svStmts[i].before = nb.doc.blocks.len
proc svAfter*(nb: Nb, i: int) =
  svStmts[i].after = nb.doc.blocks.len
  svStmts[i].watched = true

macro sourceView*(path: static string): untyped =
  ## Compiles the notebook at `path` (relative to the module that calls it), watched.
  let file = if path.isAbsolute: path else: getProjectPath() / path
  let src = staticRead(file)
  let lines = src.splitLines
  let ast = parseStmt(src, filename = file)
  var starts: seq[int]
  for s in ast: starts.add s.minLine
  # the lines of statement i: from after the end of the one before (its comments above it) to
  # before the next one starts, without the blank lines and the comments that belong to the next
  var spans: seq[(int, int, int)]
  for i, s in ast:
    let code = starts[i]
    var last = (if i + 1 < starts.len: starts[i + 1] - 1 else: lines.len)
    while last > code and (lines[last - 1].isBlank or lines[last - 1].isComment and
        (i + 1 < starts.len)): dec last
    var first = code
    while first > 1 and lines[first - 2].isComment and
        (i == 0 or first - 1 > spans[^1][2]): dec first
    spans.add (first, code, last)
  result = newStmtList()
  result.add quote do:
    svSource = `src`
    svFile = `file`.extractFilename
  # ---- the counts, around each statement
  var inited = false
  for i, s in ast:
    let (first, code, last) = spans[i]
    let head = headOf(s)
    result.add quote do:
      svStmts.add SvStmt(first: `first`, code: `code`, last: `last`, head: `head`)
    let saving = s.kind == nnkIdent and s.eqIdent("nbSave") or
      s.kind in {nnkCall, nnkCommand} and s[0].kind == nnkIdent and s[0].eqIdent("nbSave")
    if saving:
      result.add newCall(ident"svFinish", ident"nb", newLit(i))
      continue
    if inited: result.add newCall(ident"svBefore", ident"nb", newLit(i))
    result.add s
    if inited: result.add newCall(ident"svAfter", ident"nb", newLit(i))
    if head.startsWith("nbInit"):
      inited = true
  # ---- end of the counts

newNbBlock(NbSvMark):
  index: int
  toHtml:
    "<!--sv:" & $blk.index & "-->"

newNbBlock(NbSvData):
  data: string
  toHtml:
    "<script type=\"application/json\" id=\"sv-data\">" & blk.data.replace("</", "<\\/") &
      "</script>\n<style>" & svCss & "</style>\n<script>" & svJs & "</script>"

proc kindsOf(blk: NbBlock, into: var seq[string]) =
  into.add blk.kind
  if blk of NbContainer:
    for b in blk.NbContainer.blocks: kindsOf(b, into)

proc dumpOf(blk: NbBlock): JsonNode =
  ## The block as nimib keeps it (its fields, as jsony writes them), long strings cut.
  result = try: parseJson(blk.dump) except CatchableError: %*{"kind": blk.kind}
  proc cut(n: var JsonNode) =
    case n.kind
    of JString:
      if n.str.len > 1200: n = newJString(n.str[0 ..< 1200] & "… (" & $n.str.len & " characters)")
    of JArray:
      for i in 0 ..< n.len:
        var c = n.elems[i]; cut(c); n.elems[i] = c
    of JObject:
      for k in n.keys.toSeq:
        var c = n[k]; cut(c); n[k] = c
    else: discard
  cut(result)

proc svFinish*(nb: var Nb, saveIndex: int, save = true) =
  ## Marks the blocks of every statement, adds the source map and the view, then saves.
  let lines = svSource.splitLines
  var blocks: seq[NbBlock]
  var stmts = newJArray()
  var dumps = newJArray()
  let old = nb.doc.blocks
  var used = 0
  for i, s in svStmts:
    # a block made outside any statement we counted (before nbInit) stays where it was
    let lo = if s.watched: s.before else: used
    let hi = if s.watched: s.after else: used
    while used < lo:
      blocks.add old[used]; inc used
    blocks.add newNbSvMark(index = i)
    var kinds = newJArray()
    var ids = newJArray()
    for b in lo ..< hi:
      var ks: seq[string]
      kindsOf(old[b], ks)
      kinds.add %ks
      ids.add %dumps.len
      dumps.add dumpOf(old[b])
      blocks.add old[b]
    used = max(used, hi)
    let text = lines[s.first - 1 ..< s.last].join("\n")
    stmts.add %*{"i": i, "first": s.first, "code": s.code, "last": s.last, "head": s.head,
                 "kinds": kinds, "dumps": ids, "html": highlightNim(text)}
  while used < old.len:
    blocks.add old[used]; inc used
  let data = %*{"file": svFile, "lines": lines.len, "stmts": stmts, "dumps": dumps,
                "saveAt": (if saveIndex < svStmts.len: svStmts[saveIndex].code else: 0)}
  blocks.add newNbSvData(data = $data)
  nb.doc.blocks = blocks
  if save: nbSave
