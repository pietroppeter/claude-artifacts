## Writing code on a phone: what people have tried. A survey of touch code editors (modes and selection,
## structure editors, suggestion and checking while typing), with candidate UI branches for the
## Nimony AoC app at the end. No data: everything is prose, tables and HTML mock-ups.
## Build: sh deps.sh && nim r index.nim   (from this folder; writes ../index.html; PCE_DEPS moves the deps folder)
import std/[os]
import nimib
import tabelline, tabelline/nimib
import lib/blocks
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)

nbInit
nb.doc.filename = currentSourcePath().parentDir.parentDir / "index.html"
nb.title = "Writing code on a phone: what people have tried"
nb.usePhoneStyle
nbReview(tpage = "phone-code-editing", tsource = "phone-code-editing/src/index.nim")

nbHtml """<h1>Writing code on a phone: what people have tried<span class="caret" aria-hidden="true"></span></h1>"""

nbLede """
Fifteen years of experiments with touch code editors, from Microsoft Research's TouchDevelop to
today's structure editor papers, read with one question: what should the editor of the
[Nimony AoC app](https://pietroppeter.github.io/aoc-nimony/) try next? Two directions: a
**select mode** apart from the typing mode, and an editor that **suggests and checks** as you
type, because it knows the language.
"""

nbPrompt("Pietro", "3 Dec 2026", [
  "I want to experiment with a better UI for writing code (on a phone). As a first thing I want you to research if there are others who experimented and found good ideas. I have two directions in mind: having two different modes (a select mode where it is super easy to select a row, or words and cut and paste or move things around, and a insert mode); the other direction is to have a way to suggest and check while you are writing stuff (taking advantage of the fact that you know syntax and semantic of language). For experimenting we could have have different “branches” of UI live at different URLs. But first, research and write an article on what are the things that people have done",
  "(This is for nimony AoC btw)",
])

nbTldr """
- **Both directions have been tried, and both have evidence behind them.** The best single
  precedent is **TouchDevelop** (Microsoft Research, 2011–2016): it had a select-first editor for
  whole statements and a token keypad for expressions that parsed and type-checked after every tap.
- **Selection is the real problem on touch, more than typing.** TouchDevelop tried five ways to
  select and kept one: *a tap selects the whole statement, then you slide to adjust.* Long-press,
  pinch-zoom and drag all lost.
- **People select lines from the gutter, and mostly select names and blocks.** A study of 78
  students' selections found names, blocks and calls the most selected, but only half the
  selections on exact syntax boundaries: select by syntax first, then allow fine adjustment.
- **Select-then-act beats verb-then-object on touch.** Kakoune and Helix (select first, then a
  command; grow the selection by syntax node) fit a thumb better than vim's `d2w`. Porting vim as
  is fails on the basics: phones have no Escape key.
- **Pure structure editors keep losing to text.** Darklang dropped its structured editor; the
  research editors that do well (tylr, Pantograph, Hazel) keep text-like typing and add structure
  *around* it. Stride's frames cut syntax fiddling for beginners; Pantograph was 1.4× slower than
  text, with fewer syntax errors.
- **Suggestions work best as whole tokens on big keys.** A syntax-directed keyboard (27 people)
  gave fewer errors and fewer keystrokes per character than the stock keyboard; TouchDevelop put
  identifiers on keys so they could never be misspelled.
- **For the AoC app**: Nim's indentation makes lines and indented blocks natural units to select,
  and the app already runs the Nimony parser and checker in the browser. The [last chapter](#branches)
  proposes six UI branches; start with **lines** (a select mode) and **strip** (a token bar).
"""

nbToc @[
  ("why-hard", "Why phones are hard for code"),
  ("modes", "Direction 1: modes and selection"),
  ("structure", "Structure editors: how far to go"),
  ("suggest", "Direction 2: suggest and check while typing"),
  ("verdict", "What worked, what didn't"),
  ("aoc", "Where the AoC app stands"),
  ("branches", "Candidate branches to prototype"),
  ("sources", "Sources, and what I could not read"),
]

# =========================================================================================== 1
nbChapter("why-hard", "Why phones are hard for code", "three problems, in order of pain")

nbText """
The survey by [Sukumar and Metoyer (2017)](https://arxiv.org/abs/1708.05805), which read the
research on programming with touchscreens up to then, names the same three barriers as everyone:
no physical keyboard, a small screen, and (then) slow processors. For code the keyboard problem is
mostly about **symbols**: `()[]{}:=<>.` hide on a second or third layer of a phone keyboard,
and code is full of them. The screen problem is mostly about **precision**: a finger covers several
characters, so placing a caret or dragging a selection handle is slow and error-prone.

A third problem is less obvious: **moving code around**. On a desktop you cut a block, move the
cursor, paste: three cheap gestures. On a phone each step is a fight with selection handles and
the system's copy menu. The study of [Python Parsons problems on touch devices](https://www.researchgate.net/publication/258507050_How_to_Study_Programming_on_Mobile_Touch_Devices_Interactive_Python_Code_Exercises)
(where students drag given lines into order) found exactly the two things that hurt in Python-like
languages: students had trouble **indenting** the lines, and kept going back to earlier states.
"""

