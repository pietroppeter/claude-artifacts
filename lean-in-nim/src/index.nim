## Lean, from the inside, and what a port to Nim would take: where the kernel, the elaborator
## and the tactics sit, how much of Lean is C++ (not much), the Lean Kernel Arena, and two
## working pieces in Nim: magro, a small kernel that reads Lean's export format, and a toy
## front end (parser, elaborator, tactics) whose proofs magro checks, also in the browser.
## Build: sh deps.sh && nim r -d:release index.nim   (from this folder; writes ../index.html)
import std/[os, json, strutils, strformat, sequtils, algorithm, tables, osproc]
import nimib
import tabelline, tabelline/nimib
import lib/[blocks, toc]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)
import magro/[expr, env, check, decls, writer, pp]
import tactics

let here = currentSourcePath().parentDir
let deps = getEnv("MAGRO_DEPS", here / "deps")
let arena = deps / "lean-kernel-arena"
let census = parseFile(here / "data" / "census.json")

nbInit
nb.doc.filename = here.parentDir / "index.html"
nb.title = "Lean, from the inside (and in Nim)"
nb.useProofStyle
nbReview(tpage = "lean-in-nim", tsource = "lean-in-nim/src/index.nim")

const
  repo = "https://github.com/leanprover/lean4"
  arenaRepo = "https://github.com/leanprover/lean-kernel-arena"
  exportRepo = "https://github.com/leanprover/lean4export"
  gleamInNim = "https://github.com/pietroppeter/gleam-in-nim"
  srcDir = "https://github.com/pietroppeter/claude-artifacts/tree/main/lean-in-nim/src"
  lean4lean = "https://arxiv.org/abs/2403.14064"
  mpBook = "https://leanprover-community.github.io/lean4-metaprogramming-book/"
  typeChecking = "https://ammkrn.github.io/type_checking_in_lean4/"
  carneiroThesis = "https://github.com/digama0/lean-type-theory/releases"
  conLeche = "https://github.com/leanprover/con-leche"
  conRon = "https://github.com/leanprover/con-ron"
  conAgua = "https://github.com/leanprover/con-agua"

let commit = census["commit"].getStr
let leanAt = &"{repo}/blob/{commit}"

nbText: """
# Lean, from the inside <em>(and in Nim)</em>
"""

nbLede: """
What would it take to port the Lean theorem prover to Nim? Asking that question properly is a
good way to learn how Lean works: where the "proof solver" lives, what is checked by whom, and
which parts you would have to trust. This page answers it with numbers from Lean's repository
and with two small working pieces in Nim, a **kernel** and a **toy front end with tactics**,
that you can run below.
"""

nbPrompt("Pietro", "4 Dec 2026", """
Let’s also explore in a single explainer what it would take to port lean to Nim. I know Lean is
in C++ which makes a port very practical (you can start by bindings and replace piece by piece).
The goal would anyway to learn more about Lean. For example I do not have a clear idea how the
proof solver is part of the language. The setup will be similar to something like my
gleam-in-Nim project
""")

var leanLines, cppLines, kernelLines: int
for p in census["parts"]:
  if p["lang"].getStr == "Lean": leanLines += p["lines"].getInt
  else: cppLines += p["lines"].getInt
  if p["part"].getStr == "kernel": kernelLines = p["lines"].getInt
let leanShare = 100 * leanLines div (leanLines + cppLines)
proc k(n: int): string = (if n >= 10_000: $(n div 1000) & "k" else: formatFloat(n / 1000, ffDecimal, 1) & "k")

var checkers: seq[tuple[name, lang, url: string]]
for f in walkFiles(arena / "checkers" / "*.yaml"):
  var lang, url: string
  for line in readFile(f).splitLines:
    if line.startsWith("language:"): lang = line[9 .. ^1].strip
    if line.startsWith("url:"): url = line[4 .. ^1].strip
  checkers.add (f.splitFile.name, lang, url)
checkers.sort(proc (a, b: auto): int = cmp(a.name, b.name))
let langs = checkers.mapIt(it.lang).deduplicate

nbTldr(&"""
- **Lean 4 is not a C++ program.** At Lean's main branch ({census["date"].getStr}) it is about
  {k(leanLines)} lines of Lean and {k(cppLines)} of C/C++: {leanShare}% Lean. The C++ is the
  **kernel** ({k(kernelLines)} lines) and the **runtime**. The parser, the elaborator, every tactic and the
  compiler are written in Lean and compiled to C.
- **The proof solver is not part of the trusted language.** Tactics are ordinary Lean programs
  that build a proof *term*. Only the kernel decides whether a term proves its statement, and
  it knows nothing about tactics.
- **"Bindings, then replace piece by piece" works for the C++ part only**, and Nim is well
  placed for it: Nim compiles to C, Lean compiles to C, both count references. The hand-written
  {k(leanLines)} lines of Lean are another matter: you would translate Lean's *compiler output*, not port
  it by hand.
- **The natural first step is a kernel**, and it is a well trodden one: the
  [Lean Kernel Arena]({arenaRepo}) tests {checkers.len} independent checkers in {langs.len}
  languages (COBOL, Fortran and TeX among them). None in Nim. This page builds a small one,
  **magro** (Italian for *lean*): it reads Lean's export format and gets all 28 of the Arena's
  hand-made test files right, declining 2 it does not support.
- **Why so many kernels?** Independent checking: a proof accepted by kernels written by different
  people, in different languages, cannot be the victim of one kernel's bug. The newest,
  [con-leche]({conLeche}), is written in Lean with a proof that it never accepts `False`.
- New to type theory? The first chapter is a primer, with magro answering its questions.
""")

