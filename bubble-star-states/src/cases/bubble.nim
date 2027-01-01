## Bubble Star's review bar as a bivio machine: src/review.js and src/talk.js of pietroppeter/bubble-star at two commits of 1 January 2027, b155c3b
## (`first`) and 9884deb, with the drawing taken away and every field that decides what the bar shows kept. `bar` says what is in sight, word by word:
## src/replay.mjs makes every move of this machine in the real Bubble Star and compares the two.
## Small scope: at most two comments and two talks. Left out: the window of the first visit, screenshots, dragging, Send,
## comments of older revisions, and a browser whose storage is full.
import std/strutils
import ../lib/bivio

type
  Talk* = enum
    tkNone = "not talking"
    tkOn = "listening"
    tkEnding = "waiting for the last words"
  Line* = enum          ## what the bar says in words
    lnNone = ""
    lnListening = "Listening: scroll, speak, tap"
    lnWords = "(your words)"
    lnWaiting = "Waiting for the last words…"
    lnPaused = "Paused. The microphone stays on, … Nothing you say now is kept. Mic on turns it off."
    lnPause = "Paused. What you said is kept. Closing the review turns the microphone off."
    lnPauseEmpty = "Paused. Closing the review turns the microphone off."
    lnMaybe = "Listening, but this phone may not hear you …"
    lnLate = "The microphone went off after five minutes. …"
    lnNoWords = "No words yet. If you are speaking, the microphone does not hear you."
    lnLost = "No words are coming. … Close the browser and open the page again"
    lnProblem = "No words were heard. …"
  Just* = enum          ## what the last move did that nobody told the reader
    jNothing = "nothing unusual"
    jRestarted = "a second press on Stop began to listen again"
    jUnheard = "you spoke, the phone was deaf, and the bar said Listening"
    jSelection = "the words you had selected were forgotten"
    jEmpty = "an empty review was copied"
    jTwice = "old comments were copied again with the new ones"
    jDeleted = "what you wrote or said is gone for good"
  Sheet* = enum shClosed = "closed", shEmpty = "open, empty", shWritten = "open, written", shOlder = "open, a talk from before the reload", shTalk = "open, the talk that Talk goes on with"
  App* = object
    first*: bool        ## the version of the morning, b155c3b, with the button Mic on
    iphone*: bool       ## talk.js's HOLD: Stop leaves the microphone on
    open*: bool         ## the review is open
    talk*: Talk
    any*, quiet*: bool  ## since the last Talk: words came; five seconds passed without any
    mic*: bool          ## the microphone is on
    deaf*: bool         ## an iPhone whose microphone was closed once: nothing is heard until the browser is closed
    closed*: bool       ## talk.js knows that it closed it
    saidWhy*: bool      ## the pause was explained once
    line*, told*: Line  ## the words in the bar; the ones that stay until OK
    words*: bool        ## this talk has words; a talk ends with Clear or with a reload
    older*: int         ## talks kept from before a reload
    fresh*: int         ## comments written and not copied yet
    old*: int           ## comments written and already copied
    talkOld*, talkNew*: bool   ## the talk has words already copied; words not copied yet
    sheet*: Sheet
    sheetOld*: bool     ## the comment in the box is one already copied
    selected*: bool
    copied*, sure*: bool       ## Clear is there; Clear asks
    just*: Just

func notes(a: App): int = a.fresh + a.old + ord(a.sheet == shEmpty)
func kept(a: App): bool = a.older > 0 or a.words             ## the page keeps a talk with words in it
func something(a: App): bool =
  (if a.first: a.notes else: a.fresh + a.old) > 0 or a.kept   # an empty comment was something
func count(a: App): int =      ## the number in the bar
  a.notes + (if a.first: 0 else: a.older + ord(a.words))
func talking(a: App): bool = a.talk != tkNone
func wordy(a: App): bool = a.talking or a.told != lnNone    ## the bar is only words, and Talk or Stop

func pausing(a: App): bool =   ## the line over the buttons
  a.iphone and not a.first and not a.wordy and a.mic

