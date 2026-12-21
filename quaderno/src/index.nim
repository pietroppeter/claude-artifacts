## quaderno: the lightest wiki on top of a git repo of markdown files. Can a static page edit
## the repo through GitHub on its own (yes, with a token; no, with "Sign in with GitHub")?
## What does a small Nim server add (instant publish, live editing with a CRDT written here)?
## With a proof of concept for both, in poc/.
## Build: sh deps.sh && nim r -d:release index.nim   (from this folder; writes ../index.html)
import std/[os, strutils, strformat, osproc]
import nimib
import tabelline, tabelline/nimib
import lib/[blocks, toc]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)
import poc/src/crdt

let here = currentSourcePath().parentDir

nbInit
nb.doc.filename = here.parentDir / "index.html"
nb.title = "quaderno: a wiki that is just a repo"
nb.useQuadernoStyle
nbReview(tpage = "quaderno", tsource = "quaderno/src/index.nim")

const
  srcDir = "https://github.com/pietroppeter/claude-artifacts/tree/main/quaderno/src"
  pocDir = srcDir & "/poc"
  pkce = "https://github.blog/changelog/2025-07-14-pkce-support-for-oauth-and-github-app-authentication/"
  spaDiscussion = "https://github.com/orgs/community/discussions/15752"
  sveltiaAuth = "https://github.com/sveltia/sveltia-cms-auth"
  sveltia = "https://github.com/sveltia/sveltia-cms"
  decap = "https://decapcms.org"
  pagesCms = "https://pagescms.org/docs/development/github-app"
  utterances = "https://github.com/utterance/utterances-oauth"
  giscus = "https://github.com/giscus/giscus"
  disco = "https://disco.cloud"
  discoGh = "https://github.com/letsdiscodev"
  mummy = "https://github.com/guzba/mummy"
  nimMarkdown = "https://github.com/soasme/nim-markdown"
  rga = "https://doi.org/10.1016/j.jpdc.2010.12.006"
  fugue = "https://arxiv.org/abs/2305.00583"
  yrs = "https://github.com/y-crdt/y-crdt"
  automerge = "https://automerge.org"
  crdtTech = "https://crdt.tech/implementations"
  nimblePackages = "https://github.com/nim-lang/packages"
  gollum = "https://github.com/gollum/gollum"
  wikijs = "https://js.wiki"
  silverbullet = "https://silverbullet.md"
  hedgedoc = "https://hedgedoc.org"

proc readPoc(rel: string): string = readFile(here / "poc" / rel)

proc between(src, a, b: string): string =
  ## the lines of src from the one containing a up to (not including) the one containing b
  let i = src.find(a)
  let j = src.find(b, i + 1)
  doAssert i >= 0 and j > i, "snippet markers not found: " & a
  src[src.rfind('\n', i) + 1 ..< src.rfind('\n', j) + 1].strip(leading = false)

proc fence(lang, code: string): string = "```" & lang & "\n" & code & "\n```"

nbText: """
# quaderno: a wiki that is <em>just a repo</em>
"""

nbLede: """
A folder of markdown files in a git repository is already a wiki: it has pages, links,
history, blame, review. What it lacks is the last metre: a page you read in a browser and an
**Edit** button that works for someone who has never heard of git. This page asks how little it
takes to add that, in two ways (a static page that talks to GitHub by itself, and a small Nim
server), and builds both.
"""

nbPrompt("Pietro", "21 Dec 2026", """
There is one thing that I'm thinking a lot about recently that I want you to explore in Nim Go
Wild mode, usual with explainer. So something I'm thinking of, you have a GitHub repo with a
bunch of markdown file, with a bunch of content, and I want to create the easiest way to not only
deploy them as human readable artifacts with a web page, with an index or whatever, but also to
edit them. […] one simple way would be a client […] that allows you to log into your GitHub
account or GitLab account, whatever, and have an editor that allows you to edit on the site, but
then this gets into a PR, and then you redeploy it […]. The other thing is if you add a server to
it, a lightweight server to it, then you can also probably do online collaboration, so CRDT
stuff. I don't know what's the state of that kind of stuff in Nim, the local first stuff. And the
idea would be to have a lightweight Notion Confluence […]. What we lose? […] The use cases are
stuff like project documentation, internal company documentation. That is not something that gets
millions of users. […] go ahead, think about it, explore this option, go wild, […] POC it. […] One
of the things I'm really curious about is, can you do a client only that connects to GitHub?
""")

