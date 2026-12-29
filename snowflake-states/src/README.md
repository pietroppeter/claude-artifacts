# snowflake-states page sources

*Seven states, or 126,116?* (29 Dec 2026): mratsim's [Synthesis](https://github.com/mratsim/Synthesis)
explained, and narry's snowflake app ([narry 0.1](https://pietroppeter.github.io/narry/devlog/narry-0-1/))
modelled whole and model checked. A [nimib](https://github.com/pietroppeter/nimib) page.

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r -d:release index.nim`
  (Nim 2.2.4, `libpcre` 8.x, e.g. `apt-get install libpcre3`). Then run the post-build tools of the
  repository's AGENTS.md.
- `lib/states.nim`: a copy of narry's `docs/devlog/data/narry_0_1/states.nim` (narry `87bb22c`, MIT).
- `lib/snowmodel.nim`: the procs of narry's `app.nim` that change the app's state, without the DOM.
- `lib/bivio.nim`: a tiny explicit-state model checker (BFS, invariants, shortest counterexamples,
  "can still reach"). `lib/snowchecks.nim`: the eight rules.
- `lib/snowsynth.nim`: the snowflake table as a Synthesis machine (native only: on the JS backend
  Synthesis compiles but `{.goto.}` does not jump). `data/replay_generated.nim`: what
  `synthesize` wrote, from `nim c -d:debugSynthesis` on a file that imports it.
- `app/`: Nim compiled to JS by the build (`nbApp`): `water.nim` (the pot), `explorer.nim` (all
  states with three texts), `canvas.nim` (bindings).
- `lib/diagrams.nim` (SVG at build time), `lib/layout.nim`, `lib/style.nim` (a frosted blueprint
  theme), `lib/blocks.nim`, `lib/toc.nim`. Review mode from `shared/review/`.
- `data/replay.js`: Playwright steps that reproduce the hint glitch on the published narry page;
  `data/dup-hint.jpg` is its screenshot (cropped).
