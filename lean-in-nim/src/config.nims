# Dependencies from deps.sh (MAGRO_DEPS, default ./deps).
import std/os
let deps = getEnv("MAGRO_DEPS", thisDir() / "deps")
for d in ["tabelline", "nimib", "fusion", "markdown", "parsetoml", "jsony", "bigints"]:
  switch("path", deps / d / "src")
switch("hints", "off")
# The review mode, shared by the pages of this repository (shared/review/README.md).
switch("path", thisDir() / ".." / ".." / "shared" / "review")
# magro, the kernel in Nim, and the toy front end (poc/)
switch("path", thisDir() / "poc")
