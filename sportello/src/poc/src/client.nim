## sportello's page side, compiled with `nim js` and inlined in the nimib page. One page, three
## places it can be read, one way to act in each:
##
## - served by a sportello server: sign in with GitHub, every tap is an event, an agent's replies
##   come back live (WebSocket) under the block they answer;
## - as a claude.ai artifact: every tap is a comment sent to Claude, which wakes the chat that
##   published the page; the reply shows in the artifact's own comment thread;
## - anywhere else (a file, GitHub Pages): taps are kept in this browser and copied as one
##   message to paste in a chat, like the review mode's export.
##
## The page marks its blocks with classes (`sp-decide`, `sp-ask`) and data attributes; nothing in
## the page's HTML depends on which of the three it is.
import std/[dom, json, strutils, asyncjs, jsffi, tables, algorithm]

# ------------------------------------------------------------------------------------ JS glue

type
  WsObj {.importjs: "WebSocket".} = ref object of JsRoot
  Comments = JsObject     # the claude.ai `comments` capability (or undefined)

proc newWs(url: cstring): WsObj {.importjs: "new WebSocket(#)".}
proc onMsg(ws: WsObj, cb: proc(data: cstring)) {.importjs: "#.onmessage = (e) => #(e.data)".}
proc onClose(ws: WsObj, cb: proc()) {.importjs: "#.onclose = #".}
proc wsUrl(path: cstring): cstring {.importjs: "(location.protocol=='https:'?'wss://':'ws://')+location.host+#".}
proc httpGet(url: cstring): Future[cstring] {.importjs:
  "fetch(#, {credentials:'same-origin'}).then(r => r.ok ? r.text() : Promise.reject(r.status))".}
proc httpPost(url, body: cstring): Future[cstring] {.importjs:
  "fetch(#, {method:'POST', credentials:'same-origin', headers:{'Content-Type':'application/json'}, body:#}).then(async r => JSON.stringify({ok: r.ok, body: await r.text()}), e => JSON.stringify({ok: false, body: JSON.stringify({error: String(e)})}))".}
proc served(): bool {.importjs: "(function(){return /^https?:/.test(location.protocol)})(@)".}
proc claudeUse(name: cstring): Future[Comments] {.importjs:
  "(window.claude && window.claude.use ? window.claude.use(#) : Promise.resolve(null))".}
proc isNull(x: JsObject): bool {.importjs: "(# == null)".}
proc lsGet(k: cstring): cstring {.importjs: "(function(k){try{return localStorage.getItem(k)||''}catch(e){return ''}})(#)".}
proc lsSet(k, v: cstring) {.importjs: "(function(k,v){try{localStorage.setItem(k,v)}catch(e){}})(#,#)".}
proc copyText(s: cstring): Future[void] {.importjs: "navigator.clipboard.writeText(#)".}
proc selectionRange(): Range {.importjs: "(function(){const s=getSelection(); return s && !s.isCollapsed && s.rangeCount ? s.getRangeAt(0) : null})(@)".}
proc rangeText(r: Range): cstring {.importjs: "#.toString()".}
proc commonNode(r: Range): Node {.importjs: "#.commonAncestorContainer".}
proc closestEl(n: Node, sel: cstring): Element {.importjs:
  "(function(n,s){const e = n.nodeType===1 ? n : n.parentElement; return e ? e.closest(s) : null})(#,#)".}
proc closest(e: Element, sel: cstring): Element {.importjs: "#.closest(#)".}
proc dataset(e: Element, k: cstring): cstring {.importjs: "(#.dataset[#]||'')".}
proc setHidden(e: Element, h: bool) {.importjs: "#.hidden = #".}
proc nowIso(): cstring {.importjs: "new Date(@).toISOString().slice(0,19)+'Z'".}
proc shortTime(iso: cstring): cstring {.importjs:
  "new Date(#).toLocaleString([], {day:'numeric', month:'short', hour:'2-digit', minute:'2-digit'})".}
proc ago(iso: cstring): cstring {.importjs:
  "(function(t){const s=(Date.now()-new Date(t))/1000; return s<90?'just now':s<5400?Math.round(s/60)+' min ago':Math.round(s/3600)+' h ago'})(#)".}
