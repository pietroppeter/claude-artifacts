# yamly page sources

*yamly, a sweet little yaml*: where [yamly](https://github.com/pietroppeter/yamly) stands
(21 Dec 2026), strictyaml compared, every YAML library in the Nim ecosystem, sketches for front
matter and error messages, and what "finished" could mean. A [nimib](https://github.com/pietroppeter/nimib) page.

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r -d:release index.nim`
  (Nim 2.2, `libpcre3`). Then run the post-build tools of the repository's AGENTS.md.
  Its code blocks run yamly (pinned in `deps.sh` at the merge of yamly PR #2).
- `lib/blocks.nim`, `lib/style.nim` (candy), `lib/toc.nim`.
- `compare/`: the same nine documents (`yamlcases.nim`) read by yamly, NimYAML and openparser
  (`run_*.nim`, outputs `*.tsv`), and three error messages each (`err_*.nim`, `err_*.txt`).
  The page reads the outputs; `VERSIONS` says which commits and how to run them again.
- The review mode is tabelline's, from `shared/review/` at the root of the repository (`config.nims`).
