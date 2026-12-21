## The "Try it" playground of the yamly page: yamly compiled with `nim js`. Type YAML, pick the
## Nim type it must fit, and see it parsed (dumped back with toYaml) or the error, with the bad
## line and a caret. Built by index.nim: nim js -d:release -o:playground.js playground.nim
import std/[dom, options, strutils, json, tables]
import yamly

type
  Dependency = object
    name: string
    version: Option[string]
  Package = object
    name: string
    version: string
    tags: seq[string]
    dependencies: seq[Dependency]
  Server = object
    host: string
    port: int
    debug: bool
    allowed: seq[string]
  Post = object
    title: string
    date: string
    tags: seq[string]
    draft: bool

proc pretty(msg, src: string): string =
  ## yamly's message, plus the line it points at and a caret under the bad token
  let at = msg.rfind("(offset: ")
  if at < 0: return msg
  let offset = parseInt(msg[at + 9 ..< msg.len - 1])
  let cut = msg.find(" At line ")
  let what = if cut > 0: msg[0 ..< cut] else: msg
  var stop = min(offset, src.len)
  while stop > 0 and src[stop - 1] in {'\n', ' '}: dec stop
  var start = stop
  while start > 0 and src[start - 1] notin {' ', '\n', ':'}: dec start
  let lineStart = if start == 0: 0 else: src.rfind('\n', last = start - 1) + 1
  var lineEnd = src.find('\n', start)
  if lineEnd < 0: lineEnd = src.len
  let lineNo = src[0 ..< lineStart].count('\n') + 1
  let col = start - lineStart + 1
  let gutter = repeat(' ', len($lineNo))
  result = what & "\n" & gutter & " --> line " & $lineNo & ", column " & $col & "\n"
  result.add $lineNo & " | " & src[lineStart ..< lineEnd] & "\n"
  result.add gutter & " | " & repeat(' ', col - 1) & repeat('^', max(stop - start, 1))

proc check(kind, src: string): (bool, string) =
  try:
    case kind
    of "package": (true, src.fromYaml(Package).toYaml)
    of "server": (true, src.fromYaml(Server).toYaml)
    of "post": (true, src.fromYaml(Post).toYaml)
    else: (true, src.fromYaml(JsonNode).pretty)
  except YamlError as e:
    (false, pretty(e.msg, src))
  except CatchableError as e:
    (false, e.msg)

const samples = {
  "package": "name: yammy\nversion: 0.1.0\ntags: [yaml, nim]\ndependencies:\n  - name: nim\n    version: \">= 1.6.0\"\n  - name: jsony\n",
  "server": "host: 0.0.0.0\nport: eighty   # try 80\ndebug: no     # try false\nallowed:\n  - NO\n  - SE\n",
  "post": "title: Candy YAML\ndate: 2026-12-21\ntags: [nim, yaml]\ndraft: false\n",
  "json": "countries: [GB, NO]   # NO stays a string\nversion: 1.10\nhex: 0x10\nempty:\n"}.toTable

let ta = TextAreaElement(document.getElementById("pg-yaml"))
let sel = InputElement(document.getElementById("pg-type"))   # a <select>: only .value is used
let res = document.getElementById("pg-result")
let badge = document.getElementById("pg-badge")

proc run() =
  let (ok, text) = check($sel.value, $ta.value)
  res.textContent = text.cstring
  badge.textContent = (if ok: "🍬 valid" else: "🚫 not valid").cstring
  badge.className = (if ok: "pg-badge ok" else: "pg-badge bad").cstring
  res.className = (if ok: "pg-out ok" else: "pg-out bad").cstring

proc load() =
  ta.value = samples[$sel.value].cstring
  run()

ta.addEventListener("input", proc (e: Event) = run())
sel.addEventListener("change", proc (e: Event) = load())
load()

# ---------------------------------------------------------------- a form from a Nim type
# The form is generated from the type at compile time (fieldPairs): an enum becomes a select,
# a bool a checkbox, an int a number input, an Option an input that may stay empty, a nested
# object a fieldset, a seq[string] one line per entry. Form and YAML edit each other.

type
  Mode = enum development, staging, production
  LogLevel = enum debug, info, warning, error
  Database = object
    host: string
    port: int
    ssl: bool
  AppConfig = object
    name: string
    mode: Mode
    logLevel: LogLevel
    workers: int
    timeout: float
    maintenance: bool
    contact: Option[string]
    database: Database
    allowedHosts: seq[string]