proc encodeUri(s: cstring): cstring {.importjs: "encodeURIComponent(#)".}
proc locPath(): cstring {.importjs: "(function(){return location.pathname})(@)".}
proc reload() {.importjs: "location.reload(@)".}
type Walker {.importjs: "TreeWalker".} = ref object of JsRoot
proc textWalker(root: Element): Walker {.importjs: "document.createTreeWalker(#, NodeFilter.SHOW_TEXT)".}
proc nextNode(w: Walker): Node {.importjs: "#.nextNode()".}
proc newRange(): Range {.importjs: "document.createRange(@)".}
proc setStart(r: Range, n: Node, o: int) {.importjs: "#.setStart(#, #)".}
proc setEnd(r: Range, n: Node, o: int) {.importjs: "#.setEnd(#, #)".}
proc cloneRange(r: Range): Range {.importjs: "#.cloneRange()".}
proc toggleCls(e: Element, c: cstring, on: bool) {.importjs: "#.classList.toggle(#, #)".}
proc hidden(e: Element): bool {.importjs: "#.hidden".}
proc surround(r: Range, e: Element) {.importjs: "#.surroundContents(#)".}
proc setTimeout(cb: proc(), ms: int) {.importjs: "setTimeout(#, #)".}

proc el(tag: string, cls = "", text = ""): Element =
  result = document.createElement(tag)
  if cls != "": result.className = cls
  if text != "": result.textContent = text   # text only: names and replies are never markup

# ------------------------------------------------------------------------------------ state

type Mode = enum mOffline, mClaude, mServer

let cfg = document.getElementById("sportello")
let page = $cfg.dataset("page")
let pageTitle = $cfg.dataset("title")
var
  mode = mOffline
  me = ""             # GitHub login (server mode)
  myRole = ""
  canGithub, canDev = false
  agents = newJObject()
  events: seq[JsonNode]   # server mode: the page's log
  outbox: seq[JsonNode]   # offline mode: what to copy to a chat
  comments: Comments      # claude mode
  pending: Range          # the selection "Ask about this" is for

proc load() =
  let saved = $lsGet(cstring("sportello:" & page))
  outbox = @[]
  if saved.startsWith("["):
    try: outbox = parseJson(saved).getElems
    except: outbox = @[]
proc keep() = lsSet(cstring("sportello:" & page), cstring($(%outbox)))

# ------------------------------------------------------------------------------------ the dock

let dock = el("div", "sp-dock")
let dockBtn = el("button", "sp-dock-btn")
let panel = el("div", "sp-panel")
let askSel = el("button", "sp-ask-sel", "Ask about this")
let banner = el("div", "sp-banner")
dockBtn.setAttribute("type", "button"); askSel.setAttribute("type", "button")
panel.setHidden(true); askSel.setHidden(true); banner.setHidden(true)
dock.appendChild(askSel); dock.appendChild(dockBtn)
document.body.appendChild(panel); document.body.appendChild(dock); document.body.appendChild(banner)

proc agentLine(): string =
  var parts: seq[string]
  for name, at in agents: parts.add name & " " & $ago(cstring(at.getStr))
  if parts.len == 0: "no agent has looked yet" else: "seen: " & parts.join(", ")

proc openThreadsCount(): int =
  var answered: Table[string, bool]
  for e in events:
    if e["kind"].getStr == "reply" and e["role"].getStr == "agent": answered[e["ref"].getStr] = true
  for e in events:
    if e["role"].getStr != "agent" and e["kind"].getStr notin ["reply", "version"] and
       not answered.hasKey($e["seq"].getInt): inc result

proc renderDock() =
  case mode
  of mServer:
    let n = openThreadsCount()
    dockBtn.textContent = cstring(if me == "": "Sign in" else: "@" & me &
      (if n > 0: " · " & $n & " waiting" else: " · all answered"))
  of mClaude: dockBtn.textContent = "Talking to Claude"
  of mOffline:
    dockBtn.textContent = cstring(if outbox.len == 0: "Notes" else: "Copy " & $outbox.len & " for chat")

# ------------------------------------------------------------------------------------ server mode

proc threadOf(seq: int): seq[JsonNode] =
  for e in events:
    if e["kind"].getStr == "reply" and e["ref"].getStr == $seq: result.add e

proc whoLine(e: JsonNode): string =
  let r = e["role"].getStr
  (if r == "agent": "🤖 " else: "@") & e["who"].getStr & " · " & $shortTime(cstring(e["at"].getStr))

proc renderReplies(box: Element, start: JsonNode) =
  for r in threadOf(start["seq"].getInt):
    let p = el("div", "sp-reply sp-" & r["role"].getStr)
    p.appendChild el("div", "sp-who", whoLine(r))
    p.appendChild el("div", "sp-text", r["text"].getStr)
    box.appendChild p

