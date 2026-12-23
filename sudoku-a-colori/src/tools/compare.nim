## The four readers side by side on the photo of the box, and on the same photo with the light
## changed, darkened, blurred or noisy: how many of the 81 holes each one gets right, with the
## board found again in the changed photo (first table) or with the corners of the clean photo.
## Run (from src/):  nim c -d:release -r tools/compare.nim assets/scatola.ppm  > data/compare.txt
import std/[os, strformat]
import ../lib/[vision, lab, modelRaw, modelWb]
import ppm

let changes* = [
  Change(name: "la foto com'è", gain: [1.0, 1.0, 1.0]),
  Change(name: "luce più calda", gain: temperature(1, 1)),
  Change(name: "luce più fredda", gain: temperature(-1, 1)),
  Change(name: "più buia", gain: temperature(0, 0.6)),
  Change(name: "più chiara", gain: temperature(0, 1.3)),
  Change(name: "mossa", gain: [1.0, 1.0, 1.0], blur: 4),
  Change(name: "rumore", gain: [1.0, 1.0, 1.0], noise: 25),
  Change(name: "buia, mossa e rumorosa", gain: temperature(0.3, 0.65), blur: 3, noise: 15)]

when isMainModule:
  let img = loadPpm(paramStr(1))
  loadNets(modelRawB64, modelWbB64)
  let clean = insetQuad(findBoard(img))
  for fixed in [false, true]:
    for ch in changes:
      let im = perturb(img, ch)
      let holes = if fixed: clean else: insetQuad(findBoard(im))
      var line = (if fixed: "fixed|" else: "found|") & ch.name
      for r in Reader: line.add "|" & $score(read(r, im, holes))
      echo line
