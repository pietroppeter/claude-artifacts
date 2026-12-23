# scipy-sklearn-nim page sources

*SciPy and scikit-learn in Nim: how much work?* (23 Dec 2026). A [nimib](https://github.com/pietroppeter/nimib) page.

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r -d:release index.nim`
  (Nim 2.2 or 2.4, `libpcre` 8.x). Then run the post-build tools of the repository's AGENTS.md.
- `lib/blocks.nim`, `lib/style.nim` (lab notebook: graph paper, SciPy blue, scikit-learn orange), `lib/toc.nim`.
- `count/loc.nim`: counts lines by top-level module (Python code without docstrings and comments,
  compiled sources, tests). `count/scipy.tsv` and `count/sklearn.tsv` are its output on shallow
  clones of `main` of 23 Dec 2026: `nim r -d:release count/loc.nim <clone>/scipy > count/scipy.tsv`.
- `spike/`: the array API spike for Nimony (`arrayapi.nim`) and the checked-generics example
  (`checked.nim`). `NIMONY=<path to bin/nimony> sh spike/run.sh` runs them and writes the `.txt`
  outputs the page reads (Nimony is not needed to build the page).
- The review mode is tabelline's, from `shared/review/` at the root of the repository (`config.nims`).
