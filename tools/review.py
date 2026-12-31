#!/usr/bin/env python3
"""Put narry's review mode on every page, and on the index: the reader selects text, comments, talks, exports.

    python3 tools/review.py                   # add or refresh it on every page
    python3 tools/review.py --check           # exit 1 if a page lacks the current one (CI)
    python3 tools/review.py --sync [COMMIT]   # copy it again from narry (default: main), then refresh every page

A page may say its settings in `<div id="review" data-page data-title data-source>` (nbReview does); one that
does not gets them from its title and its folder. The files put in are those of shared/review/. The button is
beside the back-link, written by backlink.py. Running it again replaces what it wrote.
"""
import datetime, html, pathlib, re, subprocess, sys, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
SHARED = ROOT / "shared" / "review"
CSS_BEGIN, CSS_END = "<!-- claude-artifacts:review-style -->", "<!-- /claude-artifacts:review-style -->"
BEGIN, END = "<!-- claude-artifacts:review -->", "<!-- /claude-artifacts:review -->"
BACKLINK = "<!-- claude-artifacts:backlink -->"
HELP = "https://pietroppeter.github.io/narry/review-a-page/"

MAIN = "document.querySelector('main')"

# The bar leaves room for the button, which stands in the corner at the bottom left.
OURS = """mark.rv-mark.rv-current { background: color-mix(in oklab, var(--secondary) 45%, transparent); }
/* the ? window, without what a page does to its own headings and lists */
dialog.rv-help h2 { all: unset; display: block; margin: 0 0 .6rem; font: 700 1.3rem/1.2 var(--font); }
dialog.rv-help h2::before, dialog.rv-help h2::after, dialog.rv-help li::before, dialog.rv-help li::after { content: none !important; display: none !important; }
dialog.rv-help ul { display: block; list-style: disc; padding-left: 1.2rem; }
dialog.rv-help li { all: revert; margin: 0 0 .4rem; }
body.rv-on .rv-bar { max-width: calc(100vw - 76px); }
body.rv-on .rv-bar.rv-talking { width: min(22rem, calc(100vw - 76px)); }
"""
# For a page whose look does not define the colours the review mode reads: its own, whatever the page's names mean.
PLAIN = """.rv-bar, .rv-panel, dialog.rv-sheet, dialog.rv-zoom, .rv-dot { --paper: #fffdf8; --ink: #1f1f1f; --surface: #f6f3ec;
  --line: #c9c4ba; --shade: #e7e2d8; --muted: #6b675f; --secondary: #6aa9d6; --secondary-soft: #d6e8f5; --secondary-text: #1d5f8c;
  --primary: #8a3550; --primary-text: #8a3550; --warning: #e0a100; --font: system-ui, sans-serif; --mono: ui-monospace, monospace; }
.rv-enter, .rv-enter .rv-version { color: inherit; }
mark.rv-mark { background: color-mix(in srgb, #6aa9d6 35%, transparent); box-shadow: 0 2px 0 #6aa9d6; }
mark.rv-mark.rv-current { background: color-mix(in srgb, #6aa9d6 65%, transparent); }
"""
# Settings that git gives, which a check does not compare: CI has no history.
FROM_GIT = re.compile(r' data-(?:version|commit|updated)="[^"]*"')


def git(*args):
    r = subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else ""


def history():
    """The branch to count on, or None where the history is not whole."""
    if git("rev-parse", "--is-shallow-repository") != "false":
        return None
    return "origin/main" if git("rev-parse", "--verify", "-q", "origin/main") else "HEAD"


def revision(source, base):
    """How many commits of main changed the source (one more when it is changed here), the last one, and its day."""
    log = git("log", "--format=%h|%cs", base, "--", source).splitlines()
    commit, day = log[0].split("|") if log else ("", datetime.date.today().isoformat())
    n = len(log)
    if source != "index.html" and not source.endswith("/index.html"):   # a page that is its own source: this tool changes it
        if not log or git("diff", "--name-only", base, "--", source):
            n, day = n + 1, datetime.date.today().isoformat()
    d = datetime.date.fromisoformat(day)
    return str(max(n, 1)), commit, f"{d.day} {d:%b %Y}"


def source_of(slug):
    """The file to change for a page that does not say it."""
    if (ROOT / "data" / f"{slug}.json").exists():
        return f"data/{slug}.json"
    for name in ("index.nim", "template.html", "report.md", "build.nim"):
        if (ROOT / slug / "src" / name).exists():
            return f"{slug}/src/{name}"
    return f"{slug}/index.html" if slug else "index.html"


def attributes(tag):
    return {k: html.unescape(v) for k, v in re.findall(r'data-([a-z-]+)="([^"]*)"', tag)}


def strip(text):
    """The page without its review mode, and the settings it had."""
    settings = {}
    for begin, end in ((CSS_BEGIN, CSS_END), (BEGIN, END)):
        m = re.search(re.escape(begin) + r".*?" + re.escape(end) + r"\n?", text, re.S)
        if m:
            tag = re.search(r'<div id="review"[^>]*>', m[0])
            settings.update(attributes(tag[0]) if tag else {})
            text = text[:m.start()] + text[m.end():]
    # what a page built in another way brings with it: styles, settings, script
    at = text.find("/* the colours and fonts the review mode uses")
    if at >= 0:
        text = text[:at] + text[text.index("</style>", at):]
        text = re.sub(r"<style>\s*</style>\n?", "", text)
        settings["theme"] = "page"
    tag = re.search(r'<div id="review"[^>]*></div>\s*', text)
    if tag:
        settings.update(attributes(tag[0]))
        text = text[:tag.start()] + text[tag.end():]
    text = re.sub(r"<script>\s*document\.addEventListener\('DOMContentLoaded', function \(\) \{\n// (?:Review mode for a nimib page|Talk:).*?</script>\n?",
                  "", text, flags=re.S)
    return re.sub(r'(<p class="rv-enter">).*?</p>', r"\1</p>", text), settings


