## Seven states, or 126,116? mratsim's Synthesis explained with a pot of water, then narry's
## snowflake app (the post "narry 0.1") modelled whole and checked state by state with bivio, a
## tiny model checker in Nim. The interactive parts are Nim compiled to JS (app/).
## Build: sh deps.sh && nim r -d:release index.nim   (from this folder; writes ../index.html)
import std/[os, strutils, strformat, json, tables, base64, algorithm]
import nimib
import tabelline, tabelline/nimib
import lib/[blocks, toc, diagrams, states, bivio, snowmodel, snowchecks, snowsynth]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)

nbInit
nb.doc.filename = src.parentDir / "index.html"
nb.title = "Seven states, or 126,116? The snowflake app as a state machine"
nb.useFrostStyle
nb.doc.context["stylesheet"] = %("""<meta name="claude:search" content="An explainer page on state machines for app logic: mratsim's Synthesis Nim library explained with an interactive pot of water, then narry's snowflake app modelled whole and model checked in Nim (bivio), with an explorer of all its states, counterexamples replayed in the real app, statecharts, and a survey of XState, TLA+, Quint, P, Alloy, model-based testing and agents.">""" & nb.doc.context["stylesheet"].getStr)
nbReview(tpage = "snowflake-states", tsource = "snowflake-states/src/index.nim")

const
  synthesisRepo = "https://github.com/mratsim/Synthesis"
  weave = "https://github.com/mratsim/weave"
  narryRepo = "https://github.com/pietroppeter/narry"
  narryPost = "https://pietroppeter.github.io/narry/devlog/narry-0-1/"
  narryCommit = "87bb22cd6019589a114f2126ad013884c8f42436"
  appNim = "https://github.com/pietroppeter/narry/blob/" & narryCommit & "/docs/devlog/data/narry_0_1/app.nim"
  statesNim = "https://github.com/pietroppeter/narry/blob/" & narryCommit & "/docs/devlog/data/narry_0_1/states.nim"
  harel = "https://www.sciencedirect.com/science/article/pii/0167642387900359"
  statechartsDev = "https://statecharts.dev/"
  scxml = "https://www.w3.org/TR/scxml/"
  xstate = "https://stately.ai/docs"
  xstateGraph = "https://stately.ai/docs/xstate-graph"
  tla = "https://lamport.azurewebsites.net/tla/tla.html"
  spaTla = "https://arxiv.org/abs/2005.05627"
  quint = "https://github.com/informalsystems/quint"
  pLang = "https://p-org.github.io/P/"
  alloy = "https://alloytools.org/"
  hypothesis = "https://hypothesis.readthedocs.io/en/latest/stateful.html"
  fastcheck = "https://fast-check.dev/docs/advanced/model-based-testing/"
  feldman = "https://www.youtube.com/watch?v=IcgmSRJHu_8"
  typestates = "https://github.com/elijahr/nim-typestates"
  fsmNim = "https://github.com/ba0f3/fsm.nim"
  stateflow = "https://arxiv.org/abs/2403.11322"
  llmUml = "https://arxiv.org/abs/2604.00275"
  dictEnc = "https://arxiv.org/abs/2507.07115"
  horrocks = "https://www.oreilly.com/library/view/constructing-the-user/0201342782/"

# ====================================================================== top
nbText: """
# Seven states, or 126,116? <span class="flake">❄</span>
"""

nbLede &"""
[narry's snowflake app]({narryPost}) (the *A snowflake generating app* box in the post *narry 0.1*:
type a text, press grow) has a table of its states: seven of them, drawn as a diagram in its post.
Here is what a state machine is, played with a pot of water; what mratsim's **Synthesis** does with
one in Nim; and then the snowflake app modelled whole, every state it can really be in visited by a
small model checker written for this page, with what it found replayed in the real app.
"""

