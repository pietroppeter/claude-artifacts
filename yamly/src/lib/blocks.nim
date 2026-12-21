## The custom blocks of the yamly page. Classes only: every style is in style.nim.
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
  ## The short version, in a wrapper: a Markdown list.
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
  nkSour = "sour"         ## something that bites
  nkNim = "nim"           ## the Nim side of it
  nkCareful = "careful"   ## a caveat, or what was not checked

func noteLabel(k: NoteKind): string =
  case k
  of nkIdea: "The idea"
  of nkSour: "Sour bit"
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

newNbBlock(NbYaml):
  caption: string
  yaml: string
  toHtml:
    &"""<figure class="yamldoc"><figcaption>{inlineMd(blk.caption)}</figcaption><pre><code class="language-yaml">{esc(blk.yaml)}</code></pre></figure>"""

template nbYaml*(tcaption, tyaml: string) =
  ## A YAML document shown as a little card (highlighted by tools/codeblocks.py).
  nb.add newNbYaml(caption = tcaption, yaml = tyaml)

type Jar* = object
  ## one jar on the shelf: a library in a sentence
  name*, by*, url*, tag*, what*: string

newNbBlock(NbShelf):
  jars: seq[Jar]
  toHtml:
    var s = """<div class="shelf">"""
    for j in blk.jars:
      s.add &"""<div class="jar {j.tag}"><a class="jar-name" href="{j.url}">{esc(j.name)}</a><span class="jar-by">{esc(j.by)}</span><span class="jar-what">{inlineMd(j.what)}</span></div>"""
    s & "</div>"

template nbShelf*(tjars: seq[Jar]) =
  ## The candy shelf: one jar per library, coloured by kind.
  nb.add newNbShelf(jars = tjars)

type Todo* = object
  done*: bool
  text*: string

newNbBlock(NbChecklist):
  title: string
  items: seq[Todo]
  toHtml:
    var s = &"""<div class="checklist"><span class="checklist-title">{inlineMd(blk.title)}</span><ul>"""
    for it in blk.items:
      let cls = if it.done: "done" else: "todo"
      s.add &"""<li class="{cls}">{inlineMd(it.text)}</li>"""
    s & "</ul></div>"

template nbChecklist*(ttitle: string, titems: seq[Todo]) =
  ## A list of things done (a sweet) or to do (an empty wrapper).
  nb.add newNbChecklist(title = ttitle, items = titems)

newNbBlock(NbFold):
  title: string
  body: string    ## Markdown
  toHtml:
    &"""<details class="fold"><summary>{inlineMd(blk.title)}</summary>{markdownToHtml(blk.body)}</details>"""

template nbFold*(ttitle, tbody: string) =
  ## Something long, folded.
  nb.add newNbFold(title = ttitle, body = tbody)

newNbBlock(NbPlayground):
  caption: string
  toHtml:
    &"""<figure class="pg" id="playground"><div class="pg-bar"><label for="pg-type">Must fit the Nim type</label>
<select id="pg-type"><option value="package">Package (the nimble-like one)</option><option value="server">Server config</option>
<option value="post">Post front matter</option><option value="json">JsonNode (any YAML in the dialect)</option></select>
<span class="pg-badge" id="pg-badge"></span></div>
<textarea id="pg-yaml" rows="8" spellcheck="false" autocapitalize="off" autocomplete="off" aria-label="YAML to check"></textarea>
<pre class="pg-out" id="pg-result"></pre>
<figcaption>{inlineMd(blk.caption)}</figcaption></figure>"""

template nbPlayground*(tcaption: string) =
  ## The live YAML checker (playground.nim, inlined later with nbScript, wires it up).
  nb.add newNbPlayground(caption = tcaption)

newNbBlock(NbFormEditor):
  caption: string
  toHtml:
    &"""<figure class="pg fe" id="form-editor"><div class="fe-cols"><div class="fe-form" id="fe-form"></div>
<div class="fe-side"><span class="pg-badge" id="fe-state"></span>
<textarea id="fe-yaml" rows="16" spellcheck="false" autocapitalize="off" autocomplete="off" aria-label="The same config as YAML"></textarea></div></div>
<figcaption>{inlineMd(blk.caption)}</figcaption></figure>"""

template nbFormEditor*(tcaption: string) =
  ## The form generated from a Nim type, beside its YAML (playground.nim wires it up).
  nb.add newNbFormEditor(caption = tcaption)

newNbBlock(NbScript):
  js: string
  toHtml:
    "<script>" & blk.js & "</script>"

template nbScript*(tjs: string) =
  ## Inline JavaScript at this point of the page (the playgrounds, compiled from Nim).
  nb.add newNbScript(js = tjs)
