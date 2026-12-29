## tsbridge: Bloodshot films in TypeScript, through Nim.
## nimshot plus QuickJS (a small embeddable JavaScript engine, in C) in one static library that
## takes nimshot's place as libnimfilm.a. On init it runs the film's JavaScript (compiled from
## TypeScript by `bun build`), whose calls land straight in nimshot: no copy, no second runtime.
##   nim c --app:staticlib --noMain --mm:arc -d:release --path:../nimshot -d:qjsDir=/path/to/quickjs \
##     -o:libnimfilm.a tsbridge.nim
## Run with NIMSHOT_FILM=/abs/path/film.js.
import std/[os, strutils, math]
import nimshot

const qjsDir {.strdefine.} = "/tmp/qjs"
{.passC: "-I" & qjsDir & " -D_GNU_SOURCE".}
{.compile: qjsDir & "/quickjs.c".}
{.compile: qjsDir & "/libregexp.c".}
{.compile: qjsDir & "/libunicode.c".}
{.compile: qjsDir & "/dtoa.c".}

# ---------------------------------------------------------------- the bits of quickjs.h we use
type
  JSRuntime {.importc, header: "quickjs.h", incompleteStruct.} = object
  JSContext {.importc, header: "quickjs.h", incompleteStruct.} = object
  JSValue {.importc, header: "quickjs.h", bycopy.} = object
  JSCFunction = proc (ctx: ptr JSContext; this: JSValue; argc: cint; argv: ptr UncheckedArray[JSValue]): JSValue {.cdecl.}
{.push importc, header: "quickjs.h", cdecl.}
proc JS_NewRuntime(): ptr JSRuntime
proc JS_NewContext(rt: ptr JSRuntime): ptr JSContext
proc JS_Eval(ctx: ptr JSContext; input: cstring; len: csize_t; filename: cstring; flags: cint): JSValue
proc JS_GetGlobalObject(ctx: ptr JSContext): JSValue
proc JS_NewObject(ctx: ptr JSContext): JSValue
proc JS_SetPropertyStr(ctx: ptr JSContext; obj: JSValue; prop: cstring; val: JSValue): cint
proc JS_NewCFunction(ctx: ptr JSContext; f: JSCFunction; name: cstring; length: cint): JSValue
proc JS_NewFloat64(ctx: ptr JSContext; d: cdouble): JSValue
proc JS_NewInt32(ctx: ptr JSContext; v: int32): JSValue
proc JS_NewString(ctx: ptr JSContext; s: cstring): JSValue
proc JS_ToFloat64(ctx: ptr JSContext; res: ptr cdouble; v: JSValue): cint
proc JS_ToInt32(ctx: ptr JSContext; res: ptr int32; v: JSValue): cint
proc JS_ToBool(ctx: ptr JSContext; v: JSValue): cint
proc JS_ToCString(ctx: ptr JSContext; v: JSValue): cstring
proc JS_FreeCString(ctx: ptr JSContext; s: cstring)
proc JS_FreeValue(ctx: ptr JSContext; v: JSValue)
proc JS_DupValue(ctx: ptr JSContext; v: JSValue): JSValue
proc JS_IsException(v: JSValue): bool
proc JS_GetException(ctx: ptr JSContext): JSValue
proc JS_Call(ctx: ptr JSContext; f, this: JSValue; argc: cint; argv: ptr JSValue): JSValue
{.pop.}
let jsUndefined {.importc: "JS_UNDEFINED", header: "quickjs.h", nodecl.}: JSValue

var
  ctx: ptr JSContext
  jsDraw: JSValue
  hasDraw = false

proc fail(where: string) =
  let e = JS_GetException(ctx)
  let s = JS_ToCString(ctx, e)
  stderr.writeLine "tsshot: JavaScript error in ", where, ": ", $s
  JS_FreeCString(ctx, s)
  quit 1

# ---------------------------------------------------------------- reading arguments
template num(k: int): float =
  (var d: cdouble = 0; (if k < argc: discard JS_ToFloat64(c, d.addr, argv[k])); d.float)
template int32At(k: int): int =
  (var d: int32 = 0; (if k < argc: discard JS_ToInt32(c, d.addr, argv[k])); d.int)
proc strAt(c: ptr JSContext; argc: cint; argv: ptr UncheckedArray[JSValue]; k: int): string =
  if k >= argc: return ""
  let s = JS_ToCString(c, argv[k])
  result = $s
  JS_FreeCString(c, s)

proc parse(hex: string; alpha: float): Color =
  let h = hex.strip(chars = {'#'})
  result = rgb(parseHexInt(h[0..1]), parseHexInt(h[2..3]), parseHexInt(h[4..5]))
  if h.len >= 8: result = result.alpha(parseHexInt(h[6..7]) / 255)
  result = result.alpha(alpha)
