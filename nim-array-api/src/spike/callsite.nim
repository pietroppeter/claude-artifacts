include arrayapi
type Plain = object   # has size and at, but no put or emptyLike
  data: seq[float64]
proc shape(a: Plain): seq[int] = @[a.data.len]
proc size(a: Plain): int = a.data.len
proc at(a: Plain; i: int): float64 = a.data[i]
echo sum(Plain(data: @[1.0, 2.0]))
