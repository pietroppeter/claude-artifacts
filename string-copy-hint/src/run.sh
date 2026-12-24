#!/bin/sh
# Writes data/: what the patched compiler (build.sh) says about the two parrots, and what they print.
# usage: sh run.sh /path/to/patched/nim-source   (the folder build.sh patched)
set -e
here=$(cd "$(dirname "$0")" && pwd)
nimp="$1/bin/nim_patched"
mkdir -p "$here/data" /tmp/sch
for f in parrot parrot_quiet; do
  "$nimp" c --skipParentCfg --hint:StringCopy:on --nimcache:/tmp/sch/cache-$f -o:/tmp/sch/$f "$here/parrot/$f.nim" 2>&1 \
    | grep '\[StringCopy\]' | sed "s|^$here/parrot/||" > "$here/data/$f.hints.txt" || true
  SNACK=cracker /tmp/sch/$f > "$here/data/$f.out.txt"
done
"$nimp" -v | head -1 > "$here/data/nim_version.txt"
wc -l "$here"/data/*.hints.txt
