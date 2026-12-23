## Arraymancer's float64 kernels behind a C ABI, built once as a static library.
## nim c --app:staticlib --noMain --nimMainPrefix:am -d:release -o:libamkernels.a amkernels.nim
import arraymancer

type F = ptr UncheckedArray[float64]

proc am_matmul(a, b, c: F; m, k, n: int) {.exportc, cdecl.} =
  ## c[m×n] = a[m×k] * b[k×n], row major, through BLAS
  let ta = fromBuffer[float64](a, m, k)
  let tb = fromBuffer[float64](b, k, n)
  var tc = fromBuffer[float64](c, m, n)
  tc[_, _] = ta * tb

proc am_exp(a, c: F; n: int) {.exportc, cdecl.} =
  let ta = fromBuffer[float64](a, n)
  var tc = fromBuffer[float64](c, n)
  tc[_] = exp(ta)

proc am_sum(a: F; n: int): float64 {.exportc, cdecl.} =
  fromBuffer[float64](a, n).sum

proc am_svd_values(a, s: F; m, n: int) {.exportc, cdecl.} =
  ## singular values of a[m×n] into s[min(m, n)], through LAPACK
  let (_, sv, _) = svd(fromBuffer[float64](a, m, n).clone)
  for i in 0 ..< sv.size: s[i] = sv[i]