func bar*(a: App): seq[string] =
  ## What is in sight in the bar, in order.
  if not a.open: return
  let word = (if a.talk != tkOn: "Talk" elif a.iphone and not a.first: "Pause" else: "Stop")
  if a.wordy:
    result.add $a.line
    if not a.iphone and a.talking: result.add "EN"
    if not a.talking: result.add "OK"
    result.add word
    return
  if a.pausing: result.add (if a.words: $lnPause else: $lnPauseEmpty)
  result.add "?"
  result.add (if a.selected: "Comment ✓" else: "Note")
  if a.iphone and not a.mic: result.add "EN"
  result.add word
  if a.iphone and a.first and a.mic: result.add "Mic on"
  if a.count > 0: result.add $a.count
  if a.something: result.add "Export"
  if a.copied: result.add (if a.sure: "Clear all?" else: "Clear")

func key(a: App): string = $a

# ---- the procs of review.js and talk.js, under their names

func showTalk(a: var App) =
  if a.told != lnNone: a.line = a.told

func leave(a: var App) =        ## closes the box; an empty comment goes
  if a.sheet == shEmpty: a.copied = false
  a.sheet = shClosed
  a.sheetOld = false
  a.sure = false

func finish(a: var App) =
  let problem = not a.any and a.quiet
  var why = lnNone
  a.talk = tkNone
  if a.iphone and a.first and not a.saidWhy:
    a.saidWhy = true
    why = lnPaused
  if not a.iphone: a.mic = false
  if a.any: a.words = true
  if a.words: a.copied = false
  a.told = (if problem: lnProblem else: why)
  a.any = false
  a.quiet = false
  a.sure = false
  if a.told == lnNone: a.line = lnNone
  a.showTalk

func release(a: var App) =
  if not a.iphone: return
  if a.talking: a.finish
  if not a.mic: return
  a.mic = false
  a.deaf = true
  a.closed = true

func begin(a: var App) =        ## talk.js's start
  a.talk = tkOn
  a.any = false
  a.quiet = false
  a.line = (if a.iphone and a.closed and not a.mic and not a.first: lnMaybe else: lnListening)
  a.mic = true
  a.showTalk

