# Dependencies from deps.sh (CLAY_DEPS, default ./deps): the page's, and narry for the scenes.
import std/os
let deps = getEnv("CLAY_DEPS", thisDir() / "deps")
for d in ["narry", "tabelline", "nimib", "fusion", "markdown", "parsetoml", "jsony", "zippy"]:
  switch("path", deps / d / "src")
switch("hints", "off")
# The review mode, shared by the pages of this repository (shared/review/README.md).
switch("path", thisDir() / ".." / ".." / "shared" / "review")
