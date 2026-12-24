# nature-of-code-nim page sources

*The Nature of Code, in Nim* (24 Dec 2026): exploring a Nim port of Daniel Shiffman's book.
A [nimib](https://github.com/pietroppeter/nimib) page.

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r -d:release index.nim`
  (Nim 2.2.4, `libpcre` 8.x, e.g. `apt-get install libpcre3`). Then run the post-build tools of the
  repository's AGENTS.md.
- `sketches/`: the six ported examples, one Nim file each, compiled by the page build with
  `nim js -d:danger` against p5nim and inlined; `noc.nim` (Vec and helpers) and `brain.nim` (the
  perceptron) import no p5, so the page build also runs them natively.
- `originals/`: the book's p5.js code the page shows, copied unchanged (CC BY-NC-SA 4.0, see its README).
- `deps.sh`: nimib, tabelline, p5nim at pinned commits and p5.js 1.11.13 (inlined: artifacts block script CDNs).
- `lib/`: blocks, style (a field-notebook theme) and table of contents.
- The review mode is tabelline's, from `shared/review/` at the root of the repository (`config.nims`).

The Nature of Code © 2024 Daniel Shiffman, published by No Starch Press® Inc., CC BY-NC-SA 4.0.
The sketches and the page are adaptations shared under the same licence.
