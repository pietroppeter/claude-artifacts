## The custom blocks of the phone code editing article. Classes only: every style is in style.nim.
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
  ## The short version, in a box: a Markdown list.
  nb.add newNbTldr(text = ttext)

newNbBlock(NbPrompt):
  who: string
  date: string
  texts: seq[string]
  toHtml:
    var quotes = ""
    for t in blk.texts: quotes.add markdownToHtml(t)
    &"""<figure class="prompt"><figcaption><span class="prompt-who">{esc(blk.who)}</span> asked Claude, {esc(blk.date)}</figcaption><blockquote>{quotes}</blockquote></figure>"""

template nbPrompt*(twho, tdate: string; ttexts: openArray[string]) =
  ## The messages that started the page, verbatim, as one chat bubble.
  nb.add newNbPrompt(who = twho, date = tdate, texts = @ttexts)

type NoteKind* = enum
  nkLesson = "lesson"     ## what to take from it for our editor
  nkCareful = "careful"   ## a caveat, or something read only second hand
  nkAoc = "aoc"           ## what it means for the Nimony AoC app

func noteLabel(k: NoteKind): string =
  case k
  of nkLesson: "Lesson"
  of nkCareful: "Careful"
  of nkAoc: "For the AoC app"

newNbBlock(NbNote):
  level: NoteKind
  text: string
  toHtml:
    &"""<aside class="note {blk.level}"><span class="note-label">{noteLabel(blk.level)}</span>{markdownToHtml(blk.text)}</aside>"""

template nbNote*(tkind: NoteKind, ttext: string) =
  ## A labelled aside: `nbNote(nkCareful, "...")`.
  nb.add newNbNote(level = tkind, text = ttext)

newNbBlock(NbToc):
  items: seq[(string, string)]   ## (anchor, Markdown label)
  toHtml:
    var s = """<nav class="toc" id="toc"><span class="toc-label">Contents</span><ol>"""
    for (a, label) in blk.items:
      s.add &"""<li><a href="#{a}">{inlineMd(label)}</a></li>"""
    s & "</ol></nav>"

template nbToc*(titems: seq[(string, string)]) =
  ## The contents. Every chapter links back to it.
  nb.add newNbToc(items = titems)

newNbBlock(NbChapter):
  id: string
  title: string    ## Markdown
  sub: string      ## one line under the heading
  toHtml:
    let sub = if blk.sub.len > 0: &"""<span class="ch-sub">{inlineMd(blk.sub)}</span>""" else: ""
    &"""<h2 id="{blk.id}">{inlineMd(blk.title)}{sub}<a class="ch-top" href="#toc">↑ Contents</a></h2>"""

template nbChapter*(tid, ttitle: string; tsub = "") =
  ## A chapter heading with an anchor, a line under it and a link back to the contents.
  nb.add newNbChapter(id = tid, title = ttitle, sub = tsub)

newNbBlock(NbSection):
  id: string
  title: string
  toHtml:
    &"""<h3 id="{blk.id}">{inlineMd(blk.title)}<a class="sec-top" href="#toc" aria-label="Back to contents">↑</a></h3>"""

template nbSection*(tid, ttitle: string) =
  ## A section heading (h3) with an anchor and a small link back to the contents.
  nb.add newNbSection(id = tid, title = ttitle)

type Branch* = object
  slug*, name*, mode*, pitch*, evidence*, build*, cost*: string

newNbBlock(NbBranch):
  b: Branch
  toHtml:
    let b = blk.b
    &"""<section class="branch" id="b-{b.slug}"><header><code class="url">ui/{esc(b.slug)}/</code><span class="mode {b.mode}">{esc(b.mode)}</span></header><h4>{inlineMd(b.name)}</h4>{markdownToHtml(b.pitch)}<dl><dt>Why</dt><dd>{inlineMd(b.evidence)}</dd><dt>Build</dt><dd>{inlineMd(b.build)}</dd><dt>Effort</dt><dd>{inlineMd(b.cost)}</dd></dl></section>"""

template nbBranch*(tb: Branch) =
  ## One candidate UI branch, as a card: its URL, the idea, the evidence behind it and the cost.
  nb.add newNbBranch(b = tb)

newNbBlock(NbHtml):
  html: string
  toHtml:
    blk.html

template nbHtml*(thtml: string) =
  ## Raw HTML for a small phone mock-up; classes from style.nim only.
  nb.add newNbHtml(html = thtml)

newNbBlock(NbMock):
  title: string
  lines: seq[(string, string)]   ## (class, code text): class "" | "sel" | "dim" | "err" | "ghost"
  bar: seq[string]               ## the keys of the bar under the code
  caption: string                ## Markdown
  toHtml:
    var s = &"""<figure class="mock"><div class="phone"><div class="ph-top">{esc(blk.title)}</div><div class="ph-code">"""
    for (cls, text) in blk.lines:
      s.add &"""<div class="ln {cls}">{esc(text)}&#8203;</div>"""
    s.add """</div><div class="ph-bar">"""
    for k in blk.bar:
      s.add &"""<kbd>{esc(k)}</kbd>"""
    s & &"""</div></div><figcaption>{inlineMd(blk.caption)}</figcaption></figure>"""

template nbMock*(ttitle: string; tlines: openArray[(string, string)]; tbar: openArray[string]; tcaption: string) =
  ## A phone mock-up of an editor state: code lines (some selected or flagged) and a key bar.
  nb.add newNbMock(title = ttitle, lines = @tlines, bar = @tbar, caption = tcaption)
