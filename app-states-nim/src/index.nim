## Moves, rules and pictures: what helps to reason about an app's states, as a tiny framework in
## Nim (bivio), shown on three apps of growing size: a turnstile, search as you type, and narry's
## snowflake app. Pictures are Mermaid text written by bivio from the walked states and drawn by
## nimaki at build time; one explorer (app/explorer.nim, Nim compiled to JS) lights them up.
## Build: sh deps.sh && nim r -d:release index.nim   (from this folder; writes ../index.html)
import std/[os, strutils, strformat, json]
import nimib
import tabelline, tabelline/nimib
import nimaki
import lib/[blocks, toc, bivio]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import cases/[turnstile, search, snowflake]
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)

nbInit
nb.doc.filename = src.parentDir / "index.html"
nb.title = "Moves, rules and pictures: a tiny framework for app states"
nb.useSignalStyle
nb.doc.context["stylesheet"] = %("""<meta name="claude:search" content="An explainer of what helps people and agents reason about the states of an app, as a tiny Nim framework: a machine of moves (yours and the world's), rules checked over every reachable state with shortest counterexamples, and diagrams drawn from the states. Three cases with explorers: a turnstile, search as you type with replies out of order, and a snowflake app. Survey of statecharts, 7GUIs, TLA+, XState and research.">""" & nb.doc.context["stylesheet"].getStr)
nbReview(tpage = "app-states-nim", tsource = "app-states-nim/src/index.nim")

const
  firstPage = "../snowflake-states/index.html"
  narryPost = "https://pietroppeter.github.io/narry/devlog/narry-0-1/"
  narryHome = "https://pietroppeter.github.io/narry/"
  nimakiRepo = "https://github.com/pietroppeter/nimaki"
  turnstileWiki = "https://en.wikipedia.org/wiki/Finite-state_machine#Example:_coin-operated_turnstile"
  sevenGuis = "https://eugenkiss.github.io/7guis/"
  todomvc = "https://todomvc.com/"
  harel = "https://www.sciencedirect.com/science/article/pii/0167642387900359"
  horrocks = "https://www.oreilly.com/library/view/constructing-the-user/0201342782/"
  statechartsDev = "https://statecharts.dev/"
  xstate = "https://stately.ai/docs"
  xstateGraph = "https://stately.ai/docs/xstate-graph"
  tla = "https://lamport.azurewebsites.net/tla/tla.html"
  spaTla = "https://arxiv.org/abs/2005.05627"
  mcUi = "https://www.um.edu.mt/library/oar/handle/123456789/27842"
  jackson = "https://mitpress.mit.edu/9780262528900/software-abstractions/"
  alloy = "https://alloytools.org/"
  quint = "https://github.com/informalsystems/quint"
  pLang = "https://p-org.github.io/P/"
  hypothesis = "https://hypothesis.readthedocs.io/en/latest/stateful.html"
  fastcheck = "https://fast-check.dev/docs/advanced/model-based-testing/"
  switchMap = "https://rxjs.dev/api/operators/switchMap"
  feldman = "https://www.youtube.com/watch?v=IcgmSRJHu_8"
  elm = "https://guide.elm-lang.org/architecture/"
  llmUml = "https://arxiv.org/abs/2604.00275"
  stateflow = "https://arxiv.org/abs/2403.11322"

proc explorer[S](id: string; m: Machine[S]): string =
  ## The box an explorer fills: a nimaki drawing for each view (drawn now, from the walked
  ## states), and the empty parts app/explorer.nim fills in.
  let sp = m.walk()
  result = &"""<div class="app bv" data-machine="{id}"><p class="app-title">{esc(m.name)}: every state, walked</p><div class="bv-views"></div>"""
  for v in m.views:
    result.add "<div class=\"bv-pic\">" & render(sp.picture(v).mermaid).svg & "</div>"
  result.add """<p class="ex-seen bv-seen"></p><div class="ex-card bv-card"></div>
<p class="ex-label">What can happen next (⏱ = the world)</p><div class="ex-moves bv-moves"></div>
<div class="row"><button class="bv-undo">↶ undo</button><button class="bv-reset">start again</button></div>
<p class="ex-label">What happened</p><ol class="ex-trail bv-trail"></ol>
<p class="ex-label">The rules</p><ul class="checks bv-rules"></ul></div>"""

