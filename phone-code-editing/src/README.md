# phone-code-editing page sources

A survey of touch code editing UIs (select modes, structure editors, suggestion and checking while
typing) with candidate UI branches for the Nimony AoC app, in a [nimib](https://github.com/pietroppeter/nimib) page.

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r index.nim`
  (Nim 2.2, `libpcre3`). Then run the post-build tools of the repository's AGENTS.md.
- `lib/blocks.nim`: lede, short version, prompt bubble, notes, contents and chapter headings with a
  link back, candidate-branch cards, phone mock-ups (`nbMock`).
- `lib/style.nim`: every colour and rule (keycaps, selection blue, caret amber); system fonts only.
- The review mode is tabelline's, from `shared/review/` at the root of the repository (`config.nims`).
