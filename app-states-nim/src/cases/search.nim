## Case 2, a classic of UI bugs: search as you type. Each letter sends a request; replies come
## back in any order. The first version shows whatever reply arrives; the second keeps only the
## reply for what is in the box now. The box holds a prefix of "nim", and at most three requests
## are in the air (a small scope: enough for any two of them to cross).
import std/strutils
import ../lib/bivio

type Search* = object
  box*: string           ## what is typed
  flight*: seq[string]   ## requests sent and not yet answered, oldest first
  shown*: string         ## whose results the list shows; "" = an empty list
  latest*: bool          ## the version that keeps only the latest reply

const word = "nim"

func key(s: Search): string = s.box & "|" & s.flight.join(",") & "|" & s.shown

func sent(s: Search; box: string): Search =
  result = s
  result.box = box
  if box.len == 0: result.shown = ""        # an empty box clears the list, asks nothing
  else: result.flight.add box

func moves(s: Search): seq[Move[Search]] =
  if s.flight.len < 3:
    if s.box.len < word.len:
      result.add Move[Search](label: "type “" & word[s.box.len] & "”", who: you, to: s.sent(word[0 .. s.box.len]))
    if s.box.len > 0:
      result.add Move[Search](label: "delete a letter", who: you, to: s.sent(s.box[0 ..< s.box.high]))
  var seen: seq[string]
  for i, q in s.flight:
    if q in seen: continue          # two requests for the same text answer the same
    seen.add q
    var t = s
    t.flight.delete(i)
    if not s.latest or q == s.box: t.shown = q
    result.add Move[Search](label: "the reply for “" & q & "” arrives", who: world, to: t)

func matches(s: Search): bool = s.shown == s.box

func show(s: Search): seq[(string, string)] =
  @[("the box", (if s.box.len == 0: "(empty)" else: "“" & s.box & "”")),
    ("in the air", (if s.flight.len == 0: "nothing" else: s.flight.join(", "))),
    ("spinner", (if s.flight.len > 0: "spinning" else: "off")),
    ("the list shows", (if s.shown.len == 0: "nothing" else: "results for “" & s.shown & "”"))]

func rules(): seq[Rule[Search]] = @[
  Rule[Search](name: "When the spinner stops, the list matches the box", kind: always,
    said: "With nothing in the air, the list shows the results of what is typed.",
    test: func (s: Search): bool = s.flight.len > 0 or s.matches),
  Rule[Search](name: "It always catches up", kind: canStill,
    said: "From every state, a calm one where the list matches the box can be reached.",
    test: func (s: Search): bool = s.flight.len == 0 and s.matches)]

func views(): seq[View[Search]] = @[
  View[Search](name: "what you see", see: func (s: Search): string =
    if s.flight.len > 0: (if s.matches: "Loading, list fresh" else: "Loading, list old")
    elif s.matches: "Calm, list matches"
    else: "Calm, list WRONG"),
  View[Search](name: "requests in the air", see: func (s: Search): string = $s.flight.len & " in the air")]

func search*(latest = false): Machine[Search] =
  Machine[Search](name: (if latest: "search that keeps the latest reply" else: "search, first try"),
    start: Search(latest: latest), key: key, moves: moves, rules: rules(), views: views(), show: show)