proc report[S](m: Machine[S]): string =
  ## What `walk` and `judge` say, as text (for an nbCode output).
  let sp = m.walk()
  result = &"{m.name}: {sp.states.len} states, {sp.moveCount} moves\n"
  for r in m.rules:
    let v = sp.judge(r)
    result.add (if v.ok: "  ✓ " else: "  ✗ ") & r.name
    if not v.ok: result.add &"\n      broken in {v.bad} states; shortest way: " & sp.labelsTo(v.first).join(" → ")
    result.add "\n"

# ====================================================================== top
nbText: """
# Moves, rules and pictures <span class="points">⑂</span>
"""

nbLede &"""
What actually helps a person, or an agent, reason about an app whose states change: six ideas, a
framework of 250 lines of Nim that has them all, and three apps of growing size, each with an
explorer you can play. Every diagram is drawn by [nimaki]({nimakiRepo}) from states the framework
walked, so none can drift from the code. A follow-up to [Seven states, or 126,116?]({firstPage}).
"""

nbPrompt("Pietro", "29 Dec 2026", """
Okay, so what could be a framework that would help? Are there other frameworks to get inspired?
Should we make our own framework? What are the important stuff? So state machine as a concept is
important, but not the particular synthesis.

And try to get the important concepts which help and build a POC that implements it minimal and
explain it better of what would help in doing this kind of stuff. Also, I don't know if you
analyzed only the Snowflake app, but research, is there research in this kind of thing? What are
some example apps that people know about? The Hello World and this kind of thing that one can
reason about? Try to showcase this kind of POC in 2 or 3 cases of increasing complexity.
""")

nbTldr """
- **The six ideas**: all the state in one value; moves split into *yours* and *the world's*; rules
  written as sentences and checked in every state; the shortest way to a broken rule; pictures as
  *views* of the walked states, at any zoom; and those paths replayed as tests. A small bound on
  the inputs (three texts, three coins) is enough to find real bugs.
- **bivio** is that, in Nim: a `Machine` (start, moves, rules, views, a card), `walk`, `judge`,
  `picture`, `mermaid` and `tour`. No macros and no DSL: plain procs, so the app's own `update`
  can be the model.
- **The turnstile** (13 states), the hello world of state machines: it swallows your second coin.
- **Search as you type** (159 states), the classic UI race: with replies out of order, the list
  can settle on the wrong text. Keep only the latest reply: 141 states, both rules hold.
- **The snowflake app** (598 states; 1,198 on narry's home page): the three glitches of the first
  page, and one more on the home page, where a press before the script arrives reloads the page.
- **Should we make our own?** A small one, yes: nothing in Nim walks an app's states, and the useful
  part is small. Take the words from statecharts and XState, the checking from TLA+, the small
  scope from Alloy, the pure update from Elm.
"""

nbTocHere

# ====================================================================== ideas
nbText: """
## What helps: six ideas

Each comes from one of the tools surveyed below, and each answers a way the snowflake app was hard
to reason about.
"""

