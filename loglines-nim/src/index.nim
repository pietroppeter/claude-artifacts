## Loglines, the nimib way: Linus Lee's loglines (Dec 2026) rebuilt in Nim over every commit of
## Pietro's public repositories, his Tabloid language ported to Nim with a playground, and a
## read-wear scrollbar for the page itself. The interactive parts are Nim compiled to JS (app/),
## sharing their logic (lib/timeline.nim, lib/tabloid.nim) with the build, which runs it natively.
## Build: sh deps.sh && nim r -d:release index.nim   (from this folder; writes ../index.html)
import std/[os, strutils, strformat, json, algorithm, tables, math, times, sequtils]
import nimib
import tabelline, tabelline/nimib
import lib/[blocks, toc, timeline, tabloid]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)

nbInit
nb.doc.filename = src.parentDir / "index.html"
nb.title = "Loglines, the nimib way"
nb.useAlmanacStyle
nb.doc.context["stylesheet"] = %("""<meta name="claude:search" content="An explainer page that rebuilds loglines, stacked vertical timelines that act as scrollbars for each other, over a developer's public commit history: drag and tap four loglines from a day to 512 days, search commits. Also a Tabloid clickbait programming language interpreter ported to Nim with a playground, and a read-wear scrollbar. Almanac style with sky tints.">""" & nb.doc.context["stylesheet"].getStr)
nbReview(tpage = "loglines-nim", tsource = "loglines-nim/src/index.nim")

const
  post = "https://thesephist.com/posts/loglines/"
  proto = "https://linus.zone/loglines"
  site = "https://thesephist.com/"
  projects = "https://thesephist.com/projects/"
  notation = "https://thesephist.com/posts/notation/"
  prism = "https://thesephist.com/posts/prism/"
  monocle = "https://github.com/thesephist/monocle"
  ink = "https://dotink.co/"
  oak = "https://oaklang.org"
  torus = "https://github.com/thesephist/torus"
  nightvale = "https://dotink.co/posts/nightvale/"
  tabloidRepo = "https://github.com/thesephist/tabloid"
  tabloidSite = "https://tabloid.vercel.app"
  revery = "https://github.com/thesephist/revery"
  engram = "https://engram.com/"
  magicInk = "http://worrydream.com/MagicInk/"
  nimibRepo = "https://github.com/pietroppeter/nimib"

# ====================================================================== top
nbText: """
# Loglines, the nimib way <span class="sun">☀︎</span>
"""

nbLede &"""
Two days ago Linus Lee published [Loglines and the notational interface]({post}): a way to see time
at several scales at once, "a kind of peripheral vision for time". Here it is rebuilt in Nim, over
every commit of Pietro's 81 public repositories, followed by Linus's clickbait programming
language ported to Nim, and a scrollbar for this page that remembers what you read.
"""

nbPrompt("Pietro", "29 Dec 2026", &"""
[{post}]({post}) this looks so cool! Who is this? What other interesting stuff he had done? Can
we try this and some other stuff in a nimib way? Have fun go wild!
""")

nbTldr &"""
- **Who**: Linus Lee ([thesephist]({site})), a researcher and engineer who builds interfaces for
  thinking: he worked at Notion (on Notion AI) and Thrive Capital, and is now at [Engram]({engram}). He has made over 100 side
  projects, two programming languages ([Ink]({ink}), [Oak]({oak})) and a lot of tools for himself.
- **Loglines** are vertical timelines that are also scrollbars. Stacked four in a row, each eight
  times longer than the last, you see a day, a week, two months and a year and a half at once.
- **Here**: 7,513 commits (Pietro's, Claude's and friends') on four live loglines, written in Nim
  and compiled to JS, with day, night, golden-hour, weekend and season tints, Pietro's coding
  sittings as events, releases as bookmarks, and search. 2026 looks very different from 2018.
- **Tabloid**, his 2020 joke language, ported to Nim in one file: same output as the original on
  every test, plus two bugs of the original fixed. It runs at build time as nimib code cells, and
  in your browser in a playground.
- **The nimib way** means one Nim module runs twice: natively when the page is built (the outputs
  you read) and in the browser (the apps you touch).
"""

