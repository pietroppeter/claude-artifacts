## Convergence test: 3 replicas edit concurrently, ops are delivered in a
## random order (even out of causal order); all replicas must end equal.
import std/[random, sequtils]
import ../src/crdt

randomize(42)
const letters = ["a","b","c","é","\n","🙂"]
var fails = 0
for trial in 1 .. 300:
  var docs = @[initDoc("ann"), initDoc("bob"), initDoc("cy")]
  var inbox: array[3, seq[Op]]
  for step in 1 .. 40:
    let who = rand(2)
    var ops: seq[Op]
    let n = docs[who].text.runes.len
    if n > 0 and rand(2) == 0:
      let p = rand(n-1)
      ops = docs[who].localDelete(p, min(rand(1..3), n-p))
    else:
      ops = docs[who].localInsert(rand(n), @[sample(letters), sample(letters)])
    for other in 0..2:
      if other != who: inbox[other].add ops
    # sometimes deliver a random part of someone's inbox, shuffled
    let r = rand(2)
    if inbox[r].len > 0 and rand(3) == 0:
      shuffle(inbox[r])
      let k = rand(inbox[r].len)
      for op in inbox[r][0 ..< k]: docs[r].apply(op)
      inbox[r] = inbox[r][k .. ^1]
  for r in 0..2:
    shuffle(inbox[r])
    for op in inbox[r]: docs[r].apply(op)
  # a late joiner loads a snapshot (via JSON) of replica 0
  var late = initDoc("dee")
  for op in docs[0].snapshot: late.apply(op.toJson.toOp)
  if not (docs[0].text == docs[1].text and docs[1].text == docs[2].text and
          late.text == docs[0].text):
    inc fails
    echo "trial ", trial, " diverged: ", docs.mapIt(it.text)
echo "300 random trials, ", fails, " diverged"

# diff from a textarea value
var d = initDoc("ann")
discard d.diff("hello world")
discard d.diff("hello, brave world")
var e = initDoc("bob")
for op in d.snapshot: e.apply(op)
doAssert e.text == "hello, brave world"
echo "diff + snapshot ok"
doAssert fails == 0
