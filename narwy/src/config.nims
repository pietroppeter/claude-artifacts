# Dependencies from deps.sh (NARWY_DEPS, default ./deps).
import std/os
let deps = getEnv("NARWY_DEPS", thisDir() / "deps")
for d in ["tabelline", "nimib", "fusion", "markdown", "parsetoml", "jsony", "zippy", "nimaki", "regex", "unicodedb",
          "Datamancer", "Arraymancer", "seqmath", "nimblas", "nimlapack", "nanuq"]:
  switch("path", deps / d / "src")
for d in ["nimblas", "nimlapack"]: switch("path", deps / d)
switch("path", thisDir() / "lib")
switch("hints", "off")
switch("warnings", "off")
# The review mode, shared by the pages of this repository (shared/review/README.md).
switch("path", thisDir() / ".." / ".." / "shared" / "review")