def apply(text, slug, base=None):
    """The page with the current review mode. Without a history (`base`), the revision it had stays."""
    text, old = strip(text)
    if not re.search(r"<main\b|<[a-z]+[^>]* data-review-root\b", text):
        raise ValueError("no <main>: the review mode needs to know what holds the page's text")
    source = old.get("source") or source_of(slug)
    if base and (ROOT / source).exists():
        version, commit, updated = revision(source, base)
    else:   # a page made in another repository keeps what its build said
        version, commit, updated = old.get("version", "1"), old.get("commit", ""), old.get("updated", "")
    lang = re.search(r'<html[^>]*\blang="([a-z]+)', text)
    title = old.get("title") or html.unescape(re.search(r"<title>(.*?)</title>", text, re.S)[1].strip())
    settings = {"page": old.get("page") or slug or "index", "title": title, "source": source,
                "version": version, "commit": commit, "updated": updated,
                "talk-languages": "it-IT en-US" if lang and lang[1] == "it" else "en-US it-IT",
                "help": HELP, "theme": old.get("theme", "plain")}
    tag = "".join(f' data-{k}="{html.escape(v)}"' for k, v in settings.items())
    css = (SHARED / "review.css").read_text(encoding="utf-8") + OURS + (PLAIN if settings["theme"] == "plain" else "")
    js = "".join((SHARED / f).read_text(encoding="utf-8") for f in ("talk.js", "review.js"))
    # a page whose <main> is not all of its text, or is drawn by a program, marks what holds it with data-review-root
    if js.count(MAIN) != 1:
        sys.exit("review.js looks for the page's text in another way: change MAIN in tools/review.py")
    js = js.replace(MAIN, f"(document.querySelector('[data-review-root]') || {MAIN})")
    head = text.index("</head>")
    text = text[:head] + f"{CSS_BEGIN}\n<style>\n{css}</style>\n{CSS_END}\n" + text[head:]
    at = text.rfind(BACKLINK)
    if at < 0:
        at = text.lower().rindex("</body>")
    return (text[:at] + f"{BEGIN}\n<div id=\"review\" hidden{tag}></div>\n<script>\n"
            f"document.addEventListener('DOMContentLoaded', function () {{\n{js}}});\n</script>\n{END}\n" + text[at:])


def same(a, b):
    """Whether two versions of a page differ only in what git says of its source."""
    return FROM_GIT.sub("", a) == FROM_GIT.sub("", b)


def pages():
    return [ROOT / "index.html"] + sorted(ROOT.glob("*/index.html"))


def sync(ref):
    """Copy the review mode from narry: its two scripts, its styles, and the icon of its button."""
    line = git("ls-remote", "https://github.com/pietroppeter/narry", ref)
    commit = line.split()[0] if line else ref

    def get(path):
        with urllib.request.urlopen(f"https://raw.githubusercontent.com/pietroppeter/narry/{commit}/{path}") as r:
            return r.read().decode()

    def found(pattern, text, what):
        m = re.search(pattern, text, re.S)
        if not m:
            sys.exit(f"narry {commit}: {what} is not where it was; nothing copied")
        return m[1]
    nim, theme = get("docs/review.nim"), get("docs/theme.nim")
    css = found(r'const reviewRules = """\n(.*?)"""', nim, "the styles")
    quaderno = found(r'const reviewQuaderno = """\n(.*?)"""', nim, "the quaderno's styles")
    css += re.sub(r"(?m)^(?=\S)", 'html[data-tema="quaderno"] ', quaderno)   # one selector on a line
    files = {"review.css": css, "review.js": get("docs/assets/review.js"), "talk.js": get("docs/assets/talk.js"),
             "icon.svg": found(r'(?:review|pencil)Mark = svgUrl\("""(.*?)"""\)', theme, "the icon") + "\n",
             "VERSION": commit + "\n"}
    for name, text in files.items():
        (SHARED / name).write_text(text, encoding="utf-8")
    print(f"review mode copied from narry {commit}")


def main():
    args = sys.argv[1:]
    if "--sync" in args:
        sync((args[args.index("--sync") + 1:] or ["main"])[0])
        import backlink   # reads the icon
        backlink.refresh()
    check = "--check" in args
    base = None if check else history()
    if not check and base is None:
        print("no whole history here (git fetch --unshallow): page revisions stay as they are")
    bad = []
    for p in pages():
        name = str(p.relative_to(ROOT))
        text = p.read_text(encoding="utf-8")
        try:
            new = apply(text, "" if p.parent == ROOT else p.parent.name, base)
        except ValueError as e:
            sys.exit(f"{name}: {e}")
        if not same(text, new) if check else text != new:
            bad.append(name)
            if not check:
                p.write_text(new, encoding="utf-8")
    if check and bad:
        sys.exit("missing or old review mode (run python3 tools/review.py):\n" + "\n".join(f"  {b}" for b in bad))
    print("ok" if check else f"updated {len(bad)} page(s)")


if __name__ == "__main__":
    main()
