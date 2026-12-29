## The time logic of loglines, with no drawing in it: entries, work sessions, the calendar,
## periodic tints, the marks of a gutter and the snapping of a tap. Plain Nim, so the same module
## runs natively when the page is built (the examples on the page) and in the browser (the app).
import std/[math, strutils, algorithm]

type
  Who* = enum
    wPietro = "pietro", wClaude = "claude", wFriend = "friend"
  Entry* = object
    ## A note (an instant) or an event (it lasts `dur` seconds). Times are Unix seconds.
    t*, dur*: float
    who*: Who
    repo*, text*: string
  Bookmark* = object
    ## An instant that stays visible at every scale: here, a release tag.
    t*: float
    repo*, name*: string

const
  hour* = 3600.0
  day* = 24 * hour
  week* = 7 * day
  spans* = [day, 8 * day, 64 * day, 512 * day]   ## what each logline shows: ×8 each time
  snaps* = [15 * 60.0, hour, day, week]          ## precision to scale: what a tap snaps to

# ---------------------------------------------------------------- sessions

func sessions*(notes: openArray[Entry], gap = 90 * 60.0, lead = 30 * 60.0): seq[Entry] =
  ## Events from notes: commits less than `gap` apart are one sitting, which starts `lead`
  ## before its first commit (the work before a commit doesn't show in git).
  var ts: seq[float]
  for n in notes: ts.add n.t
  ts.sort()
  var i = 0
  while i < ts.len:
    var j = i
    while j + 1 < ts.len and ts[j + 1] - ts[j] < gap: inc j
    result.add Entry(t: ts[i] - lead, dur: ts[j] - ts[i] + lead, who: wPietro,
                     text: $(j - i + 1) & " commits")
    i = j + 1

# ---------------------------------------------------------------- calendar

type Civil* = object
  year*, month*, day*: int   ## month 1..12
  weekday*: int              ## 0 = Monday
  yday*: int                 ## 0..365
  secs*: float               ## seconds since midnight

func civil*(local: float): Civil =
  ## Calendar date of a local time (seconds since 1970-01-01 00:00 local). Howard Hinnant's
  ## days-to-civil, in floats so it is the same on the JS backend.
  let days = floor(local / day)
  result.secs = local - days * day
  result.weekday = int(floorMod(days + 3, 7.0))   # 1970-01-01 was a Thursday
  let z = days + 719468
  let era = floor(z / 146097)
  let doe = z - era * 146097
  let yoe = floor((doe - floor(doe / 1460) + floor(doe / 36524) - floor(doe / 146096)) / 365)
  let doy = doe - (365 * yoe + floor(yoe / 4) - floor(yoe / 100))
  let mp = floor((5 * doy + 2) / 153)
  result.day = int(doy - floor((153 * mp + 2) / 5) + 1)
  result.month = int(if mp < 10: mp + 3 else: mp - 9)
  result.year = int(yoe + era * 400) + (if result.month <= 2: 1 else: 0)
  const before = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]
  let leap = result.year mod 4 == 0 and (result.year mod 100 != 0 or result.year mod 400 == 0)
  result.yday = before[result.month - 1] + result.day - 1 + (if leap and result.month > 2: 1 else: 0)

func startOfDay*(local: float): float = floor(local / day) * day

const
  monthNames* = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
  dayNames* = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

func hhmm*(c: Civil): string =
  let m = int(c.secs / 60)
  align($(m div 60), 2, '0') & ":" & align($(m mod 60), 2, '0')

func dateLabel*(c: Civil): string = dayNames[c.weekday] & " " & $c.day & " " & monthNames[c.month - 1]

# ---------------------------------------------------------------- periodic tints

