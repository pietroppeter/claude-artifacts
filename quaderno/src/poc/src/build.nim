## quaderno build: render the repo to a static site for GitHub Pages
## (or GitLab Pages), with an "Edit" link on every page that opens the
## client-only editor (editor.html + editor.js, no server needed).
##
##   nim r src/build.nim <repo dir> <out dir> <owner> <repo> [branch] [api]
import std/[os, strutils, json, sequtils]
import render

const editorJs = staticRead("../build/editor.js")

proc main() =
  let args = commandLineParams()
  if args.len < 4: quit "usage: build <repo dir> <out dir> <owner> <repo> [branch] [api]"
  let (src, dst, owner, repo) = (args[0], args[1], args[2], args[3])
  let branch = if args.len > 4: args[4] else: "main"
  let api = if args.len > 5: args[5] else: "https://api.github.com"
  let pages = listPages(src)
  createDir(dst)
  for p in pages:
    let md = readFile(src / p.path)
    let depth = p.path.count('/')
    let up = "../".repeat(depth)
    let outFile = dst / p.path.changeFileExt("html")
    createDir(outFile.parentDir)
    writeFile(outFile, layout(p.title, toHtml(md, mStatic),
      "<a class=btn href=\"" & up & "editor.html#" & p.path & "\">Edit</a>",
      mStatic, up & "index.html"))
  if not pages.anyIt(it.path == "index.md"):
    writeFile(dst / "index.html", layout("Pages", indexBody(pages, mStatic), "", mStatic, "index.html"))
  let conf = %*{"api": api, "owner": owner, "repo": repo, "branch": branch}
  writeFile(dst / "editor.html", layout("Edit", """
<h1 id=title>Edit</h1>
<p class=status>Paste a <a href="https://github.com/settings/personal-access-tokens/new">fine-grained token</a>
for this repo (Contents and Pull requests: read and write). It stays in this browser.</p>
<p><input id=token type=password placeholder="github_pat_…" style="width:70%"> <button class=btn id=load>Load</button></p>
<textarea id=src spellcheck=false></textarea>
<p><button class="btn primary" id=propose>Propose (pull request)</button>
<button class=btn id=commit>Commit to $1</button></p><p class=status id=msg></p>
<script>window.QUADERNO=$2</script><script src="editor.js"></script>""" % [branch, $conf],
    "", mStatic, "index.html"))
  writeFile(dst / "editor.js", editorJs)
  echo "built ", pages.len, " pages into ", dst


main()
