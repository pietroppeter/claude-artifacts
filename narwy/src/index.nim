## narwy: a proof of concept of one dataframe interface for Nim, over nanuq, Datamancer and a backend of its own.
## The figures run narwy's own backend, compiled to JS (app/counter.nim); the other two libraries' answers are in
## data/answers.json, written by answers.nim. Build: see README.md (writes ../index.html)
import std/[os, strutils, strformat, json, tables]
import nimib
import tabelline, tabelline/nimib
import nimaki
import lib/[blocks, toc, hero, questions]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review                   # tabelline's review mode, from shared/review (config.nims)

nbInit
nb.doc.filename = src.parentDir / "index.html"
nb.title = "A narwhal, a bear and a wizard: one dataframe interface for Nim"
nb.useArcticStyle
nb.doc.context["stylesheet"] = %("""<meta name="claude:search" content="narwy, a proof of concept: one dataframe interface for Nim after Narwhals, over nanuq (Polars), Datamancer and a backend of its own that runs in the browser. Playable figures, how a backend is added, random programs that compare the three, speed, and what broke.">""" & nb.doc.context["stylesheet"].getStr)
nbReview(tpage = "narwy", tsource = "narwy/src/index.nim")

const
  narwhals = "https://narwhals-dev.github.io/narwhals/"
  narwhalsUsers = "https://narwhals-dev.github.io/narwhals/ecosystem/"
  nanuqRepo = "https://github.com/pietroppeter/nanuq"
  datamancer = "https://github.com/SciNim/Datamancer"
  tabellineRepo = "https://github.com/pietroppeter/tabelline"
  nimakiRepo = "https://github.com/pietroppeter/nimaki"
  nimony = "https://github.com/nim-lang/nimony"
  polars = "https://pola.rs"
  palmer = "https://allisonhorst.github.io/palmerpenguins/"
  source = "https://github.com/pietroppeter/claude-artifacts/tree/main/narwy/src"

let made = parseJson(readFile(src / "data" / "answers.json"))
var ms = initTable[string, float]()
for l in readFile(src / "data" / "speed.tsv").strip.splitLines:
  ms[l.split('\t')[0]] = parseFloat(l.split('\t')[1])

proc thousands(n: int): string = insertSep($n, ',')
proc lines(file: string): int = readFile(src / file).strip.splitLines.len
proc draw(text, caption: string) = nbFigure(render(text).svg, caption)
let programs = made["many"].getInt
let penguinQuestions = groups.len * aggs.len * stops.len
const firstJs = 786   # ms, on 31 Dec 2026, before core.nim used Map in JavaScript
doAssert made["bad"].getInt == 0

# ====================================================================== top
nbHero hero()

nbText: """
# A narwhal, a bear and a wizard: one dataframe interface for Nim
"""

nbLede &"""
narwy is a proof of concept. You write a function on dataframes once, and it works for callers who use
[nanuq]({nanuqRepo}), for callers who use [Datamancer]({datamancer}), and in a web page, where narwy brings
a small dataframe of its own. The figures below run it in your browser.
"""

nbPrompt("Pietro", "31 Dec 2026", """
New idea: narwy, dataframe interface library for nim following narwhals. Zero dependencies and it should
support nanuq, datamancer and its own minimal backend (zero dependency so that it works on js)
""")

nbTldr &"""
- **What it is for**: a library that draws charts or prints tables should accept any dataframe. With narwy it
  does, and gives back the type it was given.
- **It works on three backends**: {thousands(programs)} random programs gave the same answers on nanuq,
  on Datamancer and on narwy's own backend.
- **A backend is small**: the one for Datamancer is {lines("lib/narwy/datamancer.nim")} lines, the one for nanuq
  {lines("lib/narwy/nanuq.nim")}.
- **Not ready to use**: no dates, one kind of join, about twenty operations, and it does not compile on
  Nimony yet. narwy has no repository of its own; the code is [beside this page]({source}).
"""

