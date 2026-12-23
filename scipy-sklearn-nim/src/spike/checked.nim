import std / syncio

type
  NdArray*[T] = concept
    proc size(a: Self): int
    proc at(a: Self; i: int): T

proc mean*[T; A: NdArray[T]](a: A): T =
  for i in 0 ..< a.size: result = result + a.at(i)   # `+` on T is not in any concept
  result = result / T(a.size)

echo "never instantiated"
