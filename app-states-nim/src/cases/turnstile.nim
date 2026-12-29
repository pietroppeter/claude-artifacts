## Case 1, the hello world of state machines: a coin-operated turnstile. Locked until you pay,
## a push lets you through and locks it again. Two versions: the classic one, and one that keeps
## your credit. Coins and passes are counted (up to three coins: a small scope).
import ../lib/bivio

type Turnstile* = object
  locked*: bool
  paid*, passed*: int
  credit*: bool         ## the version that remembers extra coins

const most = 3

func key(t: Turnstile): string = $t.locked & "|" & $t.paid & "|" & $t.passed

func moves(t: Turnstile): seq[Move[Turnstile]] =
  if t.paid < most:
    var u = t
    inc u.paid
    u.locked = false
    result.add Move[Turnstile](label: "insert a coin", who: you, to: u)
  if not t.locked:
    var u = t
    inc u.passed
    u.locked = not t.credit or u.paid == u.passed     # the classic one locks at once
    result.add Move[Turnstile](label: "push the arm", who: you, to: u)

func show(t: Turnstile): seq[(string, string)] =
  @[("the arm", (if t.locked: "locked" else: "unlocked")), ("coins paid", $t.paid), ("people through", $t.passed)]

func rules(): seq[Rule[Turnstile]] = @[
  Rule[Turnstile](name: "Nobody passes without paying", kind: always,
    said: "People through never outnumber coins paid.",
    test: func (t: Turnstile): bool = t.passed <= t.paid),
  Rule[Turnstile](name: "Every coin buys a pass", kind: canStill,
    said: "Whatever happened, everyone who paid can still get through.",
    test: func (t: Turnstile): bool = t.passed == t.paid),
  Rule[Turnstile](name: "It always locks again", kind: canStill,
    said: "From every state, the arm can be locked again.",
    test: func (t: Turnstile): bool = t.locked)]

func views(): seq[View[Turnstile]] = @[
  View[Turnstile](name: "the arm", see: func (t: Turnstile): string = (if t.locked: "Locked" else: "Unlocked")),
  View[Turnstile](name: "coins not yet used", see: func (t: Turnstile): string = $(t.paid - t.passed) & " unused")]

func turnstile*(credit = false): Machine[Turnstile] =
  Machine[Turnstile](name: (if credit: "turnstile that keeps credit" else: "turnstile"),
    start: Turnstile(locked: true, credit: credit), key: key, moves: moves, rules: rules(),
    views: views(), show: show)