nbPrompt("Pietro", "29 Dec 2026", """
So recently with narry I was working on one of the apps, the Snowflake app, in which you create
the snowflake 3 times, then from that it unlocks produce a batch of snow, from that it unlocks let
it snow. So there are states in the app, and I've seen that it's hard to reason about this kind of
thing. I do remember that a long time ago, before advent of code, Mamy Ratsimbazafy shared an app
about changing into states or something like that. […] I want to try and recover that post or
think about similar ideas, research similar ideas, and try to do something cool and nice, a small
POC in Nim for maybe mapping that app or mapping other apps with this kind of framework, and see
if it actually helps to reason about somewhat complex apps. Go wild.

Explain also to me Synthesis in a nice, playful way, interactive stuff, so that I understand what
it is. Then research if there are other things. So the idea is that when an app becomes complex and
you have stuff that happens, I think some kind of diagrams helps reasoning about it, not only the
human but also the agent. That's the gist.
""")

nbTldr &"""
- **[Synthesis]({synthesisRepo})** (Mamy Ratsimbazafy, 2019–2020) turns a declared list of states,
  events and transitions into one Nim proc where each state is a `goto` label: no allocation, no
  table at run time, and a Graphviz drawing for free. It was written for the [Weave]({weave})
  runtime. It still builds on Nim 2.2.4; on the JS backend it compiles but does not jump.
- **The snowflake app's table has 7 states. The app can be in 126,116** (with five texts to type):
  the table is the phase, and seven more fields (the crystal growing, the queue, the row, the small
  crystals, the hint) decide what a press does.
- **bivio**, 90 lines of Nim, walks all of them and checks eight rules. Five hold. Three break, each
  with the shortest way there: the app can say *“Try another text”* while the text field is hidden
  (reproduced in the real page), *“Twelve more are on their way”* stays after the last one fell, and
  while it snows a big crystal can still be growing, which pauses the snow.
- **Does it help?** Yes, but not as a picture: a diagram of 126,116 states helps nobody. What helps
  is a model you can run, rules you can check, and drawings in regions (Harel's statecharts) that
  stay small. For an agent it is the same, with one more gift: a counterexample is a test it can
  replay.
"""

nbRawHtml &"""<p class="open-app"><a href="{narryPost}">❄ Open the snowflake app</a> <span>in the post <i>narry 0.1</i>, the app this page models · <a href="{appNim}">app.nim</a> · <a href="{statesNim}">states.nim</a></span></p>"""

nbTocHere

# ====================================================================== pot
nbText: """
## A pot of water

A state machine is a few **states**, the **events** that can happen, and a rule for each state
that says, for each event, which state comes next. Water is the example Synthesis itself uses: it
is ice, water or steam, and a new temperature can move it. Put temperatures on the tape and run it.
"""

nbRawHtml &"""
<div class="app" id="pot">
<p class="app-title">The water machine, run like Synthesis runs it</p>
{waterSvg()}
<p class="wt-now" id="wt-now"></p>
<div class="wt-tape" id="wt-tape"></div>
<div class="row">
<button data-wt="-20">🧊 −20°</button><button data-wt="0">0°</button><button data-wt="50">💧 50°</button>
<button data-wt="100">100°</button><button data-wt="130">🔥 130°</button>
</div>
<div class="row"><button class="go" data-wt="run">▶ run the machine</button><button data-wt="clear">empty the tape</button></div>
<ol class="wt-log" id="wt-log"></ol>
</div>
"""

nbText: """
Three things to try:

- **100° exactly.** Water does not boil. The events are `100 < t`, `0 < t < 100` and `t < 0`, all
  strict, so at 100° no event is true and the *steady* rule keeps the state. That is not a bug of
  physics, it is the kind of gap that hides in guards, and the drawing of the machine shows the
  three tests side by side so you can see it.
- **The order.** In each state the events are tried in the order they were declared, and the first
  that holds wins. From ice, `0 < t < 100` is asked before `100 < t`.
- **The end of the tape.** Before anything else, each state asks if the tape is empty. That is an
  *interrupt*: a way out of every state, checked first.

**Plasma** is declared but no rule leads to it: Synthesis's drawing marks it unreachable. Spotting
a state nothing leads to, or one nothing leaves, is the first thing a machine you can draw gives you.
"""

