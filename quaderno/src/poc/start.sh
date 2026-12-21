#!/bin/sh
# clone the wiki repo into the persistent volume on first start
set -e
if [ ! -d "$QUADERNO_REPO/.git" ]; then
  git clone "$QUADERNO_GIT_URL" "$QUADERNO_REPO"   # e.g. https://<token>@github.com/you/wiki
fi
exec quaderno
