# sudoku-a-colori

Il sudoku a colori (la tavola di legno di Tiger) in una pagina [nimib](https://github.com/pietroppeter/nimib):
la tavola da giocare, il controllo della partenza, i suggerimenti spiegati, il generatore, e la fotocamera
che legge la tavola con un lettore classico e con una piccola rete neurale int8. Tutto Nim, tutto nel browser.

- `index.nim`: la pagina, scrive `../index.html`. Build: `sh deps.sh && nim r index.nim` (Nim 2.2, `libpcre3`;
  il modo revisione viene da claude-artifacts `shared/review`, o da `REVIEW_DIR`).
- `lib/colorsudoku.nim` regole, risolutore, aiuti, generatore; `lib/vision.nim` lettore classico;
  `lib/neural.nim` la rete (float e int8); `lib/lab.nim` i lettori e i cambi di luce; `lib/app.nim` il gioco
  (compilato con `nim js` mentre si costruisce la pagina); `lib/modelRaw.nim`, `lib/modelWb.nim` i pesi int8.
- `tools/train.nim`: addestra le reti (`MODE=raw` o `MODE=wb`), `nim c -d:release -r tools/train.nim assets/empty.ppm assets/scatola.ppm`;
  con `SHEET=prefisso` scrive solo le immagini dei ritagli. `tools/compare.nim assets/scatola.ppm > data/compare.txt`: la tabella del confronto.
- `assets/*.ppm`: le due foto convertite una volta in PPM (così i tool non hanno bisogno di librerie di immagini).
- Digits: `lib/digits.nim` reads a sudoku with digits (grid blob, homography, ink maps, template matching or the
  network of `lib/modelDigits.nim`). Training cells: `node tools/digitcells.js data/digitcells.bin 30000` (Chromium
  draws them with 17 fonts; not committed), then `nim c -d:release -r tools/train_digits.nim data/digitcells.bin
  assets/digits-screen.ppm assets/digits-photo.ppm`. `tools/nettrain.nim` is the training shared by both networks.
- `lib/drag.nim`: declarative dragging of the pegs (after the declarative-dragging-nim page).
