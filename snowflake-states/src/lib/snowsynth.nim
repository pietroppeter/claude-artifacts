## The table of states.nim, handed to Synthesis: a macro reads `moves` at compile time and writes
## one `behavior` per row, so the table stays the one place where the moves are written.
## The machine it synthesizes replays a tape of what happened, and logs where it went.
import std/[macros, enumutils]
import synthesis
import states

type Signal* = enum
  ## Synthesis wants its own enum of events, tested as booleans: one per Happening, same order,
  ## and one for the end of the tape.
  Grown, Batch, Snow, Behind, Front, Stop, TapeEnds

declareAutomaton(snowMachine, State, Signal)

setPrologue(snowMachine):
  var now: Happening          # what happens next, popped from the tape on each state's entry

setInitialState(snowMachine, stNone)
setTerminalState(snowMachine, Exit)

onEntry(snowMachine, [stNone, stOne, stTwo, stThree, stReady, stSnow, stBehind]):
  if tape.len > 0: now = tape.pop()

behavior(snowMachine):
  ini: [stNone, stOne, stTwo, stThree, stReady, stSnow, stBehind]
  fin: Exit
  interrupt: TapeEnds
  transition: trail.add "the tape ends"

implEvent(snowMachine, TapeEnds): tape.len == 0

macro eventsAndRows(): untyped =
  ## implEvent for each Signal, and a behavior for each row of `moves`.
  result = newStmtList()
  for h in Happening:
    let sig = ident($Signal(ord(h)))
    let hid = ident(symbolName(h))
    result.add quote do:
      implEvent(snowMachine, `sig`): now == `hid`
  for (at, what, next) in moves:
    let (a, b, sig) = (ident(symbolName(at)), ident(symbolName(next)), ident($Signal(ord(what))))
    let line = $at & " —" & $what & "→ " & $next
    result.add quote do:
      behavior(snowMachine):
        ini: `a`
        fin: `b`
        event: `sig`
        transition: trail.add `line`

eventsAndRows()

behavior(snowMachine):
  steady: [stNone, stOne, stTwo, stThree, stReady, stSnow, stBehind]
  transition: trail.add "(" & $now & ": the table has no row, nothing changes)"

synthesize(snowMachine):
  proc replay*(tape: var seq[Happening]; trail: var seq[string])

const snowDot* = toGraphviz(snowMachine)   ## Synthesis draws its machine as Graphviz text