nbTldr(&"""
- **Client only works, with one catch: the sign-in.** `api.github.com` answers browsers from any
  origin (`Access-Control-Allow-Origin: *`, checked), so a static page can read a file, make a
  branch, commit and open a pull request by itself. What it **cannot** do is the "Sign in with
  GitHub" button: GitHub's token endpoint still has no CORS and still wants the client secret.
  GitHub added PKCE in July 2025, but single-page-app support was missed for end of 2025 and
  marked *paused* in August 2026. So it is **paste a token**, or a **10-line token exchange**
  somewhere (that is what utterances, giscus and Decap CMS all run). GitLab does allow sign-in
  from a static page (PKCE).
- **What client only loses:** publishing takes a CI run (about a minute) and, for a PR, a
  merge; two people on one page don't see each other (the second save is refused, which is at
  least safe); no comments, search or permissions beyond GitHub's own.
- **A small server gives all of that back** and fits on a Hetzner VPS with Disco: pages rendered
  from the git checkout on every request (**publish = commit, live at once**), real OAuth
  (the server can keep the secret) and **live co-editing**.
- **CRDTs in Nim: nothing on Nimble** (none of its 2,000+ packages mentions one; checked 21 Dec
  2026). So the POC has its own: a 180-line RGA text CRDT that compiles to C for the server and
  to JS for the browser, unchanged. Play with it below.
- **The POC, `quaderno`:** one 1.7 MB Nim binary (server, live editor, git publish) plus a
  static-site builder whose pages carry a client-only editor that opens pull requests. Both
  were driven by headless browsers: two editors typing at once converge and publish a commit;
  the static editor makes exactly the five GitHub calls of a PR (against a stand-in for GitHub).
""")

nbTocHere

# ====================================================================== the idea
nbText: "## Why not Notion or Confluence"

nbText: """
For a team handbook, a project's docs or a company's internal notes, the content is small
(hundreds of pages), the readers are few (tens to hundreds) and the writes are rare. Notion and
Confluence solve a different problem: thousands of people, permissions per page, a database
under it all. They also keep your words in their format, on their servers.

A git repo of markdown files has the properties you actually want for this kind of writing, for
free: every page is a plain file you can grep, history and blame per line, review before
publish (pull requests), offline copies on every laptop, and an AI agent can read and change it
with the tools it already knows. What it misses is a friendly surface:

1. **reading**: a site with an index and pages, not `README.md` files on github.com;
2. **editing**: a button on the page, not a fork, a clone, or a pencil on github.com;
3. **together**: seeing that someone else is editing, ideally live.

Two shapes can provide them. The rest of the page is about how far each goes.
"""

proc modeTable(): Tabella =
  type Row = tuple[what, client, server: string]
  let rows: seq[Row] = @[
    ("Runs on", "GitHub Pages / GitLab Pages: nothing to run", "a small VPS (Disco, Docker, or a bare binary)"),
    ("Sign in", "paste a token; or a tiny token-exchange function; GitLab: real sign-in", "real OAuth with GitHub/GitLab (the server keeps the secret), or its own accounts"),
    ("An edit becomes", "a pull request (or a commit to `main`)", "a commit, pushed back to GitHub if wanted"),
    ("Live after", "merge + a Pages build (about a minute)", "**at once**: pages render from the checkout"),
    ("Two editors on a page", "the second save is refused (file changed), must reload", "**live co-editing** (CRDT), presence"),
    ("Editors need", "a GitHub account with access to the repo", "an account on the server only"),
    ("Can go wrong", "a leaked token is a key to the repo", "you run a server: backups, updates, uptime")]
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "Two shapes of the same wiki", "the repo stays the source of truth in both"
    colsLabel {"what": "", "client": "Client only (static page)", "server": "Small server"}
    fmtMarkdown cols("client", "server")

nbTable modeTable()

# ====================================================================== what exists
nbText: "## What is already out there"

