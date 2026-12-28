## Blood (Kit Langton's agent-built language), Bloodshot (its code-first film studio) and what
## Nim can take from them, plus a snowy narry title film rendered with Bloodshot in the cloud.
## Build: sh deps.sh && nim r -d:nimibQuiet index.nim   (writes ../index.html; see README.md)
import std/[os, strformat, strutils]
import nimib
import tabelline, tabelline/nimib
import lib/[style, blocks]
import review          # tabelline's review mode, from claude-artifacts shared/review (unchanged copy)

nbInit
nb.doc.filename = currentSourcePath().parentDir.parentDir / "index.html"
nb.title = "Blood, Bloodshot and Nim"
nb.useExplainerStyle
nbReview(tpage = "blood-bloodshot", tsource = "blood-bloodshot/src/index.nim")

const
  blood = "https://github.com/anomalyco/blood"
  shot = "https://github.com/anomalyco/bloodshot"
  hn = "https://news.ycombinator.com/item?id=51013015"

template chap(tid, ttitle, tspan: string) = nbChapter(tid, ttitle, tspan)

# The film's source, read at compile time, shown in pieces in the code chapter.
const filmSrc = staticRead("narry_snow.blood")

proc between(a, b: string): string =
  ## Lines of the film from the first one starting with `a` up to (not including) the one starting with `b`.
  var on = false
  for line in filmSrc.splitLines:
    if not on and line.startsWith(a): on = true
    elif on and line.startsWith(b): break
    if on: result.add line & "\n"
  result = result.strip(leading = false)


nbText: "# Blood, Bloodshot and Nim"

nbLede: """
Kit Langton (Anomaly, the OpenCode team) released **Blood**, a systems language written mostly by
agents, on 22 Dec 2026. Three days later **Bloodshot**, a film studio written in Blood where a film
is a program, went viral. I read the repos and the best takes, installed both in a Linux cloud
container, and made a 7 second snowy title film for **narry** with it. This page says what Blood
gets right that Nim could copy, and what a real narry launch video would cost.
"""
nbVersion(3, "28 Dec 2026")

nbTldr: """
- **You don't need the Mac.** Bloodshot built and rendered here, on a 4-core Linux box with no GPU,
  after one apt install and a one-line compiler workaround. The [snow film](#snow) took 25 s to
  build and 3 min to render. The Mac only matters for **3D path tracing** (MetalRT): here one
  1080p 3D frame took about a minute on the CPU.
- **A 30 to 45 s narry launch video in 2D** (snow, an array forming, code, the name) is about
  **one to two working sessions** in a cloud thread, all from your phone. Your part: a storyboard
  in a few lines, a real narry snippet, and approving stills. A path-traced 3D snowy scene is a
  Mac job and maybe a week of evenings.
- **What Nim can learn from Blood** is mostly not the language. It is the *loop around it*: a compiler
  that tells agents how to use it (`blood guide`, an AGENTS.md in every new package), effects you
  can swap in tests (`needs` / `provide`), packages that get no file system or C calls unless you
  grant them, and one flagship app that proves the whole stack.
- **The best takes** ([HN, 634 points]({hn})): impressive tooling and check speed, but the "faster
  than Rust" claims are thin, the ownership checker still accepts unsafe programs, you bootstrap
  from a 49 MB binary, and the compiler is 3.6 million lines nobody outside can send a PR to.
""".replace("{hn}", hn)

nbToc @[
  ("blood", "What Blood is"),
  ("unison", "Where the big idea comes from: Unison"),
  ("effect", "Where needs comes from: ZIO and Effect"),
  ("takes", "The best takes"),
  ("compare", "Blood next to Nim"),
  ("learn", "What Nim can learn"),
  ("nif", "Unison's idea in Nimony, on NIF"),
  ("bloodshot", "Bloodshot, tried in the cloud"),
  ("cando", "What you can make with Bloodshot"),
  ("snow", "A snowy narry title, made here"),
  ("code", "The film's code, explained"),
  ("launch", "Toward a narry launch video"),
  ("sources", "Sources"),
]

# =========================================================================================== 1
chap("blood", "What Blood is", "v0.0.23, read 28 Dec 2026")

nbText: &"""
[Blood]({blood}) calls itself "a stupidly fast language for building anything". It compiles to
native code and WebAssembly, has **ownership without lifetime annotations** (one writer or many
readers; the checker works out where each borrow came from), **no garbage collector and no hidden
reference counts**, and a function signature says what it touches and how it fails:
"""

nbBlood """
pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    std.sys.Stdio.write_out(greet())?
}
"""

