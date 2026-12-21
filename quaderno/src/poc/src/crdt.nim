## A tiny sequence CRDT (RGA, Roh et al. 2011) for plain text.
## Pure Nim, no deps: the same file runs in the server (C) and in the
## browser (`nim js`), so both sides agree on how edits merge.
##
## Every character gets a unique id (lamport clock, client). An insert
## names the character it goes after (its origin). Deletes only mark a
## tombstone, so a later insert can still find its origin.

import std/[json, tables]

type
  Id* = object
    clock*: int
    client*: string
  Item = object
    id: Id
    ch: string          # one UTF-8 character (or "\n")
    deleted: bool
  OpKind* = enum opInsert, opDelete
  Op* = object
    id*: Id             # insert: id of the new char; delete: id of the target
    case kind*: OpKind
    of opInsert:
      origin*: Id       # char it goes after; clock 0 = start of doc
      ch*: string
    of opDelete: discard
  Doc* = object
    client*: string
    clock*: int
    items: seq[Item]
    index: Table[string, int]   # key(id) -> position hint, rebuilt lazily
    dirty: bool
    pending: seq[Op]            # ops whose origin/target we have not seen yet

const root* = Id(clock: 0, client: "")

func key(id: Id): string = $id.clock & "@" & id.client
func `>`(a, b: Id): bool =
  ## total order: higher clock wins, ties broken by client name
  a.clock > b.clock or (a.clock == b.clock and a.client > b.client)

proc initDoc*(client: string): Doc =
  Doc(client: client)

proc reindex(d: var Doc) =
  if not d.dirty: return
  d.index.clear
  for i, it in d.items: d.index[key(it.id)] = i
  d.dirty = false

proc find(d: var Doc, id: Id): int =
  d.reindex
  d.index.getOrDefault(key(id), -1)

proc has(d: var Doc, id: Id): bool = id.clock == 0 or d.find(id) >= 0

proc integrate(d: var Doc, op: Op): bool =
  ## apply one op if its dependencies are present; false otherwise
  case op.kind
  of opInsert:
    if d.find(op.id) >= 0: return true            # already applied
    if not d.has(op.origin): return false
    var i = (if op.origin.clock == 0: 0 else: d.find(op.origin) + 1)
    # RGA rule: skip over chars inserted after the same origin with a
    # bigger id (and, since clocks grow, over all of their descendants)
    while i < d.items.len and d.items[i].id > op.id: inc i
    d.items.insert(Item(id: op.id, ch: op.ch), i)
    d.dirty = true
  of opDelete:
    let i = d.find(op.id)
    if i < 0: return false
    d.items[i].deleted = true
  d.clock = max(d.clock, op.id.clock)
  true

proc apply*(d: var Doc, op: Op) =
  ## apply a remote op; buffers it until its causal dependencies arrive
  d.pending.add op
  var progress = true
  while progress:
    progress = false
    var rest: seq[Op]
    for p in d.pending:
      if d.integrate(p): progress = true
      else: rest.add p
    d.pending = rest

iterator chars*(d: Doc): tuple[id: Id, ch: string, deleted: bool] =
  ## every char in document order, tombstones included (for showing the CRDT)
  for it in d.items: yield (it.id, it.ch, it.deleted)

proc pendingCount*(d: Doc): int = d.pending.len

proc text*(d: Doc): string =
  for it in d.items:
    if not it.deleted: result.add it.ch

proc visibleIds(d: Doc): seq[Id] =
  for it in d.items:
    if not it.deleted: result.add it.id

proc localInsert*(d: var Doc, pos: int, chars: seq[string]): seq[Op] =
  ## insert chars at visible position pos; returns the ops to broadcast
  let vis = d.visibleIds
  var origin = (if pos == 0: root else: vis[pos-1])
  for c in chars:
    inc d.clock
    let op = Op(kind: opInsert, id: Id(clock: d.clock, client: d.client),
                origin: origin, ch: c)
    discard d.integrate(op)
    result.add op
    origin = op.id

proc localDelete*(d: var Doc, pos, count: int): seq[Op] =
  let vis = d.visibleIds
  for k in pos ..< pos+count:
    let op = Op(kind: opDelete, id: vis[k])
    discard d.integrate(op)
    result.add op

proc idAt*(d: Doc, pos: int): Id =
  ## id of the visible char just before pos (root for 0): a stable cursor
  if pos <= 0: root else: d.visibleIds[pos-1]

proc posOf*(d: var Doc, id: Id): int =
  ## visible position just after char id (follows tombstones back)
  if id.clock == 0: return 0
  var i = d.find(id)
  if i < 0: return 0
  result = 0
  for k in 0 .. i:
    if not d.items[k].deleted: inc result

# --- text <-> chars -------------------------------------------------------

proc runes*(s: string): seq[string] =
  ## split UTF-8 into characters (code points), the CRDT's unit
  var i = 0
  while i < s.len:
    let b = s[i].ord
    let n = if b < 0x80: 1 elif b < 0xE0: 2 elif b < 0xF0: 3 else: 4
    result.add s[i ..< min(i+n, s.len)]
    i += n

proc diff*(d: var Doc, newText: string): seq[Op] =
  ## turn "the textarea now says newText" into ops (one changed range)
  let a = d.text.runes
  let b = newText.runes
  var pre = 0
  while pre < a.len and pre < b.len and a[pre] == b[pre]: inc pre
  var suf = 0
  while suf < a.len - pre and suf < b.len - pre and
        a[a.len-1-suf] == b[b.len-1-suf]: inc suf
  let delCount = a.len - pre - suf
  if delCount > 0: result.add d.localDelete(pre, delCount)
  if b.len - pre - suf > 0:
    result.add d.localInsert(pre, b[pre ..< b.len - suf])

# --- wire format ----------------------------------------------------------

proc toJson*(op: Op): JsonNode =
  result = %*{"k": op.id.clock, "c": op.id.client}
  case op.kind
  of opInsert:
    result["ok"] = %op.origin.clock
    result["oc"] = %op.origin.client
    result["s"] = %op.ch
  of opDelete:
    result["d"] = %1

proc toOp*(j: JsonNode): Op =
  let id = Id(clock: j["k"].getInt, client: j["c"].getStr)
  if j.hasKey("d"): Op(kind: opDelete, id: id)
  else: Op(kind: opInsert, id: id, ch: j["s"].getStr,
           origin: Id(clock: j["ok"].getInt, client: j["oc"].getStr))

proc snapshot*(d: Doc): seq[Op] =
  ## the whole history as ops, in an order that always integrates
  # items are in document order; an item's origin is not stored, so we
  # re-express the doc as a chain: each char after the previous one.
  # Ids stay the same, so later remote ops still find their targets.
  var prev = root
  for it in d.items:
    result.add Op(kind: opInsert, id: it.id, origin: prev, ch: it.ch)
    prev = it.id
  for it in d.items:
    if it.deleted: result.add Op(kind: opDelete, id: it.id)
