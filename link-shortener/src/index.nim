## link.pietroppeter.xyz: a link and paste shortener of one's own. What exists (self-hostable
## shorteners and pastebins, the Nim playground's story with ix.io and pasty), how such services
## get abused and die, and a design for Pietro's: a Cloudflare Worker written in Nim, with
## owner-only redirects and app blobs that are never rendered.
## Build: sh deps.sh && nim r -d:release index.nim   (from this folder; writes ../index.html)
import std/[os, strutils, strformat, osproc, base64, math]
import nimib
import tabelline, tabelline/nimib
import zippy
import lib/[blocks, toc, survey]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)
import linkcore

let here = currentSourcePath().parentDir

nbInit
nb.doc.filename = here.parentDir / "index.html"
nb.title = "A short link of one's own"
nb.useTicketStyle
nbReview(tpage = "link-shortener", tsource = "link-shortener/src/index.nim")

const
  aocRepo = "https://github.com/pietroppeter/aoc-nimony"
  aocApp = "https://pietroppeter.github.io/aoc-nimony/"
  playBack = "https://github.com/PMunch/nim-playground"
  playFront = "https://github.com/PMunch/nim-playground-frontend"
  pastyRepo = "https://github.com/lus/pasty"
  pastyEe = "https://pasty.ee/"
  pastyEeSrc = "https://git.dog/xx/pasty"
  srcDir = "https://github.com/pietroppeter/claude-artifacts/tree/main/link-shortener/src"
  ircJan11 = "https://irclogs.nim-lang.org/11-01-2024.html"
  ircJan16 = "https://irclogs.nim-lang.org/16-01-2024.html"
  googl = "https://developers.googleblog.com/google-url-shortener-links-will-no-longer-be-available/"
  mathbin = "https://susam.net/mathbin-is-shutting-down.html"
  ubuntuPaste = "https://tech.slashdot.org/story/26/05/24/2042245/"
  cfKv = "https://developers.cloudflare.com/kv/platform/limits/"
  cfWorkers = "https://developers.cloudflare.com/workers/platform/pricing/"
  cfRate = "https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/"
  cfDomains = "https://developers.cloudflare.com/workers/configuration/routing/custom-domains/"
  cfD1 = "https://developers.cloudflare.com/d1/platform/pricing/"
  webRisk = "https://cloud.google.com/customers/bitly"
  aocLegal = "https://adventofcode.com/about#faq_copying"

# A real #s= link of the AoC app, made here the way the app makes it: the payload, deflate-raw,
# base64url without padding (app/app.nim, "sharing").
const sampleCode = """
import std/[strutils, sequtils]

proc parse(input: string): seq[seq[int]] =
  for line in input.strip.splitLines:
    result.add line.splitWhitespace.mapIt(it.parseInt)

proc safe(r: seq[int]): bool =
  let up = r[1] > r[0]
  for i in 1 ..< r.len:
    let d = if up: r[i] - r[i-1] else: r[i-1] - r[i]
    if d notin 1..3: return false
  true

proc part1*(input: string): int =
  parse(input).countIt(it.safe)

proc part2*(input: string): int =
  for r in parse(input):
    if (0 ..< r.len).anyIt(safe(r[0 ..< it] & r[it+1 .. ^1])): inc result
"""

proc b64url(data: string): string = encode(data, safe = true).strip(leading = false, chars = {'='})
let payload = "aoc-nimony 1\nby pietro\nday 2026 2\ncode\n" & sampleCode
let sLink = aocApp & "#s=" & b64url(compress(payload, BestCompression, dfDeflate))

nbText: """
# A short link <em>of one's own</em>
"""

nbLede: """
The Nimony AoC app shares a solution, or a whole puzzle, by packing it into the link itself:
no server, nothing stored, and links a thousand characters long. This page looks at what people
use to make such things short (link shorteners and pastebins, self-hosted and indie), at how
the Nim playground has done it, at how these services get abused and die, and ends with a
design for **link.pietroppeter.xyz**.
"""

nbPrompt("Pietro", "4 Dec 2026", """
Another thing I want to explore is to have something to shorten my sharing URLs. I am think
about a url shortener/copy and paste shortener service that I will deploy on my
pietroppeter.xyz domain (link.) it could be used like a link shortener directly or as a service
from other apps (Nim playground uses ix for that). I want you to research the options that are
around and the indie option that people made (have people from RC made some of those?) and also
think about protection from abuse options
""")

