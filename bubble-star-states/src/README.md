# Bubble Star, walked with bivio

- `cases/bubble.nim`: the bar of Bubble Star as a bivio machine, at commits b155c3b (`first = true`) and a3e01ac; the rules.
- `walk.nim`: prints the rules and the shortest way to each broken one; with a folder, writes the states and moves as JSON.
- `replay.mjs`: makes every move in the real Bubble Star (Playwright) and compares the bar and the microphone.
- `checked.md`: what the last replay said. `../media/`: the bar in Chromium at the size of an iPhone.
- `lib/bivio.nim` is app-states-nim's, unchanged; `app/explorer.nim` too, but for the bar drawn as boxes.

Build: `sh deps.sh && nim r -d:release index.nim`, then the tools in AGENTS.md. Replay, one part in four:

    nim r -d:release walk.nim OUT && node replay.mjs PATH_TO_BUBBLE_STAR OUT/iphone.json 0 4
