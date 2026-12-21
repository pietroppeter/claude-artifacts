## yammy, a sweet little yaml: where Pietro's yamly library stands (21 Dec 2026), what
## strictyaml teaches, every YAML library of the Nim ecosystem, the same nine documents read
## by three of them, front matter and error messages sketched, and what "finished" could mean.
## Build: sh deps.sh && nim r -d:release index.nim   (from this folder; writes ../index.html)
import std/[os, strutils, strformat, options, tables, osproc]
import nimib
import tabelline, tabelline/nimib
import yamly
import lib/[blocks, toc]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)

let here = currentSourcePath().parentDir

nbInit
nb.doc.filename = here.parentDir / "index.html"
nb.title = "yammy, a sweet little yaml"
nb.useCandyStyle
nbReview(tpage = "yamly", tsource = "yamly/src/index.nim")

const
  repo = "https://github.com/pietroppeter/yamly"
  pr2 = repo & "/pull/2"
  issue1 = repo & "/issues/1"
  readme = repo & "#readme"
  jsony = "https://github.com/treeform/jsony"
  strictyaml = "https://hitchdev.com/strictyaml/"
  strictRemoved = "https://hitchdev.com/strictyaml/features-removed/"
  strictGh = "https://github.com/crdoconnor/strictyaml"
  hell = "https://ruudvanasseldonk.com/2023/01/11/the-yaml-document-from-hell"
  nimyaml = "https://github.com/flyx/NimYAML"
  openparser = "https://github.com/openpeeps/openparser"
  nyml = "https://github.com/openpeeps/nyml"
  yanyl = "https://github.com/tanelso2/yanyl"
  yurt = "https://github.com/nim-nation/yurt"
  yamlscript = "https://github.com/yaml/yamlscript-nim"
  yamlstar = "https://github.com/yaml/yamlstar-nim"
  appkit = "https://github.com/nim-appkit/yaml"
  ants = "https://github.com/elcritch/ants"
  statusSer = "https://github.com/status-im/nim-serialization"
  packages = "https://github.com/nim-lang/packages"
  srcDir = "https://github.com/pietroppeter/claude-artifacts/tree/main/yamly/src"
  marvdown = "https://pietroppeter.github.io/claude-artifacts/marvdown-openparser/"

proc readData(rel: string): string = readFile(here / "compare" / rel)

proc tsv(rel: string): Table[string, string] =
  for line in readData(rel).strip.splitLines:
    let parts = line.split('\t', 1)
    result[parts[0]] = parts[1]

# ====================================================================== title
nbText: """
# yammy, a <em>sweet</em> little yaml
"""

nbLede: """
**yammy** (still called yamly on GitHub, for now) reads YAML straight into Nim types, the way [jsony](""" & jsony & """) reads JSON,
and only a sensible part of YAML: no anchors, no tags, no `yes` meaning true. Is it finished?
This page takes stock, looks at its Python cousin strictyaml, lines up every YAML library in
the Nim ecosystem, and sketches what is missing.
"""

nbPrompt("Pietro", "21 Dec 2026", """
Is my yamly lib "finished"? […] We might need also to define what we mean by finished. […]
Make me an explainer recap of the state of Yamly, because the goal was to make a YAML library made
like JSON-y that translates YAML stuff to types. One of the things that I don't know if Yamly has
it as a feature is a feature to take front matter […]. So the other idea of Yamly is to have a
strict YAML kind of approach. So study a little bit what strict YAML is, and also make a
comparison about other YAML library that you find in the NIM ecosystem […]. I think there is
still a place for something like Yamly, because it has the idea is zero dependencies and a clear
idea and code base. […] NIM YAML, that is the official, which supports all of YAML, but I do not
want to support all of YAML. So really, for me, it's a feature not to support anchors and stuff.
The other thing that Yamly could improve is the error messages […]. Other things that we can
improve is documentation and have a nice README and everything. So make me a big explainer, make
it candy-like […]. *(and then:)* all YAML libraries in the NIM ecosystem.
""")

nbTldr: """
- **The core is done.** [PR #2](""" & pr2 & """) (merged 24 Oct 2026) ticked every box of the
  README todo; CI is green on Nim 1.6 and stable, Linux and Windows. It also runs on the JS backend.
- **It is not released.** The README still says *work in progress*, there is no tag, and
  [issue #1](""" & issue1 & """) is still open: rename to **yammy**, with a written spec of the
  "yaml without hell" dialect. You've decided to go with it, so the release is a good moment.
- **Front matter: not yet.** A Markdown file with `---` front matter fails with *Multiple documents
  are not supported*. A 15-line `fromFrontMatter`, sketched below, would fix it.
- **Strictness: half way.** Types already stop the Norway problem and `yes` as a bool. Unknown keys
  are still ignored and a duplicated key silently wins, where strictyaml (and NimYAML) refuse both.
- **Errors: line and column, nothing else.** No snippet, no caret, no field path, and the column is
  0-based and points past the bad value.
- **Nimony: yes, from the same code.** A POC compiles yamly with Nimony through one
  compatibility module; JsonNode, tables, tuples, variants and hooks stay Nim-only for now.
- **New in this page: two live POCs.** yamly compiled to JavaScript checks YAML as you type, and a
  form generated from a Nim type (enums as selects, bools as checkboxes) edits YAML both ways.
  Plus a design for round trips with comments, through NIF.
- **There is room for it.** The shelf has a full-spec library (NimYAML), a big multi-format one
  (openparser), a Nimony-only one (yurt), bindings to native libraries, and dead or deprecated ones.
  None is a zero-dependency, small, jsony-style subset that also runs on Nim 1.6 and JS.
"""

