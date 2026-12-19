# hire-me-nimony-vs-rattle page sources

A light, fair evaluation of [anthropics/rattle issue #36](https://github.com/anthropics/rattle/issues/36), where Araq
(Andreas Rumpf) says Nimony does "the same" as Anthropic's Rattle in 300,000 lines, not 13 million.

- `body.html`: the article. `style.css`: the fight-poster look. `widgets.js`: the line-count bars, a toy prover for
  facts of the shape `a <= b + c` (the shape Nimony's `inferle.nim` uses), and the ladder of claims.
- `build.py`: writes `../index.html`, with the contents list made from the headings. Then run the post-build tools of AGENTS.md.
- Line counts were measured on 19 Dec 2026 from shallow clones: Rattle at `3237c149` (all files, by folder and
  extension, with `git cat-file --batch | wc -l`), Nimony at `351eb04` (`.nim` files in `src/` and `lib/`).