nbTldr(&"""
- **The Nim playground has not used ix.io since January 2024.** On 11 Jan 2024 ix.io answered
  with a "taking a break" page; on 15 Jan PMunch switched the playground to **pasty.ee**
  (`#pasty=` links), and old `#ix=` links no longer load. ix.io still shows the same page in
  Dec 2026. **pasty.ee** is a small paste service written in Nim for the playground, by the
  account `xx` on git.dog. It is not the Go project lus/pasty, whose own instance went offline in
  Feb 2026 after it was used to spread illegal material.
- **Free public services die, and take their links with them**: ix.io, goo.gl (2025),
  MathB.in (2025), Ubuntu Pastebin (2026). That is the best argument for one of your own.
- **Plenty of good self-hostable software exists** (YOURLS, Shlink, Kutt, Chhoto URL for links;
  rustypaste, MicroBin, PrivateBin, pasty for text). I found **none made by Recurse Center
  people**: worth asking on RC's Zulip.
- **Abuse is what kills open services**: phishing behind redirects, illegal files in pastes,
  scrapers. The design here avoids the worst of it by construction: **redirects are owner-only**,
  and what apps store are **blobs that the link domain never shows as a page** (bytes, CORS,
  sandboxed), small ({maxBlob div 1024} KiB), rate-limited and expiring.
- **Recommended:** a Cloudflare Worker (explained for beginners below, and compared with a Hetzner VPS) written in **Nim** (`nim js`; a 50-line sketch below compiles) with
  Workers KV, on the free plan. AoC links become
  `#b=<id>` (8 characters) or, for puzzle text and inputs, `#e=<id>.<key>`: encrypted in the
  browser, so the server holds nothing readable.
""")

nbTocHere

# ====================================================================== the problem
nbText: "## Why the links are long"

nbText: &"""
The [Nimony AoC app]({aocRepo}) has no server. To share something it puts it in the URL's
fragment, the part after `#`, which browsers never send to a server:

- `#s=` a solution with its notes (who, which day, the code),
- `#p=` the puzzle text and examples, made by `tools/puzzleurl.nim`,
- `#aoc=` what the bookmarklet sends from the AoC page: the puzzle's HTML **and the input**.

Each is the text, deflated (`deflate-raw`) and written in base64url. Deflate halves code, but
base64 adds back a third, so the link grows with what it carries. The solution below is 19 lines;
its link is built here exactly as the app builds it:
"""

nbStubs(@[
  Stub(what: "A solution, as an `#s=` link (19 lines of code)", url: sLink),
  Stub(what: "The same, as a short link of this design", url: aocApp & "#b=Xk3f9QaZ"),
  Stub(what: "A link of your own, by name", url: "https://link.pietroppeter.xyz/s/aoc26"),
], &"The `#s=` link is real: open it. Measured too: a day's puzzle text with its examples " &
   "(3,348 characters) makes a 1,455-character `#p=` link; an `#aoc=` link with an input of " &
   "a few kilobytes runs to tens of thousands.")

nbText: """
Long links work, but they break in the places Pietro shares from: chat apps cut or wrap them,
some forums and e-mail clients mangle them, and they cannot be read aloud or typed. The meter
below deflates whatever you write in the box, as the app does, and compares the link with the
two short forms of the design:
"""

nbMeter(sampleCode, "Edit the code: the red bar is the `#s=` link, the green ones stay the same length whatever you share.")

let widgetJs = block:
  let outp = getTempDir() / "link-widget.js"
  let cmd = "nim js -d:danger --hints:off --warnings:off -o:" & quoteShell(outp) & " " & quoteShell(here / "widget.nim")
  let (o, code) = execCmdEx(cmd, workingDir = here)
  doAssert code == 0, o
  readFile(outp)
nbScript(widgetJs)

nbNote(nkIdea, """
The fragment is also a **privacy** feature: the code in an `#s=` link never reaches GitHub, or
anyone but the people holding the link. A shortener has to store the payload somewhere, so it
gives that up, unless the payload is encrypted in the browser and the key stays in the
fragment (the `#e=` links below).
""")

# ====================================================================== the playground
nbText: "## How the Nim playground does it"