nbTocHere

# ====================================================================== state
nbText: """
## Is it finished?

yamly started on 2 Jan 2023: 21 commits that month and 4 more in March, all yours, porting
jsony's design to YAML. Then nothing until October 2026, when a Claude thread in another project
finished the todo list in one pull request, [#2](""" & pr2 & """), which you merged on 24 Oct.
That is the PR you remembered. There is no open PR now, and only one branch besides `master`.
"""

nbChecklist("The README todo list today", @[
  Todo(done: true, text: "refactor to `YamlParseContext` / `YamlDumpContext`, split `parse` and `dump`"),
  Todo(done: true, text: "numbers (also hex, octal, binary, `.inf`, `.nan`), bool, enum, char"),
  Todo(done: true, text: "objects (also object variants), flow style, keys that need quoting"),
  Todo(done: true, text: "sequences, tuples, arrays, sets, tables, `ref`, `distinct`, `Option`"),
  Todo(done: true, text: "strings: plain, quoted, multi-line, `|` and `>` blocks"),
  Todo(done: true, text: "null, `JsonNode`, a single `---` document"),
  Todo(done: false, text: "an API for multiple documents?"),
  Todo(done: false, text: "strict mode (error on unknown keys)"),
  Todo(done: false, text: "dump with flow style (for short sequences)?")])

proc stateTable(): Tabella =
  type Row = tuple[what, now: string]
  let rows: seq[Row] = @[
    ("Code", "`src/yamly/parse.nim` (976 lines), `dump.nim` (295): about 1,270 lines, no dependencies beyond the standard library"),
    ("Tests", "4 files, 56 `test` blocks, ~190 checks; `nimble test` passes (checked here with Nim 2.2.4)"),
    ("CI", "GitHub Actions: Nim 1.6.x and stable × Linux and Windows, default and `--mm:orc`: green on `master`"),
    ("JS backend", "works (checked for this page with `nim js -d:nodejs`), but not in CI"),
    ("Release", "`version = \"0.1.0\"` in the nimble file, **no tag, no GitHub release, not in the Nimble package list**"),
    ("README", "starts with *⚠️ work in progress*; has usage, the dialect and the todo list"),
    ("Docs", "none besides the README: no API docs, no docs site"),
    ("Issues", "[#1](" & issue1 & ") (Sep 2023): rename to *yammy* and write a spec for a `.yam` dialect. Open")]
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "yamly on 21 Dec 2026", "at commit 0964dfd, the merge of PR #2"
    colsLabel {"what": "", "now": "State"}
    fmtMarkdown cols("now")

nbTable stateTable()

nbNote(nkNim, """
**The name: yammy.** Issue #1's argument: after the YAML document from hell, what this library
really is is *yaml without hell*, a dialect that deserves a spec of its own, and a name to go
with it. `yammy` is free on the Nimble package list (checked 21 Dec 2026). The rest of this page
says *yamly*, because that is the name of the code today.
""")

nbNote(nkIdea, """
So: the **library** is close to done; the **project** isn't (release, README, docs). The last
section proposes a definition of finished.
""")

# ====================================================================== one bite
nbText: """
## yamly in one bite

You hand `fromYaml` a string and a type; the type says what every value must be. `toYaml` goes
back. This block runs when the page is built, with yamly at the merge commit.
"""

nbCode:
  type
    Dependency = object
      name: string
      version: Option[string]
    Package = object
      name: string
      version: string
      tags: seq[string]
      dependencies: seq[Dependency]

  let pkg = """
name: yamly
version: 0.1.0      # a string field gets a string
tags: [yaml, nim]
dependencies:
  - name: nim
    version: ">= 1.6.0"
  - name: jsony
""".fromYaml(Package)

  echo pkg.dependencies[1].version.isNone
  echo pkg.toYaml

nbText: """
Hooks work as in jsony: `newHook` for defaults, `renameHook` for keys, `postHook` to fix up after
parsing, `skipHook` to leave a field out when dumping, or a whole `parseHook`/`dumpHook` of your own.
"""

nbCode:
  type Server = object
    host: string
    port: int

  proc newHook(s: var Server) =
    s.host = "localhost"
    s.port = 8080

  echo "port: 9000".fromYaml(Server)

# ====================================================================== try it
nbText: """
## Try it: a YAML checker in the page

yamly is plain Nim with no C dependencies, so `nim js` compiles it to JavaScript as it is. This
box is that: type YAML, pick the Nim type it must fit, and it is checked as you type, entirely
in your browser. The *Server config* sample starts broken on purpose: fix `eighty` and `no`.
"""

nbPlayground("A proof of concept: yamly at `0964dfd` compiled with `nim js` (the whole page's " &
  "script is about 360 KB, inlined). Valid YAML is shown back as `toYaml` writes it; an error gets " &
  "the bad line and a caret. Source: [playground.nim](" & srcDir & "/playground.nim).")