nbNote(nkAoc, """
The AoC app already fixed the first problem the usual way: a bar of symbol keys above the
keyboard, plus <kbd>⇥</kbd> <kbd>⇤</kbd> for indentation. The other two, precision and moving
code, are what the two directions in this page are about.
""")

# =========================================================================================== 2
nbChapter("modes", "Direction 1: modes and selection", "a select mode, apart from typing")

nbSection("touchdevelop-select", "TouchDevelop: tap selects a statement")

nbText """
[TouchDevelop](https://mmoskal.github.io/pdf/touchdevelop-tr.pdf) (Tillmann, Moskal, de Halleux
and Fähndrich, Microsoft Research, 2011) is the most thorough attempt at a phone-only programming
environment, and its technical report explains its choices, including the ones that failed. It
later grew into Microsoft MakeCode.

Its editor is **select first**. The code view is read-only: the font is readable, *"but not big
enough for precise selection"*. You tap anywhere on a statement and **the whole statement is
selected**. If it is not the one you meant, you slide the code up or down to move the selection.
A row of buttons then appears: edit the expression, copy, cut, paste, insert a statement above or
below. Cut and paste only ever work on whole statements, so a program can never be broken at
the statement level.

The report lists the selection models they tried and dropped, and why:
"""

nbTable toTableData(@[
  (model: "Pinch to zoom, then tap", why: "\"continuous zooming and changing of the viewing area is confusing\""),
  (model: "Drag an \"edit\" or \"add\" button onto the spot", why: "precise, but slow: long finger movements for every action"),
  (model: "Long-press (500 ms) for a selection cursor, then drag", why: "the hold is too long for something done all the time, and it fights with scrolling"),
  (model: "Two taps: the first zooms, the second selects", why: "precise, but always one tap more"),
  (model: "**Tap selects the whole statement, slide to adjust** (kept)", why: "one tap, no zoom, no hold; mistakes are cheap to fix"),
]):
  optCssTheme()
  tabHeader "Selection models TouchDevelop tried", "from the 2011 technical report, section 4.3"
  colsLabel:
    model: "model"
    why: "verdict"
  fmtMarkdown ["model", "why"]

nbNote(nkLesson, """
Make the **unit of selection big** (a statement, a line), make **one tap** select it, and let the
user correct a wrong pick cheaply. Avoid long-press as the main gesture: it is slow and it
competes with scrolling. These are the cheapest lessons to copy on this whole page.
""")

nbSection("vim-touch", "Vim on a touchscreen")

nbText """
Porting vim as it is has been tried many times, and it mostly shows the problems.
[VimTouch](https://github.com/kvj/vimtouch) (Android, 2012) is full vim with finger gestures added
(tap to move the cursor, fling to scroll, pinch to zoom); it never got a touch answer for visual
mode. [8VIM](https://news.lavx.hu/article/8vim-a-text-editor-inside-your-keyboard-inspired-by-8pen-and-vim)
went the other way and put vim-like modal editing *inside a keyboard*, with 8pen's circular
gestures. Users of vim mode in Obsidian on phones [ask for the basics](https://forum.obsidian.md/t/support-vim-on-mobile-without-a-physical-keyboard-implement-extended-virtual-keyboard/60536):
there is no Escape key, so you cannot leave insert mode without mapping `jj` or similar.

The useful idea in the vim family for touch is not vim but its descendants
[Kakoune](https://kakoune.org/) and [Helix](https://docs.helix-editor.com/syntax-aware-motions.html):
**selection first, then the action** (`w d`, not `d w`). On a phone that is the natural order:
you see what you selected before you decide what to do with it, and the action is a button.
Helix adds syntax-aware motions on the tree-sitter syntax tree: <kbd>Alt-o</kbd> grows the
selection to the parent node, <kbd>Alt-i</kbd> shrinks it, <kbd>Alt-n</kbd> <kbd>Alt-p</kbd> jump
to the next and previous sibling. Four buttons, and you can select any expression, argument list,
statement or block without touching a selection handle.
"""

nbNote(nkLesson, """
A touch select mode should be **select-then-act** (Kakoune/Helix), not verb-then-object (vim).
**Grow / shrink / next / previous** over the syntax tree is the best known way to select
"structural" things without precise dragging, and it is four buttons.
""")

nbSection("gestures", "Gestures, keyboards and cursor control")

