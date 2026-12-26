## nimib-land, going wild: a first sketch of how nimib-land could be run from now on. A governance
## repository with the rules of a code factory, phases (the move, a brainstorm per repository,
## cool blocks, a Markdown parser, nimib for both Nim 2 and Nimony), what lives in nimib-land and what stays in
## Pietro's account, and an agenda for the syncs with Hugo. A sketch to discuss, not decisions.
## Build: sh deps.sh && nim r -d:release index.nim   (from this folder; writes ../index.html)
import std/[os, strutils]
import nimib
import tabelline, tabelline/nimib
import lib/[blocks, toc]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)

let here = currentSourcePath().parentDir

nbInit
nb.doc.filename = here.parentDir / "index.html"
nb.title = "nimib-land, going wild"
nb.useLabStyle
nbReview(tpage = "nimib-land-plan", tsource = "nimib-land-plan/src/index.nim")

const
  nimaki = "https://github.com/pietroppeter/nimaki"
  nimarray = "https://github.com/pietroppeter/nimarray"
  nimarraySite = "https://pietroppeter.github.io/nimarray/"
  nimarrayDecisions = "https://pietroppeter.github.io/nimarray/decisions/"
  nimarrayRoadmap = "https://pietroppeter.github.io/nimarray/roadmap/"
  tabellineSite = "https://pietroppeter.github.io/tabelline/"
  state = "https://pietroppeter.github.io/claude-artifacts/state-of-nimibland/"
  evolution = "https://pietroppeter.github.io/claude-artifacts/nimony-evolution/"
  onNimony = "https://pietroppeter.github.io/claude-artifacts/nimib-on-nimony/"
  marvdown = "https://pietroppeter.github.io/claude-artifacts/marvdown-openparser/"
  aMonth = "https://pietroppeter.github.io/claude-artifacts/a-month-with-claude/"
  artifacts = "https://pietroppeter.github.io/claude-artifacts/"
  skills = "https://github.com/pietroppeter/skills"
  nimibRepo = "https://github.com/pietroppeter/nimib"
  org = "https://github.com/nimib-land"
  visidata = "https://www.visidata.org/blog/2026/ai/"
  commonmark = "https://spec.commonmark.org/0.31.2/"

# ====================================================================== top
nbText: """
# nimib-land, <span class="land">going wild</span>
"""

nbLede """
A first sketch of how nimib and the nimib-land ecosystem could be built from now on, written
from the experiments of the last two months. It is meant as the start of a conversation with
Hugo, not as a set of decisions: every rule below is a proposal.
"""

nbHero readFile(here / "hero.svg"), """
Phase 1 in one picture: the boats leave Pietro's dock for nimib-land. The whale swims along.
"""

nbPrompt("Pietro", "24 Dec 2026", """
Since I've been doing a lot of automated programming, I think I start to have an idea of what the
development of nimib and the nimib-land ecosystem in the future might look like. […] a governance
nimib-land repo that tells you how we proceed, a code factory. […] There will be phases like the
migration of everything, but also we will brainstorm what we plan to do to improve the different
repos, cool blocks, and we set up rules so that we can go fast enough as we want. […] Which stuff
will reside in nimib-land, which on my own account, will depend on whether it's used also
elsewhere. […] We have social moments in which we talk and where we align. So we need to think a
bit more than what we usually do, and then we establish some guidelines, some rules, so that we
can proceed as fast as we want.
""")

nbTldr """
- **One governance repository** in nimib-land holds the shared way of working: the rules every
  repository starts from (an `AGENTS.md` "stage"), the decisions that hold for all of them, one
  roadmap across repositories, and the notes of every sync with Hugo.
- **The rules come from what worked**: nimaki (a byte-for-byte port of Pele, 139 pull requests
  since 12 Nov) and nimarray (about 90 pull requests in its first day). State lives in the
  repository, work goes in claimed steps with a post each, research and a referee where there is one, and
  an agent merges its own green pull request in a *fast lane* while anything public waits for a
  maintainer.
- **Seven phases**: the stage, the move to nimib-land, review mode in nimib, a brainstorm per repository, cool blocks,
  a Markdown parser of our own, and nimib for both Nim 2 and Nimony. Each ends with a milestone that looks back
  and plans the next.
- **What lives where**: nimib-land holds what exists for nimib and its users, or what Hugo and
  Pietro maintain together; a library with its own subject (tabelline, nanuq, xoffy) stays in
  Pietro's account, and an experiment starts there and moves when it meets the criteria.
- **Syncs with Hugo** are where the two of you align: few and well prepared, with an agenda
  written before, decisions proposed as pull requests and accepted in your own words. Between
  syncs the rules let the work go as fast as it can.
"""