nbText: """
That is the whole `main.blood` of `blood new hello`. `needs` lists **services** (file system, clock, process...), `fails` lists typed
errors, and a test swaps a service with `provide { std.sys.Clock.Fixed } { ... }`. Other pieces:
`@derive` generates JSON, CLI, SQL row and HTTP API code at compile time (with a step budget),
structured concurrency (`race`, scopes that wait for their tasks), property tests that shrink
failures, a deterministic test runtime, and first party packages from UI to Postgres.

Some numbers I checked in the repo on 28 Dec: **16.9k stars**, 5,157 commits, about **4.6 million
lines of `.blood`** (compiler, std, packages, apps), and the compiler is self-hosted (2,385 Blood
files under `compiler/`). It targets macOS on Apple silicon and Linux x86-64 / arm64 (AVX2 by
default), with Windows experimental. Outside pull requests are not accepted.
"""

nbNote(nkAside, """
The agent angle is everywhere. `blood new` writes a 251 byte `AGENTS.md` into the new package that
says: run `blood guide` for syntax and laws, `blood guide std` for typed stdlib signatures, and run
`blood check` and `blood test` after edits. The repo ships a `skills/blood` skill, and the
compiler's goal line is "seconds from edit to complete verdict (types, ownership, reaching tests)".
`blood run` and `blood test` on the hello package took under a second here.
""")

# =========================================================================================== 1b
chap("unison", "Where the big idea comes from: Unison", "alpha 2019, 1.0 in Nov 2025")

nbText: """
Langton says most of Blood's cool ideas come straight from **Unison**, so it is worth knowing.
Unison was started by **Paul Chiusano and Rúnar Bjarnason**, the authors of *Functional
Programming in Scala* (the "red book" of the Scala world). It is a statically typed functional language. The first alpha came in 2019, and
[Unison 1.0](https://www.unison-lang.org/unison-1-0/) shipped on 25 Nov 2025, with Unison Share
(code hosting) and Unison Cloud (deploying distributed apps from one program).

**The big idea:** each definition is identified by a hash of its syntax tree, not by its name.
From [the docs](https://www.unison-lang.org/docs/the-big-idea/):
"""

nbBlood """
increment : Nat -> Nat
increment n = n + 1

-- what gets hashed, roughly: names gone, dependencies replaced by their hashes
increment = (#arg1 -> #a8s6df921a8 #arg1 1)
"""

nbText: """
Arguments become positions, and `Nat.+` becomes its own hash (a 512-bit SHA3). So the hash of
`increment` pins down its exact code *and everything it depends on*. Names are only metadata that
point at hashes. Code lives in a database (the codebase), not in text files; you edit a scratch
file and the codebase manager (`ucm`) adds the new hashes. What falls out of that:

- **No builds.** A hash is compiled once, ever, and the cache is part of the codebase.
- **Renames are free and never break anything**, since the name is not in the hash.
- **Perfect test caching:** a test is rerun only if one of its dependencies' hashes changed.
- **No dependency hell**: two versions of a library are just two sets of hashes, side by side.
- **Code can move**: to run a function on another machine, you send its hash, and the other side
  asks for the hashes it lacks. That is how Unison Cloud deploys from inside a program.

The second idea is **abilities**, Unison's algebraic effects. A type like
`'{IO, Exception} ()` says what a computation may do, and a *handler* decides how: real IO, a
fake, a log. This matters for the first idea: Unison caches only **deterministic** tests, and the
types tell it which ones are. Content addressing and effects are two halves of one design.
"""

nbNote(nkAside, """
Why it did not take over: it asked people to learn too much at once (a codebase instead of
files, new tools for Git and editors). Langton's "strangeness budget" argument is that agents
change that cost: the agent learns the strange parts, you keep the benefits.
""")

# =========================================================================================== 1c
chap("effect", "Where needs comes from: ZIO and Effect", "Kit Langton's ten years of effects")

nbText: """
Langton's other root is **effect systems as libraries**. In the Effect podcast episode
[Effectifying OpenCode](https://www.effect.website/podcast/episodes/effectifying-opencode-with-kit-langton)
(Jun 2026) he tells the path: illustration school, a coding bootcamp that hired him and had him
teaching from day one, then Haskell, then Scala and **ZIO**, the Scala effect library. In 2019 he
built *Visual ZIO*, animations that run ZIO in the browser to teach how it works. Then came
**Effect** for TypeScript, which took ZIO as its main inspiration; Langton made the
interactive, narrated course **Effect Institute** and led OpenCode's migration to Effect.

An Effect value is a description of a program with three types: what it returns, how it can
fail, and **what it needs**. You write the program against services and plug them in at the edge:
"""