nbTocHere

# ====================================================================== primer
nbText: "## Type theory, a primer"
nbSub("Just enough to read the rest of this page, with magro answering the questions")

nbText: """
Lean's logic is a **type theory**, a variant of the *Calculus of Inductive Constructions*
(the family Rocq, formerly Coq, belongs to). Six ideas cover almost everything a kernel does.

**1. Everything has a type, and the kernel's one question is "does `t` have type `T`?"** It
is written `Γ ⊢ t : T`: in the context `Γ` (the variables in scope, with their types), `t`
has type `T`. The `⊢` (*turnstile*) is the symbol at the start of every chapter here. Types
are terms too, so they have types of their own.

**2. Functions, and the dependent function type.** `fun (x : A) => b` is a function; its type
is `∀ (x : A), B`, where `B` may mention `x`. That is a *dependent* type: the type of the
result depends on the value of the argument. `A → B` is the special case where `B` does not
mention `x`. Nim's generics are a weak relative: `proc id[T](x: T): T` has a type parameter,
but in Lean `T` is an ordinary argument, `fun (T : Type) (x : T) => x`.

**3. Propositions are types, proofs are terms** (the *Curry–Howard correspondence*). A
proposition `p` is a type; a proof of `p` is any term of type `p`. Then logic is programming:
"""

let curryHoward = tabella(@[
  (logic: "`p → q` (implies)", ty: "function type", proof: "a function turning a proof of `p` into one of `q`"),
  (logic: "`p ∧ q` (and)", ty: "pair (a struct)", proof: "a proof of `p` together with a proof of `q`"),
  (logic: "`p ∨ q` (or)", ty: "tagged union (an object variant)", proof: "a proof of `p` or one of `q`, with a tag saying which"),
  (logic: "`True`", ty: "a type with one value", proof: "that value, `trivial`"),
  (logic: "`False`", ty: "a type with no values", proof: "none: that is why proving `False` is the thing a kernel must never allow"),
  (logic: "`∀ x, P x`", ty: "dependent function type", proof: "a function that, for each `x`, returns a proof of `P x`"),
  (logic: "`∃ x, P x`", ty: "dependent pair", proof: "a witness `x` and a proof of `P x`"),
  (logic: "`a = b`", ty: "an inductive type with one constructor, `rfl : a = a`", proof: "`rfl`, accepted when `a` and `b` compute to the same thing"),
]):
  optCssTheme()
  optRowStriping()
  tabHeader "Logic as types", "the Curry–Howard correspondence, as Lean uses it"
  colsLabel {"logic": "Proposition", "ty": "Is the type", "proof": "A proof is"}
  fmtMarkdown ["logic", "ty", "proof"]
nbTable curryHoward

nbText: """
**4. Universes.** If types are terms, what is the type of `Type`? Not `Type` itself: "the
type of all types" is inconsistent (Girard's paradox, the type-theory version of Russell's).
So there is a tower: `Prop : Type`, `Type : Type 1`, `Type 1 : Type 2`... Lean writes the tower as
`Sort 0 = Prop`, `Sort 1 = Type`, `Sort (u+1) = Type u`, and definitions can be polymorphic in the
level `u`. `Prop` is special: it is **impredicative**. A proposition that quantifies over all
propositions, `∀ (p : Prop), p → p`, is still a `Prop`, one step down from where the same rule
would put it for `Type`. That is what the `imax` levels in the kernel chapter are for.

**5. Definitional equality: types are compared up to computation.** `2 + 2 = 4` is proved by
`rfl` because the kernel computes both sides to the same value. The kernel's rules for "these two
terms are the same" are named after Greek letters: **β** (apply a function: `(fun x => b) a` is
`b` with `a` for `x`), **δ** (unfold a definition), **ι** (run a recursor on a constructor),
**ζ** (unfold a `let`), **η** (`f` is `fun x => f x`), and **proof irrelevance** (any two proofs of
the same proposition are equal). Deciding this is most of a kernel's work, and most of its speed.

**6. Inductive types.** New types come from a list of constructors: `Nat` is `zero` or
`succ n`. From that list the kernel generates a **recursor**, `Nat.rec`, which is at the same time
structural recursion (for programs) and induction (for proofs). The kernel must check that the
constructors make sense (*strict positivity*: a type `Bad` with a constructor taking `Bad → False`
would prove `False`), and it builds the recursor itself rather than trusting anyone's.

Here is magro answering the kernel's one question about some small terms, built by hand
(`h`, `f` and `g` are variables, the rest is Lean's syntax as magro prints it):
"""

nbCode:
  var primerEnv: Env
  var c = newChecker(primerEnv, @[])
  let prop = sort(lzero)
  let typ = sort(succ(lzero))
  proc judge(t: Expr) =
    try:
      var ty = c.infer(t)
      if ty.kind == eSort:   # show `Sort (imax 1 (imax 0 0))` as the level it equals
        for n in 0 .. 3:
          var l = lzero
          for _ in 1 .. n: l = succ(l)
          if levelEq(ty.lvl, l): ty = sort(l)
      echo c.show(t), "  :  ", c.show(ty)
    except CheckError as err:
      echo c.show(t), "  ✗ rejected: ", err.msg
  judge prop
  let p = c.mkLocal("p", prop)
  let q = c.mkLocal("q", prop)
  let h = c.mkLocal("h", p)
  judge c.mkLam([p, h], h)              # the identity on proofs
  judge c.mkPi([p, h], p)               # its type is a Prop: impredicative
  let a = c.mkLocal("α", typ)
  let x = c.mkLocal("x", a)
  judge c.mkLam([a, x], x)              # the identity on values
  judge c.mkPi([a, x], a)               # its type goes one level up
  let f = c.mkLocal("f", c.mkPi([h], q))
  judge c.mkLam([p, q, h, f], app(f, h))  # modus ponens
  let g = c.mkLocal("g", c.mkPi([c.mkLocal("_", q)], q))
  judge c.mkLam([p, q, h, g], app(g, h))  # a wrong proof

