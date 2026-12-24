## The custom blocks of the nimib-land plan page. Classes only: every style is in style.nim.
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
  ## one repository and where it would live: tag is land, home, decide or away
  name*, tag*, what*, size*: string

func tagLabel(tag: string): string =
  case tag
  of "land": "nimib-land"
  of "home": "Pietro's account"
  of "decide": "to decide"
  of "away": "elsewhere"
  else: tag

newNbBlock(NbRepos):
  repos: seq[Repo]
  toHtml:
    var s = """<div class="repos">"""
    for r in blk.repos:
      s.add &"""<div class="repo {r.tag}"><span class="repo-tag">{tagLabel(r.tag)}</span><span class="repo-name">{esc(r.name)}</span><span class="repo-size">{inlineMd(r.size)}</span><span class="repo-what">{inlineMd(r.what)}</span></div>"""
    s & "</div>"

template nbRepos*(trepos: seq[Repo]) =
  ## Repositories, one card each, coloured by where they would live.
  nb.add newNbRepos(repos = trepos)

type Phase* = object
  ## one phase of the plan
  n*, title*, goal*, milestone*: string

newNbBlock(NbPhases):
  phases: seq[Phase]
  toHtml:
    var s = """<ol class="phases">"""
    for p in blk.phases:
      s.add &"""<li class="phase"><span class="phase-n">{esc(p.n)}</span><span class="phase-title">{inlineMd(p.title)}</span><span class="phase-goal">{inlineMd(p.goal)}</span><span class="phase-mile"><b>Milestone</b> {inlineMd(p.milestone)}</span></li>"""
    s & "</ol>"

template nbPhases*(tphases: seq[Phase]) =
  ## The phases, in order, each with its goal and the milestone that ends it.
  nb.add newNbPhases(phases = tphases)

newNbBlock(NbHero):
  svg: string
  caption: string
  toHtml:
    &"""<figure class="hero">{blk.svg}<p>{inlineMd(blk.caption)}</p></figure>"""

template nbHero*(tsvg, tcaption: string) =
  ## The picture at the top: a drawing (an SVG file of the page's own) on the sea band.
  nb.add newNbHero(svg = tsvg, caption = tcaption)
