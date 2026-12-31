## The questions of the penguin counter: the page asks narwy's own backend, live; answers.nim asked nanuq and Datamancer.
import std/strutils
import narwy

const
  groups* = ["species", "island", "sex"]
  aggs* = ["how many", "average weight", "heaviest minus lightest", "share over 4 kg", "grams per mm of flipper"]
  stops* = [2500, 3000, 3500, 4000, 4500, 5000, 5500, 6000]

proc penguins*(): Columns =
  ## The Palmer penguins (CC0), from the file the build reads; NA is a missing value.
  const csv = staticRead("../data/penguins.csv")
  let lines = csv.strip.splitLines
  let names = lines[0].split(',')
  result = Columns(len: lines.len - 1)
  for want in ["species", "island", "sex", "body_mass_g", "flipper_length_mm"]:
    var at = -1
    for k, n in names:
      if n.strip(chars = {'"'}) == want: at = k
    var strs = newSeq[string](result.len)
    for i in 0 ..< result.len: strs[i] = lines[i + 1].split(',')[at].strip(chars = {'"'})
    var c: Column
    if want in ["body_mass_g", "flipper_length_mm"]:
      var ints = newSeq[int](result.len)
      for i, s in strs:
        if s != "NA": ints[i] = parseInt(s)
      c = column(ints)
    else: c = column(strs)
    for i, s in strs:
      if s == "NA": c.setMiss(i)
    result.names.add want
    result.data.add c

proc aggregate*(k: int): Expr =
  let mass = col("body_mass_g")
  case k
  of 0: len().alias("penguins")
  of 1: mass.mean.alias("grams")
  of 2: (mass.max - mass.min).alias("grams")
  of 3: ((mass > 4000).sum / len()).alias("share")
  else: (mass.sum / col("flipper_length_mm").sum).alias("g_per_mm")

proc ask*(f: Frame; g, a, s: int): Frame =
  f.filter(col("body_mass_g") >= stops[s]).groupBy(groups[g]).agg(aggregate(a)).sort(groups[g])

proc askCode*(g, a, s: int): string =
  "penguins\n  .filter(" & code(col("body_mass_g") >= stops[s]) &
    ")\n  .groupBy(\"" & groups[g] & "\")\n  .agg(" & code(aggregate(a)) & ")\n  .sort(\"" & groups[g] & "\")"

proc cells*(f: Frame): string =
  ## Names and cells as text, a line for each row: what the page compares.
  result = f.names.join("\t")
  var cs: seq[Column]
  for n in f.names: cs.add f.column(n)
  for i in 0 ..< f.height:
    result.add "\n"
    for k, c in cs: result.add (if k > 0: "\t" else: "") & c.text(i)