proc markQuotes() =
  ## a comment on some words marks them, as the review mode does (simplest form: one text node)
  for m in document.querySelectorAll("mark.sp-mark"):
    m.parentNode.replaceChild(document.createTextNode(m.textContent), m)
  for e in events:
    if e["kind"].getStr != "comment" or e{"anchor"}.isNil: continue
    let q = e["anchor"]{"quote"}.getStr
    if q.len < 2: continue
    let walker = textWalker(document.querySelector("main"))
    var n = walker.nextNode()
    while n != nil:
      let at = ($n.nodeValue).find(q)
      if at >= 0 and n.parentNode.Element.closest(".sp-dock, .sp-panel, script, style, mark") == nil:
        let r = newRange()
        r.setStart(n, at); r.setEnd(n, at + q.len)
        let m = el("mark", "sp-mark")
        m.setAttribute("data-seq", cstring($e["seq"].getInt))
        r.surround(m)
        break
      n = walker.nextNode()

proc renderServer() =
  # each decision / ask block: the latest choice, who, and the agent's replies
  for blk in document.querySelectorAll(".sp-decide, .sp-ask"):
    let id = $blk.dataset("spId")
    let status = blk.querySelector(".sp-status")
    status.innerHTML = ""
    var last: JsonNode = nil
    for e in events:
      if e["ref"].getStr == id and e["kind"].getStr in ["decision", "answer"]: last = e
    for b in blk.querySelectorAll(".sp-opt"):
      b.toggleCls("sp-chosen", last != nil and $b.dataset("choice") == last["choice"].getStr)
      if myRole != "decider": b.setAttribute("title", "only this page's deciders choose")
    if last != nil:
      status.appendChild el("div", "sp-who", (if last["kind"].getStr == "decision": "Decided by " else: "Answered by ") & whoLine(last))
      if last["kind"].getStr == "answer": status.appendChild el("div", "sp-text", last["text"].getStr)
      renderReplies(status, last)
      if threadOf(last["seq"].getInt).len == 0: status.appendChild el("div", "sp-wait", "waiting for the agent…")
  # the panel: every thread, newest first
  panel.innerHTML = ""
  let head = el("div", "sp-panel-head")
  head.appendChild el("strong", "", pageTitle)
  head.appendChild el("span", "sp-agents", agentLine())
  panel.appendChild head
  if me == "":
    let row = el("div", "sp-signin")
    if canGithub:
      let a = el("a", "sp-btn", "Sign in with GitHub")
      a.setAttribute("href", cstring("/auth/login?back=" & $encodeUri(locPath())))
      row.appendChild a
    if canDev:
      for who in ["pietroppeter", "a-visitor"]:
        let a = el("a", "sp-btn", "dev: sign in as " & who)
        a.setAttribute("href", cstring("/auth/dev?as=" & who & "&back=" & $encodeUri(locPath())))
        row.appendChild a
    panel.appendChild row
  else:
    panel.appendChild el("p", "sp-muted", "Signed in as @" & me & " (" & myRole &
      (if myRole == "decider": ": your taps are decisions)" else: ": you can comment, a decider decides)"))
  var starts: seq[JsonNode]
  for e in events:
    if e["kind"].getStr in ["comment", "decision", "answer"]: starts.add e
  starts.reverse
  if starts.len == 0: panel.appendChild el("p", "sp-muted", "Nothing yet. Tap a choice, answer a question, or select some text.")
  for e in starts:
    let t = el("div", "sp-thread")
    let k = e["kind"].getStr
    let what = case k
      of "decision": "chose “" & e["choice"].getStr & "” on " & e["ref"].getStr
      of "answer": "answered " & e["ref"].getStr
      else: (if e{"anchor"}.isNil: "commented" else: "on “" & e["anchor"]["quote"].getStr & "”")
    t.appendChild el("div", "sp-who", whoLine(e) & " " & what)
    if e["text"].getStr != "": t.appendChild el("div", "sp-text", e["text"].getStr)
    renderReplies(t, e)
    panel.appendChild t
  markQuotes()
  renderDock()

proc apply(e: JsonNode) =
  events.add e
  if e["kind"].getStr == "version":
    banner.innerHTML = ""
    banner.appendChild el("span", "", "New version from 🤖 " & e["who"].getStr &
      (if e["text"].getStr != "": ": " & e["text"].getStr else: ""))
    let b = el("button", "sp-btn", "Reload")
    b.addEventListener("click", proc(ev: Event) = reload())
    banner.appendChild b
    banner.setHidden(false)
  renderServer()

