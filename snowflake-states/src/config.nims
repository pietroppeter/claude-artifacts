# Dependencies from deps.sh (SNOWSTATES_DEPS, default ./deps).
import std/os
let deps = getEnv("SNOWSTATES_DEPS", thisDir() / "deps")
for d in ["tabelline", "nimib", "fusion", "markdown", "parsetoml", "jsony", "zippy", "nimaki", "regex", "unicodedb"]:
  switch("path", deps / d / "src")
switch("path", deps / "synthesis")     # Synthesis has no src/ folder
switch("hints", "off")
# The review mode, shared by the pages of this repository (shared/review/README.md).
switch("path", thisDir() / ".." / ".." / "shared" / "review")
