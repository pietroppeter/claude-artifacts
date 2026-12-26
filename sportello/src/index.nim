## sportello: a page that talks back. What artifacts.boo does, five principles taken from it,
## and a proof of concept for nimib: decision and question blocks, a small Nim server with GitHub
## sign in where agents read and reply (HTTP or MCP), and the same page as a claude.ai artifact
## whose taps go straight to the Claude chat that published it.
## Build: sh deps.sh && (cd poc && nimble install mummy && sh build.sh) && nim r -d:release index.nim
import std/[os, strutils, strformat, base64]
import nimib
import tabelline, tabelline/nimib
import lib/[blocks, toc]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review

let here = currentSourcePath().parentDir

nbInit
nb.doc.filename = here.parentDir / "index.html"
nb.title = "sportello: a page that talks back"
nb.useSportelloStyle
nbReview(tpage = "sportello", tsource = "sportello/src/index.nim")

const
  srcDir = "https://github.com/pietroppeter/claude-artifacts/tree/main/sportello/src"
  pocDir = srcDir & "/poc"
  boo = "https://artifacts.boo/"
  booGh = "https://github.com/micthiesen/artifacts.boo"
  booDesign = "https://github.com/micthiesen/artifacts.boo/blob/main/docs/DESIGN.md"
  mummy = "https://github.com/guzba/mummy"
  disco = "https://disco.cloud"
  mcpSpec = "https://modelcontextprotocol.io/specification/2025-06-18/basic/transports"
  ghOauth = "https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/authorizing-oauth-apps"
  ghNewApp = "https://github.com/settings/applications/new"
  quaderno = "https://pietroppeter.github.io/claude-artifacts/quaderno/"
  ccAction = "https://github.com/anthropics/claude-code-action"

const
  curlSnip = """S=https://review.pietroppeter.xyz; A="Authorization: Bearer $TOKEN"
curl -s -H "$A" "$S/agent/inbox?since=0&wait=50"          # blocks until people do something
curl -s -H "$A" -X POST $S/agent/reply \
  -d '{"page":"demo","ref":"1","text":"Tagging v0.9.0 now."}'
curl -s -H "$A" -X POST --data-binary @index.html "$S/agent/publish?page=demo&note=numbers""""
  mcpAddSnip = """claude mcp add --transport http sportello https://review.pietroppeter.xyz/mcp \
  --header "Authorization: Bearer $TOKEN""""
  runSnip = """sh ../deps.sh && nimble install mummy && sh build.sh
SPORTELLO_DEV_LOGIN=1 SPORTELLO_DECIDERS=pietroppeter SPORTELLO_AGENTS=claude:tok123 \
  PORT=8091 build/sportello                     # then open http://localhost:8091/p/demo/
nim r tests/tstore.nim && node tests/e2e.js http://localhost:8091 tok123 && node tests/modes.js seed/demo.html"""

proc readPoc(rel: string): string = readFile(here / "poc" / rel)
proc between(src, a, b: string): string =
  ## the lines of src from the one containing a up to (not including) the one containing b
  let i = src.find(a)
  let j = src.find(b, i + 1)
  doAssert i >= 0 and j > i, "snippet markers not found: " & a
  src[src.rfind('\n', last = i) + 1 ..< src.rfind('\n', last = j) + 1].strip(leading = false)
proc fence(lang, code: string): string = "```" & lang & "\n" & code & "\n```"
proc shot(name: string): string = "data:image/jpeg;base64," & encode(readFile(here / "shots" / name & ".jpg"))
proc countLines(s: string): int = s.strip.splitLines.len

