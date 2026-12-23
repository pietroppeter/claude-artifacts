## Counts source lines of a Python project (SciPy, scikit-learn, ...) by top-level module.
## Python: code lines only (no blank lines, comments or docstrings).
## C, C++, Cython, Fortran: non-blank lines.  Tests are counted apart.
## Usage: nim r -d:release loc.nim <package dir> > out.tsv
import std/[os, strutils, tables, algorithm, sequtils]

type Kind = enum kPy = "python", kCompiled = "compiled", kTestPy = "tests"

proc langOf(path: string): string =
  case path.splitFile.ext.toLowerAscii
  of ".py": "py"
  of ".pyx", ".pxd", ".pxi": "cython"
  of ".c", ".h": "c"
  of ".cpp", ".hpp", ".cc", ".cxx", ".hh": "cpp"
  of ".f", ".f90", ".f77": "fortran"
  of ".tp": "cython"
  of ".in":
    if path.endsWith(".pyx.in") or path.endsWith(".pxd.in") or path.endsWith(".pxi.in"): "cython"
    else: ""
  else: ""

proc isTest(rel: string): bool =
  "/tests/" in rel or rel.startsWith("tests/") or rel.extractFilename.startsWith("test_") or
    "/testing/" in rel

proc pyCodeLines(src: string): int =
  ## Lines that are not blank, comments, or inside a docstring
  ## (a string literal that starts a statement and spans to its closing quotes).
  var inDoc = ""      # closing delimiter of the docstring we are in
  var inStr = ""      # closing delimiter of a multi-line string that is part of code
  var prevOpen = 0    # open brackets carried over: a string inside them is code
  for raw in src.splitLines:
    let line = raw.strip
    if inDoc.len > 0:
      if inDoc in line: inDoc = ""
      continue
    if inStr.len > 0:
      inc result
      if inStr in line: inStr = ""
      continue
    if line.len == 0 or line.startsWith("#"): continue
    var s = line
    while s.len > 0 and s[0] in {'r', 'R', 'u', 'U', 'b', 'B', 'f', 'F'}: s = s[1..^1]
    if prevOpen == 0 and (s.startsWith("\"\"\"") or s.startsWith("'''")):
      let q = s[0..2]
      if s.count(q) < 2: inDoc = q
      continue
    inc result
    for q in ["\"\"\"", "'''"]:
      if line.count(q) mod 2 == 1: inStr = q
    var q = '\0'          # quote of a one-line string we are in
    var i = 0
    while i < line.len:
      let c = line[i]
      if q != '\0':
        if c == '\\': inc i
        elif c == q: q = '\0'
      elif c == '#': break
      elif c in {'"', '\''}:
        if i + 2 < line.len and line[i+1] == c and line[i+2] == c: i += 2   # triple quotes: handled above
        else: q = c
      elif c in {'(', '[', '{'}: inc prevOpen
      elif c in {')', ']', '}'}: dec prevOpen
      inc i
    if prevOpen < 0 or line.endsWith(":"): prevOpen = 0

when isMainModule:
  let root = paramStr(1).absolutePath
  var counts = initOrderedTable[string, array[Kind, int]]()
  var langs = initCountTable[string]()
  for path in walkDirRec(root, skipSpecial = true):
    let rel = path.relativePath(root)
    if rel.startsWith(".git") or rel.startsWith("doc/") or rel.startsWith("benchmarks/"): continue
    let lang = langOf(path)
    if lang == "": continue
    let module = rel.split('/')[0].changeFileExt("")
    let text = try: readFile(path) except IOError: continue
    let n = if lang == "py": pyCodeLines(text) else: text.splitLines.countIt(it.strip.len > 0)
    discard counts.hasKeyOrPut(module, [0, 0, 0])
    if rel.isTest:
      if lang == "py": counts[module][kTestPy] += n
    elif lang == "py": counts[module][kPy] += n
    else:
      counts[module][kCompiled] += n
      langs.inc(lang, n)
  var rows: seq[(string, array[Kind, int])]
  for k, v in counts:
    if v[kPy] + v[kCompiled] + v[kTestPy] > 0: rows.add (k, v)
  rows.sort(proc (a, b: (string, array[Kind, int])): int = cmp(b[1][kPy] + b[1][kCompiled], a[1][kPy] + a[1][kCompiled]))
  echo "module\tpython\tcompiled\ttests"
  for (k, v) in rows: echo k, "\t", v[kPy], "\t", v[kCompiled], "\t", v[kTestPy]
  var l = "# compiled by language:"
  for k, v in langs: l.add " " & k & "=" & $v
  stderr.writeLine l