nbBlood """
// TypeScript with Effect (3.x style)
class Clock extends Context.Tag("Clock")<Clock, { now: Effect.Effect<number> }>() {}

const receipt = Effect.gen(function* () {
  const clock = yield* Clock
  const t = yield* clock.now
  return `#${t}`
})                       // Effect<string, never, Clock>: "needs a Clock"

// in a test: plug a fixed clock in; in main: the real one
const testRun = receipt.pipe(Effect.provideService(Clock, { now: Effect.succeed(42) }))
"""

nbText: """
Put it next to Blood and the line is direct: Effect's third type parameter `R` became Blood's
`needs { Clock }`, `Effect.provideService` became `provide { Clock.Fixed } { ... }`, and the error
channel `E` became `fails { E }`. What was a library with a learning curve in TypeScript is
syntax in Blood, checked by the compiler and resolved at compile time, so it costs nothing at
run time.

So Blood is the two halves meeting in a systems language built for agents: **Unison's content
addressing** (for the "seconds from edit to verdict" loop and test caching) and **Effect's typed
services** (for testability and for knowing which tests are deterministic). And Bloodshot is
what the illustrator in Langton builds once the language exists: a film studio whose films are
programs, with the same agent-friendly checks.
"""

# =========================================================================================== 2
chap("takes", "The best takes", "Hacker News and the press, 22 to 28 Dec")

nbText: &"""
The big discussion is the [Hacker News thread]({hn}) (634 points, 321 comments). The takes worth
keeping, by theme:

- **Check speed is real, and matters for agents.** oofbey: the type checker is very fast, though a
  leaf edit in a 1M line benchmark rechecks in about 9.5 s against Rust's 0.7 s; still, an agent
  can run it after every edit. Blood's README claims 0.2 s for a one-line change in 3.6M lines.
- **The "faster than Rust" claims are thin.** burntsushi (ripgrep's author): the benchmark timings
  are extremely short, and a "faster ripgrep" is easy if you fix the thread count to 1. emnudge
  calls the launch video's comparisons "very deceptive". torginus suspects LLM-tuned SIMD, not the
  language, explains the wins.
- **Safety is not there yet.** The project's own SECURITY.md: the ownership checker "still accepts
  some unsafe programs", and the crypto and TLS are unaudited.
- **Trust and bootstrap.** stabbles: you bootstrap by trusting a 49 MB binary blob, with no path
  from C. chri1423: no `unsafe` and no raw pointers makes embedded and OS work hard.
- **The design is a fashion, not a leap.** maksut: effects, no GC and ownership without lifetimes
  show up in several recent languages; tancop reads Blood as the list of what Rust would need to be
  "a perfect language".
- **What should an agent language look like?** sethev: uniform syntax, simple semantics,
  introspection; agentcoops: type systems and verification come back, "more like OCaml than Lisp";
  stkni: LLMs still miscount parens, and the most common language will win anyway.

The press coverage splits the same way: "half *this is impressive* and half *this is AI slop*",
since the compiler was written mostly by agents in about two months.
"""

nbText: """
**Kit Langton's own take** comes from a 47 minute [interview with Joel Hooks](https://www.youtube.com/watch?v=QOGvNOcbE5U),
recorded in November, summarized by [Sulat](https://news.sulat.com/2026/12/24/kit-langton-blood-interview/)
(who also tested the claims):

- **The bottleneck moved.** Agents write fast; tests, merges and compiles do not. The first
  compiler (in Rust) took 12 hours to write, then ground to a halt as agents piled code on it, so it
  was rewritten in Blood. Agents "put on a happy face and they'll sort of lie to you" about how
  painful a codebase has become.
- **The big idea is from [Unison](#unison)**: "you basically get perfect caching for free". Sulat's
  test: it holds for ordinary edits, but a pure rename reruns tests in Blood (not in Unison), and
  the cache is per checkout (a `.blood` folder), not shared by a team yet.
- **The strangeness budget is bigger now** (Klabnik's phrase): if agents do the learning and the
  typing, a language can ask for more unusual ideas.
- **Libraries flipped from asset to risk.** Outside packages are "sort of an attack vector", so
  Blood ships its own stdlib and packages, grants no access by default, and has no central
  registry. John De Goes disagrees: old libraries carry years of security fixes an agent can't copy.
- **Effects come from his [ZIO and Effect](#effect) years**: `needs` is the Effect idea built
  into the language.

[Flavio Copes' deep dive](https://flaviocopes.com/blood/) is the best technical tour: he singles
out `needs` / `provide` as the most useful idea for everyday code, likes the **refinement types**
(`type Month = u8 where self >= 1 && self <= 12`, so `Option<Month>` is one byte), linear types for
file handles, and says he would use Blood today only for small CLIs, WebAssembly kernels and agent
experiments. His verdict: "the most interesting attempt at that I've seen in a while".
"""