nbText: """
Compare lines 2 and 3 with lines 4 and 5: the identity on proofs has type `∀ (p : Prop), p → p`,
and that type is itself a `Prop`, while the type of the identity on `Type` lives in `Type 1`
(printed `Sort 2`). Line 6 is the logical rule *modus ponens* as a program: from `p` and `p → q`, get
`q` by applying `f` to `h`. The last line shows the kernel doing its job: `g` wants a proof of `q`, `h`
is a proof of `p`, and that settles it, whatever the proof was supposed to show.
"""

nbNote(nkIdea, """
A kernel is these six ideas as code: **infer** a term's type, reduce terms (**whnf**, *weak head
normal form*), decide **definitional equality**, and check **inductive declarations**. The rest
of this page is about who writes that code, in which language, and why more than once.
""")

nbNote(nkCareful, &"""
This primer simplifies. Lean also has quotient types, structure eta and literals for `Nat` and
`String`, and its definitional equality is, strictly, neither decidable nor transitive (Mario
Carneiro proves both in [*The Type Theory of Lean*]({carneiroThesis}), 2019): kernels decide a
slightly smaller relation, which never matters in practice.
""")

# ====================================================================== the pipeline
nbText: "## Where the proof solver lives"
nbSub("From the text you type to a theorem Lean accepts")

nbText: """
In Lean a proposition is a type, and a proof of it is a term of that type (the
*propositions as types* idea). `theorem and_swap : p ∧ q → q ∧ p := ...` declares a constant
whose type is the statement and whose value is a function that turns a proof of `p ∧ q` into
one of `q ∧ p`. Checking a proof is checking that a term has a type. That is the whole trick,
and it splits Lean in two:
"""

nbPipeline(@[
  Stage(name: "Parser", lang: "Lean", what: "Text to syntax. Notation, `by`, tactics: all syntax, all extensible by macros."),
  Stage(name: "Elaborator", lang: "Lean", what: "Syntax to fully explicit terms: fills in implicit arguments by **unification**, finds type class instances, inserts coercions. Unknown parts are **metavariables**, holes to be filled."),
  Stage(name: "Tactics", lang: "Lean", what: "Run inside the elaborator when it meets `by`. Each tactic is a Lean function that fills metavariables (goals) with terms, possibly leaving new ones: `intro`, `apply`, `simp`, `omega`, `grind`, `bv_decide`..."),
  Stage(name: "Kernel", lang: "C++", what: "Gets one finished declaration: name, type, value. Infers the value's type, checks it is *definitionally equal* to the stated type. No tactics, no unification, no holes.", trusted: true),
  Stage(name: "Environment", lang: "", what: "The declaration is added; later ones may use it. The compiler (Lean → C) runs on definitions too, but proofs are erased."),
], "The stages of one declaration. Only the green box has to be right for a proof to be right.")

nbText: &"""
The kernel is reached through one function. In
[`Lean/Environment.lean`]({leanAt}/src/Lean/Environment.lean) the elaborator calls
`addDeclCore`, which is declared `@[extern "lean_add_decl"]`: its body is the C++ kernel. Right
next to it is `addDeclWithoutChecking`, whose documentation says it "compromises soundness
because, for example, a buggy tactic may produce an invalid proof, and the kernel will not
catch it". That sentence is the design in one line: the tactics are allowed to be buggy,
because the kernel checks what they produce.
"""

nbNote(nkIdea, """
So **the proof solver is part of the language as a library, not as a rule**. A tactic is a
program in the monad `TacticM`; it can call any Lean code, run a SAT solver, search, guess.
What it returns is a term, and the term is judged by a few thousand lines of C++ that have
never heard of tactics. This is called the *de Bruijn criterion*: keep the part you must trust
small, and let everything clever produce evidence for it.
""")

nbText: "### What the solvers do, then"
nbText: &"""
The "solvers" are the automation tactics, and they all end the same way: with a term.

- `simp` rewrites with equations and builds a proof term from the rewrites it used.
- `omega` (linear arithmetic over `Int` and `Nat`) and `grind` (a congruence closure and
  E-matching engine, Lean's in-house SMT-style solver) search in Lean code, then produce a term.
- `bv_decide` hands a bit-vector goal to an external SAT solver, CaDiCaL (shipped with Lean, and
  compiled into its runtime as `runtime/cadical.cpp`). The solver's answer is not trusted: it
  returns an **LRAT certificate**, and a checker written and proved correct in Lean checks it
  ([`BVDecide.lean`]({leanAt}/src/Lean/Elab/Tactic/BVDecide.lean): it "verifies the generated LRAT UNSAT proof").
- `decide` evaluates a decision procedure *in the kernel*, so the kernel's own evaluation is
  the proof. `native_decide` evaluates it with compiled code instead, which the kernel cannot
  see: it "asserts the result as a new axiom" that shows up in `#print axioms`, and it is
  rejected unless you set `trustEvalAsAxioms` ([`Init/Tactics.lean`]({leanAt}/src/Init/Tactics.lean)).
  That is the one door through which a solver is trusted, and it is labelled.
"""

