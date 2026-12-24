#!/bin/sh
# Fetches nimib, tabelline, p5nim and their dependencies at pinned commits into
# $NOC_DEPS (default ./deps, not committed); config.nims puts them on the path.
# Also fetches p5.js 1.11.13 (the page inlines it: artifacts block script CDNs).
set -e
here=$(cd "$(dirname "$0")" && pwd)
deps=${NOC_DEPS:-$here/deps}
mkdir -p "$deps"
while read -r name repo commit; do
  d="$deps/$name"
  if [ "$(git -C "$d" rev-parse HEAD 2>/dev/null)" != "$commit" ]; then
    rm -rf "$d" && git init -q "$d"
    git -C "$d" fetch -q --depth 1 "https://github.com/$repo" "$commit"
    git -C "$d" checkout -q FETCH_HEAD
  fi
done <<DEPS
tabelline pietroppeter/tabelline 47ba07b659481d408ad7be66e6bec7ef6b4c911f
nimib pietroppeter/nimib 7118b3a8fa112757b7d76ffcb5251a6478cbfcfd
p5nim pietroppeter/p5nim cee7207ba09dc5c090af18b8cc9e1e070fbc4aa6
fusion nim-lang/fusion 0b0a0273b8df860cd54e3fcca7bb4c617244ac77
markdown soasme/nim-markdown 5a7a7bafd1da23b25332316a7b888e6586f4177a
parsetoml NimParsers/parsetoml d297f5a81be2472905d367aa675dcbbca6e7a5d2
jsony treeform/jsony bb647e1ca21af25ffdc423bcb96feeeeae963ca2
zippy treeform/zippy c625c0cee926c30126493581b237aeb861d8849c
DEPS
if [ ! -f "$deps/p5.min.js" ]; then
  curl -sL https://registry.npmjs.org/p5/-/p5-1.11.13.tgz | tar xzf - -C "$deps" package/lib/p5.min.js
  mv "$deps/package/lib/p5.min.js" "$deps/p5.min.js" && rm -r "$deps/package"
fi