nbTocHere

# ====================================================================== where from
nbText """
## Where this comes from

### The experiments of the last two months

Since the end of October almost everything new around nimib was built the same way: Pietro
decides and reviews, mostly from his phone, and Claude threads write the code, the pages and the
pull requests. Each project changed the way of working a little, and the last two wrote it down
as rules in their `AGENTS.md`.
"""

proc experimentsTable(): Tabella =
  type Row = tuple[project, size, taught: string]
  let rows: seq[Row] = @[
    ("[tabelline](" & tabellineSite & ")", "since 7 Nov: ~114 PRs, 0.1 on 10 Nov, 0.2 on 14 Nov", "OpenSpec specs with runnable examples, a book that finds gaps, review mode, the Munari look, one build / use-it / port thread per release"),
    ("[nimaki](" & nimaki & ")", "since 12 Nov: 139 PRs, about 80 devlog posts, 26 decisions", "port, don't rewrite; the reference is the spec (Pele), byte for byte on 2118 diagrams; state in the repo; Claude merges its own green PRs; Nim, Python and JS from one source"),
    ("[nimarray](" & nimarray & ")", "since 23 Dec: ~90 PRs in its first day, 33 decisions", "claim a step before starting; cases before code (NumPy's values); one source for Nim 2.4, Nimony and JS; decision quiz for hard choices; a phase ends with a milestone step that replans"),
    ("[claude-artifacts](" & artifacts & ")", "since 8 Oct: 66 PRs, about 40 pages", "research pages as nimib notebooks; one shared review mode; post-build checks (phonecheck, codeblocks) in CI"),
    ("[skills](" & skills & ")", "since 8 Nov: a nimib plugin of five skills", "skills with evals; a rule enters a skill only with evidence of an agent that got it wrong")]
  tabella(rows, rownameCol = "project"):
    optCssTheme()
    optRowStriping()
    tabHeader "What each experiment taught", "counted from the repositories on 24 Dec 2026"
    colsLabel:
      size: "Size"
      taught: "What it added to the way of working"
    fmtMarkdown cols("project", "size", "taught")

nbTable experimentsTable()

nbNote nkIdea, """
nimarray's `AGENTS.md` already says where this is going: its last phase ends with "an updated
stage (the rules, the tools and the site of this repository, cleaned of what is nimarray's own)
that the next libraries can start from", and asks whether that is a template repository, a post,
or [the operetta](""" & aMonth & """). The governance repository is the answer for nimib-land.
"""

nbText """
### Nim is changing under us

[Nimony, explained](""" & evolution & """) told the story: Nimony, the compiler meant to become
Nim 3, is a chain of small tools passing NIF files, self-hosting since April 2026, called
feature complete in October, with a Christmas release planned; Nim 2.4 (28 Oct 2026) already
ships incremental compilation built the Nimony way. [nimib on Nimony](""" & onNimony & """)
showed that a small nimib core compiles with both compilers (nimiboth built that page), and
that the cost is the ecosystem around it: Markdown first, then JSON, TOML and the JavaScript
blocks.

Two things follow for nimib-land:

- **New code should compile on Nim 2.4 and on Nimony** where it can, the way nimarray does. A
  Nimony canary in CI shows the day something breaks.
- **The Markdown parser is the biggest single blocker**, and it is also the oldest pain (PCRE
  through `std/re`, [two inputs that crash nim-markdown](""" & marvdown & """)). It earns a
  phase of its own.

### What nimib-land holds today

From the [State of NimibLand](""" & state & """) report (28 Oct) and the repositories today:
nimib and nimibook are still in Pietro's account, nimiSlides in Hugo's. The [nimib-land
organisation](""" & org & """) has nblog (last push May 2024, its SSG still a draft), nimibex
(one block, chat bubbles, docs in Aug 2026), nimiBoost (a VS Code extension, 2022), nimib.py
(Jan 2024), the nimib.land site and a few small ones (assets, redirect pages, nimconf24,
groviglio, nimibland-for-explorables). Open in nimib: `nbFile` with folding (#269) and code
blocks that behave on phones (#267).
"""

