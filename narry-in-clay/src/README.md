# narry-in-clay page sources

*narry, in clay* (29 Dec 2026): [claymation](https://github.com/fournarin/claymation), a three.js
clay kit, driven from Nim for a playful [narry](https://pietroppeter.github.io/narry/) announcement.
A [nimib](https://github.com/pietroppeter/nimib) page.

- `plastilina.nim`: the wrapper. `importjs` bindings for the kit (shapes, operators, pieces, text,
  eyes, hops) and `clayScene`, which writes the ES module's `meta` and `build` exports.
- `scenes/`: `title.nim`, `dance.nim`, `crystal.nim`, each compiled by `nim js` into a scene module.
  `snowballs.nim` (narry says where each ball goes) and `palette.nim` are shared.
- `app/play.nim`: the live playground, scene and page in one file, compiled to `../play.js`.
- `make.nim`: `nim r make.nim films` compiles the scenes into `../out/` (not committed), renders
  each with the claymation CLI into `../media/` (MP4 at crf 28 and a JPEG poster), and compiles the
  playground. Needs Nim 2.4, Node 22 and a claymation checkout with `npm install` done in
  `skills/claymation` (`CLAYMATION`, default `/tmp/ext/claymation`), at the commit in `../kit/COMMIT`.
- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r make.nim films &&
  nim r -d:release index.nim`, then run the post-build tools of the repository's AGENTS.md.
- `lib/`: blocks, style (snow and clay, in narry's colours) and table of contents. Review mode from `shared/review/`.

`../kit/` is claymation's `skills/claymation/assets/lib` and `stage/stage.js`, copied unchanged at
the commit in `../kit/COMMIT` (MIT, `../kit/LICENSE`): the npm release 1.6.0 has no `snow` light.
