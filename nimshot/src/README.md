# nimshot page sources

Bloodshot films in Nim, Python and TypeScript, and the narry announcement scenes. A [nimib](https://github.com/pietroppeter/nimib)
page; tables by [tabelline](https://pietroppeter.github.io/tabelline/), diagrams by [nimaki](https://github.com/pietroppeter/nimaki).

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r -d:nimibQuiet index.nim` (Nim 2.2, `libpcre3`).
  `deps.sh` pins nimib, tabelline, nimaki and their dependencies into `$NIMSHOT_DEPS` (default `./deps`, not committed).
  It reads the Blood original from `../../blood-bloodshot/src/narry_snow.blood`.
- `lib/blocks.nim`, `lib/style.nim`: forked from blood-bloodshot (own palette: film night, teal and gold).
- `../narry_ops.mp4`, `../narry_ops_poster.jpg`, `../blood_nim_python.jpg`: the rendered scene, its poster, the four-language still.
- Bloodshot build recipe (clang-19, FFmpeg, wgpu): `blood-bloodshot/src/README.md`.
- Then run the post-build tools of AGENTS.md.

## nimshot, pyshot, tsshot

- `nimshot/`: the Nim library (`nimshot.nim`), two films (`narry_film.nim`, `narry_ops.nim`), the generic
  Blood player (`nimfilm.blood`), the one-line Bloodshot patch (`package.blood.patch`) and `build.nims`:
  `BLOODSHOT=/path/to/bloodshot BLOOD_CC=/path/to/cc19 nim e nimshot/build.nims narry_ops render`.
- `pyshot/`: `pyshot.nim` (nimpy module, `nim c --app:lib --mm:arc -d:release --path:../nimshot -o:pyshot.so`),
  `pybridge.nim` (staticlib that replaces libnimfilm.a and embeds Python), `shot.py`, `narry_title.py`.
  Run with `NIMSHOT_FILM=/abs/path/narry_title.py` set; pyshot.so must sit next to the film.
- Needs nimpy (github.com/yglukhov/nimpy, b95e7ca) on the path.
- `tsshot/`: `tsbridge.nim` (nimshot + QuickJS-ng in one staticlib: `nim c --app:staticlib --noMain --mm:arc -d:release
  --path:../nimshot -d:qjsDir=/path/to/quickjs -o:libnimfilm.a tsbridge.nim`), `tsshot.ts` (the typed API),
  `narry_title.ts`. Check with `tsc -p .`, bundle with `bun build narry_title.ts --format=iife --outfile=film.js`,
  run with `NIMSHOT_FILM=/abs/path/film.js`.
