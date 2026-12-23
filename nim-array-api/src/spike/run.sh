#!/bin/sh
# Compiles and runs every spike with Nim 2 (NIM, default nim) and Nimony (NIMONY), and writes
# each output next to it as <file>.<compiler>.txt. The page reads the .txt files: it does not
# need either compiler beyond the one that builds the page.
# NIMONY = path of bin/nimony (git clone nim-lang/nimony && nim c -r src/hastur/hastur build all)
set -e
cd "$(dirname "$0")"
: "${NIMONY:?set NIMONY to the nimony binary}"
NIM=${NIM:-nim}
for f in arrayapi callsite capabilities notraced alias bug; do
  "$NIM" c -r --hints:off --warnings:off $f.nim > $f.nim2.txt 2>&1 || true
  "$NIMONY" c -r $f.nim 2>&1 | grep -v -E '^\[[0-9]+\]|^nifmake|^FAILURE' > $f.nimony.txt || true
  rm -f $f
done
# an error message of Nim 2 starts with the absolute path of this folder: keep the file name only
sed -i "s|$(pwd)/||g" *.nim2.txt
{ echo "nimony $(git -C "$(dirname "$NIMONY")/.." log -1 --format='%h %cs')"; "$NIM" -v | head -1; } > VERSIONS.txt
rm -rf nimcache