# ====================================================================== Synthesis
nbText: &"""
## Synthesis, in one sitting

[Synthesis]({synthesisRepo}) is the library Pietro remembered: Mamy Ratsimbazafy (mratsim),
2019–2020, *a compile-time, procedure-based, low-overhead, no-allocation state-machine generator*.
You declare, with macros, the states (an enum), the events (an enum, each with a boolean test),
what happens on entry and exit, and the behaviours (*from this state, on this event, to that state,
doing this*). Then `synthesize` writes one ordinary proc that runs the whole machine.

It exists for [Weave]({weave}), mratsim's multithreading runtime, where a worker that runs out of
tasks, or a thread waiting on a future, is a small machine that must cost nothing: no heap, no
table looked up at run time, no virtual calls. So each state becomes a label of a `case` on a
variable marked `{{.goto.}}`, and assigning the next state *jumps* to it, as hand-written C state
machines do.

### What you write

Here is the snowflake app's own table handed to Synthesis. The rows are not copied: a macro reads
`moves` from narry's `states.nim` at compile time and writes one `behavior` per row, so the table
stays the one place where the moves are written.
"""

nbFile("`lib/snowsynth.nim`: the snowflake table as a Synthesis machine", "nim",
  readFile(src / "lib" / "snowsynth.nim"))

nbText: """
### Run it

The synthesized `replay` takes a tape of what happened and logs each move. A press the table has no
row for falls to the steady behaviour: nothing changes, exactly as `after` in `states.nim` says.
"""

nbCode:
  var tape = @[evGrown, evGrown, evSnow, evGrown, evBatch, evSnow, evBehind, evStop]
  tape.reverse()            # the machine pops from the end
  var trail: seq[string]
  replay(tape, trail)
  for line in trail: echo line

nbText: """
### What it writes for you

With `-d:debugSynthesis` the compiler prints the proc it made. This is its start; the whole proc is
250 lines, one branch per state, each asking the interrupt, then entry, then the events in order,
then the default, and an `assert` if none applied.
"""

let generated = readFile(src / "data" / "replay_generated.nim").splitLines
nbFile("generated by `synthesize(snowMachine)` (first 32 of " & $generated.len & " lines)", "nim",
  generated[0 ..< 32].join("\n"))

nbText &"""
It also writes the machine as Graphviz text (`toGraphviz`), a drawing where every event test is a
diamond and every state a circle, which is where its README's pictures come from:
"""

nbCode:
  echo snowDot.splitLines[0 .. 7].join("\n")
  echo "… ", snowDot.splitLines.len, " lines"

nbNote(nkCareful, """
**Synthesis needs C.** On the JS backend it compiles, but `{.goto.}` is ignored, so the assignment
of the next state does not jump and the proc falls into its own `assert` ("invalid transition from
state stNone"). That is why the pot above is a 120-line interpreter of the same rules, not Synthesis
itself. The repository's last commit is from April 2020 (`09bef6d`); it still builds and runs on
Nim 2.2.4, warnings aside.
""")

nbText: """
### Where it shines, and where it does not

Synthesis fits a machine that **runs to completion**: a loop that reads its input (a queue, a
channel, a tape) and decides, state by state, until it exits. Protocols, parsers, a thread's
scheduler loop. Its events are *tests on the data*, polled at each step, not messages that arrive.

A UI is the other kind: nothing runs, then a press or a timer arrives and one step happens. You
can feed Synthesis a tape of presses, as above, but the app does not live in one proc. What carries
over is the habit it forces: **name the states, name the events, write the moves in one place, and
let a tool draw and check them.** narry's `states.nim` already does that for the snowflake app. The
rest of this page is about what that table does not see.
"""

# ====================================================================== the table
nbText: &"""
## The snowflake app: the table says seven

The app is the snowflake to press of the post [*narry 0.1*]({narryPost}) ([open it]({narryPost}), it is the first box of the post): type a text, press
*grow*, a crystal grows from it; after three different texts a button makes a batch of twelve small
ones, then another lets it snow, in front of the page or behind it. Its moves are in
[`states.nim`]({statesNim}), and the post draws them:
"""

