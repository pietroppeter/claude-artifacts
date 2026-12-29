## The few canvas and DOM calls the apps need, bound by hand (std/dom has no canvas).
import std/dom

type Ctx* = ref object of RootObj

proc getCtx*(c: Element): Ctx {.importjs: "#.getContext('2d')".}
proc setFill*(x: Ctx; s: cstring) {.importjs: "#.fillStyle = #".}
proc setStroke*(x: Ctx; s: cstring) {.importjs: "#.strokeStyle = #".}
proc setLine*(x: Ctx; w: float) {.importjs: "#.lineWidth = #".}
proc setFont*(x: Ctx; s: cstring) {.importjs: "#.font = #".}
proc setAlign*(x: Ctx; s: cstring) {.importjs: "#.textAlign = #".}
proc setAlpha*(x: Ctx; a: float) {.importjs: "#.globalAlpha = #".}
proc beginPath*(x: Ctx) {.importjs: "#.beginPath()".}
proc moveTo*(x: Ctx; a, b: float) {.importjs: "#.moveTo(#, #)".}
proc lineTo*(x: Ctx; a, b: float) {.importjs: "#.lineTo(#, #)".}
proc quadTo*(x: Ctx; cx, cy, a, b: float) {.importjs: "#.quadraticCurveTo(#, #, #, #)".}
proc arc*(x: Ctx; a, b, r, s, e: float) {.importjs: "#.arc(#, #, #, #, #)".}
proc fill*(x: Ctx) {.importjs: "#.fill()".}
proc stroke*(x: Ctx) {.importjs: "#.stroke()".}
proc fillText*(x: Ctx; s: cstring; a, b: float) {.importjs: "#.fillText(#, #, #)".}
proc clearRect*(x: Ctx; a, b, w, h: float) {.importjs: "#.clearRect(#, #, #, #)".}
proc setTransform*(x: Ctx; a, b, c, d, e, f: float) {.importjs: "#.setTransform(#, #, #, #, #, #)".}
proc ratio*(): float {.importjs: "(window.devicePixelRatio || 1)".}
proc cssVar*(name: cstring): cstring {.importjs: "getComputedStyle(document.documentElement).getPropertyValue(#).trim()".}
proc boxWidth*(e: Element): float {.importjs: "#.getBoundingClientRect().width".}
proc boxLeft*(e: Element): float {.importjs: "#.getBoundingClientRect().left".}
proc boxTop*(e: Element): float {.importjs: "#.getBoundingClientRect().top".}
proc clientX*(e: Event): float {.importjs: "#.clientX".}
proc clientY*(e: Event): float {.importjs: "#.clientY".}
proc setTimeoutMs*(f: proc (); ms: int): int {.importjs: "setTimeout(#, #)".}
proc clearTimeoutId*(id: int) {.importjs: "clearTimeout(#)".}

proc el*(id: string): Element = document.getElementById(cstring(id))

proc tag*(name: string; cls = ""; text = ""): Element =
  result = document.createElement(cstring(name))
  if cls.len > 0: result.setAttribute("class", cstring(cls))
  if text.len > 0: result.textContent = cstring(text)

proc fitCanvas*(c: Element; logicalW, logicalH: float): Ctx =
  ## Size the canvas to its box (crisp on any screen); draw in logical units.
  let w = c.boxWidth
  let r = ratio()
  c.setAttribute("width", cstring($int(w * r)))
  c.setAttribute("height", cstring($int(w * logicalH / logicalW * r)))
  c.style.height = cstring($(w * logicalH / logicalW) & "px")
  result = c.getCtx
  let s = w * r / logicalW
  result.setTransform(s, 0, 0, s, 0, 0)
