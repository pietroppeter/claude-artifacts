## A small page to try sportello with: two decisions, one question, some text to select.
## Build: nim js -d:release -o:build/sportello.js src/client.nim && nim r demo.nim  (writes seed/demo.html)
import std/os
import nimib
import ../lib/[blocks, style]

let here = currentSourcePath().parentDir
nbInit
nb.doc.filename = here / "seed" / "demo.html"
nb.title = "Release plan for yamly 1.0"
nb.useSportelloStyle

nbText: """
# Release plan for yamly 1.0 <small>a page an agent made, for you to decide on</small>

The agent finished the last two features. The test suite passes on Nim 2.2 and 2.4, and the
benchmarks show yamly parses a 10 MB file in 0.4 s, about as fast as NimYAML. What is left is
the release itself, and that is a decision for a person.
"""
nbDecide("version", "Which version number should this release get?", [
  ("1.0.0", "1.0.0", "Say the API is stable from now on: breaking changes need a 2.0."),
  ("0.9.0", "0.9.0", "One more round of feedback before promising anything."),
  ("1.0.0-rc1", "1.0.0-rc1", "A release candidate: real users, but no promise yet.")], "0.9.0")
nbText: """
## Changelog

- Anchors and aliases round trip, with a limit on alias expansion (no billion laughs).
- Error messages show the line and a caret under the column.
- `toYaml` writes block style by default, flow style for short sequences.
"""
nbDecide("announce", "Where should the agent announce it?", [
  ("forum", "Nim forum", "A post in the Announcements category, with the changelog."),
  ("both", "Forum and Discord", "The post, plus a two-line message with the link in #main."),
  ("none", "Nowhere yet", "Tag the release only; announce it after a week of use.")], "forum")
nbAsk("notes", "Anything the release notes should say that the changelog does not?",
      "e.g. thank the person who reported the alias bug")
nbSportello("demo", "Release plan for yamly 1.0", readFile(here / "build" / "sportello.js"))
nbSave
