## The custom blocks of the clay-in-bloodshot page. Classes only: every style is in style.nim.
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

# Blood code, highlighted at build time (from the blood-bloodshot page): Pygments has no Blood lexer.
const bloodKeywords = ["namespace", "priv", "pub", "const", "fn", "let", "mut", "move", "if", "else",
  "for", "in", "match", "return", "continue", "impl", "struct", "needs", "fails", "try", "catch",
  "defer", "provide", "true", "false", "class", "extends", "const", "function", "yield", "proc", "call", "stmts"]

proc highlightBlood*(code: string): string =
  ## A small tokenizer for Blood (close to Rust): comments, strings, numbers, keywords, types,
  ## `@derive` attributes; emits highlight.js classes so the page's theme colours them.
  var i = 0
  template span(cls, text: string) = result.add "<span class=\"hljs-" & cls & "\">" & esc(text) & "</span>"
  while i < code.len:
    let c = code[i]
    if (c == '/' and i + 1 < code.len and code[i+1] == '/') or (c == '-' and i + 1 < code.len and code[i+1] == '-'):
      var j = i
      while j < code.len and code[j] != '\n': inc j
      span("comment", code[i ..< j]); i = j
    elif c == '"':
      var j = i + 1
      while j < code.len and code[j] != '"':
        if code[j] == '\\': inc j
        inc j
      span("string", code[i .. min(j, code.len - 1)]); i = j + 1
    elif c in {'0'..'9'}:
      var j = i
      while j < code.len and code[j] in {'0'..'9', '.', '_', 'a'..'z'}: inc j
      span("number", code[i ..< j]); i = j
    elif c == '@':
      var j = i + 1
      while j < code.len and code[j] in {'a'..'z', 'A'..'Z', '_'}: inc j
      span("meta", code[i ..< j]); i = j
    elif c in {'a'..'z', 'A'..'Z', '_'}:
      var j = i
      while j < code.len and code[j] in {'a'..'z', 'A'..'Z', '0'..'9', '_'}: inc j
      let w = code[i ..< j]
      if w in bloodKeywords: span("keyword", w)
      elif w[0] in {'A'..'Z'} or w in ["f32", "f64", "i64", "u64", "u32", "u8", "str", "bool"]: span("type", w)
      else: result.add esc(w)
      i = j
    else:
      result.add esc($c); inc i

newNbBlock(NbFile):
  caption: string
  lang: string
  code: string
  folded: bool
  toHtml:
    let pre = if blk.lang == "blood": &"""<pre><code class="language-blood hljs">{highlightBlood(blk.code)}</code></pre>"""
              else: &"""<pre><code class="language-{blk.lang}">{esc(blk.code)}</code></pre>"""
    if blk.folded: &"""<details class="file"><summary>{inlineMd(blk.caption)}</summary>{pre}</details>"""
    else: &"""<figure class="file"><figcaption>{inlineMd(blk.caption)}</figcaption>{pre}</figure>"""

template nbFile*(tcaption, tlang, tcode: string, tfolded = false) =
  ## A source file, or a part of one, shown as it is (highlighted by tools/codeblocks.py).
  ## Folded: behind a tap, for a whole file.
  nb.add newNbFile(caption = tcaption, lang = tlang, code = tcode, folded = tfolded)

proc source*(path: string): string = readFile(src / path).strip(leading = false)

type Shot* = tuple[file, label: string]   ## an image in media/, and the words under it

newNbBlock(NbShots):
  shots: seq[Shot]
  caption: string
  cols: int
  toHtml:
    var cells = ""
    for s in blk.shots:
      cells.add &"""<figure><img src="media/{s.file}" alt="{esc(s.label)}" loading="lazy" width="960" height="540"><figcaption>{inlineMd(s.label)}</figcaption></figure>"""
    &"""<div class="shots cols{blk.cols}">{cells}</div><p class="shots-caption">{inlineMd(blk.caption)}</p>"""

template nbShots*(tshots: seq[Shot], tcaption: string, tcols = 2) =
  ## Renders side by side, each labelled: two columns on a phone too (one if `tcols = 1`).
  nb.add newNbShots(shots = tshots, caption = tcaption, cols = tcols)

newNbBlock(NbLoop):
  name: string
  caption: string
  toHtml:
    &"""<figure class="loop"><video src="media/{blk.name}.mp4" poster="media/{blk.name}.jpg" autoplay muted loop playsinline preload="metadata" aria-label="{esc(blk.caption)}"></video><figcaption>{inlineMd(blk.caption)}</figcaption></figure>"""

template nbLoop*(tname, tcaption: string) =
  ## A short silent loop from media/<name>.mp4.
  nb.add newNbLoop(name = tname, caption = tcaption)

newNbBlock(NbFigure):
  html: string
  caption: string
  toHtml:
    &"""<figure class="fig">{blk.html}<figcaption>{inlineMd(blk.caption)}</figcaption></figure>"""

template nbFigure*(thtml, tcaption: string) =
  ## A drawing (an SVG from nimaki) with its caption.
  nb.add newNbFigure(html = thtml, caption = tcaption)
