# Moves, rules and pictures

A nimib page: what helps to reason about an app's states, as bivio, a tiny Nim framework, on three cases.

- `lib/bivio.nim`: `Machine[S]` (start, key, moves, rules, views, show), `walk`, `judge`, `labelsTo`, `picture`, `mermaid`, `tour`.
- `cases/`: `turnstile.nim` (classic / credit), `search.nim` (first try / latest reply only), `snowflake.nim` (narry post / home page, from narry `87bb22c`).
- `app/explorer.nim`: one explorer for every `.bv[data-machine]` box, Nim compiled to JS; it lights the nimaki SVGs drawn at build time.
- `lib/style.nim`: the signal-box theme.

Build (Nim 2.2, `apt-get install libpcre3` for nimib):

    sh deps.sh            # into $APPSTATES_DEPS, default ./deps
    nim r -d:release index.nim   # writes ../index.html
    cd ../.. && python3 tools/codeblocks.py && python3 tools/backlink.py && node tools/phonecheck.js app-states-nim/index.html