proc surveyTable(): Tabella =
  type Row = tuple[name, shape, store, note: string]
  let rows: seq[Row] = @[
    ("GitHub's own ✎", "github.com", "the repo", "the pencil on any file forks, commits and opens a PR; `github.dev` is VS Code in the browser. Free, but it is github.com, not your site"),
    (&"[Decap CMS]({decap})", "client only + auth helper", "the repo", "the old Netlify CMS: an editor page you add to a static site; GitHub sign-in needs an OAuth proxy"),
    (&"[Sveltia CMS]({sveltia})", "client only", "the repo", "Decap's modern successor; \"sign in with token\" (a PAT) needs nothing else; GitHub OAuth via a Cloudflare Worker, [sveltia-cms-auth]({sveltiaAuth})"),
    (&"[Pages CMS]({pagesCms})", "hosted app (or self-hosted)", "the repo", "a GitHub App does sign-in, webhooks and repo access; a real server with a database"),
    (&"[Gollum]({gollum})", "server (Ruby)", "a git repo", "GitHub's original wiki engine: pages are files in git, edits are commits. No live co-editing"),
    (&"[Wiki.js]({wikijs})", "server (Node, database)", "database, synced to git", "a full wiki; its git storage module mirrors pages to a repo"),
    (&"[SilverBullet]({silverbullet})", "server (one binary)", "markdown files on disk", "a notes app over a folder of markdown files; git through a plug"),
    (&"[HedgeDoc]({hedgedoc})", "server (Node, database)", "database", "live collaborative markdown (the CodiMD line); not tied to a repo")]
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "Markdown, git, and an Edit button", "a quick map, not a review"
    colsLabel {"name": "Tool", "shape": "Shape", "store": "Pages live in", "note": "How it relates"}
    fmtMarkdown cols("name", "note")

nbTable surveyTable()

nbText: """
The **client-only CMS** family (Decap, Sveltia) proves the first shape works, and is built for
blogs and sites with front matter and media. The **git-backed wikis** (Gollum, Wiki.js) prove the
second, without live editing. **Live markdown editors** (HedgeDoc) do live editing but keep the
text in their own database. Nothing in the list is all three at once and small, which is where
the POC aims.
"""

nbNote(nkCareful, """
The survey is from the projects' READMEs and docs as known on 21 Dec 2026, only partly re-read for
this page (Sveltia's auth README and Pages CMS's GitHub App docs were). Check a tool's current
docs before choosing it.
""")

# ====================================================================== client only
nbText: "## Client only: can a static page edit the repo?"

nbText: """
Yes, for everything except signing in. A web page may call another origin only if that origin
says so in its answer (CORS). For GitHub that splits in two:
"""

nbFlow(@[
  Step(who: "api.github.com", what: "answers any origin: `Access-Control-Allow-Origin: *`, and `Authorization` is allowed. Every REST call (contents, refs, pulls) works from a page on GitHub Pages"),
  Step(who: "github.com/login/oauth/access_token", what: "the step of OAuth that turns a sign-in code into a token: **no CORS headers, and it wants the client secret.** A page cannot call it, and could not keep a secret anyway"),
], "Checked from this sandbox on 21 Dec 2026 with `curl -H 'Origin: …'` for the API; the token endpoint from GitHub's docs and discussion #15752.")

nbText: &"""
GitHub [added PKCE]({pkce}) (the OAuth extension meant for apps that cannot keep a secret) on
14 Jul 2025. The next day its engineer wrote that they "still have to add support for CORS on
the token endpoint", and in October that the client secret is still required. The roadmap item
for single-page apps missed its end-of-2025 target and was marked **paused** in August 2026
([discussion #15752]({spaDiscussion})). That leaves three ways in:

1. **Paste a token.** The user makes a fine-grained personal access token for that one repo
   (Contents and Pull requests: read and write) and pastes it once; it stays in the browser's
   storage. Zero infrastructure. Fine for a team of developers, awkward for everyone else, and a
   leaked token is a key to the repo. This is Sveltia's "sign in with token", and what the POC
   does.
2. **A token exchange of ten lines** on any serverless host (a Cloudflare Worker, a Netlify or
   Vercel function): it holds the client secret, swaps the code for a token, and hands the token
   to the page. Comment widgets like [utterances]({utterances}) and [giscus]({giscus}) are
   "client-only" in exactly this sense: each runs such a service. Then the button says
   **Sign in with GitHub**.
3. **GitLab**: it supports PKCE from the browser, so on GitLab Pages the real sign-in works with
   no helper at all (Sveltia's auth README says as much).
"""