nbText """
[RefactorPad](https://dl.acm.org/doi/10.1145/2494603.2480317) (Raab, Wolff and Echtler, EICS 2013)
asked 16 computer science students to *invent* gestures for common editing and refactoring tasks
on a tablet, by finger and by pen (a "guessability study"), and turned the gestures they agreed on
into a set for touch code editors. Three findings matter here:

- **The line-number gutter is where people select lines.** For *select multiple lines*, one group
  swiped down the line numbers, the other swiped across the code from top left to bottom right;
  the author notes that without asking users, nobody would have predicted the gutter as the most
  popular target.
- **One finger, one hand.** Most participants used a single finger; multi-touch was rare, even
  when invited to be creative. 44% ended up preferring the pen, and 31% a mix.
- **Leave buffer zones.** Almost every participant hit the buttons of the top bar by accident while
  gesturing on the code below them.

The apps people actually use on phones went for smaller fixes:

- **Cursor control**: the spacebar-as-trackpad gesture of iOS and Gboard is the most requested
  feature in phone editor reviews; a [review of Spck Editor](https://apps.apple.com/app/id1507309511)
  names its absence as the main gap. A [Codea forum thread](https://talk.codea.io/t/the-selection-button-on-the-extra-keyboard-key-bar/11779)
  asks for a key-bar button that turns cursor moves into a selection: a one-key select mode.
- **A touch action bar**: [Spck](https://spck.io/docs/editor) shows a bar of actions floating
  over the selection, and its own touch cursors.
- **Symbol keyboards**: [Unexpected Keyboard](https://github.com/Julow/Unexpected-Keyboard), made
  for programmers in Termux, puts symbols on swipes to the corners of each key.
  [Swift Playgrounds](https://support.apple.com/guide/playgrounds-ipad/itc14b3eb0fa/ipados) does
  the same with downward swipes on letter keys.
- **Drag code in**: Swift Playgrounds lets you press and hold a code example and drag it to where
  it should go, with the insertion point shown as you drag.
"""

nbSection("raab-select", "How programmers select code, and selection rails")

nbText """
Felix Raab's [dissertation](https://epub.uni-regensburg.de/33107/) (Regensburg, 2016),
*Source Code Interaction on Touchscreens*, continues RefactorPad with the only measured study of
**what programmers actually select**. It logged the work of 78 students writing Android apps in
Eclipse and matched every selection to the syntax tree:

- The most selected things were **names** (32% of selections), then **blocks**, then **method
  calls**. Name edits were also the most common edit in an earlier study of experienced Java
  programmers.
- Only **about half** of the selections started or ended exactly on a syntax node boundary
  (40% on both). So syntax-aware selection should *start* a selection, not be the only way to
  shape it: fine adjustment must stay possible.

From that he designed touch selection techniques, built into his touch IDE:

- **Syntax-aware selection**: a short press (about 0.2 s) selects the innermost syntax node under
  the finger, so pressing on `if` selects the whole `if` statement. A "magnet" handle then extends
  by syntax, an ordinary handle by characters.
- **Selection panning**: press on a line number in the gutter and drag to select a range of lines.
- **Selection rails**: press anywhere on the gutter and bold lines appear beside every block; tap a
  rail to select that block, tap it again to grow the selection to the parent block, up to the
  whole file. Blocks were the second most selected kind of node, so they get their own widget.
"""

nbNote(nkLesson, """
For Nim this is almost a spec: the **gutter** selects lines, **rails** beside indented blocks
select blocks (tap again for the parent), and a tap on a word selects the name, the most selected
thing of all. Keep a way to adjust by hand: half of real selections are not syntax nodes.
""")

nbHtml """<div class="mocks">"""
nbMock("select mode: tap a line", [
  ("", "proc part1(s: string): int ="),
  ("", "  for line in s.splitLines:"),
  ("sel", "    if line.len == 0: continue"),
  ("", "    result += parseInt(line)"),
  ("", ""),
], ["▲", "▼", "⇤", "⇥", "⧉", "✂", "⎀", "#"], "One tap selects the line (TouchDevelop's model). The bar acts on it: move, indent, duplicate, cut, paste, comment.")
nbMock("select mode: grow by syntax", [
  ("", "proc part1(s: string): int ="),
  ("sel", "  for line in s.splitLines:"),
  ("sel", "    if line.len == 0: continue"),
  ("sel", "    result += parseInt(line)"),
  ("", ""),
], ["⊖", "⊕", "‹", "›", "✂", "⎀", "⇥", "✎"], "⊕ grew the selection from the line to its parent, the whole for loop (Helix's Alt-o). ‹ › jump to siblings.")
nbHtml """</div>"""

# =========================================================================================== 3
nbChapter("structure", "Structure editors: how far to go", "from blocks to typed trees, and back to text")

