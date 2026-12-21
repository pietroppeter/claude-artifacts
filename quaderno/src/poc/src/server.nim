## quaderno server: one binary that serves a markdown repo as a wiki,
## lets people edit pages together live (CRDT over WebSockets) and
## publishes with a git commit (and optional push). Pages are rendered on
## every request, so a publish is live at once: no CI, no redeploy.
##
##   QUADERNO_REPO=./wiki QUADERNO_USERS="ann:pw,bob:pw" ./quaderno
import std/[os, strutils, json, locks, osproc, base64, tables, streams]
import pkg/mummy
import crdt, render

const clientJs = staticRead("../build/client.js")

let
  repo = absolutePath(getEnv("QUADERNO_REPO", "wiki"))
  port = getEnv("PORT", "8080").parseInt
  push = getEnv("QUADERNO_PUSH") == "1"     # git push after each publish
  hookToken = getEnv("QUADERNO_HOOK_TOKEN")  # POST /hook?token=... pulls

var users: Table[string, string]             # name -> password
for pair in getEnv("QUADERNO_USERS").split(','):
  let kv = pair.split(':', 1)
  if kv.len == 2: users[kv[0]] = kv[1]

type Peer = object
  ws: WebSocket
  page: string

var
  lock: Lock
  docs: Table[string, Doc]   # live editing state per page
  peers: seq[Peer]
initLock(lock)

proc safePath(p: string): string =
  ## page path from a URL: relative, .md, no "..", no hidden files
  result = p.strip(chars = {'/'})
  if result == "": result = "index.md"
  if not result.endsWith(".md") or ".." in result or
     result.startsWith('.') or "/." in result or '\\' in result or
     result.contains({'\0'..'\31'}):
    raise newException(ValueError, "bad page path")

proc user(req: Request): string =
  {.cast(gcsafe).}:
    ## HTTP basic auth; "" = not allowed. No users configured = open (local).
    if users.len == 0: return "local"
    let h = req.headers["Authorization"]
    if not h.startsWith("Basic "): return ""
    let kv = decode(h[6..^1]).split(':', 1)
    if kv.len == 2 and users.getOrDefault(kv[0], "\0") == kv[1]: kv[0] else: ""

proc respondHtml(req: Request, html: string, code = 200) =
  var h: HttpHeaders
  h["Content-Type"] = "text/html; charset=utf-8"
  req.respond(code, h, html)

proc askLogin(req: Request) =
  var h: HttpHeaders
  h["WWW-Authenticate"] = "Basic realm=\"quaderno\""
  req.respond(401, h, "login needed")

proc readPage(path: string): string =
  {.cast(gcsafe).}:
    let f = repo / path
    if fileExists(f): readFile(f) else: ""

proc docFor(path: string): var Doc =
  ## caller holds lock. Reload from disk when nobody is editing, so a
  ## `git pull` (or an edit made elsewhere) is picked up.
  {.cast(gcsafe).}:
    var editing = false
    for p in peers:
      if p.page == path: editing = true
    let disk = readPage(path)
    if path notin docs or (not editing and docs[path].text != disk):
      var d = initDoc("server")
      discard d.localInsert(0, disk.runes)
      docs[path] = d
    docs[path]

proc git(args: varargs[string]): (string, int) =
  {.cast(gcsafe).}:
    let p = startProcess("git", repo, args, options = {poUsePath, poStdErrToStdOut})
    let outp = p.outputStream.readAll
    let code = p.waitForExit
    p.close
    (outp, code)

proc publish(path, who: string): string =
  var text: string
  {.cast(gcsafe).}:
    withLock lock: text = docFor(path).text
  createDir(parentDir(repo / path))
  writeFile(repo / path, text)
  discard git("add", "--", path)
  let (o, code) = git("-c", "user.name=" & who, "-c",
    "user.email=" & who & "@quaderno.local", "commit", "-m",
    "Edit " & path & " (quaderno)", "--", path)
  if code != 0 and "nothing to commit" notin o: return "commit failed: " & o
  if push:
    let (po, pc) = git("push")
    if pc != 0: return "committed, push failed: " & po
  let (sha, _) = git("rev-parse", "--short", "HEAD")
  "published " & sha.strip