nbText: """
With a token, proposing an edit is five REST calls. This is what the POC's editor
(`ghedit.nim`, compiled with `nim js`) does when you press **Propose**:
"""

nbFlow(@[
  Step(who: "GET", what: "`/repos/{o}/{r}/contents/{path}?ref=main`: the file (base64) and its blob `sha`"),
  Step(who: "GET", what: "`/repos/{o}/{r}/git/ref/heads/main`: the commit `main` points to"),
  Step(who: "POST", what: "`/repos/{o}/{r}/git/refs`: a new branch `quaderno/<page>-<time>` at that commit"),
  Step(who: "PUT", what: "`/repos/{o}/{r}/contents/{path}`: the new text, on the branch, naming the old `sha`"),
  Step(who: "POST", what: "`/repos/{o}/{r}/pulls`: the pull request; the page shows its link"),
], "**Commit to main** skips the branch and the PR: one `PUT`, and the Pages workflow redeploys.")

nbText: fence("nim", between(readPoc("src/ghedit.nim"), "proc save(asPr: bool)", "tok.value = lsGet"))

nbNote(nkIdea, """
The `PUT` names the `sha` of the file as it was when the editor loaded it. If someone changed
the page in the meantime, GitHub refuses the write (409). So the client-only mode has no merge,
but it can't silently overwrite either: the "lost update" problem is solved by the API for free.
""")

nbText: """
The rest of the client-only shape is a build: the POC's `qbuild` renders every `.md` to `.html`
(links between pages included), writes `editor.html` and `editor.js` next to them, and puts an
**Edit** link on every page that opens the editor on that file. A workflow in the wiki repo runs
it on each push to `main` and deploys to Pages (`poc/examples/pages.yml`).
"""

nbNote(nkGone, """
- **Instant publish.** A merged edit is live after a Pages build, about a minute; a proposed one
  waits for someone to merge it. (For a team that wants review, that is a feature.)
- **Seeing each other.** Two people editing one page never know; the second one gets an error.
- **Sign-in for non-developers**, on GitHub, unless you add the token exchange (then it is no
  longer quite "client only").
- **Everything not in GitHub**: search across pages has to be built at build time; comments
  would be GitHub discussions or issues.
""")

# ====================================================================== the server
nbText: "## A small server: publish at once, edit together"

nbText: &"""
Put a process next to the repo and the missing pieces become easy, because now there is a place
that can keep a secret and hold state:

- **Pages are rendered from the git checkout on every request.** No build step, no CI: a
  publish is a `git commit` in the checkout, and the next request already shows it. (Rendering a
  markdown page takes far less time than the network round trip.)
- **Real sign-in.** The server holds the OAuth client secret, so "Sign in with GitHub" (or
  GitLab, or Google) works the normal way. The POC uses plain HTTP basic auth with a list of
  users, which is enough to try it.
- **Live co-editing.** Every editor of a page holds a WebSocket to the server; edits travel as
  small CRDT operations, the server keeps the page's current state and relays.
- **Two-way with GitHub.** `QUADERNO_PUSH=1` pushes each publish; a push webhook
  (`POST /hook?token=…`) makes the server `git pull`, so edits made on github.com, or by an
  agent's PR, show up too.

The POC server is about 200 lines on [Mummy]({mummy}) (Nim's multithreaded HTTP and WebSocket
server) and [nim-markdown]({nimMarkdown}):
"""

nbText: fence("text", """
GET  /                index of pages
GET  /p/<page>.md     the page, rendered now from the checkout   (relative links just work)
GET  /edit/<page>.md  the live editor (login)                    (a new name creates a page)
WS   /ws/<page>.md    CRDT ops: snapshot on connect, then relay + presence
POST /publish/<page>  write the file, git commit --author <user>, optional git push
POST /hook?token=…    git pull --ff-only (GitHub push webhook)""")

nbText: fence("nim", between(readPoc("src/server.nim"), "proc publish(path, who: string)", "proc handlerImpl"))

