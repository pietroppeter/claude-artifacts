# quick: compile one scene and render a still.  sh r.sh title 2.6
set -e
here=$(cd "$(dirname "$0")" && pwd)
PATH=$HOME/.local/nim/bin:$PATH nim js --hints:off -d:release --path:/tmp/ext/narry/src -o:$here/../out/$1.mjs $here/scenes/$1.nim
cd /tmp/ext/claymation/skills/claymation && node scripts/render.mjs $here/../out/$1.mjs --still ${2:-1} --out $here/../out/$1 "${@:3}" 2>&1 | tail -3
