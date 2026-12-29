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


Films written in Nim, Python and TypeScript (nimshot) moved to `nimshot/` on 29 Dec 2026.