nbText: &"""
[play.nim-lang.org](https://play.nim-lang.org), PMunch's playground ([backend]({playBack}),
[frontend]({playFront})), never stored code itself. Its **Share** button asks the playground's
own server, which posts the code to a public pastebin and hands back the paste's id; the link is
`play.nim-lang.org/#<service>=<id>`, and opening it makes the server fetch the paste again.
"""

nbFlow(@[
  Step(who: "browser", what: "**Share** → `POST /pasty` to the playground with `{code}`"),
  Step(who: "playground server", what: "`POST https://pasty.ee` with the code as the body, `Accept: application/json` and `Origin: https://play.nim-lang.org`"),
  Step(who: "pasty.ee", what: "stores it, answers `{url}` with an 8–12 character id"),
  Step(who: "browser", what: "shows `play.nim-lang.org/#pasty=<id>`"),
  Step(who: "someone opening it", what: "`GET /pasty/<id>` → the server fetches the paste, refusing anything over 1 MiB or slower than 100 B/s"),
], "Share on the Nim playground since 15 Jan 2024 (`src/nim_playground.nim`).")

nbText: &"""
Until 2024 the service was **ix.io**: `#ix=` links, one multipart `POST` with field `f:1`. The
timeline, from the repositories and the [#nim IRC logs]({ircJan11}):

- **11 Jan 2024**: someone shares a playground link and gets back ix.io's holiday page
  ("ix.io is taking a break"), stored as if it were their code.
- **15 Jan 2024**: three commits, "Switch from ix.io to pasty.ee", "Add pasty as separate
  endpoint" and, in the frontend, "Purge ix references". The share button now says **Share with
  pasty.ee**. `#ix=` links stop loading.
- **16 Jan 2024**: the first `#pasty=` links appear on [IRC]({ircJan16}); they are still posted
  on the forum in 2026.
"""

nbNote(nkNim, &"""
**Who runs pasty.ee** (checked 22 Dec 2026): its [home page]({pastyEe}) calls it a minimalist
paste service written in Nim, made for the Nim playground and open to anyone, with its source at
[git.dog/xx/pasty]({pastyEeSrc}). The page names no person beyond that account. Its DNS is with
zone.ee, an Estonian host. So it is **not** [lus/pasty]({pastyRepo}) (Go, MIT), the similarly
named project whose author took their own instance offline on 9 Feb 2026, after it was misused
to distribute illegal material. That story is still the warning for this page's design, but it
is not pasty.ee's. pasty.ee refuses connections from cloud machines (a TLS error), so I read its
home page through a search engine's copy, not directly.
""")

nbNote(nkIdea, """
Two lessons for an app that shares through someone else's service: the links are only as old
as the service, and a proxy in your own server (as the playground does) is what lets you switch
services without changing the app. A link of your own domain, like `link.pietroppeter.xyz/…`,
goes one step further: you can move the storage behind it and every old link keeps working.
""")

# ====================================================================== the survey
nbText: "## What exists"

nbText: """
Two families, often mixed: **shorteners** store a URL and answer with a redirect; **pastebins**
store text (or files) and serve it. Self-hostable and alive, as of today:
"""

proc toolTable(rows: seq[Tool]; title, subtitle: string): Tabella =
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader title, subtitle
    colsLabel {"name": "Name", "does": "Stores", "stack": "Stack", "api": "API", "abuse": "Abuse controls", "last": "Last commit"}
    fmtMarkdown cols("name", "api", "abuse")

nbTable toolTable(shorteners, "Link shorteners", "self-hosted, open source")
nbTable toolTable(pastebins, "Pastebins (some also shorten)", "self-hosted, open source")

nbText: """
How to read them for this job:

- **For links by name** (`link.pietroppeter.xyz/s/talk`), the small ones are enough: **Chhoto
  URL** (Rust, one SQLite file, a 6 MB image, "complete, not dead" by its author's words) or
  **worker-links** (a Cloudflare Worker, one secret). **Shlink** and **YOURLS** are the
  big, proven ones, with analytics nobody here needs. **Dub** is a company's product.
- **For an app's payloads**, a pastebin's API is the right shape (`POST` text, get an id,
  `GET` it back). **rustypaste** has the best knobs (auth tokens, delete tokens, expiry,
  one-shot); **PrivateBin** has the right idea for puzzle text: the server never sees it.
- **None of them is both small and built for "an app stores a blob, only that app reads it"**,
  which is what the AoC app needs. That part is small enough to write.
"""

