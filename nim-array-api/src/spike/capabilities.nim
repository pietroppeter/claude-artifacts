## Capabilities as concepts: what works on a lazy (traced) array and what needs an eager one.
## One source for Nim 2.4 and Nimony.
import std / syncio

type
  Elementwise*[T] = concept     # enough for maths that a tracer can record
    proc `+`(a, b: Self): Self
    proc `*`(a, b: Self): Self
    proc maximum(a: Self; b: T): Self
    proc total(a: Self): Self    # a 0-d array: lazy backends cannot hand back a number

  Ordered* = concept
    proc `<`(a, b: Self): bool

  Indexed*[T] = concept         # element access: eager backends only
    proc size(a: Self): int
    proc at(a: Self; i: int): T

proc relu*[T; A: Elementwise[T]](a: A; zero: T): A =
  mixin maximum                 # Nim 2 binds open symbols late only when told; Nimony ignores it
  maximum(a, zero)
proc sumSquares*[T; A: Elementwise[T]](a: A): A =
  mixin total
  total(a * a)

proc loopMax*[T: Ordered; A: Indexed[T]](a: A): T =
  result = a.at(0)
  for i in 1 ..< a.size:
    if result < a.at(i): result = a.at(i)

# Eager backend: owns float64 data, satisfies both concepts
type Dense* = object
  data: seq[float64]

proc `+`*(a, b: Dense): Dense =
  result = Dense(data: newSeq[float64](a.data.len))
  for i in 0 ..< a.data.len: result.data[i] = a.data[i] + b.data[i]
proc `*`*(a, b: Dense): Dense =
  result = Dense(data: newSeq[float64](a.data.len))
  for i in 0 ..< a.data.len: result.data[i] = a.data[i] * b.data[i]
proc maximum*(a: Dense; b: float64): Dense =
  result = Dense(data: newSeq[float64](a.data.len))
  for i in 0 ..< a.data.len: result.data[i] = (if a.data[i] < b: b else: a.data[i])
proc total*(a: Dense): Dense =
  var s = 0.0
  for x in a.data: s = s + x
  result = Dense(data: @[s])
proc size*(a: Dense): int = a.data.len
proc show*(a: Dense): string =
  result = "["
  for i in 0 ..< a.data.len:
    if i > 0: result.add ", "
    result.add $a.data[i]
  result.add "]"
proc at*(a: Dense; i: int): float64 = a.data[i]

# Lazy backend: records the computation as text, like a tracer that would emit StableHLO
type Traced* = object
  expr: string

proc `+`*(a, b: Traced): Traced = Traced(expr: "add(" & a.expr & ", " & b.expr & ")")
proc `*`*(a, b: Traced): Traced = Traced(expr: "mul(" & a.expr & ", " & b.expr & ")")
proc maximum*(a: Traced; b: float64): Traced = Traced(expr: "max(" & a.expr & ", " & $b & ")")
proc total*(a: Traced): Traced = Traced(expr: "reduce_sum(" & a.expr & ")")

let d = Dense(data: @[1.0, -2.0, 3.0])
let x = Traced(expr: "x")
echo "eager relu:      ", relu(d, 0.0).show
echo "eager sumSq:     ", sumSquares(d).show
echo "eager loopMax:   ", loopMax(d)
echo "traced relu:     ", relu(x, 0.0).expr
echo "traced sumSq:    ", sumSquares(x).expr
