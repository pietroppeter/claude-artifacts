## `nim js` 2.4.4 prints "asked" three times, `nim c` once: the value a `case` looks at is asked again for each branch.
var n = 0
proc next(): int = (inc n; echo "asked ", n; 2)
proc f(): string =
  case next()
  of 0: result = "a"
  of 1: result = "b"
  of 2:
    let s = "c"
    result = s
  else: result = "d"
echo f()
