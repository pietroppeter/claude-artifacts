import std/syncio

type
  Shape = enum round, square
  Pie = object
    case shape: Shape
    of round: diameter: int
    of square: label: string

proc main =
  var p = Pie(shape: square, label: "a long enough label to live on the heap")
  p.shape = round
  echo "diameter=", p.diameter
  var q = Pie(shape: round, diameter: 0)
  q.shape = square
  echo "zero label=[", q.label, "]"

main()