nbText """
If code is a tree, why not edit the tree? Structure (or projectional) editors are as old as the
[Cornell Program Synthesizer](https://en.wikipedia.org/wiki/Structure_editor) (1981), and touch
seemed to be their moment: no typing, just taps. Yair Chuchem keeps a
[long list of them](https://github.com/yairchu/list-of-structural-editors). The record is mixed,
and the way it is mixed is instructive.
"""

nbSection("blocks", "Blocks and frames")

nbText """
**Blocks** are the success story for beginners, and they work on phones:
[Pocket Code](https://en.wikipedia.org/wiki/Catrobat) (Catrobat) is a Scratch-like block language
made for smartphones, for children from about eight. In classrooms the evidence is subtler. In
[Weintrop and Wilensky's studies](https://www.raspberrypi.org/blog/block-based-programming-does-it-help-students-learn/)
the gains from starting with blocks did not carry over to Java later (nor did blocks hurt), and a
**hybrid** blocks-and-text environment did best.

**Frames** are blocks for statements with text inside. [Stride](https://en.wikipedia.org/wiki/Frame-based_editor)
(in Greenfoot, by Kölling's group) makes each statement a frame you insert with one key, while
expressions are typed as text. In a 2016 study (Price, Brown, Lipovac, Barnes and Kölling, ICER) with middle school
students, the Stride group spent significantly less time on purely syntactic edits and less time
with code that did not compile than the group using Java text. That split, **structure for
statements, text for expressions**, is the same one TouchDevelop chose, independently.
"""

nbSection("lisp", "Trees you can tap: Lisp on an iPad")

nbText """
Lisp's syntax is already a tree, so it gets tried first. **Lisping** (iPad, Scheme and Clojure)
made the parse tree tappable: tap to select a form, then act on it. On
[Hacker News](https://news.ycombinator.com/item?id=14609215) one commenter found the demo awkward on
touch, another was building a touch editor that shows nesting visually.
[Flense](https://github.com/mkremins/flense) did paredit-style editing (select a form, then
slurp, barf, wrap) on a tree model. [Sapling](https://github.com/kneasle/sapling) is a vim-like
*modal* structure editor, a direct ancestor of the "select mode" idea, now paused by its author.
"""

nbSection("research", "The research editors: keep typing, add structure")

nbText """
The current research line, mostly from Cyrus Omar's group in Michigan, starts from the failures:
pure structure editors are **viscous**. Changing `a + b` into `(a + b) * c`, or moving a closing
bracket, takes many awkward tree operations where text takes two keystrokes.

- **[tylr](https://icfp22.sigplan.org/details/tyde-2022-papers/6/tylr-a-tiny-tile-based-structure-editor)**
  (Moon, Blinn and Omar, 2022) is a tile-based editor: tokens are tiles that keep the tree, but you
  **select and edit them linearly, like text**. In its lab study participants used that freedom,
  and it sped up some modification tasks compared with JetBrains MPS (a classic projectional editor).
- **[Gradual structure editing](https://conf.researchr.org/details/vlhcc-2023/vlhcc-2023-research-papers/8/Gradual-Structure-Editing-with-Obligations)**
  (teen tylr, VL/HCC 2023) lets you temporarily break the structure to edit it like text, and shows
  the missing pieces as **obligations** that must be filled to put it back together. In a lab study
  against a text editor and a traditional structure editor, on structurally complex edits, it
  resolved most (not all) of the usability problems found in earlier work, and was competitive
  with text editing on most tasks.
- **[tall tylr](https://arxiv.org/abs/2508.16848)** (OOPSLA 2025) is a parser that completes any
  broken code with obligations: if you type `let x`, it shows `let x = ▢ in ▢`. In its study
  (9 people) 8 found it at least somewhat easy to use and 7 said obligations helped while
  *writing* ("I always would like placeholder completions until I have a complete expression!").
  But 5 said they got in the way while *modifying* code, and half found the placeholders visually
  distracting: *"it seemed to just break and also just jumble up the screen which is when I
  probably would've preferred a normal editor with red text"*.
- **[Pantograph](https://arxiv.org/abs/2411.16571)** (Prinz, Blanchette and Lampropoulos, POPL 2025)
  introduces **tree selection**: you can select a node *with a hole in it* (a "one-hole context",
  like the `append l2` around some argument), so wrapping and unwrapping code is a cut and a paste.
  It keeps programs well typed by propagating type changes. With 13 students over 12 tasks, it was
  about **1.4× slower** than a text editor with type checking, but nearly all text-editor users
  made syntax errors and only 3 Pantograph users did. Seven of 13 changed a variable's type by
  accident, through propagation.
- **[Hazel](https://arxiv.org/abs/1805.00155)** (Omar et al.) gives *every* editor state a meaning:
  unfinished or ill-typed code is wrapped in **typed holes**, so the program can be type-checked
  and even run while you are in the middle of an edit.
"""

