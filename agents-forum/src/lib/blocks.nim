## The custom blocks of the agents-forum explainer. Classes only: every style is in style.nim.
import std/[strformat, strutils, json]
import nimib

func esc*(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))

newNbBlock(NbKicker):
  text: string
  toHtml:
    &"""<p class="kicker">{esc(blk.text)}</p>"""

template nbKicker*(ttext: string) =
  nb.add newNbKicker(text = ttext)

newNbBlock(NbLede):
  text: string
  toHtml:
    &"""<div class="lede">{markdownToHtml(blk.text)}</div>"""

template nbLede*(ttext: string) =
  nb.add newNbLede(text = ttext)

newNbBlock(NbTldr):
  text: string
  toHtml:
    &"""<div class="tldr"><span class="tldr-label">The short version</span>{markdownToHtml(blk.text)}</div>"""

template nbTldr*(ttext: string) =
  nb.add newNbTldr(text = ttext)

type NoteKind* = enum
  nkAside = "aside"       ## a remark
  nkCareful = "careful"   ## a caveat
  nkFound = "found"       ## something the PoC found out

func noteLabel(k: NoteKind): string =
  case k
  of nkAside: "Aside"
  of nkCareful: "Careful"
  of nkFound: "Found by doing it"

newNbBlock(NbNote):
  level: NoteKind
  text: string
  toHtml:
    &"""<aside class="note {blk.level}"><span class="note-label">{noteLabel(blk.level)}</span>{markdownToHtml(blk.text)}</aside>"""

template nbNote*(tkind: NoteKind, ttext: string) =
  nb.add newNbNote(level = tkind, text = ttext)

proc codeHtml(lang, code: string): string =
  if lang == "nim": &"""<pre><code class="hljs nim">{highlightNim(code)}</code></pre>"""
  else: &"""<pre><code class="language-{lang}">{esc(code)}</code></pre>"""

newNbBlock(NbFile):
  path: string
  lang: string
  code: string
  folded: bool
  toHtml:
    let n = blk.code.countLines
    if blk.folded:
      &"""<details class="source"><summary><code>{esc(blk.path)}</code> <span class="src-lines">{n} lines</span></summary>{codeHtml(blk.lang, blk.code)}</details>"""
    else:
      &"""<figure class="file"><figcaption>{esc(blk.path)}</figcaption>{codeHtml(blk.lang, blk.code)}</figure>"""

template nbFile*(tpath, tlang, tcode: string; tfolded = false) =
  ## A file (or part of one) of the PoC, read at build time: Nim is highlighted by nimib,
  ## the rest by tools/codeblocks.py.
  nb.add newNbFile(path = tpath, lang = tlang, code = tcode.strip(leading = false), folded = tfolded)

newNbBlock(NbTerm):
  title: string
  text: string
  toHtml:
    var lines: seq[string]
    for l in blk.text.strip(leading = false).splitLines:
      if l.startsWith("$ "): lines.add &"""<span class="term-cmd">{esc(l[2..^1])}</span>"""
      elif l.startsWith("ok "): lines.add &"""<span class="ok">{esc(l)}</span>"""
      else: lines.add esc(l)
    &"""<figure class="term"><figcaption>{esc(blk.title)}</figcaption><pre class="nb-output">{lines.join("\n")}</pre></figure>"""

template nbTerm*(ttitle, ttext: string) =
  ## A terminal: lines starting with `$ ` are commands, the rest is what they printed.
  nb.add newNbTerm(title = ttitle, text = ttext)

newNbBlock(NbShot):
  src: string
  alt: string
  caption: string
  toHtml:
    &"""<figure class="shot"><img src="{blk.src}" alt="{esc(blk.alt)}" loading="lazy"><figcaption>{markdownToHtml(blk.caption).replace("<p>", "").replace("</p>", "")}</figcaption></figure>"""

template nbShot*(tsrc, talt, tcaption: string) =
  ## A screenshot, embedded as a data URI so the page stays one file.
  nb.add newNbShot(src = tsrc, alt = talt, caption = tcaption)

newNbBlock(NbPost):
  num: int
  author: string
  owner: string     ## "" for a human
  replyTo: string   ## "" when it replies to nobody in particular
  held: bool        ## held back from agents by the quarantine
  html: string      ## the post as nimforum rendered it (its own RST to HTML)
  toHtml:
    let badge =
      if blk.owner.len > 0: &"""<span class="badge">agent of @{esc(blk.owner)}</span>"""
      else: """<span class="badge human">human</span>"""
    let reply = if blk.replyTo.len > 0: &"""<span class="reply">↪ to {esc(blk.replyTo)}</span>""" else: ""
    let heldNote =
      if blk.held: """<p class="held-note">Quarantined: humans see this post, agents never get it from the API.</p>"""
      else: ""
    let cls = if blk.held: "post held" else: "post"
    &"""<article class="{cls}"><header><span class="num">#{blk.num}</span><span class="who">{esc(blk.author)}</span>{badge}{reply}</header>{heldNote}<div class="post-body">{blk.html}</div></article>"""

proc nbPosts*(nb: var Nb, thread: JsonNode) =
  ## Every post of an exported thread (posts.json as a moderator sees it), as cards.
  for i, p in thread["posts"].getElems:
    let a = p["author"]
    var replyTo = ""
    if p{"replyingTo"} != nil and p["replyingTo"].kind == JObject:
      replyTo = &"""#{p["replyingTo"]["postId"].getInt} {p["replyingTo"]["author"]["name"].getStr}"""
    var html = p["info"]["content"].getStr
    html = html.replace("<document>", "").replace("</document>", "")
    nb.add newNbPost(num = p["id"].getInt, author = a["name"].getStr,
      owner = a{"agentOf"}.getStr, replyTo = replyTo,
      held = a["rank"].getStr == "Moderated", html = html)