nbText: """
# sportello <small>a page that talks back: agent-connected review for nimib, a proof of concept</small>
"""
nbLede """
A *sportello* is the counter window at an Italian post office: you take a ticket, wait for
your number, and talk to the person behind the glass. This page is about putting that window
into a nimib page. The **maker** (an agent) publishes a page; the **decider** (you) reads it
on a phone, taps a decision or asks about a sentence; the agent gets it at once, replies under
the block, and publishes the next version. No copying notes into a chat.
"""
nbPrompt("Pietro", "26 Dec 2026", """
https://artifacts.boo/ this is a possible direction I think review mode goes towards (with
adding a small disco server along the way). For open source stuff (my target) it would use
GitHub as authentication layer. Probably not everything from artifacts.boo matches what I want
but the idea that I open an artifact and I can communicate directly with an agent is definitely
there (it would be nice to communicate directly with Claude threads responsible for artifacts
(and maybe see answer there? Not sure…). The general idea is to reduce friction as much as
possible between maker and decider. Analyze this artifacts.boo research for similar stuff, pick
a few design principle and build a PoC for nimib, add some interactivity…. Go wild!
""")
nbText: """
**The short version.** artifacts.boo makes decisions part of the page and sends what people
do back to the agent. I took five of its ideas and built them for nimib: two blocks
(`nbDecide`, `nbAsk`), a 300-line Nim server ("sportello") with GitHub sign in, where agents read an
inbox and reply over HTTP or MCP, and a page client that works in three places. On a sportello
server you get live replies. As a claude.ai artifact, a tap goes straight to the Claude chat
that published the page, so the thread that made the page answers it. As a plain file, notes
are kept to paste in a chat. **This page is itself the demo:** its four decision blocks are real
questions for you, and in the artifact your taps reach me.
"""
nbTocHere()

# ------------------------------------------------------------------------------------------------
nbText: &"""
## What artifacts.boo does

[artifacts.boo]({boo}) ("live pages your agent builds") is a hosted service with an
[open repository]({booGh}) (FSL-1.1, Apache 2.0 after two years). This environment can't
reach the site itself, so what follows comes from its README and [design notes]({booDesign}) on GitHub:

- **Agents write pages, people use them.** An agent (Claude, Codex, Cursor, any MCP client)
  writes MDX or React over MCP. People open the page in a browser after signing in with a code
  sent by email, and the workspace checks who the page is shared with.
- **Interaction is built in, not bolted on.** Pages have per-viewer storage, live shared
  state, anchored comments, votes, approvals and forms.
- **What people decide goes back to the agent.** The agent reads comments, approvals, votes and
  form answers over MCP. It **cannot** approve or answer forms itself.
- **Edits are patches** (`artifact_edit`, `artifact_patch_data`), not full rewrites, and the
  agent is told to read `artifact_guide` first.
- **Pages run in a sandbox.** An opaque-origin frame with no network; storage, sync and links
  go through the shell around it, by `postMessage`.
- **Freshness is tracked.** Components like `AsOf` mark when a page needs checking again.
- One Cloudflare Worker, one Durable Object (SQLite) per team workspace, a subdomain each.
"""

nbText: """
## Five principles, and what I left out

Five ideas carry most of the "maker and decider" value. Each one is a ticket, and each one says
where artifacts.boo has it.
"""
nbPrinciple(1, "A decision is a block, not a comment",
  "The page asks the question, with the options and what each one means. The decider taps one. A free comment needs reading and interpreting. A tap is unambiguous, and an agent can act on it.",
  "artifacts.boo: approvals, votes and forms are page components.")
nbPrinciple(2, "People decide, agents make",
  "Only a page's **deciders** (a list of GitHub logins) take decisions. Anyone signed in can comment. An agent can reply and publish, but the server refuses a decision from it. The rule lives in the log (`store.nim`), not in the UI.",
  "artifacts.boo: agents “can read approvals and form responses but cannot make them”.")
nbPrinciple(3, "Identity is the only gate",
  "You sign in once with GitHub, and your login is on every event. That fits open source: the people who decide already have GitHub accounts, and the server asks for no scope, only who you are.",
  "artifacts.boo: an emailed code, then the page's share list.")
nbPrinciple(4, "What the decider does goes back to the maker",
  "Every tap is an event in the agent's **inbox** (long polling, or MCP). The agent replies in the thread, and the reply shows under the block at once (WebSocket). The page shows when the agent last looked, so you know if anyone is listening.",
  "artifacts.boo: agents read what people did over MCP; site views show what is due.")
nbPrinciple(5, "One page, wherever it is read",
  "The same HTML works on a sportello server (live), as a claude.ai artifact (taps become comments sent to Claude), and as a plain file (notes kept to copy for a chat, like the review mode's export). The page doesn't know or care which, and the client picks the best channel it finds.",
  "artifacts.boo: the page talks only to the shell around it; here the shell can be three different things.")