nbRawHtml """<ol class="ideas">
<li><b>All the state in one value.</b> The snowflake table was right but was one field of eight. A model that holds every field that decides what a press does is the only thing whose states you can count. (Elm's model, TLA+'s variables.)</li>
<li><b>Moves: yours, and the world's.</b> A press is a move; so is a timer firing, a reply arriving, a script loading. Bugs live where the world moves between two of your presses, so the world's moves must be listed too. (XState's events, TLA+'s actions.)</li>
<li><b>Rules as sentences.</b> "When the spinner stops, the list matches the box." Each rule is a few lines that say what must <i>always</i> hold, or what must <i>still be possible</i> from anywhere. (TLA+'s invariants and liveness.)</li>
<li><b>The shortest way to a broken rule.</b> Walk every state breadth first, and the first state that breaks a rule comes with the shortest list of moves to it: a story you can read and a bug you can reproduce. (Model checkers: TLC, Alloy.)</li>
<li><b>Pictures are views, drawn from the walk.</b> No one can read 598 states. Pick what to look at (the phase, the requests in the air, the hint) and each value becomes a box, each move between boxes an arrow, drawn by nimaki. The picture can't drift from the code, and you can zoom. (Statecharts' regions, XState's visualizer.)</li>
<li><b>Paths are tests.</b> The paths that use every arrow of a picture are a test suite of the diagram; a counterexample is a test too. Replay them in the real app. (XState's graph, model-based testing.)</li>
</ol>"""

nbText &"""
And one assumption that makes it all cheap, Daniel Jackson's **small scope hypothesis**
([*Software Abstractions*]({jackson})): most bugs show up in small cases. Three coins, a three-letter
word, three texts to type: thousands of states at most, walked in milliseconds, in the browser too.
"""

# ====================================================================== framework
nbText: """
## The framework: bivio

`lib/bivio.nim` (bivio is Italian for a fork in the road). A machine is plain data and plain procs:
"""

let bivioSrc = readFile(src / "lib" / "bivio.nim")
nbFile("`lib/bivio.nim`: the types", "nim",
  bivioSrc[bivioSrc.find("type\n  Who*") ..< bivioSrc.find("  Edge* = object")].strip)

nbText: """
And what it does with one, each a short proc of the same file:

- `walk(m)`: every reachable state, breadth first, with how each was first reached;
- `judge(space, rule)`: holds, or how many states break it and the nearest one; `labelsTo` gives
  the moves to it;
- `picture(space, view)`: boxes and arrows; `mermaid(picture)`: the text nimaki draws;
- `tour(space, picture)`: paths from the start that, together, use every arrow.

Nothing is generated by macros, and nothing asks the app to be written in a special way: a case is
a `moves` proc that copies the state and changes it, which is what an Elm-style `update` already
does. The explorers below run the same procs in your browser.
"""

# ====================================================================== case 1
nbText &"""
## Case 1: a turnstile

The [coin-operated turnstile]({turnstileWiki}) is the hello world of state machines: *locked*,
*unlocked*, and two inputs, a coin and a push. Every textbook draws the same two circles. With the
coins and the people counted (three coins at most), here it is:
"""

nbFile("`cases/turnstile.nim`, the moves", "nim", block:
  let t = readFile(src / "cases" / "turnstile.nim")
  t[t.find("func moves") ..< t.find("func show")].strip)

nbCode:
  echo report(turnstile())
  echo report(turnstile(credit = true))

nbText: """
The textbook machine is right, and it swallows coins: pay twice, and one push locks it again. The
picture of *the arm* is the textbook's two boxes and shows nothing wrong; switch the explorer's
picture to *coins not yet used* and the trouble has a box of its own. Whether that is a bug is a
choice; the rule makes the choice visible. The second version keeps your credit, and the same three
rules hold.
"""

nbRawHtml explorer("turnstile", turnstile())

# ====================================================================== case 2
nbText &"""
## Case 2: search as you type

A box that searches while you type sends one request per letter. Replies come back in any order:
the network does not promise otherwise. The usual bug is that the list settles on the results of
an older text. It is in so many apps that RxJS has an operator for it ([`switchMap`]({switchMap}):
drop every reply but the latest). Here the box holds a prefix of *nim*, you can type or delete, and
at most three requests are in the air.
"""

nbFile("`cases/search.nim`, the moves: yours, and the world's", "nim", block:
  let t = readFile(src / "cases" / "search.nim")
  t[t.find("func moves") ..< t.find("func matches")].strip)