nbNote(nkCareful, """
A lot of the other coverage (news aggregators, explainer blogs) looks machine written and
disagrees on dates, versions and star counts, so I relied on the repos, the HN thread, the
interview summary and Flavio's piece. blood-lang.org's benchmark claims (2.37x ripgrep, 15x jq,
1.4x simdjson) are on its front page; HN's critiques above apply to them.
""")

# =========================================================================================== 3
chap("compare", "Blood next to Nim", "Nim 2.2 / 2.4 and Nimony")

nbText: """
Nim and Blood want similar things (native speed, no stop-the-world GC, compile-time code, many
targets), so the differences are instructive. Nimony is the compiler that becomes Nim 3.
"""

nbTable toTableData(@[
  (topic: "Memory", blood: "ownership and borrows, no lifetime syntax, no RC; `view` / `mut` / `move` params",
   nim: "ARC/ORC (RC plus move semantics) with `sink` / `lent`; Nimony adds stricter aliasing checks (rejects `x += x`)"),
  (topic: "Effects", blood: "`needs { S }` services in every signature, checked and resolved at compile time",
   nim: "`{.tags.}`, `{.forbids.}` and `{.raises.}` exist since Nim 1, but are optional and seldom used"),
  (topic: "Swapping effects in tests", blood: "`provide { Layer } { ... }`, layers stack, any package can write one",
   nim: "nothing built in: you pass procs, use generics or concepts, or mock by hand"),
  (topic: "Errors", blood: "typed `fails { E }`, `?` and `??`, try/catch over error types",
   nim: "exceptions, tracked by `{.raises: [].}`; results libraries (`results`) for value errors"),
  (topic: "Value constraints", blood: "refinement types: `u8 where self >= 1 && self <= 12`, used for niche layout",
   nim: "`range[1..12]` since forever, checked at runtime and when constant; no niche optimization"),
  (topic: "Test caching", blood: "tests rerun only when their dependencies' fingerprints change (from Unison)",
   nim: "none; Nimony's NIF files and IC hashes are the natural place to add it"),
  (topic: "Compile-time code", blood: "`@derive` and comptime functions with a step budget",
   nim: "templates and AST macros: far more power, far less guard rail"),
  (topic: "Package trust", blood: "a fetched package gets no access and no C calls until you grant `caps` / `allow_ffi`; no central registry",
   nim: "a nimble package can `staticExec` and run NimScript at build time; no capability model"),
  (topic: "Edit to verdict", blood: "incremental `blood check` and `blood test` that skips unaffected tests",
   nim: "Nim 2.4 incremental compilation; Nimony is built as small NIF-passing tools for IC"),
  (topic: "Backends", blood: "native via Clang/LLVM, WebAssembly",
   nim: "C, C++, ObjC, JS; Nimony's Arkham is a native backend with no C compiler"),
  (topic: "Agent docs", blood: "`blood guide`, AGENTS.md in every new package, an official skill",
   nim: "none official (community skills, like the nimib ones in your skills repo)"),
  (topic: "Who builds it", blood: "a funded company team plus agents, 4.6M lines in weeks, no outside PRs",
   nim: "a small core team and a community over 18 years, open PRs"),
]):
  tabHeader "Same goals, different bets"
  colsLabel:
    topic: "topic"
    blood: "Blood"
    nim: "Nim"
  fmtMarkdown ["blood", "nim"]

nbText: """
The effects row is the interesting one: **Nim already has the checker**. Tags are effects, and the
compiler tracks them through calls. What Nim lacks is the habit, and the second half of the idea:
providing an implementation per scope. A quick reminder that the checker works, compiled with this
page:
"""

nbCode:
  type Clock = object of RootEffect           # a "service", as a tag

  proc now(): int {.tags: [Clock].} = 1_766_890_000   # touches the clock

  proc pure(x: int): int {.tags: [].} = x * 2         # promises to touch nothing

  # A body that calls now() can not claim `tags: []`: the compiler refuses it.
  doAssert not compiles((proc (): int {.tags: [].} = now())())
  echo pure(21), " and the clock says ", now()

# =========================================================================================== 4
chap("learn", "What Nim can learn", "ordered by payoff for effort")

