## Collects the data of the loglines page: every commit and tag of Pietro's public repositories.
## Run: nim r collect.nim <dir of bare clones>   (writes data/commits.tsv and data/tags.tsv)
##
## The clones are made with `git clone --bare --filter=tree:0` (commits only, no files), one per
## public, non-fork repository of github.com/pietroppeter; repos.txt lists the ones used.
import std/[os, osproc, strutils, algorithm, sets, sequtils, unicode]

proc who(author: string): string =
  ## Three kinds of author: Pietro, Claude (commits made from Claude sessions), and friends.
  case author
  of "Pietro Peterlongo", "pietroppeter": "pietro"
  of "Claude": "claude"
  elif author.contains("[bot]"): "bot"
  else: "friend"

func clean(s: string, n = 64): string =
  ## One line, at most n characters.
  result = s.replace('\t', ' ').strip
  if result.runeLen > n: result = result.runeSubStr(0, n - 1) & "…"

proc main =
  let dir = paramStr(1)
  var commits: seq[(int, string)]
  var tags: seq[(int, string)]
  var seen: HashSet[string]
  var repos: seq[string]
  for kind, path in walkDir(dir):
    if not path.endsWith(".git"): continue
    let repo = path.extractFilename.changeFileExt("")
    repos.add repo
    let log = execProcess("git", args = ["-C", path, "log", "--all", "--format=%H%x09%at%x09%an%x09%s"],
                          options = {poUsePath})
    for line in log.splitLines:
      let f = line.split('\t', 3)
      if f.len < 4 or f[0] in seen: continue
      seen.incl f[0]
      let w = who(f[2])
      if w == "bot": continue
      commits.add (parseInt(f[1]), [f[1], repo, w, clean(f[3])].join("\t"))
    let refs = execProcess("git", args = ["-C", path, "for-each-ref", "refs/tags",
                           "--format=%(creatordate:unix)%09%(refname:short)"], options = {poUsePath})
    for line in refs.splitLines:
      let f = line.split('\t')
      if f.len == 2 and f[0].len > 0:
        tags.add (parseInt(f[0]), [f[0], repo, clean(f[1], 24)].join("\t"))
  commits.sort()
  tags.sort()
  let here = currentSourcePath().parentDir
  writeFile(here / "data" / "commits.tsv", commits.mapIt(it[1]).join("\n") & "\n")
  writeFile(here / "data" / "tags.tsv", tags.mapIt(it[1]).join("\n") & "\n")
  writeFile(here / "data" / "repos.txt", repos.sorted.join("\n") & "\n")
  echo commits.len, " commits, ", tags.len, " tags, ", repos.len, " repositories"

main()