func fid(path: string): string = "f" & path.replace('.', '-')

proc render[T](v: T, path, label: string): string =
  let id = fid(path)
  let lab = "<label for=\"" & id & "\">" & label & "</label>"
  when T is Option:
    result = "<div class=\"ff\">" & lab & "<input id=\"" & id & "\" type=\"text\" placeholder=\"(empty: none)\"><small>Option</small></div>"
  elif T is object:
    result = "<fieldset><legend>" & label & "</legend>"
    for k, x in v.fieldPairs:
      result.add render(x, path & "." & k, k)
    result.add "</fieldset>"
  elif T is bool:
    result = "<div class=\"ff ff-check\"><input id=\"" & id & "\" type=\"checkbox\">" & lab & "</div>"
  elif T is enum:
    result = "<div class=\"ff\">" & lab & "<select id=\"" & id & "\">"
    for e in T:
      result.add "<option value=\"" & $e & "\">" & $e & "</option>"
    result.add "</select><small>enum</small></div>"
  elif T is SomeInteger:
    result = "<div class=\"ff\">" & lab & "<input id=\"" & id & "\" type=\"number\" step=\"1\" inputmode=\"numeric\"><small>int</small></div>"
  elif T is SomeFloat:
    result = "<div class=\"ff\">" & lab & "<input id=\"" & id & "\" type=\"number\" step=\"any\" inputmode=\"decimal\"><small>float</small></div>"
  elif T is string:
    result = "<div class=\"ff\">" & lab & "<input id=\"" & id & "\" type=\"text\"></div>"
  elif T is seq[string]:
    result = "<div class=\"ff\">" & lab & "<textarea id=\"" & id & "\" rows=\"3\"></textarea><small>one per line</small></div>"

proc inp(path: string): InputElement = InputElement(document.getElementById(fid(path).cstring))

proc fill[T](v: T, path: string) =
  ## object → form
  when T is Option:
    inp(path).value = (if v.isSome: $v.get else: "").cstring
  elif T is object:
    for k, x in v.fieldPairs: fill(x, path & "." & k)
  elif T is bool: inp(path).checked = v
  elif T is seq[string]: inp(path).value = v.join("\n").cstring
  else: inp(path).value = ($v).cstring

proc read[T](v: var T, path: string) =
  ## form → object (a value that doesn't parse keeps the old one)
  let s = when T is object and not (T is Option): "" else: $inp(path).value
  when T is Option:
    v = (if s.strip.len == 0: none(typeof(v.get)) else: some(s))
  elif T is object:
    for k, x in v.fieldPairs: read(x, path & "." & k)
  elif T is bool: v = inp(path).checked
  elif T is enum: v = parseEnum[T](s)
  elif T is SomeInteger:
    try: v = T(parseInt(s)) except ValueError: discard
  elif T is SomeFloat:
    try: v = parseFloat(s) except ValueError: discard
  elif T is string: v = s
  elif T is seq[string]:
    v = @[]
    for line in s.splitLines:
      if line.strip.len > 0: v.add line.strip

var cfg = AppConfig(name: "candy-shop", mode: staging, logLevel: info, workers: 4, timeout: 2.5,
  database: Database(host: "db.local", port: 5432, ssl: true), allowedHosts: @["shop.example", "NO.example"])

let form = document.getElementById("fe-form")
let fy = TextAreaElement(document.getElementById("fe-yaml"))
let fstate = document.getElementById("fe-state")
form.innerHTML = render(cfg, "", "AppConfig").cstring

proc state(ok: bool, text: string) =
  fstate.textContent = text.cstring
  fstate.className = (if ok: "pg-badge ok" else: "pg-badge bad").cstring

proc fromForm(e: Event) =
  read(cfg, "")
  fy.value = cfg.toYaml.cstring
  state(true, "🍬 form → YAML")

proc fromYamlText(e: Event) =
  let src = $fy.value
  try:
    cfg = src.fromYaml(AppConfig)
    fill(cfg, "")
    state(true, "🍬 YAML → form")
  except YamlError as e:
    state(false, "🚫 " & pretty(e.msg, src).splitLines[0])

form.addEventListener("input", fromForm)
form.addEventListener("change", fromForm)
fy.addEventListener("input", fromYamlText)
fill(cfg, "")
fy.value = cfg.toYaml.cstring
state(true, "🍬 in sync")