nbNote(nkIdea, """
This is what the docs could have on every page: each example editable, checked live by the real
parser. Two things would make it nicer inside yamly itself: errors as data (`line`, `column`,
`path` fields instead of text to parse back), and a small exported API for JavaScript
(`validate(yaml, schema) → {ok, errors}`), so the same checker could also run in an editor or a
form on any web page.
""")

nbText: """
### A form from a Nim type

And since the type is the schema, it can also be the **form**. Below, the form is generated at
compile time from the type `AppConfig` (with `fieldPairs`): an `enum` becomes a select, a `bool` a
checkbox, an `int` a number field, an `Option` a field that may stay empty, a nested object a
group, a `seq[string]` one line per entry. Edit either side: the form writes YAML with `toYaml`,
and YAML typed on the right is parsed with `fromYaml` and fills the form, or says what is wrong
(try `mode: prod`).
"""

nbCode:
  type
    Mode = enum development, staging, production
    LogLevel = enum debug, info, warning, error
    Database = object
      host: string
      port: int
      ssl: bool
    AppConfig = object
      name: string
      mode: Mode
      logLevel: LogLevel
      workers: int
      timeout: float
      maintenance: bool
      contact: Option[string]
      database: Database
      allowedHosts: seq[string]

nbFormEditor("The type above, as a form and as YAML, kept in sync both ways. Three small generic " &
  "procs walk the type: `render` (HTML), `fill` (object → form), `read` (form → object); " &
  "about 70 lines in [playground.nim](" & srcDir & "/playground.nim).")

block:
  let js = "/tmp/yamly-playground.js"
  let (output, code) = execCmdEx("nim js -d:release --hints:off -o:" & js & " " & (here / "playground.nim"))
  doAssert code == 0, output
  nbScript(readFile(js).replace("</script", "<\\/script"))

nbNote(nkIdea, """
A typed YAML editor: each field gets the right control and can't hold a wrong value, and the YAML
stays the file you commit. A real version would add lists of objects (add and remove rows), doc
comments as help text, and keep the user's comments in the YAML (which needs a round-trip mode).
""")


# ====================================================================== dialect
nbText: """
## Yaml without hell

YAML 1.1 guesses the type of every plain value: `NO` is false, `1.10` is the float 1.1, `22:22`
is 1342 (base 60), `~` is null. Ruud van Asseldonk collected the worst of it in
[*The yaml document from hell*](""" & hell & """). yamly doesn't guess at all: **the Nim type
decides**. A `string` field gets a string, whatever it looks like.
"""

nbCode:
  type Trip = object
    countries: seq[string]
    port: string
    python: string
    bool: bool

  echo """
countries: [GB, IE, FR, DE, NO]   # NO is not false
port: 22:22                       # not 1342
python: 3.10                      # not 3.1
bool: true
""".fromYaml(Trip)

nbText: """
And where a type *does* ask for a bool, only `true` and `false` count:
"""

nbCode:
  try:
    discard "bool: yes".fromYaml(Trip)
  except YamlError as e:
    echo e.msg

nbText: """
What the dialect leaves out on purpose, each refused with an error (not read as something else):

- anchors `&`, aliases `*` and merge keys `<<`
- tags `!` and `!!`, directives `%`
- complex keys `?`, and YAML's own set type
- tabs as whitespace, anywhere
- more than one document in a file

What it keeps: block **and** flow style (`[a, b]`, `{x: 1}`), all the string styles, comments,
an optional `---` and `...`.
"""

nbCode:
  try:
    discard "name: &x yamly\nversion: *x".fromYaml(Package)
  except YamlError as e:
    echo e.msg

nbNote(nkNim, """
The type *is* the schema. In Python, strictyaml needs a separate schema object to know that `42`
is an int; in Nim the object declaration already says so, checked by the compiler.
""")

# ====================================================================== strictyaml
nbText: """
## strictyaml, the Python cousin

[strictyaml](""" & strictyaml & """) (Colm O'Connor, Python) is the library that named the idea:
*a type-safe YAML parser that parses and validates a restricted subset of YAML*. Without a schema,
every value is a string, a list or a mapping; with one, values become ints, bools, dates. Its
[removed features](""" & strictRemoved & """) and the reason given for each:
"""

proc strictTable(): Tabella =
  type Row = tuple[feature, why, yamly: string]
  let rows: seq[Row] = @[
    ("Implicit typing", "`NO` → false (the Norway problem), `1.10` → 1.1", "✓ removed: the Nim type decides"),
    ("Explicit tags `!!int`, `!python/…`", "syntax typing belongs in the schema; object tags are a security hole", "✓ removed"),
    ("Anchors and references", "hard to read; *billion laughs* attacks", "✓ removed"),
    ("Flow style `{a: 1}`, `[a, b]`", "JSON inside YAML, hard to read, clashes with templates", "✗ **kept** (you planned it from the start)"),
    ("Duplicate keys", "which one wins? 200 lines apart, you edit the wrong one", "✗ **last one silently wins**"),
    ("Unknown keys (with a schema)", "a typo should be an error", "✗ **ignored** (the strict-mode todo)"),
    ("Missing keys (with a schema)", "required unless `Optional`", "≈ keeps the default value (`Option` for optional)"),
    ("Errors", "clear messages with a code snippet and line numbers", "≈ line and column only"),
    ("Round trip with comments", "load, change a value, write back keeping comments", "✗ not a goal (dump writes fresh YAML)")]
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "What strictyaml removes, and yamly", "✓ same choice · ≈ partly · ✗ different"
    colsLabel {"feature": "YAML feature", "why": "strictyaml's reason", "yamly": "yamly today"}
    fmtMarkdown cols("feature", "why", "yamly")

