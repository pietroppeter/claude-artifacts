#!/usr/bin/env python3
"""Build the two living pages, ideas/ and upstream/, from data/ideas.json and data/upstream.json.

    python3 tools/lists.py          # write both pages, with what codeblocks.py, backlink.py and review.py add
    python3 tools/lists.py --check  # exit 1 if a page is not what its data says (CI)

It stops when an item names a page or a file that is not in the repository, or a kind or state that is not listed.
"""
import datetime, html, json, pathlib, re, sys
import backlink, codeblocks, review

ROOT = pathlib.Path(__file__).resolve().parent.parent
REPO = "https://github.com/pietroppeter/claude-artifacts/blob/main/"

CSS = """html{-webkit-text-size-adjust:100%}
:root{--bg:#f3f4f6;--card:#fff;--fg:#14161a;--mute:#646a73;--line:#e2e5ea;--accent:#2563eb;--soft:#e8edf7}
@media (prefers-color-scheme:dark){:root{--bg:#0f1115;--card:#181b21;--fg:#e9ecf1;--mute:#9aa2ae;--line:#272b33;--accent:#7aa2ff;--soft:#202836;color-scheme:dark}}
body{margin:0;background:var(--bg);color:var(--fg);font:16px/1.55 system-ui,-apple-system,"Segoe UI",sans-serif}
main{max-width:720px;margin:0 auto;padding:36px max(16px,env(safe-area-inset-right,0px)) 72px max(16px,env(safe-area-inset-left,0px))}
h1{font-size:1.7rem;line-height:1.15;margin:0 0 8px;letter-spacing:-.01em}
h2{font-size:1.25rem;margin:36px 0 10px}
h3{font-size:1.05rem;line-height:1.35;margin:0 0 4px}
a{color:var(--accent)}
.lede{color:var(--mute);margin:0 0 18px}
nav{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:12px 16px}
nav ol{margin:6px 0 0;padding-left:1.3em}
.up{font-size:.75rem;font-weight:500;text-decoration:none;white-space:nowrap;margin-left:.4em}
article{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px 16px;margin:0 0 12px}
article p{margin:.45rem 0}
.meta{color:var(--mute);font-size:.86rem}
.tag{display:inline-block;background:var(--soft);border-radius:6px;padding:1px 8px;margin-right:6px;color:var(--fg)}
.tag.ready{background:var(--accent);color:var(--card)}
dl{margin:.45rem 0;display:grid;grid-template-columns:auto minmax(0,1fr);gap:4px 12px}
dt{color:var(--mute)}dd{margin:0}
code{font:13px/1.4 ui-monospace,Menlo,monospace;background:var(--soft);border-radius:4px;padding:.05em .3em;overflow-wrap:anywhere}
"""


def inline(text):
    """Text with `code`, *italics* and [links](address)."""
    out = html.escape(text, quote=False)
    out = re.sub(r"`([^`]+)`", r"<code>\1</code>", out)
    out = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r'<a href="\2">\1</a>', out)
    return re.sub(r"(?<![\w*])\*([^*]+)\*", r"<em>\1</em>", out)


def day(iso):
    d = datetime.date.fromisoformat(iso)
    return f"{d.day} {d:%b %Y}"


def slug(name):
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")


def origin(item):
    """Where an item comes from: the day, and the page if there is one."""
    page = item.get("page")
    if not page:
        return day(item["on"])
    index = ROOT / page / "index.html"
    if not index.exists():
        sys.exit(f"{item['title']}: no page {page}")
    return f'{day(item["on"])} · from <a href="../{page}/index.html">{page}</a>'


