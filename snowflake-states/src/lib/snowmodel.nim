## The snowflake app of narry's post "narry 0.1" (docs/devlog/data/narry_0_1/app.nim, at narry
## 87bb22c), with the drawing taken away and everything that decides what happens next kept:
## the phase of states.nim, and the other fields of `Figure` that change what a press does.
## Each proc below is the proc of app.nim with the same name, line for line, minus the DOM.
##
## Two things are made small so that every state can be visited:
## - the reader can type four texts (and "narry"), not any text;
## - the small crystals still to grow (`waiting`, up to 12 per batch) count as none or some.
import std/[strutils, algorithm]
import states, bivio

const
  texts* = ["ana", "bo", "cy", "di", "narry"]
  invite* = "Grow at least three, and compare them."
  already* = "You have that one already. Try another text."

var alphabet* = @texts   ## the texts the reader may type; fewer texts, fewer states

type
  Waiting* = enum wNone = "none", wSome = "some"
  App* = object
    state*: State          ## the phase: the table of states.nim
    growing*: bool         ## a big crystal is growing in the drawing
    name*: string          ## the text of the crystal in the drawing
    next*: seq[string]     ## texts sent while a crystal was growing, in order
    names*: seq[string]    ## the texts grown since the start (the row of crystals)
    waiting*: Waiting      ## small crystals of a batch still to grow
    littleOn*: bool        ## a small crystal is growing out of sight
    hint*: string          ## the line under the row

func initApp*(): App = App(state: stNone, name: "narry", hint: invite)

func snowing*(a: App): bool = a.state in {stSnow, stBehind}
func formShown*(a: App): bool = not a.snowing

func shown*(a: App; button: Happening): bool =
  ## Which buttons `update` leaves visible (app.nim, `update`).
  case button
  of evBatch: a.state in {stThree, stReady}
  of evSnow: a.state == stReady
  of evStop: a.snowing
  of evBehind: a.state == stSnow
  of evFront: a.state == stBehind
  of evGrown: false        # no button: it happens when a crystal is done

func hintFor*(s: State): string =
  case s
  of stNone: invite
  of stOne: "Two more, with other texts."
  of stTwo: "One more."
  of stThree: "No two alike. Now you can make a batch of snow."
  of stReady: "Twelve more are on their way, one by one. You can let it snow."
  of stSnow, stBehind: ""

proc update(a: var App) = a.hint = hintFor(a.state)

proc happens*(a: var App; event: Happening) =
  if not a.state.can(event): return
  a.state = a.state.after(event)
  case event
  of evBatch: a.waiting = wSome
  of evStop:
    a.names.setLen 0
    a.waiting = wNone
    a.next.setLen 0
    a.littleOn = false
    a.growing = false
    a.name = "narry"
  else: discard
  a.update()

proc start*(a: var App; text: string) =
  if a.growing:
    if text != a.name and text notin a.next:
      a.next.add text
      a.hint = text & " grows next."
    return
  a.name = text
  a.growing = true

proc finish*(a: var App) =
  ## `tick` when the big crystal is done, with `finished` inside it.
  a.growing = false
  if a.name in a.names:
    a.hint = already
  else:
    a.names.add a.name
    a.happens evGrown
  if a.next.len > 0:
    let text = a.next[0]
    a.next.delete(0)
    a.start(text)

func key*(a: App): string =
  var names = a.names
  names.sort()
  $a.state & "|" & $a.growing & "|" & a.name & "|" & a.next.join(",") & "|" & names.join(",") &
    "|" & $a.waiting & "|" & $a.littleOn & "|" & a.hint

func label*(e: Happening): string =
  case e
  of evBatch: "press ❄ a batch of snow"
  of evSnow: "press ❄ let it snow"
  of evBehind: "press move it to the background"
  of evFront: "press bring it to the front"
  of evStop: "press stop"
  of evGrown: "a crystal is done"

const
  doneLabel* = "the big crystal is done"
  littleStart* = "a small crystal starts"
  littleLast* = "the last small one of the batch starts"
  littleFall* = "a small crystal falls"

func typeLabel*(t: string): string = "type “" & t & "”, press grow"

proc moves*(a: App): seq[Move[App]] =
  ## Everything that can happen next: what the reader can press, and what the timers do.
  if a.formShown:
    for t in alphabet:
      var b = a
      b.start(t)
      result.add (typeLabel(t), b)
  if a.growing:
    var b = a
    b.finish()
    result.add (doneLabel, b)
  else:                         # `growLittle` runs only when no big crystal grows
    if a.littleOn:
      var b = a
      b.littleOn = false
      result.add (littleFall, b)
    elif a.waiting == wSome:
      var b = a
      b.littleOn = true
      result.add (littleStart, b)
      b.waiting = wNone
      result.add (littleLast, b)
    elif a.snowing:
      var b = a
      b.littleOn = true
      result.add (littleStart, b)
  for e in [evBatch, evSnow, evBehind, evFront, evStop]:
    if a.shown(e):
      var b = a
      b.happens(e)
      result.add (label(e), b)

proc space*(): Space[App] = explore(initApp(), key, moves)