nbTable strictTable()

nbText: """
Two differences are choices you can keep: flow style is part of yamly's dialect, and missing keys
keeping their default is jsony's behaviour (and handy for config files). The two others are the
gaps worth closing: **duplicate keys** should be an error always, and **unknown keys** an error
in a strict mode. strictyaml itself is quiet now: its last commit on GitHub is from May 2023.
"""

nbNote(nkCareful, """
strictyaml also parses only strings, never files ("reduce the remit"), and says speed is not a
priority. yamly is the same on both counts, which is fine.
""")

# ====================================================================== the shelf
nbText: """
## Every YAML library in Nim

Found in the [Nimble package list](""" & packages & """) (every entry whose name, description or
tags mention YAML) and on GitHub (Nim repositories about YAML), on 21 Dec 2026.
Tools that *use* YAML (config generators, a Puppet ENC, a MIDI maker) are left out.
"""

nbRawHtml """<div class="legend"><span class="us">yamly</span><span class="full">full YAML 1.2</span><span class="subset">a declared subset</span><span class="wrap">binding to a native library</span><span class="other">related, not a YAML parser</span><span class="gone">dead or deprecated</span></div>"""

nbShelf(@[
  Jar(name: "yamly", by: "pietroppeter · 2023, finished Oct 2026", url: repo, tag: "us",
    what: "jsony-style typed subset. **No dependencies**, ~1.3k lines, Nim ≥ 1.6, C and JS."),
  Jar(name: "NimYAML (`yaml`)", by: "flyx · 207★ · active (last commit 1 Dec 2026)", url: nimyaml, tag: "full",
    what: "*The* YAML library: passes the whole YAML 1.2 test suite; events, DOM and native types; pragmas `{.sparse.}`, `{.defaultVal.}`, `{.ignore.}`. No dependencies, ~7.2k lines, Nim ≥ 2.0 (1.1.0 for Nim 1.6)."),
  Jar(name: "openparser/yaml", by: "George Lemon (openpeeps) · active", url: openparser, tag: "full",
    what: "YAML 1.2 with anchors and tags (1.1 booleans as an option) in a 20-format collection; jsony-style hooks; has `splitFrontmatter`. Needs nimsimd, nimcypher, dynasm; Nim ≥ 2.2.10."),
  Jar(name: "yurt", by: "nim-nation · one commit, 9 Dec 2026", url: yurt, tag: "subset",
    what: "**For Nimony.** A declared subset: anchors and merge keys in, 1.1 booleans and multi-line flow out; duplicate keys refused; errors as `Result` with line, column and key path. Built on `lattice`."),
  Jar(name: "yanyl", by: "tanelso2 · last push Nov 2024", url: yanyl, tag: "other",
    what: "A `deriveYaml` macro and a `YNode` tree, **on top of NimYAML** 2.0.0 (and fusion)."),
  Jar(name: "yamlscript-nim, yamlstar-nim", by: "the YAML org (Ingy döt Net) · Oct–Dec 2026", url: yamlscript, tag: "wrap",
    what: "Generated bindings (~200 lines each) to `libyamlscript` and `libyamlstar` shared libraries; install the native library first. Return `JsonNode`."),
  Jar(name: "nyml", by: "George Lemon (openpeeps)", url: nyml, tag: "gone",
    what: "\"A stupid simple YAML parser\" to JSON, then jsony. **Deprecated**: its README points to openparser."),
  Jar(name: "nim-appkit/yaml", by: "Christoph Herzog · 2015", url: appkit, tag: "gone",
    what: "Lexer-based parser into dynamic values, for Nim 0.12. Dead; once also called `yaml` on Nimble."),
  Jar(name: "ants", by: "elcritch · 2023", url: ants, tag: "other",
    what: "YAML-*looking* config files that are really Nim code, run by NimScript. No YAML parsing."),
  Jar(name: "nim-serialization", by: "Status (status-im)", url: statusSer, tag: "other",
    what: "Status's framework behind `json_serialization` and `toml_serialization`. **No YAML format.** Needs faststreams, stew; Nim ≥ 2.0.16.")])

nbNote(nkCareful, """
I ran yamly, NimYAML (2.3.0, `dca6ab7`) and openparser (`404440e`) myself, below. yurt needs the
Nimony compiler and the YAML-org bindings need native libraries, so those two are described from
their READMEs and code, not run. yurt's repository has an `AGENTS.md` and a single commit, so it
reads as generated code; I didn't check how well it works.
""")

nbText: """
### The same nine documents, three parsers

One Nim type (`name`, `version: string`, `port: int`, `debug: bool`, `countries: seq[string]`),
nine YAML documents, three libraries. "ok" lists only the fields that differ from a plain base
document. The scripts and raw outputs are in [`compare/`](""" & srcDir & """/compare).
"""

