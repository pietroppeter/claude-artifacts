## The films' music, synthesized here in Nim: no samples, no libraries. Each film gets a loop as long
## as the film, written as a WAV that make.nim puts into the MP4.
##
## The notes come from the scenes' own timing, so the sound is the motion heard:
## - title: a plink for each letter as it hops (N A R R Y going up), sleigh bells, a bass under it;
## - dance: one bar of 3/4 for each arrangement (1.5 s); every ball plays its own note as it lands,
##   pitched by its value (two balls a note, the odd one a hair sharp), so a transpose is heard as a new order of the same 24 notes;
## - crystal: a chime for each replacement crystal, going up, two boings for the watcher's hops, and
##   the notes falling back when it melts.
##
##   nim r music.nim <outDir>     (writes title.wav, dance.wav, crystal.wav)
import std/[math, os, random]

const
  rate = 44100
  beat = 0.5                                       # 120 beats a minute
  scale = [0, 2, 4, 7, 9]                          # a major pentatonic: no note clashes with another

type Track = object
  buf: seq[float]
  seconds: float

func newTrack(seconds: float): Track =
  ## A loop of `seconds`, with room for the last notes to ring; `wrap` folds that tail back to the start.
  Track(buf: newSeq[float](int((seconds + 3) * rate)), seconds: seconds)

func note(degree: int, base = 72): float =
  ## The frequency of a degree of the pentatonic scale above MIDI note `base` (72 is C5).
  let octave = floorDiv(degree, scale.len)
  let midi = base + 12 * octave + scale[floorMod(degree, scale.len)]
  440.0 * pow(2.0, (midi - 69).float / 12)

proc add(t: var Track, at: float, sound: proc (s: float): float, length: float) =
  let start = int(at * rate)
  for i in 0 ..< int(length * rate):
    if start + i < t.buf.len: t.buf[start + i] += sound(i / rate)

proc bell(t: var Track, at, freq: float, loud = 0.25, length = 1.6) =
  ## A celesta-like bell: FM with a modulator at 3.5 times the note, fading fast, then slowly.
  t.add(at, proc (s: float): float =
    let env = exp(-s * 3.2) * min(1.0, s * 400)
    let index = 2.2 * exp(-s * 9)
    loud * env * sin(TAU * freq * s + index * sin(TAU * freq * 3.5 * s)), length)

proc pluck(t: var Track, at, freq: float, loud = 0.22, length = 0.9) =
  ## A soft bass: a sine and its octave, fading.
  t.add(at, proc (s: float): float =
    loud * exp(-s * 4) * min(1.0, s * 300) * (sin(TAU * freq * s) + 0.3 * sin(TAU * 2 * freq * s)), length)

proc jingle(t: var Track, at: float, loud = 0.07, seed = 1) =
  ## Sleigh bells: a short burst of a few high partials, each with its own little wobble.
  var r = initRand(seed)
  var parts: seq[(float, float)]
  for i in 0 ..< 6: parts.add (5200.0 + r.rand(4200.0), r.rand(TAU))
  t.add(at, proc (s: float): float =
    var x = 0.0
    for (f, ph) in parts: x += sin(TAU * f * s + ph + 3 * sin(TAU * 31 * s))
    loud * exp(-s * 26) * min(1.0, s * 2000) * x / 6, 0.25)

proc boing(t: var Track, at: float, loud = 0.2) =
  ## A hop: a sine that slides up an octave and back, like a spring.
  t.add(at, proc (s: float): float =
    let f = 220 * (1 + 0.9 * sin(PI * min(s / 0.22, 1)))
    loud * exp(-s * 7) * sin(TAU * f * s), 0.4)

proc wrap(t: var Track): seq[int16] =
  ## Folds the tail onto the start, so the loop has no gap, and scales it to 16 bits.
  let n = int(t.seconds * rate)
  var loop = t.buf[0 ..< n]
  for i in n ..< t.buf.len: loop[i mod n] += t.buf[i]
  var peak = 1e-9
  for x in loop: peak = max(peak, abs(x))
  for x in loop: result.add int16(x / peak * 0.8 * 32767)

