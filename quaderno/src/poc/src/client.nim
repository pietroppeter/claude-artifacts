## Browser side of the live editor, compiled with `nim js`. It keeps a
## replica of the page's CRDT (crdt.nim, the same code the server runs),
## turns textarea edits into ops and merges ops from other editors.
import std/[json, dom, jsffi, random]
import crdt

type WsObj {.importjs: "WebSocket".} = ref object of JsRoot
proc newWs(url: cstring): WsObj {.importjs: "new WebSocket(#)".}
proc send(ws: WsObj, s: cstring) {.importjs: "#.send(#)".}
proc onMsg(ws: WsObj, cb: proc(data: cstring)) {.importjs: "#.onmessage = (e) => #(e.data)".}
proc onClose(ws: WsObj, cb: proc()) {.importjs: "#.onclose = #".}
proc fetchText(url, body: cstring, cb: proc(s: cstring)) {.importjs:
  "fetch(#, {method:'POST', body:#}).then(r => r.text()).then(#)".}
proc cfg(k: cstring): cstring {.importjs: "window.QUADERNO[#]".}
proc wsBase(): cstring {.importjs: "(location.protocol=='https:'?'wss://':'ws://')+location.host".}

# caret positions: the textarea counts UTF-16 units, the CRDT counts code points
proc toUnits(s: string, runesN: int): int =
  for i, r in s.runes:
    if i >= runesN: break
    result += (if r.len == 4: 2 else: 1)
proc toRunes(s: string, units: int): int =
  var u = 0
  for r in s.runes:
    if u >= units: break
    u += (if r.len == 4: 2 else: 1)
    inc result

randomize()
let page = $cfg("page")
var doc = initDoc($cfg("user") & "-" & $rand(1_000_000))
let ta = TextAreaElement(document.getElementById("src"))
let status = document.getElementById("status")
let ws = newWs(wsBase() & cstring("/ws/" & page))
var ready = false

ws.onMsg proc(data: cstring) =
  let j = parseJson($data)
  case j["t"].getStr
  of "snapshot":
    for o in j["ops"]: doc.apply(o.toOp)
    ta.value = doc.text.cstring
    ready = true
  of "ops":
    let old = $ta.value
    let a = doc.idAt(old.toRunes(ta.selectionStart))
    let b = doc.idAt(old.toRunes(ta.selectionEnd))
    for o in j["ops"]: doc.apply(o.toOp)
    ta.value = doc.text.cstring
    let t = doc.text
    ta.selectionStart = t.toUnits(doc.posOf(a))
    ta.selectionEnd = t.toUnits(doc.posOf(b))
  of "peers":
    status.textContent = cstring("live · " & $j["n"].getInt & " editing")
ws.onClose proc() = status.textContent = "disconnected: reload to keep editing"

ta.addEventListener("input", proc(e: Event) =
  if not ready: return
  let ops = doc.diff($ta.value)
  if ops.len > 0:
    var arr = newJArray()
    for op in ops: arr.add op.toJson
    ws.send(cstring($(%*{"t": "ops", "ops": arr}))))

document.getElementById("publish").addEventListener("click", proc(e: Event) =
  fetchText(cstring("/publish/" & page), "", proc(s: cstring) =
    document.getElementById("pubmsg").textContent = s))
document.getElementById("previewBtn").addEventListener("click", proc(e: Event) =
  fetchText("/render", ta.value, proc(s: cstring) =
    document.getElementById("preview").innerHTML = s))