nbCode:
  echo report(search())
  echo report(search(latest = true))

nbText: """
Three moves: type *n*, delete it, and the reply for *n* arrives. The box is empty, nothing is in
the air, and the list shows results for *n*. Two lines in `moves` are the whole difference between
the versions, and the pictures say it at a glance: the first has a box **Calm, list WRONG**; in the
second, that box does not exist.
"""

let pa = search().walk.picture(search().views[0])
let pb = search(latest = true).walk.picture(search(latest = true).views[0])
nbRawHtml &"""<div class="pair"><figure class="fig">{render(pa.mermaid).svg}<figcaption>First try: what you see</figcaption></figure><figure class="fig">{render(pb.mermaid).svg}<figcaption>Keeping only the latest reply</figcaption></figure></div>"""

nbRawHtml explorer("search", search())

nbText: """
The same picture, as tests: `tour` gives the paths that use every arrow of *what you see*. Replayed
against the real app (with a fake server that answers in the order the path says), they are the
race tests that are usually missing.
"""

nbCode:
  let sp = search().walk
  for p in sp.tour(sp.picture(search().views[0])): echo p.join(" → ")

# ====================================================================== case 3
nbText &"""
## Case 3: the snowflake app

The app of [the first page]({firstPage}), as it runs in [narry's post *narry 0.1*]({narryPost}), and
as it runs on [narry's home page]({narryHome}). Same `app.nim` in both. The home page loads its
3 MB script only when you scroll near it (`nbAppScriptLater`), so the home version has one more
move of the world, *the script arrives*, and before it the form is plain HTML: pressing grow submits
it and reloads the page (checked in the real page with Playwright: the address becomes `narry/?`
and the text is gone).
"""

nbCode:
  echo report(snowflake())
  echo report(snowflake(homepage = true))

nbText: """
Here views earn their keep. *The phase* is narry's own table. *The big crystal*, *the small
crystals* and *the hint* are the regions of the statechart on the first page, each drawn from the
same walk. Paint a broken rule and watch where it lands: the hint rule paints *“Try another text”*,
the snow rule paints *Growing* in the big crystal's view.
"""

nbRawHtml explorer("snowflake-home", snowflake(homepage = true))

proc sizes(): Tabella =
  type Row = tuple[app: string, states: int, moves: int, rules: int, broken: int, tour: int]
  var rows: seq[Row]
  template add(m: untyped) =
    let sp = m.walk
    var bad = 0
    for r in m.rules:
      if not sp.judge(r).ok: inc bad
    rows.add (m.name, sp.states.len, sp.moveCount, m.rules.len, bad, sp.tour(sp.picture(m.views[0])).len)
  add turnstile()
  add turnstile(credit = true)
  add search()
  add search(latest = true)
  add snowflake()
  add snowflake(homepage = true)
  tabella(rows, rownameCol = "app"):
    optCssTheme()
    optRowStriping()
    tabHeader "Three cases, six machines", "states walked, rules broken, and tests that cover the first picture"
    colsLabel {"states": "States", "moves": "Moves", "rules": "Rules", "broken": "Broken", "tour": "Tests"}

nbTable sizes()

# ====================================================================== examples
nbText &"""
## The usual examples

What people reach for when they explain or compare this kind of thing, roughly from small to large:

- **Hello worlds**: the [turnstile]({turnstileWiki}), the traffic light, the vending machine, the
  door (open, closed, locked). Two to five states, one input or two: good for the idea, too small to
  need a tool.
- **[7GUIs]({sevenGuis})** (Eugen Kiss): seven small GUIs chosen as a benchmark of GUI programming,
  from a counter to a spreadsheet: counter, temperature converter, flight booker (a form whose
  fields enable each other), timer (a clock and a slider), CRUD, circle drawer (undo and redo),
  cells. The flight booker, the timer and the circle drawer are the natural next cases for bivio:
  their bugs are exactly states that should not be reachable.
- **[TodoMVC]({todomvc})**: the same to-do app in every framework; the usual way to compare
  architectures, and XState's and Elm's tutorials both use it.
- **Async races**: search as you type (case 2), a form that saves while you keep editing, a request
  cancelled by navigation, double submit. Where UI bugs actually come from.
- **Distributed classics**, for TLA+ and P: two-phase commit, dining philosophers, a bank
  transfer, Paxos. An app's frontend and its server together are one of these.
"""

