## The custom blocks of the colour sudoku page. Classes only: every style is in style.nim.
import std/[strformat, strutils, os, osproc, base64]
import nimib

type NoteKind* = enum
  nkIdea = "idea"         ## the point to take away
  nkNim = "nim"           ## about the Nim behind the page
  nkCareful = "careful"   ## a caveat

func noteLabel(k: NoteKind): string =
  case k
  of nkIdea: "L'idea"
  of nkNim: "In Nim"
  of nkCareful: "Attenzione"

newNbBlock(NbNote):
  level: NoteKind
  text: string
  toHtml:
    &"""<aside class="note {blk.level}"><span class="note-label">{noteLabel(blk.level)}</span>{markdownToHtml(blk.text)}</aside>"""

template nbNote*(tkind: NoteKind, ttext: string) =
  nb.add newNbNote(level = tkind, text = ttext)

newNbBlock(NbLede):
  text: string
  toHtml:
    &"""<div class="lede">{markdownToHtml(blk.text)}</div>"""

template nbLede*(ttext: string) =
  nb.add newNbLede(text = ttext)

newNbBlock(NbBoard):
  caption: string
  toHtml:
    &"""<figure class="app"><div id="sd-app" class="sd"></div><figcaption>{markdownToHtml(blk.caption).strip.replace("<p>", "").replace("</p>", "")}</figcaption></figure>"""

template nbBoard*(tcaption: string) =
  ## The game (filled in by app.nim).
  nb.add newNbBoard(caption = tcaption)

newNbBlock(NbCamera):
  photo: string     ## data: URL of the sample photo
  caption: string
  toHtml:
    &"""<figure class="cam" id="cam-box">
<div class="btns"><label class="file">📷 Scatta<input type="file" id="cam-shot" accept="image/*" capture="environment"></label>
<label class="file">🖼 Scegli foto<input type="file" id="cam-file" accept="image/*"></label>
<button id="cam-live">📹 Dal vivo</button><button id="cam-demo">La foto della scatola</button></div>
<video id="cam-v" playsinline muted hidden></video>
<div class="btns readers" role="radiogroup" aria-label="lettore"><button id="rd-0" aria-pressed="false">classico, nominale</button><button id="rd-1" aria-pressed="true">classico, calibrato</button><button id="rd-2" aria-pressed="false">rete grezza</button><button id="rd-3" aria-pressed="false">rete + bilanciamento</button></div>
<canvas id="cam-c" role="img" aria-label="la foto, con quello che è stato letto in ogni foro"></canvas>
<p class="hint">Trascina i quattro cerchi blu sui quattro fori d'angolo, se non ci sono già.</p>
<p class="out" id="cam-out" aria-live="polite">Scatta una foto della tavola dall'alto, o prova con la foto della scatola.</p>
<div class="cam-pair"><div><span class="cap">come l'ha letta</span><div class="mini-grid" id="cam-mini"></div></div>
<div><span class="cap">cosa vede la rete: 81 ritagli 16×16</span><canvas id="cam-crops" class="crops" role="img" aria-label="i ritagli dei fori"></canvas></div></div>
<div class="btns"><button id="cam-auto">🎯 Ritrova la tavola</button><button id="cam-use">🧩 Usa come partenza</button><button id="cam-check">✓ Controlla la mia partita</button></div>
<img id="cam-sample" src="{blk.photo}" alt="" hidden>
<figcaption>{markdownToHtml(blk.caption).strip.replace("<p>", "").replace("</p>", "")}</figcaption></figure>"""

template nbCamera*(tphoto, tcaption: string) =
  nb.add newNbCamera(photo = tphoto, caption = tcaption)