nbNote(nkLean, &"""
The monads, from the [metaprogramming book]({mpBook}): `CoreM` (the environment), `MetaM`
(adds metavariables and unification), `TermElabM` (adds elaboration of syntax), `TacticM` (adds
the list of goals). In Lean's source: `abbrev TacticM := ReaderT Context $ StateRefT State TermElabM`,
in [`Lean/Elab/Tactic/Basic.lean`]({leanAt}/src/Lean/Elab/Tactic/Basic.lean). A goal is just the
name of an unassigned metavariable.
""")

# ====================================================================== numbers
nbText: "## Lean, by the numbers"
nbSub(&"Lines in [leanprover/lean4]({repo}) at `{commit[0 ..< 7]}`, {census[\"date\"].getStr}")

var parts: seq[tuple[part, lang: string, lines: int, what: string]]
for p in census["parts"]:
  parts.add ("`" & p["part"].getStr & "`", p["lang"].getStr, p["lines"].getInt, p["what"].getStr)
let censusTable = tabella(parts):
  optCssTheme()
  optRowStriping()
  tabHeader "What Lean 4 is made of", "lines of source in src/, by part"
  colsLabel {"part": "Part", "lang": "Language", "lines": "Lines", "what": "What it is"}
  fmtMarkdown "part"
  fmtNumber "lines", decimals = 0
  tabStyle style.text(weight = "bold"), loc.body(rows = where($it["lang"] != "Lean"))
  tabSourceNote md(&"Counted by `tools/census.nim` (all lines of `.lean`, or `.cpp`/`.h`/`.c`). Bold: not Lean.")
nbTable censusTable

nbText: &"""
Two things to notice. First, the C++ is {k(cppLines)} lines out of {k(leanLines + cppLines)}; the
kernel alone is {k(kernelLines)}, about the size of one big Lean tactic. Second, Lean builds
itself: the repository carries a snapshot of the whole Lean code base already compiled to C
(`stage0/stdlib`, 2,860 C files, 13.9 million lines), which a C compiler turns into the first
`lean` binary, which then compiles the current sources. So the honest answer to "Lean is
written in C++" is: *Lean is written in Lean, and ships as C*.
"""

nbNote(nkCareful, """
Lean 3 *was* mostly C++, and many articles and answers still describe it. Lean 4 moved the
elaborator, the tactics and the compiler into Lean itself. The numbers above were counted from a
fresh clone, not taken from an article.
""")

# ====================================================================== many kernels
nbText: "## Many kernels, and why"
nbSub(&"The trusted part, written again: {checkers.len} checkers in the Lean Kernel Arena")

nbText: """
Everything Lean proves rests on its kernel, so the kernel is Lean's **trusted computing
base**. In practice, that base is larger than 8,000 lines of C++. It also includes the C++ compiler
that builds the kernel, Lean's runtime and big-number library, and the hardware. A bug anywhere in
that chain could let a proof of `False` through, and the Arena's hand-made tests are mostly
reconstructions of bugs that once did exactly that.

The remedy is the same as in science: check independently. Lean can export everything it has
accepted, and any other program can check the export again. If two kernels, written by
different people in different languages, accept the same proof, a shared bug is very unlikely.
That is why there are so many. They fall into five groups by *why* they exist:
"""

const kernelWhy = {
  "official": "reference", "official-nightly": "reference",
  "lean4lean": "proved", "con-leche": "proved", "con-ron": "proved", "con-ron-stream": "proved",
  "con-agua": "proved", "metalean-fast": "proved", "metalean-slow": "proved", "ind-models": "proved",
  "nanoda": "independent", "tenet": "independent", "tenet-hs": "independent", "tenet-jvm": "independent",
  "eink0rn": "independent", "kiota": "independent", "pestka": "independent", "gruszka": "independent",
  "vow-lean-kernel": "independent", "mini": "independent", "canonical-min": "independent",
  "nanobruijn": "faster", "nanoclo": "faster", "sokonanoda": "faster", "mathgraph": "faster",
  "lazylean": "faster", "logos-kernel": "faster", "nano-lean": "faster", "kefir": "faster",
  "evmlean": "elsewhere", "lean4cobol": "elsewhere", "nanoclo-fortran": "elsewhere", "overfull": "elsewhere",
  "rpylean": "elsewhere", "kefir-wasm": "elsewhere", "pestka-wasm": "elsewhere"}.toTable
const whyOrder = ["reference", "proved", "independent", "faster", "elsewhere"]
const whyLabel = {
  "reference": "**Reference**: the C++ kernel in `lean`",
  "proved": "**Proved**: written in Lean, with proofs about it or its theory",
  "independent": "**Independent**: shares no code with Lean",
  "faster": "**Other algorithms**: for speed or memory",
  "elsewhere": "**Elsewhere**: odd languages and platforms"}.toTable

var kernelRows: seq[tuple[why: string, n: int, names, langs: string]]
for w in whyOrder:
  var names, ls: seq[string]
  for ch in checkers:
    doAssert ch.name in kernelWhy, "unclassified Arena checker: " & ch.name
    if kernelWhy[ch.name] == w:
      names.add(if ch.url != "": &"[{ch.name}]({ch.url})" else: ch.name)
      if ch.lang notin ls: ls.add ch.lang
  kernelRows.add (whyLabel[w], names.len, names.join(", "), ls.join(", "))
let kernelTable = tabella(kernelRows):
  optCssTheme()
  optRowStriping()
  tabHeader "The Arena's checkers, by why they exist", &"all {checkers.len}, read from the Arena's checker list at build time"
  colsLabel {"why": "Why", "names": "Checkers", "langs": "Languages", "n": "Count"}
  fmtMarkdown ["why", "names"]
  tabSourceNote md("The grouping is this page's, from each checker's own description.")
nbTable kernelTable