# ====================================================================== governance
nbText """
## A governance repository

### What goes in it

One repository in the organisation that every other one points to. A sketch of its layout:

- `AGENTS.md`: **the stage**, the rules every nimib-land repository starts from. A
  repository's own `AGENTS.md` says "adapted from the stage" and holds only what is its own,
  as nimarray's says it is adapted from nimaki's.
- `decisions/`: the records that hold for the whole organisation (`NNNN-slug.md`: context,
  decision, consequences; `proposed` until a maintainer accepts it in their own words).
- `roadmap.json`: one roadmap across repositories, phases and steps, each with an owner, so a
  thread claims a step in a small pull request before it starts.
- `syncs/`: one file per sync with Hugo: the agenda written before, the notes and decisions
  after.
- `template/`: a repository to copy: setup script, CI on Nim 2.4 and Nimony, a nimib site with
  review mode, `llms.txt`, a devlog.
- `skills/`: the nimib skills, moved from Pietro's personal skills repository (where they are
  today, as a plugin) once nimib-land is where nimib lives.
- A site on nimib.land: the stage, the decisions, the roadmap of every repository on one page,
  and a devlog across repositories.

### A name

- **`nimib-land/governance`**: says what it is; nobody has to be told.
- **`nimib-land/nimib-land`**: plain too, found by anyone looking for "how is nimib-land run".
- **`nimib-land/cantiere`**: a shipyard, where boats are built and repaired, in nimib's sailing
  theme and in the Italian of tabelline and diagrammari. Fun, but a newcomer has to be told.
- **`nimib-land/.github`** already exists (the organisation profile). It could hold the
  community files, but not a site and a roadmap.

Pietro's pick (review of 25 Dec): **`nimib-land/governance`**, with its site under nimib.land.

### The rules of the factory

Each rule below is already at work in at least one repository. The column on the right says
what would change for nimib-land, where there are two maintainers and real users.
"""

proc rulesTable(): Tabella =
  type Row = tuple[rule, origin, land: string]
  let rows: seq[Row] = @[
    ("State lives in the repository", "nimaki 0008, nimarray", "what a later session needs is in the repo (rules, roadmap, decisions, devlog), never only in a chat; so Hugo can follow the work without reading chats"),
    ("Work goes in steps, claimed first", "nimarray, nimaki", "one roadmap across repos; a thread claims a step in a small PR; one branch and one PR per step"),
    ("Every big step has a post", "Pietro, 12 Nov", "a devlog post explains the step; small fixes need none; posts of all repos show on nimib.land"),
    ("Research first, and a referee where there is one", "nimaki (Pele), nimarray (NumPy), tabelline (gt)", "a port or a standard has a referee (the CommonMark spec for Markdown, mdBook for nimibook): cases before code. Most of nimib is new and has none: there a step starts from research on how others do it (Jupyter, Quarto, Observable, mdBook), and the pages of real users are its tests"),
    ("Decisions are recorded, short and dated", "nimaki 0001, nimarray 0001", "org-wide records in the governance repo, the others in each repo; accepted only in a maintainer's own words"),
    ("A decision quiz, when it helps", "nimarray 0013", "a nice to have, not a rule: for a choice that is costly to undo, facts first, one question at a time, the recommendation last; a plain recommendation and question are fine otherwise"),
    ("Two lanes for merging", "nimaki 0009, nimarray 0007", "fast lane: an agent merges its own PR when CI is green and it touched only its step; slow lane: the public API, a release, a new dependency, CI cost, a moved repository, anything a user sees, waits for the repository's maintainer"),
    ("A phase ends with a milestone step", "nimarray 0042, 0043", "the step shows the milestone reached, looks back (and changes the stage), and plans at least the next phase"),
    ("Side quests", "nimarray", "now and then a playful use of the library, or a piece of history; it never holds up a step"),
    ("Two compilers", "nimarray 0002, nimib on Nimony", "new code compiles on Nim 2.4 and Nimony where it can; a Nimony canary in CI for the rest"),
    ("Blocks, not HTML; Nim, not Python", "Pietro, 8 and 10 Nov", "pages use custom blocks and a style module; tools are written in Nim"),
    ("Outside is read only for agents", "nimarray", "agents open no issues or PRs on other people's projects; for nimib's users (63 public repos use nimib), an agent prepares the fix and a maintainer sends it"),
    ("Review on a phone", "every repo", "a published preview before asking to merge, review mode on every page, a CI change says what it costs"),
    ("Say how it is made", "claude-artifacts README", "every repository says how much of it agents wrote, on the [visidata scale](" & visidata & ")")]
  tabella(rows, rownameCol = "rule"):
    optCssTheme()
    optRowStriping()
    tabHeader "Rules of the factory", "proposed for the stage; each one tried somewhere already"
    colsLabel:
      origin: "Where it comes from"
      land: "In nimib-land"
    fmtMarkdown cols("land")

