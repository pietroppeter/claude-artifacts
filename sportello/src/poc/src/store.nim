## The sportello log: everything that happens on a page is one event, appended to one JSON-lines
## file. A person's comment, a decision, an answer, an agent's reply, a new version of the page.
## The file is the database: easy to read, to back up, to commit to a repo, to grep.
##
## The rules live here, not in the HTTP code, so they can be tested on their own:
## - only a page's deciders take decisions; anybody signed in can comment;
## - an agent can reply and publish, never decide (the human decides, the agent makes);
## - the inbox of an agent is every human event after its cursor.
import std/[json, os, strutils, times, tables, locks]

type
  Role* = enum rVisitor = "visitor", rDecider = "decider", rAgent = "agent"
  Kind* = enum
    kComment = "comment"     # a note, maybe anchored to a quote of the page
    kDecision = "decision"   # a choice on a decision block (deciders only)
    kAnswer = "answer"       # an answer to an ask block
    kReply = "reply"         # a reply in a thread (agent or person)
    kVersion = "version"     # the agent published a new version of the page
  Event* = object
    seq*: int
    page*, at*, who*: string
    role*: Role
    kind*: Kind
    refId*: string       # decision/ask block id, or the thread (seq) a reply belongs to
    text*, choice*: string
    anchor*: JsonNode    # {quote, prefix, suffix, section} or nil
  Store* = object
    path*: string
    events*: seq[Event]
    deciders*: Table[string, seq[string]]   # page -> GitHub logins ("*" = any page)
    lock*: Lock
  RuleError* = object of CatchableError

proc toJson*(e: Event): JsonNode =
  result = %*{"seq": e.seq, "page": e.page, "at": e.at, "who": e.who, "role": $e.role,
              "kind": $e.kind, "ref": e.refId, "text": e.text, "choice": e.choice}
  if e.anchor != nil: result["anchor"] = e.anchor

proc fromJson*(j: JsonNode): Event =
  Event(seq: j["seq"].getInt, page: j["page"].getStr, at: j["at"].getStr, who: j["who"].getStr,
        role: parseEnum[Role](j["role"].getStr), kind: parseEnum[Kind](j["kind"].getStr),
        refId: j{"ref"}.getStr, text: j{"text"}.getStr, choice: j{"choice"}.getStr,
        anchor: j{"anchor"})

proc parseDeciders*(spec: string): Table[string, seq[string]] =
  ## "pietroppeter" (every page) or "page-a=ann+bob,page-b=carl"
  for part in spec.split(','):
    let p = part.strip
    if p == "": continue
    let kv = p.split('=', 1)
    let (page, who) = if kv.len == 2: (kv[0], kv[1]) else: ("*", kv[0])
    for w in who.split('+'): result.mgetOrPut(page, @[]).add w.strip.toLowerAscii

proc openStore*(path: string, deciders = ""): Store =
  result.path = path
  result.deciders = parseDeciders(deciders)
  initLock(result.lock)
  if fileExists(path):
    for line in lines(path):
      if line.strip != "": result.events.add fromJson(parseJson(line))
  else:
    createDir(parentDir(absolutePath(path)))

proc roleOf*(s: Store, page, login: string): Role =
  let l = login.toLowerAscii
  if l in s.deciders.getOrDefault(page) or l in s.deciders.getOrDefault("*"): rDecider
  else: rVisitor

proc validPage*(page: string): bool =
  page.len in 1..64 and page.allCharsInSet({'a'..'z', '0'..'9', '-'})

proc nextSeq(s: Store): int = (if s.events.len == 0: 1 else: s.events[^1].seq + 1)

proc add*(s: var Store, e: Event): Event =
  ## Checks the rules, stamps seq and time, appends to the file. Caller holds the lock.
  var e = e
  if not validPage(e.page): raise newException(RuleError, "bad page name")
  if e.text.len > 4000: raise newException(RuleError, "text too long (4000 bytes at most)")
  case e.kind
  of kDecision:
    if e.role != rDecider:
      raise newException(RuleError, (if e.role == rAgent: "agents do not decide: a person does"
                                     else: "only this page's deciders take decisions"))
    if e.choice == "": raise newException(RuleError, "a decision needs a choice")
  of kVersion:
    if e.role != rAgent: raise newException(RuleError, "only an agent publishes versions")
  of kReply:
    if e.refId == "": raise newException(RuleError, "a reply needs the thread it answers")
  of kComment, kAnswer:
    if e.role == rAgent: raise newException(RuleError, "agents reply in threads, they do not open them")
    if e.text.strip == "": raise newException(RuleError, "empty text")
  e.seq = s.nextSeq
  e.at = now().utc.format("yyyy-MM-dd'T'HH:mm:ss'Z'")
  s.events.add e
  let f = open(s.path, fmAppend)
  f.writeLine $e.toJson
  f.close
  e

proc pageEvents*(s: Store, page: string, since = 0): seq[Event] =
  for e in s.events:
    if e.page == page and e.seq > since: result.add e

proc inbox*(s: Store, since: int): seq[Event] =
  ## What an agent has not seen yet: everything people did after `since`.
  for e in s.events:
    if e.seq > since and e.role != rAgent: result.add e

proc openThreads*(s: Store): seq[Event] =
  ## People's events nobody (no agent) has replied to yet: the agent's to-do list.
  var answered: Table[string, bool]
  for e in s.events:
    if e.kind == kReply and e.role == rAgent: answered[e.refId] = true
  for e in s.events:
    if e.role != rAgent and e.kind != kReply and not answered.hasKey($e.seq): result.add e

proc decisions*(s: Store, page: string): Table[string, Event] =
  ## The latest decision on each decision block of a page.
  for e in s.events:
    if e.page == page and e.kind == kDecision: result[e.refId] = e
