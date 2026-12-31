## The custom blocks of the narwy page. Classes only: every style is in style.nim.
import std/[os, osproc, strformat, strutils]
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
  ## The message that started the page, verbatim.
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

newNbBlock(NbFile):
  caption: string
  lang: string
  code: string
  toHtml:
    &"""<figure class="file"><figcaption>{inlineMd(blk.caption)}</figcaption><pre><code class="language-{blk.lang}">{esc(blk.code)}</code></pre></figure>"""

template nbFile*(tcaption, tlang, tcode: string) =
  ## A source file or an output shown as it is (highlighted by tools/codeblocks.py).
  nb.add newNbFile(caption = tcaption, lang = tlang, code = tcode)

# ---------------------------------------------------------------- apps: Nim compiled to JS

proc compileApp*(name: string): string =
  ## Compiles app/<name>.nim to JS (release, the page's own config.nims) and returns the script.
  let outFile = getTempDir() / ("narwy-" & name & ".js")
  let (output, code) = execCmdEx("nim js -d:release --hints:off -o:" & quoteShell(outFile) & " " &
                                 quoteShell(src / "app" / (name & ".nim")), workingDir = src)
  doAssert code == 0, output
  readFile(outFile)

template nbApp*(name: string) =
  ## The script of an app, inlined at the end of the page's content, in a function of its own:
  ## Nim's JS output declares globals (ConstSet1, ...) that would clash between two apps.
  nbRawHtml "<script>(function () {\n" & compileApp(name) & "\n})();</script>"

template nbData*(global, json: string) =
  ## Data for an app, as a global the app reads.
  nbRawHtml "<script>window." & global & " = " & json & ";</script>"

# ---------------------------------------------------------------- figures

newNbBlock(NbHero):
  html: string
  toHtml:
    &"""<figure class="fig hero">{blk.html}</figure>"""

template nbHero*(thtml: string) =
  ## The drawing at the top.
  nb.add newNbHero(html = thtml)

newNbBlock(NbFold):
  caption: string
  lang: string
  code: string
  toHtml:
    &"""<details class="fold"><summary>{inlineMd(blk.caption)}</summary><pre><code class="language-{blk.lang}">{esc(blk.code)}</code></pre></details>"""

template nbFold*(tcaption, tlang, tcode: string) =
  ## A whole file, folded.
  nb.add newNbFold(caption = tcaption, lang = tlang, code = tcode)

proc part*(file, first, last: string): string =
  ## The lines of a source file from the one that starts with `first` up to the one that starts with `last`, not included.
  var on = false
  for l in readFile(src / file).splitLines:
    if on and l.startsWith(last): return result.strip(leading = false)
    if l.startsWith(first): on = true
    if on: result.add l & "\n"
  doAssert on and last.len == 0, file & ": " & first

newNbBlock(NbFigure):
  html: string
  caption: string
  toHtml:
    &"""<figure class="fig">{blk.html}<figcaption>{inlineMd(blk.caption)}</figcaption></figure>"""

template nbFigure*(thtml, tcaption: string) =
  ## A drawing (SVG or an image) with its caption.
  nb.add newNbFigure(html = thtml, caption = tcaption)
