## The same four operations, linking the prebuilt static library: no Arraymancer source.
proc am_matmul(a, b, c: ptr UncheckedArray[float64]; m, k, n: int) {.importc, cdecl.}
proc am_exp(a, c: ptr UncheckedArray[float64]; n: int) {.importc, cdecl.}
proc am_sum(a: ptr UncheckedArray[float64]; n: int): float64 {.importc, cdecl.}
proc am_svd_values(a, s: ptr UncheckedArray[float64]; m, n: int) {.importc, cdecl.}
proc amNimMain() {.importc, cdecl.}

template P(s: seq[float64]): ptr UncheckedArray[float64] = cast[ptr UncheckedArray[float64]](s[0].addr)
amNimMain()   # the library's own Nim runtime starts once
var a = @[1.0, 2.0, 3.0, 4.0]
var b = @[0.5, 0.0, 0.0, 2.0]
var c = newSeq[float64](4)
am_matmul(P a, P b, P c, 2, 2, 2); echo c
var e = @[0.0, 1.0]
var ex = newSeq[float64](2)
am_exp(P e, P ex, 2); echo ex
echo am_sum(P a, 4)
var s = newSeq[float64](2)
am_svd_values(P a, P s, 2, 2); echo s