nbTable rulesTable()

nbText """
### Who does what

The rules are there so that the syncs can be few and the work between them fast. The split
below is the proposal to discuss first, because the rest depends on it.
"""

proc whoTable(): Tabella =
  type Row = tuple[what, who: string]
  let rows: seq[Row] = @[
    ("Goals, phases, what a project is for", "Hugo and Pietro, at a sync"),
    ("An org-wide decision (the stage, a move, a new repository)", "both maintainers"),
    ("A decision in one repository", "that repository's maintainer (nimiSlides: Hugo; tabelline: Pietro; nimib: both)"),
    ("A release and its version", "the repository's maintainer"),
    ("Steps: claim, build, post, PR, merge in the fast lane", "agents, one thread per step"),
    ("Replanning at a milestone", "an agent proposes, a maintainer accepts"),
    ("Anything sent outside nimib-land (forum, other projects)", "a maintainer, from a draft an agent wrote")]
  tabella(rows, rownameCol = "what"):
    optCssTheme()
    optRowStriping()
    colsLabel:
      what: "What"
      who: "Who decides or does it"

nbTable whoTable()

nbNote nkCareful, """
Hugo has not seen any of this yet, and nothing here assumes his answers. He may want a slower
lane for nimib itself, his own way of working with agents, or none: the stage should work for a
maintainer who writes every line by hand as well.
"""

# ====================================================================== phases
nbText """
## Phases

Seven phases, each ending with a milestone step that looks back and plans the next one in detail,
as nimarray does. Only phases 0, 1 and 2 need to be in order: the brainstorm, the blocks and the
parser can run side by side once review mode is in nimib.

Every step of every phase is reviewed the same way: a published preview of its pages, read on a
phone with **review mode** (✎ Review: select text, comment, export), and the export pasted back to
the thread, which applies each comment and says what it changed. It is how this page was
reviewed, and it moves into nimib in phase 2, a short phase of its own, so every nimib page has it.
"""

nbPhases @[
  Phase(n: "0", title: "The stage", goal: "The governance repository with a first `AGENTS.md`, the first decision records (the lanes, who decides what, the move), the template, and a first sync with Hugo.", milestone: "Hugo and Pietro accept the first records, in their own words."),
  Phase(n: "1", title: "The move to nimib-land", goal: "nimib and nimibook move (nimiSlides if Hugo wants it), with redirects for their GitHub Pages sites (they do not follow a transfer: pietroppeter.github.io/nblog is a 404), the Nimble package list, the docs, the skills and the links of the 63 public repositories that use them.", milestone: "`nimble install nimib` comes from nimib-land, CI is green everywhere, and every old docs link lands on the new page."),
  Phase(n: "2", title: "Review mode in nimib", goal: "One review mode for every nimib page, from the copies in tabelline (where it is made), xoffy, nimarray and claude-artifacts: `nbReview` and its script in nimib, its styles from the page's tokens, the export format and the nimib-review skill beside it. It comes first after the move because every later step is reviewed with it, and each copy drifts a little more every week.", milestone: "tabelline, nimarray and claude-artifacts import it from nimib and delete their copies; an export from a plain nimib page is applied by the skill."),
  Phase(n: "3", title: "A brainstorm per repository", goal: "Each repository gets the stage, a roadmap and a first plan: what it is for, what to drop, what to build. Seeds are below.", milestone: "Every repository has a roadmap with its first phase in steps; the ones nobody will work on are archived, said plainly."),
  Phase(n: "4", title: "Cool blocks", goal: "The blocks that pages made for tabelline, nimarray and claude-artifacts keep reinventing become nimib or nimibex blocks, each with a page and a referee.", milestone: "A page built from nimib and nimibex blocks only, with no HTML of its own."),
  Phase(n: "5", title: "A Markdown parser", goal: "A CommonMark parser in Nim with no PCRE, for Nim 2.4, Nimony and JavaScript, checked against the spec's examples.", milestone: "All 655 CommonMark examples pass on the three targets, and nimib uses it."),
  Phase(n: "6", title: "nimib for Nim 2 and Nimony", goal: "The portable core of nimib on Nimony, from the nimiboth design: blocks as plain objects, one shim per compiler difference, swappable Markdown.", milestone: "nimib's own docs build with Nimony, and the two builds differ only where they print the compiler's name.")]