newNbBlock(NbLab):
  caption: string
  toHtml:
    func sl(id, label: string; lo, hi, step, v: float): string =
      &"""<div class="ctl"><label for="{id}">{label}</label><input type="range" id="{id}" min="{lo}" max="{hi}" step="{step}" value="{v}"><output id="{id}-v">{v}</output></div>"""
    "<figure class=\"lab\" id=\"lab-box\">" & sl("lab-temp", "Luce: fredda ↔ calda", -1.5, 1.5, 0.1, 0) &
      sl("lab-exp", "Esposizione", 0.3, 1.6, 0.05, 1) & sl("lab-blur", "Mosso (pixel)", 0, 8, 1, 0) &
      sl("lab-noise", "Rumore", 0, 40, 1, 0) &
      "<div class=\"btns\"><button id=\"lab-fixed\" aria-pressed=\"false\">📌 Angoli fissi</button><button id=\"lab-reset\">↺ Com'era</button></div>" &
      "<canvas id=\"lab-c\" role=\"img\" aria-label=\"la foto cambiata\"></canvas><div id=\"lab-out\" aria-live=\"polite\"></div>" &
      "<figcaption>" & markdownToHtml(blk.caption).strip.replace("<p>", "").replace("</p>", "") & "</figcaption></figure>"

template nbLab*(tcaption: string) =
  ## The laboratory widget (app.nim): sliders change the light of the box photo, four readers try.
  nb.add newNbLab(caption = tcaption)

newNbBlock(NbPicture):
  url: string
  caption: string
  toHtml:
    &"""<figure><img class="sheet" src="{blk.url}" alt="{blk.caption}"><figcaption>{blk.caption}</figcaption></figure>"""

template nbPicture*(turl, tcaption: string) =
  ## An image (a data: URL, so the page stays one file), drawn with sharp pixels.
  nb.add newNbPicture(url = turl, caption = tcaption)

newNbBlock(NbDigits):
  sample1: string   ## data: URLs of the two example pictures
  sample2: string
  caption: string
  toHtml:
    var pal = ""
    for c in 1..9: pal.add &"""<button class="pick" id="pc-{c}" aria-label="colore {c}"><span class="peg c{c}"></span></button>"""
    &"""<figure class="cam digits" id="dig-box">
<div class="btns"><label class="file">📷 Scatta<input type="file" id="dig-shot" accept="image/*" capture="environment"></label>
<label class="file">🖼 Screenshot o foto<input type="file" id="dig-file" accept="image/*"></label>
<button id="dig-ex1">Esempio: screenshot</button><button id="dig-ex2">Esempio: foto</button></div>
<div class="btns readers" role="radiogroup" aria-label="lettore"><button id="dr-0" aria-pressed="true">classico: confronto con i font</button><button id="dr-1" aria-pressed="false">rete</button></div>
<canvas id="dig-c" role="img" aria-label="la foto del sudoku con le cifre lette"></canvas>
<p class="hint">Se la griglia blu non è sul sudoku, trascina i quattro cerchi sui suoi angoli.</p>
<p class="out" id="dig-out" aria-live="polite">Carica uno screenshot o una foto di un sudoku con le cifre, o prova un esempio.</p>
<span class="cap">quale colore per ogni cifra: tocca una cifra, poi un colore</span>
<div class="chips" id="dig-perm"></div>
<div class="palette nine">{pal}</div>
<div class="btns"><button id="dig-shuffle">🔀 Colori a caso</button><button id="dig-same">1 = viola, 2 = giallo…</button><button id="dig-use">🧩 Usa come partenza</button></div>
<div class="mini-grid" id="dig-mini"></div>
<img id="dig-s1" src="{blk.sample1}" alt="" hidden><img id="dig-s2" src="{blk.sample2}" alt="" hidden>
<figcaption>{markdownToHtml(blk.caption).strip.replace("<p>", "").replace("</p>", "")}</figcaption></figure>"""

template nbDigits*(ts1, ts2, tcaption: string) =
  nb.add newNbDigits(sample1 = ts1, sample2 = ts2, caption = tcaption)

proc dataUrl*(path: string): string =
  let kind = if path.endsWith(".png"): "png" else: "jpeg"
  "data:image/" & kind & ";base64," & encode(readFile(path))

newNbBlock(NbScript):
  js: string
  toHtml:
    "<script>" & blk.js & "</script>"

template nbScript*(tjs: string) =
  nb.add newNbScript(js = tjs)

proc compileApp*(src, scratch: string): string =
  ## `nim js` the app at build time; the page inlines the result (artifacts allow no other host).
  createDir scratch
  let outp = scratch / "app.js"
  let (o, code) = execCmdEx("nim js -d:danger --hints:off --warnings:off -o:" & quoteShell(outp) & " " & quoteShell(src))
  doAssert code == 0, o
  readFile(outp)