nbFigure(tableSvg(), "The table of `states.nim`, from its own `diagram()` (Mermaid text), drawn by nimaki: seven states, twelve rows.")

nbText &"""
> **3. What it can be doing.** These are all its states and what moves it from one to the next.
> The program asks this table, and the diagram is drawn from it.
>
> — *narry 0.1*, section 1

The table is right, and [`app.nim`]({appNim}) does ask it for every press. But the app's `Figure`
holds more than `state`. Seven more fields decide what the next press does:

- `growing`: a big crystal is growing in the drawing (it takes a few seconds);
- `name`: whose crystal it is;
- `next`: texts sent while one was growing, which grow after it, in order;
- `names`: the row of crystals grown so far (a text already in it is refused);
- `waiting`: small crystals of a batch still to grow (12 per press);
- `littleOn`: a small crystal is growing out of sight (only while no big one grows);
- the **hint** line, written by `update` from the phase, and by two other places.

The phase is one field of eight. The state of the app is all of them.
"""

# ====================================================================== bivio
nbText: """
## Walk every path

To see all of it, `lib/snowmodel.nim` copies the procs of `app.nim` that change those fields
(`update`, `happens`, `start`, `finish`, `growLittle`), line for line, with the drawing taken away.
`moves` lists everything that can happen next: what you can type or press (only what is on screen),
and what the timers do. Two things are made small so the states can be counted: you can type five
texts, not any text, and the small crystals still to come count as *none* or *some*.

Then **bivio** (Italian for a fork in the road), 90 lines of Nim in `lib/bivio.nim`, walks it:
breadth first from the start, every state once. The first path it finds to a state is a shortest
one, which matters later.
"""

nbCode:
  let sp = space()          # all five texts
  echo sp.states.len, " states, ", sp.edgeCount, " moves between them"
  var perPhase = initCountTable[State]()
  for s in sp.states: perPhase.inc s.state
  for p in State: echo "  ", align($perPhase[p], 6), "  ", p

proc growthTable(): Tabella =
  type Row = tuple[texts: string, states: int, moves: int, example: string]
  var rows: seq[Row]
  for n in 1 .. 5:
    alphabet = @texts[0 ..< n]
    let s = space()
    rows.add ($n, s.states.len, s.edgeCount, texts[0 ..< n].join(", "))
  alphabet = @texts
  tabella(rows, rownameCol = "texts"):
    optCssTheme()
    optRowStriping()
    tabHeader "How the states grow", "with the number of texts the reader may type"
    colsLabel {"states": "States", "moves": "Moves", "example": "Texts"}

nbText: """
Every text you could type multiplies the states: each can be in the row or not, growing, or in line.
With one text you never reach three crystals; with three, every rule below already breaks or holds
as it does with five.
"""

nbTable growthTable()

nbText: """
### Eight rules

A rule is something that should be true in every state (*always*), or a place you should always be
able to get back to (*can still*, from every state). Each is a few lines in `lib/snowchecks.nim`.
"""

nbFile("`lib/snowchecks.nim`, two of the eight rules", "nim", """
Check(title: "The hint only asks for what you can do", kind: always,
  said: "A hint that asks you to type a text is shown only while the text field is.",
  holds: func (a: App): bool = not a.hint.asksForForm or a.formShown),
Check(title: "Stop always brings you home", kind: stillPossible,
  said: "From every state, the start (nothing grown, nothing growing) can still be reached.",
  holds: func (a: App): bool = a.state == stNone and not a.growing and a.names.len == 0)""")

nbCode:
  for c in checks:
    let v = sp.judge(c)
    echo (if v.ok: "✓ " else: "✗ "), c.title,
      (if v.ok: "" else: &"   broken in {v.bad} states, nearest after {sp.path(v.first).len} moves")

nbText: """
The five that hold say the table and the screen agree: every button on screen is a row of the
table and every row has its button, the phase counts the crystals, and from anywhere you can get to
the snow and back to the start. The three that break are where the other fields meet the phase.
"""

nbCode:
  let hintCheck = checks[3]
  let first = sp.judge(hintCheck).first
  for i, m in sp.path(first): echo i + 1, ". ", m
  echo "→ hint: ", sp.states[first].hint, "   text field shown: ", sp.states[first].formShown