nbText """
### Seeds for the brainstorm

- **nimib**: `nbFile` with folding (#269) and phone-friendly code blocks (#267) to land; review
  mode moved in from tabelline, for every notebook; `llms.txt` and the reference in Markdown for
  agents (nimarray decision 0031) as a feature of every nimib site; a redesign of its styling
  so a page can bring its own look; off fusion and PCRE; a
  release that says what 0.5 is.
- **nimibook**: the Munari look as a theme; search; a book built by Nimony; the chapters of
  tabelline's book as its showcase.
- **nblog**: the SSG it never got, now that nimib 0.4's JSON backend removes the old blocker;
  or nimib.land's devlog becomes the blog, and nblog is archived.
- **nimibex**: one module per block, as decided in January, with the blocks of phase 4.
- **nimiSlides**: Hugo's call; slides drawn from the same blocks, and a `.pptx` way out through
  xoffy.
- **nimib.py** and **nimiBoost**: decide whether anyone will work on them; archive with a note
  if not.

### Cool blocks

Blocks that pages already have, in one repository or another, and would serve every nimib user:

- `nbTable`, from tabelline; `nbDiagram`, Mermaid text drawn at build time by nimaki (no
  JavaScript, no CDN).
- `nbToc` with the ↑ back to it, and `nbNote` cards, from every page of the last month.
- `nbTabs`, `nbBeside`, `nbFoldCode` (now `nbFile`), `nbPrompt` (the message that started a
  page), `nbParts`.
- A live sketch block: p5nim code compiled with `nim js`, as in the Nature of Code page.
- An array picture block from nimarray's drawing module; a NIF explorer from nimib on Nimony.
- A REPL block from cicak, a Nim read-eval-print loop, for pages a reader can change.
- Front matter read by yammy (typed YAML) for nblog and nimibook.

### The Markdown parser

Why our own: nim-markdown passes 611 of the 655 CommonMark examples, crashes on two inputs,
depends on PCRE and does not compile on Nimony; marvdown passes 222. Two ways:

- **Port nim-markdown off PCRE** to nim-regex: 82 regular expressions, two of them with back
  references to write by hand, one or two days. Fixes the PCRE problem now, not Nimony.
- **A new parser, nimaki-style**: a port, not a rewrite, of a reference implementation
  (commonmark.js or markdown-it, both small and with a licence to check first), byte for byte
  on the [spec's examples](""" & commonmark & """) and then on GitHub's extensions, one source
  for Nim 2.4, Nimony and JavaScript.

The first now and the second as phase 5 would not waste either. A name, for later: `ribasso`
(Italian for markdown, as in a price) or `marea` (the tide).
"""

# ====================================================================== where
nbText """
## What lives where

A rule of thumb: **nimib-land holds what exists for nimib and its users, what the two of you
maintain together, and what other nimib-land repositories depend on. A library with a subject of
its own stays in Pietro's account**, even when its pages are nimib pages. An experiment starts
in Pietro's account, where it is free to break, and moves when it meets the rule; nimarray, for
example, would move to SciNim, not to nimib-land, if it works.
"""

nbRepos @[
  Repo(name: "nimib", tag: "land", size: "phase 1", what: "the core; both maintainers"),
  Repo(name: "nimibook", tag: "land", size: "phase 1", what: "books of nimib pages"),
  Repo(name: "nimibex", tag: "land", size: "already there", what: "the blocks of phase 4"),
  Repo(name: "nblog, nimiBoost, nimib.py", tag: "land", size: "already there", what: "revive or archive, at the brainstorm"),
  Repo(name: "the governance repo", tag: "land", size: "phase 0", what: "the stage, decisions, roadmap, syncs"),
  Repo(name: "the Markdown parser", tag: "land", size: "phase 5", what: "a layer any Nim program can use, and nimib's own on top; such a core dependency that it lives with nimib"),
  Repo(name: "nimiSlides", tag: "decide", size: "Hugo's", what: "Hugo decides whether it moves"),
  Repo(name: "nimaki", tag: "home", size: "a Pele port", what: "for every Mermaid user: stays in Pietro's account, and nimibex's diagram block depends on it"),
  Repo(name: "review mode, Munari look", tag: "land", size: "in tabelline", what: "move into nimib and nimibook, then tabelline imports them"),
  Repo(name: "tabelline, xoffy, nanuq", tag: "home", size: "libraries", what: "their own subject; their docs are nimib pages"),
  Repo(name: "diagrammari, cicak, yammy, p5nim", tag: "home", size: "libraries", what: "used by nimib pages, not made for them"),
  Repo(name: "skills, claude-artifacts", tag: "home", size: "personal", what: "the nimib skills move to the governance repo; the rest stays"),
  Repo(name: "nimarray", tag: "away", size: "an experiment", what: "to SciNim if it works, as its AGENTS.md says")]

