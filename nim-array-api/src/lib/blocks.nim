## The custom blocks of the scipy-sklearn-nim page. Classes only: every style is in style.nim.
import std/[strformat, strutils]
import nimib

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
  ## The message that started the page, verbatim (dictated, in Italian).
  nb.add newNbPrompt(who = twho, date = tdate, text = ttext)

type NoteKind* = enum
  nkIdea = "idea"         ## the point to take away
  nkRock = "rock"         ## something that bites
  nkNim = "nim"           ## the Nim side of it
  nkCareful = "careful"   ## a caveat, or what was not checked

func noteLabel(k: NoteKind): string =
  case k
  of nkIdea: "The idea"
  of nkRock: "Rocks ahead"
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

type Repo* = object
  ## one repository of the proposed split
  name*, tag*, what*, size*: string

newNbBlock(NbRepos):
  repos: seq[Repo]
  toHtml:
    var s = """<div class="repos">"""
    for r in blk.repos:
      s.add &"""<div class="repo {r.tag}"><span class="repo-name">{esc(r.name)}</span><span class="repo-size">{inlineMd(r.size)}</span><span class="repo-what">{inlineMd(r.what)}</span></div>"""
    s & "</div>"

template nbRepos*(trepos: seq[Repo]) =
  ## The proposed repositories, one card each, coloured by layer.
  nb.add newNbRepos(repos = trepos)

newNbBlock(NbBars):
  title: string
  rows: seq[(string, int, int)]   ## label, ported lines, wrapped lines
  toHtml:
    var m = 1
    for (_, a, b) in blk.rows: m = max(m, a + b)
    var s = &"""<figure class="bars"><figcaption>{inlineMd(blk.title)}</figcaption>"""
    for (label, a, b) in blk.rows:
      let pa = a * 100 / m
      let pb = b * 100 / m
      s.add &"""<div class="bar-row"><span class="bar-label">{esc(label)}</span><span class="bar-track"><span class="bar port" style="width:{pa:.1f}%"></span><span class="bar wrap" style="width:{pb:.1f}%"></span></span><span class="bar-num">{(a + b) div 1000}k</span></div>"""
    s.add """<div class="legend"><span class="port">to port (lines today)</span><span class="wrap">to wrap, not port</span></div></figure>"""
    s

template nbBars*(ttitle: string, trows: seq[(string, int, int)]) =
  ## Horizontal stacked bars: lines to port and lines to wrap.
  nb.add newNbBars(title = ttitle, rows = trows)