func moves(a: App): seq[Move[App]] =
  template move(words: string, by: Who, body: untyped) =
    block:
      var b {.inject.} = a
      b.just = jNothing
      body
      result.add Move[App](label: words, who: by, to: b)
  let buttons = a.bar
  if not a.open:
    move("open the review", you):
      b.open = true
      b.showTalk
  else:
    move("close the review", you):
      b.open = false
      b.selected = false
      if b.iphone: b.release
      elif b.talk == tkOn:
        b.talk = tkEnding
        b.mic = false
        b.line = lnWaiting
      b.leave
    move("reload the page", you):
      if b.iphone and b.mic: b.deaf = true
      if b.any or b.words: b.older = (if b.first: 1 else: b.older + 1)   # before, nothing counted them
      b.words = false
      b.mic = false
      b.closed = false
      b.saidWhy = false
      b.talk = tkNone
      b.any = false
      b.quiet = false
      b.line = lnNone
      b.told = lnNone
      b.leave
      b.selected = false
      b.copied = false
    if not a.talking and a.sheet == shClosed and not a.selected and not a.wordy:
      move("select some words", you): b.selected = true; b.sure = false
  for name in buttons:
    case name
    of "Note", "Comment ✓":
      if a.fresh + a.old < 2 and a.sheet == shClosed:
        move("press " & name, you):
          b.sheet = shEmpty
          b.selected = false
          b.sure = false
    of "Talk":
      if a.talk == tkEnding:
        if a.first:
          move("press Stop a second time", you):
            b.finish
            b.begin
            b.just = jRestarted
        else:
          move("press the button twice", you): discard     # within 400 ms: one press that came twice
          move("press Talk", you):
            b.finish
            b.told = lnNone
            b.begin
      elif a.first or a.older < 2:
        move("press Talk", you):
          b.leave
          b.told = lnNone
          b.begin
          if b.selected:
            if b.first: b.just = jSelection
            else:            # the words are the first thing the talk points at
              b.words = true
              b.talkNew = true
              b.copied = false
          b.selected = false
    of "Stop", "Pause":
      move("press " & name, you):
        b.talk = tkEnding
        if not b.iphone: b.mic = false
        b.line = lnWaiting
        b.showTalk
    of "OK":
      move("press OK", you): b.told = lnNone; b.line = lnNone
    of "Mic on":
      move("press Mic on", you): b.release
    of "1", "2", "3", "4":
      if a.sheet == shClosed:
        move("press the number", you):
          b.sheet = (if b.notes > 0: shWritten elif b.older > 0: shOlder else: shTalk)
          b.sheetOld = b.sheet == shWritten and b.old > 0
          b.sure = false
        if not a.first and a.kept and a.count > 1:
          move("press the number, then ‹", you):      # from the first to the last, which is a talk
            b.sheet = (if b.words: shTalk else: shOlder)
            b.sure = false
    of "Export":
      move("press Export", you):
        b.leave
        let before = b.old > 0 or b.talkOld
        let news = b.fresh > 0 or b.talkNew
        if b.fresh + b.old == 0 and not b.kept: b.just = jEmpty
        elif before and news: b.just = jTwice
        b.old += b.fresh
        b.fresh = 0
        if b.talkNew: b.talkOld = true
        b.talkNew = false
        b.copied = true
    of "Clear":
      move("press Clear", you): b.sure = true
    of "Clear all?":
      move("press Clear all?", you):
        b.leave
        b.fresh = 0
        b.old = 0
        b.older = 0
        b.words = false
        b.talkOld = false
        b.talkNew = false
        b.copied = false
    else: discard
  if a.sheet == shEmpty:
    move("write in the box", you):
      b.sheet = shWritten
      inc b.fresh
      b.copied = false
      b.sure = false
  if a.sheet != shClosed:
    move("press Done", you): b.leave
    move("press Delete", you):
      if b.sheet == shWritten:
        b.just = jDeleted
        if b.sheetOld: dec b.old else: dec b.fresh
      elif b.sheet in {shOlder, shTalk}:
        b.just = jDeleted
        if b.sheet == shTalk: b.words = false else: dec b.older
        if not b.kept:
          b.talkOld = false
          b.talkNew = false
      b.sheet = shClosed
      b.sheetOld = false
      b.copied = false
      b.sure = false
  if a.talk == tkOn:
    move("say something", you):
      if b.deaf:
        if b.line notin {lnNoWords, lnLost, lnMaybe}: b.just = jUnheard
      else:
        b.any = true
        b.talkNew = true
        b.copied = false
        b.line = lnWords
    if not a.any and not a.quiet:
      move("five seconds without a word", world):
        b.quiet = true
        b.line = (if b.iphone and b.closed: lnLost else: lnNoWords)
  if a.talk == tkEnding:
    move("a second or two passes", world): b.finish
  if a.iphone and a.mic and not a.talking:
    move("five minutes pass", world):
      b.release
      if not b.first:
        b.told = lnLate
        b.line = lnLate
    move("the phone turns the microphone off", world):
      b.mic = false
      b.deaf = true
      if not b.first: b.closed = true

# ---- what a reader may expect

