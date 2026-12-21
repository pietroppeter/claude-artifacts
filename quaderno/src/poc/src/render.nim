## Markdown repo -> HTML pages. Used by the server (pages rendered on
## every request, so a publish is live at once) and by `quaderno build`
## (a static site for GitHub/GitLab Pages).
import std/[os, strutils, algorithm, re]
import pkg/markdown

type
  Mode* = enum mServer, mStatic
  PageInfo* = object
    path*: string    # relative, with .md, using '/'
    title*: string

proc titleOf*(src, path: string): string =
  for line in src.splitLines:
    if line.startsWith("# "): return line[2..^1].strip
  path.splitFile.name.replace('-', ' ').capitalizeAscii

proc listPages*(root: string): seq[PageInfo] =
  for f in walkDirRec(root, relative = true):
    if f.endsWith(".md") and not f.startsWith("."):
      let rel = f.replace('\\', '/')
      result.add PageInfo(path: rel, title: titleOf(readFile(root / rel), rel))
  result.sort(proc(a, b: PageInfo): int =
    if a.path == "index.md": -1 elif b.path == "index.md": 1
    else: cmp(a.path, b.path))

proc pageUrl*(path: string, mode: Mode): string =
  case mode
  of mServer: "/p/" & path
  of mStatic: path.changeFileExt("html")

proc esc*(s: string): string =
  s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))

proc toHtml*(src: string, mode: Mode): string =
  var html = markdown(src, config = initGfmConfig())
  # links between pages: the server serves foo.md at /p/foo.md, so
  # relative links just work; a static site renames foo.md to foo.html
  if mode == mStatic:
    html = html.replacef(re"""href="([^":#]+)\.md(#[^"]*)?"""", "href=\"$1.html$2\"")
  html

const css* = """
:root{--ink:#1d2433;--soft:#5b6478;--line:#dde2ea;--paper:#fbfaf7;--accent:#2f6f5e}
*{box-sizing:border-box}html{-webkit-text-size-adjust:100%}
body{margin:0;font:16px/1.6 system-ui,sans-serif;color:var(--ink);background:var(--paper)}
header{display:flex;gap:.8rem;align-items:center;padding:.6rem 1rem;border-bottom:1px solid var(--line);background:#fff;flex-wrap:wrap}
header b{font-family:Georgia,serif;font-size:1.15rem}header .sp{flex:1}
a{color:var(--accent)}main{max-width:46rem;margin:0 auto;padding:1rem}
nav ul{padding-left:1.1rem}
.btn{display:inline-block;border:1px solid var(--accent);border-radius:6px;padding:.25rem .7rem;text-decoration:none;background:#fff;cursor:pointer;font:inherit;color:var(--accent)}
.btn.primary{background:var(--accent);color:#fff}
body pre{overflow-x:auto;background:#f1f0ec;padding:.6rem;border-radius:6px}
body pre > code{font-size:13px;overflow-x:auto}
textarea{width:100%;min-height:55vh;font:14px/1.5 ui-monospace,monospace;padding:.6rem;border:1px solid var(--line);border-radius:6px}
.status{color:var(--soft);font-size:.9rem}
table{border-collapse:collapse}td,th{border:1px solid var(--line);padding:.2rem .5rem}
"""

proc layout*(title, body, actions: string, mode: Mode, home = "/"): string =
  """<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>$1</title><style>$2</style></head><body>
<header><b><a href="$5" style="text-decoration:none;color:inherit">quaderno</a></b>
<span class="sp"></span>$4</header><main>$3</main></body></html>""" %
    [esc(title), css, body, actions, home]

proc indexBody*(pages: seq[PageInfo], mode: Mode): string =
  result = "<h1>Pages</h1><nav><ul>"
  for p in pages:
    result.add "<li><a href=\"$1\">$2</a> <small class=status>$3</small></li>" %
      [pageUrl(p.path, mode), esc(p.title), esc(p.path)]
  result.add "</ul></nav>"
