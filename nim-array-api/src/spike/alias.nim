import std / syncio
type Dense = object
  data: seq[float64]
proc `+=`(a: var Dense; b: Dense) =
  for i in 0 ..< a.data.len: a.data[i] = a.data[i] + b.data[i]
var x = Dense(data: @[1.0, 2.0])
x += x          # the same location as `var` and as a plain parameter
echo x.data[1]
