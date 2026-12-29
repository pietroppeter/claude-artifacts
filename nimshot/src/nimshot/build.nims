## Build a nimshot film and render it with Bloodshot.
##   nim e build.nims narry_film verify      (or: render, or: still f120)
## Needs BLOODSHOT (a Bloodshot 0.1 checkout, built once) and BLOOD_CC (clang-19, see ../cc19.sh).
import std/[os, strutils]

let args = commandLineParams()
let film = if args.len > 0: args[0] else: "narry_film"
let action = if args.len > 1: args[1] else: "verify"
let shot = getEnv("BLOODSHOT", "/tmp/src/bloodshot")
let here = thisDir()

# 1. The Nim film becomes a static library with the bloodshot_nf_* C functions.
exec "nim c --app:staticlib --noMain --mm:arc -d:release --hints:off " &
  "--nimcache:/tmp/nimshot-" & film & " -o:/tmp/libnimfilm.a " & here / film & ".nim"
exec "sudo cp /tmp/libnimfilm.a /usr/local/lib/libnimfilm.a"

# 2. The generic Blood player goes next to Bloodshot's own films, and Bloodshot links the library.
cpFile(here / "nimfilm.blood", shot / "src/examples/flagship/nimfilm.blood")
exec "touch " & shot / "src/examples/flagship/nimfilm.blood"   # relink against the new library
if "\"nimfilm\"" notin readFile(shot / "src/package.blood"):
  exec "cd " & shot & " && git apply " & here / "package.blood.patch"

# 3. Bloodshot checks, renders or takes stills.
case action
of "verify": exec "cd " & shot & " && ./scripts/bloodshot verify nimfilm"
of "render": exec "cd " & shot & " && ./scripts/bloodshot render nimfilm target/" & film & ".mp4"
of "still": exec "cd " & shot & " && ./target/nimfilm --stills target/" & film & " --at " & args[2]
else: echo "unknown action: ", action
