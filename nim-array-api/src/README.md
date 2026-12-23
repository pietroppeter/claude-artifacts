# nim-array-api page sources

*An array for scientific Nim* (23 Dec 2026), the deep dive of the array section of
[scipy-sklearn-nim](../../scipy-sklearn-nim/). A [nimib](https://github.com/pietroppeter/nimib) page.

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r -d:release index.nim`
  (Nim 2.2 or 2.4, `libpcre` 8.x). Then run the post-build tools of the repository's AGENTS.md.
- `lib/`: blocks, style and table of contents, the same as scipy-sklearn-nim's (one series).
- `spike/`: one-file spikes that compile with both Nim 2.4 and Nimony. `NIM=<nim 2.4> NIMONY=<bin/nimony> sh spike/run.sh`
  writes `<file>.nim2.txt` and `<file>.nimony.txt`, which the page reads (it does not need Nimony to build).
- The review mode is tabelline's, from `shared/review/` at the root of the repository (`config.nims`).
- `staticlib/`: Arraymancer's float64 kernels as a static library linked from Nim 2 and Nimony.
  `NIM=<nim 2.4> NIMONY=<bin/nimony> sh staticlib/build.sh` (needs `nimble install arraymancer`,
  libblas and liblapack) writes `results.txt` and `out_*.txt`.