func sunElevation*(c: Civil, lat, lon, tzHours: float): float =
  ## Degrees above the horizon (NOAA's short formula): enough to tint night and golden hours.
  let g = 2 * PI / 365 * (c.yday.float + (c.secs / hour - 12) / 24)
  let decl = 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2 * g) +
             0.000907 * sin(2 * g) - 0.002697 * cos(3 * g) + 0.00148 * sin(3 * g)
  let eqt = 229.18 * (0.000075 + 0.001868 * cos(g) - 0.032077 * sin(g) - 0.014615 * cos(2 * g) -
            0.040849 * sin(2 * g))
  let solarMin = c.secs / 60 + eqt + 4 * lon - 60 * tzHours
  let ha = degToRad(solarMin / 4 - 180)
  let phi = degToRad(lat)
  let cosZen = sin(phi) * sin(decl) + cos(phi) * cos(decl) * cos(ha)
  radToDeg(arcsin(clamp(cosZen, -1.0, 1.0)))

type Tint* = enum
  tNone, tNight, tGolden, tWeekend, tWinter, tSpring, tSummer, tAutumn

func sunTint*(elevation: float): Tint =
  if elevation < -4: tNight
  elif elevation < 8: tGolden
  else: tNone

func season*(c: Civil): Tint =
  ## Meteorological seasons of the northern hemisphere.
  case c.month
  of 12, 1, 2: tWinter
  of 3, 4, 5: tSpring
  of 6, 7, 8: tSummer
  else: tAutumn

func weekendTint*(c: Civil): Tint =
  if c.weekday >= 5: tWeekend else: tNone

# ---------------------------------------------------------------- gutter marks

type Mark* = object
  local*: float     ## where (local seconds)
  major*: bool
  label*: string

func marks*(scale: int, a, b: float): seq[Mark] =
  ## Major and minor marks for the local range a..b of a logline at `scale` (0..3).
  case scale
  of 0:   # a day: hours, labelled every 3
    var t = floor(a / hour) * hour
    while t <= b:
      let c = civil(t)
      let h = int(c.secs / hour + 0.5) mod 24
      result.add Mark(local: t, major: h mod 3 == 0,
                      label: if h == 0: dateLabel(c) else: align($h, 2, '0') & ":00")
      t += hour
  of 1:   # a week: days, and quarters of a day
    var t = floor(a / (6 * hour)) * 6 * hour
    while t <= b:
      let c = civil(t)
      let major = c.secs < 1
      result.add Mark(local: t, major: major,
                      label: if major: dayNames[c.weekday] & " " & $c.day else: "")
      t += 6 * hour
  of 2:   # two months: days, labelled on Mondays
    var t = startOfDay(a)
    while t <= b:
      let c = civil(t)
      let major = c.weekday == 0
      result.add Mark(local: t, major: major,
                      label: if major: $c.day & " " & monthNames[c.month - 1] else: "")
      t += day
  else:   # a year and a half: Mondays, and months
    var t = startOfDay(a)
    while t <= b:
      let c = civil(t)
      if c.day == 1:
        result.add Mark(local: t, major: true,
                        label: if c.month == 1: $c.year else: monthNames[c.month - 1])
      elif c.weekday == 0:
        result.add Mark(local: t, major: false)
      t += day

func snap*(scale: int, local: float): float =
  ## Precision to scale: quarter hours on the day logline up to whole weeks (from Monday) on the
  ## longest one.
  if scale == 3:
    let d = startOfDay(local)
    d - civil(d).weekday.float * day + 3.5 * day   # the middle of that week
  else:
    floor(local / snaps[scale]) * snaps[scale] + snaps[scale] / 2

# ---------------------------------------------------------------- density

func occupancy*(events: openArray[Entry], a, b: float): float =
  ## Fraction of a..b that events cover (overlaps counted once only if events don't overlap,
  ## which sessions never do).
  for e in events:
    let lo = max(a, e.t)
    let hi = min(b, e.t + e.dur)
    if hi > lo: result += hi - lo
  result = min(1.0, result / (b - a))

func lowerBound*(xs: openArray[Entry], t: float): int =
  ## First index with xs[i].t >= t (xs sorted by t).
  var lo = 0
  var hi = xs.len
  while lo < hi:
    let mid = (lo + hi) div 2
    if xs[mid].t < t: lo = mid + 1 else: hi = mid
  lo