nbTocHere

# ====================================================================== cast
nbText &"""
## Three libraries hold the same table

A dataframe is a table whose columns have names and types. Nim has two libraries for them, and narwy adds a
third, tiny one:

- **The bear** is [nanuq]({nanuqRepo}), named after the polar bear. It gives Nim the engine of
  [Polars]({polars}), a fast dataframe library written in Rust.
- **The wizard** is [Datamancer]({datamancer}), written in Nim by Vindaar and part of SciNim, the group of
  scientific packages for Nim. ggplotnim, a plotting library for Nim, is built on it.
- **The narwhal** is narwy. In Python, [Narwhals]({narwhals}) lets a library such as Altair, Plotly or
  scikit-learn accept dataframes of several kinds ([its list of users]({narwhalsUsers})). narwy tries the
  same idea in Nim.

Here is what an author of a library writes. `fromNative` wraps whatever dataframe comes in, the query is written
once, and `toNative` gives back the caller's own type:
"""

nbFile("heaviest.nim, in the author's library: it imports neither nanuq nor Datamancer", "nim", readFile(src / "shop" / "heaviest.nim"))

nbText: """
Two users call it. The first has a nanuq dataframe, the second has one from Datamancer. Each imports narwy's
bridge to their library, and each gets their own kind of dataframe back:
"""
nbFile("a user of nanuq", "nim", readFile(src / "shop" / "bear_app.nim"))
nbFile("what it prints: a nanuq dataframe", "text", made["shop"]["bear"].getStr)
nbFile("a user of Datamancer", "nim", readFile(src / "shop" / "mancer_app.nim"))
nbFile("what it prints: a Datamancer dataframe", "text", made["shop"]["mancer"].getStr)

nbNote(nkNim, """
`mixin fromNative, toNative` tells Nim to look these two names up where the function is *used*. So the author's
library does not need to know which dataframe libraries exist, and anybody can add one by publishing a module that is imported.
""")

# ====================================================================== penguins
nbText &"""
## Ask the penguins, and compare three answers

The [Palmer penguins]({palmer}) are 344 birds measured near Palmer Station, Antarctica. (Narwhals and
polar bears live in the Arctic, so this figure is the only place where the three meet.) Choose a question.
narwy's own backend answers it in your browser. nanuq and Datamancer cannot run in a page, so they answered all
{penguinQuestions} possible questions when this page was made, and the figure compares their answers with yours.
"""

nbRawHtml """<div class="app"><p class="app-title">The penguin counter</p>
<p class="label">For each</p><div class="row" id="pc-group"></div>
<p class="label">tell me</p><div class="row" id="pc-agg"></div>
<p class="label"><label for="pc-slide">counting only penguins of <span id="pc-min"></span></label></p>
<input type="range" id="pc-slide" min="0" max="7" step="1" value="1">
<p class="label">The query</p><pre><code class="language-text" id="pc-code"></code></pre>
<p class="label">The answer</p><div class="out" id="pc-out"></div><div class="stamps" id="pc-stamps"></div></div>"""

nbText: """
Choose *sex* to see how missing values behave: for some penguins nobody wrote down the sex, and they form a group of
their own, as in Polars. If you ask for 6000 g or more, some groups disappear.
"""

# ====================================================================== tree
nbText: """
## A query is a small tree

`col("mass") - col("mass").mean.over("species")` says how much heavier each penguin is than the average of its
species. Nim does not compute anything when it reads this line. The operators build a tree, and the backend receives
the tree:
"""
draw("""graph TD
  minus["−"]
  a["col mass"]
  over["over species"]
  mean["mean"]
  b["col mass"]
  minus -->|"a number per row"| a
  minus -->|"a number per row"| over
  over -->|"a number per group"| mean
  mean -->|"a number per row"| b""", "The tree, read from the bottom: the masses, their mean in each species, that mean copied to every penguin of the species, and the subtraction.")