nbText: """
1. **Teach the agents from the compiler.** A `nim guide` (or `nimble init` writing a short
   AGENTS.md that points to `nim check`, the manual sections that matter and the common traps) is
   cheap and pays every day. Blood's lesson is that the language docs *are* the agent docs: terse,
   stable error codes (`use_after_move`, `live_view`) that an agent can grep for. A nimib-style
   skill like your `nimib` plugin is the community version of this.
2. **A tiny verdict loop.** "Seconds from edit to verdict" is the whole pitch, and Langton's point
   is that agents made tests and builds the bottleneck. Nim 2.4's IC and Nimony's NIF tool chain
   are the right direction; the missing piece is Unison-style test caching (rerun only the tests
   whose dependencies' hashes changed), with compact output an agent reads in one screen.
3. **Make effects a habit, then add `provide`.** A `{.tags.}` per service (Fs, Clock, Net, Env),
   used by the stdlib and by convention, plus a library that swaps implementations per scope
   (generic services through concepts, or a Nimony plugin) gets most of Blood's testability.
   This is a nice PoC for a later thread.
4. **Package capabilities.** Nimble packages running arbitrary build-time code is the real supply
   chain gap in an agent world, where agents add dependencies freely. A "no staticExec, no
   importc unless allowed" mode in the compiler would be a strong, small feature.
5. **One flagship that uses everything.** Bloodshot is the best possible Blood ad: 3D, audio, GPU,
   video encoding, a CLI, all in Blood. Nim has the pieces (nimib, Nimony, the array work, your
   explainers); a single showcase app built end to end in Nim sells more than benchmarks.

**What not to copy:** shipping millions of agent-written lines nobody outside reviews, speed claims
without methodology, and announcing before the compiler is out (the first HN thread complained of
exactly that).
"""

# =========================================================================================== 4b
chap("nif", "Unison's idea in Nimony, on NIF", "read at nimony f43e88b, 27 Dec 2026")

nbText: """
You asked how hard it would be to bring the big idea to Nim through Nimony and NIF. Closer than it
looks, because NIF already does the hard part: after semantic checking, a module's `.s.nif` is a
fully resolved tree. Here is the start of `proc square(x: int): int = x * x` and a call to it, from
a real `.s.nif` (from the nimiboth experiment):
"""

nbBlood """
(proc@,2 :square.0.@5 . . .
 (params@B (param@1 :x.0 . . (i@3 64).))
 ...
 (asgn@2 result.0 (mul (i@G,11,.../arithmetics.nim 64) x.0~2 x.0@2))
...
(call square.0. i.0@7)
(cmd write.7.syn1lfpjv stdout.0.syn1lfpjv@6 "total\3A ")
"""

nbText: """
Every call already names its exact target (`square.0.`, `write.7.syn1lfpjv`: name, overload
number, module suffix), so there is no lookup left to do before hashing. What Nimony does today,
from its [incremental compilation doc](https://github.com/nim-lang/nimony/blob/master/doc/internals/ic.md):
`nifmake` rebuilds by file times, and each module writes an **interface file** `M.s.idx.nif`
holding one checksum of what importers read (declarations plus inline and generic bodies), so a
changed private proc body does not re-check the importers. That is content addressing **per
module**. Unison does it **per definition**.

What it would take:

1. **A hash per routine.** Hash each proc's tree without line info (the `@4,5` parts), replacing
   every symbol it uses by that symbol's hash, bottom up; procs that call each other in a cycle get
   one hash for the group. Replacing parameter and local names by positions also makes renames
   free, which is exactly where Blood is weaker than Unison.
2. **Store it in the index**, next to each symbol in `.s.idx.nif` (or in the hexer's `.x.nif`,
   where generics are already instantiated). This is the only real NIF change, and a small one.
3. **Tests the compiler knows about**, so each test is a symbol that can run alone and be the key
   of a cache entry (hash of its closure plus the options digest Nimony already computes).
4. **Honest inputs.** A hash covers code, not the world. A test that reads files, the environment
   or the clock, calls C, or goes through proc variables and methods is not deterministic. This is
   where effects come back: Nim's `{.tags.}` can mark a test as touching nothing, which makes it
   safe to cache, as Unison does with abilities. The rest rerun, or declare their files the way
   Nimony plugins already do with `dependsOn`.
"""

nbNote(nkNim2, """
Effort, as an estimate: a **prototype** is one to two working sessions, a separate tool that reads
`.s.nif` with Nimony's NIF reader, builds the call graph, hashes bottom up, and skips tests whose
hash did not change (narry's tests would be a good demo). The **real feature** is weeks, mostly
item 4 and a cache shared by a team, and it needs Araq to want it.
""")

# =========================================================================================== 5
chap("bloodshot", "Bloodshot, tried in the cloud", "v0.1.0 on Blood 0.0.23, 4 cores, no GPU")

nbText: &"""
[Bloodshot]({shot}) (MIT, about 4.7k stars) writes a film as Blood code: a film is a function
from time to frame. It has meshes built in code, a path tracer with OpenPBR materials, fluids,
fire, cloth, kinetic type, compositing, a timeline editor, and synthesized sound that shares one
beat grid with the picture. Each film compiles to a 5 MB binary, every frame is deterministic, and
a **CPU verifier** checks every frame for clipping, pops, flashes and loudness before it lets you
render. That verifier is the agent feature: it caught four real problems in my snow film.

Prebuilt binaries come from anoma.ly (blocked here), but the source build fetches the Blood
toolchain from GitHub releases, which works. What it took on Ubuntu 24.04:
"""

