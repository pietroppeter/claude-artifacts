# Dependencies from deps.sh (NOC_DEPS, default ./deps).
import std/os
let deps = getEnv("NOC_DEPS", thisDir() / "deps")
for d in ["tabelline", "nimib", "p5nim", "fusion", "markdown", "parsetoml", "jsony", "zippy"]:
  switch("path", deps / d / "src")
switch("hints", "off")
# The review mode, shared by the pages of this repository (shared/review/README.md).
switch("path", thisDir() / ".." / ".." / "shared" / "review")
