import std/strutils, ../src/render
let h = toHtml("# Hi\n\nsee [x](other.md) and [y](a/b.md#top)\n\n|a|b|\n|-|-|\n|1|2|\n", mStatic)
echo h
doAssert "href=\"other.html\"" in h and "href=\"a/b.html#top\"" in h and "<table>" in h
