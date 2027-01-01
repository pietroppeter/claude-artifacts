## What the source view costs: bytes, gzipped bytes, build time. Writes data/cost.json, which index.nim reads.
## Run it from this folder after building the pages (nim r cost.nim); it builds cost/tiny.nim twice
## (plain nimib, then watched) and reads ../index.html and ../narry/index.html as they are.
## gzip -9 gives the size a server sends; each piece is gzipped alone, so the pieces add up to more than the page.
import std/[json, os, osproc, strutils, times, monotimes]

proc gz(s: string): int =
  let f = getTempDir() / "sv-cost.bin"
  writeFile(f, s)
  let (o, code) = execCmdEx("gzip -9c " & quoteShell(f) & " | wc -c")
  doAssert code == 0, o
  o.strip.parseInt

proc piece(s, a, b: string): string =
  ## the text from the start of `a` to the end of `b`, after it
  let i = s.find(a)
  if i < 0: return ""
  let j = s.find(b, i + a.len)
  s[i ..< j + b.len]

proc parts(html: string): JsonNode =
  let data = piece(html, "<script type=\"application/json\" id=\"sv-data\">", "</script>")
  let css = piece(html, "<style>/* sourceview.css", "</style>")
  let js = piece(html, "<script>// sourceview.js", "</script>")
  var markers = 0
  var k = html.find("<!--sv:")
  while k >= 0: (inc markers; k = html.find("<!--sv:", k + 1))
  # the source map: the statements (lines, kinds, highlighted code) and the blocks as nimib keeps them (the inspector)
  let body = data[data.find(">") + 1 ..< data.len - "</script>".len].replace("<\\/", "</")
  let j = parseJson(body)
  let stmts = $j["stmts"]
  let dumps = $j["dumps"]
  %*{"stmtsGz": gz(stmts), "dumpsGz": gz(dumps), "page": html.len, "pageGz": gz(html), "data": data.len, "dataGz": gz(data), "css": css.len, "cssGz": gz(css),
     "js": js.len, "jsGz": gz(js), "view": data.len + css.len + js.len, "viewGz": gz(data & css & js), "markers": markers}

proc build(file, dir: string): float =
  ## seconds of one build, compiling from scratch (a fresh cache each time), and running it
  let cache = getTempDir() / "sv-cost-cache-" & $getMonoTime().ticks
  let cmd = "nim r -d:release --hints:off --path:" & quoteShell(dir / ".." / "lib") & " --nimcache:" & quoteShell(cache) & " " & file
  let t = getMonoTime()
  let (o, code) = execCmdEx(cmd, workingDir = dir)
  doAssert code == 0, o
  result = (getMonoTime() - t).inMilliseconds.float / 1000
  removeDir(cache)

let here = currentSourcePath().parentDir
let costDir = here / "cost"
# plain: nimib as it is; watched: the same page through sourceView. Three builds each, the fastest kept.
var plainT, svT = 1e9
for i in 1 .. 3:
  plainT = min(plainT, build("tiny.nim", costDir))
  let plain = readFile(costDir / "tiny.html")
  writeFile(costDir / "tiny-plain.html", plain)
  svT = min(svT, build("tinysv.nim", costDir))
let plain = readFile(costDir / "tiny-plain.html")
let watched = readFile(costDir / "tiny.html")
var tiny = parts(watched)
tiny["plain"] = %plain.len
tiny["plainGz"] = %gz(plain)
tiny["buildPlain"] = %plainT
tiny["buildWatched"] = %svT
# the article itself, as a plain nimib page (index.nim alone) and watched (build.nim), one build each
let articlePlainT = build("index.nim", here)
let articleSvT = build("build.nim", here)
removeFile(here / "index.html")
for f in walkFiles(here / "js_file_*.nim"): removeFile(f)
let page = readFile(here / ".." / "index.html")
let narry = readFile(here / ".." / "narry" / "index.html")
let lines = proc (f: string): int = readFile(f).countLines
let res = %*{"tiny": tiny, "article": parts(page), "narry": parts(narry),
  "lines": {"tiny": lines(costDir / "tiny.nim"), "article": lines(here / "index.nim")},
  "build": {"articlePlain": articlePlainT, "articleWatched": articleSvT},
  "nim": NimVersion, "measured": now().utc.format("yyyy-MM-dd")}
writeFile(here / "data" / "cost.json", res.pretty)
for f in ["tiny.html", "tiny-plain.html"]: removeFile(costDir / f)
echo res.pretty
