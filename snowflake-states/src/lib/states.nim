## What the snowflake to press can be doing, and what moves it from one to the next. app.nim asks `after`,
## and the post draws its diagram from the same table.
type
  State* = enum
    stNone = "No crystal yet"
    stOne = "One crystal"
    stTwo = "Two crystals"
    stThree = "Three or more"
    stReady = "Ready to snow"
    stSnow = "It snows"
    stBehind = "It snows behind the text"
  Happening* = enum
    evGrown = "a new crystal"
    evBatch = "a batch of snow"
    evSnow = "let it snow"
    evBehind = "move it to the background"
    evFront = "bring it to the front"
    evStop = "stop"

const moves*: seq[(State, Happening, State)] = @[
  (stNone, evGrown, stOne),
  (stOne, evGrown, stTwo),
  (stTwo, evGrown, stThree),
  (stThree, evGrown, stThree),
  (stThree, evBatch, stReady),
  (stReady, evGrown, stReady),
  (stReady, evBatch, stReady),
  (stReady, evSnow, stSnow),
  (stSnow, evBehind, stBehind),
  (stBehind, evFront, stSnow),
  (stSnow, evStop, stNone),
  (stBehind, evStop, stNone)]

func can*(state: State; event: Happening): bool =
  ## Whether the table has a way out of a state for what happens.
  for (at, what, next) in moves:
    if at == state and what == event: return true

func after*(state: State; event: Happening): State =
  ## The next state. What the table does not name changes nothing.
  result = state
  for (at, what, next) in moves:
    if at == state and what == event: return next

func diagram*(): string =
  ## The table as Mermaid text.
  result = "stateDiagram-v2\n  direction TB\n"
  for s in State: result.add "  state \"" & $s & "\" as s" & $ord(s) & "\n"
  result.add "  [*] --> s0\n"
  for (at, what, next) in moves: result.add "  s" & $ord(at) & " --> s" & $ord(next) & ": " & $what & "\n"
