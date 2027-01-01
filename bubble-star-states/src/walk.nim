## Walks the three machines and prints the rules; with a folder, writes there what replay.mjs needs: every state's bar and every move.
##   nim r -d:release walk.nim [FOLDER]
import std/[os, json, strutils, tables]
import lib/bivio, cases/bubble
for (file, m) in {"iphone-first": bubble(true, first = true), "iphone": bubble(true), "elsewhere": bubble(false)}:
  let sp = m.walk
  echo m.name, ": ", sp.states.len, " states, ", sp.moveCount, " moves", (if sp.truncated: " TRUNCATED" else: "")
  for r in m.rules:
    let v = sp.judge(r)
    echo (if v.ok: "  ✓ " else: "  ✗ "), r.name, (if v.ok: "" else: "  (" & $v.bad & ")\n      " & sp.labelsTo(v.first).join(" → "))
  if paramCount() > 0:
    # what the last move did unseen (`just`) changes nothing in the bar: states that differ only there are one
    var ids = initTable[string, int]()
    var bars, mics, edges = newJArray()
    var of1: seq[int]
    for s in sp.states:
      var t = s
      t.just = jNothing
      let k = m.key(t)
      if k notin ids:
        ids[k] = ids.len
        bars.add %t.bar
        mics.add %t.mic
        edges.add newJArray()
      of1.add ids[k]
    var done = newSeq[bool](ids.len)
    for i, o in of1:
      if done[o]: continue
      done[o] = true
      for e in sp.edges[i]: edges[o].add %*[e.label, of1[e.to]]
    writeFile(paramStr(1) / (file & ".json"), $(%*{"bars": bars, "mics": mics, "edges": edges}))