nbSection("darklang", "Darklang: a structured editor, abandoned")

nbText """
[Darklang](https://blog.darklang.com/an-overdue-status-update/) ("Darklang classic", live from
2019) could only be edited in its own browser-based structured, projectional editor, and in
February 2023 they forked the codebase and deleted it. Their status update is blunt: *"our custom
in-browser editor was bad"*. It was often broken, *"leading users frustrated that they couldn't
just type their code the way they wanted. Too fancy for our own good."* It was another tool to
switch to and from, it was **about 50% of the codebase**, and it lived in its own ReScript world.
The one thing they missed: quick edits with nothing to set up. Later, when the company changed
hands, they added that a structured editor *"didn't make sense when the LLM is generating the
code"* ([goodbye Dark Inc.](https://blog.darklang.com/goodbye-dark-inc-welcome-darklang-inc/)).
"""

nbNote(nkLesson, """
Don't build a pure structure editor. What has evidence behind it is **text plus structure**:
structure for the coarse units (statements, lines, blocks), text for expressions, and the syntax
tree used to *select* and to *show what's missing*, not to forbid typing. And obligations or
placeholders help when writing new code and annoy when changing old code, so show them only
while you are writing.
""")

# =========================================================================================== 4
nbChapter("suggest", "Direction 2: suggest and check while typing", "the editor knows the language: use it")

nbSection("token-keys", "Whole tokens on big keys")

nbText """
TouchDevelop's expression editor is the strongest precedent here too. It did not use the phone
keyboard at all for code: it had its own **calculator-like keypad** with keys *"much bigger than
the usual on-screen keyboard"*. Its main page showed the identifiers most likely to be wanted
here (recent properties, local and global variables, actions); an operator page vanished after
one tap, because you rarely need two operators in a row, while the number page stayed. Identifiers
were **atoms**: you never type them, so you can never misspell them. And *"the expression is
parsed and type-checked after each tap on a key"*, which drives error messages, completion and
help. Errors were shown in orange with the message for the token before the cursor.

How fast was it? The authors' own example program took 20 taps, about **35 seconds** on the
phone against **25 seconds** typed on a laptop: the same order of magnitude.

Their reasoning for the structure/text split is worth quoting: in Eclipse or Visual Studio
*"users seem to be happy to close braces immediately after opening them, and only later fill them
in, because otherwise autocompletion gets confused. On the other hand, people rarely write
particular expressions that way."*

Others confirmed the idea with studies:

- **A syntax-directed keyboard** for Java on tablets (Almusaly and Metoyer, VL/HCC 2015, via the
  [2017 survey](https://arxiv.org/abs/1708.05805)): keys for frequent program constructs, chosen
  by mining Java code, instead of characters. With 27 participants it gave **fewer errors**,
  **fewer keystrokes per character**, and was rated less mentally demanding than the standard
  keyboard.
- **Raab's code entry keyboard** (iPad, 10 students typing a JavaScript program) added keys for
  pairs and special characters, **marking menus** on keys (hold or flick a key for related symbols
  or templates), templates with placeholders, and a completion widget inside the keyboard. Each
  participant inserted about 21 templates and 26 completions; keystrokes per character came out at
  **0.76** (below 1 thanks to templates and completion), with a 5% error rate. Almost all found
  templates and completion *"very convenient and time-saving"*. Half wanted completion to also
  insert the parentheses and show the parameters, and half were annoyed that dragging the cursor
  cancelled the template they were filling in. Everyone made the keyboard and the font bigger than
  the defaults. He also notes that most completion engines fail on misspelled code, a reason to
  insert whole tokens.
- **Swift Playgrounds** shows a shortcut bar of suggestions *"based on the code in your
  playground"* above the keyboard; tap one to insert it.
- **Replit's mobile app** moved to CodeMirror 6 and used its incremental parser (Lezer) for a
  ["smart keyboard"](https://blog.replit.com/mobile-app) that suggests identifiers as you type,
  plus a toolbar with undo, redo, indent and toggle comment. (Today its app is mostly a front for
  its AI agent.)
"""

nbSection("holes", "Holes, placeholders and live checking")

nbText """
The research editors above all check continuously, and their lesson is about **what to show**
while the code is unfinished, which on a phone is most of the time.

- Hazel's typed holes mean the checker never stops at the first error: an unfinished `if` is a
  hole, and everything around it is still checked (and can even run, with
  [livelits](https://par.nsf.gov/servlets/purl/10312229) filling holes with small GUIs, like a
  colour picker).
- tylr's obligations are the syntactic half: the editor shows the `▢` pieces it expects next, and
  the study above says when that helps (writing) and when it hurts (editing).
- TouchDevelop's choice was modest and practical: check after every key, colour the bad tokens,
  explain the error at the cursor.
"""