proc hexOf(c: Color): string = "#" & toHex(c.r.int, 2) & toHex(c.g.int, 2) & toHex(c.b.int, 2) &
  toHex(int(round(c.a * 255)), 2)

# ---------------------------------------------------------------- the natives (tsshot.ts wraps them)
template native(name, body: untyped) =
  proc name(c {.inject.}: ptr JSContext; this: JSValue; argc {.inject.}: cint;
            argv {.inject.}: ptr UncheckedArray[JSValue]): JSValue {.cdecl.} =
    body

native(nPanel):   # panel(name, i, x, y, w, h, fill, alpha, radius)
  panel(strAt(c, argc, argv, 0), int32At(1), num(2), num(3), num(4), num(5),
        parse(strAt(c, argc, argv, 6), num(7)), num(8))
  jsUndefined
native(nLabel):   # label(text, size, face) -> id
  let face = case strAt(c, argc, argv, 2)
    of "medium": FaceMedium
    of "bold": FaceBold
    of "mono": FaceMono
    else: FaceRegular
  JS_NewInt32(c, label(strAt(c, argc, argv, 0), num(1), face).labelId.int32)
native(nText):    # text(name, label, x, y, fill, alpha, center)
  let ink = parse(strAt(c, argc, argv, 4), num(5))
  let l = labelOf(int32At(1))
  if argc > 6 and JS_ToBool(c, argv[6]) != 0: textCentered(strAt(c, argc, argv, 0), l, num(2), num(3), ink)
  else: text(strAt(c, argc, argv, 0), l, num(2), num(3), ink)
  jsUndefined
native(nLabelWidth): JS_NewFloat64(c, width(labelOf(int32At(0))))
native(nMix): JS_NewString(c, cstring(hexOf(mix(parse(strAt(c, argc, argv, 0), 1), parse(strAt(c, argc, argv, 1), 1), num(2)))))
native(nRamp): JS_NewFloat64(c, ramp(num(0), num(1), num(2)))
native(nEaseOut): JS_NewFloat64(c, easeOut(num(0)))
native(nEaseOutCubic): JS_NewFloat64(c, easeOutCubic(num(0)))
native(nEaseInOut): JS_NewFloat64(c, easeInOut(num(0)))
native(nFlash): JS_NewFloat64(c, flash(num(0), num(1), num(2)))
native(nRnd): JS_NewFloat64(c, rnd(int32At(0), int32At(1)))
native(nChime): (chime(num(0), num(1), num(2), num(3), num(4)); jsUndefined)
native(nRiser): (riser(num(0), num(1), num(2)); jsUndefined)
native(nTick): (tick(num(0), num(1), num(2), num(3)); jsUndefined)

proc callDraw(t: Time) {.nimcall.} =
  var arg = JS_NewFloat64(ctx, t)
  let r = JS_Call(ctx, jsDraw, jsUndefined, 1, arg.addr)
  if JS_IsException(r): fail("draw(" & $t & ")")
  JS_FreeValue(ctx, r)

native(nFilm):    # film(seconds, draw)
  jsDraw = JS_DupValue(c, argv[1])
  hasDraw = true
  film(num(0), callDraw)
  jsUndefined

proc startJs() =
  ctx = JS_NewContext(JS_NewRuntime())
  let g = JS_GetGlobalObject(ctx)
  let nf = JS_NewObject(ctx)
  for (name, f, n) in [("panel", nPanel.JSCFunction, 9), ("label", nLabel, 3), ("text", nText, 7),
                       ("labelWidth", nLabelWidth, 1), ("mix", nMix, 3), ("ramp", nRamp, 3),
                       ("easeOut", nEaseOut, 1), ("easeOutCubic", nEaseOutCubic, 1),
                       ("easeInOut", nEaseInOut, 1), ("flash", nFlash, 3), ("rnd", nRnd, 2),
                       ("chime", nChime, 5), ("riser", nRiser, 3), ("tick", nTick, 4), ("film", nFilm, 2)]:
    discard JS_SetPropertyStr(ctx, nf, name.cstring, JS_NewCFunction(ctx, f, name.cstring, n.cint))
  discard JS_SetPropertyStr(ctx, g, "__nf", nf)
  JS_FreeValue(ctx, g)
  let path = getEnv("NIMSHOT_FILM")
  let src = readFile(path)
  let r = JS_Eval(ctx, src.cstring, src.len.csize_t, path.cstring, 0)
  if JS_IsException(r): fail(path)
  JS_FreeValue(ctx, r)

# nimshot exports bloodshot_nf_init itself; it calls NimMain, which runs this module's top level:
startJs()
