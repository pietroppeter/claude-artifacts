# A narwhal, a bear and a wizard

A nimib page about narwy, a proof of concept: one dataframe interface for Nim, over nanuq, Datamancer and a backend of its own.

- `lib/narwy.nim`, `lib/narwy/core.nim`: narwy and its own engine (only Nim's standard library; C and JS).
- `lib/narwy/nanuq.nim`, `lib/narwy/datamancer.nim`: the two bridges.
- `lib/questions.nim`, `lib/programs.nim`: the penguin questions and the random programs; the page and `answers.nim` share them.
- `answers.nim`: asks nanuq and Datamancer, checks that all three agree, writes `data/answers.json`. It also runs the programs of `shop/`.
- `speed.nim`, `handq.nim`, `speed.sh`: the times (`data/speed.tsv`).
- `app/counter.nim`: the three figures, Nim compiled to JS. `lib/hero.nim`: the drawing. `lib/style.nim`: the look.

Build (Nim 2.4; `apt-get install libpcre3` for nimib; `NARWY_DEPS` says where the dependencies go, default `./deps`):

    sh deps.sh
    nim r -d:release answers.nim 5000   # only after a change to narwy (nanuq needs Rust or its ready-made library)
    sh speed.sh                         # only to measure again
    nim r -d:release index.nim          # writes ../index.html
    cd ../.. && python3 tools/codeblocks.py && python3 tools/backlink.py && node tools/phonecheck.js narwy/index.html
