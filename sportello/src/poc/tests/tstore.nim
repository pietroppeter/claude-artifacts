## The rules of the log, without HTTP: nim r tests/tstore.nim
import std/[os, json, tables, strutils]
import ../src/store

let f = getTempDir() / "sportello-test.jsonl"
removeFile f
var s = openStore(f, "pietroppeter,demo=ann+bob")
doAssert s.roleOf("any", "PietroPPeter") == rDecider
doAssert s.roleOf("demo", "ann") == rDecider
doAssert s.roleOf("other", "ann") == rVisitor

proc rejected(e: Event): string =
  try: (discard s.add(e); "") except RuleError as err: err.msg

let c = s.add Event(page: "demo", who: "carl", role: rVisitor, kind: kComment, text: "why Mummy?",
                    anchor: %*{"quote": "Mummy", "prefix": "with ", "suffix": "."})
doAssert c.seq == 1
doAssert "deciders" in rejected Event(page: "demo", who: "carl", role: rVisitor, kind: kDecision, refId: "auth", choice: "github")
doAssert "agents do not decide" in rejected Event(page: "demo", who: "claude", role: rAgent, kind: kDecision, refId: "auth", choice: "github")
doAssert "do not open" in rejected Event(page: "demo", who: "claude", role: rAgent, kind: kComment, text: "hi")
doAssert "bad page" in rejected Event(page: "../etc", who: "ann", role: rDecider, kind: kComment, text: "x")
let d = s.add Event(page: "demo", who: "ann", role: rDecider, kind: kDecision, refId: "auth", choice: "github")
doAssert s.openThreads.len == 2
discard s.add Event(page: "demo", who: "claude", role: rAgent, kind: kReply, refId: $c.seq, text: "small and threads")
doAssert s.openThreads.len == 1 and s.openThreads[0].seq == d.seq
doAssert s.inbox(0).len == 2          # agents' own events are not in their inbox
doAssert s.inbox(d.seq).len == 0
discard s.add Event(page: "demo", who: "bob", role: rDecider, kind: kDecision, refId: "auth", choice: "email")
doAssert s.decisions("demo")["auth"].choice == "email"   # the latest wins
# the file is the database: open it again, same events
let again = openStore(f)
doAssert again.events.len == 4 and again.events[0].anchor["quote"].getStr == "Mummy"
echo "store rules: ok (", again.events.len, " events)"