nbNote(nkCareful, """
**Recurse Center.** I looked for shorteners or pastebins made by RC people (GitHub search for
"recurse" with "pastebin" or "shortener", RC's blog, the web) and found nothing public: no
repository says it was made at RC. RC's own tools (the search engine, Blaggregator) are not
these. Many RC projects are never announced outside RC, so a question in RC's Zulip
(#checkins or #programming) is the way to find one.
""")

nbText: """
### Indie services, and how they ended

Free public services are where most people meet these tools, and their history is the case for
running your own:
"""

nbText: &"""
- **ix.io** (paste, used by the Nim playground): "taking a break" since Jan 2024. On 22 Dec 2026
  it still answers with that same page (as an HTTP 404, the file unchanged since 10 Dec 2023):
  three years on, gone in all but name.
- **goo.gl** (Google's shortener): links planned to stop on [25 Aug 2025]({googl}); Google then
  kept the ones still in active use.
- **MathB.in** (a math pastebin): [shut down]({mathbin}) in March 2025.
- **Ubuntu Pastebin**: [decommissioned]({ubuntuPaste}) at the end of May 2026.
- **lus/pasty** (the Go project's own instance, not pasty.ee): offline since Feb 2026, over abuse.
- **0x0.st** and **termbin.com** still run. 0x0.st's page text in its source says files stay at
  least 30 days and up to a year, shorter the bigger they are (512 MiB at most), and that
  shortened URLs do not expire. A 2024 forum post says it stopped offering short links to the
  public. I could not confirm that: 0x0.st and its git server reset every connection from cloud
  machines, so I read the text through search results.
"""

# ====================================================================== abuse
nbText: "## Abuse, and what stops it"

nbText: """
A service that stores what strangers send and serves it from your domain is a gift to three
kinds of people. Each has its own defence; the strongest are the ones that make the service
**useless** to them, rather than the ones that try to **detect** them.
"""

nbText: """
### Phishing and spam behind redirects

An open shortener hides a bad URL behind a good domain: yours. Mail filters and chat apps then
learn that `link.pietroppeter.xyz` leads to phishing, and **block the whole domain**,
including the links you made. The defences, strongest first:

1. **No public redirects.** Only the owner, with a token, makes `/s/` links. Nothing to abuse.
2. If others may create them: an account or an allowlist of target domains.
3. **Check targets** against a blocklist when the link is made *and* when it is followed:
   Google Safe Browsing or Web Risk (what Bitly uses), abuse.ch's URLhaus, Spamhaus DBL. Pages
   can look clean to scanners and turn bad later, so a check at creation alone is not enough.
4. An **interstitial** ("you are leaving for example.com") on links nobody trusted yet.
5. Refuse targets that are links to links, `user:password@` URLs, and anything but `https`.
"""

nbText: """
### Illegal or malicious files in pastes

What took lus/pasty down. If your domain serves the bytes, your domain is where they are reported,
and your hosting provider (or Cloudflare) is who writes to you. The defences:

1. **Never render.** Serve stored content as `application/octet-stream`, `Content-Disposition:
   attachment`, `nosniff`, with a CSP `sandbox`: a stored HTML page cannot become a phishing
   page on your domain, and a stored executable is not a convenient download link. Only *your*
   app, from its own origin, fetches and shows it, as text.
2. **Small**: a size cap that fits the use (64 KiB here) makes the service useless for
   files, video, dumps.
3. **Expire** anonymous content (90 days here; lus/pasty's default auto-delete is 30). Owner
   content stays.
4. **Encrypt in the browser** (PrivateBin's way): the server only ever holds ciphertext, so it
   cannot host readable material for anyone without the key. Abuse can still use it as storage,
   which the size cap and expiry make poor.
5. **A way to take things down**: a delete token per item (pasty, rustypaste), an owner key that
   deletes anything, and a contact for reports.
6. **A kill switch**: one setting that makes the service read-only, while you look.
"""

