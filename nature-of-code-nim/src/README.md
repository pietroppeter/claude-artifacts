# nature-of-code-nim page sources

*The Nature of Code, in Nim* (24 Dec 2026): exploring a Nim port of Daniel Shiffman's book.
A [nimib](https://github.com/pietroppeter/nimib) page.

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r -d:release index.nim`
  (Nim 2.2.4, `libpcre` 8.x, e.g. `apt-get install libpcre3`). Then run the post-build tools of the
  repository's AGENTS.md.
- The six ported examples are `nbSketch` blocks in `index.nim`: p5nim code that nimib compiles to
  JS (`nbJsFromCode`). `sketches/noc.nim` (Vec and helpers) and `sketches/brain.nim` (the
  perceptron) import no p5, so the page build also runs them natively.
- `lib/p5sketch.nim`: an improved p5nim instance mode (the page's "rough edges" section), and
  `nbUseP5Sketches` / `nbSketch` in `lib/blocks.nim`: p5nim's nimib helpers, updated for nimib 0.4.
  Both are meant to go upstream into p5nim.
- `originals/`: the book's p5.js code the page shows, copied unchanged (CC BY-NC-SA 4.0, see its README).
- `deps.sh`: nimib, tabelline, p5nim at pinned commits. p5.js 1.11.13 loads from jsDelivr's npm mirror.
- `lib/`: blocks, style (a field-notebook theme) and table of contents.
- The review mode is tabelline's, from `shared/review/` at the root of the repository (`config.nims`).

The Nature of Code © 2024 Daniel Shiffman, published by No Starch Press® Inc., CC BY-NC-SA 4.0.
The sketches and the page are adaptations shared under the same licence.
