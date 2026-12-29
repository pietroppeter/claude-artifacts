## The custom blocks of the loglines-nim page. Classes only: every style is in style.nim.
import std/[os, osproc, strformat, strutils]
import nimib
import tabloid

let src* = currentSourcePath().parentDir.parentDir   ## the src/ folder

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
  ## The message that started the page, verbatim.
  nb.add newNbPrompt(who = twho, date = tdate, text = ttext)

type NoteKind* = enum
  nkIdea = "idea"         ## the point to take away
  nkNim = "nim"           ## the Nim side of it
  nkCareful = "careful"   ## a caveat, or what was not checked

func noteLabel(k: NoteKind): string =
  case k
  of nkIdea: "The idea"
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

# ---------------------------------------------------------------- apps: Nim compiled to JS

proc compileApp*(name: string): string =
  ## Compiles app/<name>.nim to JS (release, the page's own config.nims) and returns the script.
  let outFile = getTempDir() / ("loglines-" & name & ".js")
  let (output, code) = execCmdEx("nim js -d:release --hints:off -o:" & quoteShell(outFile) & " " &
                                 quoteShell(src / "app" / (name & ".nim")), workingDir = src)
  doAssert code == 0, output
  readFile(outFile)

template nbApp*(name: string) =
  ## The script of an app, inlined at the end of the page's content, in a function of its own:
  ## Nim's JS output declares globals (ConstSet1, ...) that would clash between two apps.
  nbRawHtml "<script>(function () {\n" & compileApp(name) & "\n})();</script>"

template nbData*(global, json: string) =
  ## Data for an app, as a global the app reads.
  nbRawHtml "<script>window." & global & " = " & json & ";</script>"

# ---------------------------------------------------------------- Tabloid

const tabloidKeywords = ["DISCOVER HOW TO", "WITH", "OF", "RUMOR HAS IT", "WHAT IF", "LIES!",
  "END OF STORY", "EXPERTS CLAIM", "TO BE", "YOU WON'T WANT TO MISS", "LATEST NEWS ON",
  "IS ACTUALLY", "AND", "OR", "PLUS", "MINUS", "TIMES", "DIVIDED BY", "MODULO", "BEATS",
  "SMALLER THAN", "SHOCKING DEVELOPMENT", "PLEASE LIKE AND SUBSCRIBE"]

proc highlightTabloid*(code: string): string =
  ## Build-time highlighting for Tabloid (no highlighter knows it): keywords, literals, strings,
  ## numbers, with the hljs-* classes the theme colours.
  var i = 0
  while i < code.len:
    let c = code[i]
    if c in {'\'', '"'}:
      var j = i + 1
      while j < code.len and code[j] != c:
        if code[j] == '\\': inc j
        inc j
      result.add "<span class=\"hljs-string\">" & esc(code[i .. min(j, code.high)]) & "</span>"
      i = j + 1
      continue
    if c in {'0'..'9', '.'} and (i == 0 or code[i - 1] in Whitespace + {'(', ','}):
      var j = i
      while j < code.len and code[j] in {'0'..'9', '.'}: inc j
      if j > i and code[i ..< j] != ".":
        result.add "<span class=\"hljs-number\">" & code[i ..< j] & "</span>"
        i = j
        continue
    var matched = false
    if i == 0 or code[i - 1] notin IdentChars:
      for lit in ["TOTALLY RIGHT", "COMPLETELY WRONG"]:
        if code.continuesWith(lit, i):
          result.add "<span class=\"hljs-literal\">" & lit & "</span>"
          i += lit.len
          matched = true
          break
      if not matched:
        for kw in tabloidKeywords:
          let after = i + kw.len
          if code.continuesWith(kw, i) and (after >= code.len or code[after] notin IdentChars):
            result.add "<span class=\"hljs-keyword\">" & esc(kw) & "</span>"
            i = after
            matched = true
            break
    if not matched:
      result.add esc($c)
      inc i

newNbBlock(NbTabloid):
  headline: string
  code: string
  output: string
  toHtml:
    &"""<figure class="tabloid"><figcaption>{inlineMd(blk.headline)}</figcaption><pre><code class="language-tabloid">{highlightTabloid(blk.code)}</code></pre><pre class="nb-output">{esc(blk.output)}</pre></figure>"""

template nbTabloid*(theadline, tcode: string, inputs: seq[string] = @[]) =
  ## A Tabloid code cell: nimib's nbCode, for another language. The program runs when the page is
  ## built, with the Nim port of the interpreter, and its output goes under it.
  nb.add newNbTabloid(headline = theadline, code = tcode.strip, output = runToString(tcode, inputs))
