## magro: a small Lean 4 kernel in Nim ("magro" is Italian for lean). It reads an export file
## (NDJSON, format 3.1, as written by `leanexport`) and checks every declaration in it.
## Exit codes follow the Lean Kernel Arena: 0 accept, 1 reject, 2 decline.
##   nim c -d:release magro.nim && ./magro file.ndjson     (or the file in $IN)
import std/[os, times, strutils]
import magro/decls

when isMainModule:
  let path = if paramCount() >= 1: paramStr(1) else: getEnv("IN")
  if path == "":
    quit "usage: magro <export.ndjson>", 3
  let t0 = cpuTime()
  var why: string
  var n = 0
  let v = checkExport(readFile(path), why, n)
  stderr.writeLine "magro: ", v, " (", n, " declarations, ", formatFloat(cpuTime() - t0, ffDecimal, 2), "s)",
    (if why.len > 0: ": " & why else: "")
  quit(case v
       of vAccept: 0
       of vReject: 1
       of vDecline: 2)