nbTocHere

# ====================================================================== who
nbText: &"""
## Who is Linus Lee

Linus Lee writes at [thesephist.com]({site}). In his words, his research "investigates the
future of knowledge representation and creative work aided by machine understanding of language",
and he prototypes "software interfaces that help us become clearer thinkers and more prolific
dreamers". He grew up in Korea and Indiana, studied at Berkeley and lives in New York. He works at
[Engram]({engram}), after Thrive Capital, Notion (where he worked on Notion AI), Replit and Hack Club.

A few of the [over 100 projects]({projects}) he lists:

- [Prism]({prism}): editing a document by moving its concepts in a language model's latent space.
- [Ink]({ink}) and [Oak]({oak}): his own dynamic languages, which most of his tools are written in.
- [Monocle]({monocle}) and [Revery]({revery}): a personal search engine over his notes, journal,
  posts and contacts, then a semantic one that surfaces related notes while he browses.
- [Torus]({torus}): a tiny UI framework; Polyx, a personal productivity suite on top of it.
- [Nightvale]({nightvale}): an interactive writing environment for computational ideas and
  literate programming. A cousin of nimib.
- [Tabloid]({tabloidRepo}): "a minimal but Turing-complete programming language inspired by
  clickbait headlines", made in a few hours. Ported below.
- [Notational intelligence]({notation}): the essay behind loglines, on notations as tools to
  think with, and making software behave more like them.
"""

# ====================================================================== the idea
nbText: &"""
## Loglines in one screen

The [post]({post}) proposes loglines as "a user interface primitive" for time, built from a
small vocabulary:

- **Three kinds of entry**: an *event* has a duration (a meeting, a block of work), a *note* is an
  instant (a commit, a short note), a *bookmark* is an instant that stays visible however far you
  zoom out (a release).
- **Linear and periodic at once**: position says when, colour says which part of a cycle. Night
  and golden hours are tinted at the scale of a day, weekends in red at the scale of weeks and
  months, the four seasons at the scale of years.
- **Three views for three densities**: *detailed* (like a calendar day, with labels), *categorical*
  (one track per kind of entry, showing only density) and *compact* (a vertical histogram: on the
  left the fraction of time taken by events, on the right how many notes, log scaled).
- **Scrollbars for scrollbars**: each logline shows, as a tinted window, the range of the one on
  its left. He found a factor of 8 works: a day, about a week, a couple of months, a bit over a
  year.
- **Interaction details**: marks that adapt to the scale, a pointer that snaps to quarter hours on
  the day logline and to whole weeks on the longest, and hysteresis, so dragging one logline drags
  its neighbours just enough to keep every window in view.

He lives with them in Ocarina, a macOS overlay that ingests his calendars, notes, GitHub commits
and the songs he plays, and noticed uses he hadn't designed: multi-day events as visual anchors,
spotting deep work from when the music plays, planning around golden hour. There is an early web
[prototype]({proto}) too.
"""

nbNote(nkIdea, &"""
The post's argument is bigger than calendars: buttons and forms are interfaces for *delegating*;
notations (a histogram, music notation, a spreadsheet) give leverage *and* understanding.
"We've become extraordinarily ambitious about what we might teach computers to do. We should be
equally ambitious about what they might help us see." Bret Victor's [Magic Ink]({magicInk}) is
the reference he gives for that spirit.
""")

# ====================================================================== the data
nbText: """
## Pietro's commits, on loglines

Ocarina ingests merged GitHub commits, so that is the data here: every commit of every public,
non-fork repository of github.com/pietroppeter that git can clone without signing in (81 of them),
collected by `collect.nim` into a file of one line per commit. Commit messages are cut to 64
characters. Each line says who wrote it: Pietro, Claude (commits made from Claude sessions, like
this page), or a friend.
"""

