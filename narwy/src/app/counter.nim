## The page's three figures. narwy's own backend answers here, in the reader's browser; what nanuq and Datamancer
## answered was written down when the page was built (answers.nim), and is compared cell by cell.
import std/[strutils, sugar]
import std/dom except Frame
import ../lib/[narwy, questions, programs]

type
  Pair = ref object of JsRoot
    n, d: cstring
  Answers = ref object of JsRoot
    penguins, programs: seq[Pair]
var answers {.importjs: "window.narwyAnswers", nodecl.}: Answers

proc el(id: string): Element = document.getElementById(cstring(id))
proc tag(name: string; cls = ""; text = ""): Element =
  result = document.createElement(cstring(name))
  if cls.len > 0: result.setAttribute("class", cstring(cls))
  if text.len > 0: result.textContent = cstring(text)
proc html(e: Element; s: string) = e.innerHTML = cstring(s)
proc esc(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"))
proc now(): float {.importjs: "performance.now()".}

proc paint(code: string): string =
  ## The code with the page's colours for texts, numbers and names.
  var i = 0
  while i < code.len:
    var j = i
    if code[i] == '"':
      j = code.find('"', i + 1) + 1
      result.add "<span class=\"hljs-string\">" & code[i ..< j] & "</span>"
    elif code[i].isDigit:
      while j < code.len and (code[j].isDigit or (code[j] == '.' and j + 1 < code.len and code[j + 1].isDigit)): inc j
      result.add "<span class=\"hljs-number\">" & code[i ..< j] & "</span>"
    elif code[i].isAlphaAscii:
      while j < code.len and code[j].isAlphaNumeric: inc j
      let w = code[i ..< j]
      result.add (if w in ["and", "or", "not", "true", "false"]: "<span class=\"hljs-keyword\">" & w & "</span>" else: w)
    else:
      j = i + 1
      result.add esc(code[i ..< j])
    i = j

proc grid(text: string; bars = false): string =
  ## Cells as an HTML table; with `bars`, the last column's cells have a bar behind them.
  let lines = text.split('\n')
  var most = 0.0
  if bars:
    for l in lines[1 .. ^1]:
      let c = l.split('\t')[^1]
      if c != "null": most = max(most, parseFloat(c))
  result = "<table><thead><tr>"
  for n in lines[0].split('\t'): result.add "<th>" & esc(n) & "</th>"
  result.add "</tr></thead><tbody>"
  for l in lines[1 .. ^1]:
    result.add "<tr>"
    let cs = l.split('\t')
    for k, c in cs:
      if c == "null": result.add "<td class=\"null\">missing</td>"
      elif bars and k == cs.high and most > 0:
        result.add "<td class=\"bar\" style=\"--w:" & $int(parseFloat(c) / most * 100) & "%\">" & c & "</td>"
      else: result.add "<td>" & esc(c) & "</td>"
    result.add "</tr>"
  result.add "</tbody></table>"
  if lines.len == 1: result.add "<p class=\"none\">No rows.</p>"

proc stamps(own: string; p: Pair): string =
  proc one(who, how: string; ok: bool): string =
    "<span class=\"stamp " & (if ok: "ok" else: "no") & "\">" & (if ok: "✓ " else: "✗ ") & "<b>" & who & "</b> " & how & "</span>"
  one("narwy's own", "computed here, now", true) &
    one("nanuq", if own == $p.n: "gave the same" else: "gave something else", own == $p.n) &
    one("Datamancer", if own == $p.d: "gave the same" else: "gave something else", own == $p.d)

# ---- 1. ask the penguins
let birds = Frame(Plain(cols: penguins()))
var g, a = 0
var s = 1
proc counter() =
  let own = cells(ask(birds, g, a, s))
  el("pc-code").html paint(askCode(g, a, s))
  el("pc-out").html grid(own, bars = true)
  el("pc-stamps").html stamps(own, answers.penguins[(g * aggs.len + a) * stops.len + s])
  el("pc-min").textContent = cstring($stops[s] & " g or more")
proc choices(id: string; names: openArray[string]; pick: proc (k: int)) =
  let box = el(id)
  for k, n in names:
    let b = tag("button", "", n)
    b.setAttribute("aria-pressed", if k == 0: "true" else: "false")
    capture k, b:
      b.addEventListener("click", proc (e: Event) =
        for c in box.children: c.setAttribute("aria-pressed", "false")
        b.setAttribute("aria-pressed", "true")
        pick(k)
        counter())
    box.appendChild b
choices("pc-group", groups, proc (k: int) = g = k)
choices("pc-agg", aggs, proc (k: int) = a = k)
el("pc-slide").addEventListener("input", proc (e: Event) =
  s = parseInt($e.target.value)
  counter())
counter()

# ---- 2. how many rows does the join give?
for b in document.querySelectorAll("#jn-guess button"):
  capture b:
    b.addEventListener("click", proc (e: Event) =
      for c in document.querySelectorAll("#jn-guess button"): c.setAttribute("aria-pressed", "false")
      b.setAttribute("aria-pressed", "true")
      let said = $b.getAttribute("data-n")
      el("jn-said").textContent = cstring(case said
        of "4": "Yes, four: each of the two whales in Disko meets each of the two boats. Baffin has no boat and Nuuk has no whale, so they are left out."
        of "2": "SQL and Polars give four: each of the two whales in Disko meets each of the two boats. Two is what Datamancer 0.5.1 answered."
        else: "SQL and Polars give four: each of the two whales in Disko meets each of the two boats. Baffin has no boat and Nuuk has no whale, so they are left out.")
      let whales = plain(["bay", "whale"], [column(@["Disko", "Disko", "Baffin"]), column(@["Tusk", "Swirl", "Solo"])])
      let boats = plain(["bay", "boat"], [column(@["Disko", "Disko", "Nuuk"]), column(@["Anna", "Bo", "Carl"])])
      el("jn-out").html grid(cells(whales.join(boats, "bay")))
      el("jn-more").removeAttribute("hidden"))

# ---- 3. random programs
var seed = 0
proc answer(k: int): (Program, string) =
  let p = invent(k, small = true)
  (p, cells(p.run(Plain(cols: p.diary), Plain(cols: p.boats))))
proc program() =
  let (p, own) = answer(seed)
  el("rp-n").textContent = cstring("Program " & $(seed + 1) & " of " & $answers.programs.len)
  el("rp-code").html paint(p.code)
  el("rp-in").html grid(cells(Plain(cols: p.diary)))
  el("rp-boats").html grid(cells(Plain(cols: p.boats)))
  if "boats" in p.code: el("rp-boatbox").removeAttribute("hidden")
  else: el("rp-boatbox").setAttribute("hidden", "")
  el("rp-out").html grid(own)
  el("rp-stamps").html stamps(own, answers.programs[seed])
proc step(by: int) =
  seed = (seed + by + answers.programs.len) mod answers.programs.len
  program()
el("rp-next").addEventListener("click", proc (e: Event) = step(1))
el("rp-back").addEventListener("click", proc (e: Event) = step(-1))
el("rp-all").addEventListener("click", proc (e: Event) =
  let start = now()
  var same, rows = 0
  for k in 0 ..< answers.programs.len:
    let (_, own) = answer(k)
    rows += own.count('\n')
    if own == $answers.programs[k].n and own == $answers.programs[k].d: inc same
  let ms = now() - start
  el("rp-sum").textContent = cstring("Your browser ran " & $answers.programs.len & " programs in " & $int(ms + 0.5) &
    " ms: " & $rows & " rows of answers, and " & $same & " programs of " & $answers.programs.len & " agree with nanuq and with Datamancer."))
program()
