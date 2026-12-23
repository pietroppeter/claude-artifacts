## The first version of loopMax, as I wrote it: T had no `<`.
import std / syncio

type Indexed*[T] = concept
  proc size(a: Self): int
  proc at(a: Self; i: int): T

proc loopMax*[T; A: Indexed[T]](a: A): T =
  result = a.at(0)
  for i in 1 ..< a.size:
    if result < a.at(i): result = a.at(i)   # `<` on T: no concept promises it

proc size(a: seq[float64]): int = a.len
proc at(a: seq[float64]; i: int): float64 = a[i]
echo loopMax(@[1.0, 3.0, 2.0])