nbText: &"""
### Deploying it with Disco

[Disco]({disco}) ([code]({discoGh})) is an open-source, self-hosted Heroku: you install it on a
server you own (a Hetzner VPS is one of the targets it lists), connect GitHub, and every push to
the app's repo builds its `Dockerfile` and deploys with zero downtime, with HTTPS. The POC
stack is the one of your [Nim counter on Disco](https://counter.pietroppeter.xyz)
([disco-nim-mummy](https://github.com/pietroppeter/disco-nim-mummy), explained in
[nim-disco-websockets](../nim-disco-websockets/index.html)): Mummy, WebSockets, a volume. It
carries what it needs: a two-stage `Dockerfile` (build with the official Nim image, run on
Debian slim with `git` and `libpcre3`), a `start.sh` that clones the wiki repo into a volume on
first start, and this `disco.json`:
"""

nbText: fence("json", readPoc("disco.json").strip)

nbNote(nkCareful, """
`disco.cloud` was blocked from the sandbox where this page was written; the `disco.json` follows
the one of disco-nim-mummy (a web service, a port, a named volume). The POC has not been deployed
on Disco. The image itself was not built either (no Docker here);
the binary it would contain was built and tested.
""")

# ====================================================================== CRDT
nbText: "## Editing together: a CRDT in Nim"

nbText: &"""
Two people type into the same page at the same moment. Each sees their own keystrokes at once
(no waiting for the server), so for a while the two copies differ, and when the edits cross, both
must end with the **same text**, keeping both people's words. A **CRDT** (conflict-free
replicated data type) is a data structure designed so that applying the same set of edits in any
order gives the same result. No central "who was first" is needed, which is also what makes
offline editing ("local-first") possible.

**The state of it in Nim.** None of the 2,000+ packages in the [Nimble index]({nimblePackages})
mentions CRDTs, Yjs or Automerge, and [crdt.tech's list]({crdtTech}) has no Nim entry. The
serious libraries are Yjs (JS, with the Rust port [yrs]({yrs}) and its C bindings) and
[Automerge]({automerge}) (Rust, with C bindings): both wrappable from Nim, both much bigger than a
POC needs. For plain text, the classic **RGA** algorithm ([Roh et al., 2011]({rga})) fits in a
page of Nim, so the POC has its own: `poc/src/crdt.nim`, no dependencies, and the *same file*
compiles to C (the server) and to JavaScript (each browser).
"""

nbText: """
The whole idea, in three rules:

1. **Every character has a unique id**: a counter that only grows (a Lamport clock) and the name
   of the client that typed it, like `7@ann`.
2. **An insert says which character it goes after**, by id, not by position: "put `x` after
   `7@ann`". Positions shift as others type; ids don't.
3. **A delete only marks the character** (a tombstone), so a later insert that names it still
   finds its place. When two inserts name the same character, the one with the bigger id goes
   first. Every copy applies that rule the same way, so every copy ends up in the same order.
"""

nbText: fence("nim", between(readPoc("src/crdt.nim"), "proc integrate(d: var Doc, op: Op)", "proc apply*(d: var Doc, op: Op)"))

nbText: "Here it is at work, run when this page was built: Ann and Bob start from the same line, both edit while apart, then each receives the other's edits."

nbCode:
  var ann = initDoc("ann")
  discard ann.localInsert(0, "ship on Friday".runes)
  var bob = initDoc("bob")
  for op in ann.snapshot: bob.apply(op)           # Bob opens the page

  let fromAnn = ann.diff("ship v1.0 on Friday!")    # Ann, offline
  let fromBob = bob.diff("we ship on Friday")       # Bob, offline

  for op in fromBob: ann.apply(op)                  # back online: ops cross
  for op in fromAnn: bob.apply(op)
  echo ann.text
  echo bob.text
  echo fromAnn.len + fromBob.len, " ops sent, ", ann.text == bob.text

nbText: """
### Try it

Ann and Bob below each hold a real replica (the same `crdt.nim`, compiled with `nim js`). Type in
either box. Tap **online** to cut someone off, keep typing on both sides, then reconnect.
**Play the conflict** does it for you: both go offline, both add a line at the end, Bob also
changes a word, and after a moment they reconnect.
"""

nbPlayground("Ops queue while a side is offline and flow when both are online. The strip shows Ann's replica: blue characters were typed by Ann, orange by Bob, the small number is each one's clock; deleted characters stay, struck through, so later inserts can still find their place.")