nbText: """
A few stand out:

- **lean4lean** (Mario Carneiro): the C++ kernel translated closely into Lean. Because it
  mirrors the C++ code, it probably shares the same bugs. Its real purpose is the *metatheory*: proofs,
  in Lean, about Lean's type theory, in the spirit of Rocq's MetaCoq.
- **nanoda** (Rust): the first serious second kernel, and the base of a family of forks
  (nanobruijn, nanoclo, sokonanoda, mathgraph) that each try a different algorithm. nanobruijn uses
  pure de Bruijn indices. nanoclo delays substitutions as closures, so entering a binder costs O(1).
- **Tenet**, in C#, with Java and Haskell siblings: written "from the type theory and the reference kernel's
  behavior rather than translated from it", and it reads Lean's compiled `.olean` files without a
  Lean toolchain.
- **eink0rn** (Haskell): rewrites nested and mutual inductive types into one indexed family before
  checking, so its core only ever sees the simple case. magro declines exactly those two kinds.
- **lazylean** (C++): Lean's algorithm, but with reductions done by a lazy abstract machine, in
  the style of the Rocq kernel.
- **The jokes that work**: a kernel in Solidity whose verdict is an Ethereum transaction, a COBOL port
  of lean4lean, a Fortran one, and **overfull**, in plain TeX ("Some inputs overfill it").
- **kefir-wasm** and **pestka-wasm**: the same code as their native entries, compiled to
  WebAssembly. Comparing each pair in the Arena shows what running a kernel as WebAssembly costs.

Several are open about having been written by AI agents under human supervision (con-leche
and pestka say so in their descriptions). A kernel is a good fit for that kind of work: the
specification is exact, and the Arena is an automatic referee that never gets tired.
"""

nbText: "### con-leche, con-ron, con-agua"
nbText: &"""
The most ambitious answer to "who checks the checker?" comes from the Lean FRO itself, in three
steps. The names are Spanish: *leche* is milk, *agua* is water.

[**con-leche**]({conLeche}) ("CONsistent LEan CHEcker") is a kernel written in **Lean**, together
with a proof, also in Lean, that it never accepts a proof of `False`. The README says it was
"implemented and proven to be consistent by Claude, under heavy supervision by Joachim Breitner".
The proof builds a **model in set theory**: each type is read as a set, a false proposition as the
empty set `∅`, a true one as a one-element set. If every declaration the checker accepts has a
meaning in that model, then `False` cannot have been proved, since nothing inhabits `∅`. The set
theory used is ZFC with enough *inaccessible cardinals* (very large sets) to interpret Lean's tower of
universes, built on Carneiro's lean4lean model and on Mathlib's sets.

The proof has a price, which its authors call the **certification tax**: a few checks that the
official kernel skips, because without them the model construction would not go through. con-leche
still tends to be faster than the official kernel. It checks in parallel, and it reads `.olean`
files with a parser that is also verified. It accepts only Lean's three standard
axioms (`propext`, `Classical.choice`, `Quot.sound`).

[**con-ron**]({conRon}) is con-leche ported to **Rust**, with hash-consed terms in compact arrays.
The point of the port is diversity: con-leche runs on Lean's own compiler and runtime, and a bug
there could undermine it. con-ron is tied to the proved algorithm by a refinement proof, using
the Aeneas tool, which translates Rust into Lean. It is often faster than both con-leche and nanoda.

[**con-agua**]({conAgua}) goes one level further down: the same checker as verified **x86-64
assembly**, with only a small C program trusted to feed it the input. With all three, the
trusted bases barely overlap: Lean's compiler, Rust's compiler plus Aeneas, and a model of the
processor.
"""

nbNote(nkLean, &"""
Lean releases now ship several of these next to the official kernel, built from Lean's own
`src/CMakeLists.txt`: lean4lean, nanoda, con-leche and con-ron. Checking a project with an
independent kernel is becoming a normal step, not a research exercise.
""")

nbText: "### Where Nim fits"
nbText: """
Nim brings no new kind of trust: no proofs, and its compiler is one more thing to trust. What it
offers is reach and ergonomics:

- **The same kernel, compiled for the browser.** `nim js` compiles magro unchanged, so one
  code base runs at build time (the tables on this page) and inside the page (the playground below).
  An explainer could check a real export of a Lean proof while you read it. The WebAssembly
  entries in the Arena show there is interest, and Nim reaches the browser without a separate
  toolchain.
- **The first Arena entry in Nim.** magro already gets the hand-made tests right. Mutual and
  nested inductives (eink0rn's approach is the one to copy), then speed, would make it a real entry.
- **Close to Lean's runtime.** Nim compiles to C and can call `lean.h` directly, and its ARC
  reference counting is close to Lean's own memory management. That makes Nim a natural language
  for a kernel loaded *into* Lean, or for a backend that compiles Lean to Nim (step 4 of the port, below).
- **Learning by porting.** con-leche's design notes are long and careful: porting them is a guided
  tour of a kernel, with Lean code as the specification, as Gleam's Rust is for gleam-in-nim.
"""

# ====================================================================== the kernel
nbText: "## magro, a kernel in Nim"
nbSub("Reads Lean's export format, checks every declaration, says accept, reject or decline")

nbText: &"""
Lean has a standard way to hand its declarations to someone else: the **export
format**, newline-delimited JSON written by [`lean4export`]({exportRepo}) (now also inside
Lean as `leanexport`). Names, universe levels and expressions get integer ids and refer to each
other, leaves first; then come the declarations. Lean releases even ship *other people's*
kernels next to `lean`: `lean4lean` (the kernel ported to Lean, partly verified,
[paper]({lean4lean})), `nanoda` (Rust), and `con-leche`/`con-ron` (Lean and Rust, with a
consistency proof), all built from Lean's own `src/CMakeLists.txt`.

**magro** is one more, in about a thousand lines of Nim (`poc/magro/`): `expr.nim` (terms and
universe levels), `env.nim` (the reader), `check.nim` (type inference, reduction, definitional
equality), `decls.nim` (declarations, inductive types, quotients). Here it is reading the
smallest legal export, from the Arena's tests:
"""

