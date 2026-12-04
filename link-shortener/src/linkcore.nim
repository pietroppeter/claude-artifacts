## The rules of link.pietroppeter.xyz, as code: what kinds of thing it stores, who may create
## each, how big, for how long, and what a caller gets back. No I/O here: the Worker
## (worker.nim) asks these functions and does what they say, and the page runs them as examples.
import std/[strutils, sysrand]

type
  Kind* = enum
    kLink = "s"     ## a redirect to a URL: owner only (the phishing risk lives here)
    kBlob = "b"     ## a small payload an app stores and reads back (CORS, never rendered)
    kSealed = "e"   ## a blob encrypted in the browser: the key stays in the #fragment

  Caller* = object
    ownerToken*: bool     ## sent the right `Authorization: Bearer ...`
    origin*: string       ## the Origin header of the request ("" from curl)
    withinRate*: bool     ## the rate limiter said yes for this caller's IP

  Verdict* = object
    ok*: bool
    status*: int          ## the HTTP status to answer with
    why*: string
    ttlDays*: int         ## how long the thing lives (0 = until deleted)

const
  idAlphabet* = "23456789abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ"  ## no 0/O, 1/l/I
  idLen* = 8
  maxBlob* = 64 * 1024            ## bytes: an AoC #p= payload is ~1.5 KB, a puzzle input ~25 KB
  maxUrl* = 8 * 1024              ## characters in a redirect target
  appOrigins* = ["https://pietroppeter.github.io"]   ## a speed bump, not auth: curl can send any Origin
  anonTtlDays* = 90               ## anonymous blobs expire; reading one does not extend it

proc newId*(): string =
  ## A random id: 56^8 ≈ 9.7e13 of them, so guessing one is hopeless and listing is impossible.
  let bytes = urandom(idLen)
  for b in bytes: result.add idAlphabet[int(b) mod idAlphabet.len]

proc isId*(s: string): bool =
  s.len == idLen and s.allCharsInSet({'2'..'9', 'a'..'z', 'A'..'Z'} - {'l', 'o', 'I', 'O'})

proc checkTarget*(url: string): string =
  ## Why a redirect target is refused ("" if it is fine). Only https, no credentials in it,
  ## and never back to this host (a loop, or a way to launder one short link through another).
  if url.len > maxUrl: return "target too long"
  if not url.startsWith("https://"): return "only https:// targets"
  let host = url[8 .. ^1].split({'/', '?', '#'})[0]
  if '@' in host: return "no user:password@ in targets"
  if host.len == 0: return "no host"
  if host == "link.pietroppeter.xyz": return "no links to links"
  ""

proc checkCreate*(kind: Kind; size: int; c: Caller; target = ""): Verdict =
  ## May this caller store this? The owner may do anything within the size limits; an app page
  ## (an allowed Origin) may store blobs; anyone else is refused.
  if not c.ownerToken and not c.withinRate:
    return Verdict(status: 429, why: "slow down: too many writes from this address")
  case kind
  of kLink:
    if not c.ownerToken: return Verdict(status: 401, why: "redirects are owner-only")
    let bad = checkTarget(target)
    if bad.len > 0: return Verdict(status: 400, why: bad)
    Verdict(ok: true, status: 201, why: "redirect stored", ttlDays: 0)
  of kBlob, kSealed:
    if size > maxBlob: return Verdict(status: 413, why: "over " & $(maxBlob div 1024) & " KiB")
    if size == 0: return Verdict(status: 400, why: "empty")
    if c.ownerToken: return Verdict(ok: true, status: 201, why: "kept until deleted", ttlDays: 0)
    if c.origin notin appOrigins: return Verdict(status: 403, why: "blobs come from the apps, not from anywhere")
    Verdict(ok: true, status: 201, why: "kept " & $anonTtlDays & " days", ttlDays: anonTtlDays)

proc readHeaders*(kind: Kind): seq[(string, string)] =
  ## What a GET answers with. Blobs are bytes for an app to fetch, never a page a browser
  ## shows: that is what keeps the host useless for phishing pages and malware drops.
  result = @{"X-Content-Type-Options": "nosniff", "Referrer-Policy": "no-referrer"}
  case kind
  of kLink: discard   # a 301 with Location; the browser goes straight on
  of kBlob, kSealed:
    result.add {"Content-Type": "application/octet-stream",
                "Content-Disposition": "attachment",
                "Content-Security-Policy": "default-src 'none'; sandbox",
                "Access-Control-Allow-Origin": "*",
                "Cache-Control": "public, max-age=31536000, immutable"}
