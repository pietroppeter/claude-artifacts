## Counts the lines of a Lean 4 checkout by part, into data/census.json (committed: the page
## reads it, so building the page does not need the 300 MB checkout).
##   git clone --depth 1 https://github.com/leanprover/lean4 && nim r tools/census.nim lean4
import std/[os, json, strutils, osproc, sequtils]

let root = paramStr(1) / "src"

proc lines(dir: string, exts: openArray[string], skip: openArray[string] = []): int =
  if fileExists(root / dir):
    return readFile(root / dir).countLines
  for f in walkDirRec(root / dir):
    if f.splitFile.ext notin exts: continue
    if skip.anyIt(f.startsWith(root / it)): continue
    result += readFile(f).countLines

let lean = [".lean"]
let cpp = [".cpp", ".h", ".c"]
let parts = [
  # (part, what it is, language, lines)
  ("Init", "the prelude and core library: Nat, List, Eq, do-notation, tactics' syntax", "Lean", lines("Init", lean)),
  ("Std", "data structures and the standard library", "Lean", lines("Std", lean)),
  ("Lean/Parser", "the parser: text to syntax trees", "Lean", lines("Lean/Parser", lean)),
  ("Lean/Elab (without tactics)", "the elaborator: syntax to fully explicit terms", "Lean", lines("Lean/Elab", lean, ["Lean/Elab/Tactic"])),
  ("Lean/Meta (without tactics)", "metavariables, unification, whnf, type classes", "Lean", lines("Lean/Meta", lean, ["Lean/Meta/Tactic"])),
  ("Lean/Elab/Tactic + Lean/Meta/Tactic", "the tactics: intro, apply, simp, omega, grind, bv_decide...", "Lean", lines("Lean/Elab/Tactic", lean) + lines("Lean/Meta/Tactic", lean)),
  ("Lean/Compiler", "the compiler: LCNF, IR, and the C emitter", "Lean", lines("Lean/Compiler", lean)),
  ("Lean/Server", "the language server (what the editor talks to)", "Lean", lines("Lean/Server", lean)),
  ("Lean (the rest)", "environment, pretty printer, linters, docs, ...", "Lean", lines("Lean", lean, ["Lean/Parser", "Lean/Elab", "Lean/Meta", "Lean/Compiler", "Lean/Server"])),
  ("lake", "the build system and package manager", "Lean", lines("lake", lean)),
  ("kernel", "the kernel: type checker, inductive types, quotients", "C++", lines("kernel", cpp)),
  ("runtime + include", "objects, reference counting, Nat/String/Array primitives, IO, tasks", "C/C++", lines("runtime", cpp) + lines("include", cpp)),
  ("library", "glue: the IR interpreter, module loading, the C side of the environment", "C++", lines("library", cpp)),
  ("util, shell, initialize", "small C++ utilities and the executable's entry point", "C++", lines("util", cpp) + lines("shell", cpp) + lines("initialize", cpp)),
]
let commit = execProcess("git", args = ["-C", paramStr(1), "log", "-1", "--format=%H %cs"], options = {poUsePath}).strip.split(" ")
var arr = newJArray()
for (p, what, lang, n) in parts: arr.add %*{"part": p, "what": what, "lang": lang, "lines": n}
writeFile(currentSourcePath().parentDir.parentDir / "data" / "census.json",
  pretty(%*{"repo": "leanprover/lean4", "commit": commit[0], "date": commit[1], "parts": arr}))