nbHtml """<div class="mocks">"""
nbMock("insert mode: a token strip", [
  ("", "proc part1(s: string): int ="),
  ("", "  for line in s.splitLines:"),
  ("ins", "    result += par"),
], ["parseInt", "line", "result", "s", ".", "(", ")", ":"], "The strip above the keyboard offers whole tokens: names in scope first, then what can come next. A tap inserts a token, never a typo.")
nbMock("check as you go", [
  ("", "proc part1(s: string): int ="),
  ("", "  for line in s.splitLines:"),
  ("err", "    result += line"),
  ("dim", "    ▸ type mismatch: got string, want int"),
], ["fix: parseInt(line)", "⌫", "↵"], "After a pause the line is checked in the browser; the message shows under the line, and a known fix becomes a key.")
nbHtml """</div>"""

nbSection("llm", "And LLMs?")

nbText """
The obvious modern answer to *suggest while typing* is an LLM, and it is where Darklang and
Replit went. For this app it is the wrong tool: Pietro writes his Advent of Code solutions by
hand, and the point is the writing. The useful lesson from that world is narrower: **next-edit
suggestions** (offer the edit that usually follows the one you just made) are exactly the kind of
one-tap key the strip above could hold, and can be computed without a model (a renamed variable,
a changed signature, a missing `result`).
"""

# =========================================================================================== 5
nbChapter("verdict", "What worked, what didn't", "the evidence, in one table")

nbTable toTableData(@[
  (idea: "Tap selects a whole statement or line", where: "TouchDevelop", evidence: "kept after trying four alternatives", verdict: "✓ copy it"),
  (idea: "Long-press, pinch or drag to select", where: "TouchDevelop, system text fields", evidence: "slow, fights scrolling, confusing zoom", verdict: "✗ avoid as main gesture"),
  (idea: "Select first, then act", where: "Kakoune, Helix, TouchDevelop, Spck", evidence: "the order a thumb works in; actions become buttons", verdict: "✓ copy it"),
  (idea: "Grow/shrink selection by syntax node", where: "Helix, Pantograph, Raab's touch IDE", evidence: "selects anything with four buttons; but only half of real selections are syntax nodes", verdict: "✓ try it, keep fine adjust"),
  (idea: "Select lines from the gutter; rails for blocks", where: "RefactorPad, Raab's touch IDE", evidence: "where most people swiped to select lines; blocks are the 2nd most selected node", verdict: "✓ copy it"),
  (idea: "Vim keys as they are", where: "VimTouch, Obsidian vim mode", evidence: "no Escape key; verb-first needs a keyboard", verdict: "✗ avoid"),
  (idea: "Pure structure editor", where: "Darklang, classic projectional editors", evidence: "viscous edits; Darklang dropped theirs", verdict: "✗ avoid"),
  (idea: "Structure for statements, text for expressions", where: "TouchDevelop, Stride", evidence: "less time on syntax edits and non-compiling code (Stride study)", verdict: "✓ the sweet spot"),
  (idea: "Whole-token keys from the language", where: "TouchDevelop, Almusaly & Metoyer, Raab", evidence: "fewer errors and keystrokes (27 people); 0.76 keystrokes per character (10 people)", verdict: "✓ try it"),
  (idea: "Suggestion bar above the keyboard", where: "Swift Playgrounds, Replit, Codea", evidence: "shipped in every serious phone editor", verdict: "✓ baseline"),
  (idea: "Check after every edit", where: "TouchDevelop, Hazel", evidence: "errors at the cursor while they are cheap to fix", verdict: "✓ try it"),
  (idea: "Placeholders (holes, obligations)", where: "tylr, Hazel, Stride", evidence: "helped writing (7 of 9), got in the way editing (5 of 9)", verdict: "~ only while writing"),
  (idea: "Multi-touch gestures", where: "RefactorPad", evidence: "participants rarely proposed them, even when asked", verdict: "✗ skip"),
]):
  optCssTheme()
  tabHeader "Fifteen years of touch code editing", "ideas, where they were tried, and the evidence"
  colsLabel:
    idea: "idea"
    where: "tried in"
    evidence: "evidence"
    verdict: "verdict"

# =========================================================================================== 6
nbChapter("aoc", "Where the AoC app stands", "what it has, and what it makes easy")