let playgroundJs = block:
  let outp = getTempDir() / "quaderno-playground.js"
  let cmd = "nim js -d:danger --hints:off --warnings:off -o:" & quoteShell(outp) & " " & quoteShell(here / "playground.nim")
  let (o, code) = execCmdEx(cmd, workingDir = here)
  doAssert code == 0, o
  readFile(outp)
nbScript(playgroundJs)

let crdtTest = block:
  let (o, code) = execCmdEx("nim r --hints:off " & quoteShell(here / "poc" / "tests" / "tcrdt.nim"), workingDir = here)
  doAssert code == 0, o
  let (oj, codej) = execCmdEx("nim js -d:nodejs --hints:off -o:" & quoteShell(getTempDir() / "tcrdt.js") &
    " -r " & quoteShell(here / "poc" / "tests" / "tcrdt.nim"), workingDir = here)
  doAssert codej == 0, oj
  "C backend:\n" & o.strip & "\n\nJS backend (node):\n" & oj.strip.splitLines[^2 .. ^1].join("\n")

nbText: &"""
How do we know it converges beyond one example? `poc/tests/tcrdt.nim` runs 300 random sessions:
three replicas make 40 random edits each, ops are delivered in a shuffled order (even before the
ops they depend on, which the CRDT holds back until it can apply them), and a late joiner loads
a snapshot through JSON. Run when this page was built, on both backends:
"""

nbText: fence("text", crdtTest)

nbNote(nkCareful, """
What this CRDT does not do (yet):

- **Interleaving**: RGA can mix two people's words letter by letter when both type at the same
  spot; [Fugue](https://arxiv.org/abs/2305.00583) (2023) is a fix of the same size. In practice,
  people type in different places.
- **Tombstones grow** forever, and every op costs time linear in the page: fine for a wiki
  page, not for a book.
- **History is not kept.** The server holds the live state in memory; what lasts is what is
  published (a git commit). A restart drops unpublished edits. Autosaving the text every few
  seconds, or persisting the ops, would fix it.
- **No undo, no remote cursors**: both are small additions on top of the ids.
""")

# ====================================================================== AI
nbText: "## And the agents"

nbText: """
A repo of markdown files is the most agent-friendly wiki there is: an agent (Claude in a thread
like this one, or in CI) reads it with `grep`, changes it with ordinary edits, and proposes with
a pull request, which is exactly what the client-only mode does for humans. So the two meet in
the same place: **the PR is the common language**, whoever wrote it.

The server mode adds one nice possibility: an agent can join a page as **another editor**. It
opens the same WebSocket, receives the snapshot, and sends CRDT ops; its changes appear in
everyone's editor as it types, and the humans publish (or don't). The protocol is a few JSON
messages, so a "Claude, tidy this page" button is a small step from the POC, not a new system.
(Not built here.)
"""

# ====================================================================== the POC
nbText: "## The POC, quaderno"

proc pocTable(): Tabella =
  type Row = tuple[file, lines, does: string]
  var rows: seq[Row]
  for (f, does) in [
      ("src/crdt.nim", "the RGA text CRDT; C and JS"),
      ("src/render.nim", "markdown to pages, index, layout"),
      ("src/server.nim", "Mummy server: pages, live editor, WebSockets, git publish"),
      ("src/client.nim", "the live editor in the browser (`nim js`)"),
      ("src/ghedit.nim", "the client-only editor: token, load, propose or commit (`nim js`)"),
      ("src/build.nim", "`qbuild`: the static site for Pages, with the editor")]:
    rows.add (&"`{f}`", $readPoc(f).countLines, does)
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "poc/: about 650 lines of Nim", "plus tests, a Dockerfile, disco.json and a Pages workflow"
    colsLabel {"file": "File", "lines": "Lines", "does": "Does"}
    fmtMarkdown cols("file", "does")

nbTable pocTable()

