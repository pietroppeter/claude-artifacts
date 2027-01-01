## Bubble Star, walked with bivio: every state of its review bar, the rules a reader may expect, which ones break, and a check of
## the whole description against the real program. Build: sh deps.sh && nim r -d:release index.nim (writes ../index.html).
import std/[os, strutils, strformat, json]
import nimib
import nimaki
import lib/[blocks, toc, bivio]
import lib/style as pagestyle
import cases/bubble
import review   # from shared/review at the root of this repository (config.nims)

nbInit
nb.doc.filename = src.parentDir / "index.html"
nb.title = "Bubble Star, walked with bivio"
nb.useSignalStyle
nbReview(tpage = "bubble-star-states", tsource = "bubble-star-states/src/index.nim")

const
  bivioPage = "../app-states-nim/index.html"
  star = "https://pietroppeter.github.io/bubble-star/"
  repo = "https://github.com/pietroppeter/bubble-star"

proc explorer[S](id: string; m: Machine[S]): string =
  let sp = m.walk()
  result = &"""<div class="app bv" data-machine="{id}"><p class="app-title"><b>{esc(m.name)}</b></p><div class="bv-views"></div>"""
  for v in m.views: result.add "<div class=\"bv-pic\">" & render(sp.picture(v).mermaid).svg & "</div>"
  result.add """<p class="ex-seen bv-seen"></p><div class="ex-card bv-card"></div>
<p class="ex-label">What can happen next (⏱ = the world)</p><div class="ex-moves bv-moves"></div>
<div class="row"><button class="bv-undo">↶ undo</button><button class="bv-reset">start again</button></div>
<p class="ex-label">What happened</p><ol class="ex-trail bv-trail"></ol>
<p class="ex-label">The rules</p><ul class="checks bv-rules"></ul></div>"""

proc report[S](m: Machine[S]): string =
  let sp = m.walk()
  result = &"{m.name}: {sp.states.len} states, {sp.moveCount} moves\n"
  for r in m.rules:
    let v = sp.judge(r)
    result.add (if v.ok: "  ✓ " else: "  ✗ ") & r.name & "\n"
    if not v.ok: result.add "      " & sp.labelsTo(v.first).join(" → ") & "\n"

let now = bubble(iphone = true)
let before = bubble(iphone = true, first = true)
let elsewhere = bubble(iphone = false)
let (nowSpace, beforeSpace, elseSpace) = (now.walk, before.walk, elsewhere.walk)
proc broken[S](m: Machine[S], sp: Space[S]): int =
  for r in m.rules:
    if not sp.judge(r).ok: inc result

nbText """
# Bubble Star, walked with bivio <span class="points">✱</span>
"""

nbLede &"""
[Bubble Star]({star}) is a button that lets a reader comment on a web page, by writing or by talking. Its bar shows different
words and buttons at each step. This page goes through all the steps with [bivio]({bivioPage}), and lists the ones that could confuse a reader.
"""

nbPrompt("Pietro", "1 Jan 2027", """
It seems it works but the new mic on is confusing. Think throughly about the various steps and how it could confuse someone.

For bubble star you could also review the app with bivio.
""")

nbTldr &"""
- On an iPhone the bar can be in **{nowSpace.states.len} states**. I wrote {now.rules.len} rules that a reader may expect, and
  bivio found which ones break, with the shortest way to each.
- This morning's version broke **{before.broken(beforeSpace)} of the {before.rules.len}**. Four were corrected during the review, all about *Talk*, and three more after it. **{now.broken(nowSpace)} are left**.
- **Three things outside the rules** also came up: a button that did not do what it says, comments on another page that nobody mentions, and a warning that could come too early. The first and the last are corrected.
- Two of the open ones are limits of the iPhone. [The findings](#what-can-still-confuse-a-reader) say which are corrected, and what I would do about the others.
"""

nbTocHere

nbText &"""
## How the review was done

A *state* is everything that decides what the bar shows: whether the review is open, whether the microphone is on, whether a comment is being
written, what was already copied. A *move* changes the state. Some moves are the reader's, such as *press Talk*. Others are the world's, such as *five minutes pass*.

bivio starts from a closed review, makes every possible move, and goes on from each new state until there are no new ones. A *rule* is
a sentence that should be true in every state. When it is not, bivio gives the shortest list of moves that breaks it.

The rules are mine: they are what I think a reader expects. Here is what bivio says of [the corrected version]({repo}/commit/9884deb), on an iPhone. Under each rule that breaks are the moves that break it.
"""