nbCode:
  var commits: seq[Entry]
  for line in lines(src / "data" / "commits.tsv"):
    let f = line.split('\t')
    commits.add Entry(t: parseFloat(f[0]), repo: f[1], who: parseEnum[Who](f[2]), text: f[3])
  var releases: seq[Bookmark]
  for line in lines(src / "data" / "tags.tsv"):
    let f = line.split('\t')
    releases.add Bookmark(t: parseFloat(f[0]), repo: f[1], name: f[2])
  let repoNames = commits.mapIt(it.repo).deduplicate.sorted
  echo commits.len, " commits, ", releases.len, " releases, ", repoNames.len, " repositories"
  echo "from ", fromUnix(int64 commits[0].t).utc.format("d MMM yyyy"),
       " to ", fromUnix(int64 commits[^1].t).utc.format("d MMM yyyy")

nbText: """
Loglines need events with a duration too. Git doesn't record how long you worked, so the events
here are *sittings*: Pietro's commits less than 90 minutes apart are one sitting, which starts half
an hour before its first commit. `sessions` is in `lib/timeline.nim`, the module the app below
uses as well.
"""

nbCode:
  let mine = commits.filterIt(it.who == wPietro)
  let sittings = sessions(mine)
  let hours = sittings.mapIt(it.dur).sum / hour
  let longest = sittings.sortedByIt(-it.dur)[0]
  echo sittings.len, " sittings, ", round(hours).int, " hours in all"
  echo "the longest: ", round(longest.dur / hour, 1), " hours, ", longest.text, ", on ",
       fromUnix(int64 longest.t).utc.format("d MMM yyyy")

nbText: """
### The live loglines

Drag any logline up or down to move through time (on a computer the mouse wheel works too). Tap
the second, third or fourth logline to jump there: the ones on its left follow, snapped to its
precision. Search filters every logline at once, as in Ocarina: try `nimib`, `release`, `aoc`,
`fix` or `review`. Times are in your time zone; the sun is computed at 45°N, at the longitude of
your time zone.
"""

proc appData(): string =
  ## What the app gets: repositories by index, then [time, repo, who, message] per commit.
  var idx = initTable[string, int]()
  for i, r in repoNames: idx[r] = i
  var c = newJArray()
  for e in commits: c.add %*[int(e.t), idx[e.repo], e.who.ord, e.text]
  var tags = newJArray()
  for b in releases:
    if b.repo in idx: tags.add %*[int(b.t), idx[b.repo], b.name]
  $(%*{"repos": repoNames, "c": c, "tags": tags})

nbData("LOGLINES", appData())
nbRawHtml """
<div class="ll">
  <div class="ll-controls">
    <input id="ll-search" type="search" placeholder="Search commits" aria-label="Search commits">
    <button class="chip plain" id="ll-latest">Latest</button>
    <button class="chip plain" id="ll-now">Now</button>
  </div>
  <div class="ll-controls">
    <button class="chip who-pietro" id="ll-who-pietro">Pietro</button>
    <button class="chip who-claude" id="ll-who-claude">Claude</button>
    <button class="chip who-friend" id="ll-who-friend">Friends</button>
  </div>
  <div class="ll-heads"><span>a day</span><span>8 days</span><span>64 days</span><span>512 days</span></div>
  <div id="ll-box"><canvas id="ll-canvas"></canvas></div>
  <div class="legend">
    <span style="--sw:var(--c-session)">sittings</span>
    <span style="--sw:var(--c-pietro)">Pietro</span>
    <span style="--sw:var(--c-claude)">Claude</span>
    <span style="--sw:var(--c-friend)">friends</span>
    <span style="--sw:var(--accent)">releases, now</span>
    <span style="--sw:var(--t-night)">night</span>
    <span style="--sw:var(--t-golden)">golden hour</span>
    <span style="--sw:var(--t-weekend)">weekend</span>
  </div>
  <p class="ll-sum" id="ll-sum"></p>
  <div class="ll-day" id="ll-day"></div>
  <ul class="ll-feed" id="ll-feed"></ul>
</div>
"""

