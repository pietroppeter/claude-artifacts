## The proof playground of the page, compiled with `nim js`: the toy tactics and the magro
## kernel, running in the reader's browser. `magroRun(statement, script)` returns JSON.
import std/[json, strutils, sequtils]
import tactics, magro/[decls, writer, pp]

proc library(s: var Session) =
  s.axiom("And", "Prop → Prop → Prop")
  s.axiom("And.intro", "∀ a b : Prop, a → b → a ∧ b", implicits = 2)
  s.axiom("And.left", "∀ a b : Prop, a ∧ b → a", implicits = 2)
  s.axiom("And.right", "∀ a b : Prop, a ∧ b → b", implicits = 2)
  s.axiom("Or", "Prop → Prop → Prop")
  s.axiom("Or.inl", "∀ a b : Prop, a → a ∨ b", implicits = 2)
  s.axiom("Or.inr", "∀ a b : Prop, b → a ∨ b", implicits = 2)
  s.axiom("Or.elim", "∀ a b c : Prop, a ∨ b → (a → c) → (b → c) → c", implicits = 3)

proc run*(statement, script: string): JsonNode =
  var s = newSession()
  s.library
  result = %*{"ok": false}
  try:
    let lines = script.splitLines.filterIt(it.strip.len > 0).mapIt(it.strip)
    let proof = s.prove("thm", statement, lines)
    result["log"] = %s.log
    result["term"] = %pp(proof)
    let text = s.w.text
    var why: string
    var n: int
    let v = checkExport(text, why, n)
    result["export"] = %text
    result["verdict"] = %($v)
    result["why"] = %why
    result["ok"] = %true
  except ValueError as e:
    result["log"] = %s.log
    result["error"] = %e.msg

const presets* = [
  ("swap ∧, step by step", "∀ p q : Prop, p ∧ q → q ∧ p", "intro p q h\napply And.intro\nexact And.right h\nexact And.left h"),
  ("swap ∧, by auto", "∀ p q : Prop, p ∧ q → q ∧ p", "auto"),
  ("swap ∨, by auto", "∀ p q : Prop, p ∨ q → q ∨ p", "auto"),
  ("chain implications", "∀ p q r : Prop, (p → q) → (q → r) → p → r", "intro p q r hpq hqr hp\napply hqr\napply hpq\nexact hp"),
  ("a buggy tactic", "∀ p q : Prop, p → q", "intro p q hp\ncheat"),
  ("a wrong step", "∀ p q : Prop, p ∧ q → p", "intro p q h\nexact And.right h"),
]

when defined(js):
  import std/dom

  proc esc(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"))
  proc el(id: string): Element = document.getElementById(cstring(id))

  proc show() =
    let r = run($el("pg-stmt").value, $el("pg-script").value)
    var html = ""
    if r.hasKey("log"):
      var log: seq[string]
      for x in r["log"]: log.add x.getStr
      html.add "<p class=\"pg-h\">Goals, step by step</p><pre class=\"out\">" & esc(log.join("\n")) & "</pre>"
    if r.hasKey("error"):
      html.add "<p class=\"verdict err\">The front end stopped: " & esc(r["error"].getStr) & "</p>"
    else:
      html.add "<p class=\"pg-h\">The proof term the tactics built</p><pre class=\"out\">" & esc(r["term"].getStr) & "</pre>"
      let v = r["verdict"].getStr
      html.add "<p class=\"verdict " & v & "\">The kernel (magro) says: <b>" & v & "</b>" &
        (if r["why"].getStr.len > 0: ": " & esc(r["why"].getStr) else: "") & "</p>"
      html.add "<details><summary>The export file the kernel read (format 3.1)</summary><pre class=\"out\">" &
        esc(r["export"].getStr) & "</pre></details>"
    el("pg-out").innerHTML = cstring(html)

  proc load(i: int) =
    el("pg-stmt").value = cstring(presets[i][1])
    el("pg-script").value = cstring(presets[i][2])
    show()

  proc init() =
    let sel = el("pg-preset")
    if sel == nil: return
    var opts = ""
    for i, p in presets: opts.add "<option value=\"" & $i & "\">" & esc(p[0]) & "</option>"
    sel.innerHTML = cstring(opts)
    sel.addEventListener("change", proc (e: Event) = load(parseInt($sel.value)))
    el("pg-run").addEventListener("click", proc (e: Event) = show())
    load(0)

  init()   # the script comes after the playground in the page
