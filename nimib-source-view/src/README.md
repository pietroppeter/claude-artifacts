# The page, inside out: a source view for nimib pages

`sh deps.sh` once (clones narry beside this folder and runs its setup; needs Nim 2.4), then from this folder:

    nim r build.nim && mv index.html ../index.html

- `lib/sourceview.nim`: the `sourceView` macro, which compiles a notebook as it is and counts the blocks around each top-level
  statement, and `svFinish`, which takes `nbSave`'s place: an HTML comment before each statement's blocks, the source map as JSON,
  the view's script and style.
- `lib/sourceview.js`, `lib/sourceview.css`: the view (page, source, follow, map, the inspector; five launchers).
- `lib/style.nim`: the look of the page, Vetrino; its header holds the way back to the index, the source view's eye and Bubble Star.
- `lib/icons.nim`: the icons drawn for the source view; A, the eye, is also in `lib/sourceview.js`.
- `index.nim`: the page; `build.nim`: the two lines that compile it watched.
- `../narry/index.html`: narry's post *A Mandelbrot set without a loop*, unchanged, built watched: put `narry-driver-svmandel.nim` in a narry
  checkout as `docs/devlog/svmandel.nim` and run `nim r -d:singleFile --path:<this folder>/lib docs/devlog/svmandel.nim` there.

After a change to `lib/sourceview.js` or `lib/sourceview.css`, `nim r narrycopy.nim` puts them in `../narry/index.html` too (and keeps its header at the top) without building narry again.