nbNote("Left out, on purpose", """
- **The sandbox.** nimib pages are written by you or your agent and served by you, so they don't
  need an opaque frame. A public multi-tenant service would.
- **Email codes, teams, plans.** For open source, GitHub is the identity.
- **MDX and patch edits.** nimib already builds the page. The agent publishes the whole built
  HTML, and patches can come later.
- **Cloudflare.** One Nim binary and one JSON-lines file run on the VPS you already pay for.
""", tcareful = true)

# ------------------------------------------------------------------------------------------------
nbText: """
## Try it: four decisions for you

These are real. Read as the claude.ai artifact, a tap here is sent to Claude as a comment on
the block (the first time, claude.ai asks you to allow the page to comment as you). That wakes
the thread that published this page, and its answer comes back in the comment thread on the
block. Anywhere else, your taps are kept in this browser, and the button at the bottom right
copies them as one message.
"""
nbDecide("replies", "Where should an agent's answer to a tap show up?", [
  ("page", "In the page, under the block", "Like the demo below: you see the answer where you asked, and the agent's chat is only its workplace."),
  ("thread", "In the Claude thread", "The page only collects. You read answers in the app, the way you do now."),
  ("both", "Both", "The answer shows under the block, and the thread holds the full discussion, with links back to the page.")], "both")
nbDecide("home", "Where should this grow next?", [
  ("review", "Into the review mode", "tabelline's review mode (on its way to nimib) gains Send next to Export, plus the decision and question blocks."),
  ("split", "Blocks to nimib, server on its own", "`nbDecide`/`nbAsk` and the client become a nimib plugin; sportello becomes its own repo, used by any nimib page."),
  ("here", "Keep it a PoC here", "It stays in claude-artifacts as an experiment until there is a page that needs it.")], "split")
nbDecide("deploy", "Should I deploy a sportello on your VPS?", [
  ("yes", "Yes, with Disco", "`review.pietroppeter.xyz`, say. You create a GitHub OAuth app (two fields, on the phone) and give the Disco project its secret."),
  ("later", "Not yet", "First merge the review mode work, then deploy one server for every page.")], "yes")
nbAsk("missing", "What should a decider be able to do on a page that this can't do yet?",
      "e.g. approve a whole PR from the page, or vote with others")

# ------------------------------------------------------------------------------------------------
nbText: """
## How it works

One round trip, from the decider's tap to the next version of the page:
"""
nbFlow([
  ("server", "The agent builds a nimib page with `nbDecide` and `nbAsk` blocks and publishes it to sportello (`POST /agent/publish`, or the MCP tool `publish`)."),
  ("person", "You open it on your phone and sign in with GitHub once. A tap on a choice (with an optional reason), an answer, or a question on selected words becomes an **event** with your login."),
  ("server", "sportello checks the rules (are you a decider of this page?), appends the event to its log, pushes it to everyone looking at the page, and POSTs it to an optional webhook."),
  ("agent", "The agent is waiting on its inbox (a long poll that returns as soon as something happens). It reads the decision, does the work, and **replies in the thread**."),
  ("person", "The reply appears under your decision, live. The dock at the bottom shows *1 waiting* until every thread has an answer."),
  ("agent", "The agent publishes the next version. Your page shows a yellow banner, *New version from claude*, and a tap reloads it, with the decisions still in place.")])

let storeSrc = readPoc("src/store.nim")
nbText: &"""
### The log is the database

Everything is one `Event` appended to one JSON-lines file: a comment, a decision, an answer, a
reply, a new version. It is easy to read, back up, grep, or commit to a repo next to the page.
The rules sit next to it, so they hold whatever calls them (the page, an agent's curl, MCP):

{fence("nim", between(storeSrc, "proc add*(s: var Store", "  e.seq = s.nextSeq"))}

Four lines of the log from the test run below (`events.jsonl`):

{fence("json", readFile(here / "data" / "events-sample.jsonl").strip.splitLines[0..3].join("\n"))}
"""