proc connect() =
  let ws = newWs(wsUrl(cstring("/api/p/" & page & "/live")))
  ws.onMsg proc(data: cstring) =
    let m = parseJson($data)
    case m["t"].getStr
    of "event":
      if m["event"]["page"].getStr == page: apply(m["event"])
    of "agents": agents = m["agents"]; renderServer()
  ws.onClose proc() = setTimeout(connect, 3000)

proc startServer(meJson: JsonNode) {.async.} =
  mode = mServer
  me = meJson{"login"}.getStr
  myRole = meJson{"role"}.getStr
  canGithub = meJson{"github"}.getBool
  canDev = meJson{"dev"}.getBool
  agents = meJson{"agents"}
  if agents.isNil: agents = newJObject()
  events = parseJson($(await httpGet(cstring("/api/p/" & page & "/events")))).getElems
  document.body.classList.add("sp-live")
  renderServer()
  connect()

proc postEvent(j: JsonNode, status: Element): Future[bool] {.async.} =
  if me == "":
    renderServer()
    panel.setHidden(false)
    status.textContent = "Sign in first (bottom right)."
    return false
  let r = parseJson($(await httpPost(cstring("/api/p/" & page & "/events"), cstring($j))))
  if r["ok"].getBool: return true
  var msg = r["body"].getStr
  try: msg = parseJson(msg){"error"}.getStr(msg) except: discard
  status.textContent = cstring("Not sent: " & msg)
  return false

# ------------------------------------------------------------------------------------ claude mode

proc toClaude(target: Element, text: string, status: Element) {.async.} =
  ## the comment goes to Claude, and wakes the chat that published this artifact
  status.textContent = "Sending to Claude…"
  try:
    let can = $(await comments.canSendToClaude().to(Future[cstring]))
    let anchor = await comments.anchorFor(target).to(Future[JsObject])
    if can == "available":
      discard await comments.sendToClaude(js{anchor: anchor, text: cstring(text)}).to(Future[JsObject])
      status.textContent = "Sent to Claude ✓ The reply comes in the comment thread on this block."
    else:
      discard await comments.create(js{anchor: anchor, text: cstring(text)}).to(Future[JsObject])
      status.textContent = cstring("Saved as a comment (Claude can't be reached from here: " & can & ").")
  except:
    status.textContent = "Not sent. Copy it instead: " & cstring(text)

# ------------------------------------------------------------------------------------ actions

proc describe(blk: Element, choice, text: string): string =
  ## one message a person or an agent can read without the page
  let q = $blk.dataset("spQuestion")
  if blk.classList.contains("sp-decide"):
    result = "Decision on “" & q & "” (" & $blk.dataset("spId") & "): " & choice
    if text != "": result.add "\nWhy: " & text
  else:
    result = "Answer to “" & q & "” (" & $blk.dataset("spId") & "): " & text
  result.add "\n(from the page “" & pageTitle & "”)"

proc act(blk: Element, kind, choice, text: string) {.async.} =
  let status = blk.querySelector(".sp-status")
  let id = $blk.dataset("spId")
  case mode
  of mServer:
    discard await postEvent(%*{"kind": kind, "ref": id, "choice": choice, "text": text}, status)
    return   # the server's echo (WebSocket) redraws the card
  of mClaude:
    await toClaude(blk, describe(blk, choice, text), status)
  of mOffline:
    outbox.add %*{"kind": kind, "ref": id, "choice": choice, "text": text, "at": $nowIso(),
                  "message": describe(blk, choice, text)}
    keep()
    status.textContent = "Kept in this browser. Copy it for a chat with the button at the bottom."
    renderDock()
  for b in blk.querySelectorAll(".sp-opt"): b.toggleCls("sp-chosen", $b.dataset("choice") == choice)

proc wireOpt(b, o: Element) =
  # a proc per button: closures made in a loop would all share the loop's last element
  o.addEventListener("click", proc(ev: Event) =
    let why = b.querySelector("textarea")
    discard act(b, "decision", $o.dataset("choice"), (if why == nil: "" else: $why.value)))

proc wireAsk(b: Element) =
  b.querySelector("button").addEventListener("click", proc(ev: Event) =
    let ta = b.querySelector("textarea")
    if ($ta.value).strip == "": return
    discard act(b, "answer", "", $ta.value)
    ta.value = "")

for blk in document.querySelectorAll(".sp-decide"):
  for opt in blk.querySelectorAll(".sp-opt"): wireOpt(blk, opt)
for blk in document.querySelectorAll(".sp-ask"): wireAsk(blk)

