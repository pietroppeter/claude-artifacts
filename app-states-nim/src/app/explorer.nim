## One explorer for every machine of the page: the machine is walked by bivio in the browser (the
## same code the build ran), its pictures are nimaki's drawings put in the page by the build, and
## this lights them up. Each `.bv[data-machine]` box of the page gets its own explorer.
import std/[dom, strutils, sugar]
import ../lib/bivio
import ../cases/[turnstile, search, snowflake]
import canvas

proc mount[S](root: Element; m: Machine[S]) =
  let sp = m.walk()
  let pics = collect:
    for v in m.views: sp.picture(v)
  var
    cur = 0
    view = 0
    marked = -1               ## the rule whose broken states are painted
    trail: seq[(string, int)]
    timer = -1
  let part = proc (name: string): Element = root.querySelector(cstring(".bv-" & name))

  proc paint() =
    let pic = pics[view]
    for i, box in root.querySelectorAll(".bv-pic"):
      box.style.display = (if i == view: "block" else: "none")
    let svg = root.querySelectorAll(".bv-pic")[view]
    for e in svg.querySelectorAll(".pele-node, .pele-edge, .pele-edge-label"):
      e.classList.remove("on"); e.classList.remove("bad")
    if marked >= 0:
      let broken = sp.broken(m.rules[marked])
      var badBox = newSeq[bool](pic.boxes.len)
      for i, b in broken:
        if b: badBox[pic.boxOf[i]] = true
      for k, b in badBox:
        if b:
          for e in svg.querySelectorAll(cstring("[data-id=\"b" & $k & "\"]")): e.classList.add("bad")
    for e in svg.querySelectorAll(cstring("[data-id=\"b" & $pic.boxOf[cur] & "\"]")): e.classList.add("on")
    if trail.len > 0:
      let prev = (if trail.len > 1: trail[^2][1] else: 0)
      for k, ar in pic.arrows:
        if ar.a == pic.boxOf[prev] and ar.b == pic.boxOf[cur]:
          for e in svg.querySelectorAll(cstring("[data-id=\"edge" & $(k + 1) & "\"]")): e.classList.add("on")
    for i, b in part("views").querySelectorAll("button"):
      if i == view: b.classList.add("go") else: b.classList.remove("go")

  proc render()

  proc stopPlaying() =
    if timer >= 0:
      clearTimeoutId(timer)
      timer = -1

  proc go(label: string; j: int) =
    trail.add (label, j)
    cur = j
    render()

  proc render() =
    let card = part("card")
    card.innerHTML = ""
    for (k, v) in m.show(sp.states[cur]):
      let row = tag("div", "ex-row")
      row.appendChild tag("span", "ex-k", k)
      row.appendChild tag("span", "ex-v", v)
      card.appendChild row
    let box = part("moves")
    box.innerHTML = ""
    for e in sp.edges[cur]:
      let b = tag("button", (if e.who == you: "mv you" else: "mv clock"), (if e.who == world: "⏱ " else: "") & e.label)
      capture e:
        b.addEventListener("click", proc (ev: Event) =
          stopPlaying()
          go(e.label, e.to))
      box.appendChild b
    if sp.edges[cur].len == 0: box.appendChild tag("span", "ex-k", "nothing can happen")
    let tr = part("trail")
    tr.innerHTML = ""
    for (label, _) in trail: tr.appendChild tag("li", "", label)
    tr.scrollTop = 1_000_000
    part("seen").textContent = cstring("state " & $(cur + 1) & " of " & $sp.states.len & " · " & $trail.len & " moves")
    paint()

  proc play(id: int; ms: int) =
    stopPlaying()
    trail.setLen 0
    cur = 0
    render()
    let ids = sp.pathTo(id)
    let labels = sp.labelsTo(id)
    var k = 0
    proc step() =
      if k >= labels.len:
        timer = -1
        return
      go(labels[k], ids[k + 1])
      inc k
      timer = setTimeoutMs(step, ms)
    timer = setTimeoutMs(step, ms)

  # views
  for i, v in m.views:
    let b = tag("button", "", v.name)
    capture i:
      b.addEventListener("click", proc (ev: Event) =
        view = i
        paint())
    part("views").appendChild b
  # rules
  for ri, r in m.rules:
    let v = sp.judge(r)
    let li = tag("li", (if v.ok: "ok" else: "broken"))
    li.appendChild tag("span", "ck-mark", (if v.ok: "✓" else: "✗"))
    let body = tag("div", "ck-body")
    body.appendChild tag("b", "", r.name)
    body.appendChild tag("span", "ck-said", " " & r.said & " ")
    body.appendChild tag("span", "ck-count", (if v.ok: "Holds in all " & $sp.states.len & " states." else: "Broken in " & $v.bad & " of " & $sp.states.len & " states."))
    if not v.ok:
      let row = tag("div", "ck-buttons")
      let paintBtn = tag("button", "ck-btn", "paint them")
      let replay = tag("button", "ck-btn go", "▶ the shortest way there (" & $sp.labelsTo(v.first).len & " moves)")
      capture ri, v:
        paintBtn.addEventListener("click", proc (ev: Event) =
          marked = (if marked == ri: -1 else: ri)
          paint())
        replay.addEventListener("click", proc (ev: Event) =
          marked = ri
          root.scrollIntoView()
          play(v.first, 600))
      row.appendChild paintBtn
      row.appendChild replay
      body.appendChild row
    li.appendChild body
    part("rules").appendChild li
  part("undo").addEventListener("click", proc (ev: Event) =
    stopPlaying()
    if trail.len > 0:
      discard trail.pop()
      cur = (if trail.len > 0: trail[^1][1] else: 0)
      render())
  part("reset").addEventListener("click", proc (ev: Event) =
    stopPlaying()
    trail.setLen 0
    cur = 0
    render())
  render()

for root in document.querySelectorAll(".bv[data-machine]"):
  case $root.getAttribute("data-machine")
  of "turnstile": mount(root, turnstile())
  of "turnstile-credit": mount(root, turnstile(credit = true))
  of "search": mount(root, search())
  of "search-latest": mount(root, search(latest = true))
  of "snowflake": mount(root, snowflake())
  of "snowflake-home": mount(root, snowflake(homepage = true))
  else: discard