func rules(iphone: bool): seq[Rule[App]] =
  template rule(title, words: string, sort: RuleKind, cond: untyped) =
    result.add Rule[App](name: title, said: words, kind: sort,
      test: proc (a {.inject.}: App): bool {.noSideEffect.} = cond)
  rule("Two quick presses on Stop still stop", "A second press in the same place never begins to listen again.", always, a.just != jRestarted)
  if iphone:
    rule("When it says Paused, it is paused", "The bar says so only while the microphone is on and nothing is written down.", always,
      not a.open or a.line notin {lnPaused, lnPause, lnPauseEmpty} and not a.pausing or (a.mic and a.talk == tkNone))
    rule("“What you said is kept” is true", "The bar says so only when something was said.", always,
      $lnPause notin a.bar or a.kept)
    rule("A button the bar names is in sight", "While the words say what Mic on does, Mic on can be pressed.", always,
      not a.open or a.line != lnPaused or "Mic on" in a.bar)
    rule("Nobody speaks to a deaf phone", "When the phone can't hear, the bar says so before you speak.", always, a.just != jUnheard)
    rule("You can always be heard again", "From every state, without closing the browser, a talk that hears you can be reached.", canStill, a.talk == tkOn and not a.deaf)
    rule("You can change the language", "From every state, EN can be reached on a phone that still hears.", canStill, "EN" in a.bar and not a.deaf)
  rule("Selected words are not forgotten", "No button drops a selection without using it.", always, a.just != jSelection)
  rule("The bar shows all that Export copies", "When a talk is kept, something in the bar says so, as the number does for comments.", always,
    "Export" notin a.bar or not a.kept or not a.first and $a.count in a.bar)
  rule("No empty review is copied", "Export is there only when it has something to copy.", always, a.just != jEmpty)
  rule("Clear has something to clear", "Clear is in the bar only while there are comments or a talk.", always, "Clear" notin a.bar or a.something)
  rule("Each comment is sent once", "A new export doesn't repeat the comments of the one before.", always, a.just != jTwice)
  rule("No single press deletes what you wrote", "Clear asks “Clear all?”, so Delete should ask or be undone.", always, a.just != jDeleted)
  rule("A closed review doesn't listen", "When the review is closed, the microphone is off.", always, a.open or not a.mic)
  rule("While it listens, Stop (or Pause) is in sight", "A reader who talks can always stop.", always, not a.open or a.talk != tkOn or "Stop" in a.bar or "Pause" in a.bar)
  rule("Export can always be reached", "From every state, with something written, Export comes back.", canStill, a.something and "Export" in a.bar)
  rule("The review can always be closed", "From every state.", canStill, not a.open)

func show(a: App): seq[(string, string)] =
  result = @[
    ("the bar", (if a.open: a.bar.join("  ·  ") else: "(none: the review is closed)")),
    ("the microphone", (if a.mic: (if a.talk == tkOn: "on, and kept" else: "on, and thrown away") else: "off")),
    ("the phone", (if a.deaf: "deaf until the browser is closed" else: "hears you")),
    ("the box", $a.sheet),
    ("comments", $(a.fresh + a.old) & (if a.old > 0: ", " & $a.old & " copied already" else: "")),
    ("the talk", (if a.kept: "kept" elif a.any: "words so far" else: "none"))]
  if a.just != jNothing: result.add ("just now", $a.just)

func views(iphone: bool): seq[View[App]] =
  result.add View[App](name: "the bar", see: func (a: App): string =
    if not a.open: "Closed"
    elif a.talk == tkOn: "Listening"
    elif a.talk == tkEnding: "Waiting for the last words"
    elif a.told == lnPaused: "The pause, explained"
    elif a.told == lnLate: "“The microphone went off”"
    elif a.pausing and a.sheet == shClosed: "Paused, and the buttons"
    elif a.told == lnProblem: "“No words were heard”"
    elif a.sheet != shClosed: "Buttons, and a comment open"
    else: "Buttons")
  if iphone: result.add View[App](name: "the microphone", see: func (a: App): string =
    if a.mic: (if a.talk == tkOn: "On, listening" else: "On, in a pause")
    elif a.deaf: (if a.talk == tkOn: "DEAF, and you talk" else: "Off, and the phone is deaf")
    else: "Never used")
  result.add View[App](name: "what Export would copy", see: func (a: App): string =
    let n = a.fresh + a.old
    if n == 0 and not a.kept: (if a.sheet == shEmpty and a.first: "An empty comment" else: "Nothing")
    elif n == 0: "A talk"
    elif a.kept: "Comments and a talk"
    else: "Comments")

func bubble*(iphone: bool; first = false): Machine[App] =
  Machine[App](name: "Bubble Star " & (if iphone: "on an iPhone" else: "elsewhere") & (if first: ", before the change" else: ""),
    start: App(iphone: iphone, first: first), key: key, moves: moves, rules: rules(iphone), views: views(iphone), show: show)