nbText: """
How to read it, left to right:

- **A day** (detailed): sittings as blue bars, commits as dots with their repository and message
  when there is room. The feed under the loglines lists that day in full, like Ocarina's timeline.
- **8 days** (categorical): four tracks, sittings, then commits by Pietro, Claude and friends;
  darker means more.
- **64 and 512 days** (compact): on the left, how much of each slice of time went to sittings;
  on the right, how many commits, log scaled and split by who. The longest one is tinted by
  season.
- The framed band on each logline is the logline on its left. Plum triangles on the right edge are
  releases (git tags): bookmarks, visible at every scale.
"""

nbNote(nkNim, """
The app is `app/loglines_app.nim`, under 500 lines of Nim compiled to JS when the page is built,
drawing on a canvas through about thirty one-line `importjs` bindings. Everything about time (the
calendar, the sun, weekends and seasons, the marks of each scale, snapping, sittings) is in
`lib/timeline.nim`, which has no browser code, so this page's build runs it natively, as below.
""")

# ====================================================================== the shape of time
nbText: """
### The same logic, at build time

Because `lib/timeline.nim` is plain Nim, nimib can call it while it writes the page. Here is a
compact logline as text: the last three weeks of 2026, one line per day (in UTC), the sitting
time as a bar on the left and commits by Pietro (`p`) and Claude (`c`) on the right, log scaled,
weekends marked with a `▌`.
"""

nbCode:
  proc bar(x: float, width: int, ch: string): string =
    let n = int(round(min(x, 1.0) * width.float))
    ch.repeat(n) & " ".repeat(width - n)

  let lastDay = startOfDay(commits[^1].t)
  for d in countdown(20, 0):
    let a = lastDay - d.float * day
    let c = civil(a)
    let busy = occupancy(sittings, a, a + day)
    var p, k = 0
    for e in commits:
      if e.t >= a and e.t < a + day:
        if e.who == wPietro: inc p
        elif e.who == wClaude: inc k
    let logScale = proc (n: int): float = ln(1.0 + n.float) / ln(1.0 + 120)
    echo (if weekendTint(c) == tWeekend: "▌" else: " "), dateLabel(c).alignLeft(11),
         bar(busy * 2, 12, "█"), " ", bar(logScale(p), 10, "p").strip(leading = false),
         bar(logScale(k), 10, "c").strip(leading = false)

nbText: """
And a day of tints, the way the day logline paints it: the sun's elevation at 45°N, 15°E (central
European time) on the shortest day of 2026 and on the longest, one character per half hour,
`·` for night, `░` for golden hour, a space for daylight.
"""

nbCode:
  proc sky(local: float): string =
    for half in 0 ..< 48:
      let c = civil(local + half.float * 1800 + 900)
      result.add case sunTint(sunElevation(c, 45, 15, 1))
        of tNight: "·"
        of tGolden: "░"
        else: " "
  let winter = dateTime(2026, mDec, 21, zone = utc()).toTime.toUnixFloat
  let summer = dateTime(2026, mJun, 21, zone = utc()).toTime.toUnixFloat
  echo "        0     3     6     9     12    15    18    21    24"
  echo "21 Dec |", sky(winter), "|"
  echo "21 Jun |", sky(summer), "|"

nbText: """
### The shape of 2026

Linus found that each person's loglines get their own texture. The texture of these is easy to
spot on the 512-day logline, and it shows in a plain count too: 2026 is the year Claude started
committing.
"""

proc yearsTable(): Tabella =
  type Row = tuple[year: string, pietro, claude, friends, total: int]
  var counts = initOrderedTable[int, array[Who, int]]()
  for e in commits:
    let y = civil(e.t).year
    var row = counts.getOrDefault(y)
    inc row[e.who]
    counts[y] = row
  var rows: seq[Row]
  for y, c in counts:
    rows.add ($y, c[wPietro], c[wClaude], c[wFriend], c[wPietro] + c[wClaude] + c[wFriend])
  tabella(rows, rownameCol = "year"):
    optCssTheme()
    optRowStriping()
    tabHeader "Commits per year", "all 81 public repositories, by author"
    colsLabel {"pietro": "Pietro", "claude": "Claude", "friends": "Friends", "total": "Total"}

