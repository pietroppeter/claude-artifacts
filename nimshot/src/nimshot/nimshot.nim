## nimshot: describe a Bloodshot film in Nim.
##
## A film is a proc from time to a list of shapes, exactly as in Bloodshot. This module keeps
## that list and exports it through a small C ABI (`bloodshot_nf_*`) that the generic Blood
## film `nimfilm.blood` calls: Bloodshot still does the drawing, the motion blur, the checks,
## the sound mixing and the encoding; Nim only says what is where, when.
##
## Build the film as a static library: `nim c --app:staticlib --noMain --mm:arc -d:release`.
import std/[math, hashes]

type
  Color* = object
    r*, g*, b*: uint8
    a*: float32
  Time* = float          ## seconds since the start of the film
  CmdKind = enum ckPanel = 0, ckText = 1
  Cmd {.bycopy.} = object  ## must match `NfCmd` in nimfilm.blood (@repr(C))
    kind, key, rgb, label: uint32
    x, y, w, h, r, a: float32
  Cue {.bycopy.} = object  ## must match `NfCue` in nimfilm.blood
    kind, at, freq, durMs, pan, gain: float
  CueKind = enum cuChime = 0, cuRiser = 1, cuTick = 2
  Label* = object
    id: uint32
  LabelInfo = object
    text: string
    size: float32
    face: uint8
    width: float32

const
  StageW* = 960.0   ## the stage is 960 x 540 points (drawn at 2x for 1080p)
  StageH* = 540.0
  FaceRegular* = 0'u8
  FaceMedium* = 1'u8
  FaceBold* = 3'u8
  FaceMono* = 4'u8

var
  cmds: seq[Cmd]
  cues: seq[Cue]
  labels: seq[LabelInfo]
  filmDuration = 5.0
  drawProc: proc (t: Time) {.nimcall.}

# ------------------------------------------------------------------ colours and time
func rgb*(r, g, b: int; a = 1.0): Color = Color(r: r.uint8, g: g.uint8, b: b.uint8, a: a.float32)
func alpha*(c: Color; a: float): Color = Color(r: c.r, g: c.g, b: c.b, a: (c.a * a).float32)
func mix*(a, b: Color; t: float): Color =
  ## Blend two colours, `t` from 0 (all `a`) to 1 (all `b`).
  let t = clamp(t, 0.0, 1.0)
  template m(x, y: uint8): uint8 = uint8(round(x.float + (y.float - x.float) * t))
  Color(r: m(a.r, b.r), g: m(a.g, b.g), b: m(a.b, b.b), a: (a.a + (b.a - a.a) * t).float32)

func ms*(n: float): Time = n / 1000.0
func beat*(n: float; bpm = 120.0): Time = n * 60.0 / bpm
func ramp*(t, start, dur: Time): float =
  ## 0 before `start`, 1 after `start + dur`, a straight line in between.
  if t <= start: 0.0 elif dur <= 0 or t >= start + dur: 1.0 else: (t - start) / dur
func easeOut*(u: float): float = 1.0 - pow(1.0 - u, 5.0)   ## quint out: fast, then settles
func easeOutCubic*(u: float): float = 1.0 - pow(1.0 - u, 3.0)
func easeInOut*(u: float): float =
  ## Slow, fast, slow (cubic): for moves from one resting place to another.
  if u < 0.5: 4 * u * u * u else: 1 - pow(-2 * u + 2, 3) / 2
func flash*(t, at, decay: Time): float =
  ## A flash at `at` that fades out over `decay`.
  if t < at: 0.0 else: pow(1.0 - ramp(t, at, decay), 3.0)
func rnd*(i, k: int): float =
  ## The same pseudo random number in [0, 1) for every `(i, k)`: no state, any frame alone.
  let s = sin(i.float * 12.9898 + k.float * 78.233) * 43758.5453
  s - floor(s)

# ------------------------------------------------------------------ shapes
proc keyOf(name: string; i: int): uint32 = uint32(hash((name, i)) and 0x7fff_ffff)
proc packRgb(c: Color): uint32 = (c.r.uint32 shl 16) or (c.g.uint32 shl 8) or c.b.uint32

proc panel*(name: string; i: int; x, y, w, h: float; fill: Color; radius = 0.0) =
  ## A (rounded) rectangle. `name` and `i` give it an identity across frames, which Bloodshot's
  ## motion checks follow (a shape that jumps or pops in is flagged).
  if fill.a <= 0.002 or w <= 0 or h <= 0: return
  cmds.add Cmd(kind: ckPanel.uint32, key: keyOf(name, i), rgb: packRgb(fill), x: x, y: y, w: w, h: h,
               r: radius, a: fill.a)

proc disc*(name: string; i: int; x, y, r: float; fill: Color) =
  panel(name, i, x - r, y - r, 2 * r, 2 * r, fill, r)

