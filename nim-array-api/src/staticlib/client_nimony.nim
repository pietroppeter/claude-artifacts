## The same calls from Nimony: Arraymancer does not compile with Nimony, its static library links.
import std / syncio
{.passL: "libamk.a -lm".}
proc am_matmul(a, b, c: ptr UncheckedArray[float64]; m, k, n: int) {.importc, cdecl.}
proc am_sum(a: ptr UncheckedArray[float64]; n: int): float64 {.importc, cdecl.}
proc am_svd_values(a, s: ptr UncheckedArray[float64]; m, n: int) {.importc, cdecl.}
proc amNimMain() {.importc, cdecl.}

proc P(s: var seq[float64]): ptr UncheckedArray[float64] = cast[ptr UncheckedArray[float64]](addr s[0])
amNimMain()
var a = @[1.0, 2.0, 3.0, 4.0]
var b = @[0.5, 0.0, 0.0, 2.0]
var c = @[0.0, 0.0, 0.0, 0.0]
am_matmul(P a, P b, P c, 2, 2, 2)
echo c[0], " ", c[1], " ", c[2], " ", c[3]
echo am_sum(P a, 4)
var s = @[0.0, 0.0]
am_svd_values(P a, P s, 2, 2)
echo s[0], " ", s[1]
