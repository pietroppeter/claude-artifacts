## The two-editor playground of the quaderno page, compiled with `nim js`.
## Ann and Bob each hold a replica of the same CRDT (poc/src/crdt.nim, the
## very file the quaderno server runs). Ops travel over a pretend network
## that can be cut on either side; on reconnect the queued ops flow and
## both texts converge.
import std/[dom, strutils]
import poc/src/crdt

type Side = object
  name: string
  doc: Doc
  ta: TextAreaElement
  online: bool
  outbox: seq[(float, Op)]   # (time it may arrive, op)

proc now(): float {.importjs: "performance.now()".}
proc setInterval(cb: proc(), ms: int) {.importjs: "setInterval(#, #)".}
proc setTimeout(cb: proc(), ms: int) {.importjs: "setTimeout(#, #)".}
proc el(id: string): Element = document.getElementById(id.cstring)

proc toUnits(s: string, n: int): int =
  for i, r in s.runes:
    if i >= n: break
    result += (if r.len == 4: 2 else: 1)
proc toRunes(s: string, units: int): int =
  var u = 0
  for r in s.runes:
    if u >= units: break
    u += (if r.len == 4: 2 else: 1)
    inc result

const start = "Meeting notes\n- agenda: release\n"
var sides: array[2, Side]
var slow = false

proc esc(s: string): string =
  s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"))

proc render() =
  for i in 0..1:
    let s = sides[i]
    el("pg-flight-" & $i).textContent = cstring(
      if s.outbox.len == 0: "nothing to send"
      elif not s.online: $s.outbox.len & " ops waiting (offline)"
      elif not sides[1-i].online: $s.outbox.len & " ops waiting (" & sides[1-i].name & " is offline)"
      else: $s.outbox.len & " ops in flight")
    el("pg-net-" & $i).textContent = cstring(if s.online: "online" else: "offline")
    el("pg-net-" & $i).className = cstring("pg-net " & (if s.online: "on" else: "off"))
  let same = sides[0].doc.text == sides[1].doc.text
  el("pg-state").textContent = cstring(
    if same: "✓ same text on both sides" else: "… texts differ until the ops arrive")
  el("pg-state").className = cstring("pg-state " & (if same: "same" else: "differ"))
  # inside Ann's replica: every char with its id, tombstones struck through
  var h = ""
  for (id, ch, del) in sides[0].doc.chars:
    let shown = if ch == "\n": "↵" elif ch == " ": "␣" else: esc(ch)
    h.add "<span class=\"pg-ch" & (if del: " del" else: "") & " c-" & id.client &
      "\" title=\"" & $id.clock & "@" & id.client & "\">" & shown &
      "<small>" & $id.clock & "</small></span>"
  el("pg-items").innerHTML = h.cstring

proc applyRemote(i: int, op: Op) =
  let s = addr sides[i]
  let old = $s.ta.value
  let a = s.doc.idAt(old.toRunes(s.ta.selectionStart))
  let b = s.doc.idAt(old.toRunes(s.ta.selectionEnd))
  s.doc.apply(op)
  let t = s.doc.text
  s.ta.value = t.cstring
  s.ta.selectionStart = t.toUnits(s.doc.posOf(a))
  s.ta.selectionEnd = t.toUnits(s.doc.posOf(b))

proc tick() =
  let t = now()
  var changed = false
  for i in 0..1:
    if sides[i].online and sides[1-i].online:
      var rest: seq[(float, Op)]
      for (due, op) in sides[i].outbox:
        if due <= t: applyRemote(1-i, op); changed = true
        else: rest.add (due, op)
      sides[i].outbox = rest
  if changed: render()

proc edited(i: int) =
  let ops = sides[i].doc.diff($sides[i].ta.value)
  let delay = if slow: 900.0 else: 120.0
  for op in ops: sides[i].outbox.add (now() + delay, op)
  render()

proc setOnline(i: int, on: bool) =
  sides[i].online = on
  render()

proc typeInto(i: int, at: int, s: string) =
  ## the scripted demo: put s at visible position `at` as if typed
  let cur = sides[i].doc.text.runes
  let p = min(at, cur.len)
  sides[i].ta.value = cstring(cur[0 ..< p].join & s & cur[p .. ^1].join)
  edited(i)

proc main() =
  sides[0] = Side(name: "Ann", doc: initDoc("ann"), online: true)
  sides[1] = Side(name: "Bob", doc: initDoc("bob"), online: true)
  discard sides[0].doc.localInsert(0, start.runes)
  for op in sides[0].doc.snapshot: sides[1].doc.apply(op)
  for i in 0..1:
    let i = i
    sides[i].ta = TextAreaElement(el("pg-ta-" & $i))
    sides[i].ta.value = start.cstring
    sides[i].ta.addEventListener("input", proc(e: Event) = edited(i))
    el("pg-net-" & $i).addEventListener("click", proc(e: Event) =
      setOnline(i, not sides[i].online))
  el("pg-slow").addEventListener("change", proc(e: Event) =
    slow = InputElement(el("pg-slow")).checked)
  el("pg-demo").addEventListener("click", proc(e: Event) =
    setOnline(0, false); setOnline(1, false)
    let n = sides[0].doc.text.runes.len
    typeInto(0, n, "- Ann: ship on Friday\n")
    let m = sides[1].doc.text.runes.len
    typeInto(1, m, "- Bob: ship on Monday\n")
    # Bob also fixes a word in the line Ann did not touch
    let t = sides[1].doc.text
    let k = t.find("release")
    if k >= 0:
      let r = t[0 ..< k].runes.len
      sides[1].ta.value = cstring(t.runes[0 ..< r].join & "v1.0" & t.runes[r + 7 .. ^1].join)
      edited(1)
    setTimeout(proc() = (setOnline(0, true); setOnline(1, true)), 1600))
  setInterval(tick, 60)
  render()

main()