nbText: """
The labels are the main idea of narwy's own engine. Every part of a tree gives one number, a number for each group, or a
number for each row, and the engine copies numbers from a coarser level to a finer one when an operation needs it. One
function, `eval`, does this for `select`, `withColumns`, `agg` and `over`:
"""
nbFile("lib/narwy/core.nim: an operation on two parts of different levels", "nim", part("lib/narwy/core.nim", "proc spread", "proc binary") & "\n\n# inside eval, for an operation on two parts\n" & """
let a = eval(e.args[0], look, g)
let b = eval(e.args[1], look, g)
let level = if a.level > b.level: a.level else: b.level
let x = spread(a, level, g)
let y = spread(b, level, g)""")

# ====================================================================== backends
nbText: """
## A backend can do all the work, or almost none

nanuq already has a fast engine, so narwy should hand it the whole query. Datamancer has no expression like the one above
that narwy could translate to, so there narwy should do the computing. A backend therefore chooses how much it answers:
"""
draw("""graph TD
  you["your function"] --> narwy["narwy: a tree"]
  narwy -->|"the whole query"| bear["nanuq: Polars computes"]
  narwy -->|"the query"| engine["narwy's own engine"]
  engine -->|"columns in, columns out"| wizard["Datamancer keeps the data"]
  engine -->|"columns in, columns out"| own["narwy's own frame, also in a page"]""", "On the left narwy only translates. On the right it computes, and the library only stores the columns.")

nbText: """
For nanuq, each node of the tree becomes the node of the same name in Polars. This is most of the translation:
"""
nbFile("lib/narwy/nanuq.nim, some of its lines", "nim", """
proc bare(e: Expr): nq.Expr =
  template a: nq.Expr = query(e.args[0])
  template b: nq.Expr = query(e.args[1])
  case e.op
  of oCol: nq.`()`(nq.col, e.name)
  of oAdd: nq.`+`(a, b)
  of oLt: nq.`<`(a, b)
  of oMean: nq.mean(a)
  of oOver: nq.over(a, e.args[1].name)
  # ... and one line for each other operation

method doFilter*(f: NanuqFrame, e: Expr): Frame = wrap nq.filter(f.native, query(e))""")
nbText: """
For Datamancer, the backend answers four questions about columns, and narwy's engine does every verb:
"""
nbFile("what a backend must answer, at least", "nim", """
method names*(f: Frame): seq[string]              # the columns there are
method height*(f: Frame): int                     # how many rows
method column*(f: Frame, name: string): Column    # one column, handed over
method build*(f: Frame, c: Columns): Frame        # a new dataframe of the same library""")
nbFold("The whole bridge to Datamancer, `lib/narwy/datamancer.nim`", "nim", readFile(src / "lib/narwy/datamancer.nim"))
nbFold("The whole bridge to nanuq, `lib/narwy/nanuq.nim`", "nim", readFile(src / "lib/narwy/nanuq.nim"))
nbFold("narwy itself, `lib/narwy.nim`", "nim", readFile(src / "lib/narwy.nim"))

# ====================================================================== random programs
nbText &"""
## Random programs check that the three agree

An interface is only useful if the same query means the same thing everywhere. When two backends disagree, one has to
be the reference, and for narwy that is Polars: its names, written in Nim's camelCase, and its answers. To look for disagreements,
a small program invents a table with missing values and a query on it, and runs the query on all three backends.
{thousands(programs)} of them gave {thousands(made["rows"].getInt)} rows of answers, and no difference (floats may differ in
their last digits, because the libraries add in different orders).

Here are the first {made["programs"].len}. The table is a whale's diary:
"""
nbRawHtml """<div class="app"><p class="app-title">The program machine</p>
<div class="row"><button id="rp-back">← back</button><button id="rp-next" class="go">another one →</button><button id="rp-all">run them all</button></div>
<p id="rp-sum" role="status"></p>
<p class="label" id="rp-n"></p><pre><code class="language-text" id="rp-code"></code></pre>
<p class="label">diary</p><div class="out" id="rp-in"></div>
<div id="rp-boatbox"><p class="label">boats</p><div class="out" id="rp-boats"></div></div>
<p class="label">The answer</p><div class="out" id="rp-out"></div><div class="stamps" id="rp-stamps"></div></div>"""

