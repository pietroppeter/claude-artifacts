## What should always hold in the snowflake app, written as checks over every reachable state.
## Run natively by the page build and in the browser by the explorer.
import std/strutils
import states, bivio, snowmodel

type
  Kind* = enum always = "always", stillPossible = "can still"
  Check* = object
    title*, said*: string
    kind*: Kind
    holds*: proc (a: App): bool {.noSideEffect.}   ## for `always`: true in a good state; for `stillPossible`: the goal
  Verdict* = object
    ok*: bool
    bad*: int                 ## how many states break it
    first*: int               ## the nearest state that breaks it, or -1

func asksForForm(h: string): bool =
  h == already or h.endsWith(" grows next.") or h in [invite, "Two more, with other texts.", "One more."]

let checks*: seq[Check] = @[
  Check(title: "The table knows every button", kind: always,
    said: "Every button on screen is a move the table allows.",
    holds: func (a: App): bool =
      for e in [evBatch, evSnow, evBehind, evFront, evStop]:
        if a.shown(e) and not a.state.can(e): return false
      true),
  Check(title: "Every move of the table has its button", kind: always,
    said: "If the table allows a press, its button is on screen.",
    holds: func (a: App): bool =
      for e in [evBatch, evSnow, evBehind, evFront, evStop]:
        if a.state.can(e) and not a.shown(e): return false
      true),
  Check(title: "The phase counts the crystals", kind: always,
    said: "None, one, two, three or more: the phase says how many texts are in the row.",
    holds: func (a: App): bool =
      case a.state
      of stNone, stOne, stTwo: a.names.len == ord(a.state)
      of stThree: a.names.len >= 3
      else: a.names.len >= 3 or a.state notin {stReady}),
  Check(title: "The hint only asks for what you can do", kind: always,
    said: "A hint that asks you to type a text is shown only while the text field is.",
    holds: func (a: App): bool = not a.hint.asksForForm or a.formShown),
  Check(title: "The hint tells the truth", kind: always,
    said: "“Twelve more are on their way” is shown only while small crystals are still to come.",
    holds: func (a: App): bool = a.hint != hintFor(stReady) or a.waiting == wSome or a.littleOn),
  Check(title: "While it snows, new snow is on its way", kind: always,
    said: "In It snows, a small crystal is always growing or about to.",
    holds: func (a: App): bool = not a.snowing or not a.growing),
  Check(title: "Snow is always one press away… or a few", kind: stillPossible,
    said: "From every state, It snows can still be reached.",
    holds: func (a: App): bool = a.state == stSnow),
  Check(title: "Stop always brings you home", kind: stillPossible,
    said: "From every state, the start (nothing grown, nothing growing) can still be reached.",
    holds: func (a: App): bool = a.state == stNone and not a.growing and a.names.len == 0)]

proc judge*(sp: Space[App]; c: Check): Verdict =
  result.first = -1
  case c.kind
  of always:
    for i, s in sp.states:
      if not c.holds(s):
        inc result.bad
        if result.first < 0: result.first = i
  of stillPossible:
    let reach = sp.canStill(c.holds)
    for i, r in reach:
      if not r:
        inc result.bad
        if result.first < 0: result.first = i
  result.ok = result.bad == 0
