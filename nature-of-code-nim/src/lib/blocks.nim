## The custom blocks of the nature-of-code-nim page. Classes only: every style is in style.nim.
import std/[os, osproc, strformat, strutils]
import nimib

let src* = currentSourcePath().parentDir.parentDir   ## the src/ folder

func esc*(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))
proc inlineMd*(md: string): string = markdownToHtml(md).strip.replace("<p>", "").replace("</p>", "")
func inlineScript(js: string): string = "<script>" & js.replace("</script", "<\\/script") & "</script>"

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

newNbBlock(NbP5):
  js: string
  toHtml:
    inlineScript(blk.js)

template nbUseP5Inline* =
  ## p5.js itself, inlined once (deps.sh fetched it): artifacts block script CDNs.
  nb.add newNbP5(js = readFile(getEnv("NOC_DEPS", src / "deps") / "p5.min.js"))

proc compileSketch*(name: string): string =
  ## `nim js` on sketches/<name>.nim, with the same compiler that runs this page.
  let outFile = getTempDir() / "noc-" & name & ".js"
  let cmd = quoteShellCommand([getCurrentCompilerExe(), "js", "-d:danger", "--hints:off",
    "--path:" & getEnv("NOC_DEPS", src / "deps") / "p5nim" / "src",
    "-o:" & outFile, src / "sketches" / name & ".nim"])
  let (output, code) = execCmdEx(cmd)
  doAssert code == 0, "sketch " & name & " does not compile:\n" & output
  readFile(outFile)

newNbBlock(NbSketch):
  name: string
  caption: string
  js: string
  toHtml:
    &"""<figure class="sketch"><div class="canvas-box" id="{blk.name}"></div><figcaption>{inlineMd(blk.caption)}</figcaption></figure>{inlineScript(blk.js)}"""

template nbSketch*(tname, tcaption: string) =
  ## A live sketch: sketches/<name>.nim compiled to JS at build time, running in a p5 instance
  ## placed in the div of the same id.
  nb.add newNbSketch(name = tname, caption = tcaption, js = compileSketch(tname))

proc sketchSource*(name: string): string =
  ## the sketch's Nim source, without its doc comment (the page says it in words)
  var lines: seq[string]
  for line in readFile(src / "sketches" / name & ".nim").strip.splitLines:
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