nbNote(nkCareful, """
The random programs do not divide by a column, so they never divide by zero, and they contain no NaN, no dates, and only one
kind of join. narwy has not been checked there.
""")

# ====================================================================== joins
nbText: """
## Two whales and two boats in one bay

Comparing the joins of the two libraries, while writing the bridges, gave a surprise. A join puts together the rows
of two tables that have the same key, here the bay. How many rows should this one give?
"""
nbRawHtml """<div class="app"><p class="app-title">Guess the join</p><div class="two">
<div><p class="label">whales</p><div class="out"><table><thead><tr><th>bay</th><th>whale</th></tr></thead><tbody><tr><td>Disko</td><td>Tusk</td></tr><tr><td>Disko</td><td>Swirl</td></tr><tr><td>Baffin</td><td>Solo</td></tr></tbody></table></div></div>
<div><p class="label">boats</p><div class="out"><table><thead><tr><th>bay</th><th>boat</th></tr></thead><tbody><tr><td>Disko</td><td>Anna</td></tr><tr><td>Disko</td><td>Bo</td></tr><tr><td>Nuuk</td><td>Carl</td></tr></tbody></table></div></div></div>
<p class="label">whales joined with boats, by bay, gives</p><div class="row" id="jn-guess"><button data-n="2" aria-pressed="false">2 rows</button><button data-n="3" aria-pressed="false">3 rows</button><button data-n="4" aria-pressed="false">4 rows</button><button data-n="6" aria-pressed="false">6 rows</button></div>
<p id="jn-said" role="status"></p><div id="jn-more" hidden><p class="label">narwy's own backend, in your browser</p><div class="out" id="jn-out"></div></div></div>"""
nbText: """
Datamancer 0.5.1, asked directly, gives two rows and no error. When a key is repeated in both tables, it pairs the
first with the first and the second with the second:
"""
nbFile("Datamancer, without narwy", "nim", readFile(src / "shop" / "joins.nim"))
nbFile("what it prints", "text", made["shop"]["joins"].getStr)
nbText: """
Through narwy the same two Datamancer tables give four rows, because narwy's engine does the join and Datamancer only keeps the
columns. If the bridge had passed the join on to Datamancer, a library author would get different answers from different
users, and nothing would say so. We have not reported this to Datamancer yet.
"""

# ====================================================================== speed
type Row = object
  way: string
  took: float
  note: string
let speed = @[
  Row(way: "nanuq, by hand", took: ms["nanuq, by hand"], note: "Polars, on 4 cores"),
  Row(way: "nanuq, through narwy", took: ms["nanuq, through narwy"], note: "the same query, translated"),
  Row(way: "narwy's own backend, in C", took: ms["own, C"], note: "plain loops, one core"),
  Row(way: "Datamancer, through narwy", took: ms["Datamancer, through narwy"], note: "narwy's loops, columns copied in and out"),
  Row(way: "narwy's own backend, in JavaScript", took: ms["own, JavaScript"], note: "in Node"),
  Row(way: "Datamancer, by hand", took: ms["Datamancer, by hand"], note: "its own verbs")]
nbText &"""
## Going through narwy costs nanuq almost nothing

One query on 500,000 rows: keep the rows above a limit, group them into five, take the mean and the largest of each
group, and sort. The table gives the median of seven runs, in milliseconds, so lower is faster:
"""
let speedTable = tabella(speed):
  colsLabel:
    way: "Who computes"
    took: "ms"
    note: "How"
  fmtNumber("took", decimals = 1)
  optCssTheme()