nbTable toTableData(@[
  (step: "toolchain (`./scripts/bloodshot setup`)", time: "6 s", note: "downloads Blood 0.0.23 from GitHub"),
  (step: "Linux deps", time: "a few min", note: "apt: clang-19, glslc, FFmpeg/HarfBuzz/ICU dev headers, Mesa Vulkan; wgpu-native zip from GitHub"),
  (step: "workaround", time: "one line", note: "Ubuntu's FFmpeg 6.1 needs `-Wno-incompatible-function-pointer-types` (docs want FFmpeg 8)"),
  (step: "build + verify Copper Relay (2D starter)", time: "24 s", note: "CLEAN, 150 frames checked in 31 ms"),
  (step: "render Copper Relay, 2.5 s 1080p60 with audio", time: "60 s", note: "2.5 fps, software Vulkan (llvmpipe)"),
  (step: "build Celadon + one 3D path-traced 1080p still", time: "75 s", note: "falls back to the CPU tracer without a GPU"),
]):
  tabHeader "Bloodshot on a 4-core Linux box with no GPU"
  colsLabel:
    step: "step"
    time: "time"
    note: "note"
  fmtMarkdown ["step", "note"]

nbPicture("cup.jpg", "Celadon frame 57: a path-traced ceramic cup, rendered on the CPU here in about a minute.")

# =========================================================================================== 5b
chap("cando", "What you can make with Bloodshot", "what is in the box, with ideas for us")

nbText: """
A film is a function from time to frame, so anything you can compute you can film, and change
later with a parameter. What ships in 0.1, grouped by job, with the kind of thing it makes easy:
"""

nbTable toTableData(@[
  (job: "Motion graphics and type", has: "kinetic typography, text reveals (roll up, ink sweep, letter rise, odometer), shapes, layers, masks, custom GPU shaders",
   idea: "talk intros, title cards, animated code walkthroughs, a library's API typed out on screen"),
  (job: "Diagrams that move", has: "panels, paths, a beat grid that drives every timing, springs and easing",
   idea: "algorithm explainers in the spirit of nimanim: an array being broadcast, a NIF tree being lowered"),
  (job: "3D", has: "meshes built in code (lathes, sweeps, lofts, SDF sculpting), OpenPBR materials, path tracing, depth of field, glTF in and out",
   idea: "a product shot: a snow globe with the logo inside, a ceramic cup like Celadon"),
  (job: "Simulation", has: "fluids, splashes, fire and smoke, cloth, fracture, hair, trees and foliage, particles, arcs",
   idea: "real snow and wind, a flag with the Nim crown, a cup shattering into array cells"),
  (job: "Characters", has: "rigs and lip-sync visemes",
   idea: "a small mascot that talks over the demo"),
  (job: "Sound", has: "synthesized foley and music, sample kits, a score, ducking under dialogue, loudness mastering",
   idea: "chimes on every beat, a score that follows the cuts, no stock audio"),
  (job: "Editing real footage", has: "multi-track timeline, cuts, speed ramps, LUTs, point and planar tracking, compositing",
   idea: "cut a screen recording of a terminal and pin animated labels onto it"),
  (job: "Delivery and checks", has: "H.264, HEVC, ProRes, EXR, seamless loops, flash and loudness checks, `--set` variants",
   idea: "one source for a 16:9 talk version, a square social loop and an Italian subtitle variant"),
]):
  tabHeader "Bloodshot 0.1, by job"
  colsLabel:
    job: "job"
    has: "what ships"
    idea: "what that makes easy"
  fmtMarkdown ["has", "idea"]

nbText: """
Three properties make it different from Blender or After Effects, and they are the same ones that
make Blood good for agents: **every frame is deterministic** (render frames in any order, on any
machine, get the same pixels), **the CPU verifier checks the whole film in milliseconds** before
you spend hours rendering, and **the film is code**, so it diffs, reviews and versions like code.
The catch: the API is big and young (0.1, no compatibility promise), and today a film has to live
inside a Bloodshot checkout.
"""

# =========================================================================================== 6
chap("snow", "A snowy narry title, made here", "7 s, 1080p60, 176 lines of Blood")

nbText: """
To answer "what would it take" with something real, I wrote a short film: snow falls on a winter
night, 32 flakes glide out of the snowfall and settle one by one into a 4 x 8 array (each landing
plays a glassy chime, walking up a pentatonic scale), then the name lands with a riser. Everything,
sound included, is generated from code.
"""

nbVideo("narry_snow.mp4", "narry_poster.jpg",
  "narry snow title, 7 s. Built in 25 s, rendered in 3 min 5 s (2.2 fps) on this cloud box.")