proc compareTable(): Tabella =
  let y = tsv("yamly.tsv")
  let n = tsv("nimyaml.tsv")
  let o = tsv("openparser.tsv")
  type Row = tuple[doc, yamly, nimyaml, openparser: string]
  let labels = @[
    ("norway", "`NO` and `1.10` into strings"),
    ("yes", "`debug: yes` into a bool"),
    ("unknown", "a misspelled key `nmae`"),
    ("missing", "`version` left out"),
    ("duplicate", "`name` twice"),
    ("anchor", "`&x` and `*x`"),
    ("indent", "`- y` one space too far"),
    ("badint", "`port: eighty`"),
    ("frontmatter", "Markdown with front matter")]
  proc cell(s: string): string =
    let mark = if s.startsWith("ok"): "🍬 " else: "🚫 "
    var t = s.replace("error: ", "")
    let at = t.find(" At line ")    # yamly's position: kept in the raw outputs, not here
    if at > 0: t = t[0 ..< at]
    if t.len > 70: t = t[0 ..< 67] & "…"
    mark & esc(t)
  var rows: seq[Row]
  for (id, label) in labels:
    rows.add (label, cell(y[id]), cell(n[id]), cell(o[id]))
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "Same type, same documents", "🍬 read · 🚫 refused (with the library's message, shortened; positions left out)"
    colsLabel {"doc": "Document", "yamly": "yamly", "nimyaml": "NimYAML", "openparser": "openparser"}
    fmtMarkdown cols("doc", "yamly", "nimyaml", "openparser")

nbTable compareTable()

nbText: """
What it shows:

- **All three solve Norway** once there is a type: none of them reads `NO` into a string field
  as false. The difference is in everything else.
- **NimYAML is the strictest**: unknown, missing and duplicate keys are all errors (each can be
  relaxed with a pragma). That's strictyaml's behaviour, on the full spec.
- **openparser is the most lenient**: `yes` becomes true, the anchor is resolved, and the
  over-indented `- y` simply **disappears** (`countries=@["x"]`), a silent data loss.
- **yamly sits in between**: strict on values (bools, anchors), lenient on keys (unknown ignored,
  missing defaulted, duplicate overwritten).
- On the indentation case yamly and NimYAML agree with the spec: `- y` indented further is a
  continuation of the plain scalar `x`, so the entry is `"x - y"`. Correct, and still a surprise
  for a human; a linter-style warning would be friendlier than either answer.
- **None of the three reads front matter** with its normal loader.
"""

nbNote(nkSour, """
The two cases where yamly differs from strictyaml (unknown and duplicate keys) are exactly the
two where a typo in a config file goes unnoticed. That's the strongest argument for a strict mode.
""")

nbText: """
### Is there still room for yamly?

Yes, and its place is clearer after this survey. Picking a YAML library in Nim today means:
"""

proc nicheTable(): Tabella =
  type Row = tuple[want, pick: string]
  let rows: seq[Row] = @[
    ("All of YAML 1.2, anchors and tags included", "NimYAML"),
    ("One library for twenty formats, SIMD speed", "openparser"),
    ("A YAML subset on Nimony", "yurt"),
    ("YAMLScript logic inside your YAML", "yamlscript-nim"),
    ("**A small, readable subset that maps onto your types, with no dependencies, on Nim 1.6 to 2.x and JS**", "**yamly**, the only one")]
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "Which jar to open"
    colsLabel {"want": "If you want…", "pick": "pick"}
    fmtMarkdown cols("want", "pick")

nbTable nicheTable()

nbText: """
Not supporting anchors is a feature here, as you said: a config file or front matter with `&` and
`*` is harder to read, and anchors are where YAML bombs come from. The pitch for a README could be
*"jsony for YAML: your types are the schema, and the YAML from hell is an error, not a surprise."*
"""

nbNote(nkNim, """
yurt shows someone wants a YAML subset on **Nimony**. yamly is small enough that one codebase can
serve both compilers: see [yammy on Nimony](#yammy-on-nimony) below.
""")

# ====================================================================== nimony
nbText: """
## yammy on Nimony

Does yamly compile with [Nimony](https://github.com/nim-lang/nimony), the compiler that becomes
Nim 3? **Not as it was**: on Nimony `ba5b376` (21 Dec 2026) the merge commit stops at 127 errors.
**But from the same code, yes**: [PR #3](""" & repo & """/pull/3) is a proof of concept where
`parse.nim` and `dump.nim` import one compatibility module, `nimony.nim`, under
`when defined(nimony)`, and a shared test file gives the same output on both compilers.
"""

nbRawHtml """<pre><code class="language-nim"># top of parse.nim
when defined(nimony):
  # Nimony: the compatibility layer, and every proc may raise (see nimony.nim)
  import std / [options, typetraits, assertions, unicode]
  import nimony
  {.feature: "v2".}   # Nim 2 compatibility: untyped generics and templates, and more
  {.push raises.}
else:
  import std / [strutils, options, typetraits, tables, sets, json, macros]
  from std / unicode import Rune, toUTF8</code></pre>"""

