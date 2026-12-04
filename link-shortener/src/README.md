# link-shortener page sources

*A short link of one's own*: research for a link and paste shortener at link.pietroppeter.xyz,
in a [nimib](https://github.com/pietroppeter/nimib) page.

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r -d:release index.nim`
  (Nim 2.2, `libpcre3`). Then run the post-build tools of the repository's AGENTS.md.
  It makes a real `#s=` link of the Nimony AoC app with zippy, and compiles `widget.nim` and
  `worker.nim` with `nim js`.
- `linkcore.nim`: the design's rules (kinds, limits, who may create what, response headers), no I/O.
- `worker.nim`: a sketch of the service as a Cloudflare Worker in Nim, around `linkcore`. Compiles; not deployed.
- `widget.nim`: the share-link meter (deflate-raw + base64url in the browser).
- `lib/survey.nim` (the tools compared), `lib/blocks.nim`, `lib/style.nim` (a cloakroom ticket), `lib/toc.nim`.
- The review mode is tabelline's, from `shared/review/` at the root of the repository (`config.nims`).
