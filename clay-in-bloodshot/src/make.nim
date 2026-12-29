## Build everything the page shows, from this folder:  nim r make.nim [renders]
##   1. argilla (native Nim) sculpts the snowball with each knob turned on in turn, and three boil frames: ../out/*.obj
##   2. with `renders`: Bloodshot path-traces each mesh (bloodshot/clayball.blood, 960 x 540, and the hero at 1080p),
##      and the claymation kit renders the same ball in three.js (oneball.nim): ../out/*.png, with times in ../out/times.txt
##   3. always: ffmpeg makes the page's media/ (JPEGs, the side by side, the boil loop) from ../out
## Needs: Nim 2.4, a Bloodshot checkout set up (BLOODSHOT, default /tmp/ext/bloodshot; BLOOD_CC for clang-19),
## a claymation checkout with `npm install` (CLAYMATION, default /tmp/ext/claymation), ffmpeg.
import std/[os, osproc, strformat, strutils, monotimes, times]

let
  here = currentSourcePath().parentDir
  outDir = here.parentDir / "out"
  media = here.parentDir / "media"
  bloodshot = getEnv("BLOODSHOT", "/tmp/ext/bloodshot")
  claymation = getEnv("CLAYMATION", "/tmp/ext/claymation") / "skills" / "claymation"
  narry = getEnv("CLAY_DEPS", here / "deps") / "narry" / "src"
  renders = "renders" in commandLineParams()

proc run(cmd: string, dir = here, env: seq[(string, string)] = @[]): float =
  ## Run a command, stop on failure, return its wall time in seconds.
  var prefix = ""
  for (k, v) in env: prefix.add &"{k}={quoteShell(v)} "
  let t = getMonoTime()
  let (output, code) = execCmdEx(&"cd {quoteShell(dir)} && {prefix}{cmd}")
  if code != 0:
    echo output
    quit &"failed: {cmd}"
  (getMonoTime() - t).inMilliseconds.float / 1000

createDir outDir
createDir media

# 1. The knobs, one at a time: lumps, dents, prints (argilla.nim's command line: out lumps dents prints seed boil).
discard run(&"nim c --hints:off -d:release --path:{narry} -o:{outDir / \"argilla\"} argilla.nim")
const knobs = [("plain", "0 0 0"), ("lumps", "0.02 0 0"), ("dents", "0.02 4 0"), ("full", "0.02 4 5"),
               ("boil1", "0.02 4 5 7 1"), ("boil2", "0.02 4 5 7 2")]
var took: seq[string]
for (name, args) in knobs:
  let s = run(&"{outDir / \"argilla\"} {outDir / name}.obj {args}")
  took.add &"sculpt-{name} {s:.1f}"

if renders:
  # 2. Bloodshot finds a film by its short name in its own tree: put the player there (touched, so it relinks).
  copyFile(here / "bloodshot" / "clayball.blood", bloodshot / "src" / "examples" / "flagship" / "clayball.blood")
  let cc = getEnv("BLOOD_CC", "")
  proc shot(name, obj: string, small = true, sss = true): float =
    var env = @[("CLAY_OBJ", outDir / obj & ".obj"), ("CLAY_SMALL", if small: "1" else: "0"), ("CLAY_SSS", if sss: "1" else: "0")]
    if cc != "": env.add ("BLOOD_CC", cc)
    run(&"./scripts/bloodshot frame clayball f30 {outDir / name}.png", bloodshot, env)
  discard shot("warmup", "plain")      # the first run compiles the player: not counted
  for (name, _) in knobs:
    took.add &"bloodshot-{name} {shot(name, name):.1f}"
    writeFile(outDir / "times.txt", took.join("\n") & "\n")   # as it goes
  took.add &"bloodshot-nosss {shot(\"nosss\", \"full\", sss = false):.1f}"
  took.add &"bloodshot-hero {shot(\"hero\", \"full\", small = false):.1f}"
  # The same snowball in three.js, through the plastilina wrapper of the narry-in-clay page.
  discard run(&"nim js --hints:off -d:release --path:{narry} -o:{outDir / \"oneball.mjs\"} oneball.nim")
  let mjs = outDir / "oneball.mjs"
  let three = run(&"node scripts/render.mjs {mjs} --still 0.5 --out {outDir / \"threejs\"}", claymation)
  took.add &"threejs-still {three:.1f}"
  writeFile(outDir / "times.txt", took.join("\n") & "\n")

# 3. Media: JPEGs at 960 wide, the boil loop (three poses on twos, 12 a second), the side by side.
for name in ["plain", "lumps", "dents", "full", "nosss", "boil1", "boil2", "hero", "threejs"]:
  discard run(&"ffmpeg -y -loglevel error -i {outDir / name}.png -vf scale=960:-2 -q:v 3 {media / name}.jpg")
writeFile(outDir / "boil.txt", block:
  var s = ""
  for i in 0 ..< 12:
    for f in ["full", "boil1", "boil2"]: s.add &"file '{outDir / f}.png'\nduration {1/12:.4f}\n"
  s)
discard run(&"ffmpeg -y -loglevel error -f concat -safe 0 -i {outDir / \"boil.txt\"} -vf scale=960:-2,fps=24,format=yuv420p " &
            &"-c:v libx264 -crf 26 -movflags +faststart {media / \"boil.mp4\"}")
copyFile(media / "full.jpg", media / "boil.jpg")
echo "done: ", media