proc nimonyTable(): Tabella =
  type Row = tuple[what, how: string]
  let rows: seq[Row] = @[
    ("**Generics checked before use**", "Nimony type-checks a generic body once, so `y.parseHook(x)` with `x: T` found no overload. `{.feature: \"v2\".}` restores Nim 2's late checking for the module (the [porting guide](https://github.com/nim-lang/nimony/blob/master/doc/porting.md) lists it)"),
    ("**Errors are codes**", "no `object of ValueError`: the message goes into the context (`y.err`) and `ValueError` (an `ErrorCode`) is raised. New `fromYaml(s, T, err)` returns the message, on both compilers"),
    ("**Every raise is declared**", "`{.push raises.}` over the module, on Nimony only"),
    ("**Missing in std**", "`parseEnum`, `parseFloat(string)`, `nimIdentNormalize`: 30 lines in `nimony.nim`"),
    ("**Stricter definitions**", "`result`, `var s: string`, `var e: T` must be initialised: `result = \"\"`, `default(T)`. Fine on Nim too"),
    ("**Small things**", "`s[^1]` on a `let` string, `classify` for NaN/Inf, `openarray` spelling, bare `except` (a two-line `attempt`/`do` template picks the right one)"),
    ("**A when-else inside a generic**", "the Nim-only branch (object variants) still reached a Nimony validator: the object hook is now two procs under one top-level `when`")]
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "What it took", "the diff: parse.nim and dump.nim reshuffled, +42 lines of nimony.nim, +145 of tests"
    colsLabel {"what": "", "how": "How"}
    fmtMarkdown cols("what", "how")

nbTable nimonyTable()

nbChecklist("On Nimony today (PR #3)", @[
  Todo(done: true, text: "integers (hex, octal, binary, ranges), floats (`.inf`, `.nan`), bool, enum, char"),
  Todo(done: true, text: "strings in every style, and the document from hell stays strings"),
  Todo(done: true, text: "objects, nested; seq, array, set, `Option`, `ref`; flow style; unknown keys skipped"),
  Todo(done: true, text: "the same error messages, with line and column"),
  Todo(done: true, text: "`toYaml` for all of the above, and the round trip"),
  Todo(done: false, text: "JsonNode (Nimony's `std/json` is a read-only NIF view, no `newJString`)"),
  Todo(done: false, text: "tables, hash sets, tuples (`isNamedTuple`, `tupleLen`)"),
  Todo(done: false, text: "object variants (macros that read types: `getTypeInst`), `distinct` (`distinctBase` in a generic)"),
  Todo(done: false, text: "hooks: `newHook`, `renameHook`, `postHook`, `skipHook` (they rely on `compiles`)")])

nbFold("The compatibility module, `nimony.nim`", "```nim\n" & readData("nimony/nimony.nim").strip & "\n```")

nbText: """
`tests/tboth.nim` (about 50 checks, plain asserts since Nimony has no `unittest`) printed the same
on Nim 2.2.4 (C and JS) and on Nimony:
"""

nbRawHtml "<pre class=\"out\">" & esc(readData("nimony/tboth_nimony.txt").strip) & "</pre>"

nbNote(nkIdea, """
Your idea holds: most of the compatibility belongs **in Nimony** (or a shared `compat` package),
not in each library. Everything in `nimony.nim` is a Nim 2 std proc that Nimony's std could just
have, and the Nim-only list is mostly Nimony's std catching up (JsonNode, tables, typetraits).
Two things are real design choices for yammy: errors as messages in the context (which also fits
the "errors as data" item above), and object variants without type-reading macros.
""")

nbNote(nkCareful, """
A POC, pinned to one Nimony commit, which moves fast. PR #3 adds a CI job that builds Nimony at
that commit and runs `tboth`, so it shows when a bump breaks something.
""")

# ====================================================================== front matter
nbText: """
## Front matter

Front matter is the YAML block at the top of a Markdown file, between two `---` lines (Jekyll,
Hugo, Obsidian, nimibook could use it too). yamly can't read it today: the second `---` looks like
the start of a second document.
"""

const post = """---
title: Candy YAML
date: 2026-12-21
tags: [nim, yaml]
draft: false
---
# Candy YAML

The body of the post, in Markdown.
"""

nbCode:
  type Post = object
    title: string
    date: string
    tags: seq[string]
    draft: bool

  try:
    discard post.fromYaml(Post)
  except YamlError as e:
    echo e.msg

nbText: """
The fix is small. Find the closing `---` (or `...`) line, and hand yamly everything before it.
Keeping the opening `---` (which yamly accepts) means error line numbers still match the file:
"""

nbCode:
  proc splitFrontMatter(text: string): tuple[yaml, body: string] =
    ## `---` on the first line, closed by a line that is `---` or `...`.
    ## No front matter: ("", text).
    if not (text.startsWith("---\n") or text.startsWith("---\r\n")):
      return ("", text)
    var i = text.find('\n') + 1
    while i < text.len:
      var e = text.find('\n', i)
      if e < 0: e = text.len
      if text[i ..< e].strip(leading = false) in ["---", "..."]:
        return (text[0 ..< i], text[min(e + 1, text.len) .. ^1])
      i = e + 1
    raise newException(YamlError, "Front matter opened with --- is never closed.")

  proc fromFrontMatter[T](text: string, x: typedesc[T]): tuple[meta: T, body: string] =
    let (yaml, body) = splitFrontMatter(text)
    (yaml.fromYaml(T), body)

  let (meta, body) = post.fromFrontMatter(Post)
  echo meta
  echo body.splitLines[0]

nbNote(nkIdea, """
This could ship as `yamly/frontmatter` (or in `yamly` itself) with tests: no front matter,
`\r\n` line ends, `...` as closer, an unclosed block, an empty block, a `---` inside a block
scalar (which must not close it: the sketch above would get that wrong). openparser's
`splitFrontmatter` is the same idea, and also tolerates a BOM.
""")