proc label*(text: string; size: float; face = FaceRegular): Label =
  ## Declare a line of text up front, so Bloodshot can measure it in the real font before frame 0.
  labels.add LabelInfo(text: text, size: size.float32, face: face)
  Label(id: uint32(labels.len - 1))

proc width*(l: Label): float = labels[l.id].width
proc text*(name: string; l: Label; x, y: float; ink: Color) =
  if ink.a <= 0.002: return
  cmds.add Cmd(kind: ckText.uint32, key: keyOf(name, 0), rgb: packRgb(ink), label: l.id, x: x, y: y,
               a: ink.a)
proc textCentered*(name: string; l: Label; cx, y: float; ink: Color) = text(name, l, cx - l.width / 2, y, ink)

# ------------------------------------------------------------------ sound
proc chime*(at: Time; freq: float; durMs = 900.0; pan = 0.0; gain = 0.1) =
  cues.add Cue(kind: cuChime.float, at: at, freq: freq, durMs: durMs, pan: pan, gain: gain)
proc riser*(hit: Time; lead = 0.6; db = -30.0) =
  cues.add Cue(kind: cuRiser.float, at: hit, freq: 0, durMs: lead * 1000, pan: 0, gain: db)
proc tick*(at: Time; freq: float; pan = 0.0; db = -14.0) =
  cues.add Cue(kind: cuTick.float, at: at, freq: freq, durMs: 0, pan: pan, gain: db)

# ------------------------------------------------------------------ the film
proc film*(seconds: float; draw: proc (t: Time) {.nimcall.}) =
  ## Register the film: how long it is and the proc that draws one instant.
  filmDuration = seconds
  drawProc = draw

# ------------------------------------------------------------------ the C ABI nimfilm.blood calls
proc NimMain() {.importc.}
var started = false

proc bloodshot_nf_init(): uint32 {.exportc, cdecl.} =
  if not started:
    NimMain()      # runs the film module's top level: labels, cues, film(...)
    started = true
  1
proc bloodshot_nf_duration_ns(): uint64 {.exportc, cdecl.} = uint64(filmDuration * 1e9)
proc bloodshot_nf_label_count(): uint32 {.exportc, cdecl.} = labels.len.uint32
proc bloodshot_nf_label_text(i: uint32; buf: ptr UncheckedArray[char]; cap: csize_t): uint32 {.exportc, cdecl.} =
  let s = labels[i].text
  for j in 0 ..< min(s.len, cap.int): buf[j] = s[j]
  s.len.uint32
proc bloodshot_nf_label_style(i: uint32; buf: ptr UncheckedArray[float32]; cap: csize_t): uint32 {.exportc, cdecl.} =
  if cap >= 2: buf[0] = labels[i].size; buf[1] = labels[i].face.float32
  2
proc bloodshot_nf_set_label_width(i: uint32; w: float32): uint32 {.exportc, cdecl.} =
  labels[i].width = w; 1
proc bloodshot_nf_frame(tNs: uint64; buf: ptr UncheckedArray[Cmd]; cap: csize_t): uint32 {.exportc, cdecl.} =
  ## Draw the instant `tNs` into the caller's buffer; returns how many shapes there are.
  cmds.setLen 0
  if drawProc != nil: drawProc(tNs.float / 1e9)
  for j in 0 ..< min(cmds.len, cap.int): buf[j] = cmds[j]
  cmds.len.uint32
proc bloodshot_nf_cue_count(): uint32 {.exportc, cdecl.} = cues.len.uint32
proc bloodshot_nf_cues(buf: ptr UncheckedArray[Cue]; cap: csize_t): uint32 {.exportc, cdecl.} =
  for j in 0 ..< min(cues.len, cap.int): buf[j] = cues[j]
  cues.len.uint32

# ------------------------------------------------------------------ for other front ends (pyshot)
proc labelId*(l: Label): int = l.id.int
proc labelOf*(id: int): Label = Label(id: id.uint32)
proc runFrame*(t: Time): (pointer, int) =
  ## Draw instant `t`; the shapes stay in nimshot's own buffer (address, count).
  cmds.setLen 0
  if drawProc != nil: drawProc(t)
  let p: pointer = if cmds.len > 0: cmds[0].addr else: nil
  (p, cmds.len)
proc cueBuffer*(): (pointer, int) =
  let p: pointer = if cues.len > 0: cues[0].addr else: nil
  (p, cues.len)
proc labelCount*(): int = labels.len
proc labelInfo*(i: int): (string, float, int) = (labels[i].text, labels[i].size.float, labels[i].face.int)
proc setLabelWidth*(i: int; w: float) = labels[i].width = w.float32
proc duration*(): float = filmDuration