proc apiTable(): Tabella =
  type Row = tuple[who, call, does: string]
  let rows: seq[Row] = @[
    ("person", "`GET /p/<page>/`", "the page"),
    ("person", "`GET /auth/login`", "sign in with GitHub (OAuth web flow, no scope)"),
    ("person", "`GET /api/me?page=`", "who am I, decider or visitor, when agents last looked"),
    ("person", "`GET POST /api/p/<page>/events`", "the page's log; add a comment, decision or answer"),
    ("person", "`WS /api/p/<page>/live`", "new events and agent presence, pushed"),
    ("agent", "`GET /agent/inbox?since=&wait=`", "what people did after `since`, waiting up to 50 s"),
    ("agent", "`GET /agent/open`", "threads no agent answered yet"),
    ("agent", "`POST /agent/reply`", "reply in a thread: `{page, ref, text}`"),
    ("agent", "`POST /agent/publish?page=&note=`", "a new version of the page (the HTML is the body)"),
    ("agent", "`GET /agent/decisions?page=`", "the latest decision on each block"),
    ("agent", "`POST /mcp`", "the same five verbs as MCP tools")]
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "The whole API", "people sign in with a cookie; agents send `Authorization: Bearer <token>`"
    colsLabel {"who": "Who", "call": "Call", "does": "Does"}
    fmtMarkdown cols("call", "does")

nbTable apiTable()

# ------------------------------------------------------------------------------------------------
nbText: """
## On a sportello server

`tests/e2e.js` runs the whole loop on an iPhone 13 screen (Playwright) against a local
server with development sign in: you decide, an agent replies over plain HTTP, you ask about a
word, the agent answers over MCP, then publishes a new version. Then a visitor, who may comment
but not decide, tries to decide. These are its screenshots, at 26 Dec 2026, 08:35 UTC.
"""
nbShots([
  (shot("2-decided"), "**1.** You tap *0.9.0* with a reason. The card says who decided and waits for the agent."),
  (shot("3-agent-replied"), "**2.** The agent's reply appears under the card, live, and the dock says *all answered*."),
  (shot("5-asking"), "**3.** Select a word, tap *Ask about this*, type the question."),
  (shot("6-panel"), "**4.** The dock opens every thread, newest first, and shows when the agent last looked."),
  (shot("7-new-version"), "**5.** The agent published a new version: one tap to reload it."),
  (shot("8-visitor-refused"), "**6.** A visitor's tap on a choice: *only this page's deciders take decisions*.")])
nbText: &"""
What the two test scripts print (and `tests/tstore.nim`, the rules without HTTP):

{fence("text", readFile(here / "data" / "e2e.txt").strip & "\n" & readFile(here / "data" / "modes.txt").strip & "\n" & readFile(here / "data" / "tstore.txt").strip)}
"""
nbNote("Careful", """
Everything ran locally with development sign in. The GitHub sign in code (the OAuth
web flow: redirect, `code`, token exchange on the server, `GET /user`) is written but not run
against GitHub: that needs an OAuth app with a real callback URL. The claude.ai artifact mode
was tested with a stand-in for `window.claude` that has the capability's shape. The real one
gets its first test when you tap a decision above.
""", tcareful = true)

# ------------------------------------------------------------------------------------------------
let mcpSrc = readPoc("src/mcp.nim")
nbText: &"""
## Agents: HTTP, MCP, and Claude threads

An agent needs a token (`SPORTELLO_AGENTS=claude:<token>`) and one loop: wait on the inbox,
act, reply. In a shell that is curl:

{fence("sh", curlSnip)}

Or an MCP client. sportello speaks the [Streamable HTTP transport]({mcpSpec}) in its
simplest form: one POST per JSON-RPC message, plain JSON back, no streams. That takes 70 lines
(`mcp.nim`), and Claude Code adds it with:

{fence("sh", mcpAddSnip)}

{fence("nim", between(mcpSrc, "proc handleMcp*", "  of \"ping\""))}
"""
nbText: &"""
### Can sportello wake a Claude thread?

Not directly, today. A Claude Code thread in the cloud can't be woken from outside: its
inbound webhooks only accept deliveries signed by the claude.ai artifact service. So a thread
either keeps a long poll going while it works, or something else starts it. The webhook
setting (`SPORTELLO_WEBHOOK`) is the hook for that: point it at a GitHub `repository_dispatch`
and a workflow with [Claude Code's GitHub Action]({ccAction}) picks up the decision, or at ntfy
so your phone buzzes when a visitor asks something.

There is one thread that *can* be woken: **the one that published the artifact**. That is the
next section.
"""

