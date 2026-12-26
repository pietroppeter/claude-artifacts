## sportello: a small Nim server between the people who decide and the agents who make.
##
## It serves nimib pages. On a page, a person signed in with GitHub can tap a decision, answer a
## question, or select some text and ask about it. Everything is one event in the log (store.nim).
## An agent reads its inbox (HTTP or MCP), replies in the thread, publishes a new version; the
## page shows replies and new versions live over a WebSocket.
##
##   SPORTELLO_DECIDERS=pietroppeter SPORTELLO_AGENTS=claude:secret \
##   GITHUB_CLIENT_ID=... GITHUB_CLIENT_SECRET=... ./sportello
##   SPORTELLO_DEV_LOGIN=1 ./sportello     # local: /auth/dev?as=login, no GitHub
import std/[os, strutils, json, locks, tables, times, sysrand, uri, base64]
import std/httpclient except HttpHeaders
import pkg/mummy
import store, mcp

let
  dataDir = absolutePath(getEnv("SPORTELLO_DATA", "data"))
  pagesDir = dataDir / "pages"
  port = getEnv("PORT", "8080").parseInt
  devLogin = getEnv("SPORTELLO_DEV_LOGIN") == "1"
  ghId = getEnv("GITHUB_CLIENT_ID")
  ghSecret = getEnv("GITHUB_CLIENT_SECRET")
  webhook = getEnv("SPORTELLO_WEBHOOK")   # POSTed every event people make (ntfy, a CI dispatch...)

var
  st = openStore(dataDir / "events.jsonl", getEnv("SPORTELLO_DECIDERS"))
  sessions: Table[string, string]     # cookie token -> GitHub login
  agents: Table[string, string]       # bearer token -> agent name
  agentSeen: Table[string, string]    # agent name -> last time it read its inbox
  states: Table[string, string]       # OAuth state -> page to go back to
  peers: seq[(WebSocket, string)]     # live viewers and their page
for pair in getEnv("SPORTELLO_AGENTS").split(','):
  let kv = pair.split(':', 1)
  if kv.len == 2: agents[kv[1].strip] = kv[0].strip
createDir(pagesDir)

proc token(): string = encode(urandom(24), safe = true).strip(chars = {'='})

proc reply(req: Request, code: int, body: string, ctype = "application/json") =
  var h: HttpHeaders
  h["Content-Type"] = ctype
  h["Cache-Control"] = "no-store"
  req.respond(code, h, body)

proc jsonReply(req: Request, j: JsonNode, code = 200) = req.reply(code, $j)
proc fail(req: Request, code: int, msg: string) = req.jsonReply(%*{"error": msg}, code)

proc redirect(req: Request, to: string, cookie = "") =
  var h: HttpHeaders
  h["Location"] = to
  if cookie != "": h["Set-Cookie"] = cookie
  req.respond(302, h, "")

proc cookie(req: Request, name: string): string =
  for part in req.headers["Cookie"].split(';'):
    let kv = part.strip.split('=', 1)
    if kv.len == 2 and kv[0] == name: return kv[1]

proc login(req: Request): string =
  {.cast(gcsafe).}:
    withLock st.lock: result = sessions.getOrDefault(req.cookie("sp"))

proc agent(req: Request): string =
  {.cast(gcsafe).}:
    let h = req.headers["Authorization"]
    if h.startsWith("Bearer "): agents.getOrDefault(h[7..^1].strip) else: ""

proc agentStatus(): JsonNode =
  {.cast(gcsafe).}:
    result = newJObject()
    for name, at in agentSeen: result[name] = %at

proc broadcast(page: string, msg: JsonNode) =
  ## caller holds the lock
  {.cast(gcsafe).}:
    let s = $msg
    for (ws, p) in peers:
      if p == page or page == "*": ws.send(s)

proc notify(e: Event) =
  {.cast(gcsafe).}:
    if webhook == "" or e.role == rAgent: return
    try:
      let c = newHttpClient(timeout = 3000)
      c.headers = httpclient.newHttpHeaders({"Content-Type": "application/json"})
      discard c.postContent(webhook, $e.toJson)
      c.close
    except CatchableError as err: echo "webhook failed: ", err.msg

proc record(e: Event): Event =
  ## add to the log (rules checked there), tell the page's viewers, ping the webhook
  {.cast(gcsafe).}:
    withLock st.lock:
      result = st.add(e)
      broadcast(e.page, %*{"t": "event", "event": result.toJson})
    notify(result)

proc publishPage(page, html, who, note: string): Event =
  {.cast(gcsafe).}:
    if not validPage(page): raise newException(RuleError, "bad page name")
    writeFile(pagesDir / page & ".html", html)
    record(Event(page: page, who: who, role: rAgent, kind: kVersion, text: note))