proc handlerImpl(req: Request) =
  try:
    let path = req.path
    if path == "/" or path == "/index.html":
      req.respondHtml layout("quaderno", indexBody(listPages(repo), mServer),
        "<a class=btn href=\"/edit/new-page.md\">New page</a>", mServer)
    elif path.startsWith("/p/"):
      let p = safePath(path[3..^1])
      if not fileExists(repo / p):
        req.respondHtml(layout("Not found", "<p>No page " & esc(p) &
          ". <a href=\"/edit/" & esc(p) & "\">Create it</a>?</p>", "", mServer), 404)
      else:
        let src = readFile(repo / p)
        req.respondHtml layout(titleOf(src, p), toHtml(src, mServer),
          "<a class=btn href=\"/edit/" & esc(p) & "\">Edit</a>", mServer)
    elif path.startsWith("/edit/"):
      let p = safePath(path[6..^1])
      if req.user == "": req.askLogin; return
      let body = """<p class=status id=status>connecting…</p>
<textarea id=src spellcheck=false></textarea>
<p><button class="btn primary" id=publish>Publish</button>
<button class=btn id=previewBtn>Preview</button> <span class=status id=pubmsg></span></p>
<div id=preview></div>
<script>window.QUADERNO={page:$1,user:$2}</script><script src="/client.js"></script>""" %
        [$(%p), $(%req.user)]
      req.respondHtml layout("Edit " & p, body,
        "<a class=btn href=\"/p/" & esc(p) & "\">View</a>", mServer)
    elif path == "/client.js":
      var h: HttpHeaders
      h["Content-Type"] = "text/javascript"
      req.respond(200, h, clientJs)
    elif path.startsWith("/ws/"):
      let p = safePath(path[4..^1])
      if req.user == "": req.askLogin; return
      let ws = req.upgradeToWebSocket()
      withLock lock:
        peers.add Peer(ws: ws, page: p)
        var ops = newJArray()
        for op in docFor(p).snapshot: ops.add op.toJson
        ws.send($(%*{"t": "snapshot", "ops": ops}))
    elif path.startsWith("/publish/") and req.httpMethod == "POST":
      let p = safePath(path[9..^1])
      let who = req.user
      if who == "": req.askLogin; return
      req.respond(200, emptyHttpHeaders(), publish(p, who))
    elif path == "/render" and req.httpMethod == "POST":
      req.respondHtml toHtml(req.body, mServer)
    elif path == "/hook" and req.httpMethod == "POST" and hookToken != "" and
         req.queryParams["token"] == hookToken:
      let (o, _) = git("pull", "--ff-only")
      req.respond(200, emptyHttpHeaders(), o)
    else:
      req.respond(404, emptyHttpHeaders(), "not found")
  except ValueError as e:
    req.respond(400, emptyHttpHeaders(), e.msg)

proc handler(req: Request) {.gcsafe.} =
  {.cast(gcsafe).}: handlerImpl(req)

proc broadcast(page, msg: string, exceptWs: WebSocket) =
  {.cast(gcsafe).}:
    for p in peers:
      if p.page == page and p.ws != exceptWs: p.ws.send(msg)

proc presence(page: string) =
  {.cast(gcsafe).}:
    var n = 0
    for p in peers:
      if p.page == page: inc n
    for p in peers:
      if p.page == page: p.ws.send($(%*{"t": "peers", "n": n}))

proc wsHandler(ws: WebSocket, event: WebSocketEvent, message: Message) {.gcsafe.} =
  {.cast(gcsafe).}:
    withLock lock:
      var page = ""
      for p in peers:
        if p.ws == ws: page = p.page
      if page == "": return
      case event
      of OpenEvent: presence(page)
      of MessageEvent:
        let j = parseJson(message.data)
        if j{"t"}.getStr == "ops":
          for o in j["ops"]: docs[page].apply(o.toOp)
          broadcast(page, message.data, ws)
      of CloseEvent, ErrorEvent:
        for i in countdown(peers.high, 0):
          if peers[i].ws == ws: peers.delete(i)
        presence(page)

when isMainModule:
  if not dirExists(repo / ".git"):
    quit "QUADERNO_REPO (" & repo & ") must be a git checkout"
  echo "quaderno: serving ", repo, " on http://localhost:", port
  newServer(handler, wsHandler).serve(Port(port))
