#!/bin/sh
# Build a locally patched Nim 2.2.4 that can list implicit string copies.
# usage: sh build.sh /path/to/nim-2.2.4-source   (a git checkout or the release tarball)
set -e
here=$(cd "$(dirname "$0")" && pwd)
cd "$1"
patch -p1 < "$here/stringcopy.patch"
nim c -d:release --hints:off -o:bin/nim_patched compiler/nim.nim
echo "built $1/bin/nim_patched; try: bin/nim_patched c --hint:StringCopy:on $here/parrot.nim"