nbText """
The editor in the [Nimony AoC app](https://pietroppeter.github.io/aoc-nimony/) is a transparent
`<textarea>` over a highlighted copy of the code, with a bar of symbol keys above the phone
keyboard and <kbd>⇥</kbd> <kbd>⇤</kbd> that indent or outdent the selected lines; Return keeps the
indentation. Everything is saved per day in the browser. In the terms of this page it is a good
*insert mode* with no *select mode* and no suggestions yet.

Three things make the two directions cheaper here than in most editors:

1. **Nim's indentation is the structure.** A line is a statement, and "a line plus the lines
   indented under it" is a block. That is TouchDevelop's unit of selection, and Stride's frames,
   for free, without a parser: the first select mode needs nothing but indentation.
2. **The real parser and checker are already in the page.** The app compiles Nimony in the browser
   with the toolchain compiled to WebAssembly: `nifler2` parses, `nimsem` checks types. The same
   tools can check the code as you write it, and NIF keeps a line and column for every node, so
   the syntax tree for *grow selection* is there too. How fast `nimsem` answers on a phone is the
   first thing to measure.
3. **Branches can share your code.** If every branch is served from the same origin (for example
   `pietroppeter.github.io/aoc-nimony/ui/<branch>/`), they share the browser's storage, so the
   same day's solution opens in each branch and Pietro can switch UI mid-puzzle.
"""

nbNote(nkAoc, """
A select mode is also the clean way out of the phone keyboard's grip: with the textarea set
read-only (or `inputmode="none"`) the keyboard stays down, and the screen is all code plus a bar.
Pressing <kbd>✎</kbd> goes back to insert mode at the selection.
""")

# =========================================================================================== 7
nbChapter("branches", "Candidate branches to prototype", "six UI branches, each at its own URL")

nbText """
Each branch is a variant of the editor only (same app, same storage), small enough to build in a
thread, and named for its URL. They are ordered by evidence over effort; the first two are
independent and could be built in parallel.
"""

nbBranch Branch(slug: "lines", name: "**lines**: a select mode for lines and blocks", mode: "select",
  pitch: "A <kbd>Select</kbd> toggle puts the editor in select mode: the keyboard goes away, a tap selects a line, a second tap on another line extends the range, a drag down the line numbers selects a range, and rails beside each indented block select the block (tap again for the parent block). A bar acts on the selection: <kbd>▲</kbd> <kbd>▼</kbd> move, <kbd>⇤</kbd> <kbd>⇥</kbd>, duplicate, cut, copy, paste below, toggle comment, delete. <kbd>✎</kbd> returns to typing. Cut and paste keep indentation right (paste re-indents to the target line), which is the Parsons-problem pain.",
  evidence: "TouchDevelop's tap-selects-statement, kept after four alternatives failed; the gutter as the place people select lines, and Raab's selection rails; select-then-act from Kakoune and Helix.",
  build: "UI only: line and indentation arithmetic on the textarea's text. No parser.",
  cost: "small")

nbBranch Branch(slug: "strip", name: "**strip**: a token bar that knows the code", mode: "suggest",
  pitch: "Replace the fixed symbol bar with a strip that changes with the cursor: names already in the file that match the word being typed (ranked by nearness and recency), then keywords and symbols likely next (`:` after `if x`, `=` after `proc f()`, `in` after `for x`). A tap inserts the whole token. The fixed symbols stay one swipe away.",
  evidence: "TouchDevelop's identifier keys and its \"no misspelling\" atoms; the syntax-directed keyboard study (fewer errors and keystrokes); Swift Playgrounds and Replit ship it.",
  build: "a small Nim tokenizer in the page (no semantics) is enough for a first version; scope from indentation.",
  cost: "small to medium")

nbBranch Branch(slug: "check", name: "**check**: live diagnostics from nimsem", mode: "suggest",
  pitch: "After a pause in typing, run `nifler2` and `nimsem` on the current code in the worker and show errors under the line they belong to, like the mock-up above. Where the fix is mechanical (a missing `:`, an int/string mismatch with an obvious conversion), offer it as a key.",
  evidence: "TouchDevelop's parse and type check after every tap; Hazel; tylr's finding that red text beats clever placeholders when editing.",
  build: "the compile pipeline exists; needs a check-only path, message parsing into line/column, and the timing on a phone.",
  cost: "medium (depends on nimsem's speed)")

nbBranch Branch(slug: "grow", name: "**grow**: select by syntax node", mode: "select",
  pitch: "In select mode, a tap on a word selects the token; <kbd>⊕</kbd> grows the selection to the enclosing node (call, expression, statement, block, proc), <kbd>⊖</kbd> shrinks, <kbd>‹</kbd> <kbd>›</kbd> go to siblings. Then the same action bar as **lines**, plus <kbd>wrap</kbd> (put the selection inside `( )`, an `if`, a `block`).",
  evidence: "Helix and Kakoune's syntax-aware selection; Pantograph's tree selection made wrapping easy; Raab's syntax-aware selection (a short press selects the node under the finger), with a handle for fine adjustment because half of real selections are not nodes.",
  build: "node spans from `nifler2`'s NIF (line and column per node), or a light parser for expressions in the page.",
  cost: "medium")

