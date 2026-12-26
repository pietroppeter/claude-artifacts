## The custom blocks of the sportello page. Classes only: every style is in style.nim.
## `nbDecide`, `nbAsk` and `nbSportello` are the part that would move into nimib: a page that
## asks its reader to decide, and talks to the agent that made it.
import std/[strformat, strutils]
import nimib

func esc*(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))
proc inlineMd*(md: string): string = markdownToHtml(md).strip.replace("<p>", "").replace("</p>", "")

# ------------------------------------------------------------------------------ sportello blocks

type Choice* = tuple[key, label, consequence: string]

newNbBlock(NbDecide):
  id: string
  question: string
  choices: seq[Choice]
  recommended: string
  why: bool
  toHtml:
    var opts = ""
    for c in blk.choices:
      let rec = if c.key == blk.recommended: " sp-rec" else: ""
      opts.add &"""<button type="button" class="sp-opt{rec}" data-choice="{esc(c.key)}"><b>{esc(c.label)}</b><span>{inlineMd(c.consequence)}</span></button>"""
    let why = if blk.why: &"""<label class="sp-why-label">Why (optional, sent with your choice)<textarea class="sp-why" rows="2"></textarea></label>""" else: ""
    &"""<section class="sp-decide" data-sp-id="{esc(blk.id)}" data-sp-question="{esc(blk.question)}"><span class="sp-tag">Decision for you</span><div class="sp-q">{esc(blk.question)}</div><div class="sp-opts">{opts}</div>{why}<div class="sp-status"></div></section>"""

template nbDecide*(tid, tquestion: string, tchoices: openArray[Choice], trecommended = "", twhy = true) =
  ## A decision for the reader: a question, two to four choices, one recommended. A tap is the
  ## decision (on a sportello server, only from a decider); the agent reads it and replies here.
  nb.add newNbDecide(id = tid, question = tquestion, choices = @tchoices,
                     recommended = trecommended, why = twhy)

newNbBlock(NbAsk):
  id: string
  question: string
  placeholder: string
  toHtml:
    &"""<section class="sp-ask" data-sp-id="{esc(blk.id)}" data-sp-question="{esc(blk.question)}"><span class="sp-tag">Question for you</span><div class="sp-q">{esc(blk.question)}</div><textarea rows="3" placeholder="{esc(blk.placeholder)}"></textarea><button type="button">Send</button><div class="sp-status"></div></section>"""

template nbAsk*(tid, tquestion: string, tplaceholder = "") =
  ## An open question for the reader; the answer goes to the agent like a decision does.
  nb.add newNbAsk(id = tid, question = tquestion, placeholder = tplaceholder)

newNbBlock(NbSportello):
  page: string
  title: string
  js: string
  toHtml:
    &"""<div id="sportello" data-page="{esc(blk.page)}" data-title="{esc(blk.title)}" hidden></div><script>{blk.js}</script>"""

template nbSportello*(tpage, ttitle, tjs: string) =
  ## The page's settings and the client (client.nim compiled with `nim js`), at the end of the page.
  nb.add newNbSportello(page = tpage, title = ttitle, js = tjs)

# ------------------------------------------------------------------------------ page blocks

newNbBlock(NbLede):
  text: string
  toHtml: &"""<div class="lede">{markdownToHtml(blk.text)}</div>"""

template nbLede*(ttext: string) = nb.add newNbLede(text = ttext)

newNbBlock(NbPrompt):
  who: string
  date: string
  text: string
  toHtml:
    &"""<figure class="prompt"><figcaption>{esc(blk.who)} asked, {esc(blk.date)}</figcaption><blockquote>{markdownToHtml(blk.text)}</blockquote></figure>"""

template nbPrompt*(twho, tdate, ttext: string) =
  ## The message that started the page, verbatim.
  nb.add newNbPrompt(who = twho, date = tdate, text = ttext)

newNbBlock(NbPrinciple):
  n: int
  title: string
  text: string
  boo: string
  toHtml:
    &"""<div class="principle"><span class="ticket"><small>N°</small>{blk.n}</span><h4>{esc(blk.title)}</h4><p>{inlineMd(blk.text)}</p><p class="boo">{inlineMd(blk.boo)}</p></div>"""

template nbPrinciple*(tn: int, ttitle, ttext, tboo: string) =
  ## A design principle, as a queue ticket: what it says, and where artifacts.boo has it.
  nb.add newNbPrinciple(n = tn, title = ttitle, text = ttext, boo = tboo)

newNbBlock(NbNote):
  label: string
  text: string
  careful: bool
  toHtml:
    let cls = if blk.careful: "note careful" else: "note"
    &"""<div class="{cls}"><span class="note-label">{esc(blk.label)}</span>{markdownToHtml(blk.text)}</div>"""

template nbNote*(tlabel, ttext: string, tcareful = false) =
  nb.add newNbNote(label = tlabel, text = ttext, careful = tcareful)

newNbBlock(NbFlow):
  steps: seq[(string, string)]   # (who: person|agent|server, markdown)
  toHtml:
    var items = ""
    for (who, text) in blk.steps: items.add &"""<li class="{who}">{inlineMd(text)}</li>"""
    &"""<ol class="flow">{items}</ol>"""

template nbFlow*(tsteps: openArray[(string, string)]) =
  ## Numbered steps, coloured by who does them.
  nb.add newNbFlow(steps = @tsteps)

newNbBlock(NbShots):
  shots: seq[(string, string)]   # (data URI or path, caption)
  toHtml:
    var figs = ""
    for (src, cap) in blk.shots: figs.add &"""<figure><img src="{src}" alt="{esc(cap)}" loading="lazy"><figcaption>{inlineMd(cap)}</figcaption></figure>"""
    &"""<div class="shots">{figs}</div>"""

template nbShots*(tshots: openArray[(string, string)]) = nb.add newNbShots(shots = @tshots)
