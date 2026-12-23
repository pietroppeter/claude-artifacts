# Dependencies from deps.sh (SUDOKU_DEPS, default ./deps).
import std/os
let deps = getEnv("SUDOKU_DEPS", thisDir() / "deps")
for d in ["tabelline", "nimib", "fusion", "markdown", "parsetoml", "jsony"]:
  switch("path", deps / d / "src")
switch("hints", "off")
switch("warnings", "off")
# The review mode (tabelline's): claude-artifacts shared/review, or REVIEW_DIR
switch("path", getEnv("REVIEW_DIR", thisDir() / ".." / ".." / "shared" / "review"))
