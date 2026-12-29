## Case 3: narry's snowflake app (docs/devlog/data/narry_0_1/app.nim at narry 87bb22c), with the
## drawing taken away and every field that decides what a press does kept. Each proc is the proc
## of app.nim with the same name, minus the DOM. The homepage version adds one more thing the
## world does: its script arrives late (nbAppScriptLater), and a press before that reloads the page.
## Small scope: the reader can type three texts, and the small crystals still to come count as
## none or some.
import std/[strutils, algorithm]
import ../lib/[bivio, states]

const
  texts* = ["ana", "bo", "cy"]
  invite = "Grow at least three, and compare them."
  already = "You have that one already. Try another text."

type
  App* = object
    state*: State          ## the phase: the table of states.nim
    growing*: bool         ## a big crystal is growing in the drawing
    name*: string          ## the text of the crystal in the drawing
    next*: seq[string]     ## texts sent while a crystal was growing, in order
    names*: seq[string]    ## the row of crystals grown so far
    some*: bool            ## small crystals of a batch still to grow (12 per batch)
    littleOn*: bool        ## a small crystal is growing out of sight
    hint*: string          ## the line under the row
    homepage*: bool        ## the script comes later (the home page)
    loaded*: bool          ## the script is running
    lost*: bool            ## a press was lost to a reload

func snowing(a: App): bool = a.state in {stSnow, stBehind}

func shown(a: App; button: Happening): bool =
  case button
  of evBatch: a.state in {stThree, stReady}
  of evSnow: a.state == stReady
  of evStop: a.snowing
  of evBehind: a.state == stSnow
  of evFront: a.state == stBehind
  of evGrown: false

func hintFor(s: State): string =
  case s
  of stNone: invite
  of stOne: "Two more, with other texts."
  of stTwo: "One more."
  of stThree: "No two alike. Now you can make a batch of snow."
  of stReady: "Twelve more are on their way, one by one. You can let it snow."
  of stSnow, stBehind: ""

func happens(a: var App; event: Happening) =
  if not a.state.can(event): return
  a.state = a.state.after(event)
  case event
  of evBatch: a.some = true
  of evStop:
    a.names.setLen 0
    a.some = false
    a.next.setLen 0
    a.littleOn = false
    a.growing = false
    a.name = "narry"
  else: discard
  a.hint = hintFor(a.state)

func start(a: var App; text: string) =
  if a.growing:
    if text != a.name and text notin a.next:
      a.next.add text
      a.hint = text & " grows next."
    return
  a.name = text
  a.growing = true

func finish(a: var App) =
  a.growing = false
  if a.name in a.names: a.hint = already
  else:
    a.names.add a.name
    a.happens evGrown
  if a.next.len > 0:
    let text = a.next[0]
    a.next.delete(0)
    a.start(text)

func key(a: App): string =
  var names = a.names
  names.sort()
  $a.state & "|" & $a.growing & "|" & a.name & "|" & a.next.join(",") & "|" & names.join(",") &
    "|" & $a.some & "|" & $a.littleOn & "|" & a.hint & "|" & $a.loaded & "|" & $a.lost

func label(e: Happening): string =
  case e
  of evBatch: "press ❄ a batch of snow"
  of evSnow: "press ❄ let it snow"
  of evBehind: "press move it to the background"
  of evFront: "press bring it to the front"
  of evStop: "press stop"
  of evGrown: "a crystal is done"

func fresh(homepage: bool): App =
  App(state: stNone, name: "narry", hint: invite, homepage: homepage, loaded: not homepage)

func moves(a: App): seq[Move[App]] =
  if not a.loaded:
    # the page is plain HTML: the form submits, the page reloads, the text is gone
    var b = fresh(true)
    b.lost = true
    result.add Move[App](label: "type “ana”, press grow (script not here yet)", who: you, to: b)
    var c = a
    c.loaded = true
    result.add Move[App](label: "the script arrives", who: world, to: c)
    return
  if not a.snowing:
    for t in texts:
      var b = a
      b.start(t)
      result.add Move[App](label: "type “" & t & "”, press grow", who: you, to: b)
  if a.growing:
    var b = a
    b.finish()
    result.add Move[App](label: "the big crystal is done", who: world, to: b)
  elif a.littleOn:
    var b = a
    b.littleOn = false
    result.add Move[App](label: "a small crystal falls", who: world, to: b)
  elif a.some:
    var b = a
    b.littleOn = true
    result.add Move[App](label: "a small crystal starts", who: world, to: b)
    b.some = false
    result.add Move[App](label: "the last small one of the batch starts", who: world, to: b)
  elif a.snowing:
    var b = a
    b.littleOn = true
    result.add Move[App](label: "a small crystal starts", who: world, to: b)
  for e in [evBatch, evSnow, evBehind, evFront, evStop]:
    if a.shown(e):
      var b = a
      b.happens(e)
      result.add Move[App](label: label(e), who: you, to: b)

