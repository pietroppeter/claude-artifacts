## Read wear for this page (after Hill, Hollan, Wroblewski and McCandless, "Edit Wear and Read
## Wear", 1992): a thin scrollbar on the right edge that is also a map of the page. nimib knows
## what each block is, so the bar shows code (blue), outputs (grey), live apps (gold) and section
## headings (a dark line); a plum strip grows where you have spent time reading, and the frame is
## where you are. Tap or drag the bar to go somewhere. Nothing is stored: the wear is this visit's.
import std/[dom, math]

proc scrollH(): float {.importjs: "(document.documentElement.scrollHeight)".}
proc viewH(): float {.importjs: "(window.innerHeight)".}
proc scrollTop(): float {.importjs: "(window.scrollY)".}
proc scrollToY(y: float) {.importjs: "window.scrollTo(0, #)".}
proc absTop(e: Element): float {.importjs: "(#.getBoundingClientRect().top + window.scrollY)".}
proc elHeight(e: Element): float {.importjs: "#.getBoundingClientRect().height".}
proc every(cb: proc (), ms: int) {.importjs: "setInterval(#, #)".}
proc later(cb: proc (), ms: int) {.importjs: "setTimeout(#, #)".}
proc onScroll(cb: proc ()) {.importjs: "window.addEventListener('scroll', #, {passive: true})".}
proc onResize(cb: proc ()) {.importjs: "window.addEventListener('resize', #)".}
proc clientY(e: Event): float {.importjs: "#.clientY".}
proc capture(e: Element, ev: Event) {.importjs: "#.setPointerCapture(#.pointerId)".}

const buckets = 160
var
  bar, view: Element
  wear: array[buckets, float]
  wearEls: array[buckets, Element]
  down = false

proc place(e: Element, top, height: float) =
  e.style.top = cstring($(top * 100) & "%")
  e.style.height = cstring($(max(height * 100, 0.25)) & "%")

proc mark(sel, cls: cstring) =
  let total = scrollH()
  for el in document.querySelectorAll(sel):
    let i = document.createElement("i")
    i.className = cls
    place(i, el.absTop / total, el.elHeight / total)
    bar.appendChild(i)

proc build =
  bar.innerHTML = ""
  mark("pre > code", "rw-code")
  mark("pre.nb-output", "rw-out")
  mark(".ll, .tb", "rw-app")
  mark("h2", "rw-h2")
  for b in 0 ..< buckets:
    let w = document.createElement("i")
    w.className = "rw-wear"
    place(w, b / buckets, 1 / buckets)
    w.style.opacity = "0"
    wearEls[b] = w
    bar.appendChild(w)
  view = document.createElement("i")
  view.className = "rw-view"
  bar.appendChild(view)

proc showView =
  let total = scrollH()
  place(view, scrollTop() / total, viewH() / total)

proc tick =
  ## Every half second, the part of the page on screen wears a little.
  let total = scrollH()
  let a = int(floor(scrollTop() / total * buckets))
  let b = int(ceil((scrollTop() + viewH()) / total * buckets))
  for i in max(a, 0) ..< min(b, buckets):
    wear[i] += 0.5
    wearEls[i].style.opacity = cstring($min(0.9, sqrt(wear[i] / 60)))

proc jump(e: Event) =
  let y = e.clientY / viewH()
  scrollToY(y * scrollH() - viewH() / 2)

proc main =
  bar = document.createElement("div")
  bar.className = "rw"
  bar.setAttribute("aria-hidden", "true")
  document.body.appendChild(bar)
  build()
  showView()
  onScroll(showView)
  onResize(proc () = (build(); showView()))
  bar.addEventListener("pointerdown", proc (e: Event) =
    down = true
    bar.capture(e)
    jump(e))
  bar.addEventListener("pointermove", proc (e: Event) = (if down: jump(e)))
  bar.addEventListener("pointerup", proc (e: Event) = down = false)
  every(tick, 500)
  later(proc () = (build(); showView()), 1500)   # after fonts and the apps have laid out

main()