nbText: """
Read it as a story: three texts typed quickly (*bo* and *cy* wait in line behind *ana*), then
*ana* again while *bo* grows. The field takes it, because a text is checked against the row only
when its crystal is done. Then the batch; *let it snow*, which hides the field; then *ana*
finishes, is found in the row, and the hint says *try another text* to a reader who has no field
to type in. The phase did nothing wrong. The big crystal wrote to the hint while the phase
had hidden the form.
"""

# ====================================================================== explorer
nbText: """
## Explore it

Here is the same model in your browser, with three texts (*ana*, *bo*, *cy*): 598 states. Every
dot is one, grouped by its phase in the shape of the table. Blue buttons are what you can type or
press; dashed ones are what the timers do. Tap a dot to replay the shortest way to it, or a rule's
▶ to watch its counterexample.
"""

nbRawHtml """
<div class="app" id="explorer">
<p class="app-title">Every state of the snowflake app</p>
<canvas class="ex-map" id="ex-map" aria-label="Map of all the states, grouped by phase"></canvas>
<div class="ex-legend"><span style="--sw:var(--dot)">not seen yet</span><span style="--sw:var(--ink)">seen</span><span style="--sw:var(--bug)">breaks the rule you picked</span><span style="--sw:var(--ice)">you are here (ring)</span></div>
<p class="ex-seen" id="ex-seen"></p>
<div class="ex-card" id="ex-card"></div>
<p class="ex-label">What can happen next</p>
<div class="ex-moves" id="ex-moves"></div>
<div class="row"><button id="ex-undo">↶ undo</button><button id="ex-reset">start again</button></div>
<p class="ex-label">What happened</p>
<ol class="ex-trail" id="ex-trail"></ol>
</div>
<ul class="checks" id="ex-checks"></ul>
"""

nbText: """
Two things to notice while you play. First, how few dots you visit by hand: a reader of the app
walks one path, a tester a few dozen, and a bug lives on a path nobody walks. Second, the **It snows**
cluster: half its states have a big crystal still growing, and in those no small one starts.
"""

# ====================================================================== real app
let shot = "data:image/jpeg;base64," & encode(readFile(src / "data" / "dup-hint.jpg"))
nbText &"""
## Back in the real app

A counterexample is only worth something if the real app agrees. `data/replay.js` drives the
[published post]({narryPost}) with Playwright: grow *ana*, *bo*, *cy*, wait for each; press *a batch
of snow*; type *ana* again; press *let it snow* while it grows; wait.
"""

nbFigure(&"""<img class="shot" src="{shot}" alt="The snowflake app while it snows: the hint says You have that one already. Try another text, and there is no text field, only stop and move it to the background.">""",
  "The real page, 29 Dec 2026, 390 px wide: *“You have that one already. Try another text.”*, and no text field, only *stop* and *move it to the background*.")

nbFile("`data/replay.js` (the steps; run with Node and Playwright)", "javascript",
  readFile(src / "data" / "replay.js").splitLines[8 .. 18].join("\n"))

nbText: """
The other two are as the code reads, and smaller: after a batch, the hint keeps saying *twelve
more are on their way* once they have all landed (a sentence, not a state, but a sentence that was
true only for a while); and a big crystal that was growing when you pressed *let it snow* goes on
growing in the drawing and, since `tick` grows the small crystals only when no big one grows, the
snow stops coming for those few seconds. Each fix is a line, and none is applied here: the app is
narry's.
"""

# ====================================================================== statechart
nbText &"""
## Draw it so it stays small

126,116 dots are no diagram. The usual answer is David Harel's: in 1987 he gave state diagrams
[depth and orthogonality]({harel}), *statecharts*. A state can hold a machine, and regions can run
side by side, so a product of machines is drawn as its parts. The snowflake app is three regions,
and one line of text they all write. The three regions run side by side; the broken rule is where B writes the hint while A has hidden the field:
"""

for (title, svg) in regionSvgs():
  nbFigure(svg, "**" & title & "**")

