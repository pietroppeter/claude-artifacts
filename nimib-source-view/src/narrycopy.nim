## Refreshes ../narry/index.html, the copy of narry's post in the source view, without building narry again:
## it puts in the source view's current script and style, and keeps the header at the top of the screen. (Bubble
## Star is narry's own, already in the header.) Run it after a change to lib/sourceview.{js,css}:
##   nim r narrycopy.nim
import std/[strutils, os]

const page = currentSourcePath().parentDir / ".." / "narry" / "index.html"
const lib = currentSourcePath().parentDir / "lib"
const hostBegin = "<!-- sv-host -->"
const hostEnd = "<!-- /sv-host -->"
const host = hostBegin & """<style>
body > header { position: sticky; top: 0; z-index: 70; background: var(--paper); }
html { scroll-padding-top: 64px; }
@media print { body > header { position: static; } }
</style>""" & hostEnd

proc between(s, a, b: string, into: string): string =
  let i = s.find(a)
  doAssert i >= 0, "not found: " & a
  let j = s.find(b, i + a.len)
  doAssert j >= 0, "not found: " & b
  s[0 ..< i + a.len] & into & s[j .. ^1]

var s = readFile(page)
let css = readFile(lib / "sourceview.css").strip
let js = readFile(lib / "sourceview.js").strip
let i = s.find("<style>/* sourceview.css")
doAssert i >= 0
s = s[0 ..< i] & between(s[i .. ^1], "<style>", "</style>\n<script>// sourceview.js", css)
let k = s.find("</style>\n<script>// sourceview.js")
s = s[0 ..< k] & between(s[k .. ^1], "</style>\n<script>", "</script>", js)
let h = s.find(hostBegin)
if h >= 0: s = s[0 ..< h] & host & s[s.find(hostEnd) + hostEnd.len .. ^1]
else: s = s.replace("</head>", host & "\n</head>")
writeFile(page, s)
echo "refreshed ", page
