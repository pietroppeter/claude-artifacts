## The custom blocks of the link shortener page. Classes only: every style is in style.nim.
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
  nkGone = "gone"         ## a service that went away, and what it broke
  nkNim = "nim"           ## the Nim side of it
  nkCareful = "careful"   ## a caveat, or what was not checked

func noteLabel(k: NoteKind): string =
  case k
  of nkIdea: "The idea"
  of nkGone: "Gone"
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

type Stub* = object
  what*: string   ## Markdown: what the link carries
  url*: string    ## the link itself, shown in full

newNbBlock(NbStubs):
  stubs: seq[Stub]
  caption: string
  toHtml:
    var s = """<figure class="stubs">"""
    for i, st in blk.stubs:
      s.add &"""<div class="stub"><span class="stub-n">{i + 1:02}</span><span class="stub-what">{inlineMd(st.what)}</span>"""
      s.add &"""<span class="stub-url">{esc(st.url)}</span><span class="stub-len">{st.url.len} characters</span></div>"""
    s & &"""<figcaption>{inlineMd(blk.caption)}</figcaption></figure>"""

template nbStubs*(tstubs: seq[Stub], tcaption: string) =
  ## Links shown in full, each with its length: the long ones and the short ones.
  nb.add newNbStubs(stubs = tstubs, caption = tcaption)

type Step* = object
  who*, what*: string

newNbBlock(NbFlow):
  steps: seq[Step]
  caption: string
  toHtml:
    var s = """<figure class="flow"><ol>"""
    for st in blk.steps:
      s.add &"""<li class="step"><span class="step-who">{esc(st.who)}</span><span class="step-what">{inlineMd(st.what)}</span></li>"""
    s & &"""</ol><figcaption>{inlineMd(blk.caption)}</figcaption></figure>"""

template nbFlow*(tsteps: seq[Step], tcaption: string) =
  ## A request, step by step, as a vertical flow: who does what.
  nb.add newNbFlow(steps = tsteps, caption = tcaption)

newNbBlock(NbMeter):
  sample: string
  caption: string
  toHtml:
    &"""<figure class="meter" id="meter">
<label for="meter-text">Code to share</label>
<textarea id="meter-text" rows="9" wrap="off" spellcheck="false" autocapitalize="off">{esc(blk.sample)}</textarea>
<div id="meter-out" aria-live="polite"></div>
<figcaption>{inlineMd(blk.caption)}</figcaption></figure>"""

template nbMeter*(tsample, tcaption: string) =
  ## The share-link meter (widget.nim, compiled with nim js, wires it up).
  nb.add newNbMeter(sample = tsample, caption = tcaption)

newNbBlock(NbScript):
  js: string
  toHtml:
    "<script>" & blk.js & "</script>"

template nbScript*(tjs: string) =
  ## Inline JavaScript at this point of the page (the meter, compiled from Nim).
  nb.add newNbScript(js = tjs)

newNbBlock(NbFold):
  title: string
  body: string    ## Markdown
  toHtml:
    &"""<details class="fold"><summary>{inlineMd(blk.title)}</summary>{markdownToHtml(blk.body)}</details>"""

template nbFold*(ttitle, tbody: string) =
  ## Something long, folded: a listing or raw data.
  nb.add newNbFold(title = ttitle, body = tbody)
