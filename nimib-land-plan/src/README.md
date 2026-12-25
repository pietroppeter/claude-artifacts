# nimib-land-plan page sources

*nimib-land, going wild* (24 Dec 2026): a sketch of nimib-land's governance, to discuss with Hugo.
A [nimib](https://github.com/pietroppeter/nimib) page.

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r -d:release index.nim`
  (Nim 2.2 or 2.4, `libpcre` 8.x). Then run the post-build tools of the repository's AGENTS.md.
- `lib/`: blocks, style and table of contents, from nim-array-api's, restyled for the sea.
- `hero.svg`: the drawing at the top.
- The review mode is tabelline's, from `shared/review/` at the root of the repository (`config.nims`).
