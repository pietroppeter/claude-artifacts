## Builds everything the page shows, from this folder:   nim r make.nim [films]
## 1. each scene in scenes/ with `nim js` into ../out/<name>.mjs (an ES module: meta and build)
## 2. with `films`: renders each one headless with the claymation CLI into ../media/<name>.mp4 and a poster
## 3. the music (music.nim) into ../out/<name>.wav, and each film with its music into ../media/
## 4. the playground, app/play.nim, into ../play.js
## Needs Nim 2.4, narry (NARRY, default deps/narry/src from deps.sh) and a claymation checkout with `npm install` done
## in skills/claymation (CLAYMATION, default /tmp/ext/claymation).
import std/[os, osproc, strformat, strutils, sequtils, times, monotimes]

let
  here = currentSourcePath().parentDir
  narry = getEnv("NARRY", here / "deps" / "narry" / "src")
  clay = getEnv("CLAYMATION", "/tmp/ext/claymation") / "skills" / "claymation"
  outDir = here / ".." / "out"
  media = here / ".." / "media"

proc run(cmd: string, dir = here) =
  echo "  ", cmd
  let code = execCmd("cd " & quoteShell(dir) & " && " & cmd)
  doAssert code == 0, "failed: " & cmd

createDir outDir
createDir media
const scenes = [("title", 2.6), ("dance", 1.7), ("crystal", 4.0)]   # and the time of each poster
for (s, _) in scenes:
  run &"nim js --hints:off -d:release --path:{narry} -o:{outDir / s}.mjs scenes/{s}.nim"
if "films" in commandLineParams():
  var times = ""
  for (s, still) in scenes:
    let scene = outDir / s & ".mjs"
    let t0 = getMonoTime()
    run(&"node scripts/render.mjs {scene} --mp4 --out {outDir / s}", clay)
    times.add &"{s} {(getMonoTime() - t0).inMilliseconds}\n"
    run(&"node scripts/render.mjs {scene} --stats > {outDir / s}-stats.txt", clay)
    run(&"node scripts/render.mjs {scene} --still {still} --out {outDir / s}-poster", clay)
    run &"ffmpeg -y -loglevel error -i {outDir / s}-poster.png -q:v 4 {media / s}.jpg"
  writeFile(outDir / "film-times.txt", times)   # wall time of each film's render, in ms
# The music (music.nim), then each film with its music. The kit writes near-lossless video (crf 17),
# 7 MB for six seconds of grainy clay; crf 28 is a twentieth of it and looks the same on a phone.
run &"nim r -d:release --hints:off music.nim {outDir}"
for (s, _) in scenes:
  if fileExists(outDir / s & ".mp4"):
    run &"ffmpeg -y -loglevel error -i {outDir / s}.mp4 -i {outDir / s}.wav -map 0:v -map 1:a -c:v libx264 -crf 28 " &
        &"-preset slow -pix_fmt yuv420p -c:a aac -b:a 96k -shortest -movflags +faststart {media / s}.mp4"
# The launch film: the title twice, the dance, the crystal, one after another (20 s).
if fileExists(media / "title.mp4"):
  let list = outDir / "launch.txt"
  writeFile(list, ["title", "title", "dance", "crystal"].mapIt("file '" & media / it & ".mp4'").join("\n"))
  run &"ffmpeg -y -loglevel error -f concat -safe 0 -i {list} -c:v libx264 -crf 28 -preset slow -pix_fmt yuv420p " &
      &"-c:a aac -b:a 96k -movflags +faststart {media}/launch.mp4"
  run &"ffmpeg -y -loglevel error -i {media}/title.jpg -q:v 4 {media}/launch.jpg"
run &"nim js --hints:off -d:danger --path:{narry} -o:../play.js app/play.nim"
