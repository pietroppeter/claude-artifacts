## The custom blocks of the nature-of-code-nim page. Classes only: every style is in style.nim.
import std/[os, strformat, strutils, json]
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
  ## The message that started the page, verbatim (dictated).
  nb.add newNbPrompt(who = twho, date = tdate, text = ttext)

type NoteKind* = enum
  nkIdea = "idea"         ## the point to take away
  nkRock = "rock"         ## something that bites
  nkNim = "nim"           ## the Nim side of it
  nkCareful = "careful"   ## a caveat, or what was not checked

func noteLabel(k: NoteKind): string =
  case k
  of nkIdea: "The idea"
  of nkRock: "Rough edge"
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

newNbBlock(NbFile):
  caption: string
  lang: string
  code: string
  toHtml:
    &"""<figure class="file"><figcaption>{inlineMd(blk.caption)}</figcaption><pre><code class="language-{blk.lang}">{esc(blk.code)}</code></pre></figure>"""

template nbFile*(tcaption, tlang, tcode: string) =
  ## A source file or an output shown as it is (highlighted by tools/codeblocks.py).
  nb.add newNbFile(caption = tcaption, lang = tlang, code = tcode)

const p5Version* = "1.11.13"   ## pinned; p5nim's nbUseP5 loads 1.5.0

template nbUseP5Sketches* =
  ## Like p5nim's `nbUseP5`, but p5.js pinned to `p5Version` from jsDelivr's npm mirror (artifacts
  ## allow it; the book loads p5 from there too), and the JS side imports lib/p5sketch (the
  ## improved instance mode) and the page's pure-Nim modules instead of plain `p5`.
  ## (p5nim's helpers add to `nb.partials["head"]`, which nimib 0.4 no longer has: this goes into
  ## the head through the stylesheet context, after `useNotebookStyle`.)
  nb.doc.context["stylesheet"] = %(nb.doc.context["stylesheet"].getStr &
    "<script src=\"https://cdn.jsdelivr.net/npm/p5@" & p5Version & "/lib/p5.min.js\"></script>")
  nbJsFromCodeGlobal:
    import lib/p5sketch
    import sketches/[noc, brain]

template nbSketch*(caption: string, body: untyped) =
  ## A live sketch, like p5nim's `nbP5Instance`: a p5 instance in its own div, with a caption.
  ## `body` is written as in p5nim's global mode (see lib/p5sketch.nim), and shown under the
  ## canvas, as `nbCodeDisplay(nbP5Instance)` does (nbCodeDisplay cannot pass a caption).
  block:
    let sketchId = "sketch-" & $nb.doc.newId()   # (p5nim: nb.newId(), before nimib 0.4)
    nbRawHtml: "<figure class=\"sketch\"><div class=\"canvas-box\" id=\"" & sketchId &
      "\"></div><figcaption>" & inlineMd(caption) & "</figcaption></figure>"
    nbJsFromCodeInBlock(sketchId):   # in a block: every sketch captures its own sketchId
      sketch(sketchId):
        body
    nbCodeSkip:
      body

newNbBlock(NbFolded):
  summary: string
  lang: string
  code: string
  toHtml:
    &"""<details class="original"><summary>{inlineMd(blk.summary)}</summary><pre><code class="language-{blk.lang}">{esc(blk.code)}</code></pre></details>"""

template nbFolded*(tsummary, tlang, tcode: string) =
  ## Code folded under a summary line.
  nb.add newNbFolded(summary = tsummary, lang = tlang, code = tcode)

proc sketchSource*(name: string): string =
  ## a source file of the page, without its doc comment (the page says it in words)
  var lines: seq[string]
  for line in readFile(src / name).strip.splitLines:
    if lines.len == 0 and line.startsWith("##"): continue
    lines.add line
  lines.join("\n")

newNbBlock(NbOriginal):
  file: string
  code: string
  toHtml:
    &"""<details class="original"><summary>The p5.js original: {esc(blk.file)}</summary><pre><code class="language-javascript">{esc(blk.code)}</code></pre></details>"""

template nbOriginal*(tfile: string) =
  ## The book's p5.js code (src/originals, copied unchanged), folded.
  nb.add newNbOriginal(file = tfile, code = readFile(src / "originals" / tfile).strip)