nbNote(nkNim, """
Drawn by nimaki from Mermaid text. Mermaid can put the three regions in one diagram, side by side
(a `--` between them inside a composite state), and nimaki draws that too; on a phone it is too
small to read, so here they are three diagrams, one under the other. They run at the same time.
The map of all states in the explorer below stays a canvas of its own: it is hundreds of dots, a
scatter, not a diagram.
""")

nbText: """
This drawing is the useful one. Seven plus two plus two boxes, and the places where regions touch
are few and visible: C runs only while B is idle; all three write the hint; A hides the field.
Every bug the checker found sits on one of those touches. That is the general lesson: **the hard
part of an app's states is not any one machine, it is where two of them share something.**
"""

# ====================================================================== does it help
nbText: """
## Does it help?

For the snowflake app, honestly: the table was right and complete *for what it described*, and the
bugs were small. But they were found without anyone looking for them, each with the shortest way to
it, and one is plainly visible in the real page. Three things made the difference, and a diagram
alone is none of them:

1. **A model you can run.** The model is the app's own procs minus the DOM. If `app.nim` kept its
   `Figure` logic in a pure module, as it already does with `states.nim`, the model would not be a
   copy at all, and could not drift.
2. **Rules you can check.** Writing *the hint only asks for what you can do* took one line, and it
   is a sentence a designer would say. The checker turns it into "true in 598 states" or into a path.
3. **Pictures at the right size.** The phase table, or a statechart of regions, is what you think
   with. The full space is what the tool thinks with.

### And for an agent

The same three, with more weight. An agent reading `app.nim` sees `happens`, `start`, `finish`
and `tick` as separate procs, and has to imagine their interleavings, which is exactly what humans
and models are both bad at. Given a model and a checker, it can instead:

- **ask** instead of imagine: *can the hint ask for the field while it is hidden?* is a query with
  a yes or a no and a path;
- **turn every counterexample into a test**: the path is a list of presses, which `replay.js` played
  on the real page;
- **check its own change**: after editing the app, run the rules again; a fix that breaks *stop
  always brings you home* says so at once;
- **read the table, not the code**: research on LLMs and state machines finds they handle a machine
  given as a structured table better than as prose or code ([an industrial automation study, 2025]({dictEnc}),
  comparing encodings), and that they draft states and transitions well but guards and actions poorly
  ([Abdulkarim et al. 2026]({llmUml})), which is a reason to keep guards in code a tool can run.

This page is a small proof: an agent (the one that wrote it) found the first of the three bugs by
reading the code, *suspected* the third, and missed the second. The checker found all three, proved
the five rules that hold, and handed over replayable paths.
"""

# ====================================================================== research
nbText &"""
## Other things like this

### Drawing machines

- **Statecharts**, David Harel, *Statecharts: a visual formalism for complex systems* ([1987]({harel})):
  nested states, parallel regions, history. [statecharts.dev]({statechartsDev}) is a friendly
  introduction; Ian Horrocks' *[Constructing the User Interface with Statecharts]({horrocks})* (1999)
  is the book on doing it for UIs.
- **SCXML** ([W3C, 2015]({scxml})): statecharts as an XML standard.
- **XState and Stately** ([docs]({xstate})): the JavaScript statechart library and its visual
  editor; the drawing and the code are the same machine. Its [graph utilities]({xstateGraph})
  compute shortest paths to every state and turn them into tests, which is what bivio does here.

### Checking machines

- **TLA+** ([Lamport]({tla})): specify states and actions, and the TLC model checker walks every
  state, as bivio does, with temporal properties. Gefei Zhang modelled single page apps' widgets
  with it ([2020]({spaTla})).
- **Quint** ([Informal Systems]({quint})): TLA's logic with a typed, programmer-friendly syntax, a
  simulator and the Apalache model checker.
- **P** ([p-org]({pLang})): communicating state machines as a programming language, checked by
  exploring interleavings; used at AWS for S3, DynamoDB and more.
- **Alloy** ([alloytools.org]({alloy})): relational models checked within a bound, good for "can
  this configuration ever happen".

### Testing from a model

- **Stateful property-based testing**: Hypothesis' [rule-based state machines]({hypothesis}),
  fast-check's [model-based testing]({fastcheck}), QuickCheck's state machines. You write the model
  and the commands; the tool generates sequences and shrinks a failing one to a short one.
  bivio is the exhaustive cousin: no randomness, every state, shortest paths.

### Making states impossible

- **"Making impossible states impossible"** (Richard Feldman, [elm-conf 2016]({feldman})): design
  the types so that a bad combination cannot be built. In Nim 2.4, sum types do this well; see the
  [TEA in Nim](../tea-in-nim/index.html) page.
- **Typestates**: [nim-typestates]({typestates}) (elijahr) checks at compile time that a value
  moves only along declared transitions: a payment cannot be captured before it is authorized.

### In Nim

- [Synthesis]({synthesisRepo}): above. [fsm.nim]({fsmNim}): a small run-time FSM with callbacks.
  [nim-typestates]({typestates}): transitions in the type system. Nothing yet does what TLA+ or
  XState's graph do, walk all states and check rules, which is why bivio had to be written.

### State machines and agents

- [StateFlow]({stateflow}) (2024): an LLM solving a task as a state machine of steps, which gives
  control and fewer wasted calls.
- Recent work keeps finding the same thing: structure for the model to stand on (an explicit
  machine, a table) helps more than a bigger prompt.
"""

