# quaderno page sources

*quaderno: a wiki that is just a repo*: how to edit a git repo of markdown files from a web page,
client only or with a small Nim server, in a [nimib](https://github.com/pietroppeter/nimib) page.

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r -d:release index.nim`
  (Nim 2.2, `libpcre3`). Then run the post-build tools of the repository's AGENTS.md.
  It runs the CRDT tests (C and JS backends) and compiles `playground.nim` with `nim js`.
- `playground.nim`: the two-editor CRDT playground of the page.
- `lib/blocks.nim`, `lib/style.nim` (a squared exercise book), `lib/toc.nim`.
- `poc/`: the proof of concept, its own small project (see the page's "The POC" section):
  `src/` (crdt, render, server, client, ghedit, build), `tests/` (CRDT convergence in Nim;
  Playwright scripts `collab.js`, `static.js` with the GitHub stand-in `mockgh.js`),
  `Dockerfile`, `start.sh`, `disco.json`, `examples/pages.yml`, `example-wiki/`.
  Build: `nimble install mummy markdown && cd poc && sh build.sh`.
- The review mode is tabelline's, from `shared/review/` at the root of the repository (`config.nims`).