func asksForField(h: string): bool =
  h == already or h.endsWith(" grows next.") or h in [invite, "Two more, with other texts.", "One more."]

func show(a: App): seq[(string, string)] =
  var buttons: seq[string]
  for e in [evBatch, evSnow, evBehind, evFront, evStop]:
    if a.shown(e): buttons.add $e
  result = @[("phase", $a.state)]
  if a.homepage: result.add ("script", (if a.loaded: "running" else: "not here yet"))
  result.add @[
    ("text field", (if a.snowing: "hidden" else: "shown")),
    ("buttons", (if buttons.len == 0: "none" else: buttons.join(", "))),
    ("big crystal", "“" & a.name & "”" & (if a.growing: " is growing" else: ", done")),
    ("next in line", (if a.next.len == 0: "nobody" else: a.next.join(", "))),
    ("the row", (if a.names.len == 0: "empty" else: a.names.join(", "))),
    ("small ones", (if a.littleOn: "one growing" elif a.some: "some to come" else: "none to come")),
    ("the hint", (if a.hint.len == 0: "(nothing)" else: a.hint))]
  if a.lost: result.add ("lost", "a press, to a reload")

func rules(homepage: bool): seq[Rule[App]] =
  result = @[
    Rule[App](name: "The screen and the table agree", kind: always,
      said: "A button is on screen exactly when the table of states.nim allows its press.",
      test: func (a: App): bool =
        for e in [evBatch, evSnow, evBehind, evFront, evStop]:
          if a.shown(e) != a.state.can(e): return false
        true),
    Rule[App](name: "The phase counts the crystals", kind: always,
      said: "No crystal, one, two, three or more: the phase says how many texts are in the row.",
      test: func (a: App): bool =
        case a.state
        of stNone, stOne, stTwo: a.names.len == ord(a.state)
        of stThree, stReady: a.names.len >= 3
        else: true),
    Rule[App](name: "The hint only asks for what you can do", kind: always,
      said: "A hint that asks you to type is shown only while the text field is.",
      test: func (a: App): bool = not a.hint.asksForField or not a.snowing),
    Rule[App](name: "The hint tells the truth", kind: always,
      said: "“Twelve more are on their way” is shown only while small crystals are still to come.",
      test: func (a: App): bool = a.hint != hintFor(stReady) or a.some or a.littleOn),
    Rule[App](name: "While it snows, new snow is on its way", kind: always,
      said: "In It snows, no big crystal holds the small ones back.",
      test: func (a: App): bool = not a.snowing or not a.growing),
    Rule[App](name: "Snow and home are always reachable", kind: canStill,
      said: "From every state, It snows can be reached (and stop leads home from there).",
      test: func (a: App): bool = a.state == stSnow)]
  if homepage:
    result.add Rule[App](name: "No press is lost", kind: always,
      said: "Pressing grow grows a crystal or says why not; it never reloads the page.",
      test: func (a: App): bool = not a.lost)

func views(): seq[View[App]] = @[
  View[App](name: "the phase (states.nim)", see: func (a: App): string =
    (if a.homepage and not a.loaded: "Script not here yet" else: $a.state)),
  View[App](name: "the big crystal", see: func (a: App): string =
    (if a.growing: "Growing" & (if a.next.len > 0: ", " & $a.next.len & " in line" else: "") else: "Idle")),
  View[App](name: "the small crystals", see: func (a: App): string =
    (if a.littleOn: "One growing" elif a.some: "Some to come" else: "None to come")),
  View[App](name: "the hint", see: func (a: App): string =
    (if a.hint == already: "“Try another text”"
     elif a.hint.endsWith(" grows next."): "“… grows next”"
     elif a.hint.len == 0: "No hint"
     else: "The phase's hint"))]

func snowflake*(homepage = false): Machine[App] =
  Machine[App](name: (if homepage: "snowflake app, home page" else: "snowflake app, post"),
    start: fresh(homepage), key: key, moves: moves, rules: rules(homepage), views: views(), show: show)