nbNote nkCareful, """
The line between "for nimib" and "used by nimib" is not always sharp: nimaki and the Markdown
parser were on it (Pietro's review: nimaki stays in his account, the parser goes to nimib-land). A test that settles most cases: would Hugo be expected to review its pull
requests? If yes, nimib-land.
"""

# ====================================================================== syncs
nbText """
## Syncs with Hugo

### Few moments, well prepared

Pietro's point: the syncs are the social moments where the two of you talk and align, so they
should carry the thinking, and the rules should carry everything between them. A proposal:

- **Every three or four weeks**, an hour, and an extra one at the end of a phase.
- **An agenda written before**, by an agent, in `syncs/`: what happened since the last sync
  (from the roadmap and the merged PRs), the decisions waiting as proposed records, and the
  questions, each with the facts needed to answer it.
- **Decisions as pull requests**: a proposed record waits for the sync, or for an approval in
  writing in between; the notes quote what each of you said.
- **Between syncs**, the fast lane runs and the roadmap shows where everything stands.

### An agenda for the first sync

1. Where nimib-land stands: the [State of NimibLand](""" & state & """) report and this page.
2. How Pietro works now: a look at nimarray's [roadmap](""" & nimarrayRoadmap & """) and
   [decisions](""" & nimarrayDecisions & """), and what it took.
3. The way of working for nimib-land: which rules hold everywhere, the two lanes, who decides
   what. How Hugo wants to work, with agents or without.
4. The move: go or no go for each repository, in which order; nimiSlides.
5. What Hugo wants to build or own in the next months.
6. The Markdown question: the port off PCRE now, a parser of our own later?
7. Nimony: how far to go, and when.
8. The next syncs: how often, and where the notes live.

### Questions for Hugo

- Should nimib itself have a slower lane than the other repositories, with every PR reviewed
  by one of you?
- Is the stage for every repository, or only for new ones?
- How much should nimib-land say about agents writing its code, and where?
- Does nimiSlides move, and does it take the stage?
- Is there something you have wanted to do in nimib for a long time that this could unblock?
"""

# ====================================================================== ideas
nbText """
## Ideas not yet placed

Jotted down from the experiments, to sort at the brainstorm:

- **nimib as the literate tool of Nim 3**: Nimony writes docs from checked NIF (its `dagon`); a
  nimib page could read the same NIF and show code next to its types.
- **A site that serves agents**: every nimib site writes an `llms.txt` and its reference in
  Markdown and JSON, as nimarray's does; agents then use nimib well without a skill.
- **Styling that pages can build on**: the looks made in the last two months (Munari and its
  palettes, the sea of this page, the lab notebook, Tessere) each worked around nimib's default
  theme. They point to a redesign of nimib's styling: tokens, a style module and CSS hooks for
  blocks, so a page brings its look without fighting the defaults.
- **What it took**: an effort post at each milestone, from the usage every thread records, as
  tabelline's 0.2 had.
- **nimib in the browser**: pages that compile Nim for the reader, from cicak and the
  `nim js` blocks.
- **Packages beyond Nimble**: nimib on conda-forge, from the conda-for-nim experiment.

## How this page is built

A nimib page in `nimib-land-plan/src/index.nim`, with the blocks and style module of the
nim-array-api page restyled for the sea (`lib/`), tables by tabelline, the contents built from
the headings at build time (`lib/toc.nim`) and the shared review mode. Counts of pull requests
and decisions were read from the repositories on 24 December 2026.
"""

nbSave
addToc(nb.doc.filename)

block:
  let path = nb.doc.filename
  const search = """<meta name="claude:search" content="A sketch of how the nimib-land open source organisation could be run: a governance repository with the rules of an agent-driven code factory, seven phases from moving the repositories to a new Markdown parser and support for Nim 2 and Nimony, criteria for which projects live in the organisation, and an agenda for the maintainers' syncs. A planning memo with tables, phase cards and a drawing of boats sailing to an island.">"""
  writeFile(path, readFile(path).replace("</title>", "</title>\n" & search))