nbTable yearsTable()

nbCode:
  var perRepo = initCountTable[string]()
  for e in commits:
    if civil(e.t).year == 2026: perRepo.inc e.repo
  perRepo.sort()
  var top: seq[string]
  for repo, n in perRepo:
    if top.len < 8: top.add &"{repo} {n}"
  echo "2026, the busiest repositories: ", top.join(", ")

nbNote(nkCareful, """
Git times are when a commit was made, which is not always when the work was done: rebases and
squash merges move them, and merges into `main` from GitHub's web page count as Pietro's. The data
covers public repositories only, so private work is a blank. Sittings are a guess from gaps
between commits.
""")

# ====================================================================== Tabloid
nbText: &"""
## Tabloid, in Nim

[Tabloid]({tabloidRepo}) is Linus's 2020 joke language: "a minimal but Turing complete programming
language inspired, nay, supercharged by clickbait headlines". You print with `YOU WON'T WANT TO
MISS`, assign with `EXPERTS CLAIM x TO BE`, define a function with `DISCOVER HOW TO f WITH args`,
return with `SHOCKING DEVELOPMENT`, and every program must end with `PLEASE LIKE AND SUBSCRIBE`.
There are no loops ("the news cycle is moving too fast"): you recurse. Output comes in capitals,
with an exclamation mark.

Its interpreter is one 700-line JavaScript file, so it ports well: `lib/tabloid.nim` has the same
four layers (words, tokens, a syntax tree, a tree-walking evaluator) in about 400 lines, an object
variant per node and per value, and the JavaScript semantics the original inherits (`PLUS` joins
strings, `AND`/`OR` return one of their operands, `0.1 PLUS 0.2` prints 0.30000000000000004).
"""

nbRawHtml """<div class="masthead">The Daily Nim</div><div class="masthead-sub">All the news that compiles · nimib code cells, in Tabloid</div>"""

nbText: """
`nbTabloid` is a custom nimib block: what `nbCode` is for Nim, for Tabloid. It runs the program
with the Nim interpreter while the page is built, and puts the output under it.
"""

const factorialSrc = """
YOU WON'T WANT TO MISS 'Hello, World!'

DISCOVER HOW TO factorial WITH n
RUMOR HAS IT
    WHAT IF n IS ACTUALLY 0
        SHOCKING DEVELOPMENT 1
    LIES!
        SHOCKING DEVELOPMENT
            n TIMES factorial OF n MINUS 1
END OF STORY

EXPERTS CLAIM result TO BE factorial OF 10
YOU WON'T WANT TO MISS 'Result is'
YOU WON'T WANT TO MISS result

PLEASE LIKE AND SUBSCRIBE
"""

const fibonacciSrc = """
DISCOVER HOW TO fibonacci WITH a, b, n
RUMOR HAS IT
    WHAT IF n SMALLER THAN 1
        SHOCKING DEVELOPMENT b
    LIES! RUMOR HAS IT
        YOU WON'T WANT TO MISS b
        SHOCKING DEVELOPMENT
            fibonacci OF b, a PLUS b, n MINUS 1
    END OF STORY
END OF STORY

EXPERTS CLAIM limit TO BE 10
YOU WON'T WANT TO MISS 'First 10 Fibonacci numbers'
EXPERTS CLAIM nothing TO BE fibonacci OF 0, 1, limit

PLEASE LIKE AND SUBSCRIBE
"""

