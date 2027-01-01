#!/bin/sh
# Shell, not Nim: it only starts other programs. Clones narry beside this file (its pages' deps.lock
# pins nimib, tabelline, nimaki...) and runs its setup without Nimony.
set -eu
cd "$(dirname "$0")"
[ -d narry ] || git clone -q https://github.com/pietroppeter/narry narry
sh narry/tools/setup.sh --no-nimony
