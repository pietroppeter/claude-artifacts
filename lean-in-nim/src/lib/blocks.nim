## The custom blocks of the Lean in Nim page. Classes only: every style is in style.nim.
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
  text: string
  toHtml:
    &"""<figure class="prompt"><figcaption><span class="prompt-who">{esc(blk.who)}</span> asked, {esc(blk.date)}</figcaption><blockquote>{markdownToHtml(blk.text)}</blockquote></figure>"""

template nbPrompt*(twho, tdate, ttext: string) =
  ## The message that started the page, verbatim.
  nb.add newNbPrompt(who = twho, date = tdate, text = ttext)

type NoteKind* = enum
  nkIdea = "idea"         ## the point to take away
  nkLean = "lean"         ## how Lean does it
  nkNim = "nim"           ## how magro (the Nim side) does it, and why it differs
  nkCareful = "careful"   ## a caveat, or what was not checked

func noteLabel(k: NoteKind): string =
  case k
  of nkIdea: "The idea"
  of nkLean: "In Lean"
  of nkNim: "In magro"
  of nkCareful: "Careful"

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

type Stage* = object
  name*, lang*, what*: string
  trusted*: bool

newNbBlock(NbPipeline):
  stages: seq[Stage]
  caption: string
  toHtml:
    var s = """<figure class="pipeline"><ol>"""
    for st in blk.stages:
      let cls = if st.trusted: "stage trusted" else: "stage"
      let tag = if st.trusted: "trusted" else: "not trusted"
      s.add &"""<li class="{cls}"><span class="st-name">{inlineMd(st.name)}</span><span class="st-tag">{tag} · {esc(st.lang)}</span><span class="st-what">{inlineMd(st.what)}</span></li>"""
    s & &"""</ol><figcaption>{inlineMd(blk.caption)}</figcaption></figure>"""

template nbPipeline*(tstages: seq[Stage], tcaption: string) =
  ## The stages from source text to an accepted declaration, as a vertical flow.
  nb.add newNbPipeline(stages = tstages, caption = tcaption)

newNbBlock(NbPlayground):
  caption: string
  toHtml:
    &"""<figure class="playground" id="pg">
<label for="pg-preset">Example</label><select id="pg-preset"></select>
<label for="pg-stmt">Statement</label><input id="pg-stmt" type="text" spellcheck="false" autocapitalize="off" autocomplete="off">
<label for="pg-script">Tactics, one per line</label><textarea id="pg-script" rows="5" spellcheck="false" autocapitalize="off"></textarea>
<button type="button" id="pg-run">Run the tactics, then the kernel</button>
<div id="pg-out" aria-live="polite"></div>
<figcaption>{inlineMd(blk.caption)}</figcaption></figure>"""

template nbPlayground*(tcaption: string) =
  ## The proof playground (poc/widget.nim, compiled with nim js, wires it up).
  nb.add newNbPlayground(caption = tcaption)

newNbBlock(NbScript):
  js: string
  toHtml:
    "<script>" & blk.js & "</script>"

template nbScript*(tjs: string) =
  ## Inline JavaScript at this point of the page (the playground, compiled from Nim).
  nb.add newNbScript(js = tjs)

newNbBlock(NbFold):
  title: string
  body: string    ## Markdown
  toHtml:
    &"""<details class="fold"><summary>{inlineMd(blk.title)}</summary>{markdownToHtml(blk.body)}</details>"""

template nbFold*(ttitle, tbody: string) =
  ## Something long, folded: a listing or raw data.
  nb.add newNbFold(title = ttitle, body = tbody)
