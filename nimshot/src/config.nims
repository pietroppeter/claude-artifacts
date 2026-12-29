# Dependencies from deps.sh (NIMSHOT_DEPS, default ./deps).
import std/os
let deps = getEnv("NIMSHOT_DEPS", thisDir() / "deps")
for d in ["tabelline", "nanuq", "nimib", "fusion", "markdown", "parsetoml", "jsony", "zippy", "regex", "unicodedb", "nimaki", "synthesis"]:
  switch("path", deps / d / "src")
switch("path", deps / "synthesis")     # Synthesis has no src/ folder
switch("hints", "off")
# The review mode, shared by the pages of this repository (shared/review/README.md).
switch("path", thisDir() / ".." / ".." / "shared" / "review")