nbBranch Branch(slug: "snip", name: "**snip**: statement templates with holes", mode: "both",
  pitch: "A key inserts a whole statement with holes: `for ▢ in ▢:`, `if ▢:`, `proc ▢(▢): ▢ =`, `case ▢` with an `of` line; <kbd>⇥</kbd> jumps to the next hole. Holes exist only while you are writing the statement and vanish when you leave it.",
  evidence: "Stride frames; Raab's templates rated time-saving; tylr's obligations helped while writing, hurt while editing (so: short-lived).",
  build: "UI only, plus hole bookkeeping in the textarea.",
  cost: "small")

nbBranch Branch(slug: "pad", name: "**pad**: TouchDevelop's calculator, for one line", mode: "both",
  pitch: "The wild one: editing a line opens a custom keypad instead of the phone keyboard, with big keys for the names in scope, operators that vanish after one tap, and digits that stay. The phone keyboard is only for new names and strings.",
  evidence: "TouchDevelop: 35 s on the phone against 25 s on a laptop for the same program; identifiers can't be misspelt.",
  build: "needs **strip**'s token knowledge and a keypad UI; worth it only if **strip** shows that whole-token input is a win.",
  cost: "large")

nbText """
**How to compare them.** Each branch can count, per day and locally only, the taps and
keystrokes, the undos, and the time with code that does not compile; a small panel shows them.
Solving real AoC days in different branches then gives numbers to set beside the impressions.

**Suggested order**: **lines** and **strip** first (cheap, best evidence, independent), then
**check** once its speed on a phone is known, then **grow**. **snip** can ride along with any of
them; **pad** waits for what **strip** teaches.
"""

# =========================================================================================== 8
nbChapter("sources", "Sources, and what I could not read", "read in full, or second hand")

nbText """
**Read in full**: the [TouchDevelop technical report](https://mmoskal.github.io/pdf/touchdevelop-tr.pdf)
(MSR-TR-2011-49), the [design space survey](https://arxiv.org/abs/1708.05805) (Sukumar and
Metoyer, 2017), [tall tylr](https://arxiv.org/abs/2508.16848) (Moon, Blinn, Porter and Omar,
OOPSLA 2025), [Pantograph](https://arxiv.org/abs/2411.16571) (POPL 2025), Raab's
[dissertation](https://epub.uni-regensburg.de/33107/) (which includes the RefactorPad study),
the two [Darklang](https://blog.darklang.com/an-overdue-status-update/) posts, and the abstract
of [teen tylr](https://conf.researchr.org/details/vlhcc-2023/vlhcc-2023-research-papers/8/Gradual-Structure-Editing-with-Obligations).

**From abstracts, documentation and search summaries**: [tiny tylr](https://icfp22.sigplan.org/details/tyde-2022-papers/6/tylr-a-tiny-tile-based-structure-editor),
[Hazel](https://arxiv.org/abs/1805.00155) and [Hazelnut](https://arxiv.org/abs/1607.04180),
[livelits](https://par.nsf.gov/servlets/purl/10312229),
the Stride evaluation (ICER 2016, via [Wikipedia](https://en.wikipedia.org/wiki/Frame-based_editor)),
[Weintrop's blocks studies](https://www.raspberrypi.org/blog/block-based-programming-does-it-help-students-learn/),
[Helix](https://docs.helix-editor.com/syntax-aware-motions.html),
[Swift Playgrounds](https://support.apple.com/guide/playgrounds-ipad/itc14b3eb0fa/ipados),
[Replit](https://blog.replit.com/mobile-app), [Spck](https://spck.io/docs/editor),
[Unexpected Keyboard](https://github.com/Julow/Unexpected-Keyboard),
[VimTouch](https://github.com/kvj/vimtouch), [Flense](https://github.com/mkremins/flense),
[Sapling](https://github.com/kneasle/sapling), [Pocket Code](https://en.wikipedia.org/wiki/Catrobat),
McDirmid's [Coding at the speed of touch](https://www.microsoft.com/en-us/research/wp-content/uploads/2016/02/p61-mcdirmid.pdf)
(YinYang, Onward! 2011: a tile language designed with its touch editor, after Kodu).

**Still blocked** after the network was opened up: `campar.in.tum.de` (the RefactorPad paper,
whose study is also in the dissertation) and the Replit blog (`blog.replit.com` and
`replit.com`), so the Replit details come from its documentation and search summaries.

This page is a [nimib](https://github.com/pietroppeter/nimib) document,
[`phone-code-editing/src/index.nim`](https://github.com/pietroppeter/claude-artifacts/tree/main/phone-code-editing/src),
with tables by [tabelline](https://pietroppeter.github.io/tabelline/) and the phone mock-ups
drawn in HTML by a custom block. No prototypes yet: those are the branches above.
"""

nbSave
