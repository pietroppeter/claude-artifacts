#!/usr/bin/env python3
"""Builds ../index.html from body.html, style.css and widgets.js.

    python3 build.py        # then the post-build tools of AGENTS.md

The table of contents is made from the h2/h3 headings of body.html (each needs an id),
and every one of them gets a small "↑ Contents" link.
"""
import html, pathlib, re

here = pathlib.Path(__file__).resolve().parent
body = (here / "body.html").read_text()
css = (here / "style.css").read_text()
js = (here / "widgets.js").read_text()

HEAD = re.compile(r'<h([23]) id="([^"]+)">(.*?)</h\1>', re.S)
items, open_sub = [], False
toc = ['<nav id="contents" aria-label="Contents"><h2 class="toc-title">Contents</h2><ol>']
for m in HEAD.finditer(body):
    level, hid, text = m.group(1), m.group(2), re.sub(r"<[^>]+>", "", m.group(3))
    if level == "2":
        if open_sub: toc.append("</ol></li>"); open_sub = False
        elif items: toc.append("</li>")
        toc.append(f'<li><a href="#{hid}">{text}</a>')
    else:
        if not open_sub: toc.append("<ol>"); open_sub = True
        toc.append(f'<li><a href="#{hid}">{text}</a></li>')
    items.append(hid)
toc.append("</ol></li>" if open_sub else "</li>")
toc.append("</ol></nav>")

body = HEAD.sub(lambda m: f'<h{m.group(1)} id="{m.group(2)}">{m.group(3)}'
                f' <a class="up" href="#contents">↑ Contents</a></h{m.group(1)}>', body)
assert "<!--TOC-->" in body
body = body.replace("<!--TOC-->", "\n".join(toc))

title = "“Hire me ;-)” Araq, Nimony and Anthropic's Rattle"
search = ("An article that evaluates GitHub issue 36 on anthropics/rattle, where Araq says Nimony does the same as Rattle in 300,000 lines instead of 13 million. "
          "It compares the two languages and their formal verification, with a line-count bar chart, a toy prover for facts of the shape a <= b + c, and a ladder of claims to tap. "
          "Styled as a fight poster in cream, yellow and green. Also: Nim 3, AnTT, contracts, requires and ensures.")
page = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>{html.escape(title)}</title>
<meta name="claude:search" content="{html.escape(search)}">
<style>
{css}</style>
</head>
<body>
{body}
<script>
{js}</script>
</body>
</html>
"""
(here.parent / "index.html").write_text(page)
print("wrote", here.parent / "index.html", len(page), "bytes,", len(items), "headings")