const fizzbuzzSrc = """
DISCOVER HOW TO headline WITH n
RUMOR HAS IT
    WHAT IF (n MODULO 15) IS ACTUALLY 0
        SHOCKING DEVELOPMENT 'Nim and nimib, together at last'
    LIES! WHAT IF (n MODULO 3) IS ACTUALLY 0
        SHOCKING DEVELOPMENT 'Nim'
    LIES! WHAT IF (n MODULO 5) IS ACTUALLY 0
        SHOCKING DEVELOPMENT 'nimib'
    LIES!
        SHOCKING DEVELOPMENT n
END OF STORY

DISCOVER HOW TO cycle WITH n, limit
RUMOR HAS IT
    YOU WON'T WANT TO MISS headline OF n
    WHAT IF n SMALLER THAN limit
        cycle OF n PLUS 1, limit
END OF STORY

cycle OF 1, 15
PLEASE LIKE AND SUBSCRIBE
"""

const newsSrc = """
EXPERTS CLAIM reader TO BE LATEST NEWS ON 'Who is reading?'
EXPERTS CLAIM count TO BE LATEST NEWS ON 'How many commits did Claude make this year?'
EXPERTS CLAIM mine TO BE LATEST NEWS ON 'And Pietro, since 2018?'

YOU WON'T WANT TO MISS 'Local developer ' PLUS reader
YOU WON'T WANT TO MISS ('lets an AI make ' PLUS count) PLUS ' commits in one year'
YOU WON'T WANT TO MISS 'Number four will shock you'
YOU WON'T WANT TO MISS (count TIMES 1) BEATS (mine TIMES 1)

PLEASE LIKE AND SUBSCRIBE
"""

nbTabloid("Scientists *hate* him: the factorial of 10 in eight lines", factorialSrc)
nbTabloid("First 10 Fibonacci numbers, *ranked*", fibonacciSrc)

let claude2026 = commits.countIt(it.who == wClaude and civil(it.t).year == 2026)
nbTabloid("Local developer *stunned* by what Claude did this year (input from the build)",
  newsSrc, @["Pietro", $claude2026, $commits.countIt(it.who == wPietro)])

nbText: """
### Two bugs, found by porting

To check the port, both interpreters ran the same programs: Linus's `lang.js` under Node, with the
same print and input functions as his site, and the Nim one. Outputs matched byte for byte on the
factorial and Fibonacci examples, arithmetic, string joining, comparisons, `AND`/`OR`, escapes,
input, and the missing `PLEASE LIKE AND SUBSCRIBE` error. They differ in two places, both bugs
in the original that the Nim port fixes:

- **`WHAT IF` without `LIES!`, when the condition is false**: in JavaScript the `IfExpr` case of
  the evaluator has no `return` on that path and falls through into the next case, `ExprGroup`,
  which crashes: *Cannot read properties of undefined (reading 'length')*. In the port it gives
  nothing and the program goes on. The recursion below ends exactly that way, at `n = 15`, so on
  Linus's site it prints the fifteen lines and then fails.
- **A function with no arguments**: the parser checks `peek(T.With)`, but `peek` takes no argument,
  so the check is true whenever any token follows, and `DISCOVER HOW TO hello YOU WON'T WANT TO
  MISS 'hi'` fails with *expected identifier, got "hi*. The port checks for `WITH`.
"""

nbTabloid("Nim, nimib, or *both*? FizzBuzz, the clickbait way (number 15 crashes the original)",
  fizzbuzzSrc)

nbText: """
### The playground

The same `lib/tabloid.nim`, compiled to JS. Edit the headline and press Run; `LATEST NEWS ON`
reads the lines of the second box in order (no pop-up prompts).
"""

nbData("TABLOID_EXAMPLES", $(%*{"factorial": factorialSrc.strip, "fibonacci": fibonacciSrc.strip,
                                "fizzbuzz": fizzbuzzSrc.strip, "news": newsSrc.strip}))