nbText: """
### Floods and scrapers

1. **Rate limits** per IP on writes (Cloudflare's rate-limiting binding: a count per 10 or 60
   seconds; pasty: 30 per minute). Reads are cheap and cached.
2. **Ids that cannot be listed**: random, 8 characters from 56 (no `0/O`, `1/l/I`), so walking
   ids finds nothing; no index page.
3. **Auth tokens** for anything that writes without limits: the owner's, in a header, never
   in a URL.
4. A **CAPTCHA** (Cloudflare Turnstile) only if all this is not enough: it costs every honest
   user a tap.
"""

nbNote(nkCareful, &"""
**AoC puzzle text and inputs** are not Pietro's to republish: Advent of Code [asks]({aocLegal})
that they are not redistributed. `#p=` and `#aoc=` links carry exactly that, and a link in a
fragment is shared only with whoever holds it; stored on a public server, it is published.
Hence the sealed `#e=` links: stored encrypted, readable only with the key in the link.
""")

# ====================================================================== the design
nbText: "## A design for link.pietroppeter.xyz"

nbText: """
Three kinds of thing, each with the defence it needs, and one rule above them: **the link domain
never shows anyone else's content as a page.**
"""

nbText: &"""
| Path | What | Who creates | Kept | Answered as |
|---|---|---|---|---|
| `/s/<id>` | a redirect | the owner (token) | until deleted | `301` + `Location` |
| `/b/<id>` | a blob for an app | an app page, or the owner | {anonTtlDays} days (owner: kept) | bytes, CORS, sandboxed |
| `/e/<id>` | a sealed blob: AES-GCM in the browser, key in the link's `#` | same | same | the same: ciphertext |

The AoC app keeps its own links and only swaps the payload for an id:
`{aocApp}#b=<id>` for solutions, `#e=<id>.<key>` for puzzle text and inputs. The app fetches
`link.pietroppeter.xyz/b/<id>`, decrypts if it must, and goes on as with an `#s=` or `#p=`
link today. Old long links keep working: the app reads both.
"""

nbText: """
### The rules, as code

The rules are a small Nim module, `linkcore.nim`, with no I/O, so they can be read and run here.
Who may store what:
"""

nbCode:
  let page = Caller(origin: "https://pietroppeter.github.io", withinRate: true)
  let stranger = Caller(origin: "https://evil.example", withinRate: true)
  let owner = Caller(ownerToken: true)
  echo checkCreate(kBlob, 1_455, page)                  # a #p= payload from the app
  echo checkCreate(kSealed, 30_000, page)                # an input, encrypted
  echo checkCreate(kBlob, 200_000, page)                 # too big
  echo checkCreate(kBlob, 800, stranger)                 # not from an app
  echo checkCreate(kLink, 40, page, "https://example.com")    # redirects: owner only
  echo checkCreate(kLink, 40, owner, "https://nim-lang.org")
  echo checkCreate(kLink, 40, owner, "http://example.com")

nbText: &"""
The `Origin` check keeps casual use out of the blob store, but it is not authentication: `curl`
can send any `Origin`. What actually limits a determined abuser is everything else: the
{maxBlob div 1024} KiB cap, the rate limit, the expiry, and that nothing stored is ever shown as
a page:
"""

nbCode:
  for (k, v) in readHeaders(kBlob): echo k, ": ", v

nbText: "Ids, and how hard they are to guess:"

nbCode:
  echo newId(), " ", newId(), " ", newId()
  let space = float(idAlphabet.len) ^ idLen
  echo &"{idAlphabet.len}^{idLen} = {space:.2e} ids"
  # after a million blobs, the chance a random guess hits one:
  echo &"{1e6 / space:.1e}"

nbText: """
### What a Cloudflare Worker is

If you have only ever run programs on a server, a Worker is a strange thing at first. Five
points cover it:
"""

