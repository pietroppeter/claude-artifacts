# blood-bloodshot page sources

Blood (Kit Langton's agent-built systems language), where its ideas come from (Unison, ZIO and Effect), the best takes,
what Nim can learn, Unison's big idea on Nimony's NIF, and Bloodshot (its code-first film studio) built and run in a
Linux cloud container, with a snowy title film for narry. A [nimib](https://github.com/pietroppeter/nimib) page;
tables by [tabelline](https://pietroppeter.github.io/tabelline/).

- `index.nim`: the page, writes `../index.html`. Build: `sh deps.sh && nim r -d:nimibQuiet index.nim` (Nim 2.2, `libpcre3`).
  `deps.sh` pins nimib, tabelline and their dependencies into `$BLOOD_DEPS` (default `./deps`, not committed).
- `lib/blocks.nim`: the page's blocks (chapters, notes, figures, `nbBlood`: build-time highlighting for Blood and other
  non-Nim snippets); `lib/style.nim`: every colour and rule. The review mode is `shared/review/` (`config.nims`).
- `narry_snow.blood`: the film. Put it in a [Bloodshot](https://github.com/anomalyco/bloodshot) checkout at
  `src/examples/flagship/` and run `./scripts/bloodshot render narry_snow target/narry_snow.mp4`. On Ubuntu 24.04:
  apt `clang-19 glslc libavcodec-dev libavformat-dev libavutil-dev libswscale-dev libharfbuzz-dev libfribidi-dev
  libexif-dev libglu1-mesa-dev libicu-dev mesa-vulkan-drivers`, wgpu-native v29.0.1.1 unzipped into `~/.local/opt/wgpu-29`,
  and `BLOOD_CC=cc19.sh` (clang-19 with `-Wno-incompatible-function-pointer-types`, for FFmpeg 6.1). The page passes
  `--no-verify` for one leftover "jiggle" finding.
- `../narry_snow.mp4`, `../narry_poster.jpg`, `../cup.jpg`: the rendered film, its poster frame, a Celadon still.
- Then run the post-build tools of AGENTS.md.

## nimshot and pyshot (films in Nim and Python)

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
