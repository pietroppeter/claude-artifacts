## The pot: Synthesis's water example, run the way the machine Synthesis writes runs it. Synthesis
## itself needs C's goto (on the JS backend it compiles but does not jump), so here the same
## description is read by a small interpreter with the same rules: the interrupt first, then the
## events of the state in the order they were declared, then the steady (default) behaviour.
import std/[dom, strutils, strformat, sugar]
import canvas
import ../lib/potmoves

type
  Phase = enum Solid = "ice", Liquid = "water", Gas = "steam", Plasma = "plasma", Exit = "exit"
  Ev = enum Over100 = "100 < t", Between0and100 = "0 < t < 100", Below0 = "t < 0"

const
  rules: array[Phase, seq[(Ev, Phase)]] = [
    @[(Between0and100, Liquid), (Over100, Gas)],     # Solid, as declared in the example
    @[(Over100, Gas), (Below0, Solid)],              # Liquid
    @[(Below0, Solid), (Between0and100, Liquid)],    # Gas
    @[], @[]]
  icon: array[Phase, string] = ["🧊", "💧", "☁️", "⚡", "☕"]
  verb = [("ice", "water", "melts"), ("ice", "steam", "sublimates"), ("water", "steam", "vaporizes"),
          ("water", "ice", "freezes"), ("steam", "ice", "deposits"), ("steam", "water", "condenses")]

func holds(e: Ev; t: float): bool =
  case e
  of Over100: 100 < t
  of Between0and100: 0 < t and t < 100
  of Below0: t < 0

var
  tape: seq[float] = @[50.0, 130.0, -20.0]
  at = Liquid
  timer = -1
  running = false

const ids: array[Phase, string] = ["Solid", "Liquid", "Gas", "Plasma", "Exit"]

proc light(p: Phase; came = Exit) =
  ## Light the state `p` in nimaki's drawing, and the edge from `came` to it if one is given.
  let pot = el("pot")
  for e in pot.querySelectorAll(".pele-node, .pele-edge, .pele-edge-label"): e.classList.remove("on")
  for e in pot.querySelectorAll(cstring("[data-id=\"" & ids[p] & "\"]")): e.classList.add("on")
  if came != Exit:
    for i, (a, b, _) in waterMoves:
      if a == ids[came] and b == ids[p]:
        for e in pot.querySelectorAll(cstring("[data-id=\"edge" & $(i + 1) & "\"]")): e.classList.add("on")
  el("wt-now").textContent = cstring(icon[p] & " " & $p)

func deg(t: float): string = (if t == float(int(t)): $int(t) else: $t) & "°"

proc showTape(upTo: int) =
  let box = el("wt-tape")
  box.innerHTML = ""
  for i, t in tape:
    let c = tag("span", "wt-t" & (if i < upTo: " used" elif i == upTo and running: " next" else: ""), deg(t))
    box.appendChild c
  if tape.len == 0: box.appendChild tag("span", "wt-empty", "the tape is empty")

proc say(line: string; cls = "") =
  let li = tag("li", cls)
  li.innerHTML = cstring(line)
  let log = el("wt-log")
  log.appendChild li
  log.scrollTop = 1_000_000

proc run() =
  if timer >= 0: clearTimeoutId(timer)
  running = true
  at = Liquid
  el("wt-log").innerHTML = ""
  say("<b>prologue</b> · the machine starts in its initial state, 💧 water")
  light(at)
  var i = 0
  proc step() =
    showTape(i)
    if i >= tape.len:
      say("<b>interrupt</b> OutOfWater: <code>tempFeed.len == 0</code> → exit. “Running out of steam…”", "exit")
      light(Exit)
      running = false
      showTape(i)
      timer = -1
      return
    let t = tape[i]
    inc i
    var checked: seq[string]
    var moved = false
    for (e, to) in rules[at]:
      let yes = e.holds(t)
      checked.add &"<code>{e}</code>? " & (if yes: "<b class=\"yes\">yes</b>" else: "no")
      if yes:
        var v = "becomes"
        for (a, b, w) in verb:
          if a == $at and b == $to: v = w
        say(&"<b>{deg(t)}</b> in {icon[at]} {at} · " & checked.join(" · ") & &" → {icon[to]} {at} {v} into {to}", "move")
        light(to, at)
        at = to
        moved = true
        break
    if not moved:
      say(&"<b>{deg(t)}</b> in {icon[at]} {at} · " & checked.join(" · ") & " → <i>steady</i>: still " & $at &
        (if t == 100 or t == 0: " (the events are strict: exactly " & $int(t) & "° matches none)" else: ""), "steady")
      light(at, at)
    timer = setTimeoutMs(step, 1100)
  timer = setTimeoutMs(step, 700)

showTape(0)
light(at)
for b in document.querySelectorAll("[data-wt]"):
  let what = $b.getAttribute("data-wt")
  capture what: b.addEventListener("click", proc (ev: Event) =
    case what
    of "run": run()
    of "clear":
      if timer >= 0: clearTimeoutId(timer)
      running = false
      tape.setLen 0
      el("wt-log").innerHTML = ""
      at = Liquid
      light(at)
      showTape(0)
    else:
      if tape.len < 12:
        tape.add parseFloat(what)
        if not running: showTape(0))