nbTable speedTable
nbText &"""
For nanuq the two times are the same within the noise: translating the tree does not depend on the number of rows.

Datamancer is faster through narwy than by hand on this query, about {int(ms["Datamancer, by hand"] / ms["Datamancer, through narwy"] + 0.5)} times. That is one query, written the way
its documentation shows, and we have not looked into the reason, so it says little about Datamancer in general.

The JavaScript version first took {firstJs} ms. A profile showed that most of that time went into Nim's own hash function, which
is slow in JavaScript. narwy now uses the browser's `Map` to find the groups there, and the same query takes {int(ms["own, JavaScript"] + 0.5)} ms.
"""

# ====================================================================== broke
nbText &"""
## What broke on the way

- **Importing nanuq and narwy in the same file breaks nanuq.** `col("kg") > 3` stops compiling, because nanuq's `>` calls a
  function named `lit`, narwy has a `lit` too, and Nim finds both. So for now a program that uses both keeps
  them in separate files. A `bind lit` in nanuq should mend it; we have not tried.
- **Datamancer's formulas look for a type called `Column` by name**, so narwy must not export one. It does today, and a file
  that uses both writes `import narwy except Column`.
- **Missing values stop Datamancer's arithmetic.** Adding 1 to a column with a missing value raises an error, where Polars gives a
  missing value. Through narwy it gives a missing value.
- **A column that is entirely missing forgets its type** when it is stored in a Datamancer dataframe.
- **Nim's JavaScript compiler has a bug, which the program machine above found.** At first only 22 of its 200 programs agreed, because
  the browser invented other programs than the build did. In `case roll(6)`, Nim 2.4.4 rolls the die once in C, but in JavaScript
  it rolls again for every branch it tries. Rolling on the line before the `case` avoids it.
- **Nimony refuses the code.** [Nimony]({nimony}) is the new Nim compiler. It asks for a mark on every function that can fail,
  and refuses some of the templates used here.
"""

# ====================================================================== next
nbText &"""
## What is decided, and what is next

Pietro answered the first design questions while this page was being written:

1. narwy is for **authors of libraries** first. The first user is [tabelline]({tabellineRepo}), which makes the tables
   of this page and has Datamancer on its list of wishes.
2. **Polars decides** the names and the answers.
3. **Anybody can add a backend** by publishing a module that is imported, as the two bridges here are.
4. The core and narwy's own backend will work on **Nimony from the first day**; the bridges need Nim 2.
5. **No repository yet.** It may come later.

The next step would be tabelline accepting a Datamancer dataframe through narwy. If that takes few lines and
tabelline needs nothing that narwy lacks, the interface is worth a repository.
"""

nbText &"""
## Sources

- narwy's code, the figures and the programs that asked the other libraries: [`narwy/src/`]({source}).
  nanuq at `dae8ec2`, Datamancer 0.5.1 at `ea8fa6c`, with Nim {NimVersion}. The times were measured on a cloud machine
  with 4 cores, on 31 Dec 2026.
- [Narwhals]({narwhals}), whose design narwy follows; [Polars]({polars}).
- The [Palmer penguins]({palmer}) (CC0): Horst AM, Hill AP, Gorman KB (2020). Data collected by Kristen Gorman and the Palmer
  Station Long Term Ecological Research program.
- The two diagrams are drawn by [nimaki]({nimakiRepo}), the table of times by [tabelline]({tabellineRepo}), the page is made with
  [nimib](https://github.com/pietroppeter/nimib). The picture at the top is drawn by hand in SVG, because nimaki draws
  diagrams and not animals.
"""

nbData("narwyAnswers", $(%*{"penguins": made["penguins"], "programs": made["programs"]}))
nbApp "counter"

nbSave
addToc(nb.doc.filename)
