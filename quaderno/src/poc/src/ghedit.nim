## Client-only editor for a static quaderno site (GitHub Pages), compiled
## with `nim js`. No server of ours: the browser talks to api.github.com,
## which allows cross-origin calls. You sign in by pasting a fine-grained
## token (GitHub's OAuth token endpoint still has no CORS, see explainer).
## "Propose" = new branch + commit + pull request; "Commit to main" for
## people with push access, then the Pages workflow redeploys.
import std/[json, dom, base64, strutils, asyncjs]

proc cfg(k: cstring): cstring {.importjs: "window.QUADERNO[#]".}
proc lsGet(k: cstring): cstring {.importjs: "(localStorage.getItem(#) || '')".}
proc lsSet(k, v: cstring) {.importjs: "localStorage.setItem(#, #)".}
proc hashPath(): cstring {.importjs: "decodeURIComponent(location.hash.slice(1))".}
proc nowStamp(): cstring {.importjs: "Date.now().toString(36)".}
proc ghFetch(url, meth, token, body: cstring): Future[cstring] {.importjs: """
  fetch(#, {method: #, headers: {Authorization: 'Bearer ' + #,
    Accept: 'application/vnd.github+json'}, body: # || undefined})
  .then(async r => { const t = await r.text();
    if (!r.ok) throw new Error(r.status + ' ' + t); return t; })""".}

let
  api = $cfg("api")        # https://api.github.com (a mock in tests)
  owner = $cfg("owner")
  repo = $cfg("repo")
  base = $cfg("branch")
  path = $hashPath()
let ta = TextAreaElement(document.getElementById("src"))
let tok = InputElement(document.getElementById("token"))
let msg = document.getElementById("msg")
var fileSha = ""

proc say(s: string) = msg.innerHTML = s.cstring

proc gh(meth, route: string, body: JsonNode = nil): Future[JsonNode] {.async.} =
  let b = if body.isNil: "" else: $body
  let t = await ghFetch(cstring(api & route), meth.cstring, tok.value, b.cstring)
  return parseJson($t)

proc load() {.async.} =
  document.getElementById("title").textContent = cstring("Edit " & path)
  try:
    let f = await gh("GET", "/repos/$1/$2/contents/$3?ref=$4" % [owner, repo, path, base])
    fileSha = f["sha"].getStr
    ta.value = decode(f["content"].getStr.replace("\n", "")).cstring
    say "loaded " & path
  except:
    say "could not load: " & getCurrentExceptionMsg()

proc save(asPr: bool) {.async.} =
  lsSet("quaderno-token", tok.value)
  try:
    var branch = base
    if asPr:
      let r = await gh("GET", "/repos/$1/$2/git/ref/heads/$3" % [owner, repo, base])
      branch = "quaderno/" & path.replace("/", "-").replace(".md", "") & "-" & $nowStamp()
      discard await gh("POST", "/repos/$1/$2/git/refs" % [owner, repo],
        %*{"ref": "refs/heads/" & branch, "sha": r["object"]["sha"]})
    let put = await gh("PUT", "/repos/$1/$2/contents/$3" % [owner, repo, path],
      %*{"message": "Edit " & path & " (quaderno)", "branch": branch,
         "sha": fileSha, "content": encode($ta.value)})
    if not asPr:
      fileSha = put["content"]["sha"].getStr
      say "committed to " & base & ": the Pages workflow redeploys in a minute"
      return
    let pr = await gh("POST", "/repos/$1/$2/pulls" % [owner, repo],
      %*{"title": "Edit " & path, "head": branch, "base": base,
         "body": "Proposed from the quaderno editor."})
    let url = pr["html_url"].getStr
    say "opened <a href=\"" & url & "\">pull request #" & $pr["number"].getInt & "</a>"
  except:
    say "failed: " & getCurrentExceptionMsg()

tok.value = lsGet("quaderno-token")
document.getElementById("load").addEventListener("click", proc(e: Event) =
  lsSet("quaderno-token", tok.value); discard load())
document.getElementById("propose").addEventListener("click", proc(e: Event) =
  discard save(true))
document.getElementById("commit").addEventListener("click", proc(e: Event) =
  discard save(false))
if tok.value.len > 0: discard load()
