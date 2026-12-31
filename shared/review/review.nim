## The review mode in a nimib page of this repository: `nbReview` after `nbInit` says which page it is,
## in an empty `<div id="review">`. The styles, the script and the button are put in by `tools/review.py`,
## which runs after a build (AGENTS.md, *Adding a page*), so a page never holds an old copy of them.
import std/[os, strutils]
import nimib

func attr(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))

proc repoPath(file: string): string =
  ## `file` from the root of the repository
  var dir = file.parentDir
  while dir.len > 1 and not dirExists(dir / ".git") and not fileExists(dir / ".git"): dir = dir.parentDir
  if dir.len > 1: file.relativePath(dir).replace('\\', '/') else: file.extractFilename

func reviewTag*(page, title, source: string): string =
  "<div id=\"review\" hidden data-page=\"" & attr(page) & "\" data-title=\"" & attr(title) & "\" data-source=\"" &
    attr(source) & "\" data-theme=\"page\"></div>"

template nbReview*(tversion = 0, tpage = "", ttitle = "", tsource = "") =
  ## `tpage`: the key under which a reader's browser keeps the comments; `tsource`: the file to change.
  ## Without them, both are the notebook. The page's look must define the colours `review.css` reads
  ## (`--paper`, `--ink`, ...). `tversion` is ignored: the page revision comes from git.
  block:
    let source = if tsource.len > 0: tsource else: repoPath(nb.doc.thisFile.string)
    let title = if ttitle.len > 0: ttitle else: nb.doc.context{"title"}.getStr
    nbRawHtml reviewTag((if tpage.len > 0: tpage else: source), title, source)

template nbVersion*(tversion = 0, tupdated = "") =
  ## Where the line *Page revision N · edited D* goes; without it, under the lede or the title.
  ## The arguments are ignored: both come from git.
  nbRawHtml "<p class=\"rv-enter\"></p>"