nbCode:
  let tiny = readFile(arena / "tests" / "other" / "level-index-out-of-order.ndjson")
  echo tiny
  var why: string
  var count: int
  echo checkExport(tiny, why, count), " (", count, " declaration)"

nbText: """
It declares an axiom `foo : Sort 1` (that is `Type`), with the levels listed out of order on
purpose. The interesting rules are elsewhere: universe levels, for example. `Sort u` lives in
`Sort (u+1)`, functions use `imax` (so that a function into `Prop` is a `Prop`), and the
kernel must decide inequalities between level expressions *for every value* of their
parameters. magro does it by splitting a parameter into the cases `0` and `n+1` until no `imax` is
left undecided:
"""

nbCode:
  let u = lparam("u")
  let v = lparam("v")
  echo leq(succ(limax(u, v)), limax(u, v)), "   imax u v + 1 ≤ imax u v ?"
  echo leq(limax(u, v), lmax(u, v)), "    imax u v ≤ max u v ?"
  echo leq(limax(u, succ(v)), lmax(u, succ(v))), "    imax u (v+1) ≤ max u (v+1) ?"

nbText: """
The first line is exactly the bug behind one of the Arena's tests (`level-imax-leq`): a checker
that answers `true` lets you squeeze `Type` into `Prop` and prove `False`.
"""

nbText: "### The Arena's test files"
nbText: &"""
The [Lean Kernel Arena]({arenaRepo}) runs every checker on the same exports and compares
verdicts: **accept** (exit code 0), **reject** (1), **decline** (2, "I don't support this").
Most of its tests are built by running Lean on real libraries (Init, Std, Mathlib...), which
needs a Lean toolchain; 28 are hand-made export files checked into the repository, each one a
small trap, usually a proof of `False` that fooled some kernel once. Here is magro on all 28,
run while this page was built:
"""

type ArenaRow = tuple[test, expected, magro, ok, reason: string]
var arenaRows: seq[ArenaRow]
var nGood, nDecl: int
for y in toSeq(walkFiles(arena / "tests" / "*" / "*.yaml")).sorted:
  var file, outcome: string
  for line in readFile(y).splitLines:
    if line.startsWith("file:"): file = line[5 .. ^1].strip
    if line.startsWith("outcome:"): outcome = line[8 .. ^1].strip
  if file == "": continue
  var why: string
  var n: int
  let v = $checkExport(readFile(arena / file), why, n)
  let ok = if v == "decline": "–" elif outcome == "either" or v == outcome: "✓" else: "✗"
  if ok == "✓": inc nGood
  if v == "decline": inc nDecl
  let short = if why.len > 110: why[0 ..< 107] & "..." else: why
  arenaRows.add ("`" & y.parentDir.lastPathPart & "/" & y.splitFile.name & "`", outcome, v, ok, short)
let arenaTable = tabella(arenaRows):
  optCssTheme()
  optRowStriping()
  tabHeader "magro on the Arena's hand-made tests", &"{nGood} right, {nDecl} declined, run at build time"
  colsLabel {"test": "Test", "expected": "Expected", "magro": "magro", "ok": "", "reason": "magro's reason"}
  fmtMarkdown "test"
  tabStyle style.text(color = "#2e7d4f", weight = "bold"), loc.body(cols = "magro", rows = where($it["magro"] == "accept"))
  tabStyle style.text(color = "#b3261e", weight = "bold"), loc.body(cols = "magro", rows = where($it["magro"] == "reject"))
  tabStyle style.text(color = "#9a6200", weight = "bold"), loc.body(cols = "magro", rows = where($it["magro"] == "decline"))
  tabSourceNote md(&"Tests from [lean-kernel-arena]({arenaRepo}) (Apache-2.0) at a pinned commit (`deps.sh`). *either*: the Arena accepts both answers.")
nbTable arenaTable

nbText: &"""
Getting the verdict right is half of it; the other half is rejecting *for the right reason*, and
the reasons are worth reading: a recursor whose rule forgets the induction hypothesis
(`unit-rec-rule`, `nat-rec-rules`), a `Nat` that claims the K rule, a quotient with the wrong
type, a definition whose value has a free de Bruijn index. Each is a rule of the kernel. The two
declines are mutual and nested inductive types, which magro does not do yet.

And one export that Lean itself wrote, from the `lean4export` repository: the theorem
`Nat.add_succ` with everything it depends on (`Nat`, `Eq`, `Nat.add`, `OfNat`...):
"""

nbCode:
  let natAddSucc = readFile(deps / "lean4export" / "examples" / "Nat.add_succ.ndjson")
  why = ""
  count = 0
  echo natAddSucc.countLines, " lines: ", checkExport(natAddSucc, why, count), " (", count, " declarations)"

nbNote(nkNim, """
What magro does, briefly. **Inference** walks the term, opening binders as free variables
(the *locally nameless* style: de Bruijn indices inside terms, named locals for the context).
**Reduction** (`whnf`) does beta, `let`, unfolding of definitions, the recursor rules
(*iota*), projections, quotients, and `Nat` arithmetic on literals with big integers (as Lean's
kernel does with GMP: `Nat.add` on `2^64` is not unfolded). **Definitional equality** tries,
in order: same term, proof irrelevance (two proofs of a `Prop` are equal), lazy unfolding of the
higher definition first, eta for functions and structures, unit-like types. **Inductive types**:
the constructors are checked while the type is still an axiom, positivity is checked, and the
recursor (the induction principle) is **re-derived** from the constructors and compared with the
one in the file, rule by rule. That last step is the one most of the Arena's traps aim at.
""")

