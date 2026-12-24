## The custom blocks of the string-copy-hint explainer. Classes only: every style is in style.nim.
import std/[strformat, strutils, tables]
import nimib

func esc*(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))

newNbBlock(NbPrompt):
  who: string
  date: string
  text: string
  toHtml:
    &"""<figure class="prompt"><figcaption>{esc(blk.who)} asked Claude, {esc(blk.date)}</figcaption><blockquote>{markdownToHtml(blk.text)}</blockquote></figure>"""

template nbPrompt*(twho, tdate, ttext: string) =
  ## The message that started the page, verbatim, as a chat bubble.
  nb.add newNbPrompt(who = twho, date = tdate, text = ttext)

newNbBlock(NbTldr):
  text: string
  toHtml:
    &"""<div class="tldr"><span class="tldr-label">The short version</span>{markdownToHtml(blk.text)}</div>"""

template nbTldr*(ttext: string) =
  ## The short version, in a box: a Markdown list.
  nb.add newNbTldr(text = ttext)

type NoteKind* = enum
  nkAside = "aside"       ## a remark
  nkCareful = "careful"   ## a caveat, a rough edge

newNbBlock(NbNote):
  level: NoteKind
  text: string
  toHtml:
    let label = if blk.level == nkAside: "Aside" else: "Careful"
    &"""<aside class="note {blk.level}"><span class="note-label">{label}</span>{markdownToHtml(blk.text)}</aside>"""

template nbNote*(tkind: NoteKind, ttext: string) =
  ## A labelled aside: `nbNote(nkCareful, "...")`.
  nb.add newNbNote(level = tkind, text = ttext)

proc codeHtml(lang, code: string): string =
  if lang == "nim": &"""<pre><code class="hljs nim">{highlightNim(code)}</code></pre>"""
  else: &"""<pre><code class="language-{lang}">{esc(code)}</code></pre>"""

newNbBlock(NbFile):
  path: string
  lang: string
  code: string
  toHtml:
    &"""<figure class="file"><figcaption><span>{esc(blk.path)}</span></figcaption>{codeHtml(blk.lang, blk.code)}</figure>"""

template nbFile*(tpath, tlang, tcode: string) =
  ## A real file of src/, read at build time, with its name on a tab.
  nb.add newNbFile(path = tpath, lang = tlang, code = tcode.strip(leading = false))

newNbBlock(NbTerm):
  title: string
  text: string
  toHtml:
    var lines: seq[string]
    for l in blk.text.strip(leading = false).splitLines:
      if l.startsWith("$ "): lines.add &"""<span class="term-cmd">{esc(l[2..^1])}</span>"""
      else: lines.add esc(l)
    &"""<figure class="term"><figcaption>{esc(blk.title)}</figcaption><pre class="nb-output">{lines.join("\n")}</pre></figure>"""

template nbTerm*(ttitle, ttext: string) =
  ## A terminal: lines starting with `$ ` are commands, the rest is what they printed (from data/).
  nb.add newNbTerm(title = ttitle, text = ttext)

proc parseHints*(hints: string): Table[int, seq[string]] =
  ## `file(line, col) Hint: text [StringCopy]` lines, by line number.
  for l in hints.splitLines:
    if l.strip == "": continue
    let line = l[l.find('(') + 1 ..< l.find(',')].parseInt
    let text = l[l.find("Hint: ") + 6 .. ^1].replace(" [StringCopy]", "")
    result.mgetOrPut(line, @[]).add text

newNbBlock(NbParrot):
  path: string
  code: string
  hints: string
  toHtml:
    let byLine = parseHints(blk.hints)
    var n = 0
    for v in byLine.values: n += v.len
    let badge = if n == 0: """<span class="squawks none">🦜 × 0, quiet</span>"""
                else: &"""<span class="squawks">🦜 × {n}</span>"""
    var body = ""
    var i = -1
    for l in highlightNim(blk.code).splitLines:
      inc i
      if (i + 1) in byLine:
        body.add &"""<span class="ln hit">{l}</span>"""
        for h in byLine[i + 1]: body.add &"""<span class="squawk">{esc(h)}</span>"""
      else:
        body.add &"""<span class="ln">{l}</span>"""
    &"""<figure class="parrot"><figcaption><span>{esc(blk.path)}</span>{badge}</figcaption><pre><code class="hljs nim">{body}</code></pre></figure>"""

template nbParrot*(tpath, tcode, thints: string) =
  ## A source file with the patched compiler's StringCopy hints (data/*.hints.txt) shown
  ## under the lines they point at.
  nb.add newNbParrot(path = tpath, code = tcode.strip(leading = false), hints = thints)
