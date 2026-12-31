## Asks nanuq and Datamancer everything the page asks narwy's own backend, and writes data/answers.json.
## nim r -d:release answers.nim [how many random programs]
import std/[json, math, os, osproc, strutils]
import lib/[narwy, questions, programs]
import lib/narwy/nanuq as bear
import lib/narwy/datamancer as mancer

const shown = 200                  ## the page has these programs; the rest is only checked here
let many = if paramCount() > 0: parseInt(paramStr(1)) else: 5000

proc differ(a, b: Frame): string =
  ## Where two answers differ, "" when they are the same. Floats may differ in the last digits: sums in another order.
  if a.names != b.names: return "names"
  if a.height != b.height: return "rows: " & $a.height & " and " & $b.height
  for n in a.names:
    let x = a.column(n)
    let y = b.column(n)
    var known = false
    for i in 0 ..< x.len:
      if x.miss(i) != y.miss(i): return n & ", row " & $i & ": " & x.text(i) & " and " & y.text(i)
      if x.miss(i): continue
      known = true
      if x.kind != y.kind: return n & " is " & $x.kind & " and " & $y.kind
      if x.kind == kFloat:
        if abs(x.floats[i] - y.floats[i]) > 1e-9 * max(1.0, abs(y.floats[i])): return n & ", row " & $i & ": " & $x.floats[i] & " and " & $y.floats[i]
      elif x.text(i) != y.text(i): return n & ", row " & $i & ": " & x.text(i) & " and " & y.text(i)

proc three(c: Columns): array[3, Frame] =
  [Frame(Plain(cols: c)), NanuqFrame().build(c), DatamancerFrame().build(c)]

var bad, compared, rows = 0
proc check(what: string; got: array[3, Frame]): JsonNode =
  for k in [0, 2]:
    inc compared
    let d = differ(got[k], got[1])
    if d.len > 0:
      inc bad
      echo what, " ", ["own", "", "datamancer"][k], ": ", d
  rows += got[1].height
  %*{"n": cells(got[1]), "d": cells(got[2])}

var penguinAnswers = newJArray()
let birds = three(penguins())
for g in 0 ..< groups.len:
  for a in 0 ..< aggs.len:
    for s in 0 ..< stops.len:
      penguinAnswers.add check("penguins " & $[g, a, s], [ask(birds[0], g, a, s), ask(birds[1], g, a, s), ask(birds[2], g, a, s)])

(bad, compared, rows) = (0, 0, 0)
var programAnswers = newJArray()
for seed in 0 ..< many:
  let p = invent(seed, small = seed < shown)
  let d = three(p.diary)
  let b = three(p.boats)
  let j = check("program " & $seed & " " & p.code, [p.run(d[0], b[0]), p.run(d[1], b[1]), p.run(d[2], b[2])])
  if seed < shown: programAnswers.add j

let here = currentSourcePath().parentDir
proc shop(file: string): string =
  let (text, code) = execCmdEx("nim r --hints:off --warnings:off " & file, workingDir = here / "shop")
  doAssert code == 0, text
  text.strip(leading = false)

let made = %*{"penguins": penguinAnswers, "programs": programAnswers, "many": many, "compared": compared, "bad": bad, "rows": rows,
  "shop": {"bear": shop("bear_app.nim"), "mancer": shop("mancer_app.nim"), "joins": shop("joins.nim"), "missing": shop("missing.nim")}}
writeFile(here / "data" / "answers.json", $made)
echo many, " programs, ", compared, " answers compared with nanuq's, ", rows, " rows, ", bad, " differ"
