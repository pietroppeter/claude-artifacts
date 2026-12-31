## Times one query on 500,000 rows: by hand and through narwy. `sh speed.sh` runs it in C and in JavaScript.
import std/[random, sequtils, monotimes, times, algorithm, strformat]
import lib/narwy except Column
when not defined(js):
  import lib/narwy/[nanuq, datamancer]
  import handq
  import pkg/datamancer as dm
const n = 500_000
var r = initRand(1)
let g = newSeqWith(n, r.sample(["snow", "ice", "rain", "hail", "fog"]))
let x = newSeqWith(n, r.rand(100.0))
template time(name: string, b: untyped) =
  var t: seq[float]
  for k in 1 .. 7:
    let s = getMonoTime()
    discard b
    t.add float((getMonoTime() - s).inMicroseconds) / 1000
  t.sort
  echo name, "\t", t[3], "\t", t[0]
proc mine(f: narwy.Frame): narwy.Frame =
  f.filter(col("x") > 10.0).groupBy("g").agg(col("x").mean.alias("mean"), col("x").max.alias("max")).sort("g")
let p = plain(["g", "x"], [column(g), column(x)])
time (when defined(js): "own, JavaScript" else: "own, C"), mine(p)
when not defined(js):
  let d = toDf({"g": g, "x": x})
  let q = handq.make(g, x)
  time "Datamancer, by hand", d.filter(f{float: `x` > 10.0}).group_by("g").summarize(
    f{float: "mean" << mean(`x`)}, f{float: "max" << max(`x`)}).arrange("g")
  time "Datamancer, through narwy", mine(fromNative(d))
  time "nanuq, by hand", byHand(q)
  time "nanuq, lazily by hand", lazily(q)
  time "nanuq, through narwy", mine(fromNative(q))