nbCode:
  echo report(now)

nbText &"""
On other devices the microphone closes at *Stop*, as one expects. There are fewer states, {elseSpace.states.len}, and {elsewhere.broken(elseSpace)} rules break. They are among the same ones.

## What was corrected today

Four rules that broke this morning hold now. Another thread was already changing *Talk*, so I sent it each finding, and it made the corrections. In each pair of pictures, the first is this morning.

### The pause, and the button Mic on

On an iPhone the microphone stays on in a pause, because the phone would not hear the reader again. This morning a message explained it
and named a button, *Mic on*, that could not be seen until the reader pressed *OK*. *Mic on* could also be read as an order, and pressing it
left the phone deaf. Now there is no such button, and the message leaves the others in sight.
"""
nbFigure(picture("pause-before"), "Before: Talk, then Stop. The message names *Mic on*, which is not there. *Note* and *Export* are hidden too.")
nbFigure(picture("pause-now"), "Now: the button is called *Pause* while it listens, and every other button stays in sight.")

nbText """
### Stop, pressed twice

After a press on *Stop*, the button says *Talk* at once. So a quick second press began to listen again, while the bar said that nothing was kept.
Two presses within 0.4 seconds now count as one.
"""
nbFigure(picture("twice-before"), "Before: Stop was pressed twice. The bar says *Nothing you say now is kept*, but it is listening and keeps everything.")
nbFigure(picture("twice-now"), "Now: the same two presses lead to a pause.")

nbText """
### Words selected before Talk

A reader selects a sentence and presses *Talk* to speak about it. The selection was forgotten, and the export did not say which words were meant. Now
they are the first thing the talk points at.

## What can still confuse a reader

Each finding is as it was at the time of the review. 1, 2, 5 and 8 are corrected since. 3, 4, 6 and 7 are open, and the numbers are for answering: *take 3 and 4*.

### 1. An empty comment can be exported

Press *Note*, write nothing, press *Export*. An empty review is copied. If the page has *Send*, it opens a GitHub issue with no comments in it. Then *Clear* stays in the bar
with nothing to clear.

**Corrected** in [pull request 17](https://github.com/pietroppeter/bubble-star/pull/17): *Export* and *Send* are there only when a comment has text or a picture.
"""
nbFigure(picture("empty"), "Before: Note, then Export, with an empty box. Only *Clear* is left.")

nbText """
### 2. Nothing shows that there is a talk

The number in the bar counts comments and not talks. In a pause the bar says that the words are kept. After a reload, or on any other device after *Stop*, only the button *Export* is left as a sign. The reader
cannot read the talk before exporting it, nor delete it: *Clear* appears only after an export, and it deletes everything.

**Corrected** in [pull request 17](https://github.com/pietroppeter/bubble-star/pull/17): the number counts talks too, and a press on it opens the comments and then the talks. A talk can be read there and deleted alone.
"""
nbFigure(picture("after-reload"), "Before: a talk is kept here. Only *Export* tells.")

nbFigure(picture("talk-now"), "Now: the number 1 is that talk, and a press on it opened the box.")

nbText """
### 3. A second export repeats the first

Comments stay after an export, and the next export has the old ones and the new ones together. For *Export* that is safe, because the first text may have been lost. With *Send* the author gets the same comments in two issues.

**What I would do:** leave *Export* as it is, and after a *Send* ask *Clear what you sent?*, because the page cannot know whether the issue was created.

### 4. Delete does not ask

*Clear* asks *Clear all?* before it deletes. *Delete*, on one comment, deletes at once, and there is no way back. It is the same for a talk, now that one can be deleted alone.

**What I would do:** after *Delete*, show *Undo* in the bar for a few seconds.

### 5. “Storage full: export” does not export

When the browser has no room left, the number becomes a button that says *Storage full: export*. A press on it opens the first comment. If there is only a talk, nothing happens. bivio did not find this, because I left
a full storage out of the description. I saw it in the code and then tried it.

**Corrected** in [pull request 17](https://github.com/pietroppeter/bubble-star/pull/17): that button exports, and then the number is back.
"""
nbFigure(picture("full"), "Before: a full storage. Two buttons speak of exporting, and only the second does it.")

