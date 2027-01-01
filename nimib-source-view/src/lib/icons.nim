## The icons drawn for the source view (2 January 2027 brainstorm): each is SVG on a 24 by 24 grid,
## strokes in currentColor, 1.8 wide, round ends. `a` is the accent (the colour of code), `f` a filled accent.
## The chosen one, A, is also in lib/sourceview.js, which puts it in the page's header: keep the two the same.

type
  Icon* = object
    key*, name*, why*: string
    base*: string        ## what every state draws
    open*, closed*: string  ## the two states; an icon with one state leaves `closed` empty

const lashes = """<path d="M12 14.3v2.3M8.7 13.4l-1.1 2M15.3 13.4l1.1 2"/>"""
const almond = """<path d="M6.5 12Q12 5 17.5 12Q12 19 6.5 12z"/><circle class="f" cx="12" cy="12" r="1.8"/>"""

const allIcons* = [
  Icon(key: "A", name: "Eye in angle brackets", why: "Closed while you read the page, open when its source shows. The lashes make it read as closed, not as a smile.",
    base: """<path d="M4.5 7l-3 5 3 5M19.5 7l3 5-3 5"/>""",
    open: almond, closed: """<path d="M6.5 11.5Q12 17 17.5 11.5"/>""" & lashes),
  Icon(key: "B", name: "Brackets as the eye", why: "The brackets are the eyelids, a pupil inside: the fewest lines, but closed it looks like a smile.",
    base: """<path d="M8.5 5.5L2 12l6.5 6.5M15.5 5.5L22 12l-6.5 6.5"/>""",
    open: """<circle class="f" cx="12" cy="12" r="3.2"/>""", closed: """<path d="M8.5 11.5Q12 15 15.5 11.5"/>"""),
  Icon(key: "C", name: "Eye in curly braces", why: "Softer, and more Nim-like than C-like, but busier when small.",
    base: """<path d="M5.5 4.5H5a2 2 0 0 0-2 2v3.3A2.2 2.2 0 0 1 1.3 12 2.2 2.2 0 0 1 3 14.2v3.3a2 2 0 0 0 2 2h.5M18.5 4.5h.5a2 2 0 0 1 2 2v3.3A2.2 2.2 0 0 0 22.7 12 2.2 2.2 0 0 0 21 14.2v3.3a2 2 0 0 1-2 2h-.5"/>""",
    open: almond),
  Icon(key: "D", name: "Star for a pupil", why: "A sibling of Bubble Star's asterisk, without its bubble; the star is lost at header size.",
    base: """<path d="M4 7l-3 5 3 5M20 7l3 5-3 5"/><path d="M5.8 12Q12 2.5 18.2 12Q12 21.5 5.8 12z"/>""",
    open: """<path class="a" stroke-width="1.4" d="M12 9.8v4.4M10.1 10.9l3.8 2.2M13.9 10.9l-3.8 2.2"/>"""),
  Icon(key: "1", name: "Rail", why: "The coloured lines of the source view, beside the text they made: it shows what the mode does, but says nothing of code.",
    base: """<path class="a" stroke-width="2.6" d="M4 4v7M4 15v5"/><path d="M10 5h10M10 10h7M10 16h10M10 19.5h5"/>"""),
  Icon(key: "2", name: "Peeled corner", why: "Lift the page to find the code underneath: a story in one picture, too much of one at 20 pixels.",
    base: """<path d="M19 11V5a2 2 0 0 0-2-2H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h4"/><path class="a" d="M19 11h-6a2 2 0 0 0-2 2v8z"/><path d="M9 7.5h6M9 11h3"/>"""),
  Icon(key: "3", name: "Two layers", why: "The page in front, its source behind: reads as copy or as stacked windows.",
    base: """<rect x="3" y="3" width="13" height="13" rx="2.5"/><path d="M7 7.5h5M7 11.5h3"/><path class="a" d="M20 8.5a2.5 2.5 0 0 1 1 2v8a2.5 2.5 0 0 1-2.5 2.5h-8a2.5 2.5 0 0 1-2-1"/>"""),
  Icon(key: "4", name: "Braced block", why: "One nimib block held by code: true to how the page is made, close to JSON's braces.",
    base: """<path d="M8 4H7a2 2 0 0 0-2 2v3.5a2.5 2.5 0 0 1-2 2.5 2.5 2.5 0 0 1 2 2.5V18a2 2 0 0 0 2 2h1M16 4h1a2 2 0 0 1 2 2v3.5a2.5 2.5 0 0 0 2 2.5 2.5 2.5 0 0 0-2 2.5V18a2 2 0 0 1-2 2h-1"/><rect class="f" x="9" y="9" width="6" height="6" rx="1.5"/>"""),
  Icon(key: "5", name: "Lens", why: "Inspect: clear, but it reads as search.",
    base: """<circle cx="10.5" cy="10.5" r="7.5"/><path d="M16 16l5 5"/><path class="a" d="M8.8 8l-2.3 2.5 2.3 2.5M12.2 8l2.3 2.5-2.3 2.5"/>"""),
  Icon(key: "6", name: "Star in brackets", why: "Matches Bubble Star and pan-pan, but busy when small, and the frame makes it a button inside a button.",
    base: """<rect x="2" y="4" width="20" height="16" rx="4"/><path d="M7.5 9l-2.5 3 2.5 3M16.5 9l2.5 3-2.5 3"/><path class="a" d="M12 9v6M9.4 10.5l5.2 3M14.6 10.5l-5.2 3"/>"""),
]

proc svgOf*(ic: Icon, size: int, open = true, cls = ""): string =
  ## One icon as an inline SVG. With two states, both are drawn and CSS shows one (class `sv-eye-open`).
  let states = if ic.closed.len == 0: ic.open
               else: """<g class="sv-eye-o">""" & ic.open & """</g><g class="sv-eye-x">""" & ic.closed & "</g>"
  let on = if open and ic.closed.len > 0: " sv-eye-open" else: ""
  "<svg class=\"sv-icon" & on & (if cls.len > 0: " " & cls else: "") & "\" width=\"" & $size & "\" height=\"" & $size &
    "\" viewBox=\"0 0 24 24\" aria-hidden=\"true\"><g>" & ic.base & states & "</g></svg>"
