import std/syncio

type
  Shape = enum round, square
  Pie = object
    case shape: Shape
    of round: diameter: int
    of square: label: string

when true:
  var p = Pie(shape: round, diameter: 1818845556)
  p.shape = square
  echo "label=[", p.label, "]"