nbNote(nkCareful, """
What magro does not do: mutual and nested inductive types (it declines), unsafe and `partial`
declarations (declines), the checks that `Nat` and `String` are the real ones before trusting
literals, string literals beyond their type, and anything fast: it has no caches between
declarations and no hash-consing, so Mathlib is far out of reach. It has only met the 29
exports above. Lean binaries could not be run in the sandbox where this page was made, so no
fresh exports (the Arena's `init`, `std` and `mathlib` tests need them).
""")

# ====================================================================== the front end
nbText: "## A front end in miniature, and a playground"
nbSub("Parser, elaborator, tactics: untrusted, and checked by magro")

nbText: """
To see the relation between tactics and the kernel, `poc/tactics.nim` has a toy front end in
three hundred lines, shaped like Lean's. It parses a tiny syntax (`∀`, `→`, `∧`, `∨`). The
library is a few axioms with **implicit arguments**, like Lean's `And.intro {a b : Prop} : a → b → a ∧ b`.
The elaborator fills the implicit arguments by **unification**. A goal is a **metavariable** `?m`,
a hole in a term that a tactic fills, maybe with a term containing new holes. Here is a proof,
step by step, with the goal printed before each tactic:
"""

nbCode:
  var s = newSession()
  s.axiom("And", "Prop → Prop → Prop")
  s.axiom("And.intro", "∀ a b : Prop, a → b → a ∧ b", implicits = 2)
  s.axiom("And.left", "∀ a b : Prop, a ∧ b → a", implicits = 2)
  s.axiom("And.right", "∀ a b : Prop, a ∧ b → b", implicits = 2)
  let proof = s.prove("and_swap", "∀ p q : Prop, p ∧ q → q ∧ p",
    @["intro p q h", "apply And.intro", "exact And.right h", "exact And.left h"])
  echo s.log.join("\n")
  echo "\nproof term: ", pp(proof)

nbText: """
`intro` turns the goal `?m : ∀ p q, p ∧ q → q ∧ p` into a function `fun p q h => ?m2` and a new
goal `?m2 : q ∧ p` (Lean calls this a *delayed assignment*: the binders are closed only when
`?m2` is filled). `apply And.intro` unifies `?a ∧ ?b` with `q ∧ p`, so `?a := q`, `?b := p`, and
leaves two goals, one per explicit argument. `exact` closes them. The tactics never produced a
*proof*, only a term; it is the last line that matters. Then the same theorem again, found by a
search (a few lines in `auto`: introduce, try each hypothesis and each axiom, backtrack), and the
whole session written out in the export format and checked from scratch by magro:
"""

nbCode:
  let found = s.prove("and_swap_auto", "∀ p q : Prop, p ∧ q → q ∧ p", @["auto"])
  echo "auto found: ", pp(found)
  why = ""
  count = 0
  echo "magro on the export: ", checkExport(s.w.text, why, count), " (", count, " declarations)"

nbText: """
Now a buggy tactic. `cheat` closes any goal with the last hypothesis, whatever its type. The
front end is happy (no goals left), and the term is wrong. Only the kernel notices:
"""

nbCode:
  var s2 = newSession()
  s2.axiom("And", "Prop → Prop → Prop")
  let bogus = s2.prove("oops", "∀ p q : Prop, p → q", @["intro p q hp", "cheat"])
  echo "the front end built: ", pp(bogus)
  why = ""
  count = 0
  echo "magro: ", checkExport(s2.w.text, why, count), ": ", why

nbText: "### The playground"
nbText: """
The same front end and the same kernel, compiled to JavaScript with `nim js`, run here in your
browser. Pick an example or write your own: tactics are `intro names...`, `apply term`,
`exact term`, `assumption`, `auto` and the buggy `cheat`. The library has `And`, `Or`
with `And.intro`, `And.left`, `And.right`, `Or.inl`, `Or.inr`, `Or.elim`. On a phone keyboard
you can type `forall`, `->`, `/\` and `\/` for `∀`, `→`, `∧` and `∨`.
"""

nbPlayground("Everything runs in the page: the tactics build a term, the term is written in Lean's export format, and magro reads it back and checks it.")
let widgetJs = block:
  let outp = getTempDir() / "magro-widget.js"
  let cmd = "nim js -d:danger --hints:off --warnings:off -o:" & quoteShell(outp) & " " & quoteShell(here / "poc" / "widget.nim")
  let (o, code) = execCmdEx(cmd, workingDir = here)
  doAssert code == 0, o
  readFile(outp).splitLines.mapIt(it.strip).filterIt(it.len > 0).join("\n")
nbScript(widgetJs)

# ====================================================================== the port
nbText: "## What a port would look like"
nbSub(&"Mirroring [gleam-in-nim]({gleamInNim})")

nbText: &"""
[gleam-in-nim]({gleamInNim}) ports the Gleam compiler (Rust) to Nim one explained step at a
time: a pinned upstream version is the specification, every step is checked against the
original **byte for byte**, and every step ships with a devlog post, with a roadmap, a coverage
map and decision records kept up to date. The same setup fits Lean, with one change: the unit
of comparison is not bytes of output but **verdicts**: does a declaration get accepted or
rejected, and for the same reason. The Arena already provides the test bench.

The "bindings first, replace piece by piece" idea maps onto Lean like this:
"""

