## The Tabloid playground: lib/tabloid.nim, the same interpreter the page build runs natively,
## compiled to JS. Edit a headline, press Run.
import std/[dom, strutils]
import ../lib/tabloid

proc value(e: Element): cstring {.importjs: "#.value".}
proc `value=`(e: Element, s: cstring) {.importjs: "#.value = #".}
proc examples(): Element {.importjs: "(window.TABLOID_EXAMPLES)".}
proc exampleOf(o: Element, name: cstring): cstring {.importjs: "#[#]".}

proc main =
  let src = document.getElementById("tb-src")
  if src == nil: return
  let inputs = document.getElementById("tb-in")
  let output = document.getElementById("tb-out")
  proc go() =
    var lines: seq[string]
    for l in ($inputs.value).splitLines:
      if l.strip.len > 0: lines.add l.strip
    output.textContent = cstring(runToString($src.value, lines))
  document.getElementById("tb-run").addEventListener("click", proc (e: Event) = go())
  for b in document.querySelectorAll(".tb-example"):
    let button = b
    button.addEventListener("click", proc (e: Event) =
      src.value = examples().exampleOf(button.getAttribute("data-example"))
      go())
  go()

main()