# ====================================================================== errors
nbText: """
## Error messages

Every error today is a `YamlError` whose message ends with *At line L, column C (offset: O)*.
That already beats openparser's typed loader (no position at all) and matches NimYAML (which keeps
the position in fields of the exception). Three sample errors, from each library:
"""

nbFold("The raw messages", """
```text
yamly
""" & readData("err_yamly.txt").strip & """

NimYAML (msg, then the mark and the line from the exception)
""" & readData("err_nimyaml.txt").strip & """

openparser
""" & readData("err_openparser.txt").strip & """
```
The documents: `name: a` / `port: eighty` (an int field), then `name: a` / `  port: [1, 2`
(a stray indented key with an unclosed flow sequence).
""")

nbText: """
What could be better in yamly's:

- **No snippet, no caret.** You have to count to column 12 yourself.
- **The column is 0-based and points *after* the value** (`port: eighty` reports column 12, where
  the line ends). Editors count from 1, at the start of the bad token.
- **No field path.** In a long file *Invalid integer: eighty* doesn't say it was
  `servers[2].port`. The parser knows: it is inside the `parseHook` of that field.
- **Positions only in the text.** `YamlError` has no `line`, `column` fields, so a tool (an editor,
  a test) has to parse the message back.
- **Duplicate keys** give no error at all.

Here is a sketch of the first two, written outside yamly. It has to read the offset back out of
the message, which is the fourth point:
"""

nbCode:
  proc pretty(e: ref YamlError, src: string): string =
    let at = e.msg.rfind("(offset: ")
    let offset = parseInt(e.msg[at + 9 ..< e.msg.len - 1])
    let what = e.msg[0 ..< e.msg.find(" At line ")]
    # the bad token: back from the offset over non-blanks
    var stop = min(offset, src.len)
    while stop > 0 and src[stop - 1] in {'\n', ' '}: dec stop
    var start = stop
    while start > 0 and src[start - 1] notin {' ', '\n', ':'}: dec start
    let lineStart = if start == 0: 0 else: src.rfind('\n', last = start - 1) + 1
    var lineEnd = src.find('\n', start)
    if lineEnd < 0: lineEnd = src.len
    let lineNo = src[0 ..< lineStart].count('\n') + 1
    let col = start - lineStart + 1
    let gutter = repeat(' ', len($lineNo))
    result = &"error: {what}\n{gutter} --> line {lineNo}, column {col}\n{gutter} |\n"
    result.add &"{lineNo} | {src[lineStart ..< lineEnd]}\n"
    result.add &"{gutter} | {repeat(' ', col - 1)}{repeat('^', max(stop - start, 1))}"

  let conf = "name: yamly\nport: eighty\ndebug: false\n"
  try:
    discard conf.fromYaml(Server)
  except YamlError as e:
    echo pretty(e, conf)

nbText: """
Inside yamly this would be cleaner: `YamlError` gets `line`, `column`, `offset` and `path` fields
(yurt does exactly this), `error` fills them, and `msg` is formatted like the above. The path
needs a small stack in `YamlParseContext`: push the key in `parseFieldsImpl` and the index in
`parseSeqImpl`, pop after. Something like
*error: expected an int for `port`, found `eighty`*.
"""

# ====================================================================== round trip
nbText: """
## Round trip with comments, through NIF

`fromYaml` then `toYaml` keeps your data and loses everything else: comments, blank lines, how
each string was quoted, the order of keys the type doesn't know. That's right for the typed API,
which should stay as simple as jsony's. For a config file a person edits, or the form editor above
writing back into a file with comments, you want a **second, separate API** that keeps all of it.

The idea: parse the YAML into a lossless tree first, and make that tree **NIF**, Nimony's
intermediate format. NIF is plain text, has line information built into every node
(`@column,line` suffixes), and takes any tag, so comments, quoting styles and blank lines can be
nodes of their own. The typed API reads from the tree; the round-trip API patches the tree and
prints it back.
"""

nbYaml("server.yaml, with comments", """host: 0.0.0.0
port: 80      # try 8080 locally

# who may connect
allowed:
  - NO        # Norway, not false
  - SE
""")

nbText: """
Hand-written, to show the shape (no code produces this yet), the same file as NIF could be:
"""

nbRawHtml """<pre><code class="language-text">(.nif27)
(.dialect "yammy")
(map
 (kv (key "host") (plain "0.0.0.0"))
 (kv@,1 (key "port") (plain "80") (comment "try 8080 locally"))
 (blank@,2)
 (comment@,3 "who may connect")
 (kv@,4 (key "allowed")
  (seq@2,1
   (item (plain "NO") (comment "Norway, not false"))
   (item@,1 (plain "SE")))))</code></pre>"""

nbText: """
And the API, in a module of its own so the plain parser stays small:
"""

nbRawHtml """<pre><code class="language-nim">import yammy/roundtrip

var doc = loadDoc(readFile("server.yaml"))   # the lossless tree (NIF inside)
var cfg = doc.to(Server)                     # typed view, same rules as fromYaml
cfg.port = 8080
doc.update(cfg)                              # patches only the scalars that changed
writeFile("server.yaml", doc.toYaml)         # comments, blanks, quoting kept
writeFile("server.nif", doc.toNif)           # or hand the tree to other tools</code></pre>"""

