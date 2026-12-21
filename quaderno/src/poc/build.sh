#!/bin/sh
# build the two JS clients, then the server and the static-site builder
set -e
mkdir -p build
nim js --hints:off -d:release -o:build/client.js src/client.nim
nim js --hints:off -d:release -o:build/editor.js src/ghedit.nim
nim c --hints:off -d:release --threads:on --mm:orc -o:build/quaderno src/server.nim
nim c --hints:off -d:release -o:build/qbuild src/build.nim