var phases: seq[tuple[step, what, reference, check: string]]
phases.add ("1. Kernel", "magro grown up: mutual and nested inductives, `Nat`/`String` literal checks, caches, hash-consing; an Arena entry", &"C++ `src/kernel`, {k(kernelLines)} lines; lean4lean", "Arena verdicts, then Init/Std/Mathlib exports vs. the official kernel")
phases.add ("2. Plug it into Lean", "build Lean with magro behind `lean_add_decl` (a C symbol: Nim can export it)", "`addDeclCore` in `Environment.lean`", "Lean's own test suite runs on the Nim kernel")
phases.add ("3. Runtime", "bind `lean.h` from Nim (`importc`), then port pieces: objects, reference counts, `Nat`, `String`, `Array`", "C/C++ `src/runtime` + `include`", "Lean's runtime tests; compiled programs behave the same")
phases.add ("4. A Nim backend for Lean", "`EmitNim` beside `EmitC`: Lean's compiler writes Nim instead of C, so all of Lean (and Lake) becomes Nim code", "`Lean/Compiler/LCNF/EmitC.lean`", "stage0 rebuilt from Nim; Lean compiles itself")
phases.add ("5. By hand?", "the elaborator, tactics and library are Lean programs with proofs inside: porting them by hand means forking a moving target", &"{k(leanLines)} lines of Lean", "not proposed")
let phaseTable = tabella(phases):
  optCssTheme()
  optRowStriping()
  tabHeader "A port of Lean to Nim, in steps", "each step usable on its own"
  colsLabel {"step": "Step", "what": "What", "reference": "Reference (the spec)", "check": "Checked by"}
  fmtMarkdown ["what", "reference"]
nbTable phaseTable

nbText: """
Step 1 is a real project of its own, with a clear finish line (an Arena entry that accepts
Mathlib) and lots of learning per line: it is where Lean's type theory is. Step 2 makes it
useful: the Nim kernel would check everything Lean elaborates. Steps 3 and 4 are where Nim's
nature helps: both languages compile through C, both manage memory by reference counting (Lean
with its own reset-and-reuse optimization, Nim with ARC/ORC), so the boundary is thin.
Step 4 is the surprising one: since Lean is written in Lean, the way to "port" those hundreds of
thousands of lines is to teach Lean's own compiler to write Nim. The interesting work moves into a code
generator, and the rest follows mechanically.
"""

nbNote(nkCareful, """
Steps 2 to 4 are a plan, not something tried here: their sizes and difficulties are estimates
from reading the code, not from doing them. Lean also moves fast (roughly a release a month), so a port
pins a version, as gleam-in-nim pins Gleam v1.19.2: Lean v4.36.0, the version the Arena runs now,
would be the natural pin.
""")

# ====================================================================== next
nbText: "## What this teaches, and next steps"
nbText: """
- **The answer to "how is the proof solver part of the language"**: it is not part of the
  logic. Tactics and solvers are libraries that write terms; the kernel checks terms. A tactic
  can be wrong, slow or clever without making Lean unsound.
- **Lean is self-hosted**, so "port from C++" applies to the kernel and the runtime, about
  30k lines; the rest is reached through Lean's compiler.
- **A kernel in Nim is a good first step**: small, well specified (the C++ kernel, lean4lean,
  Chris Bailey's *Type checking in Lean 4*), with a public test bench and a lively community of
  independent implementations.

If this goes on, it could be its own repository set up like gleam-in-nim (*lean-in-nim*), with
magro as its first steps: mutual and nested inductive types, then speed, then the Arena's
`init` test. Each step a devlog post.
"""

nbText: "## Sources"
nbText: &"""
- Lean 4's source, [leanprover/lean4]({repo}) at `{commit[0 ..< 7]}` ({census["date"].getStr}):
  `src/kernel/` (the kernel: `type_checker.cpp`, `inductive.cpp`), `src/Lean/Environment.lean`
  (`addDeclCore`), `src/Lean/Elab/Tactic/Basic.lean` (`TacticM`), `src/Lean/Elab/Tactic/BVDecide.lean`,
  `src/Init/Tactics.lean` (`native_decide`), `src/CMakeLists.txt` (the bundled external kernels).
- [lean-kernel-arena]({arenaRepo}): the tests, the checker list and the checker interface (exit codes).
- [lean4export]({exportRepo}): the export format (`format_ndjson.md`) and the `Nat.add_succ` example.
- Mario Carneiro, [Lean4Lean: Verifying a Typechecker for Lean, in Lean]({lean4lean}).
- Chris Bailey, [Type Checking in Lean 4]({typeChecking}) (not read for this page).
- [Metaprogramming in Lean 4]({mpBook}) (the monads and metavariables).
- [gleam-in-nim]({gleamInNim}), the model for the setup.
- [con-leche]({conLeche}) (README, `OVERVIEW.md`, `DESIGN.md`), [con-ron]({conRon}) and
  [con-agua]({conAgua}) (READMEs), read at their main branches on 4 Dec 2026.
- Mario Carneiro, [*The Type Theory of Lean*]({carneiroThesis}) (master's thesis, 2019; cited, not read here).
- This page's code: [lean-in-nim/src]({srcDir}): `poc/magro/` (the kernel), `poc/tactics.nim`
  (the front end), `poc/widget.nim` (the playground), `tools/census.nim` (the line counts).

Not read: `lean-lang.org` (the language reference, with the export format and the external
kernels) and `arena.lean-lang.org` (the Arena's results), both blocked from the sandbox where
this was written; their contents were taken from the repositories above instead.
"""

nbSave
addToc(nb.doc.filename)