nbNote(nkNim, """
Why NIF and not a private tree type: it is already a stable text format with line info and
tooling in the Nimony world (the faretto and nimib-on-nimony pages read it), so tools in any
language can consume a `.nif` of a config; errors get exact positions for free; and the same tree
is a natural place for a future front matter or `.yam` spec to live. Python's ruamel.yaml (and
strictyaml, built on it) do round trips the classic way, with comment-carrying maps and lists.
""")

nbNote(nkCareful, """
This is the biggest item on the list: a second parser path (concrete syntax, not values), patching
rules (a new key goes where? a deleted one takes its comment with it?), and tests that a file
comes back byte for byte when nothing changed. Worth a POC on its own before deciding.
""")

# ====================================================================== finished
nbText: """
## What "finished" could mean

A proposal, in three jars. The first is a **0.1.0 release** that is honest about what yamly is;
the second makes it pleasant; the third is optional.
"""

nbChecklist("Jar 1: release 0.1.0", @[
  Todo(done: true, text: "the dialect parses and dumps every type in the README (PR #2)"),
  Todo(done: true, text: "CI on Nim 1.6 and stable, Linux and Windows"),
  Todo(done: false, text: "**strictness that can't be argued with:** duplicate keys are an error, always"),
  Todo(done: false, text: "**front matter:** `fromFrontMatter` (and `splitFrontMatter`), with tests"),
  Todo(done: false, text: "**the dialect written down** as a short spec (issue #1's argument: *yaml without hell* deserves a name and a definition), from the README's dialect section"),
  Todo(done: false, text: "**rename to yammy** ([issue #1](" & issue1 & ")): the repository (GitHub redirects the old URL), the nimble file and `src/yamly` modules, the README; the first release under the new name"),
  Todo(done: false, text: "README: drop *work in progress*, a one-line pitch, the comparison with NimYAML, openparser and strictyaml"),
  Todo(done: false, text: "tag `v0.1.0`, GitHub release, add to the Nimble package list")])

nbChecklist("Jar 2: sweeter", @[
  Todo(done: false, text: "**strict mode**: unknown keys are an error (a flag or a `{.strict.}` style switch; the default stays jsony-lenient?)"),
  Todo(done: false, text: "**errors**: `line`/`column`/`path` fields, 1-based column at the token, snippet and caret"),
  Todo(done: false, text: "**docs site**: a nimib (or nimibook) page per topic: tour, the dialect, hooks, front matter, errors, vs other libraries; API docs with `nim doc`"),
  Todo(done: false, text: "**JavaScript**: the live checker of this page in the docs, every example editable; JS backend in CI; errors as data and a small exported `validate` API for web pages and editors")])

nbChecklist("Jar 3: maybe never", @[
  Todo(done: false, text: "multiple documents (`fromYamlDocs`)"),
  Todo(done: false, text: "dump short sequences in flow style"),
  Todo(done: false, text: "a file extension `.yam` for files in the dialect (the other half of issue #1)"),
  Todo(done: false, text: "**Nimony**: the POC of PR #3 (same code, one compatibility module) merged, then the Nim-only features one by one"),
  Todo(done: false, text: "**round trip with comments**: `yammy/roundtrip` over a lossless YAML ↔ NIF tree (a POC first)")])

nbNote(nkIdea, """
Jar 1 is a day or two of work, mostly README and tests. If you want, the next thread can open one
PR per item on the yamly repository, starting with duplicate keys and front matter.
""")

# ====================================================================== sources
nbText: """
## Sources

- yamly: [repository](""" & repo & """), [PR #2](""" & pr2 & """), [issue #1](""" & issue1 & """),
  at `0964dfd`; tests run with Nim 2.2.4 (C) and `nim js -d:nodejs`.
- strictyaml: [docs](""" & strictyaml & """), [features removed](""" & strictRemoved & """),
  [repository](""" & strictGh & """).
- Ruud van Asseldonk, [*The yaml document from hell*](""" & hell & """), 2023.
- Libraries: [NimYAML](""" & nimyaml & """), [openparser](""" & openparser & """),
  [nyml](""" & nyml & """), [yurt](""" & yurt & """), [yanyl](""" & yanyl & """),
  [yamlscript-nim](""" & yamlscript & """), [yamlstar-nim](""" & yamlstar & """),
  [nim-appkit/yaml](""" & appkit & """), [ants](""" & ants & """),
  [nim-serialization](""" & statusSer & """); [Nimble packages](""" & packages & """) and GitHub
  search, 21 Dec 2026.
- An earlier look at openparser (for nimib): [marvdown and openparser](""" & marvdown & """).
- This page's code and the comparison scripts: [yamly/src](""" & srcDir & """).
"""

nbSave
addToc(nb.doc.filename)
block:   # the artifact's search description, right after <title>
  let f = nb.doc.filename
  let meta = "<meta name=\"claude:search\" content=\"Where Pietro's yamly YAML library for Nim stands in December 2026: what is done and what is left, the yaml-without-hell dialect, strictyaml compared, every YAML library in the Nim ecosystem on a candy shelf, nine documents read by yamly, NimYAML and openparser, sketches for front matter and better error messages, and a definition of finished.\">"
  var h = readFile(f)
  let i = h.find("</title>")
  if i >= 0 and "<meta name=\"claude:search\"" notin h: h.insert(meta, i + 8)
  writeFile(f, h)