# ====================================================================== next
nbText &"""
## What it would take in narry

A proposal, nothing done: the apps of the devlog posts are narry's, and this page only reads them.

1. **Move the logic out of the DOM.** `app.nim` keeps `Figure` and its procs next to the DOM calls.
   Split it into `snowapp.nim` (a pure `App` and `update(app, event): App`, as in The Elm
   Architecture) and the page code. `states.nim` already took the first step.
2. **Put bivio and the rules next to it**, as a test: `nim r tests/snowflake_states.nim` prints ✓
   or a path. 598 states take milliseconds, so CI can run it on every change.
3. **Replay paths in the browser tests**: every counterexample, and one shortest path to each
   phase, as a Playwright run of the published page.
4. **Draw the regions**, not just the phase: the post's diagram could be the statechart above,
   drawn from the same module.

bivio itself (`lib/bivio.nim`) is generic: any `S` with a key and a `moves` proc. It could be a
small nimble package, or a skill for agents: *model the app's update, write the rules, walk it,
replay the paths.*
"""

# ====================================================================== sources
nbText &"""
## Sources

- Mamy André-Ratsimbazafy, [Synthesis]({synthesisRepo}) (README and `examples/water_phase_transitions.nim`,
  read and run 29 Dec 2026 at commit `09bef6d`, April 2020), MIT or Apache 2.0; and [Weave]({weave}).
- narry, [`states.nim`]({statesNim}) and [`app.nim`]({appNim}) at commit `{narryCommit[0 ..< 7]}`, MIT,
  © 2026 Pietro Peterlongo; `lib/states.nim` here is a copy. The post: [*narry 0.1*]({narryPost}).
- Harel, *Statecharts: a visual formalism for complex systems*, Science of Computer Programming 8
  (1987). Horrocks, *Constructing the User Interface with Statecharts* (1999).
- Zhang, [Specifying and Model Checking Workflows of Single Page Applications with TLA+]({spaTla}) (2020).
  Wu et al., [StateFlow]({stateflow}) (2024). Abdulkarim et al., [Structure- and Event-Driven Frameworks
  for State Machine Modeling with LLMs]({llmUml}) (2026). [Autonomous control leveraging LLMs]({dictEnc}) (2025).
- XState [docs]({xstate}) and [graph]({xstateGraph}); [Quint]({quint}); [P]({pLang}); [Alloy]({alloy});
  [Hypothesis stateful]({hypothesis}); [fast-check model-based]({fastcheck}). All read 29 Dec 2026.
- Made with [nimib](https://github.com/pietroppeter/nimib) and tabelline. Sources in
  `snowflake-states/src/` of claude-artifacts.
"""

nbApp "water"
nbApp "explorer"

nbSave
addToc(nb.doc.filename)
