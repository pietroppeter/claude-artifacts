## The same nine documents, read into the same Nim type by each library (run_*.nim).
## Every document is complete except where the case is about a missing or extra key,
## because NimYAML refuses a document with a missing field.
import std/strutils

type Pkg* = object
  name*: string
  version*: string
  port*: int
  debug*: bool
  countries*: seq[string]

const base = "name: a\nversion: x\nport: 1\ndebug: false\ncountries: []\n"

proc with(key, line: string): string =
  ## base, with the line of `key` replaced (or dropped when line is "")
  for l in base.splitLines:
    if l.len == 0: continue
    if l.startsWith(key & ":"):
      if line.len > 0: result.add line & "\n"
    else: result.add l & "\n"

let samples* = @[
  ("norway", "the Norway problem: `NO` and `1.10` into strings",
    "name: NO\nversion: 1.10\nport: 1\ndebug: false\ncountries: [GB, NO]\n"),
  ("yes", "`yes` into a bool", with("debug", "debug: yes")),
  ("unknown", "a misspelled key (`nmae`)", base & "nmae: b\n"),
  ("missing", "a key left out (`version`)", with("version", "")),
  ("duplicate", "the same key twice", base & "name: bull\n"),
  ("anchor", "an anchor and an alias", with("name", "name: &x a").replace("version: x", "version: *x")),
  ("indent", "a sequence entry indented one space too far",
    with("countries", "countries:\n  - x\n   - y")),
  ("badint", "`eighty` into an int", with("port", "port: eighty")),
  ("frontmatter", "a Markdown file with front matter", "---\n" & base & "---\n# Body\n")]

proc show*(p: Pkg): string =
  ## compact: only what differs from the base document
  var parts: seq[string]
  if p.name != "a": parts.add "name=" & p.name.escape
  if p.version != "x": parts.add "version=" & p.version.escape
  if p.port != 1: parts.add "port=" & $p.port
  if p.debug: parts.add "debug=true"
  if p.countries.len > 0: parts.add "countries=" & $p.countries
  "ok" & (if parts.len > 0: ": " & parts.join(", ") else: "")

proc oneLine*(s: string): string = s.replace("\n", " ").strip
