## The share-link meter of the page, compiled with `nim js`: it deflates the text in the box the
## way the Nimony AoC app does for `#s=` links (deflate-raw, then base64url), and draws how long
## that link is next to the short links of the proposed design.
import std/[dom, asyncjs, strformat, math]

proc deflateB64url(s: cstring): Future[cstring] {.importjs: """(async (s) => {
  const z = new Response(new Blob([new TextEncoder().encode(s)]).stream()
    .pipeThrough(new CompressionStream('deflate-raw')));
  const b = new Uint8Array(await z.arrayBuffer());
  let t = ''; for (const x of b) t += String.fromCharCode(x);
  return btoa(t).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$$/, '');
})(#)""".}

const
  app = "https://pietroppeter.github.io/aoc-nimony/#s="
  short = "https://pietroppeter.github.io/aoc-nimony/#b=Xk3f9QaZ"   # the app fetches blob Xk3f9QaZ
  sealed = "https://pietroppeter.github.io/aoc-nimony/#e=Xk3f9QaZ.rT0uYv2wQe4Ld7Np1Sx8Ga"  # + a 128-bit key

proc row(name, url: string; longest: int; isShort: bool): string =
  let w = max(1, (100 * url.len) div longest)
  let cls = if isShort: "meter-bar short" else: "meter-bar"
  let shown = if url.len > 90: url[0 ..< 90] & "…" else: url
  &"""<div class="meter-row"><span class="meter-name">{name}</span><span class="{cls}" style="width:{w}%"></span><span class="meter-n">{url.len} characters · {shown}</span></div>"""
  # (the bar width is data, so it is the one inline style: the colours stay in style.nim)

proc update() {.async.} =
  let text = $document.getElementById("meter-text").value
  let b = $(await deflateB64url(text.cstring))
  let long = app & b
  let longest = max(long.len, sealed.len)
  var h = row("#s= link", long, longest, false)
  h.add row("#b= link", short, longest, true)
  h.add row("#e= link", sealed, longest, true)
  h.add &"""<div class="meter-row"><span class="meter-name">text</span><span class="meter-n">{text.len} characters in, {b.len} out after deflate + base64url ({round(100 * b.len / max(1, text.len)).int}%)</span></div>"""
  document.getElementById("meter-out").innerHTML = h.cstring

let box = document.getElementById("meter-text")
if box != nil:
  box.addEventListener("input", proc (e: Event) = discard update())
  discard update()
