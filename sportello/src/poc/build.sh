#!/bin/sh
# Build the page client (nim js), the demo page that uses it, and the server.
# Needs the page dependencies (sh ../deps.sh) and Mummy (nimble install mummy).
set -e
cd "$(dirname "$0")"
mkdir -p build seed
nim js --hints:off -d:release -o:build/sportello.js src/client.nim
nim r --hints:off -d:release demo.nim
nim c --hints:off -d:release --threads:on --mm:orc -o:build/sportello src/server.nim
