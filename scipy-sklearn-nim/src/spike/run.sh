#!/bin/sh
# Runs the two spikes with Nimony and checked.nim with Nim 2, and writes their outputs next to them.
# NIMONY = path of the nimony binary (built with: nim c -r src/hastur/hastur build all).
# The page reads the .txt files; it does not need Nimony to build.
set -e
cd "$(dirname "$0")"
: "${NIMONY:?set NIMONY to the nimony binary}"
"$NIMONY" c -r arrayapi.nim 2>&1 | grep -v '^\[1\]' > arrayapi.nimony.txt
"$NIMONY" c checked.nim 2>&1 | grep -E '^checked.nim|^result' > checked.nimony.txt || true
cp checked.nim /tmp/checked_nim2.nim
nim c -r --hints:off --warnings:off /tmp/checked_nim2.nim > checked.nim2.txt 2>&1
{ echo "nimony $(git -C "$(dirname "$NIMONY")/.." log -1 --format='%h %cs')"; nim -v | head -1; } > VERSIONS.txt
rm -rf nimcache
