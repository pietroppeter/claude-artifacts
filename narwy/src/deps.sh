#!/bin/sh
# Fetches nanuq, Datamancer, nimib, tabelline, nimaki and their dependencies at pinned commits into
# $NARWY_DEPS (default ./deps, not committed); config.nims puts them on the path.

set -e
here=$(cd "$(dirname "$0")" && pwd)
deps=${NARWY_DEPS:-$here/deps}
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
fusion nim-lang/fusion 0b0a0273b8df860cd54e3fcca7bb4c617244ac77
markdown soasme/nim-markdown 5a7a7bafd1da23b25332316a7b888e6586f4177a
parsetoml NimParsers/parsetoml d297f5a81be2472905d367aa675dcbbca6e7a5d2
jsony treeform/jsony bb647e1ca21af25ffdc423bcb96feeeeae963ca2
zippy treeform/zippy c625c0cee926c30126493581b237aeb861d8849c
regex nitely/nim-regex a0f1df6a6512340df9ababe59f55140c94a2200f
unicodedb nitely/nim-unicodedb b70aac15a3fdc7647997bd6cd10bccd8b2c00e54
nimaki pietroppeter/nimaki 0b210ad9d906fe0e39ac98a0926746001d63f952
nanuq pietroppeter/nanuq dae8ec2dfa4b2a9439877adcd570e6168f532270
Datamancer SciNim/Datamancer ea8fa6cacd158b7e2ff9116521e0a5ee3aadc7d2
Arraymancer mratsim/Arraymancer 544515d3f66d213d4044cf1de7d8582eb0c656da
seqmath Vindaar/seqmath 74767bc93d5ef460a607c5224df82237cdb39ac5
nimblas andreaferretti/nimblas 93ffdd705496990983eefa0507d52f6a6c533ca7
nimlapack andreaferretti/nimlapack 231430b3d2156f5cbe8fe16bb8967cd9a93964c5
DEPS