proc writeWav(path: string, data: seq[int16]) =
  ## A mono 16-bit PCM WAV.
  var f = open(path, fmWrite)
  defer: f.close()
  proc u32(x: int) = (var v = uint32(x); discard f.writeBuffer(v.addr, 4))
  proc u16(x: int) = (var v = uint16(x); discard f.writeBuffer(v.addr, 2))
  f.write "RIFF"; u32(36 + data.len * 2); f.write "WAVEfmt "
  u32(16); u16(1); u16(1); u32(rate); u32(rate * 2); u16(2); u16(16)
  f.write "data"; u32(data.len * 2)
  if data.len > 0: discard f.writeBuffer(data[0].unsafeAddr, data.len * 2)

proc bass(t: var Track, roots: openArray[int], beatsEach: int) =
  ## A root on each beat, one root per bar, two octaves down.
  var b = 0
  for root in roots:
    for i in 0 ..< beatsEach:
      t.pluck((b + i).float * beat, note(root, 48), loud = if i == 0: 0.16 else: 0.08)
    b += beatsEach

proc title(): Track =
  ## 4 s: two bars of 4. The letters hop a quarter second apart from t = 0 (scenes/title.nim).
  result = newTrack(4)
  for i in 0 ..< 5: result.bell(0.25 * i.float + 0.12, note([0, 2, 4, 4, 7][i]))   # a hop's top: N A R R Y
  for i, d in [4, 2, 0, 2, 4, 5, 4]: result.bell(2.0 + 0.25 * i.float, note(d), loud = 0.16)   # the wave
  for i in 0 ..< 16: result.jingle(i.float * beat / 2, if i mod 2 == 0: 0.08 else: 0.045, seed = i)
  result.bass([0, 3], 4)

proc dance(): Track =
  ## 6 s: four bars of 3/4, one for each arrangement (scenes/dance.nim: hold 0.5, move 1.0).
  ## Each ball k lands at hold + 0.012 k + 0.7 into its bar and plays degree k of the scale.
  result = newTrack(6)
  for bar in 0 ..< 4:
    let t0 = bar.float * 1.5
    for k in 0 ..< 24:
      result.bell(t0 + 0.5 + 0.012 * k.float + 0.7, note(k div 2 - 2, 72) * (1 + 0.003 * (k mod 2).float), loud = 0.06, length = 1.2)
    result.jingle(t0, 0.09, seed = bar)
    result.jingle(t0 + 0.5, 0.05, seed = 10 + bar)
    result.jingle(t0 + 1.0, 0.05, seed = 20 + bar)
    for k in 0 ..< 3: result.pluck(t0 + 0.5 * k.float, note([0, 4, 4][k] + [0, 3, 1, 4][bar], 48), loud = if k == 0: 0.16 else: 0.07)

proc crystal(): Track =
  ## 6 s: a chime for each of the six crystals (one each half second up to 3 s, scenes/crystal.nim),
  ## two boings for the hops (3.0 and 3.6), and the notes falling back as it melts (5.5 to 6).
  result = newTrack(6)
  for s in 0 ..< 6: result.bell(0.5 * s.float, note(s * 2), loud = 0.22)
  result.bell(3.0, note(12), loud = 0.18, length = 2.5)
  result.bell(3.0, note(14), loud = 0.12, length = 2.5)
  result.boing(3.0); result.boing(3.6)
  for i in 0 ..< 5: result.bell(5.5 + 0.1 * i.float, note(10 - 2 * i), loud = 0.1)
  for i in 0 ..< 12: result.jingle(i.float * beat, 0.04, seed = 40 + i)
  result.bass([0, 3, 1], 4)

when isMainModule:
  let dir = if paramCount() > 0: paramStr(1) else: "."
  for (name, track) in [("title", title()), ("dance", dance()), ("crystal", crystal())]:
    var t = track
    writeWav(dir / name & ".wav", t.wrap)
    echo name, ".wav ", t.seconds, " s"
