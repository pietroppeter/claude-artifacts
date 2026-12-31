#!/bin/sh
# Writes data/speed.tsv: the way, the median of seven runs in ms, the fastest. Run it with nothing else running.
set -e
nim c -d:release -o:/tmp/narwy-speed speed.nim
nim js -d:nodejs -d:release -o:/tmp/narwy-speed.js speed.nim
{ /tmp/narwy-speed; node /tmp/narwy-speed.js; } > data/speed.tsv
cat data/speed.tsv