nbText: &"""
What was run, on 21 Dec 2026 (Nim 2.2.4):

- `sh build.sh`: the server is a **1.7 MB** binary that links only libc (libpcre is loaded at
  run time by nim-markdown's regexes); the two browser scripts are about **130 KB** each, unminified.
- **Live editing** (`tests/collab.js`, Playwright): two browsers log in as Ann and Bob, open
  the same page, and type at the same time, at the two ends and then at the same spot. Both
  textareas end identical (emoji included); Bob presses **Publish**, and `git log` shows the
  commit by `bob`, and `/p/deploy.md` serves both edits.
- **Client only** (`tests/static.js`): `qbuild` makes the site, served on one origin; a stand-in
  for the GitHub API on another (`tests/mockgh.js`, with CORS like GitHub's). The editor loads
  the page with a pasted token, an edit with `città 🙂` is proposed, and the stand-in sees
  exactly the five calls above and gets the text back intact. Against real GitHub it was not
  run: that needs a token in a browser, which this sandbox doesn't have.

To try it on a laptop:
"""

nbText: fence("sh", """
nimble install mummy markdown        # and libpcre3 (apt) for nim-markdown
cd poc && sh build.sh
git init wiki && cp -r example-wiki/* wiki/ && git -C wiki add . && git -C wiki commit -m seed
QUADERNO_REPO=wiki QUADERNO_USERS="ann:pw,bob:pw" ./build/quaderno   # http://localhost:8080
./build/qbuild wiki site <owner> <repo>                              # the static site""")

nbText: &"""
The code: [quaderno/src/poc]({pocDir}).
"""

# ====================================================================== next
nbText: "## Where to take it"

nbText: """
My recommendation: **start client only, add the server when you feel the lack.** The same repo
and the same renderer serve both, so nothing is thrown away.

1. **Client only, now**: `qbuild` plus the Pages workflow in a real wiki repo, a fine-grained
   token per editor. A day's work to make it nice (a markdown preview in the editor, a page
   list, "new page").
2. **Sign in with GitHub**: a 10-line token exchange as a Cloudflare Worker (the link-shortener
   page explains Workers), or wait for GitHub's SPA support; on GitLab, nothing to add.
3. **The server, on the Hetzner VPS with Disco**, when live editing or instant publish matter:
   real OAuth instead of basic auth, autosave, push to GitHub plus the webhook.
4. **Make the CRDT better**: Fugue's ordering, persisted ops, cursors; or wrap yrs (Yjs) from
   Nim and use CodeMirror's Yjs binding in the browser.
5. **An agent as an editor**: the WebSocket protocol is open to it.
"""

# ====================================================================== sources
nbText: "## Sources"

nbText: &"""
- GitHub: [PKCE changelog, 14 Jul 2025]({pkce}); [discussion #15752]({spaDiscussion}) (comments
  of 14–15 Jul 2025, 27 Oct 2025, 28 Jan, 22 Jun and 18 Aug 2026); CORS headers of
  `api.github.com` checked with `curl` on 21 Dec 2026.
- [sveltia-cms-auth]({sveltiaAuth}) README (token sign-in, the Worker, GitLab PKCE); [Pages CMS
  GitHub App docs]({pagesCms}).
- [Disco]({discoGh}) (its GitHub organization; `disco.cloud` was blocked here), and `disco.json`
  files of public projects found with GitHub code search.
- [Nimble package index]({nimblePackages}), `packages.json`, searched 21 Dec 2026;
  [crdt.tech implementations]({crdtTech}).
- RGA: H.-G. Roh et al., *Replicated abstract data types*, JPDC 2011 ([doi]({rga}));
  Fugue: M. Weidner, M. Kleppmann, *The Art of the Fugue*, 2023 ([arXiv]({fugue})).
- [Mummy]({mummy}), [nim-markdown]({nimMarkdown}).
- This page's code: [quaderno/src]({srcDir}).
"""

nbSave
addToc(nb.doc.filename)
block:   # the artifact's search description, right after <title>
  let f = nb.doc.filename
  let meta = "<meta name=\"claude:search\" content=\"An explainer with a working proof of concept: how to edit a git repository of markdown files from a web page, either from a static page that talks to the GitHub API or with a small Nim server that adds instant publishing and live co-editing. Includes a two-editor CRDT playground on squared exercise-book paper, tables comparing the two approaches and existing tools, and the code.\">"
  var h = readFile(f)
  let i = h.find("</title>")
  if i >= 0 and "<meta name=\"claude:search\"" notin h: h.insert(meta, i + 8)
  writeFile(f, h)