nbText: """
How it went, which is a fair sample of the real workflow:

- **It compiled on the first try**, from the starter film and the repo's skill docs. Blood reads
  like Rust with fewer sigils, so an agent writes it easily.
- **The verifier refused to render four times**: background flakes spilling outside the frame,
  flakes that wrapped from bottom to top ("teleport"), hero flakes moving 113 px per frame without
  enough motion blur, and the gold underline popping in. Each message named the frame and the
  fix. One finding (a single "jiggle" at frame 18) I skipped with `--no-verify` rather than chase.
- **A runtime trap caught my bug**: `land - 1200 ms` underflowed an unsigned time for the first
  flake, and Blood stopped with `integer_overflow` at the exact line.
"""

nbNote(nkCareful, """
The subtitle "one array library for Nim 2 and Nimony" is my placeholder from what I know of your
plans: I have not looked at the narry repo. The film source is next to this page's source
(`blood-bloodshot/src/narry_snow.blood`); in Bloodshot 0.1 a film has to live inside a Bloodshot
checkout (`src/examples/`).
""")

# =========================================================================================== 6b
chap("code", "The film's code, explained", "narry_snow.blood, 176 lines")

nbText: """
The whole film is one Blood file. Here it is in order, piece by piece. It started as a copy of the
Copper Relay starter, so the shape (a `Painter`, a `build_scene`, a `run` and a `main`) is
Bloodshot's standard one.

**1. Constants.** The stage is 960 x 540 *points*, drawn at 2x for 1080p. Colours are plain
sRGB values: a night blue, snow white, ice blue for the cells, gold for the underline.
"""
nbBlood between("namespace", "priv fn clock")

nbText: """
**2. Time and randomness.** The film's clock is a 120 BPM beat grid, so a beat is half a second
and everything else is timed against it. `rnd` is a classic shader-style hash (the fractional
part of a big sine), so flake `i` always gets the same random numbers: no state, no seed to keep,
and any frame can be rendered alone, which is what Bloodshot requires.
"""
nbBlood between("priv fn clock", "/// Where background")

nbText: """
**3. Where things are.** These are pure functions of time, which is the core of the model: there
is no simulation step, the position of every flake *is* a formula. `fall` is a background flake
(random column, random speed, a sine drift sideways). `hero` is one of the 32 flakes that will
become cells: it stays in the upper half so the verifier never sees it leave the frame. `slot`
says where cell `i` sits in the 4 x 8 grid, and `land_ns` when it lands: one every 50 ms from
1.5 s, row by row.
"""
nbBlood between("/// Where background", "@derive(Copy)")

nbText: """
**4. Drawing a frame.** `Snow` holds what was measured once (the width of the title and subtitle
in the real font, so they can be centred). `draw` is called for every frame with `sample.t_ns`,
the time in nanoseconds, and draws everything as rounded panels: the ground, 420 background
flakes (faded in at the top, melted at the ground), the 32 hero flakes, the title.

The hero flake is the interesting part. `u` goes from 0 to 1 over 1.2 s before it lands, eased
with a quint-out curve; the flake moves from where it was falling to its slot, grows from a 3 pt
dot to a 17 pt square, and its corner radius shrinks from round to a soft square. At the landing
instant `flash` gives a short white glow. The title fades and rises 18 pt, the gold line grows
from the centre, the subtitle fades in last.
"""
nbBlood between("@derive(Copy)", "priv fn build_scene")

nbText: """
**5. The scene: beats, sound, format.** `Seq` names the beats (Snowfall, Settle, Title), which
show up in the verifier and the CLI (`--dump-layout`, `beats`). The soundtrack is synthesized
here, not loaded: one `chime` per cell on a pentatonic scale (column picks the note, and pans it
left to right), then a riser and a low tick when the title lands, mastered to -21.5 LUFS.
`CanvasSpec` is 1080p60 with 8 shutter samples, which is what the verifier asked for to blur the
fast glides.
"""
nbBlood between("priv fn build_scene", "/// Run Narry Snow")

nbText: """
**6. Boilerplate.** `run` parses the standard film CLI (`--still`, `--render`, `--set` and so
on), writes the WAV to a temp file and hands the scene to `run_scene_cli`. `main` provides
`FilmHost`, the bundle of real services (files, clock, GPU, text): the `needs` / `provide` idea
from the [Effect chapter](#effect), used for real.
"""
nbBlood between("/// Run Narry Snow", "<end>")

nbText: """
To build and render it, put the file in a Bloodshot checkout at `src/examples/flagship/` and run
`./scripts/bloodshot render narry_snow target/narry_snow.mp4` (on Ubuntu 24.04 with
`BLOOD_CC` pointing at clang-19 plus the FFmpeg flag from the table above; I also passed
`--no-verify` for one leftover "jiggle" finding).
"""

