#!/usr/bin/env python3
"""Add (or refresh) the small "← Claude artifacts" link on every page, and the review button beside it.

The index page gets the button alone. The button does nothing by itself: tools/review.py adds what it opens.

The snippet also sets text-size-adjust on <html>, so iOS Safari does not inflate the text
in code blocks that scroll sideways (every page gets it, whoever built it).

Inserts a self-contained snippet before </body> in each <slug>/index.html,
between marker comments, so re-running replaces it instead of duplicating it.

    python3 tools/backlink.py          # add/refresh on every page
    python3 tools/backlink.py --check  # exit 1 if a page lacks the current snippet (CI)
"""
import pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
INDEX_URL = "https://pietroppeter.github.io/claude-artifacts/"
BEGIN, END = "<!-- claude-artifacts:backlink -->", "<!-- /claude-artifacts:backlink -->"

ICON = (ROOT / "shared" / "review" / "icon.svg").read_text(encoding="utf-8").strip()


def snippet(link=True):
    a = f'<a id="ca-backlink" href="{INDEX_URL}" title="All Claude artifacts">&larr; Claude artifacts</a>' if link else ""
    return f"""{BEGIN}
<style>
html{{-webkit-text-size-adjust:100%;text-size-adjust:100%}}
#ca-corner{{all:initial;position:fixed;z-index:2147483647;left:max(10px,env(safe-area-inset-left,0px));bottom:max(10px,env(safe-area-inset-bottom,0px));
display:flex;align-items:center;gap:6px;--ca-ink:#1f1a22;--ca-paper:rgba(251,250,252,.96);--ca-line:rgba(0,0,0,.14)}}
#ca-backlink,#ca-review{{all:initial;box-sizing:border-box;cursor:pointer;color:var(--ca-ink);background:var(--ca-paper);
border:1px solid var(--ca-line);border-radius:999px;box-shadow:0 1px 3px rgba(0,0,0,.12);-webkit-backdrop-filter:blur(4px);backdrop-filter:blur(4px)}}
#ca-backlink{{font:500 12px/1 system-ui,-apple-system,"Segoe UI",sans-serif;padding:6px 10px}}
#ca-backlink:hover,#ca-backlink:focus-visible{{text-decoration:underline}}
#ca-review{{display:flex;align-items:center;justify-content:center;width:44px;height:44px}}
#ca-review[hidden]{{display:none}}
#ca-review svg{{width:21px;height:21px;color:inherit}}
#ca-review:focus-visible{{outline:2px solid currentColor;outline-offset:2px}}
#ca-review[aria-pressed="true"]{{color:var(--ca-paper);background:var(--ca-ink)}}
@media (prefers-color-scheme:dark){{#ca-corner{{--ca-ink:#ece6ef;--ca-paper:rgba(23,19,26,.94);--ca-line:rgba(255,255,255,.18)}}}}
@media print{{#ca-corner{{display:none}}}}
body.rv-on #ca-backlink{{display:none}}
</style>
<nav id="ca-corner" aria-label="This page">{a}<button type="button" id="ca-review" data-review-button hidden>{ICON.replace("#000", "currentColor")}</button></nav>
{END}"""


BLOCK = re.compile(re.escape(BEGIN) + r".*?" + re.escape(END) + r"\n?", re.S)


def pages():
    return [ROOT / "index.html"] + sorted(ROOT.glob("*/index.html"))


def apply(text, link=True):
    text = BLOCK.sub("", text)
    i = text.lower().rfind("</body>")
    if i < 0:
        raise ValueError("no </body>")
    return text[:i] + snippet(link) + "\n" + text[i:]


def refresh(check=False):
    """The pages that lacked the current snippet, now written unless it is a check."""
    bad = []
    for p in pages():
        text = p.read_text(encoding="utf-8")
        new = apply(text, link=p.parent != ROOT)
        if new != text:
            bad.append(p.relative_to(ROOT))
            if not check:
                p.write_text(new, encoding="utf-8")
    return bad


def main():
    check = "--check" in sys.argv
    bad = refresh(check)
    if check and bad:
        print("missing or stale back-link (run python3 tools/backlink.py):")
        print("\n".join(f"  {b}" for b in bad))
        sys.exit(1)
    print(("ok" if check else f"updated {len(bad)} page(s)"))


if __name__ == "__main__":
    main()