nbText: &"""
1. **A function, not a server.** You write one function: it gets an HTTP request and returns a
   response (`handle` in `worker.nim`). There is no machine to log into, no process that keeps
   running, no `systemd`, no port to open. Cloudflare runs the function when a request arrives.
2. **It runs everywhere at once.** Cloudflare has data centres in some 300 cities, and the
   function runs in the one closest to whoever asks. The same machines are a big CDN and a
   firewall, so a flood of requests hits Cloudflare, not you.
3. **In a sandbox, in JavaScript.** Each Worker runs in a V8 *isolate*, the engine of Chrome,
   the way a tab runs a page: it starts in milliseconds and cannot touch the disk or other
   programs. So it speaks JavaScript (or WebAssembly), and that is why `nim js` fits: Nim in,
   JavaScript out.
4. **Storage is a service you bind to it.** A Worker has no files. It gets *bindings*, objects
   that appear in its `env`: here a key-value store (`env.LINKS`, Workers KV), a rate limiter
   (`env.WRITES`) and a secret (`env.OWNER_TOKEN`). KV is built to be read a lot and written
   a little: a new value can take up to a minute to reach other cities, which is fine for
   links nobody has seen yet.
5. **Deploying is one command.** `wrangler deploy` uploads the script; a few seconds later it
   answers on your domain. A GitHub Action can run it on every merge, so it is all done from a
   phone through PRs.

The limits that matter here, on the free plan: 100,000 requests a day, 10 ms of CPU per request
(waiting for KV does not count; this Worker needs well under 1 ms), 128 MB of memory.
"""

nbText: """
### A Worker, or the Hetzner VPS?

Pietro already has a VPS at Hetzner, so a small Nim server there costs nothing extra, and
`linkcore.nim` works as well behind [Mummy](https://github.com/treeform/mummy) with SQLite as
behind a Worker. The choice is not about money:
"""

nbText: &"""
| | Cloudflare Worker + KV | Nim server on the Hetzner VPS |
|---|---|---|
| Cost | free plan | already paid |
| Language | Nim through `nim js`, in a sandbox | native Nim, anything Nim can do |
| Storage | KV: read-heavy, writes visible elsewhere within ~60 s | SQLite: exact, local, yours |
| Upkeep | none: TLS, OS, restarts, scaling are Cloudflare's | OS updates, TLS renewals, restarts, backups, monitoring |
| A flood of requests | absorbed by Cloudflare | reaches the VPS, and whatever else runs on it |
| An abuse report | about a Worker: you delete the item | about the VPS's IP: Hetzner asks for an answer, and can block the server |
| What it puts at risk | the shortener | everything on that VPS |
| Lock-in | Cloudflare's APIs (small: a dozen `importjs` lines) | none |
| Needs | `pietroppeter.xyz` DNS on Cloudflare ([custom domains]({cfDomains})) | a DNS record and a reverse proxy |

The row that decides it is **what it puts at risk**. A service that stores what strangers send
is the part of your setup most likely to draw an abuse report, and on a VPS that report is about
the server's IP address: Hetzner forwards it, expects you to answer (users report a 24-hour
window), and its [lock guideline](https://docs.hetzner.com/robot/dedicated-server/troubleshooting/guideline-in-case-of-server-locking)
covers locking a server to stop abuse. Everything else on that VPS goes down with it. A Worker
keeps the risky part away from the box you care about, and needs no care in between.

The VPS is the better choice if you would rather keep everything in native Nim and in one place,
or not move DNS to Cloudflare; then put the server behind Cloudflare's free proxy anyway, for
the floods. A middle way also works: **redirects** (`/s/`, owner only, no strangers' content)
on the VPS, **blobs** (`/b/`, `/e/`) on a Worker.
"""

nbText: """
### Where it runs: all the options

The work is tiny (a key-value lookup per request), so the question is only who keeps it
running:
"""

nbText: &"""
| | Cloudflare Worker + KV | Nim server + SQLite | Static redirects on Pages |
|---|---|---|---|
| Language | **Nim** (`nim js`) or JS | Nim (Mummy or Jester) | none |
| Cost | free: 100,000 requests/day, 1,000 writes/day, 1 GB ([Workers]({cfWorkers}), [KV]({cfKv})) | the Hetzner VPS (already paid) | free |
| Apps can store | yes | yes | no (only by commit) |
| Ops | none: TLS, scaling, DDoS by Cloudflare | updates, TLS, backups, being down | none |
| Abuse reports go to | you and Cloudflare | you and Hetzner | GitHub |
| Needs | `pietroppeter.xyz` on Cloudflare DNS | a reverse proxy on the VPS | nothing |

1,000 writes a day is far more than a person's sharing; if it is ever not, the paid plan is
$5 a month, and [D1]({cfD1}) (SQLite at Cloudflare, 100,000 rows written a day on the free plan)
is the step after KV. Rate limiting is a [binding]({cfRate}) of the Worker, counted per 10 or
60 seconds per location (approximate, which is enough here).
"""