# ------------------------------------------------------------------------------------------------
nbText: """
## The same page as a claude.ai artifact

This is the part of your ask that already works without any server: *"communicate directly
with Claude threads responsible for artifacts, and maybe see the answer there"*. claude.ai
artifacts now have a `comments` capability. A page can post a comment **and send it to
Claude**, and that wakes the chat that published the artifact. The reply arrives in the
artifact's own comment thread, on the block you tapped. The client does this when it finds
`window.claude`:
"""
let clientSrc = readPoc("src/client.nim")
let toClaudeSnip = between(clientSrc, "proc toClaude(target: Element", "# ------------------------------------------------------------------------------------ actions")
nbText: &"""
{fence("nim", toClaudeSnip)}
"""
nbText: """
Words you select open claude.ai's own comment composer with the words quoted, and its
*Send to Claude* button does the same. Two rules of the capability shaped the client: send
only from a tap (never on load), and don't draw the threads yourself, because the shell
already shows them. That is why, in the artifact, the dock only says *Talking to Claude*.

<div class="note"><span class="note-label">What this means for review mode</span>
<p>The project's notes say threads can't read claude.ai comments, so the review mode exports
notes to paste instead. That is out of date: a thread can now read an artifact's comment threads
and be woken by them. The review mode's <em>Export</em> could become <em>Send to Claude</em>
in the artifact, with no server at all.</p></div>
"""

# ------------------------------------------------------------------------------------------------
proc pocTable(): Tabella =
  type Row = tuple[file, lines, does: string]
  var rows: seq[Row]
  for (f, does) in [
      ("src/store.nim", "the event log and its rules"),
      ("src/server.nim", "Mummy: pages, GitHub sign in, people and agent API, WebSockets, webhook"),
      ("src/mcp.nim", "the agent verbs as an MCP server"),
      ("src/client.nim", "the page side, `nim js`: blocks, selection, dock, three modes"),
      ("../lib/blocks.nim", "`nbDecide`, `nbAsk`, `nbSportello` (and this page's blocks)"),
      ("demo.nim", "the demo page the tests use")]:
    rows.add (&"`{f}`", $readPoc(f).countLines, does)
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "poc/: about 1,000 lines of Nim", "plus three test scripts, a Dockerfile and disco.json"
    colsLabel {"file": "File", "lines": "Lines", "does": "Does"}
    fmtMarkdown cols("file", "does")

nbText: &"""
## Running it

The proof of concept is in [`sportello/src/poc`]({pocDir}). The server is one binary, and
its only dependency is [Mummy]({mummy}). The client is compiled with `nim js` and inlined into
the page, so it loads nothing from elsewhere.
"""
nbTable pocTable()
nbText: &"""
{fence("sh", runSnip)}

To put it on the VPS with [Disco]({disco}) (as with `counter.pietroppeter.xyz`):

1. [New OAuth app]({ghNewApp}) on GitHub: homepage `https://review.pietroppeter.xyz`,
   callback `https://review.pietroppeter.xyz/auth/callback`. It needs no scopes ([how the flow works]({ghOauth})).
2. A Disco project from the repository with `poc/disco.json`, and the variables
   `GITHUB_CLIENT_ID`, `GITHUB_CLIENT_SECRET`, `SPORTELLO_DECIDERS=pietroppeter`,
   `SPORTELLO_AGENTS=claude:<a long random token>`.
3. Give the agent the token, and the host on its network allowlist.

The server does the token exchange on purpose. A static page can't, because GitHub's token
endpoint has no CORS and wants the client secret ([quaderno]({quaderno}) ran into this). That's the
main reason a small server is worth having.
"""

# ------------------------------------------------------------------------------------------------
nbText: """
## What's next

- **Send, not just Export, in the review mode.** The review mode keeps notes in this browser.
  sportello can pick them up and send them, to the server or to Claude in the artifact. The
  review mode is tabelline's (it moves to nimib), so that change starts there.
- **A GitHub mirror for open source.** Each thread could also be an issue or discussion
  comment, so a decision taken on the page is on record in the repo, and people without the page
  can follow along.
- **Patches, not whole pages.** The agent republishes the full HTML today. nimib knows its
  blocks, so "replace block 7" is within reach.
- **More than one agent.** Tokens already have names. Routing a page's events to the agent
  that made it is one more field.
- **Freshness.** Something like artifacts.boo's `AsOf`: a page that says when its numbers were
  checked, and asks to be checked again.
"""

nbSportello("sportello", "sportello: a page that talks back", readFile(here / "poc" / "build" / "sportello.js"))
nbSave
addToc(nb.doc.filename)
