## The custom blocks of the quaderno page. Classes only: every style is in style.nim.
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
  nkGone = "gone"         ## what you lose
  nkNim = "nim"           ## the Nim side of it
  nkCareful = "careful"   ## a caveat, or what was not checked

func noteLabel(k: NoteKind): string =
  case k
  of nkIdea: "The idea"
  of nkGone: "What you lose"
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

newNbBlock(NbPlayground):
  caption: string
  toHtml:
    var sides = ""
    for i, (cls, who) in [("ann", "Ann"), ("bob", "Bob")]:
      sides.add &"""<div class="pg-side {cls}"><div class="pg-head"><span class="pg-who">{who}</span>
<button class="pg-net on" id="pg-net-{i}" aria-label="{who}'s connection: tap to cut or restore">online</button></div>
<textarea id="pg-ta-{i}" rows="6" spellcheck="false" autocapitalize="off" aria-label="{who}'s copy of the page"></textarea>
<div class="pg-flight" id="pg-flight-{i}"></div></div>"""
    &"""<figure class="pg" id="playground"><div class="pg-sides">{sides}</div>
<div class="pg-bar"><button id="pg-demo">Play the conflict</button>
<label><input type="checkbox" id="pg-slow"> slow network</label><span class="pg-state" id="pg-state"></span></div>
<span class="pg-label">Inside Ann's replica: every character with its clock, deleted ones struck through</span>
<div class="pg-items" id="pg-items"></div>
<figcaption>{inlineMd(blk.caption)}</figcaption></figure>"""

template nbPlayground*(tcaption: string) =
  ## The two-editor CRDT playground (playground.nim, compiled with nim js, wires it up).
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
