# loglines-nim page sources

*Loglines, the nimib way* (29 Dec 2026): Linus Lee's [loglines](https://thesephist.com/posts/loglines/)
and [Tabloid](https://github.com/thesephist/tabloid), the nimib way. A [nimib](https://github.com/pietroppeter/nimib) page.

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r -d:release index.nim`
  (Nim 2.2.4, `libpcre` 8.x, e.g. `apt-get install libpcre3`). Then run the post-build tools of the
  repository's AGENTS.md.
- `app/`: the three interactive parts, Nim compiled to JS by the page build (`nbApp` in
  `lib/blocks.nim`, each inlined in its own function scope): `loglines_app.nim` (stacked loglines
  on a canvas), `tabloid_app.nim` (the playground), `readwear.nim` (the scrollbar on the right).
- `lib/timeline.nim` (calendar, sun, tints, marks, snapping, sittings) and `lib/tabloid.nim` (the
  Tabloid interpreter) have no browser code: the build runs them natively, the apps in JS.
- `collect.nim` + `data/`: `nim r collect.nim <dir>` reads bare clones (`git clone --bare
  --filter=tree:0`) of the public, non-fork repositories of github.com/pietroppeter and writes
  `data/commits.tsv` (time, repo, who, message cut to 64 characters), `data/tags.tsv`, `data/repos.txt`.
- `lib/`: blocks, style (an almanac theme) and table of contents. Review mode from `shared/review/`.

Tabloid © 2020 Linus Lee, MIT licence; `lib/tabloid.nim` is a port of its `static/js/lang.js`, and
the factorial and Fibonacci examples come from its `static/js/main.js`.
