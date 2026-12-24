## Who copied my string? A forum question (list every implicit string copy in a project,
## https://forum.nim-lang.org/t/14351) answered with a ~15-line local patch to Nim 2.2.4 that adds
## an opt-in `StringCopy` hint, and Polly the parrot as the example.
## Build: sh deps.sh && nim r -d:nimibQuiet index.nim (from this folder; writes ../index.html).
## data/ is written by `sh build.sh <nim-2.2.4 source> && sh run.sh <same folder>`.
import std/[os, strutils, strformat]
import nimib
import lib/[style, blocks, toc]
import review          # tabelline's review mode, from claude-artifacts shared/review (unchanged copy)

nbInit
nb.doc.filename = currentSourcePath().parentDir.parentDir / "index.html"
nb.title = "Who copied my string?"
nb.useExplainerStyle
nbReview(tversion = 1, tpage = "string-copy-hint", tsource = "string-copy-hint/src/index.nim")

const
  forum = "https://forum.nim-lang.org/t/14351"
  srcDir = "https://github.com/pietroppeter/claude-artifacts/tree/main/string-copy-hint/src"
  injectSrc = "https://github.com/nim-lang/Nim/blob/v2.2.4/compiler/injectdestructors.nim"
  destructors = "https://nim-lang.org/docs/destructors.html"

let
  loud = readFile("parrot/parrot.nim")
  quiet = readFile("parrot/parrot_quiet.nim")
  loudHints = readFile("data/parrot.hints.txt")
  quietHints = readFile("data/parrot_quiet.hints.txt")
  nimVersion = readFile("data/nim_version.txt").strip
  nLoud = loudHints.strip.splitLines.len

nbText: """# Who copied my <span class="mark">string</span>?"""

nbPrompt("Pietro", "24 Dec 2026", &"""Can this be done with a compiler patch (without needing to add anything upstream? Try and make a small and playful example {forum}""")

nbTldr: &"""
- The forum asks for **one list, for a whole project, of every place a string is copied or made from a `cstring`**.
  `--expandArc` shows it, but one proc at a time.
- **Yes, a local patch does it**: about 15 lines in two compiler files add a hint, `StringCopy`, that is off unless you
  ask for it with `--hint:StringCopy:on`. Nothing upstream, no new switch.
- It hooks the ARC/ORC pass right where it **inserts** a copy, after move analysis, so copies that became moves don't show.
- Polly the parrot gets **{nLoud} squawks**; a rewrite that does the same thing gets **zero**.
"""

nbTocHere

nbText: &"""
## The question

On the [Nim forum]({forum}), zack works a lot with `cstring` and C bindings and wants to find where the code
allocates or copies strings, to cut them down. `--expandArc:procName` prints a proc after the destructor pass, with every
`=copy` spelled out, but only for one proc at a time. Is there a way to get every file and line for a whole project,
or would a compiler switch for it be welcome?

Araq's answer: compile with `--strings:sso`, which solves it differently. With small-string optimisation, short strings
live inline, so copying them costs no allocation. That makes copies cheaper; it doesn't tell you where they are.
(`--strings:sso` is in Nim devel, not in {nimVersion.replace("Nim Compiler Version ", "Nim ")}.)

Here we try the other road: keep the compiler you have, patch it locally, and make it **tell** you.
"""

nbText: &"""
## Where the copies are decided

With ARC and ORC, the compiler pass that decides copies is [`injectdestructors.nim`]({injectSrc}). For every assignment,
every argument passed to a `sink` parameter, every `result =`, it asks: is this the last read of the source? If yes it
**moves** (no allocation); if not it calls the type's `=copy` (or `=dup`, to pass a borrowed value to a `sink`
parameter). The [destructors document]({destructors}) has the rules.

So that pass already knows, for each site, whether a copy happens. `--expandArc` prints its output; we only need it to
say a word each time it picks a copy. Three places, all in that one file:

- `genCopy`: the one proc every assignment copy goes through.
- the `=dup` branch, for a borrowed string passed to a `sink` parameter (`seq.add` takes a `sink`).
- every call to the `CStrToStr` magic, which is what `$` on a `cstring` is.

The message itself is a new hint kind in `lineinfos.nim`, left out of every verbosity level so it is silent by default.
Hints already know how to be turned on per kind, and they are only shown for your own package, not for the standard
library or nimble dependencies: that is the "project-wide" part, for free.
"""

