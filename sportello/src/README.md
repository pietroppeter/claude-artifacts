# sportello page sources

*sportello: a page that talks back*: agent-connected review for nimib, after artifacts.boo, in a
[nimib](https://github.com/pietroppeter/nimib) page.

- `index.nim`: the page, writes `../index.html`. Build (Nim 2.2, `libpcre3`):
  `sh deps.sh && (cd poc && nimble install mummy && sh build.sh) && nim r -d:release index.nim`,
  then the post-build tools of the repository's AGENTS.md. The page inlines `poc/build/sportello.js`.
- `lib/blocks.nim`: `nbDecide`, `nbAsk`, `nbSportello`, and the page's own blocks; `lib/style.nim`
  (an Italian post office counter); `lib/toc.nim`.
- `poc/`: the proof of concept (see `poc/README.md`): server, MCP, client, demo page, tests.
- `data/`: what the tests printed and a sample of the event log, `shots/`: e2e screenshots (both
  read by the page). Regenerate them with the commands in `poc/README.md`.
- The review mode is tabelline's, from `shared/review/` at the root of the repository (`config.nims`).
- As a claude.ai artifact the page declares the `comments` capability: taps go to Claude as comments.
  Without it (GitHub Pages, a file) the page keeps notes to copy, so it has no runtime dependency on claude.ai.