# ---------------------------------------------------------------------------------- agents

proc waitInbox(since, wait: int): seq[Event] =
  ## long poll: return as soon as people do something, or after `wait` seconds
  {.cast(gcsafe).}:
    let until = epochTime() + wait.float
    while true:
      withLock st.lock: result = st.inbox(since)
      if result.len > 0 or epochTime() >= until: return
      sleep 250

proc seen(name: string) =
  {.cast(gcsafe).}:
    withLock st.lock:
      agentSeen[name] = now().utc.format("yyyy-MM-dd'T'HH:mm:ss'Z'")
      broadcast("*", %*{"t": "agents", "agents": agentStatus()})

proc agentTools(name: string): ToolSet =
  ## the same verbs over HTTP and MCP
  result.inbox = proc(since, wait: int): JsonNode =
    seen(name)
    result = newJArray()
    for e in waitInbox(since, min(wait, 50)): result.add e.toJson
  result.open = proc(): JsonNode =
    {.cast(gcsafe).}:
      seen(name)
      result = newJArray()
      withLock st.lock:
        for e in st.openThreads: result.add e.toJson
  result.reply = proc(page, refId, text: string): JsonNode =
    record(Event(page: page, who: name, role: rAgent, kind: kReply, refId: refId, text: text)).toJson
  result.publish = proc(page, html, note: string): JsonNode =
    publishPage(page, html, name, note).toJson
  result.decisions = proc(page: string): JsonNode =
    {.cast(gcsafe).}:
      result = newJObject()
      withLock st.lock:
        for id, e in st.decisions(page): result[id] = e.toJson

# ---------------------------------------------------------------------------------- GitHub sign in

proc githubLogin(code: string): string =
  ## the OAuth web flow, server side: this is the step a static page cannot do
  ## (GitHub's token endpoint has no CORS and wants the client secret)
  let c = newHttpClient(timeout = 8000)
  defer: c.close
  c.headers = httpclient.newHttpHeaders({"Accept": "application/json"})
  let tok = parseJson(c.postContent("https://github.com/login/oauth/access_token",
    multipart = nil, body = encodeQuery({"client_id": ghId, "client_secret": ghSecret, "code": code})))
  let access = tok{"access_token"}.getStr
  if access == "": return ""
  c.headers = httpclient.newHttpHeaders({"Authorization": "Bearer " & access, "User-Agent": "sportello",
                              "Accept": "application/vnd.github+json"})
  parseJson(c.getContent("https://api.github.com/user")){"login"}.getStr

proc startSession(req: Request, who, back: string) =
  {.cast(gcsafe).}:
    let t = token()
    withLock st.lock: sessions[t] = who
    req.redirect(back, "sp=" & t & "; Path=/; HttpOnly; SameSite=Lax; Max-Age=2592000" &
                 (if req.headers["X-Forwarded-Proto"] == "https": "; Secure" else: ""))

proc safeBack(p: string): string = (if p.startsWith("/p/") and validPage(p[3..^1].strip(chars = {'/'})): p else: "/")

# ---------------------------------------------------------------------------------- routes

proc pageName(path, prefix: string): string =
  result = path[prefix.len..^1].split('/')[0]
  if not validPage(result): raise newException(RuleError, "bad page name")

