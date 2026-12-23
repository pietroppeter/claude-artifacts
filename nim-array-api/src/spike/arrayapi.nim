## A tiny array API that compiles with Nim 2 and with Nimony: concepts for the element
## type and for the array, generic functions over them, two backends.
import std / syncio

when defined(nimony):
  type HasDefault* = system.HasDefault
else:
  type HasDefault* = concept   # Nimony's system concept, spelled out for Nim 2
    proc default(_: typedesc[Self]): Self

type
  Number* = concept
    proc default(_: typedesc[Self]): Self   # zero is a capability too
    proc `+`(a, b: Self): Self
    proc `*`(a, b: Self): Self
    proc `<`(a, b: Self): bool

  NdArray*[T] = concept
    proc shape(a: Self): seq[int]
    proc size(a: Self): int
    proc at(a: Self; i: int): T              # flat index, C order
    proc put(a: var Self; i: int; v: T)
    proc emptyLike(a: Self): Self

proc sum*[T: Number; A: NdArray[T]](a: A): T =
  result = default(T)
  for i in 0 ..< a.size: result = result + a.at(i)

proc dot*[T: Number; A: NdArray[T]](a, b: A): T =
  result = default(T)
  for i in 0 ..< a.size: result = result + a.at(i) * b.at(i)

proc relu*[T: Number; A: NdArray[T]](a: A): A =
  result = a.emptyLike
  let zero = default(T)
  for i in 0 ..< a.size:
    let x = a.at(i)
    result.put(i, if zero < x: x else: zero)

# Backend 1: a dense array that owns its data
type Dense*[T] = object
  shp: seq[int]
  data: seq[T]

proc dense*[T](shp: seq[int]; data: seq[T]): Dense[T] = Dense[T](shp: shp, data: data)
proc shape*[T](a: Dense[T]): seq[int] = a.shp
proc size*[T](a: Dense[T]): int = a.data.len
proc at*[T](a: Dense[T]; i: int): T = a.data[i]
proc put*[T](a: var Dense[T]; i: int; v: T) = a.data[i] = v
proc emptyLike*[T: HasDefault](a: Dense[T]): Dense[T] =
  result = Dense[T](shp: a.shp, data: newSeq[T](a.data.len))

# Backend 2: a strided view on a float64 buffer (every other element)
type Strided* = object
  buf: seq[float64]
  start, step, n: int

proc shape*(a: Strided): seq[int] = @[a.n]
proc size*(a: Strided): int = a.n
proc at*(a: Strided; i: int): float64 = a.buf[a.start + i*a.step]
proc put*(a: var Strided; i: int; v: float64) = a.buf[a.start + i*a.step] = v
proc emptyLike*(a: Strided): Strided =
  result = Strided(buf: newSeq[float64](a.n), start: 0, step: 1, n: a.n)

let m = dense(@[2, 3], @[1.0, -2.0, 3.0, -4.0, 5.0, -6.0])
echo "sum(m) = ", sum(m)
echo "dot(m, m) = ", dot(m, m)
echo "relu(m).sum = ", sum(relu(m))
let k = dense(@[4], @[1, 2, 3, 4])           # int elements: same generic code
echo "sum(k) = ", sum(k)
let s = Strided(buf: @[1.0, 10.0, 2.0, 20.0, 3.0, 30.0], start: 0, step: 2, n: 3)
echo "sum(every other) = ", sum(s)
