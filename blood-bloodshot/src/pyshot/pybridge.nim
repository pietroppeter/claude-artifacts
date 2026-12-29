## pybridge: the bloodshot_nf_* C functions, answered by a Python film.
## Linked into Bloodshot as libnimfilm.a, exactly where a Nim film would go. On init it starts
## Python (nimpy loads libpython), imports the film named by NIMSHOT_FILM, and from then on
## forwards every call to the pyshot module the film imported.
##   nim c --app:staticlib --noMain --mm:arc -d:release -o:libnimfilm.a pybridge.nim
import std/os
import nimpy

type
  Cmd {.bycopy.} = object  ## same layout as nimshot's Cmd
    kind, key, rgb, label: uint32
    x, y, w, h, r, a: float32
  Cue {.bycopy.} = object
    kind, at, freq, durMs, pan, gain: float

var shot: PyObject

proc NimMain() {.importc.}

proc bloodshot_nf_init(): uint32 {.exportc, cdecl.} =
  if shot.isNil:
    NimMain()
    let film = getEnv("NIMSHOT_FILM")
    let sys = pyImport("sys")
    discard sys.path.insert(0, film.parentDir)
    discard sys.path.insert(0, getEnv("PYSHOT_DIR", film.parentDir))
    discard pyImport(film.splitFile.name)   # runs the film: labels, sounds, film(...)
    shot = pyImport("pyshot")
  1

proc bloodshot_nf_duration_ns(): uint64 {.exportc, cdecl.} =
  uint64(shot.bridge_duration().to(float) * 1e9)
proc bloodshot_nf_label_count(): uint32 {.exportc, cdecl.} = shot.bridge_label_count().to(int).uint32
proc bloodshot_nf_label_text(i: uint32; buf: ptr UncheckedArray[char]; cap: csize_t): uint32 {.exportc, cdecl.} =
  let (s, _, _) = shot.bridge_label(i.int).to((string, float, int))
  for j in 0 ..< min(s.len, cap.int): buf[j] = s[j]
  s.len.uint32
proc bloodshot_nf_label_style(i: uint32; buf: ptr UncheckedArray[float32]; cap: csize_t): uint32 {.exportc, cdecl.} =
  let (_, size, face) = shot.bridge_label(i.int).to((string, float, int))
  if cap >= 2: buf[0] = size.float32; buf[1] = face.float32
  2
proc bloodshot_nf_set_label_width(i: uint32; w: float32): uint32 {.exportc, cdecl.} =
  discard shot.bridge_set_label_width(i.int, w.float); 1
proc bloodshot_nf_frame(tNs: uint64; buf: ptr UncheckedArray[Cmd]; cap: csize_t): uint32 {.exportc, cdecl.} =
  ## Python draws the instant into pyshot's buffer; copy it straight into Blood's.
  let (p, n) = shot.bridge_frame(tNs.float / 1e9).to((int, int))
  if n > 0: copyMem(buf[0].addr, cast[pointer](p), min(n, cap.int) * sizeof(Cmd))
  n.uint32
proc bloodshot_nf_cue_count(): uint32 {.exportc, cdecl.} = shot.bridge_cues().to((int, int))[1].uint32
proc bloodshot_nf_cues(buf: ptr UncheckedArray[Cue]; cap: csize_t): uint32 {.exportc, cdecl.} =
  let (p, n) = shot.bridge_cues().to((int, int))
  if n > 0: copyMem(buf[0].addr, cast[pointer](p), min(n, cap.int) * sizeof(Cue))
  n.uint32