nbNote(nkNim, """
A Worker is JavaScript, and Nim compiles to JavaScript. `worker.nim` below is the whole service:
it routes, asks `linkcore` what to do, and talks to KV and the rate limiter through a dozen
`importjs` lines. It compiles with `nim js` (checked when this page was built); it has not been
deployed. Appending `export default { fetch: handle }` to the output makes it the ES module
Cloudflare expects. The same `linkcore` could sit behind a Mummy server on a VPS instead.
""")

let workerJs = block:
  let outp = getTempDir() / "link-worker.js"
  let (o, code) = execCmdEx("nim js -d:release --hints:off --warnings:off -o:" & quoteShell(outp) & " " &
                            quoteShell(here / "worker.nim"), workingDir = here)
  doAssert code == 0, o
  readFile(outp)
let workerLines = readFile(here / "worker.nim").countLines

nbFold(&"`worker.nim`, {workerLines} lines (compiles to {workerJs.len div 1024} KB of JavaScript)",
  "```nim\n" & readFile(here / "worker.nim") & "\n```")
nbFold(&"`linkcore.nim`, the rules ({readFile(here / \"linkcore.nim\").countLines} lines)",
  "```nim\n" & readFile(here / "linkcore.nim") & "\n```")

nbText: """
### Steps, if you want it

1. Move `pietroppeter.xyz`'s DNS to Cloudflare (free plan). Today it is on **Porkbun's**
   nameservers (checked 22 Dec 2026), and `link.pietroppeter.xyz` does not exist yet. The move
   is: add the domain in Cloudflare, copy its records, then switch the nameservers in Porkbun.
   On the VPS route nothing moves: one `A` record for `link` in Porkbun is enough.
2. A repository (`link` or inside an existing one) with `linkcore.nim`, `worker.nim`,
   `wrangler.toml` (KV namespace `LINKS`, rate limit `WRITES` at 10 per minute, secret
   `OWNER_TOKEN`), and a GitHub Action that builds with `nim js` and deploys with wrangler,
   so it is all done from the phone through PRs.
3. In the AoC app: **Share** tries `POST /b/new` (or `/e/new` for puzzle text), and falls back
   to today's long link if the service does not answer. Opening `#b=`/`#e=` fetches.
4. A tiny owner page, or a shortcut on the phone, to make `/s/` links with the token.
5. Later, if wanted: let `play.nim-lang.org`-style apps of others use `/b/` by adding their
   origin, with the same limits.
"""

# ====================================================================== sources
nbText: "## Sources"

nbText: &"""
- Nim playground: [backend]({playBack}) (`src/nim_playground.nim`, history since 2022) and
  [frontend]({playFront}) (`frontend.nim`), cloned 4 Dec 2026; [IRC, 11 Jan 2024]({ircJan11}),
  [IRC, 16 Jan 2024]({ircJan16}); forum threads with `#pasty=` links (July 2026).
- Each tool's README and default branch, cloned 4 Dec 2026; 0x0's settings from the
  `tildeverse/0x0` fork (2022), as git.0x0.st was not reachable.
- Checked again on 22 Dec 2026: ix.io (fetched), `pietroppeter.xyz` nameservers (dns.google),
  pasty.ee's and 0x0.st's home page text (through search results, since both refuse cloud
  machines).
- Cloudflare's docs from the `cloudflare/cloudflare-docs` repository: KV limits, Workers
  pricing, D1 pricing, the rate-limiting binding, custom domains.
- [Bitly and Web Risk]({webRisk}), [goo.gl]({googl}), [MathB.in]({mathbin}),
  [Ubuntu Pastebin]({ubuntuPaste}).
- The AoC app: [aoc-nimony]({aocRepo}) (`app/app.nim`, `tools/puzzleurl.nim`).
- This page's code: [link-shortener/src]({srcDir}).

Not read directly: `pasty.ee`, `0x0.st` and `git.0x0.st` (they refuse connections from cloud
machines); `termbin.com`, `paste.rs`, `dpaste.org`, `pastebin.com`,
`developers.cloudflare.com` (read from its repository instead).
"""

nbSave
addToc(nb.doc.filename)
