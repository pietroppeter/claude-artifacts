# claude-artifacts

Static pages made with Claude, served by GitHub Pages from `main` (root). No build step.

## Adding a page
- One folder per page, kebab-case slug: `<slug>/index.html`.
- `index.html` must be a complete standalone document (`<!doctype html>`, `<html lang>`, `<head>` with charset + viewport meta, `<title>`, `<body>`).
  claude.ai artifact sources are fragments (no doctype/head/body) — wrap them; include the small reset the artifact skeleton provides
  (`body{margin:0}`, `[hidden]{display:none!important}`, safe-area padding on `:root`).
- No runtime dependency on claude.ai: no `window.claude.*` capabilities. If a page relied on them, replace with static data or drop the feature.
- Put any scripts/data used to generate the page in `<slug>/src/` so it can be regenerated.
- Add an entry (newest first) to both the root `index.html` list and the `README.md` table.
- After adding or regenerating any page, run the post-build tools, in this order:
  ```
  pip install pygments              # once
  python3 tools/codeblocks.py       # highlight every code block, make it scroll inside its box
  python3 tools/backlink.py         # "← Claude artifacts" link, the review button + -webkit-text-size-adjust
  python3 tools/review.py           # the review mode the button opens (needs the whole git history)
  node tools/phonecheck.js          # check code blocks at 390px; must print only ✓
  ```
  `backlink.py` adds the small link back to the index before `</body>`, plus `-webkit-text-size-adjust:100%` on `html`;
  `codeblocks.py` adds a style block before `</head>` and highlights blocks at build time (both between marker comments; re-running replaces, never duplicates).
  Page generators (`src/build.py`, nimib `index.nim`) overwrite `index.html`, so run them again after every rebuild.
  Don't hand-edit or restyle the link inside a page: change `tools/backlink.py` and re-run it on all pages.
- Keep the root `index.html` in its basic style: a card grid with one `<li>` per page (link to `<slug>/index.html`, not `<slug>/`, so branch previews and local files work too; `<time>`, short description `<p>`; the card clamps it to four lines), no per-page theming.
- CI (`.github/workflows/check-pages.yml`) fails if any page lacks the current back-link, has an unhighlighted code block,
  lacks the current review mode,
  or is missing from `index.html` or `README.md`. Run `python3 tools/backlink.py --check && python3 tools/codeblocks.py --check && python3 tools/review.py --check` before pushing.
- Pages here are public: check with Pietro before adding anything with personal or private data.

## Ideas and upstream debt
Two living pages, built by `python3 tools/lists.py` from `data/*.json`; CI fails when a page is not what its data says. Never edit their HTML.
- **Ideas** (`data/ideas.json`): an idea is written down when somebody has it, with who, when, why it came up, and what speaks for it
  and against it. It does not start the work. One that starts leaves the list.
- **Upstream debt** (`data/upstream.json`): a page that finds a fault in another project, works around something, or carries a piece that would be
  better there adds an item, in the same pull request, with the files that show it. A small program that shows a fault and belongs to
  no page goes in `data/upstream/`.
- Nothing is sent to another project without Pietro: he chooses. Then the item becomes `sent`, with the link, and `landed` when it is in.
- narry has its own page for what narry carries: an item is on one of the two, not on both.

## Pull requests
- Merge a page's pull request yourself when CI is green: Pietro reads the pages afterwards (his rule, 2026-12-31). Give him the live link.

## Review mode (Bubble Star)
- Every page has narry's review mode, the index too, with its button at the bottom left (Pietro, 2026-12-31). `tools/review.py` puts it in after
  a build: a page has nothing to do, except to hold its text in a `<main>`. `shared/review/README.md` says the rest.
- Don't edit the copy in `shared/review/` nor what is in a page: change it in narry, then `python3 tools/review.py --sync`, which refreshes every page.
- When an export (`format: nimib-review/6`) is pasted in a chat, `source` is the file to change.

## Sharing a page with Pietro
- Every reply that delivers or updates a page links to it, rendered. Don't send only the PR.
- Publish the built `<slug>/index.html` as a claude.ai Artifact, and republish to the same artifact whenever the page changes.
  Put the artifact link in the reply, along with the PR and the GitHub Pages URL
  (`https://pietroppeter.github.io/claude-artifacts/<slug>/`, which is live after merge).
- If the artifact can't be published, link a branch preview instead:
  `https://raw.githack.com/pietroppeter/claude-artifacts/<branch>/<slug>/index.html`.

## Page style
- Tables with [tabelline](https://github.com/pietroppeter/tabelline), diagrams with [nimaki](https://github.com/pietroppeter/nimaki)
  (Pietro's rule, 2026-12-29): write the diagram as Mermaid text and draw it at build time with `render(text).svg`;
  it takes the page's colours from `--pele-*` CSS variables. Exceptions: what nimaki can't draw (a scatter of
  hundreds of dots, a canvas animation) or where its layout isn't good enough. Say on the page why a drawing is hand-made.
- Every page has a table of contents (Pietro's rule, 2026-11-28): a "Contents" list after the intro that links
  every section heading (`h2`, with `h3` nested), and on each of those headings a small "↑ Contents" link back to it.
  Build it from the headings at build time (see `conda-for-nim/src/lib/toc.nim`), not by hand, so it can't drift.
- Pick a visual style that fits each explainer's subject: palette, typefaces, motifs. Don't reuse the previous page's theme by default.
- Code blocks are where pages keep breaking on a phone. `tools/phonecheck.js` checks all of this; the rules behind it:
  - Keep code small: 12.5–13px for code blocks and outputs, smaller than body text. nimib's own head style sets
    `pre > code {font-size:1.2em}` *after* your theme, so a theme rule `pre code {font: 13px ...}` loses (that gave 20px code).
    Write code rules as `body pre > code` (and `body pre.nb-output`). Water.css and other base themes do the same thing.
  - Every block scrolls sideways inside its own box. Put `overflow-x:auto` on `pre` (including `pre.nb-output`, which has
    no `<code>` inside) and on `pre > code`: if `code` is `display:block` with its own background or border and only `pre`
    scrolls, the box stops at the screen edge and the text runs on past it. `codeblocks.py` adds both rules.
  - Highlight every code block, at build time. claude.ai artifacts may block CDN scripts and styles, and the CDN highlight.js has no Nim
    grammar, so client-side highlighting shows plain text there. nimib's `nbCode` blocks are already highlighted
    (`highlightNim`); markdown fences, raw `<pre>`, and non-nimib pages are done by `codeblocks.py` (Pygments, emitting the same
    `hljs-*` classes). Give non-Nim blocks a `language-X` class on `<code>`; mark output blocks `pre.out`, `pre.nb-output`
    or `code.language-text` so they are left plain. If the page has no `.hljs-*` colours, `codeblocks.py` adds a light theme;
    a dark-code page should bring its own.
  - Check a phone-width screenshot before publishing, and publish only after `phonecheck.js` passes.

## When a source can't be read
- If a site is blocked by the environment's network policy, tell Pietro what couldn't be read and give him a copy-pastable
  list of the hosts to allow, one per line in a code block. He decides whether to add them.