proc handlerImpl(req: Request) =
  let path = req.path
  try:
    if path == "/":
      var items = ""
      for f in walkFiles(pagesDir / "*.html"):
        let n = f.splitFile.name
        items.add "<li><a href=\"/p/" & n & "/\">" & n & "</a></li>"
      req.reply(200, "<!doctype html><meta charset=utf-8><meta name=viewport content=\"width=device-width\">" &
        "<title>sportello</title><h1>sportello</h1><ul>" & items & "</ul>", "text/html; charset=utf-8")
    elif path.startsWith("/p/"):
      let page = pageName(path, "/p/")
      if not path.endsWith("/"): req.redirect("/p/" & page & "/"); return
      let f = pagesDir / page & ".html"
      if not fileExists(f): req.fail(404, "no such page"); return
      req.reply(200, readFile(f), "text/html; charset=utf-8")

    # people: who am I, what happened on a page, do something
    elif path == "/api/me":
      let who = req.login
      if who == "":
        req.jsonReply(%*{"login": nil, "github": ghId != "", "dev": devLogin, "agents": agentStatus()})
      else:
        let page = req.queryParams["page"]
        {.cast(gcsafe).}:
          req.jsonReply(%*{"login": who, "role": $st.roleOf(page, who), "agents": agentStatus()})
    elif path.startsWith("/api/p/") and path.endsWith("/events"):
      let page = pageName(path, "/api/p/")
      if req.httpMethod == "GET":
        var arr = newJArray()
        {.cast(gcsafe).}:
          withLock st.lock:
            for e in st.pageEvents(page, parseInt("0" & req.queryParams["since"])): arr.add e.toJson
        req.jsonReply(arr)
      elif req.httpMethod == "POST":
        let who = req.login
        if who == "": req.fail(401, "sign in first"); return
        let j = parseJson(req.body)
        var role: Role
        {.cast(gcsafe).}: role = st.roleOf(page, who)
        let e = record(Event(page: page, who: who, role: role,
          kind: parseEnum[Kind](j{"kind"}.getStr("comment")), refId: j{"ref"}.getStr,
          text: j{"text"}.getStr, choice: j{"choice"}.getStr, anchor: j{"anchor"}))
        req.jsonReply(e.toJson)
    elif path.startsWith("/api/p/") and path.endsWith("/live"):
      let page = pageName(path, "/api/p/")
      let ws = req.upgradeToWebSocket()
      {.cast(gcsafe).}:
        withLock st.lock: peers.add (ws, page)

    # signing in
    elif path == "/auth/login":
      let back = safeBack(req.queryParams["back"])
      if ghId == "": req.fail(501, "GitHub sign in is not configured"); return
      let s = token()
      {.cast(gcsafe).}:
        withLock st.lock: states[s] = back
      req.redirect("https://github.com/login/oauth/authorize?" & encodeQuery(
        {"client_id": ghId, "state": s, "allow_signup": "false"}))   # no scope: public identity only
    elif path == "/auth/callback":
      var back = ""
      {.cast(gcsafe).}:
        withLock st.lock:
          back = states.getOrDefault(req.queryParams["state"])
          states.del(req.queryParams["state"])
      if back == "": req.fail(400, "unknown sign in attempt"); return
      let who = githubLogin(req.queryParams["code"])
      if who == "": req.fail(403, "GitHub said no"); return
      req.startSession(who, back)
    elif path == "/auth/dev" and devLogin:
      req.startSession(req.queryParams["as"].strip, safeBack(req.queryParams["back"]))
    elif path == "/auth/logout":
      {.cast(gcsafe).}:
        withLock st.lock: sessions.del(req.cookie("sp"))
      req.redirect(safeBack(req.queryParams["back"]), "sp=; Path=/; Max-Age=0")

    # agents: plain HTTP...
    elif path.startsWith("/agent/"):
      let name = req.agent
      if name == "": req.fail(401, "agent token needed"); return
      let tools = agentTools(name)
      case path
      of "/agent/inbox":
        req.jsonReply tools.inbox(parseInt("0" & req.queryParams["since"]),
                                  parseInt("0" & req.queryParams["wait"]))
      of "/agent/open": req.jsonReply tools.open()
      of "/agent/reply":
        let j = parseJson(req.body)
        req.jsonReply tools.reply(j["page"].getStr, j["ref"].getStr, j["text"].getStr)
      of "/agent/publish":
        req.jsonReply tools.publish(req.queryParams["page"], req.body, req.queryParams["note"])
      of "/agent/decisions": req.jsonReply tools.decisions(req.queryParams["page"])
      else: req.fail(404, "no such agent verb")
    # ... or MCP, for an agent that speaks it (Claude Code: claude mcp add --transport http)
    elif path == "/mcp":
      let name = req.agent
      if name == "": req.fail(401, "agent token needed"); return
      if req.httpMethod != "POST": req.reply(405, ""); return
      let (code, body) = handleMcp(req.body, agentTools(name))
      req.reply(code, body)
    else:
      req.fail(404, "not found")
  except RuleError as e: req.fail(403, e.msg)
  except ValueError, KeyError, JsonParsingError: req.fail(400, getCurrentExceptionMsg())

proc handler(req: Request) {.gcsafe.} =
  {.cast(gcsafe).}: handlerImpl(req)

proc wsHandler(ws: WebSocket, event: WebSocketEvent, message: Message) {.gcsafe.} =
  {.cast(gcsafe).}:
    if event in {CloseEvent, ErrorEvent}:
      withLock st.lock:
        for i in countdown(peers.high, 0):
          if peers[i][0] == ws: peers.delete(i)

when isMainModule:
  for f in walkFiles(getEnv("SPORTELLO_SEED", "seed") / "*.html"):   # pages to start with
    if not fileExists(pagesDir / f.extractFilename): copyFile(f, pagesDir / f.extractFilename)
  echo "sportello on http://localhost:", port, " data in ", dataDir,
       (if devLogin: " (dev sign in on)" else: "")
  newServer(handler, wsHandler, workerThreads = 16).serve(Port(port))
