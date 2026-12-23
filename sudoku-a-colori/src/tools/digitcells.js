// Draws the training cells for the digit network with the fonts of this machine: one 48×48
// grey cell per sample (a digit 1-9, or 0 = an empty cell), with bits of grid line at the
// edges, like a cell cut out of a sudoku. Run with Node + Playwright (Chromium does the
// font rendering, the one thing Nim has no library for here):
//   node tools/digitcells.js data/digitcells.bin 30000
// Output: N records of 1 label byte + 48*48 grey bytes. Fonts of the test images (Inter) are
// left out on purpose.
const { chromium } = require('playwright');
const fs = require('fs');
const [out, nStr] = process.argv.slice(2);
const N = parseInt(nStr || '30000');
const fonts = ['DejaVu Sans', 'DejaVu Serif', 'DejaVu Sans Mono', 'FreeSans', 'FreeSerif', 'FreeMono',
  'Liberation Sans', 'Liberation Serif', 'Liberation Mono', 'Carlito', 'Caladea', 'Bitstream Charter',
  'Courier 10 Pitch', 'JetBrains Mono', 'IPAGothic', 'WenQuanYi Zen Hei', 'Loma'];
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage();
  await p.setContent('<canvas id="c" width="48" height="48"></canvas>');
  const chunks = [];
  for (let done = 0; done < N; done += 2000) {
  const n = Math.min(2000, N - done);
  const data = await p.evaluate(({ N, fonts }) => {
    const c = document.getElementById('c').getContext('2d', { willReadFrequently: true });
    const S = 48, buf = new Uint8Array(N * (1 + S * S));
    const r = (a, b) => a + Math.random() * (b - a);
    for (let k = 0; k < N; k++) {
      const label = Math.random() < 0.15 ? 0 : 1 + Math.floor(Math.random() * 9);
      const bg = r(170, 255), ink = r(0, Math.max(10, bg - 120));
      c.fillStyle = `rgb(${bg},${bg},${bg})`; c.fillRect(0, 0, S, S);
      // grid lines at the edges (the cell is cut a little off, so lines can be inside)
      c.fillStyle = `rgb(${ink},${ink},${ink})`;
      for (const side of [0, 1, 2, 3]) {
        if (Math.random() < 0.15) continue;
        const t = r(1, 4.5), o = r(-3, 3.5);
        if (side === 0) c.fillRect(0, o, S, t);
        if (side === 1) c.fillRect(0, S - o - t, S, t);
        if (side === 2) c.fillRect(o, 0, t, S);
        if (side === 3) c.fillRect(S - o - t, 0, t, S);
      }
      if (label > 0) {
        const f = fonts[Math.floor(Math.random() * fonts.length)];
        const w = Math.random() < 0.35 ? 'bold ' : '';
        const size = r(22, 38);
        c.font = `${w}${size}px "${f}"`;
        c.textAlign = 'center'; c.textBaseline = 'middle';
        c.fillText(String(label), S / 2 + r(-4, 4), S / 2 + r(-3, 4));
      }
      const px = c.getImageData(0, 0, S, S).data;
      const o = k * (1 + S * S);
      buf[o] = label;
      for (let i = 0; i < S * S; i++) buf[o + 1 + i] = px[i * 4];
    }
    let s = ''; for (let i = 0; i < buf.length; i++) s += String.fromCharCode(buf[i]);
    return btoa(s);
  }, { N: n, fonts });
  chunks.push(Buffer.from(data, 'base64'));
  }
  fs.writeFileSync(out, Buffer.concat(chunks));
  await b.close();
  console.log('wrote', N, 'cells to', out);
})();