def page(name, title, lede, sections, about):
    contents = "".join(f'<li><a href="#{slug(n)}">{html.escape(n)}</a> ({len(a)})</li>' for n, _, a in sections)
    body = "".join(
        f'<h2 id="{slug(n)}">{html.escape(n)} <a class="up" href="#contents">↑ Contents</a></h2>\n{intro}' + "\n".join(a) + "\n"
        for n, intro, a in sections)
    return backlink.apply(codeblocks.fix(f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title} · Claude Artifacts</title>
<meta name="description" content="{html.escape(about)}">
<style>
{CSS}</style>
</head>
<body>
<main>
<h1>{title}</h1>
<p class="lede">{lede}</p>
<nav id="contents" aria-label="Contents"><strong>Contents</strong><ol>{contents}</ol></nav>
{body}<p class="meta">Built by <a href="{REPO}tools/lists.py">tools/lists.py</a> from <a href="{REPO}data/{name}.json">data/{name}.json</a>.</p>
</main>
</body>
</html>
"""))


def ideas():
    data = json.loads((ROOT / "data/ideas.json").read_text(encoding="utf-8"))
    sections = []
    for g in data["groups"]:
        cards = []
        for i in g["items"]:
            cards.append(
                f'<article id="{slug(i["title"])}"><h3>{inline(i["title"])}</h3>'
                f'<p class="meta">{html.escape(i["by"])}, {origin(i)}</p><p>{inline(i["what"])}</p>'
                f'<dl><dt>Why</dt><dd>{inline(i["why"])}</dd><dt>For</dt><dd>{inline(i["good"])}</dd>'
                f'<dt>Against</dt><dd>{inline(i["bad"])}</dd></dl></article>')
        sections.append((g["name"], "", cards))
    n = sum(len(s[2]) for s in sections)
    return page("ideas", "Ideas", f"{n} things that could be done here and are not started, each with who had the idea, "
                "why it came up, and what speaks for it and against it.", sections,
                "Ideas for this repository and its pages that are not started.")


def upstream():
    data = json.loads((ROOT / "data/upstream.json").read_text(encoding="utf-8"))
    sections = []
    for t in data["targets"]:
        cards = []
        for i in t["items"]:
            if i["kind"] not in data["kinds"] or i["state"] not in data["states"]:
                sys.exit(f"{i['title']}: unknown kind or state")
            if i["state"] in ("sent", "landed") and not i.get("sent"):
                sys.exit(f"{i['title']}: {i['state']}, but no link in `sent`")
            for f in i["here"]:
                if not (ROOT / f).exists():
                    sys.exit(f"{i['title']}: no file {f}")
            here = " ".join(f'<a href="{REPO}{f}"><code>{f}</code></a>' for f in i["here"])
            sent = f' <a href="{i["sent"]}">what was sent</a>' if i.get("sent") else ""
            cards.append(
                f'<article id="{slug(i["title"])}"><h3>{inline(i["title"])}</h3>'
                f'<p class="meta"><span class="tag">{i["kind"]}</span><span class="tag {i["state"]}">{i["state"]}</span>{origin(i)}{sent}</p>'
                f'<p>{inline(i["what"])}</p><p class="meta">Here: {here}</p></article>')
        sections.append((t["name"], f'<p class="meta"><a href="{t["url"]}">{t["url"].removeprefix("https://")}</a></p>', cards))
    items = [i for t in data["targets"] for i in t["items"]]
    ready = sum(i["state"] == "ready" for i in items)
    kinds = "".join(f"<dt>{k}</dt><dd>{v}</dd>" for k, v in data["kinds"].items())
    states = "".join(f"<dt>{k}</dt><dd>{v}</dd>" for k, v in data["states"].items())
    sections.insert(0, ("What the words mean", "", []))
    out = page("upstream", "Upstream debt", f"{len(items)} things that pages here found, fixed or carry, and that another project "
               f"could have. {ready} are ready to send. Pietro chooses what is sent; this page only keeps track.", sections,
               "What the pages of this repository found or fixed that another project could have.")
    out = out.replace("What the words mean</a> (0)", "What the words mean</a>")
    mark = "</h2>\n"
    at = out.index(mark, out.index('id="what-the-words-mean"')) + len(mark)
    return out[:at] + f"<article><dl>{kinds}</dl></article><article><dl>{states}</dl></article>" + out[at:]


def main():
    check = "--check" in sys.argv
    base = None if check else review.history()
    stale = []
    for name, text in (("ideas", ideas()), ("upstream", upstream())):
        path = ROOT / name / "index.html"
        text = review.apply(text, name, base)
        old = path.read_text(encoding="utf-8") if path.exists() else ""
        if not review.same(old, text) if check else old != text:
            stale.append(name)
            if not check:
                path.parent.mkdir(exist_ok=True)
                path.write_text(text, encoding="utf-8")
    if check and stale:
        sys.exit("not what the data says (run python3 tools/lists.py): " + ", ".join(stale))
    print("ok" if check else f"updated {len(stale)} page(s)")


if __name__ == "__main__":
    main()