nbText """
### 6. Comments on another page are not mentioned

Each page keeps its own comments. A reader who comments on three pages must export three times, and no page says that another one still has comments. This one is also outside the description, which has a single page.

**What I would do:** add a line to the window behind the **?**, such as *You also have comments on 2 other pages of this site*, with links.

### 7. After a reload, an iPhone may be deaf without a warning

When a review is closed and opened again, the next *Talk* now warns that the phone may not hear. After a reload it does not. Pietro's test of the microphone found that
a reload does not help. But one of his own talks, this morning, may have been heard after one. So we first need to know what his phone does.
"""
nbFigure(picture("deaf"), "Talk, Pause, reload, Talk. In the test the phone is deaf here, and the bar says *Listening*.")

nbText &"""
### 8. After a short pause, “No words yet” can come too early

On an iPhone, press *Talk*, say a few words, press *Pause* after about two seconds and then *Talk* again. Less than two seconds later the bar says *No words yet. If you are speaking, the microphone does
not hear you.* The five seconds of silence that should come first are counted from the first *Talk*, not from the second. The comparison with the real program found it, in this morning's version,
and the version of this review had it too: I tried it.

**Corrected** in [pull request 16](https://github.com/pietroppeter/bubble-star/pull/16): the count ends at *Pause* and starts again at *Talk*.

### Two limits of the iPhone

The rules *You can always be heard again* and *You can change the language* break because an iPhone does not hear again once its microphone was
closed ([WebKit bug 321436](https://bugs.webkit.org/show_bug.cgi?id=321436)). Bubble Star cannot repair that. It can only say so in time.

## Try it

This is the corrected version, on an iPhone. Press the moves and look at the bar. Under *The rules*, **▶ the shortest way there** plays the moves that break one.
"""

nbRawHtml explorer("iphone", now)   # a figure of bivio's, filled in by app/explorer.nim

nbText """
## Is the description true?

A review of a description is worth nothing if the program does something else. So a second program, `replay.mjs`, makes the moves in the real Bubble Star, in Chromium at the size
of an iPhone, and after each one compares the words and buttons in the bar, and the microphone, with what the description says.
"""
nbText readFile(src / "checked.md")

nbText &"""
It was not right at first. The comparison corrected the description several times, for example about what the bar says when a talk begins again after a silence.

What this does not show:

- The voice and the clock are stand-ins. Nothing was tried on a real iPhone. That a closed microphone leaves the phone deaf comes from Pietro's own test.
- The description has at most two comments and two talks. It leaves out the window of the first visit, pictures in a comment, moving the bar, *Send*, and comments from an older version of the page.
- Time passes in a few fixed steps, such as *five seconds without a word*. So the eighth finding is not in the description.
- A rule that nobody wrote is not checked. The fifth, sixth and eighth findings show it.

## What this says about bivio

- **Writing the rules found as much as running them.** To write *a button that the bar names is in sight*, one has to ask what the bar names.
- **The short paths were the useful part.** Each could be tried by hand in a few seconds, and sent to whoever was changing the code.
- **Comparing with the real program should be part of bivio.** It needs the moves as a file, and a function that makes each one in the browser.

## Sources

- The description: `bubble-star-states/src/cases/bubble.nim`, from `src/review.js` and `src/talk.js` of [Bubble Star]({repo}) at commits [b155c3b]({repo}/commit/b155c3b) (this morning) and [9884deb]({repo}/commit/9884deb) (now). The findings were made on [a3e01ac]({repo}/commit/a3e01ac). MIT, © Pietro Peterlongo.
- The corrections: pull requests [13]({repo}/pull/13), [14]({repo}/pull/14) and [15]({repo}/pull/15).
- [bivio]({bivioPage}), copied unchanged. The diagrams are drawn by [nimaki](https://github.com/pietroppeter/nimaki), the page is made with [nimib](https://github.com/pietroppeter/nimib).
"""

nbApp "explorer"
nbSave
addToc(nb.doc.filename)
