# Bubble Star, the review mode, shared

One copy of [narry](https://github.com/pietroppeter/narry)'s review mode for every page of this repository, the index
included. A reader opens it with the button at the bottom left, a speech bubble with a star (Pietro's name for it:
Bubble Star), then selects text and comments, or talks, and exports it all as Markdown for a coding agent.
narry's page [How to review a page](https://pietroppeter.github.io/narry/review-a-page/) explains it to a reader.

- `review.js`, `talk.js`, `review.css`, `icon.svg`: narry's, as they are at the commit in `VERSION`. Don't edit them:
  change the review mode in narry, then take it again, which refreshes every page too:

  ```sh
  python3 tools/review.py --sync            # narry's main; or: --sync <commit>
  ```

- `review.nim`: ours. `nbReview` for a nimib page: it only says which page this is.

`tools/review.py` puts the styles, the settings and the two scripts in each page, so a page stays one file that works as
an artifact and offline. `tools/backlink.py` puts the button beside the link to the index.

A page needs nothing for it: its title, its folder and git give the settings. A page whose look defines the colours the
review mode reads (`--paper`, `--ink`, `--surface`, `--line`, `--shade`, `--muted`, `--secondary`, `--secondary-soft`,
`--primary-text`, `--neutral-1`, `--font`, `--mono`) says so with `nbReview`, or with `data-theme="page"` on an empty
`<div id="review">`; any other page gets plain colours. In a nimib page:

```nim
switch("path", thisDir() / ".." / ".." / "shared" / "review")   # config.nims
```

```nim
import review
nbInit
nbReview(tpage = "my-page", tsource = "my-page/src/index.nim")
```

The text a reader can comment on is the page's `<main>`, or the element with `data-review-root`. The line
*Page revision N · edited D* goes under the `.lede` or the title, or where `nbVersion()` stands; N is how many commits
of `main` changed the page's source.