# ask about selected words
document.addEventListener("selectionchange", proc(ev: Event) =
  if document.body.classList.contains("rv-on"): askSel.setHidden(true); return   # review mode has its own bar
  let r = selectionRange()
  if r != nil and ($rangeText(r)).strip.len > 1 and
     r.commonNode.closestEl("main") != nil and r.commonNode.closestEl(".sp-decide, .sp-ask, .sp-panel") == nil:
    pending = r
    askSel.setHidden(false)
  else:
    setTimeout(proc() = (if selectionRange() == nil: askSel.setHidden(true)), 400))
askSel.addEventListener("pointerdown", proc(ev: Event) = ev.preventDefault())   # keep the selection

proc composer(quote: string, target: Element) =
  panel.innerHTML = ""
  panel.appendChild el("div", "sp-who", "About “" & quote & "”")
  let ta = el("textarea", "sp-input")
  ta.setAttribute("rows", "3"); ta.setAttribute("placeholder", "Your question or note for the agent")
  let send = el("button", "sp-btn sp-primary", "Send")
  let status = el("div", "sp-status")
  panel.appendChild ta; panel.appendChild send; panel.appendChild status
  panel.setHidden(false)
  ta.focus()
  send.addEventListener("click", proc(ev: Event) =
    let text = $ta.value
    if text.strip == "": return
    let msg = "On “" & quote & "”: " & text & "\n(from the page “" & pageTitle & "”)"
    case mode
    of mServer:
      proc sendIt() {.async.} =
        if await postEvent(%*{"kind": "comment", "text": text, "anchor": {"quote": quote}}, status):
          panel.setHidden(true)
      discard sendIt()
    of mClaude: discard toClaude(target, msg, status)
    of mOffline:
      outbox.add %*{"kind": "comment", "quote": quote, "text": text, "at": $nowIso(), "message": msg}
      keep(); renderDock()
      status.textContent = "Kept. Copy it for a chat with the button at the bottom.")

askSel.addEventListener("click", proc(ev: Event) =
  if pending == nil: return
  let quote = ($rangeText(pending)).strip
  let target = pending.commonNode.closestEl("p, li, pre, h2, h3, td, blockquote, figure")
  askSel.setHidden(true)
  if mode == mClaude:
    # the shell's own composer, with the words quoted; its "Send to Claude" wakes the chat
    discard comments.openComposer(js{range: pending})
  else: composer(quote, if target == nil: document.querySelector("main") else: target))

# the dock button
proc copyOutbox() {.async.} =
  var parts = @["Notes from the page “" & pageTitle & "” (" & page & "):", ""]
  for i, o in outbox: parts.add $(i + 1) & ". " & o["message"].getStr.replace("\n", "\n   ")
  parts.add ""
  parts.add "```yaml\n# for an agent\npage: " & page & "\nnotes: " & $(%outbox) & "\n```"
  let text = parts.join("\n")
  panel.innerHTML = ""
  panel.appendChild el("div", "sp-who", "Paste this in the chat with the agent:")
  let ta = el("textarea", "sp-input")
  ta.value = cstring(text); ta.setAttribute("rows", "8")
  panel.appendChild ta
  let clear = el("button", "sp-btn", "Clear notes")
  clear.addEventListener("click", proc(ev: Event) = outbox = @[]; keep(); renderDock(); panel.setHidden(true))
  panel.appendChild clear
  panel.setHidden(false)
  try: await copyText(cstring(text)) except: discard

dockBtn.addEventListener("click", proc(ev: Event) =
  case mode
  of mServer:
    if panel.hidden: renderServer()
    panel.setHidden(not panel.hidden)
  of mClaude:
    panel.innerHTML = ""
    panel.appendChild el("p", "", "Your taps and questions on this page go to the Claude chat that published it, as comments. " &
      "Its replies show in the page's comment threads (the comment button at the top).")
    panel.setHidden(not panel.hidden)
  of mOffline:
    if outbox.len > 0: discard copyOutbox()
    else:
      panel.innerHTML = ""
      panel.appendChild el("p", "", "This copy of the page is not connected. Your taps are kept in this browser, " &
        "and this button copies them as one message for a chat.")
      panel.setHidden(not panel.hidden))

# ------------------------------------------------------------------------------------ start

proc start() {.async.} =
  load()
  renderDock()
  if served():
    try:
      let j = parseJson($(await httpGet(cstring("/api/me?page=" & page))))
      if j.hasKey("agents"): await startServer(j); return
    except: discard
  let c = await claudeUse("comments")
  if not c.isNull:
    comments = c
    mode = mClaude
    document.body.classList.add("sp-claude")
    renderDock()

discard start()