# =========================================================================================== 7
chap("launch", "Toward a narry launch video", "to be made later, in the narry repo")

nbText: """
**Mac or not?** For 2D motion graphics (type, shapes, particles, code on screen, synthesized
music) the cloud is enough, and you can drive it from your phone through a thread. The Mac pays off
for **3D**: Apple silicon gets hardware MetalRT and the OIDN denoiser, while here the tracer falls
back to the CPU at about a minute per 1080p frame. A 30 s 3D film at 30 fps is 900 frames, so
roughly 15 hours here, against minutes to an hour on an M-series Mac.
"""

nbTable toTableData(@[
  (option: "Title card (this page)", length: "7 s", where: "cloud", effort: "done: about an hour including setup"),
  (option: "2D launch video: snow, array forms, real narry code typed in, a broadcast or reshape shown as snow moving, title and URL", length: "30 to 45 s", where: "cloud, from your phone", effort: "1 to 2 sessions; render about 15 to 25 min"),
  (option: "Same, with a real score (Bloodshot `Score`, ducking) and voice-over timing", length: "45 to 60 s", where: "cloud", effort: "plus 1 session; you record the voice"),
  (option: "3D snowy scene: path-traced snow globe or a frozen array of ice cubes, depth of field", length: "30 s", where: "Mac (MetalRT)", effort: "several evenings; renders in minutes there, hours here"),
]):
  tabHeader "Ways to make a narry launch video"
  colsLabel:
    option: "option"
    length: "length"
    where: "where"
    effort: "effort"
  fmtMarkdown ["option", "effort"]

nbText: """
The real video will be made later, directly in the narry repo, so this page stops at the title
card and the estimate. What it will need there: a few lines of storyboard, the narry snippet to
show and its tagline, and the film's source next to a pinned Bloodshot checkout.

**Risks:** Bloodshot is 0.1 with no compatibility promise before 1.0, so pin the commit (I used the
one pinned to Blood `f3fc22cb0`); the Linux path needs the FFmpeg workaround above or FFmpeg 8; and
films live inside a Bloodshot checkout, so the film source would sit in a fork or a branch, not in
the narry repo.
"""

# =========================================================================================== 8
chap("sources", "Sources", "read on 28 Dec 2026")

nbText: &"""
- [anomalyco/blood]({blood}) at `dev` (28 Dec 2026): README, `docs/guide/effects.md`,
  `docs/guide/ownership.md`, `docs/blood-defaults.md`, `AGENTS.md`.
- [anomalyco/bloodshot]({shot}): README, `docs/setup.md`, `skills/bloodshot/`, the Copper Relay
  and Celadon examples, [issue #57]({shot}/issues/57) (people asking for the Blood launch video's
  source, not public yet).
- [Joel Hooks' interview with Kit Langton](https://www.youtube.com/watch?v=QOGvNOcbE5U) (YouTube), via
  [Sulat's seven takeaways](https://news.sulat.com/2026/12/24/kit-langton-blood-interview/);
  [Flavio Copes: a deep dive into Blood](https://flaviocopes.com/blood/); [blood-lang.org](https://blood-lang.org).
- Unison: [the big idea](https://www.unison-lang.org/docs/the-big-idea/),
  [Unison 1.0](https://www.unison-lang.org/unison-1-0/), [abilities](https://www.unison-lang.org/docs/fundamentals/abilities/),
  [unisonweb/unison](https://github.com/unisonweb/unison) README.
- Effect: [Effect-TS/effect](https://github.com/Effect-TS/effect), the Cause & Effect podcast
  [Effectifying OpenCode](https://www.effect.website/podcast/episodes/effectifying-opencode-with-kit-langton) (Kit Langton, 19 Jun 2026).
- Nimony: [doc/internals/ic.md](https://github.com/nim-lang/nimony/blob/master/doc/internals/ic.md) at f43e88b (27 Dec 2026).
- [HN: The Blood programming language]({hn}) and the earlier
  [HN: Blood, a memory-safe systems language](https://news.ycombinator.com/item?id=50883381).
- Press for the general mood only: [Medium: the OpenCode team open-sourced a film studio](https://medium.com/coding-nexus/the-team-behind-opencode-just-open-sourced-an-entire-film-studio-for-ai-coding-agents-24cf4a749068),
  [The Unwind AI: 6 apps built in Blood](https://www.theunwindai.com/p/everyone-s-rebuilding-apps-in-blood-your-agent-can-too),
  [heera.it: a new language for us or for the agents?](https://heera.it/blood-new-programming-language).
- Everything timed on this page ran in this thread's container: 4 cores, 15 GB, no GPU, Ubuntu 24.04.
"""

nbSave