nbRawHtml &"""
<div class="tb">
  <div class="row">
    <button class="tb-example" data-example="factorial">Factorial</button>
    <button class="tb-example" data-example="fibonacci">Fibonacci</button>
    <button class="tb-example" data-example="fizzbuzz">FizzBuzz</button>
    <button class="tb-example" data-example="news">The news</button>
  </div>
  <label for="tb-src">Program</label>
  <textarea id="tb-src" rows="14" spellcheck="false" autocapitalize="characters">{esc(fizzbuzzSrc.strip)}</textarea>
  <label for="tb-in">The latest news (one answer per line)</label>
  <textarea id="tb-in" rows="3" spellcheck="false">Pietro
{claude2026}
{commits.countIt(it.who == wPietro)}</textarea>
  <div class="row"><button class="run" id="tb-run">Run ▸</button></div>
  <pre class="nb-output" id="tb-out"></pre>
</div>
"""

# ====================================================================== read wear
nbText: """
## A scrollbar that remembers

The loglines post credits *Edit Wear and Read Wear* (Hill and colleagues, 1992) for its compact
view: a scrollbar that also shows where a document has been edited or read. This page has one,
the thin bar on the right edge. nimib knows what every block is, so the bar is a map of the page:
blue for code, grey for outputs, gold for the live apps, a dark line for each section. A plum
strip grows where you have spent time reading, and the frame is where you are now. Tap or drag the
bar to go anywhere. It is `app/readwear.nim`, 90 lines of Nim, and it keeps nothing after you
leave.
"""

# ====================================================================== next
nbText: &"""
## More of Linus's ideas, the nimib way

Things from his work that would make good next experiments here:

- **Loglines as a nimib block.** `nbLoglines(entries)` for any timestamped data: a nimib page's
  own build history, a nimibook's chapters by date, the Nim forum, AoC submissions. The app here
  is close to that already; what is missing is a typed entry API and a way to pass the data in
  that isn't a global.
- **Monocle for nimib.** A personal search engine over every nimib page and artifact made in this
  project, built at compile time into one index, with results drawn on loglines (when each page
  was made) the way Ocarina searches.
- **Nightvale and nimib.** Nightvale is his literate programming environment; nimib is a literate
  programming tool too. Comparing the two would say a lot about live versus built documents.
- **Notation, not forms.** His essay's challenge applied to nimib: which nimib outputs could be
  notations you manipulate, not just read? A table you can sort was the easy one (tabelline);
  a timeline you can scrub, a plot you can drag.
- **Prism** needs a language model's internals, so it is not a weekend port, but a small
  embedding model in Nim on the JS backend would be a fun way to try its "move a concept" edits.
"""

# ====================================================================== sources
nbText: &"""
## Sources

- Linus Lee, [Loglines and the notational interface]({post}), 27 Dec 2026, read 29 Dec 2026; its
  [prototype]({proto}). The post cites: Freeman and Gelernter, *Lifestreams* (1996); Plaisant et
  al., *LifeLines* (1996); Ringel et al., *Milestones in Time* (2003); Hill et al., *Edit Wear
  and Read Wear* (1992); Rekimoto, *Time-Machine Computing* (1999); Mills, Cohen and Wong, *A
  Magnifier Tool for Video Data* (1992); Richter et al., *A Multi-Scale Timeline Slider* (1999).
- [thesephist.com]({site}) (about) and its [projects page]({projects}), read 29 Dec 2026.
- [Tabloid]({tabloidRepo}) by Linus Lee, MIT licence; `static/js/lang.js` is what the Nim port
  follows, and the factorial and Fibonacci examples are his, from `static/js/main.js`. Try the
  original at [{tabloidSite}]({tabloidSite}).
- Commits: public repositories of github.com/pietroppeter, cloned on 29 Dec 2026 with
  `git clone --bare --filter=tree:0` (`src/collect.nim`, list in `src/data/repos.txt`).
- Made with [nimib]({nimibRepo}) and tabelline. Sources in `loglines-nim/src/` of claude-artifacts.
"""

nbApp "loglines_app"
nbApp "tabloid_app"
nbApp "readwear"

nbSave
addToc(nb.doc.filename)
