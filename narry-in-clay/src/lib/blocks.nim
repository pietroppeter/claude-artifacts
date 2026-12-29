## The custom blocks of the narry-in-clay page. Classes only: every style is in style.nim.
import std/[os, strformat, strutils]
import nimib

let src* = currentSourcePath().parentDir.parentDir   ## the src/ folder

func esc*(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))
proc inlineMd*(md: string): string = markdownToHtml(md).strip.replace("<p>", "").replace("</p>", "")

newNbBlock(NbLede):
  text: string
  toHtml:
    &"""<div class="lede">{markdownToHtml(blk.text)}</div>"""

template nbLede*(ttext: string) =
  ## The paragraph under the title.
  nb.add newNbLede(text = ttext)

newNbBlock(NbTldr):
  text: string
  toHtml:
    &"""<div class="tldr"><span class="tldr-label">The short version</span>{markdownToHtml(blk.text)}</div>"""

template nbTldr*(ttext: string) =
  ## The short version: a Markdown list in a box.
  nb.add newNbTldr(text = ttext)

newNbBlock(NbPrompt):
  who: string
  date: string
  text: string
  toHtml:
    &"""<figure class="prompt"><figcaption><span class="prompt-who">{esc(blk.who)}</span> asked, {esc(blk.date)}</figcaption><blockquote>{markdownToHtml(blk.text)}</blockquote></figure>"""

template nbPrompt*(twho, tdate, ttext: string) =
  ## A message that started the page, verbatim.
  nb.add newNbPrompt(who = twho, date = tdate, text = ttext)

type NoteKind* = enum
  nkIdea = "idea"         ## the point to take away
  nkNim = "nim"           ## the Nim side of it
  nkCareful = "careful"   ## a caveat, or what was not checked

func noteLabel(k: NoteKind): string =
  case k
  of nkIdea: "The idea"
  of nkNim: "In Nim"
  of nkCareful: "Careful"

newNbBlock(NbNote):
  level: NoteKind
  text: string
  toHtml:
    &"""<aside class="note {blk.level}"><span class="note-label">{noteLabel(blk.level)}</span>{markdownToHtml(blk.text)}</aside>"""

template nbNote*(tkind: NoteKind, ttext: string) =
  ## A labelled aside: `nbNote(nkCareful, "...")`.
  nb.add newNbNote(level = tkind, text = ttext)

func lines*(code: string, first, last: string): string =
  ## The lines of code from the first that contains `first` to the first after it that contains `last`.
  var keep = false
  var got: seq[string]
  for line in code.splitLines:
    if not keep and first in line: keep = true
    if keep:
      got.add line
      if last in line and got.len > 1: break
  got.join("\n")

newNbBlock(NbFile):
  caption: string
  lang: string
  code: string
  folded: bool
  toHtml:
    let pre = &"""<pre><code class="language-{blk.lang}">{esc(blk.code)}</code></pre>"""
    if blk.folded: &"""<details class="file"><summary>{inlineMd(blk.caption)}</summary>{pre}</details>"""
    else: &"""<figure class="file"><figcaption>{inlineMd(blk.caption)}</figcaption>{pre}</figure>"""

template nbFile*(tcaption, tlang, tcode: string, tfolded = false) =
  ## A source file, or a part of one, shown as it is (highlighted by tools/codeblocks.py).
  ## Folded: behind a tap, for a whole file.
  nb.add newNbFile(caption = tcaption, lang = tlang, code = tcode, folded = tfolded)

proc source*(path: string): string = readFile(src / path).strip(leading = false)

newNbBlock(NbFilm):
  name: string
  caption: string
  toHtml:
    &"""<figure class="film"><video src="media/{blk.name}.mp4" poster="media/{blk.name}.jpg" autoplay muted loop playsinline controls preload="metadata"></video><button class="sound" type="button" aria-pressed="false">♪ Sound on</button><figcaption>{inlineMd(blk.caption)}</figcaption></figure>"""

newNbBlock(NbSoundButtons):
  toHtml:
    # Browsers play a film by itself only when it is muted: each film's button turns its music on.
    """<script>document.querySelectorAll('figure.film').forEach(f => { const v = f.querySelector('video'), b = f.querySelector('.sound');
  b.addEventListener('click', () => { v.muted = !v.muted; if (!v.muted) v.play().catch(() => {});
    b.textContent = v.muted ? '♪ Sound on' : '♪ Sound off'; b.setAttribute('aria-pressed', String(!v.muted)); });
  v.addEventListener('volumechange', () => { b.textContent = v.muted ? '♪ Sound on' : '♪ Sound off'; }); });</script>"""

template nbSoundButtons* =
  ## Wires the "Sound on" buttons of every film on the page; call it once, after the last film.
  nb.add newNbSoundButtons()

template nbFilm*(tname, tcaption: string) =
  ## A film the claymation CLI rendered headless from scenes/<name>.nim (make.nim films).
  nb.add newNbFilm(name = tname, caption = tcaption)

newNbBlock(NbStage):
  toHtml:
    """<div class="stage"><canvas id="play-canvas" aria-label="24 clay snowballs on a tray, laid out as the array m"></canvas>
<button class="start" id="play-start">Sculpt the snowballs and play</button>
<div class="moves" id="play-moves"></div>
<div class="readout"><div><span>what you did, in narry</span><pre class="out" id="play-said"></pre></div>
<div><span>m, as narry prints it</span><pre class="out" id="play-array"></pre></div></div></div>
<script src="play.js"></script>"""

template nbStage* =
  ## The live playground: app/play.nim (compiled by make.nim into ../play.js) fills it.
  nb.add newNbStage()