nbText: """
## The patch
"""
nbFile("stringcopy.patch (against Nim 2.2.4)", "diff", readFile("stringcopy.patch"))

nbText: &"""
That is the whole thing. Building the patched compiler takes about a minute and a quarter on four cores:
"""
nbFile("build.sh", "sh", readFile("build.sh"))

nbText: &"""
## Polly squawks

Polly is a parrot: she repeats everything she hears. Every repetition might be a hidden string copy. Here is Polly
written the easy way, with the patched compiler's hints shown under the lines they point at (they are the real output,
in `data/parrot.hints.txt`, written by `run.sh`):
"""
nbParrot("parrot.nim", loud, loudHints)

nbText: """
Four squawks, all real:

1. `$getenv("SNACK")`: C gave us a `cstring`, and `$` allocates a fresh Nim string from it.
2. `var shout = phrase`: `phrase` is printed again afterwards, so it can't be moved; it is copied.
3. `p.words.add word`: `add` takes a `sink` parameter, but `hear` only borrowed `word`, so the seq needs its own `=dup`.
4. `result = p.words[p.words.high]`: `squawk` returns a `string`, read out of a parrot it only borrowed.

And one non-squawk worth noticing: `"pretty " & snack` builds a new string, but that is an allocation you asked for, not
a copy, so the hint keeps quiet.
"""
nbTerm("SNACK=cracker ./parrot", "$ SNACK=cracker ./parrot\n" & readFile("data/parrot.out.txt"))

nbText: """
## Polly, quietly

Same tricks, same words, zero copies:
"""
nbParrot("parrot_quiet.nim", quiet, quietHints)
nbText: """
- `hear` takes `word: sink string`: the caller hands the word over, and on its last use it is moved, not copied.
- `squawk` returns `lent string`: a borrow of the string inside the parrot, not a new one.
- the `cstring` is appended straight into a string we own (`phrase.add getenv("SNACK")`), so there is no throwaway `$`.
- `shout` is built with `&` (a new string we want anyway), and `phrase` is printed **before** Polly hears it, so the
  hand-over is its last use.
"""
nbTerm("SNACK=cracker ./parrot_quiet", "$ SNACK=cracker ./parrot_quiet\n" & readFile("data/parrot_quiet.out.txt"))

nbText: &"""
## Try it yourself

Everything is in [`string-copy-hint/src`]({srcDir}): the patch, `build.sh`, the two parrots and `run.sh`, which
writes the hints and the outputs this page shows.
"""
nbTerm("on your project", """
$ sh build.sh ~/src/nim-2.2.4
$ ~/src/nim-2.2.4/bin/nim_patched c --hint:StringCopy:on myproject.nim
""")

nbText: """
## Rough edges, and what next
"""
nbNote(nkCareful, """
**`--hints:off` wins.** If you, or a `config.nims` in any parent folder, turn hints off, `--hint:StringCopy:on` on the
command line does not bring this one back. `run.sh` passes `--skipParentCfg` for exactly that reason: this page's own
`config.nims` sits one folder up from the parrots and silenced them on the first try.
""")
nbNote(nkCareful, """
**Templates point into the standard library.** A copy made inside a template's body (`s[^1]` is one) is reported at the
template's line, for example in `system/indices.nim`, not at yours. Polly says `p.words[p.words.high]` to keep the
example honest.
""")
nbNote(nkAside, """
**Only `string`.** The same three hooks could report any type with a non-trivial `=copy` (a `seq`, an object holding
strings) by changing one `kind == tyString` test. And because it is an ordinary hint, it could go upstream as is, if
anyone wanted it there: it doesn't need a new switch.
""")

nbSave
addToc(nb.doc.filename)
