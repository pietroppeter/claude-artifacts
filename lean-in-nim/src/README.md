# lean-in-nim page sources

*Lean, from the inside (and in Nim)*: where Lean's kernel, elaborator and tactics sit, how much
of Lean 4 is C++, the Lean Kernel Arena, and what a port to Nim would look like, in a
[nimib](https://github.com/pietroppeter/nimib) page.

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r -d:release index.nim`
  (Nim 2.2, `libpcre3`). Then run the post-build tools of the repository's AGENTS.md.
  It runs magro on the Lean Kernel Arena's hand-made test files and on lean4export's
  `Nat.add_succ` example (both fetched by `deps.sh` at pinned commits), and compiles
  `poc/widget.nim` with `nim js` for the playground.
- `poc/magro/`: **magro**, a small Lean 4 kernel in Nim: `expr.nim` (levels, terms), `env.nim`
  (reader of the export format 3.0/3.1), `check.nim` (infer, whnf, isDefEq), `decls.nim`
  (declarations, inductive types with recursor re-derivation, quotients), `writer.nim` (writes the
  export format), `pp.nim` (printing). `poc/magro.nim` is the command line, with the Arena's exit
  codes: `nim c -d:release poc/magro.nim && poc/magro file.ndjson` (0 accept, 1 reject, 2 decline).
- `poc/tactics.nim`: a toy front end (parser, elaborator with unification, metavariables,
  tactics `intro`, `apply`, `exact`, `assumption`, `auto`, `cheat`) whose proofs magro checks.
- `poc/widget.nim`: the playground, the front end and magro compiled to JavaScript.
- `tools/census.nim`: line counts of a Lean 4 checkout into `data/census.json` (committed).
- `lib/blocks.nim`, `lib/style.nim` (squared paper, the kernel's three verdicts as colours).
- The review mode is tabelline's, from `shared/review/` at the root of the repository (`config.nims`).
