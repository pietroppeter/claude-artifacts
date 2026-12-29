## The page's diagrams, as Mermaid text drawn by nimaki (github.com/pietroppeter/nimaki) when the
## page is built: the pot of Synthesis's water example (app/water.nim lights it up), the table of
## states.nim (its own `diagram()`), and the app as three regions. Colours come from the page's
## CSS through nimaki's --pele-* variables (style.nim).
import nimaki
import states, potmoves

proc waterSvg*(): string =
  var t = "stateDiagram-v2\n  state \"ice\" as Solid\n  state \"water\" as Liquid\n" &
    "  state \"steam\" as Gas\n  state \"plasma (nothing leads here)\" as Plasma\n  [*] --> Liquid\n"
  for (a, b, test) in waterMoves: t.add "  " & a & " --> " & b & ": " & test & "\n"
  render(t).svg

proc tableSvg*(): string =
  ## states.nim draws its own table as Mermaid text: the same text, drawn here.
  render(diagram()).svg

const regions* = [
  ("A · the phase (states.nim)", """
stateDiagram-v2
  [*] --> none
  none --> one: crystal
  one --> two: crystal
  two --> three: crystal
  three --> ready: batch
  ready --> snows: let it snow
  snows --> behind: behind
  behind --> snows: front
  snows --> none: stop
  behind --> none: stop
  state "it snows: the field is hidden" as snows
  state "three or more" as three
"""),
  ("B · the big crystal", """
stateDiagram-v2
  [*] --> idle
  idle --> growing: you type, grow
  growing --> growing: you type (waits in line)
  growing --> idle: done
  growing --> dup: done, but grown before
  dup --> idle
  state "writes “Try another text” (even while A hides the field)" as dup
"""),
  ("C · the small crystals", """
stateDiagram-v2
  [*] --> rest
  rest --> little: some to come, or it snows
  little --> rest: it falls
  state "none growing" as rest
  state "one growing" as little
  note right of little: only while B is idle
""")]

proc regionSvgs*(): seq[(string, string)] =
  for (title, text) in regions: result.add (title, render(text).svg)