# ====================================================================== research
nbText &"""
## Research, and tools to take from

### On UIs as state machines

- David Harel, [*Statecharts*]({harel}) (1987): nested and parallel states, the base of everything
  below. Ian Horrocks, [*Constructing the User Interface with Statecharts*]({horrocks}) (1999): the
  book on doing it for UIs. [statecharts.dev]({statechartsDev}) is the friendly introduction.
- [Model checking user interfaces]({mcUi}) (University of Malta, 2008): a labelled transition system
  from the UI, temporal properties checked; it already notes that abstraction is what makes it fit.
- Gefei Zhang, [Specifying and model checking workflows of single page applications with TLA+]({spaTla})
  (2020): widgets as variables, user actions as actions, the checker finds design flaws.
- Richard Feldman, [*Making impossible states impossible*]({feldman}) (2016), and
  [The Elm Architecture]({elm}): one model, one `update`, types that rule bad states out.

### Tools

- **[XState and Stately]({xstate})**: statecharts in JS with a visual editor;
  [`xstate/graph`]({xstateGraph}) computes shortest paths to every state and turns them into
  tests. The closest thing to bivio, with a nicer editor and no rules.
- **[TLA+]({tla})** and **[Quint]({quint})**: specify, then model check invariants and liveness;
  bivio's `always` and `can still` are their two kinds of rule, in miniature.
- **[P]({pLang})**: communicating state machines as code, checked over interleavings; AWS's tool.
- **[Alloy]({alloy})**: bounded checking, and the small scope hypothesis it rests on.
- **Stateful property-based testing**: [Hypothesis]({hypothesis}), [fast-check]({fastcheck}):
  random sequences of moves, shrunk to a short one when a rule fails. The random cousin of `walk`.

### And agents

LLMs draft states and transitions well and guards and actions poorly
([Abdulkarim et al., 2026]({llmUml})); a machine to stand on improves their own task solving
([StateFlow]({stateflow}), 2024). Read together: let the agent write the moves and the rules, and
let a checker, not the agent, decide what can happen.
"""

# ====================================================================== own
nbText: """
## Should we make our own?

Yes, a small one, and bivio is about the right size. The reasons:

- **Nothing in Nim does it.** Synthesis generates fast machines, nim-typestates checks transitions
  in types, fsm.nim runs callbacks; none walks an app's states or checks rules.
- **The useful part is small.** Walking, judging, pictures and tours are 250 lines. A DSL, macros or
  a runtime would add weight and take away the best property: the model can be the app's own
  `update`, so it cannot drift.
- **The drawing is solved.** nimaki draws the Mermaid text, at build time or in the browser.

What it would need to be more than a page: the app written so its `update` is pure (narry's
`app.nim` is halfway: `states.nim` already is), a `bivio` test that prints ✓ or a path in CI, and a
tour replayed in Playwright. What it should not become: a framework the app must be written in.
"""

nbText &"""
## Sources

- bivio and the cases: `app-states-nim/src/` of claude-artifacts. The snowflake case follows narry's
  `docs/devlog/data/narry_0_1/app.nim` and `states.nim` at `87bb22c` (MIT, © 2026 Pietro Peterlongo).
- Diagrams: [nimaki]({nimakiRepo}) at `0b210ad`, Mermaid text from `bivio.mermaid`. Tables: tabelline.
- Everything linked above was read on 29 Dec 2026. Made with [nimib](https://github.com/pietroppeter/nimib).
"""

nbApp "explorer"

nbSave
addToc(nb.doc.filename)
